// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/lower/constant.h"

#include <type_traits>

#include "llvm/ADT/STLExtras.h"
#include "llvm/IR/Constants.h"
#include "llvm/IR/DataLayout.h"
#include "llvm/IR/IRBuilder.h"
#include "llvm/IR/Value.h"
#include "toolchain/base/kind_switch.h"
#include "toolchain/lower/aggregate.h"
#include "toolchain/lower/file_context.h"
#include "toolchain/lower/function_context.h"
#include "toolchain/sem_ir/expr_info.h"
#include "toolchain/sem_ir/inst.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Lower {

// Context and shared functionality for lowering constant values.
class ConstantContext {
 public:
  explicit ConstantContext(FileContext& file_context,
                           const FileContext::LoweredConstantStore* constants)
      : file_context_(&file_context), constants_(constants) {}

  // Gets the lowered constant value for an instruction, which must have a
  // constant value that has already been lowered. Returns nullptr if it
  // hasn't been, in which case it should not be needed.
  auto GetConstant(SemIR::InstId inst_id) const -> llvm::Constant* {
    return GetConstant(file_context_->sem_ir().constant_values().Get(inst_id));
  }

  // Gets the lowered constant value for a constant that has already been
  // lowered. Returns nullptr if it hasn't been, in which case it should not be
  // needed.
  auto GetConstant(SemIR::ConstantId const_id) const -> llvm::Constant* {
    CARBON_CHECK(const_id.is_concrete(), "Unexpected constant ID {0}",
                 const_id);
    auto inst_id = sem_ir().constant_values().GetInstId(const_id);
    CARBON_CHECK(sem_ir().insts().GetRawIndex(inst_id) <
                     sem_ir().insts().GetRawIndex(current_constant_inst_id_),
                 "Accessed constants out of order: {0} {1} uses {2} {3}",
                 current_constant_inst_id_,
                 sem_ir().insts().Get(current_constant_inst_id_), inst_id,
                 sem_ir().insts().Get(inst_id));
    return constants_->Get(inst_id);
  }

  // Returns a constant for the case of a value that should never be used.
  auto GetUnusedConstant(SemIR::TypeId /*type_id*/) const -> llvm::Constant* {
    // TODO: Consider using a poison value of the appropriate type.
    return nullptr;
  }

  // Gets the value to use for a literal.
  auto GetLiteralAsValue() const -> llvm::Constant* {
    return file_context_->GetLiteralAsValue();
  }

  // Gets a callable's function. Returns nullptr for a builtin.
  auto GetFunction(SemIR::FunctionId function_id) -> llvm::GlobalValue* {
    return file_context_->GetFunction(function_id);
  }

  // Returns the address of the value constant `const_id`, as function lowering
  // forms it when the value representation is a pointer (a cached internal
  // global), or null when the value representation is not a pointer, so no
  // element of the value has an address.
  auto GetValueConstantAddress(SemIR::ConstantId const_id) -> llvm::Constant* {
    auto* address = file_context_->GetConstant(const_id, SemIR::InstId::None);
    return address->getType()->isPointerTy()
               ? llvm::cast<llvm::Constant>(address)
               : nullptr;
  }

  auto GetVtable(SemIR::VtableId vtable_id, SemIR::SpecificId specific_id)
      -> llvm::Constant* {
    return file_context_->GetVtable(vtable_id, specific_id);
  }

  auto IsCppVtableOfOtherFile(SemIR::VtableId vtable_id) const -> bool {
    return file_context_->IsCppVtableOfOtherFile(
        sem_ir().vtables().Get(vtable_id));
  }

  // Returns a lowered type for the given type_id.
  auto GetType(SemIR::TypeId type_id) const -> llvm::Type* {
    return file_context_->GetType(type_id);
  }

  // Returns a lowered value to use for a value of type `type`.
  auto GetTypeAsValue() const -> llvm::Constant* {
    return file_context_->GetTypeAsValue();
  }

  auto EnsureGlobalAlignment(llvm::GlobalVariable* global,
                             SemIR::TypeId type_id) -> void {
    file_context_->EnsureGlobalAlignment(global, type_id);
  }

  // Returns a lowered global variable declaration, or nullptr if this file
  // can't use the variable.
  auto BuildGlobalVariableDecl(SemIR::VarStorage inst) -> llvm::Constant* {
    return file_context_->BuildGlobalVariableDecl(inst);
  }

  // Sets the InstId of the constant we're currently lowering. This is used to
  // check we don't look at constants that we've not lowered yet.
  auto SetCurrentConstantInstId(SemIR::InstId inst_id) -> void {
    CARBON_CHECK(
        !current_constant_inst_id_.has_value() ||
            sem_ir().insts().GetRawIndex(inst_id) >
                sem_ir().insts().GetRawIndex(current_constant_inst_id_),
        "Visited constants out of order");
    current_constant_inst_id_ = inst_id;
  }

  auto llvm_context() const -> llvm::LLVMContext& {
    return file_context_->llvm_context();
  }
  auto llvm_module() const -> llvm::Module& {
    return file_context_->llvm_module();
  }
  auto sem_ir() const -> const SemIR::File& { return file_context_->sem_ir(); }
  auto inst_namer() const -> const SemIR::InstNamer* {
    return file_context_->inst_namer();
  }

 private:
  FileContext* file_context_;
  const FileContext::LoweredConstantStore* constants_;
  SemIR::InstId current_constant_inst_id_ = SemIR::InstId::None;
};

// Get the element type at a given index from a struct.
static auto GetElementType(llvm::StructType* struct_type, int index)
    -> llvm::Type* {
  return struct_type->getElementType(index);
}

// Get the element type from an array.
static auto GetElementType(llvm::ArrayType* array_type, int /*index*/)
    -> llvm::Type* {
  return array_type->getElementType();
}

// Add padding if necessary to convert the given constant to the specified,
// possibly-padded LLVM type. The type of the constant will either already be
// `llvm_type`, or will be a tail-padded type `<{llvm_type, [i8 x N]}>`, or --
// the one shape where an aggregate constant's element is a sub-object of the
// field rather than the field itself -- a zero-sized constant placed in a
// byte region `[N x i8]`.
//
// That last shape is a choice alternative constructor's `ClassInit` folded
// to a `StructValue` (eval_inst.cpp `EvalConstantInst(ClassInit)`): the
// payload element initializes the alternative's payload TUPLE field inside
// the `CustomLayoutType` region (handle_choice.cpp, the non-symbolic
// `InitializeElementInPlace` arm), so the folded element carries the tuple's
// type, not the region's. It folds only when the tuple's every element is
// zero-sized (`((),)`, `((), ())`: the empty tuple has one value, so the
// conversion of the parameter is itself a constant); a non-zero-sized payload
// depends on the parameter and never folds, and a generic choice's
// constructor takes the symbolic `UninitializedValue`-cover path instead. A
// zero-sized constant contributes no bytes, so the region's constant is its
// zero filler -- the same bytes `EmitAsConstant(UninitializedValue)` emits for
// the region cover and the runtime zero-size `store` leaves untouched. Any
// other mismatch is a lowering bug and stays loud.
static auto PadToType(const llvm::DataLayout& data_layout,
                      llvm::Constant* constant, llvm::Type* llvm_type)
    -> llvm::Constant* {
  if (constant->getType() == llvm_type) {
    return constant;
  }
  if (auto* region = dyn_cast<llvm::ArrayType>(llvm_type);
      region && region->getElementType()->isIntegerTy(8) &&
      data_layout.getTypeAllocSize(constant->getType()).isZero()) {
    return llvm::Constant::getNullValue(llvm_type);
  }
  auto* padded = dyn_cast<llvm::StructType>(llvm_type);
  CARBON_CHECK(padded && padded->getNumElements() == 2 &&
                   padded->getElementType(0) == constant->getType(),
               "Unexpected type {0} for constant {1}", *llvm_type, *constant);
  // Zeros for the same covering-copy reason as
  // EmitAsConstant(UninitializedValue) below: this padding sits inside
  // covering-copied template globals.
  return llvm::ConstantStruct::get(
      padded, constant,
      llvm::Constant::getNullValue(padded->getElementType(1)));
}

auto AddTailPaddingConstant(llvm::StructType* struct_type,
                            llvm::SmallVectorImpl<llvm::Constant*>& elements)
    -> void {
  if (struct_type->getNumElements() == elements.size() + 1) {
    elements.push_back(llvm::Constant::getNullValue(
        struct_type->getElementType(elements.size())));
  }
}

// Emits an aggregate constant of LLVM type `Type` whose elements are the
// contents of `refs_id`.
template <typename ConstantType, typename Type>
static auto EmitAggregateConstant(ConstantContext& context,
                                  SemIR::InstBlockId refs_id, Type* llvm_type,
                                  bool has_overlapping_base = false)
    -> llvm::Constant* {
  auto refs = context.sem_ir().inst_blocks().Get(refs_id);
  llvm::SmallVector<llvm::Constant*> elements;
  elements.reserve(refs.size());
  const auto& data_layout = context.llvm_module().getDataLayout();
  for (auto [i, ref] : llvm::enumerate(refs)) {
    if (SemIR::IsRefCategory(SemIR::GetExprCategory(context.sem_ir(), ref)) &&
        !context.sem_ir().insts().Is<SemIR::VtablePtr>(
            context.sem_ir().constant_values().GetConstantInstId(ref))) {
      // This is a literal such as `(a.0, a.1)` for a global `a`, or
      // `(({.x = 1} as C).x, 2)`. Its elements are addresses until each is
      // converted, so the literal as a whole has no value, and nothing uses it.
      // Only the pointer to the vtable in a class is an element that is an
      // address.
      return nullptr;
    }
    if (auto* constant = context.GetConstant(ref)) {
      auto* elem_type = GetElementType(llvm_type, i);
      if (i == 0 && has_overlapping_base) {
        // The complete base constant includes storage for its address. The
        // base subobject contributes no bytes, only possible LLVM padding.
        elements.push_back(llvm::Constant::getNullValue(elem_type));
      } else {
        elements.push_back(PadToType(data_layout, constant, elem_type));
      }
    } else {
      return nullptr;
    }
  }

  if constexpr (std::is_same_v<Type, llvm::StructType>) {
    AddTailPaddingConstant(llvm_type, elements);
  }
  return ConstantType::get(llvm_type, elements);
}

// For each instruction InstT that can be emitted as a constant, there is a
// function below to convert it to an `llvm::Constant*`:
//
// auto EmitAsConstant(ConstantContext& context, SemIR::InstT inst)
//     -> llvm::Constant*;

// Represent facet values the same as types.
static auto EmitAsConstant(ConstantContext& context, SemIR::FacetValue /*inst*/)
    -> llvm::Constant* {
  return context.GetTypeAsValue();
}

static auto EmitAsConstant(ConstantContext& context, SemIR::StructValue inst)
    -> llvm::Constant* {
  auto* llvm_type = context.GetType(inst.type_id);
  if (auto* bytes = dyn_cast<llvm::ArrayType>(llvm_type)) {
    // An empty C++ aggregate has no fields to initialize but occupies its
    // full native size. A designated union member never folds here.
    CARBON_CHECK(bytes->getElementType()->isIntegerTy(8) &&
                 context.sem_ir().inst_blocks().Get(inst.elements_id).empty());
    return llvm::Constant::getNullValue(bytes);
  }
  auto layout =
      context.sem_ir().types().GetCompleteTypeInfo(inst.type_id).object_layout;
  return EmitAggregateConstant<llvm::ConstantStruct>(
      context, inst.elements_id, cast<llvm::StructType>(llvm_type),
      layout.has_overlapping_base);
}

static auto EmitAsConstant(ConstantContext& context, SemIR::TupleValue inst)
    -> llvm::Constant* {
  // TODO: Add an ArrayValue instruction and stop using TupleValues to represent
  // array constants.
  auto* llvm_type = context.GetType(inst.type_id);
  if (auto* array_type = dyn_cast<llvm::ArrayType>(llvm_type)) {
    return EmitAggregateConstant<llvm::ConstantArray>(context, inst.elements_id,
                                                      array_type);
  }

  return EmitAggregateConstant<llvm::ConstantStruct>(
      context, inst.elements_id, cast<llvm::StructType>(llvm_type));
}

// A constant pack value, such as a specific's pack of types, is laid out as its
// pack type is.
static auto EmitAsConstant(ConstantContext& context, SemIR::PackValue inst)
    -> llvm::Constant* {
  auto* llvm_type = context.GetType(inst.type_id);
  // A compile-time pack of types or facets has no run-time content.
  auto elements = context.sem_ir().inst_blocks().Get(inst.elements_id);
  if (llvm::all_of(elements, [&](SemIR::InstId element_id) {
        auto type_id = context.sem_ir().insts().Get(element_id).type_id();
        return type_id == SemIR::TypeType::TypeId ||
               context.sem_ir().types().Is<SemIR::FacetType>(type_id);
      })) {
    return llvm::Constant::getNullValue(llvm_type);
  }
  if (auto* array_type = dyn_cast<llvm::ArrayType>(llvm_type)) {
    return EmitAggregateConstant<llvm::ConstantArray>(context, inst.elements_id,
                                                      array_type);
  }
  return EmitAggregateConstant<llvm::ConstantStruct>(
      context, inst.elements_id, cast<llvm::StructType>(llvm_type));
}

static auto EmitAsConstant(ConstantContext& context, SemIR::AddrOf inst)
    -> llvm::Constant* {
  // A constant reference expression is lowered as a pointer, so `AddrOf` is a
  // no-op.
  return context.GetConstant(inst.lvalue_id);
}

static auto EmitAsConstant(ConstantContext& context,
                           SemIR::CppAddrOfFunction inst) -> llvm::Constant* {
  return context.GetFunction(inst.function_id);
}

static auto EmitAsConstant(ConstantContext& context, SemIR::VtablePtr inst)
    -> llvm::Constant* {
  const auto& specifics = context.sem_ir().specifics();
  if (inst.specific_id.has_value() &&
      specifics.Get(inst.specific_id).definition_block_is_imported) {
    // The class isn't complete in this file, so we imported this constant but
    // didn't actually use it.
    return nullptr;
  }
  if (context.IsCppVtableOfOtherFile(inst.vtable_id)) {
    // `FileContext::GetConstant` declares this if it is used. It isn't a part
    // of another constant: the base of an object that has it comes from a call
    // of a C++ constructor, so the object is never a constant.
    return nullptr;
  }
  return context.GetVtable(inst.vtable_id, inst.specific_id);
}

static auto EmitAsConstant(ConstantContext& context,
                           SemIR::AnyAggregateAccess inst) -> llvm::Constant* {
  auto* aggr_addr = context.GetConstant(inst.aggregate_id);
  if (!aggr_addr) {
    return nullptr;
  }
  auto object_repr = FunctionContext::TypeInFile{
      .file = &context.sem_ir(),
      .type_id = context.sem_ir().types().GetObjectRepr(
          context.sem_ir().insts().Get(inst.aggregate_id).type_id())};

  // An element access is a reference into its aggregate, but a
  // `ClassElementAccess` on a constant class VALUE folds to the element's value
  // constant (eval of a value-category base), and a further access into that
  // folded constant -- the payload tuple of a constant `choice` alternative,
  // `match (Opt(i32).None) { case .Some(v: i32) ... }` -- then finds a value
  // representation where it needs an address. Address it the way function
  // lowering addresses a value constant whose value representation is a
  // pointer: the cached internal global of `FileContext::GetConstant`.
  // For a custom layout, that global holds the object representation, so the
  // same offsets apply.
  if (!aggr_addr->getType()->isPointerTy()) {
    aggr_addr = context.GetValueConstantAddress(
        context.sem_ir().constant_values().Get(inst.aggregate_id));
    if (!aggr_addr) {
      return nullptr;
    }
  }

  const auto& data_layout = context.llvm_module().getDataLayout();
  auto* offset = llvm::ConstantInt::get(
      llvm::Type::getInt64Ty(context.llvm_context()),
      GetElementOffset(data_layout, context.GetType(object_repr.type_id),
                       object_repr, inst.index));
  auto no_wrap_flags =
      llvm::GEPNoWrapFlags::inBounds() | llvm::GEPNoWrapFlags::noUnsignedWrap();
  return llvm::ConstantExpr::getGetElementPtr(
      data_layout, llvm::Type::getInt8Ty(context.llvm_context()), aggr_addr,
      offset, no_wrap_flags);
}

template <typename InstT>
  requires(SemIR::Internal::InstLikeTypeInfo<SemIR::AnyAggregateAccess>::IsKind(
      InstT::Kind))
static auto EmitAsConstant(ConstantContext& context, InstT inst)
    -> llvm::Constant* {
  return EmitAsConstant(context,
                        SemIR::Inst(inst).As<SemIR::AnyAggregateAccess>());
}

static auto EmitAsConstant(ConstantContext& context,
                           SemIR::AssociatedEntity inst) -> llvm::Constant* {
  return context.GetUnusedConstant(inst.type_id);
}

static auto EmitAsConstant(ConstantContext& context, SemIR::BaseDecl inst)
    -> llvm::Constant* {
  return context.GetUnusedConstant(inst.type_id);
}

static auto EmitAsConstant(ConstantContext& context, SemIR::BoolLiteral inst)
    -> llvm::Constant* {
  return llvm::ConstantInt::get(llvm::Type::getInt1Ty(context.llvm_context()),
                                inst.value.index);
}

static auto EmitAsConstant(ConstantContext& context, SemIR::BoundMethod inst)
    -> llvm::Constant* {
  // Propagate just the function; the object is separately provided to the
  // enclosing call as an implicit argument.
  return context.GetConstant(inst.function_decl_id);
}

static auto EmitAsConstant(ConstantContext& context,
                           SemIR::CharLiteralValue /*inst*/)
    -> llvm::Constant* {
  return context.GetLiteralAsValue();
}

static auto EmitAsConstant(ConstantContext& context,
                           SemIR::CompleteTypeWitness inst) -> llvm::Constant* {
  return context.GetUnusedConstant(inst.type_id);
}

static auto EmitAsConstant(ConstantContext& context,
                           SemIR::CppOverloadSetValue /*inst*/)
    -> llvm::Constant* {
  return context.GetLiteralAsValue();
}

static auto EmitAsConstant(ConstantContext& context,
                           SemIR::OverloadSetValue /*inst*/)
    -> llvm::Constant* {
  return context.GetLiteralAsValue();
}

static auto EmitAsConstant(ConstantContext& context, SemIR::FieldDecl inst)
    -> llvm::Constant* {
  return context.GetUnusedConstant(inst.type_id);
}

static auto EmitAsConstant(ConstantContext& context,
                           SemIR::FloatLiteralValue /*inst*/)
    -> llvm::Constant* {
  return context.GetLiteralAsValue();
}

static auto EmitAsConstant(ConstantContext& context, SemIR::FloatValue inst)
    -> llvm::Constant* {
  const llvm::APFloat& value = context.sem_ir().floats().Get(inst.float_id);
  return llvm::ConstantFP::get(context.GetType(inst.type_id), value);
}

static auto EmitAsConstant(ConstantContext& context, SemIR::IntValue inst)
    -> llvm::Constant* {
  auto* type = context.GetType(inst.type_id);

  // IntLiteral is represented as an empty struct. All other integer types are
  // represented as an LLVM integer type.
  auto* int_type = dyn_cast<llvm::IntegerType>(type);
  if (!int_type) {
    auto* literal_value = context.GetLiteralAsValue();
    CARBON_CHECK(literal_value->getType() == type);
    return literal_value;
  }

  int bit_width = int_type->getBitWidth();
  auto val = context.sem_ir().ints().GetAtWidth(inst.int_id, bit_width);
  return llvm::ConstantInt::get(type, val);
}

static auto EmitAsConstant(ConstantContext& context, SemIR::Namespace inst)
    -> llvm::Constant* {
  return context.GetUnusedConstant(inst.type_id);
}

static auto EmitAsConstant(ConstantContext& context,
                           SemIR::SpecificFunction inst) -> llvm::Constant* {
  return context.GetUnusedConstant(inst.type_id);
}

static auto EmitAsConstant(ConstantContext& context, SemIR::StringLiteral inst)
    -> llvm::Constant* {
  return llvm::IRBuilder<>(context.llvm_module())
      .CreateGlobalString(
          context.sem_ir().string_literal_values().Get(inst.string_literal_id),
          /*Name=*/"", /*AddressSpace=*/0, &context.llvm_module());
}

// Emits a read-only copy of the object. A function that makes the object refers
// to the object itself. The copy is for a reference where no function makes it:
// an alias outside of any function, a compile-time parameter, and a call to a
// `musteval` function. See `FunctionContext::IsConstant`.
static auto EmitAsConstant(ConstantContext& context, SemIR::Temporary inst)
    -> llvm::Constant* {
  auto* const_value = context.GetConstant(inst.init_id);
  if (!const_value) {
    // This file can't use a part of the object, so it doesn't use the object.
    return nullptr;
  }

  llvm::StringRef const_name;
  if (context.inst_namer()) {
    const_name = context.inst_namer()->GetUnscopedNameFor(inst.init_id);
  }
  if (const_name.empty()) {
    const_name = "const";
  }

  auto* global_variable = new llvm::GlobalVariable(
      context.llvm_module(), context.GetType(inst.type_id),
      /*isConstant=*/true, llvm::GlobalVariable::InternalLinkage, const_value,
      const_name);
  context.EnsureGlobalAlignment(global_variable, inst.type_id);
  return global_variable;
}

static auto EmitAsConstant(ConstantContext& context,
                           SemIR::UninitializedValue inst) -> llvm::Constant* {
  // Zeros, not poison: these constants reach memory through covering copies
  // whose bytes are only PARTIALLY overwritten afterwards — a choice value
  // template's payload region is memcpy'd whole and then a narrower
  // alternative's element store covers a prefix of it. Poison filler taints
  // the whole region when SROA promotes it to a scalar (partial defined bits
  // do not rescue a partially-poison integer), which licensed the optimizer
  // to replace a stored Failure payload with an unrelated value at any
  // optimizing level (the question_generic_diff mixed-width miscompile). Zero
  // bytes are defined under any partial overwrite; the cost is only lost
  // UB-detection freedom for reads of genuinely uninitialized storage.
  return llvm::Constant::getNullValue(context.GetType(inst.type_id));
}

static auto EmitAsConstant(ConstantContext& context, SemIR::VarStorage inst)
    -> llvm::Constant* {
  if (!inst.pattern_id.has_value()) {
    // This constant is a placeholder and should not be used by lowering.
    return nullptr;
  }
  // Create the corresponding global variable declaration.
  return context.BuildGlobalVariableDecl(inst);
}

// Tries to emit an LLVM constant value for this constant instruction. Centrally
// handles some common cases and then dispatches to the relevant EmitAsConstant
// overload based on the type of the instruction for the remaining cases.
template <typename InstT>
static auto MaybeEmitAsConstant(ConstantContext& context, InstT inst)
    -> llvm::Constant* {
  if constexpr (InstT::Kind.constant_kind() == SemIR::InstConstantKind::Never ||
                InstT::Kind.constant_kind() ==
                    SemIR::InstConstantKind::Indirect ||
                InstT::Kind.constant_kind() ==
                    SemIR::InstConstantKind::SymbolicOnly ||
                InstT::Kind.constant_kind() ==
                    SemIR::InstConstantKind::TemplateOnly) {
    CARBON_FATAL("Unexpected constant instruction kind {0}", inst);
  } else if constexpr (!InstT::Kind.is_lowered()) {
    // This instruction has a constant value, but that constant value will never
    // be used by lowering.
    return nullptr;
  } else if constexpr (InstT::Kind.is_type() == SemIR::InstIsType::Always) {
    // All types are lowered to the same value.
    return context.GetTypeAsValue();
  } else {
    return EmitAsConstant(context, inst);
  }
}

auto LowerConstants(FileContext& file_context,
                    FileContext::LoweredConstantStore& constants) -> void {
  ConstantContext context(file_context, &constants);
  // Lower each constant in InstId order. This guarantees we lower the
  // dependencies of a constant before we lower the constant itself.
  for (auto [inst_id, const_id] :
       file_context.sem_ir().constant_values().enumerate()) {
    if (!const_id.has_value() || !const_id.is_concrete()) {
      // We are only interested in lowering concrete constants.
      continue;
    }
    auto defining_inst_id =
        file_context.sem_ir().constant_values().GetInstId(const_id);
    if (defining_inst_id != inst_id) {
      // This isn't the instruction that defines the constant.
      continue;
    }

    auto inst = file_context.sem_ir().insts().Get(inst_id);
    if (inst.type_id().has_value() &&
        !file_context.sem_ir().types().IsComplete(inst.type_id()) &&
        !IsRefCategory(SemIR::GetExprCategory(context.sem_ir(), inst_id))) {
      // If a non-reference constant doesn't have a complete type, that means we
      // imported it but didn't actually use it.
      continue;
    }

    context.SetCurrentConstantInstId(inst_id);

    llvm::Constant* value = nullptr;
    CARBON_KIND_SWITCH(inst) {
#define CARBON_SEM_IR_INST_KIND(Name)                 \
  case CARBON_KIND(SemIR::Name const_inst): {         \
    value = MaybeEmitAsConstant(context, const_inst); \
    break;                                            \
  }
#include "toolchain/sem_ir/inst_kind.def"
    }

    constants.Set(inst_id, value);
  }
}

}  // namespace Carbon::Lower
