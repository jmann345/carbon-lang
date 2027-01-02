// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <string>

#include "llvm/ADT/APFloat.h"
#include "llvm/ADT/APInt.h"
#include "llvm/ADT/ArrayRef.h"
#include "llvm/IR/BasicBlock.h"
#include "llvm/IR/Constants.h"
#include "llvm/IR/DerivedTypes.h"
#include "llvm/IR/IRBuilder.h"
#include "llvm/IR/Intrinsics.h"
#include "llvm/IR/Type.h"
#include "llvm/IR/Value.h"
#include "llvm/Support/Casting.h"
#include "toolchain/lower/function_context.h"
#include "toolchain/lower/type.h"
#include "toolchain/sem_ir/builtin_function_kind.h"
#include "toolchain/sem_ir/expr_info.h"
#include "toolchain/sem_ir/function.h"
#include "toolchain/sem_ir/import_ir.h"
#include "toolchain/sem_ir/inst.h"
#include "toolchain/sem_ir/stringify.h"
#include "toolchain/sem_ir/type_info.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Lower {

// Returns whether this instruction names a namespace.
static auto IsNamespace(FunctionContext& context, SemIR::InstId inst_id)
    -> bool {
  // Note, we don't use context.GetTypeOfInst here. An instruction can't change
  // from being a non-namespace in a generic to being a namespace in a specific,
  // because namespace names are not first-class.
  auto type_inst_id = context.sem_ir().types().GetTypeInstId(
      context.sem_ir().insts().Get(inst_id).type_id());
  return type_inst_id == SemIR::NamespaceType::TypeInstId;
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::AddrOf inst) -> void {
  context.SetLocal(inst_id, context.GetValue(inst.lvalue_id));
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::ArrayIndex inst) -> void {
  auto* array_value = context.GetValue(inst.array_id);
  auto* llvm_type = context.GetTypeOfInst(inst.array_id);

  // The index in an `ArrayIndex` can be of any integer type, including
  // IntLiteral. If it is an IntLiteral, its value representation is empty, so
  // create a ConstantInt from its SemIR value directly.
  llvm::Value* index;
  auto index_type = context.GetTypeIdOfInst(inst.index_id);
  if (index_type.file->types().GetTypeInstId(index_type.type_id) ==
      SemIR::IntLiteralType::TypeInstId) {
    auto value = context.sem_ir().insts().GetAs<SemIR::IntValue>(
        context.sem_ir().constant_values().GetConstantInstId(inst.index_id));
    const auto& apint_value = context.sem_ir().ints().Get(value.int_id);
    context.AddIntToCurrentFingerprint(apint_value.getSExtValue());
    index = llvm::ConstantInt::get(context.llvm_context(), apint_value);
  } else {
    context.AddIntToCurrentFingerprint(-1);
    index = context.GetValue(inst.index_id);
  }

  llvm::Value* indexes[2] = {
      llvm::ConstantInt::get(llvm::Type::getInt32Ty(context.llvm_context()), 0),
      index};
  context.SetLocal(inst_id,
                   context.builder().CreateInBoundsGEP(llvm_type, array_value,
                                                       indexes, "array.index"));
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::ArrayInit inst) -> void {
  // Finish the initialization of the constant elements. `LowerInst` skipped
  // their `in_place_init`s because they have constant values, and the array
  // initializes in place, so its `Assign` copies nothing: without this, the
  // constant elements of a mixed constant/runtime initializer such as
  // `(F(), 2, 3)` were never stored (the shape has no golden upstream). This is
  // `EmitAggregateInitializer`'s `InPlace` arm for struct, tuple and class
  // inits. An all-constant `array_init` is itself a constant, never reaches
  // here, and is copied whole by its `Assign`.
  for (auto init_id : context.sem_ir().inst_blocks().Get(inst.inits_id)) {
    if (context.IsConstant(init_id)) {
      auto [dest_sem_ir, dest_id] =
          SemIR::FindStorageArgForInitializerInSpecific(
              context.sem_ir(), init_id, context.specific_sem_ir(),
              context.specific_id());
      CARBON_CHECK(&context.sem_ir() == dest_sem_ir);
      context.InitializeStorage(context.GetTypeIdOfInst(dest_id), dest_id,
                                init_id);
    }
  }
  // The result of initialization is the return slot of the initializer.
  context.SetLocal(inst_id, context.GetValue(inst.dest_id));
}

// `AsCompatible` below loads or stores the value of a type with a copy value
// representation as an object of that type, which is right only when the
// value's LLVM type is the object's. A tuple or struct whose value holds its
// elements' value representations, such as `(C,)` for a class `C`, is instead
// acquired element by element when its value is formed from an object. Any
// other mismatch fails loudly rather than produce a value of the wrong type.
static auto CheckCopyValueIsObject(FunctionContext& context,
                                   FunctionContext::TypeInFile type,
                                   SemIR::ValueRepr repr) -> void {
  // `FileContext::GetType` does not add to the specific's fingerprint.
  auto& file_context = context.GetFileContext(type.file);
  auto* value_type = file_context.GetType(repr.type_id);
  auto* object_type = file_context.GetType(type.type_id);
  CARBON_CHECK(value_type == object_type,
               "as_compatible of a copy value representation {0} that is not "
               "the object type {1}",
               *value_type, *object_type);
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::AsCompatible inst) -> void {
  auto* value = context.GetValue(inst.source_id);
  // Compatible types share an object representation, but a value of one can
  // still have a different value representation from a value of the other:
  // `MaybeUnformed(T)` uses a pointer where `T` may use a copy
  // (check/type_completion.cpp). In a generic, which applies is known only per
  // specific, so a value is converted here.
  if (SemIR::GetExprCategory(context.sem_ir(), inst_id) ==
      SemIR::ExprCategory::Value) {
    auto source_type = context.GetTypeIdOfInst(inst.source_id);
    auto target_type = context.GetTypeIdOfInst(inst_id);
    auto source_repr = context.GetValueRepr(source_type).repr;
    auto target_repr = context.GetValueRepr(target_type).repr;
    if (source_repr.kind == SemIR::ValueRepr::Unknown &&
        source_type.file->types().Is<SemIR::PointerType>(source_type.type_id)) {
      // A generic does not require the type of an address, such as `const T*`
      // for `&self`, to be complete in each specific, so its representation can
      // be unknown here. It is a copy for every pointer type.
      source_repr = {.kind = SemIR::ValueRepr::Copy,
                     .type_id = source_type.type_id};
    }
    if (source_repr.kind == SemIR::ValueRepr::Pointer &&
        target_repr.kind == SemIR::ValueRepr::Copy) {
      if (auto element_types =
              context.GetValueAggregateElementTypes(target_type)) {
        value = context.AcquireValueAggregate(target_type,
                                              *std::move(element_types), value);
      } else {
        CheckCopyValueIsObject(context, target_type, target_repr);
        value = context.LoadObject(target_type, value);
      }
    } else if (source_repr.kind == SemIR::ValueRepr::Copy &&
               target_repr.kind == SemIR::ValueRepr::Pointer) {
      CheckCopyValueIsObject(context, source_type, source_repr);
      auto* storage = context.CreateStorage(target_type);
      context.StoreObject(source_type, value, storage);
      value = storage;
    } else {
      // `MaybeUnformed` also turns a custom representation into a pointer, but
      // no type has a custom one yet; fail loudly rather than misread it.
      CARBON_CHECK(source_repr.kind == target_repr.kind,
                   "as_compatible between value representations {0} and {1}",
                   source_repr, target_repr);
    }
  }
  context.SetLocal(inst_id, value);
}

auto HandleInst(FunctionContext& context, SemIR::InstId /*inst_id*/,
                SemIR::Assign inst) -> void {
  context.InitializeStorage(context.GetTypeIdOfInst(inst.lhs_id), inst.lhs_id,
                            inst.rhs_id);
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::AssignStorage inst) -> void {
  auto type = context.GetTypeIdOfInst(inst_id);
  context.SetLocal(inst_id, context.IsAssignedThroughTemporary(type)
                                ? context.CreateStorage(type, "assign.temp")
                                : context.GetValue(inst.lhs_id));
}

auto HandleInst(FunctionContext& context, SemIR::InstId /*inst_id*/,
                SemIR::FinishAssign inst) -> void {
  auto type = context.GetTypeIdOfInst(inst.lhs_id);
  if (context.IsAssignedThroughTemporary(type)) {
    context.CopyObject(type, context.GetValue(inst.storage_id),
                       context.GetValue(inst.lhs_id));
  }
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::InitIsPartOf inst) -> void {
  context.SetLocal(inst_id, context.builder().getInt1(context.IsInitPartOf(
                                inst.init_id, inst.object_id)));
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::AliasBinding inst) -> void {
  if (IsNamespace(context, inst_id)) {
    return;
  }

  context.SetLocal(inst_id, context.GetValue(inst.value_id));
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::CppAddrOfFunction inst) -> void {
  context.SetLocal(inst_id,
                   context.specific_file_context().GetCppAddrOfFunction(inst));
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::ExportDecl inst) -> void {
  if (IsNamespace(context, inst_id)) {
    return;
  }

  context.SetLocal(inst_id, context.GetValue(inst.value_id));
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::SymbolicBinding inst) -> void {
  context.SetLocal(inst_id, context.GetValue(inst.value_id));
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::WrapperBinding inst) -> void {
  auto* value = context.GetValue(inst.value_id);
  context.SetLocal(inst_id, value);

  const auto& entity_name =
      context.sem_ir().entity_names().Get(inst.entity_name_id);
  if (!entity_name.parent_scope_id.has_value() ||
      entity_name.name_id == SemIR::NameId::Underscore ||
      context.sem_ir().constant_values().Get(inst_id).is_constant()) {
    return;
  }

  auto& file_context = context.GetFileContext(&context.sem_ir());
  auto* global_var = file_context.GetOrCreateGlobalBinding(inst_id);
  if (!global_var) {
    return;
  }

  // The address of a global variable, or of an object that `__global_init`
  // creates, is a constant unless it depends on the thread or on a DLL. The
  // binding then needs no store, and an initializer that runs earlier, such as
  // one of another file, finds the object.
  if (auto* constant = dyn_cast<llvm::Constant>(value);
      constant && !constant->isThreadDependent() &&
      !constant->isDLLImportDependent()) {
    global_var->setInitializer(constant);
    // A binding is immutable.
    global_var->setConstant(true);
    return;
  }
  global_var->setInitializer(
      llvm::Constant::getNullValue(global_var->getValueType()));

  if (SemIR::IsRefCategory(SemIR::GetExprCategory(context.sem_ir(), inst_id))) {
    auto* store = context.builder().CreateStore(value, global_var);
    store->setAlignment(
        context.llvm_module().getDataLayout().getPointerABIAlignment(0));
    return;
  }

  auto value_rep = SemIR::ValueRepr::ForType(context.sem_ir(), inst.type_id);
  switch (value_rep.kind) {
    case SemIR::ValueRepr::Copy:
    case SemIR::ValueRepr::Pointer:
      context.StoreObject(
          {.file = &context.sem_ir(), .type_id = value_rep.type_id}, value,
          global_var);
      break;
    default:
      CARBON_FATAL("Unexpected value repr for global binding: {0}", inst);
  }
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::GlobalRef inst) -> void {
  auto [canonical_ir, canonical_inst_id] =
      SemIR::GetCanonicalFileAndInstId(&context.sem_ir(), inst.inst_id);
  auto& target_file_context = context.GetFileContext(canonical_ir);
  auto* global_var =
      target_file_context.GetOrCreateGlobalBinding(canonical_inst_id);
  context.AddGlobalToCurrentFingerprint(global_var);

  if (SemIR::IsRefCategory(
          SemIR::GetExprCategory(*canonical_ir, canonical_inst_id))) {
    auto* ptr_type = llvm::PointerType::get(context.llvm_context(),
                                            /*AddressSpace=*/0);
    auto* load = context.builder().CreateLoad(ptr_type, global_var);
    load->setAlignment(
        context.llvm_module().getDataLayout().getPointerABIAlignment(0));
    context.SetLocal(inst_id, load);
    return;
  }

  auto canonical_binding =
      canonical_ir->insts().GetAs<SemIR::WrapperBinding>(canonical_inst_id);
  auto value_rep =
      SemIR::ValueRepr::ForType(*canonical_ir, canonical_binding.type_id);
  switch (value_rep.kind) {
    case SemIR::ValueRepr::Unknown:
    case SemIR::ValueRepr::Dependent:
      CARBON_FATAL("Unexpected incomplete or dependent global binding: {0}",
                   canonical_binding);
    case SemIR::ValueRepr::None:
      context.SetLocal(
          inst_id,
          llvm::PoisonValue::get(context.GetType(
              {.file = canonical_ir, .type_id = canonical_binding.type_id})));
      break;
    case SemIR::ValueRepr::Copy:
    case SemIR::ValueRepr::Pointer:
      context.SetLocal(inst_id,
                       context.LoadObject(
                           {.file = canonical_ir, .type_id = value_rep.type_id},
                           global_var));
      break;
    case SemIR::ValueRepr::Custom:
      CARBON_FATAL("TODO: Support global binding with custom value repr");
  }
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::BlockArg inst) -> void {
  context.SetLocal(
      inst_id,
      context.GetBlockArg(inst.block_id, context.GetTypeIdOfInst(inst_id)));
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::BoundMethod /*inst*/) -> void {
  // A bound method has an empty value representation. The call resolves the
  // callee separately and passes the receiver as an implicit argument. Its
  // declaration can belong to an imported file with no lowered value here.
  context.SetLocal(
      inst_id, llvm::Constant::getNullValue(context.GetTypeOfInst(inst_id)));
}

auto HandleInst(FunctionContext& context, SemIR::InstId /*inst_id*/,
                SemIR::Branch inst) -> void {
  // Opportunistically avoid creating a BasicBlock that contains just a branch.
  // TODO: Don't do this if it would remove a loop preheader block.
  llvm::BasicBlock* block = context.builder().GetInsertBlock();
  if (block->empty() && context.TryToReuseBlock(inst.target_id, block)) {
    // Reuse this block as the branch target.
  } else {
    context.builder().CreateBr(context.GetBlock(inst.target_id));
  }

  context.builder().ClearInsertionPoint();
}

auto HandleInst(FunctionContext& context, SemIR::InstId /*inst_id*/,
                SemIR::BranchIf inst) -> void {
  llvm::Value* cond = context.GetValue(inst.cond_id);
  llvm::BasicBlock* then_block = context.GetBlock(inst.target_id);
  llvm::BasicBlock* else_block = context.MakeSyntheticBlock();
  context.builder().CreateCondBr(cond, then_block, else_block);
  context.builder().SetInsertPoint(else_block);
}

auto HandleInst(FunctionContext& context, SemIR::InstId /*inst_id*/,
                SemIR::BranchWithArg inst) -> void {
  llvm::Value* arg = context.GetValue(inst.arg_id);
  auto arg_type = context.GetTypeIdOfInst(inst.arg_id);

  // Opportunistically avoid creating a BasicBlock that contains just a branch.
  // We only do this for a block that we know will only have a single
  // predecessor, so that we can correctly populate the predecessors of the
  // PHINode.
  llvm::BasicBlock* block = context.builder().GetInsertBlock();
  llvm::BasicBlock* phi_predecessor = block;
  if (block->empty() && context.IsCurrentSyntheticBlock(block) &&
      context.TryToReuseBlock(inst.target_id, block)) {
    // Reuse this block as the branch target.
    phi_predecessor = block->getSinglePredecessor();
    CARBON_CHECK(phi_predecessor,
                 "Synthetic block did not have a single predecessor");
  } else {
    context.builder().CreateBr(context.GetBlock(inst.target_id));
  }

  context.GetBlockArg(inst.target_id, arg_type)
      ->addIncoming(arg, phi_predecessor);
  context.builder().ClearInsertionPoint();
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::Converted inst) -> void {
  context.SetLocal(inst_id, context.GetValue(inst.result_id));
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::Deref inst) -> void {
  context.SetLocal(inst_id, context.GetValue(inst.pointer_id));
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::FacetValue /*inst*/) -> void {
  context.SetLocal(inst_id, context.GetTypeAsValue());
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::InPlaceInit inst) -> void {
  context.InitializeStorage(context.GetTypeIdOfInst(inst.dest_id), inst.dest_id,
                            inst.src_id);
  context.SetLocal(inst_id, context.GetValue(inst.dest_id));
}

auto HandleInst(FunctionContext& /*context*/, SemIR::InstId /*inst_id*/,
                SemIR::NameBindingDecl /*inst*/) -> void {
  // A NameBindingDecl is lowered by pattern matching.
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::NameRef inst) -> void {
  if (IsNamespace(context, inst_id)) {
    return;
  }

  context.SetLocal(inst_id, context.GetValue(inst.value_id));
}

auto HandleInst(FunctionContext& /*context*/, SemIR::InstId /*inst_id*/,
                SemIR::OutParam /*inst*/) -> void {
  // Parameters are lowered by `BuildFunctionDefinition`.
}

auto HandleInst(FunctionContext& /*context*/, SemIR::InstId /*inst_id*/,
                SemIR::RefParam /*inst*/) -> void {
  // Parameters are lowered by `BuildFunctionDefinition`.
}

auto HandleInst(FunctionContext& /*context*/, SemIR::InstId /*inst_id*/,
                SemIR::ValueParam /*inst*/) -> void {
  // Parameters are lowered by `BuildFunctionDefinition`.
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::RefTagExpr inst) -> void {
  context.SetLocal(inst_id, context.GetValue(inst.expr_id));
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::ReturnSlot inst) -> void {
  context.ForwardValue(inst_id, inst.storage_id);
}

// Returns how the function being lowered returns its result, as determined
// when its signature was lowered.
static auto GetReturnKind(FunctionContext& context) -> ReturnKind {
  auto function_id = context.specific_sem_ir_function_id();
  const auto& function = context.specific_sem_ir().functions().Get(function_id);
  // A private specific of a definition has no separate lowered signature.
  auto specific_id = function.body_specific_id.has_value()
                         ? SemIR::SpecificId::None
                         : context.specific_id();
  const auto& function_info =
      context.specific_file_context().GetFunctionInfo(function_id, specific_id);
  CARBON_CHECK(function_info, "Lowering body of undeclared function");
  return function_info->return_kind;
}

auto HandleInst(FunctionContext& context, SemIR::InstId /*inst_id*/,
                SemIR::Trap /*inst*/) -> void {
  context.builder().CreateIntrinsic(llvm::Intrinsic::trap, {});
  context.builder().CreateUnreachable();
}

auto HandleInst(FunctionContext& context, SemIR::InstId /*inst_id*/,
                SemIR::Return /*inst*/) -> void {
  // The 'Run()' entry point does not need to specify a return type, but
  // the C runtime and system ABI expects the entry point to return an `int`.
  // In this situation we modify the lowered IR to return `0`
  // with the expected LLVM type that corresponds to the `int` type.
  if (GetReturnKind(context) == ReturnKind::EntryPointInt32) {
    context.builder().CreateRet(context.builder().getInt32(0));
    return;
  }
  context.builder().CreateRetVoid();
}

// Emits the exit-code epilogue of a `Main.Run` declared `-> Core.Result(T, E)`
// (decision D10 of docs/design/error_handling.md, "Entry point") in place of
// an in-place return's `ret void`: `.Success(())` exits 0, `.Success(code)`
// exits `code`, and `.Failure(e)` writes a diagnostic naming `E` to stderr and
// exits 1. Once the code is read, the result is destroyed. `result_slot` is the
// local alloca the return slot was bound to
// (`FileContext::BuildFunctionBody`), already initialized with the returned
// value. A choice lowers as `<{ <{ disc, pad }>, [P x i8] }>` with the
// discriminant stored as an `i8` (`Success` = 0, `Failure` = 1: the declaration
// order in core/prelude/types/result.carbon) and every payload tuple at offset
// 0 of the region, so the `Success(i32)` payload is an `i32` load from the
// region.
static auto EmitEntryPointResultEpilogue(
    FunctionContext& context, FunctionContext::TypeInFile result_type,
    llvm::Value* result_slot) -> void {
  const auto& sem_ir = *result_type.file;
  auto class_type = sem_ir.types().GetAs<SemIR::ClassType>(result_type.type_id);
  auto type_info = SemIR::RecognizedTypeInfo::ForType(sem_ir, class_type);
  CARBON_CHECK(type_info.kind == SemIR::RecognizedTypeInfo::Result);
  auto args = sem_ir.inst_blocks().Get(type_info.args_id);
  CARBON_CHECK(args.size() == 2);
  auto type_arg = [&](SemIR::InstId arg_id) -> SemIR::InstId {
    if (auto facet = sem_ir.insts().TryGetAs<SemIR::FacetValue>(arg_id)) {
      return facet->type_inst_id;
    }
    return arg_id;
  };
  auto success_type_id =
      sem_ir.types().GetTypeIdForTypeInstId(type_arg(args[0]));
  auto error_type_inst_id = type_arg(args[1]);

  auto& builder = context.builder();
  auto* llvm_result_type = context.GetType(result_type);
  auto* i8_type = builder.getInt8Ty();
  auto* i32_type = builder.getInt32Ty();
  auto* i64_type = builder.getInt64Ty();

  auto* discriminant =
      builder.CreateLoad(i8_type,
                         builder.CreateStructGEP(llvm_result_type, result_slot,
                                                 0, "run.result.discriminant"),
                         "run.result.disc");
  auto* is_success =
      builder.CreateICmpEQ(discriminant, llvm::ConstantInt::get(i8_type, 0),
                           "run.result.is_success");
  auto* success_block = llvm::BasicBlock::Create(
      context.llvm_context(), "run.result.success", &context.llvm_function());
  auto* failure_block = llvm::BasicBlock::Create(
      context.llvm_context(), "run.result.failure", &context.llvm_function());
  builder.CreateCondBr(is_success, success_block, failure_block);

  // The entry point must destroy the result like any other object
  // (docs/design/values.md, "Object destruction"). Check builds the function
  // that does so, unless that does nothing (`BuildEntryPointResultDestroy`).
  auto destroy_result = [&] {
    auto destroy_id = sem_ir.entry_point_result_destroy_id();
    if (!destroy_id.has_value()) {
      return;
    }
    const auto& destroy_info =
        context.specific_file_context().GetOrCreateFunctionInfo(
            destroy_id, SemIR::SpecificId::None);
    CARBON_CHECK(destroy_info);
    builder.CreateCall(destroy_info->type, destroy_info->llvm_function,
                       {result_slot});
  };

  // `.Success(())` exits 0; `.Success(code)` exits `code`. The checker admits
  // exactly these two success types (`IsValidEntryPointReturnType`).
  builder.SetInsertPoint(success_block);
  llvm::Value* code = builder.getInt32(0);
  if (!sem_ir.types().Is<SemIR::TupleType>(success_type_id)) {
    auto* payload = builder.CreateStructGEP(llvm_result_type, result_slot, 1,
                                            "run.result.payload");
    code = builder.CreateLoad(i32_type, payload, "run.result.code");
  }
  destroy_result();
  builder.CreateRet(code);

  // `.Failure(e)`: `write(2, message, length)` — stderr is unbuffered, and no
  // linkable Carbon runtime object exists to call — then exit 1. The message
  // names `E`; `Cpp.Exception`'s own message is not printed in 0.1.
  builder.SetInsertPoint(failure_block);
  auto* ptr_type = llvm::PointerType::get(context.llvm_context(), 0);
  llvm::FunctionCallee write = context.llvm_module().getOrInsertFunction(
      "write", i64_type, i32_type, ptr_type, i64_type);
  std::string message =
      "carbon: `Main.Run` returned `.Failure` of type `" +
      SemIR::StringifyConstantInst(sem_ir, error_type_inst_id) +
      "`; exiting with code 1\n";
  builder.CreateCall(
      write,
      {builder.getInt32(2), context.entry_point_result_failure_message(message),
       llvm::ConstantInt::get(i64_type, message.size())});
  destroy_result();
  builder.CreateRet(builder.getInt32(1));
}

auto HandleInst(FunctionContext& context, SemIR::InstId /*inst_id*/,
                SemIR::ReturnExpr inst) -> void {
  auto expr_cat =
      SemIR::GetExprCategory(context.sem_ir(), inst.expr_id,
                             &context.specific_sem_ir(), context.specific_id());
  context.AddEnumToCurrentFingerprint(expr_cat);

  auto return_kind = GetReturnKind(context);
  context.AddEnumToCurrentFingerprint(return_kind);
  switch (return_kind) {
    case ReturnKind::None:
      // Nothing to return.
      context.builder().CreateRetVoid();
      return;

    case ReturnKind::ByReference:
      // Return a pointer: either the address of a reference, or the value
      // representation of a value of a type with a pointer (or pointer-like
      // custom) value representation.
      context.builder().CreateRet(context.GetValue(inst.expr_id));
      return;

    case ReturnKind::ByCopy: {
      auto* value = context.GetValue(inst.expr_id);
      if (expr_cat == SemIR::ExprCategory::InPlaceInitializing &&
          !context.IsConstant(inst.expr_id)) {
        value = context.builder().CreateLoad(
            context.GetType(context.GetTypeIdOfInst(inst.expr_id)), value);
      }
      context.builder().CreateRet(value);
      return;
    }

    case ReturnKind::InPlace: {
      auto result_type = context.GetTypeIdOfInst(inst.expr_id);
      CARBON_CHECK(context.GetValueRepr(result_type).repr.kind !=
                       SemIR::ValueRepr::Custom,
                   "TODO: Add support for ReturnExpr with custom value repr");
      context.InitializeStorage(result_type, inst.dest_id, inst.expr_id);
      context.builder().CreateRetVoid();
      return;
    }

    case ReturnKind::EntryPointInt32: {
      // A `Result`-returning `Main.Run` initializes its result in place and
      // returns the exit code it encodes (decision D10 of
      // docs/design/error_handling.md).
      if (GetEntryPointResultTypeId(context.specific_sem_ir(),
                                    context.specific_sem_ir_function_id())
              .has_value()) {
        auto result_type = context.GetTypeIdOfInst(inst.expr_id);
        context.InitializeStorage(result_type, inst.dest_id, inst.expr_id);
        EmitEntryPointResultEpilogue(context, result_type,
                                     context.GetValue(inst.dest_id));
        return;
      }
      CARBON_FATAL(
          "`return` with expression in entry point without a return "
          "type");
    }
  }
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::RefReturn /*inst*/) -> void {
  // A `RefReturn` is a placeholder that represents the absence of a storage
  // location, so it should never actually be used, but in some cases it will
  // be propagated, so we poison it.
  context.SetLocal(inst_id,
                   llvm::PoisonValue::get(context.GetTypeOfInst(inst_id)));
}

auto HandleInst(FunctionContext& /*context*/, SemIR::InstId /*inst_id*/,
                SemIR::SpecificFunction /*inst*/) -> void {
  // Nothing to do. This value should never be consumed.
}

auto HandleInst(FunctionContext& /*context*/, SemIR::InstId /*inst_id*/,
                SemIR::SpecificImplFunction /*inst*/) -> void {
  // Nothing to do. This value should never be consumed.
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::SpecificInst inst) -> void {
  // If it's valid to refer to inst.inst_id at runtime and it's not constant, it
  // must be within this function, and hence in the same specific that we're
  // lowering.
  CARBON_CHECK(&context.sem_ir() == &context.specific_sem_ir() &&
                   context.specific_id() == inst.specific_id,
               "Runtime specific_inst refers to a different specific");

  // When lowering templates, the specific may contain instructions that
  // neither emit a value during lowering nor have a constant value, so set
  // require_value=false.
  if (auto* value = context.GetValue(inst.inst_id, /*require_value=*/false)) {
    context.SetLocal(inst_id, value);
  }
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::SpliceBlock inst) -> void {
  context.LowerBlockContents(inst.block_id);
  // In a template's specific, the result can be an in-place initializer,
  // which has no value; see the `SpecificInst` case above.
  context.ForwardValue(inst_id, inst.result_id, /*require_value=*/false);
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::SpliceInst inst) -> void {
  auto [inst_ir, inst_value_id] = GetConstantValueInSpecific(
      context.specific_sem_ir(), context.specific_id(), context.sem_ir(),
      inst.inst_id);
  auto inst_value =
      inst_ir->constant_values().GetInstAs<SemIR::InstValue>(inst_value_id);
  if (inst_ir == &context.sem_ir()) {
    // Easy case: same file. Just emit the spliced instruction.
    context.AddInstToCurrentFingerprint(inst_value.inst_id);
    context.LowerInst(inst_value.inst_id);
    // The spliced instruction can be an in-place initializer, which has no
    // value; see the `SpecificInst` case above.
    if (auto* value =
            context.GetValue(inst_value.inst_id, /*require_value=*/false)) {
      context.SetLocal(inst_id, value);
    }
  } else {
    // TODO: We don't yet have support for cross-file templates at all. Lowering
    // the result here would mostly just require that we switch the `sem_ir` on
    // the `FunctionContext` to instead refer to the `specific_sem_ir`, but we
    // would also need to handle references from the instantiated instructions
    // back to the original ones, and we don't even know how to represent those
    // references yet.
    CARBON_FATAL("Cross-file template lowering not implemented yet");
  }
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::TypeLiteral inst) -> void {
  context.SetLocal(inst_id, context.GetValue(inst.value_id));
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::UnaryOperatorNot inst) -> void {
  context.SetLocal(
      inst_id, context.builder().CreateNot(context.GetValue(inst.operand_id)));
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::UpdateInit inst) -> void {
  // Ensure that our subordinate initializations have been performed. They may
  // have been skipped if they were constant.
  context.InitializeStorage(inst.base_init_id);
  context.InitializeStorage(inst.update_init_id);

  // TODO: Add a helper to poison a value slot.
  context.SetLocal(inst_id,
                   llvm::PoisonValue::get(context.GetTypeOfInst(inst_id)));
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::ValueReturn /*inst*/) -> void {
  // A `ValueReturn` is a placeholder that represents the absence of a storage
  // location, so it should never actually be used, but in some cases it will
  // be propagated, so we poison it.
  context.SetLocal(inst_id,
                   llvm::PoisonValue::get(context.GetTypeOfInst(inst_id)));
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::VarStorage /* inst */) -> void {
  context.SetLocal(inst_id,
                   context.CreateStorage(context.GetTypeIdOfInst(inst_id)));
}

}  // namespace Carbon::Lower
