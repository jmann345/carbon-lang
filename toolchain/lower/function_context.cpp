// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/lower/function_context.h"

#include <algorithm>
#include <variant>

#include "common/pretty_stack_trace_function.h"
#include "common/vlog.h"
#include "toolchain/base/kind_switch.h"
#include "toolchain/diagnostics/renderer.h"
#include "toolchain/sem_ir/diagnostic_loc_converter.h"
#include "toolchain/sem_ir/expr_info.h"
#include "toolchain/sem_ir/file.h"
#include "toolchain/sem_ir/function.h"
#include "toolchain/sem_ir/generic.h"
#include "toolchain/sem_ir/import_ir.h"

namespace Carbon::Lower {

FunctionContext::FunctionContext(
    FileContext& file_context, llvm::Function* function,
    FileContext& specific_file_context,
    SemIR::FunctionId specific_sem_ir_function_id,
    SemIR::SpecificId specific_id, SemIR::GenericId generic_id,
    SpecificCoalescer::SpecificFunctionFingerprint* function_fingerprint,
    llvm::DISubprogram* di_subprogram, llvm::raw_ostream* vlog_stream)
    : file_context_(&file_context),
      function_(function),
      specific_file_context_(&specific_file_context),
      specific_sem_ir_function_id_(specific_sem_ir_function_id),
      specific_id_(specific_id),
      generic_id_(generic_id),
      builder_(file_context.llvm_module(), llvm::ConstantFolder(),
               Inserter(file_context.inst_namer())),
      di_subprogram_(di_subprogram),
      vlog_stream_(vlog_stream),
      function_fingerprint_(function_fingerprint) {
  function_->setSubprogram(di_subprogram_);
}

auto FunctionContext::GetBlock(SemIR::InstBlockId block_id)
    -> llvm::BasicBlock* {
  auto create_block = [&] {
    llvm::StringRef label_name;
    if (const auto* inst_namer = file_context_->inst_namer()) {
      label_name = inst_namer->GetUnscopedLabelFor(block_id);
    }
    return llvm::BasicBlock::Create(llvm_context(), label_name, function_);
  };
  // A block of the body region of a pack expansion is lowered once per
  // iteration, each time to a block of its own.
  if (auto iteration_block = pack_iteration_blocks_.Lookup(block_id)) {
    if (!iteration_block.value()) {
      iteration_block.value() = create_block();
    }
    return iteration_block.value();
  }
  return blocks_.Insert(block_id, create_block).value();
}

auto FunctionContext::TryToReuseBlock(SemIR::InstBlockId block_id,
                                      llvm::BasicBlock* block) -> bool {
  if (auto iteration_block = pack_iteration_blocks_.Lookup(block_id)) {
    if (iteration_block.value()) {
      return false;
    }
    iteration_block.value() = block;
  } else if (!blocks_.Insert(block_id, block).is_inserted()) {
    return false;
  }
  if (block == synthetic_block_) {
    synthetic_block_ = nullptr;
  }
  if (const auto* inst_namer = file_context_->inst_namer()) {
    block->setName(inst_namer->GetUnscopedLabelFor(block_id));
  }
  return true;
}

// `LowerInst` lowers the block that a constant splice splices
// (`LowerStorageInConstantSplice`), whose nesting bounds the recursion.
// NOLINTNEXTLINE(misc-no-recursion)
auto FunctionContext::LowerBlockContents(SemIR::InstBlockId block_id) -> void {
  auto inst_id_for_stack_trace = SemIR::InstId::None;

  // On crash, report the instruction we were lowering.
  PrettyStackTraceFunction stack_trace_entry([&](llvm::raw_ostream& output) {
    SemIR::DiagnosticLocConverter converter(
        &file_context_->context().tree_and_subtrees_getters(), &sem_ir());
    auto converted = converter.Convert(SemIR::LocId(inst_id_for_stack_trace),
                                       Parse::LocExtent::Subtree);
    output << Diagnostics::FormatLocation(converted.loc) << ": ";
    // TODO: Format SemIR for the instruction we were lowering?
    output << "Lowering "
           << sem_ir().insts().Get(inst_id_for_stack_trace).kind().ir_name()
           << "\n";
    // Crash output has a tab indent; try to indent slightly past that.
    Diagnostics::PrintSnippet(output, converted.loc, /*indent=*/10);
  });

  for (auto inst_id : sem_ir().inst_blocks().Get(block_id)) {
    inst_id_for_stack_trace = inst_id;
    LowerInst(inst_id);
  }
}

auto FunctionContext::LowerPackExpansionBody(
    uint64_t arity, SemIR::InstBlockId body_block_id,
    llvm::function_ref<auto(uint64_t index)->void> finish_iteration) -> void {
  // "A pack expansion [...] cannot contain another pack expansion"
  // (docs/design/variadics.md, "Pack expansions"); check diagnoses one.
  CARBON_CHECK(!pack_index_, "Nested pack expansion in lowering");
  // The arity is specific-dependent: two specifics whose bodies run a different
  // number of iterations must not be coalesced.
  AddIntToCurrentFingerprint(arity);
  // A body with control flow, such as an `if` statement, is a region of blocks,
  // which each iteration lowers to blocks of its own. The first block is
  // lowered where the iteration starts, and each `PackExpansionNext` branches
  // to where the next iteration starts.
  auto body_blocks = SemIR::GetPackExpansionBodyBlocks(sem_ir(), body_block_id);
  auto region_blocks = llvm::ArrayRef(body_blocks).drop_front();
  CARBON_CHECK(region_blocks.empty() || !finish_iteration,
               "Pack expansion with a result has control flow");
  for (auto index : llvm::seq(arity)) {
    pack_index_ = index;
    for (auto block_id : region_blocks) {
      pack_iteration_blocks_.Insert(block_id, nullptr);
    }
    if (!region_blocks.empty()) {
      pack_expansion_next_block_ =
          llvm::BasicBlock::Create(llvm_context(), "pack.next", function_);
    }
    LowerBlockContents(body_block_id);
    for (auto block_id : region_blocks) {
      auto* block = GetBlock(block_id);
      // Keep the LLVM blocks in lexical order.
      block->moveBefore(function_->end());
      builder_.SetInsertPoint(block);
      LowerBlockContents(block_id);
    }
    if (finish_iteration) {
      finish_iteration(index);
    }
    for (auto inst_id : pack_iteration_locals_) {
      locals_.Erase(inst_id);
    }
    pack_iteration_locals_.clear();
    if (!region_blocks.empty()) {
      pack_iteration_blocks_.Clear();
      pack_expansion_next_block_->moveBefore(function_->end());
      builder_.SetInsertPoint(pack_expansion_next_block_);
      pack_expansion_next_block_ = nullptr;
    }
  }
  pack_index_ = std::nullopt;
}

// Handles typed instructions for LowerInst. Many instructions lower using
// HandleInst, but others are unsupported or have trivial lowering.
//
// This only calls HandleInst for versions that should have implementations. A
// different approach would be to have the logic below implemented as HandleInst
// overloads. However, forward declarations of HandleInst exist for all `InstT`
// types, which would make getting the right overload resolution complex.
template <typename InstT>
static auto LowerInstHelper(FunctionContext& context, SemIR::InstId inst_id,
                            InstT inst) -> void {
  if constexpr (!InstT::Kind.is_lowered()) {
    CARBON_FATAL(
        "Encountered an instruction that isn't expected to lower. It's "
        "possible that logic needs to be changed in order to stop showing this "
        "instruction in lowered contexts. Instruction: {0}",
        inst);
  } else if constexpr (InstT::Kind.constant_kind() ==
                           SemIR::InstConstantKind::Always ||
                       InstT::Kind.constant_kind() ==
                           SemIR::InstConstantKind::AlwaysUnique) {
    CARBON_FATAL("Missing constant value for constant instruction {0}", inst);
  } else if constexpr (InstT::Kind.is_type() == SemIR::InstIsType::Always) {
    // For instructions that are always of type `type`, produce the trivial
    // runtime representation of type `type`.
    context.SetLocal(inst_id, context.GetTypeAsValue());
  } else {
    HandleInst(context, inst_id, inst);
  }
}

// In a template's specific, a splice whose value is constant can splice a
// block that also holds instructions that are not constant, such as the copy
// of an in-place initializer's storage access chain: the
// `tuple_access %return.param, element1` that the `1` of `return (x, 1);`
// initializes. This lowers them where the splice is, as a non-template
// function lowers the same instructions in its body, so that the aggregate
// initializer that stores the constant element finds its storage
// (`EmitAggregateInitializer`, and the `ArrayInit` handler).
// NOLINTNEXTLINE(misc-no-recursion)
static auto LowerStorageInConstantSplice(FunctionContext& context,
                                         SemIR::InstId inst_id) -> void {
  CARBON_KIND_SWITCH(context.sem_ir().insts().Get(inst_id)) {
    case CARBON_KIND(SemIR::SpliceInst inst): {
      auto [inst_ir, inst_value_id] = GetConstantValueInSpecific(
          context.specific_sem_ir(), context.specific_id(), context.sem_ir(),
          inst.inst_id);
      if (inst_ir != &context.sem_ir() || !inst_value_id.is_concrete()) {
        return;
      }
      auto spliced_id = inst_ir->constant_values()
                            .GetInstAs<SemIR::InstValue>(inst_value_id)
                            .inst_id;
      context.AddInstToCurrentFingerprint(spliced_id);
      context.LowerInst(spliced_id);
      return;
    }
    case CARBON_KIND(SemIR::SpliceBlock inst): {
      // `LowerInst` skips the constant instructions of the block.
      context.LowerBlockContents(inst.block_id);
      return;
    }
    default:
      return;
  }
}

// TODO: Consider renaming Handle##Name, instead relying on typed_inst overload
// resolution. That would allow putting the nonexistent handler implementations
// in `requires`-style overloads.
// NOLINTNEXTLINE(misc-no-recursion)
auto FunctionContext::LowerInst(SemIR::InstId inst_id) -> void {
  // The declaration block of a member's definition outside of its generic
  // class repeats the parameters of the class, as in `fn C(T: type).F()`.
  // Those instructions are constants of the class's generic, not of the
  // function's, so they have no value in this function's specific and are
  // never used at run time.
  if (IsConstantOfOtherGeneric(inst_id)) {
    return;
  }

  // Skip over constants. `FileContext::GetConstant` lowers them as needed.
  if (IsConstant(inst_id)) {
    LowerStorageInConstantSplice(*this, inst_id);
    return;
  }

  auto inst = sem_ir().insts().Get(inst_id);
  CARBON_VLOG("Lowering {0}: {1}\n", inst_id, inst);
  builder_.getInserter().SetCurrentInstId(inst_id);

  auto debug_loc = GetDebugLoc(inst_id);
  if (debug_loc) {
    builder_.SetCurrentDebugLocation(debug_loc);
  }

  CARBON_KIND_SWITCH(inst) {
#define CARBON_SEM_IR_INST_KIND(Name)            \
  case CARBON_KIND(SemIR::Name typed_inst): {    \
    LowerInstHelper(*this, inst_id, typed_inst); \
    break;                                       \
  }
#include "toolchain/sem_ir/inst_kind.def"
  }

  if (debug_loc) {
    builder_.SetCurrentDebugLocation(llvm::DebugLoc());
  }

  builder_.getInserter().SetCurrentInstId(SemIR::InstId::None);
}

auto FunctionContext::GetBlockArg(SemIR::InstBlockId block_id, TypeInFile type)
    -> llvm::PHINode* {
  llvm::BasicBlock* block = GetBlock(block_id);

  // Find the existing phi, if any.
  auto phis = block->phis();
  if (!phis.empty()) {
    CARBON_CHECK(std::next(phis.begin()) == phis.end(),
                 "Expected at most one phi, found {0}",
                 std::distance(phis.begin(), phis.end()));
    return &*phis.begin();
  }

  // The number of predecessor slots to reserve.
  static constexpr unsigned NumReservedPredecessors = 2;
  auto* phi = llvm::PHINode::Create(GetType(GetValueRepr(type).type()),
                                    NumReservedPredecessors);
  phi->insertInto(block, block->begin());
  return phi;
}

auto FunctionContext::IsConstantOfOtherGeneric(SemIR::InstId inst_id) -> bool {
  if (!specific_id_.has_value()) {
    return false;
  }
  auto const_id = sem_ir().constant_values().GetAttached(inst_id);
  if (!const_id.is_symbolic()) {
    return false;
  }
  auto generic_id =
      sem_ir().constant_values().GetSymbolicConstant(const_id).generic_id;
  return generic_id.has_value() && generic_id != generic_id_;
}

auto FunctionContext::IsConstant(SemIR::InstId inst_id) -> bool {
  auto [const_ir, const_id] = GetConstantValueInSpecific(
      specific_sem_ir(), specific_id_, sem_ir(), inst_id, pack_index_);
  if (!const_id.is_constant()) {
    return false;
  }
  auto const_inst_id = const_ir->constant_values().GetInstId(const_id);
  if (!SemIR::RefersToTemporary(*const_ir, const_inst_id)) {
    return true;
  }

  // Lower the instruction, so that it refers to the object that this function
  // makes. The constant refers to a read-only copy of the object, which is left
  // for what is never lowered: the constant itself as an operand, a call to a
  // `musteval` function, a compile-time parameter, whose object is not made in
  // this function, and an instruction of a kind that isn't lowered.
  if (const_ir == &sem_ir() && const_inst_id == inst_id) {
    return true;
  }
  auto inst = sem_ir().insts().Get(inst_id);
  if (auto binding = inst.TryAs<SemIR::SymbolicBinding>()) {
    return !binding->value_id.has_value();
  }
  if (auto call = inst.TryAs<SemIR::Call>()) {
    auto callee = SemIR::GetCallee(sem_ir(), call->callee_id);
    if (auto* callee_function = std::get_if<SemIR::CalleeFunction>(&callee)) {
      const auto& function =
          sem_ir().functions().Get(callee_function->function_id);
      return function.evaluation_mode ==
             SemIR::Function::EvaluationMode::MustEval;
    }
  }
  return !inst.kind().is_lowered();
}

auto FunctionContext::GetValue(SemIR::InstId inst_id, bool require_value)
    -> llvm::Value* {
  // Singletons are types, as is the builtin TypeType, with the same empty
  // lowered value.
  if (SemIR::IsSingletonInstId(inst_id) ||
      inst_id == SemIR::TypeType::TypeInstId) {
    return GetTypeAsValue();
  }

  if (auto result = locals_.Lookup(inst_id)) {
    return result.value();
  }

  if (llvm::is_contained(missing_return_slot_ids_, inst_id)) {
    if (!missing_return_slot_) {
      // Any block can use the slot, so its lifetime starts in the entry block.
      llvm::IRBuilderBase::InsertPointGuard guard(builder());
      builder().SetInsertPointPastAllocas(&llvm_function());
      missing_return_slot_ = CreateStorage(GetTypeIdOfInst(inst_id), "return");
    }
    return missing_return_slot_;
  }

  if (auto result = file_context_->global_variables().Lookup(inst_id)) {
    return result.value();
  }

  auto [const_ir, const_id] = GetConstantValueInSpecific(
      specific_sem_ir(), specific_id_, sem_ir(), inst_id, pack_index_);
  CARBON_CHECK(const_ir == &sem_ir() || const_ir == &specific_sem_ir());
  if (require_value) {
    CARBON_CHECK(const_id.is_concrete(),
                 "Missing value: {0} {1} in {2} has non-concrete value {3}",
                 inst_id, sem_ir().insts().Get(inst_id), specific_id_,
                 const_id);
  }

  if (!const_id.is_concrete()) {
    return nullptr;
  }

  // We can only pass on the InstId if it refers to the file in which the
  // constant value was provided.
  auto* global = GetFileContext(const_ir).GetConstant(
      const_id, const_ir == &sem_ir() ? inst_id : SemIR::InstId::None);
  AddGlobalToCurrentFingerprint(global);
  return global;
}

auto FunctionContext::GetValueServesConstantValueRep(SemIR::InstId inst_id)
    -> bool {
  // Mirror `GetValue`'s resolution order exactly; each branch answers for
  // what that lookup would serve.
  if (SemIR::IsSingletonInstId(inst_id)) {
    // Builtins are served as the empty type value, not an address.
    return true;
  }
  if (HasLocal(inst_id) || file_context_->global_variables().Lookup(inst_id)) {
    // Lowered instructions and global variables are served directly: for a
    // reference expression, that is the referenced object's address.
    return false;
  }
  auto [const_ir, const_id] = GetConstantValueInSpecific(
      specific_sem_ir(), specific_id_, sem_ir(), inst_id, pack_index_);
  if (!const_id.is_concrete()) {
    // The promoted file-scope `let` path serves an address-derived value per
    // its disposition, never a folded constant.
    return false;
  }
  // The remaining lookups route to `FileContext::GetConstant`, which returns
  // an address for constant reference expressions and for pointer value
  // representations, and the constant's value representation otherwise. If the
  // value representation holds those of the elements, its address is not that
  // of an object.
  auto const_inst_id = const_ir->constant_values().GetInstId(const_id);
  if (SemIR::IsRefCategory(SemIR::GetExprCategory(*const_ir, const_inst_id))) {
    return false;
  }
  auto value_rep = SemIR::ValueRepr::ForType(
      *const_ir, const_ir->insts().Get(const_inst_id).type_id());
  return value_rep.kind != SemIR::ValueRepr::Pointer ||
         value_rep.aggregate_kind == SemIR::ValueRepr::ValueAggregate;
}

auto FunctionContext::MakeSyntheticBlock() -> llvm::BasicBlock* {
  synthetic_block_ = llvm::BasicBlock::Create(llvm_context(), "", function_);
  return synthetic_block_;
}

auto FunctionContext::CreateStorage(TypeInFile type, const llvm::Twine& name)
    -> llvm::Value* {
  if (specific_sem_ir_function_id_ == specific_sem_ir().global_ctor_id()) {
    // The scope of a file-scope declaration ends with the program, not with
    // `__global_init`: the value of a file-scope binding can refer to the
    // objects that its initializer creates. `__global_init` runs only once, so
    // one global variable is enough.
    auto inst_name = builder_.getInserter().GetCurrentInstName();
    inst_name.consume_front(".");
    llvm::StringRef separator =
        inst_name.empty() || name.isTriviallyEmpty() ? "" : ".";
    auto* llvm_type = GetType(type);
    // The `.` after the prefix keeps the name apart from the name of any C++
    // variable.
    auto* global =
        new llvm::GlobalVariable(llvm_module(), llvm_type, /*isConstant=*/false,
                                 llvm::GlobalVariable::InternalLinkage,
                                 llvm::Constant::getNullValue(llvm_type),
                                 "global_init." + inst_name + separator + name);
    global->setAlignment(GetAlignment(type));
    return global;
  }

  // Position the first alloca right before the start of the executable code in
  // the function.
  llvm::AllocaInst* alloca;
  {
    llvm::IRBuilderBase::InsertPointGuard guard(builder());

    auto debug_loc = builder().getCurrentDebugLocation();
    if (after_allocas_) {
      builder().SetInsertPoint(after_allocas_);
    } else {
      builder().SetInsertPointPastAllocas(&llvm_function());
    }

    // IRBuilder tramples over our debug location when setting the insert point,
    // so undo that.
    builder().SetCurrentDebugLocation(debug_loc);

    // Create an alloca for this variable in the entry block.
    alloca = builder().CreateAlloca(GetType(type), /*ArraySize=*/nullptr, name);
    alloca->setAlignment(GetAlignment(type));
  }

  // Create a lifetime start intrinsic here to indicate where its scope really
  // begins.
  builder().CreateLifetimeStart(alloca);

  // If we just created the first alloca, there is now definitely at least one
  // instruction after it -- there is a lifetime start instruction if nothing
  // else. Use that instruction as our insert point for all future allocas.
  if (!after_allocas_) {
    auto loc = alloca->getIterator();
    ++loc;
    after_allocas_ = &*loc;
  }

  // TODO: Create a matching `@llvm.lifetime.end` intrinsic call when the
  // variable goes out of scope.

  return alloca;
}

auto FunctionContext::GetDebugLoc(SemIR::InstId inst_id) -> llvm::DebugLoc {
  if (!di_subprogram_) {
    return llvm::DebugLoc();
  }
  auto loc = file_context_->GetLocForDI(inst_id);
  if (loc.filename != di_subprogram_->getFile()->getFilename()) {
    // Location is from a different file. We can't represent that directly
    // within the scope of this function's subprogram, and we don't want to
    // generate a new subprogram, so just discard the location information. This
    // happens for thunks when emitting the portion of the thunk that is
    // duplicated from the original signature.
    //
    // TODO: Handle this case better.
    if (sem_ir().insts().Is<SemIR::Call>(inst_id)) {
      // Return a stub location for calls, because they may be inlineable (an
      // LLVM verifier issue).
      return llvm::DILocation::get(builder_.getContext(), -1, -1,
                                   di_subprogram_);
    }
    return llvm::DebugLoc();
  }
  return llvm::DILocation::get(builder_.getContext(), loc.line_number,
                               loc.column_number, di_subprogram_);
}

auto FunctionContext::InitializeStorage(TypeInFile type, SemIR::InstId dest_id,
                                        SemIR::InstId source_id) -> void {
  // An initializer that is constant was skipped by `LowerInst`, so whatever its
  // category is, it did not initialize the storage.
  bool is_constant = IsConstant(source_id);
  bool is_initialized =
      !is_constant &&
      SemIR::GetExprCategory(sem_ir(), source_id, &specific_sem_ir(),
                             specific_id()) ==
          SemIR::ExprCategory::InPlaceInitializing;
  AddIntToCurrentFingerprint(is_initialized);
  if (is_initialized) {
    return;
  }
  switch (GetInitRepr(type).kind) {
    case SemIR::InitRepr::None:
      break;
    case SemIR::InitRepr::InPlace:
      if (is_constant || IsValueParamSource(source_id)) {
        // When initializing from a constant, emission of the source doesn't
        // initialize the destination. Copy the constant value instead.
        // TODO: If the type is small, emit a store rather than a memcpy.
        //
        // A value parameter initializes nothing either. The constructor of a
        // generic choice initializes a payload from its parameter so
        // (handle_choice.cpp), and the type of such a payload is trivially
        // copyable, so its bytes are the copy. For a symbolic payload type the
        // constructor is checked once for every specific, also those where the
        // type is in place, such as a choice without payloads.
        CopyValue(type, source_id, dest_id);
      }
      break;
    case SemIR::InitRepr::ByCopy:
      CopyValue(type, source_id, dest_id);
      break;
    case SemIR::InitRepr::Abstract:
      CARBON_FATAL("Lowering aggregate initialization of abstract type {0}",
                   type.file->types().GetAsInst(type.type_id));
    case SemIR::InitRepr::Incomplete:
      CARBON_FATAL("Lowering aggregate initialization of incomplete type {0}",
                   type.file->types().GetAsInst(type.type_id));
    case SemIR::InitRepr::Dependent:
      CARBON_FATAL("Lowering aggregate initialization of dependent type {0}",
                   type.file->types().GetAsInst(type.type_id));
  }
}

auto FunctionContext::IsValueParamSource(SemIR::InstId source_id) -> bool {
  bool result = sem_ir().insts().Is<SemIR::ValueParam>(source_id);
  AddIntToCurrentFingerprint(result);
  return result;
}

auto FunctionContext::InitializeStorage(SemIR::InstId init_id) -> void {
  InitializeStorage(GetTypeIdOfInst(init_id),
                    SemIR::FindStorageArgForInitializerInSpecific(
                        sem_ir(), init_id, specific_sem_ir(), specific_id_)
                        .second,
                    init_id);
}

auto FunctionContext::GetTypeIdOfInst(SemIR::InstId inst_id) -> TypeInFile {
  // Within an iteration of a pack expansion, an instruction has its type in
  // that iteration.
  auto [file, type_id] = SemIR::GetTypeOfInstInSpecific(
      specific_sem_ir(), specific_id(), sem_ir(), inst_id, pack_index_);
  return {.file = file, .type_id = type_id};
}

auto FunctionContext::GetValueRepr(TypeInFile type) -> ValueReprInFile {
  ValueReprInFile result = {
      .file = type.file,
      .repr = SemIR::ValueRepr::ForType(*type.file, type.type_id)};
  AddEnumToCurrentFingerprint(result.repr.kind);
  AddEnumToCurrentFingerprint(result.repr.aggregate_kind);
  return result;
}

auto FunctionContext::GetInitRepr(TypeInFile type) -> SemIR::InitRepr {
  auto result = SemIR::InitRepr::ForType(*type.file, type.type_id);
  AddEnumToCurrentFingerprint(result.kind);
  return result;
}

auto FunctionContext::IsAssignedThroughTemporary(TypeInFile type) -> bool {
  auto init_repr = GetInitRepr(type);
  CARBON_CHECK(init_repr.kind != SemIR::InitRepr::Incomplete);
  bool result = SemIR::IsAssignedThroughTemporary(*type.file, type.type_id);
  AddIntToCurrentFingerprint(result);
  return result;
}

auto FunctionContext::IsInitPartOf(SemIR::InstId init_id,
                                   SemIR::InstId object_id) -> bool {
  auto [storage_ir, storage_id] = SemIR::FindStorageArgForInitializerInSpecific(
      sem_ir(), init_id, specific_sem_ir(), specific_id_);
  bool result = false;
  if (storage_id.has_value()) {
    CARBON_CHECK(storage_ir == &sem_ir());
    // Parts of an object are at constant offsets. In a specific of a template,
    // `object_id` can be an initializer, which might have no value.
    auto* object = GetValue(object_id, /*require_value=*/false);
    result = object && GetValue(storage_id)->stripInBoundsConstantOffsets() ==
                           object->stripInBoundsConstantOffsets();
  }
  AddIntToCurrentFingerprint(result);
  return result;
}

// Given a type used for an LLVM value, return the type that we use to store
// that value in memory. This is the same type unless the type is a
// non-multiple-of-8 integer type, which we explicitly widen to a multiple of 8
// for Clang compatibility and to make our generated IR easier for LLVM to
// handle.
static auto GetWidenedMemoryType(llvm::Type* type) -> llvm::Type* {
  if (auto* int_type = dyn_cast<llvm::IntegerType>(type)) {
    auto width = llvm::alignToPowerOf2(int_type->getBitWidth(), 8);
    if (width != int_type->getBitWidth()) {
      return llvm::IntegerType::get(type->getContext(), width);
    }
  }
  return type;
}

auto FunctionContext::LoadObject(TypeInFile type, llvm::Value* addr,
                                 llvm::Twine name) -> llvm::Value* {
  auto* llvm_type = GetType(type);
  auto* load_type = GetWidenedMemoryType(llvm_type);

  // TODO: Include alias information.
  auto* load = builder().CreateLoad(load_type, addr, name);
  load->setAlignment(GetAlignment(type));

  llvm::Value* value = load;
  if (load_type != llvm_type) {
    value = builder().CreateTrunc(value, llvm_type);
  }
  return value;
}

auto FunctionContext::StoreObject(TypeInFile type, llvm::Value* value,
                                  llvm::Value* addr) -> void {
  auto* llvm_type = GetType(type);
  CARBON_CHECK(value->getType() == llvm_type);

  // Don't emit a store of `iN` if N is not a multiple of 8. See `LoadObject`.
  auto* store_type = GetWidenedMemoryType(llvm_type);
  if (store_type != llvm_type) {
    // TODO: Should we consider creating a sext if the value is signed?
    value = builder().CreateZExt(value, store_type);
  }

  // TODO: Include alias information.
  auto* store = builder().CreateStore(value, addr);
  store->setAlignment(GetAlignment(type));
}

auto FunctionContext::CopyValue(TypeInFile type, SemIR::InstId source_id,
                                SemIR::InstId dest_id) -> void {
  auto value_repr = GetValueRepr(type).repr;
  if (value_repr.aggregate_kind == SemIR::ValueRepr::ValueAggregate) {
    // The value representation of this type holds its elements' value
    // representations, such as the address of the value of `(1, 2)` in the
    // value of `((1, 2), 3)`, so it is neither the object representation nor
    // its address, as the copies below assume. The source has this value
    // representation, unless it is an initializing expression that produces the
    // object representation by value (`InitRepr::ByCopy`). A constant
    // initializing expression is lowered to its value representation too
    // (`FileContext::GetConstant`).
    bool is_value = IsConstant(source_id) ||
                    GetInitRepr(type).kind != SemIR::InitRepr::ByCopy;
    AddIntToCurrentFingerprint(is_value);
    if (is_value) {
      CopyValueReprToObject(type, GetValue(source_id), GetValue(dest_id));
      return;
    }
  }
  switch (value_repr.kind) {
    case SemIR::ValueRepr::Unknown:
      CARBON_FATAL("Attempt to copy incomplete type");
    case SemIR::ValueRepr::Dependent:
      CARBON_FATAL("Attempt to copy dependent type");
    case SemIR::ValueRepr::None:
      break;
    case SemIR::ValueRepr::Copy:
      StoreObject(type, GetValue(source_id), GetValue(dest_id));
      break;
    case SemIR::ValueRepr::Pointer:
      CopyObject(type, source_id, dest_id);
      break;
    case SemIR::ValueRepr::Custom:
      CARBON_FATAL("TODO: Add support for CopyValue with custom value rep");
  }
}

auto FunctionContext::CopyObject(TypeInFile type, llvm::Value* source,
                                 llvm::Value* dest, bool is_volatile) -> void {
  const auto& layout = llvm_module().getDataLayout();
  auto* llvm_type = GetType(type);
  // The type's alignment suffices even when the caller provides more.
  // Neither address is required to have that alignment in packed storage.
  auto type_align = GetAlignment(type);
  auto dest_align = std::min(type_align, GetAccessAlignment(dest));
  auto source_align = std::min(type_align, GetAccessAlignment(source));
  AddIntToCurrentFingerprint(is_volatile);
  auto tail_padding = type.file->types()
                          .GetCompleteTypeInfo(type.type_id)
                          .object_layout.tail_padding.bytes();
  AddIntToCurrentFingerprint(tail_padding);

  // TODO: Attach !tbaa.struct metadata indicating which portions of the
  // type we actually need to copy and which are padding.
  builder().CreateMemCpy(
      dest, dest_align, source, source_align,
      layout.getTypeAllocSize(llvm_type).getFixedValue() - tail_padding,
      is_volatile);
}

auto FunctionContext::CopyObject(TypeInFile type, SemIR::InstId source_id,
                                 SemIR::InstId dest_id) -> void {
  CopyObject(type, GetValue(source_id), GetValue(dest_id));
}

auto FunctionContext::GetValueAggregateElementTypes(TypeInFile type)
    -> std::optional<llvm::SmallVector<TypeInFile>> {
  if (GetValueRepr(type).repr.aggregate_kind !=
      SemIR::ValueRepr::ValueAggregate) {
    return std::nullopt;
  }
  const auto& file = *type.file;
  auto [aggregate_type_id, _] =
      file.types().GetTransitiveUnqualifiedAdaptedType(type.type_id);
  auto type_inst = file.types().GetAsInst(aggregate_type_id);
  llvm::SmallVector<TypeInFile> element_types;
  if (auto tuple_type = type_inst.TryAs<SemIR::TupleType>()) {
    for (auto element_type_id : file.types().GetBlockAsTypeIds(
             file.inst_blocks().Get(tuple_type->type_elements_id))) {
      element_types.push_back({.file = &file, .type_id = element_type_id});
    }
  } else if (auto struct_type = type_inst.TryAs<SemIR::StructType>()) {
    for (auto field : file.struct_type_fields().Get(struct_type->fields_id)) {
      element_types.push_back(
          {.file = &file,
           .type_id = file.types().GetTypeIdForTypeInstId(field.type_inst_id)});
    }
  } else {
    return std::nullopt;
  }
  return element_types;
}

auto FunctionContext::AcquireValueAggregate(
    TypeInFile type, llvm::SmallVector<TypeInFile> element_types,
    llvm::Value* addr) -> llvm::Value* {
  // An aggregate to acquire, and the storage for the struct of its elements'
  // value representations. This is a worklist rather than recursion over the
  // elements.
  struct PendingAggregate {
    TypeInFile type;
    llvm::SmallVector<TypeInFile> element_types;
    llvm::Value* object_addr;
    TypeInFile storage_type;
    llvm::Value* storage;
  };
  // Returns the type of the struct of the elements' value representations.
  auto get_storage_type = [&](ValueReprInFile value_repr) -> TypeInFile {
    return value_repr.repr.kind == SemIR::ValueRepr::Pointer
               ? value_repr.type().GetPointeeType()
               : value_repr.type();
  };
  auto value_repr = GetValueRepr(type);
  auto storage_type = get_storage_type(value_repr);
  auto* storage = CreateStorage(storage_type, "value");
  llvm::SmallVector<PendingAggregate> worklist = {
      {.type = type,
       .element_types = std::move(element_types),
       .object_addr = addr,
       .storage_type = storage_type,
       .storage = storage}};
  while (!worklist.empty()) {
    auto aggregate = worklist.pop_back_val();
    auto* llvm_storage_type = GetType(aggregate.storage_type);
    auto* llvm_object_type =
        GetType({.file = aggregate.type.file,
                 .type_id = aggregate.type.file->types().GetObjectRepr(
                     aggregate.type.type_id)});
    for (auto [index, element_type] :
         llvm::enumerate(aggregate.element_types)) {
      auto element_repr = GetValueRepr(element_type);
      if (element_repr.repr.kind == SemIR::ValueRepr::None) {
        continue;
      }
      auto* element_addr = builder().CreateStructGEP(
          llvm_object_type, aggregate.object_addr, index);
      auto* element_storage = builder().CreateStructGEP(
          llvm_storage_type, aggregate.storage, index);
      if (auto nested_types = GetValueAggregateElementTypes(element_type)) {
        auto element_storage_type = get_storage_type(element_repr);
        if (element_repr.repr.kind == SemIR::ValueRepr::Pointer) {
          // The value of the element is the address of its own struct.
          auto* nested_storage = CreateStorage(element_storage_type, "value");
          StoreObject(element_repr.type(), nested_storage, element_storage);
          element_storage = nested_storage;
        }
        worklist.push_back({.type = element_type,
                            .element_types = *std::move(nested_types),
                            .object_addr = element_addr,
                            .storage_type = element_storage_type,
                            .storage = element_storage});
        continue;
      }
      // The value representation is the object representation or its address.
      auto* element_value = element_repr.repr.kind == SemIR::ValueRepr::Copy
                                ? LoadObject(element_type, element_addr)
                                : element_addr;
      StoreObject(element_repr.type(), element_value, element_storage);
    }
  }
  return value_repr.repr.kind == SemIR::ValueRepr::Pointer
             ? storage
             : LoadObject(storage_type, storage);
}

auto FunctionContext::CopyValueReprToObject(TypeInFile type, llvm::Value* value,
                                            llvm::Value* dest_addr) -> void {
  // A worklist of copies rather than recursion over the elements.
  struct PendingCopy {
    TypeInFile type;
    llvm::Value* value;
    llvm::Value* dest_addr;
  };
  llvm::SmallVector<PendingCopy> worklist = {
      {.type = type, .value = value, .dest_addr = dest_addr}};
  while (!worklist.empty()) {
    auto copy = worklist.pop_back_val();
    auto value_repr = GetValueRepr(copy.type);
    auto element_types = GetValueAggregateElementTypes(copy.type);
    if (!element_types) {
      // The value representation is the object representation or its
      // address.
      switch (value_repr.repr.kind) {
        case SemIR::ValueRepr::None:
          break;
        case SemIR::ValueRepr::Copy:
          StoreObject(copy.type, copy.value, copy.dest_addr);
          break;
        case SemIR::ValueRepr::Pointer:
          CopyObject(copy.type, copy.value, copy.dest_addr);
          break;
        case SemIR::ValueRepr::Unknown:
        case SemIR::ValueRepr::Dependent:
        case SemIR::ValueRepr::Custom:
          CARBON_FATAL(
              "Attempt to copy a value of type {0} with value "
              "representation {1}",
              copy.type.file->types().GetAsInst(copy.type.type_id),
              value_repr.repr);
      }
      continue;
    }

    // The value representation is a struct of the elements' value
    // representations, held by value or by address. Each element's value is
    // read, and its destination found, before any element is copied.
    auto value_repr_type = value_repr.type();
    if (value_repr.repr.kind == SemIR::ValueRepr::Pointer) {
      value_repr_type.type_id =
          value_repr_type.file->GetPointeeType(value_repr_type.type_id);
    }
    auto* llvm_value_repr_type = GetType(value_repr_type);
    auto* llvm_object_type = GetType(
        {.file = copy.type.file,
         .type_id = copy.type.file->types().GetObjectRepr(copy.type.type_id)});
    llvm::SmallVector<PendingCopy> element_copies;
    for (auto [index, element_type] : llvm::enumerate(*element_types)) {
      auto element_value_repr = GetValueRepr(element_type);
      if (element_value_repr.repr.kind == SemIR::ValueRepr::None) {
        continue;
      }
      llvm::Value* element_value = nullptr;
      if (value_repr.repr.kind == SemIR::ValueRepr::Pointer) {
        element_value = LoadObject(
            element_value_repr.type(),
            builder().CreateStructGEP(llvm_value_repr_type, copy.value, index));
      } else {
        element_value = builder().CreateExtractValue(copy.value, index);
      }
      element_copies.push_back({.type = element_type,
                                .value = element_value,
                                .dest_addr = builder().CreateStructGEP(
                                    llvm_object_type, copy.dest_addr, index)});
    }
    // Copied in order: the worklist is a stack.
    worklist.append(element_copies.rbegin(), element_copies.rend());
  }
}

auto FunctionContext::Inserter::GetCurrentInstName() const -> llvm::StringRef {
  return inst_namer_ ? inst_namer_->GetUnscopedNameFor(inst_id_)
                     : llvm::StringRef();
}

auto FunctionContext::Inserter::InsertHelper(
    llvm::Instruction* inst, const llvm::Twine& name,
    llvm::BasicBlock::iterator insert_pt) const -> void {
  llvm::StringRef base_name;
  llvm::StringRef separator;
  if (!inst->getType()->isVoidTy()) {
    base_name = GetCurrentInstName();
  }
  if (!base_name.empty() && !name.isTriviallyEmpty()) {
    separator = ".";
  }

  IRBuilderDefaultInserter::InsertHelper(inst, base_name + separator + name,
                                         insert_pt);
}

auto FunctionContext::AddCallToCurrentFingerprint(SemIR::CheckIRId file_id,
                                                  SemIR::FunctionId function_id,
                                                  SemIR::SpecificId specific_id)
    -> void {
  if (!function_fingerprint_) {
    return;
  }

  RawStringOstream os;
  // TODO: Replace indexes with info that is translation unit independent.
  // Using a string that includes the `FunctionId` string and the index to
  // avoid possible collisions. This needs revisiting.
  os << "file_id" << file_id.index << "\n";
  os << "function_id" << function_id.index << "\n";
  current_fingerprint_.common_fingerprint.update(os.TakeStr());
  // TODO: Replace index with info that is translation unit independent.
  if (specific_id.has_value()) {
    current_fingerprint_.specific_fingerprint.update(specific_id.index);
    // TODO: Uses -1 as delimiter. This needs revisiting.
    current_fingerprint_.specific_fingerprint.update(-1);
    function_fingerprint_->calls.push_back(specific_id);
  }
}

auto FunctionContext::AddIntToCurrentFingerprint(uint64_t value) -> void {
  if (!function_fingerprint_) {
    return;
  }

  // TODO: Instead just include the raw bytes of the integer?
  RawStringOstream os;
  os << value << "\n";
  current_fingerprint_.common_fingerprint.update(os.TakeStr());
}

auto FunctionContext::AddTypeToCurrentFingerprint(llvm::Type* type) -> void {
  if (!function_fingerprint_ || !type) {
    return;
  }

  RawStringOstream os;
  type->print(os);
  os << "\n";
  current_fingerprint_.common_fingerprint.update(os.TakeStr());
}

auto FunctionContext::AddInstToCurrentFingerprint(SemIR::InstId inst_id)
    -> void {
  if (!function_fingerprint_) {
    return;
  }

  // TODO: Add some support for fingerprinting spliced instructions so that at
  // least in easy cases we can deduplicate templates.

  // TODO: Replace indexes with info that is translation unit independent.
  RawStringOstream os;
  os << "inst_id" << inst_id.index << "\n";
  current_fingerprint_.common_fingerprint.update(os.TakeStr());
}

auto FunctionContext::AddGlobalToCurrentFingerprint(llvm::Value* global)
    -> void {
  if (!function_fingerprint_ || !global) {
    return;
  }

  RawStringOstream os;
  global->print(os);
  os << "\n";
  current_fingerprint_.common_fingerprint.update(os.TakeStr());
}

auto FunctionContext::EmitFinalFingerprint() -> void {
  if (!function_fingerprint_) {
    return;
  }
  current_fingerprint_.common_fingerprint.final(
      function_fingerprint_->common_fingerprint);
  current_fingerprint_.specific_fingerprint.final(
      function_fingerprint_->specific_fingerprint);
}

}  // namespace Carbon::Lower
