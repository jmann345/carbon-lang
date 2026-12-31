// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <algorithm>
#include <utility>
#include <vector>

#include "clang/AST/DeclCXX.h"
#include "common/raw_string_ostream.h"
#include "llvm/IR/Constants.h"
#include "llvm/IR/DataLayout.h"
#include "llvm/IR/DerivedTypes.h"
#include "llvm/IR/Function.h"
#include "llvm/IR/Intrinsics.h"
#include "llvm/IR/Type.h"
#include "llvm/IR/Value.h"
#include "llvm/Support/Casting.h"
#include "toolchain/lower/aggregate.h"
#include "toolchain/lower/function_context.h"
#include "toolchain/sem_ir/builtin_function_kind.h"
#include "toolchain/sem_ir/cpp_initializer_list.h"
#include "toolchain/sem_ir/function.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/import_ir.h"
#include "toolchain/sem_ir/thunk.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Lower {

// Get the predicate to use for an `icmp` instruction generated for the
// specified builtin.
static auto GetBuiltinICmpPredicate(SemIR::BuiltinFunctionKind builtin_kind,
                                    bool is_signed)
    -> llvm::CmpInst::Predicate {
  switch (builtin_kind) {
    case SemIR::BuiltinFunctionKind::IntEq:
    case SemIR::BuiltinFunctionKind::BoolEq:
      return llvm::CmpInst::ICMP_EQ;
    case SemIR::BuiltinFunctionKind::IntNeq:
    case SemIR::BuiltinFunctionKind::BoolNeq:
      return llvm::CmpInst::ICMP_NE;
    case SemIR::BuiltinFunctionKind::IntLess:
      return is_signed ? llvm::CmpInst::ICMP_SLT : llvm::CmpInst::ICMP_ULT;
    case SemIR::BuiltinFunctionKind::IntLessEq:
      return is_signed ? llvm::CmpInst::ICMP_SLE : llvm::CmpInst::ICMP_ULE;
    case SemIR::BuiltinFunctionKind::IntGreater:
      return is_signed ? llvm::CmpInst::ICMP_SGT : llvm::CmpInst::ICMP_UGT;
    case SemIR::BuiltinFunctionKind::IntGreaterEq:
      return is_signed ? llvm::CmpInst::ICMP_SGE : llvm::CmpInst::ICMP_UGE;
    default:
      CARBON_FATAL("Unexpected builtin kind {0}", builtin_kind);
  }
}

// Get the predicate to use for an `fcmp` instruction generated for the
// specified builtin.
static auto GetBuiltinFCmpPredicate(SemIR::BuiltinFunctionKind builtin_kind)
    -> llvm::CmpInst::Predicate {
  switch (builtin_kind) {
    case SemIR::BuiltinFunctionKind::FloatEq:
      return llvm::CmpInst::FCMP_OEQ;
    case SemIR::BuiltinFunctionKind::FloatNeq:
      return llvm::CmpInst::FCMP_ONE;
    case SemIR::BuiltinFunctionKind::FloatLess:
      return llvm::CmpInst::FCMP_OLT;
    case SemIR::BuiltinFunctionKind::FloatLessEq:
      return llvm::CmpInst::FCMP_OLE;
    case SemIR::BuiltinFunctionKind::FloatGreater:
      return llvm::CmpInst::FCMP_OGT;
    case SemIR::BuiltinFunctionKind::FloatGreaterEq:
      return llvm::CmpInst::FCMP_OGE;
    default:
      CARBON_FATAL("Unexpected builtin kind {0}", builtin_kind);
  }
}

// Returns whether the specified instruction has a signed integer type.
static auto IsSignedInt(FunctionContext& context, SemIR::InstId int_id)
    -> bool {
  auto [file, type_id] = context.GetTypeIdOfInst(int_id);
  return file->types().IsSignedInt(type_id);
}

// Creates a zext or sext instruction depending on the signedness of the
// operand.
static auto CreateExt(FunctionContext& context, llvm::Value* value,
                      llvm::Type* type, bool is_signed,
                      const llvm::Twine& name = "") -> llvm::Value* {
  return is_signed ? context.builder().CreateSExt(value, type, name)
                   : context.builder().CreateZExt(value, type, name);
}

// Creates a zext, sext, or trunc instruction depending on the signedness of the
// operand.
static auto CreateExtOrTrunc(FunctionContext& context, llvm::Value* value,
                             llvm::Type* type, bool is_signed,
                             const llvm::Twine& name = "") -> llvm::Value* {
  return is_signed ? context.builder().CreateSExtOrTrunc(value, type, name)
                   : context.builder().CreateZExtOrTrunc(value, type, name);
}

// Create a integer bit shift for a call to a builtin bit shift function.
static auto CreateIntShift(FunctionContext& context,
                           llvm::Instruction::BinaryOps bin_op,
                           llvm::Value* lhs, llvm::Value* rhs) -> llvm::Value* {
  // Weirdly, LLVM requires the operands of bit shift operators to be of the
  // same type. We can always use the width of the LHS, because if the RHS
  // doesn't fit in that then the cast is out of range anyway. Zero-extending is
  // always fine because it's an error for the RHS to be negative.
  //
  // TODO: In a development build we should trap if the RHS is signed and
  // negative or greater than or equal to the number of bits in the left-hand
  // type.
  rhs = context.builder().CreateZExtOrTrunc(rhs, lhs->getType(), "rhs");
  return context.builder().CreateBinOp(bin_op, lhs, rhs);
}

// Handles a call to a builtin integer comparison operator.
static auto HandleIntComparison(FunctionContext& context, SemIR::InstId inst_id,
                                SemIR::BuiltinFunctionKind builtin_kind,
                                SemIR::InstId lhs_id, SemIR::InstId rhs_id)
    -> void {
  llvm::Value* lhs = context.GetValue(lhs_id);
  llvm::Value* rhs = context.GetValue(rhs_id);
  const auto* lhs_type = cast<llvm::IntegerType>(lhs->getType());
  const auto* rhs_type = cast<llvm::IntegerType>(rhs->getType());

  // We perform a signed comparison if either operand is signed.
  bool lhs_signed = IsSignedInt(context, lhs_id);
  bool rhs_signed = IsSignedInt(context, rhs_id);
  bool cmp_signed = lhs_signed || rhs_signed;

  // Compute the width for the comparison. This is the smallest width that
  // fits both types, after widening them to include a sign bit if
  // necessary.
  auto width_for_cmp = [&](const llvm::IntegerType* type, bool is_signed) {
    unsigned width = type->getBitWidth();
    if (!is_signed && cmp_signed) {
      // We're performing a signed comparison but this input is unsigned.
      // Widen it by at least one bit to provide a sign bit.
      ++width;
    }
    return width;
  };
  // TODO: This might be an awkward size, such as 33 or 65 bits, for a
  // signed/unsigned comparison. Would it be better to round this up to a
  // "nicer" bit width?
  unsigned cmp_width = std::max(width_for_cmp(lhs_type, lhs_signed),
                                width_for_cmp(rhs_type, rhs_signed));
  auto* cmp_type = llvm::IntegerType::get(context.llvm_context(), cmp_width);

  // Widen the operands as needed.
  lhs = CreateExt(context, lhs, cmp_type, lhs_signed, "lhs");
  rhs = CreateExt(context, rhs, cmp_type, rhs_signed, "rhs");

  context.SetLocal(
      inst_id,
      context.builder().CreateICmp(
          GetBuiltinICmpPredicate(builtin_kind, cmp_signed), lhs, rhs));
}

// Creates a binary operator for a call to a builtin for either that operation
// or the corresponding compound assignment.
static auto CreateBinaryOperatorForBuiltin(
    FunctionContext& context, SemIR::InstId inst_id,
    SemIR::BuiltinFunctionKind builtin_kind, llvm::Value* lhs, llvm::Value* rhs)
    -> llvm::Value* {
  // TODO: Consider setting this to true in the performance build mode if the
  // result type is a signed integer type.
  constexpr bool SignedOverflowIsUB = false;

  switch (builtin_kind) {
    case SemIR::BuiltinFunctionKind::IntSAdd:
    case SemIR::BuiltinFunctionKind::IntSAddAssign: {
      return context.builder().CreateAdd(lhs, rhs, "",
                                         /*HasNUW=*/false,
                                         /*HasNSW=*/SignedOverflowIsUB);
    }
    case SemIR::BuiltinFunctionKind::IntSSub:
    case SemIR::BuiltinFunctionKind::IntSSubAssign: {
      return context.builder().CreateSub(lhs, rhs, "",
                                         /*HasNUW=*/false,
                                         /*HasNSW=*/SignedOverflowIsUB);
    }
    case SemIR::BuiltinFunctionKind::IntSMul:
    case SemIR::BuiltinFunctionKind::IntSMulAssign: {
      return context.builder().CreateMul(lhs, rhs, "",
                                         /*HasNUW=*/false,
                                         /*HasNSW=*/SignedOverflowIsUB);
    }
    case SemIR::BuiltinFunctionKind::IntSDiv:
    case SemIR::BuiltinFunctionKind::IntSDivAssign: {
      return context.builder().CreateSDiv(lhs, rhs);
    }
    case SemIR::BuiltinFunctionKind::IntSMod:
    case SemIR::BuiltinFunctionKind::IntSModAssign: {
      return context.builder().CreateSRem(lhs, rhs);
    }
    case SemIR::BuiltinFunctionKind::IntUAdd:
    case SemIR::BuiltinFunctionKind::IntUAddAssign: {
      return context.builder().CreateAdd(lhs, rhs);
    }
    case SemIR::BuiltinFunctionKind::IntUSub:
    case SemIR::BuiltinFunctionKind::IntUSubAssign: {
      return context.builder().CreateSub(lhs, rhs);
    }
    case SemIR::BuiltinFunctionKind::IntUMul:
    case SemIR::BuiltinFunctionKind::IntUMulAssign: {
      return context.builder().CreateMul(lhs, rhs);
    }
    case SemIR::BuiltinFunctionKind::IntUDiv:
    case SemIR::BuiltinFunctionKind::IntUDivAssign: {
      return context.builder().CreateUDiv(lhs, rhs);
    }
    case SemIR::BuiltinFunctionKind::IntUMod:
    case SemIR::BuiltinFunctionKind::IntUModAssign: {
      return context.builder().CreateURem(lhs, rhs);
    }
    case SemIR::BuiltinFunctionKind::IntAnd:
    case SemIR::BuiltinFunctionKind::IntAndAssign: {
      return context.builder().CreateAnd(lhs, rhs);
    }
    case SemIR::BuiltinFunctionKind::IntOr:
    case SemIR::BuiltinFunctionKind::IntOrAssign: {
      return context.builder().CreateOr(lhs, rhs);
    }
    case SemIR::BuiltinFunctionKind::IntXor:
    case SemIR::BuiltinFunctionKind::IntXorAssign: {
      return context.builder().CreateXor(lhs, rhs);
    }
    case SemIR::BuiltinFunctionKind::IntLeftShift:
    case SemIR::BuiltinFunctionKind::IntLeftShiftAssign: {
      return CreateIntShift(context, llvm::Instruction::Shl, lhs, rhs);
    }
    case SemIR::BuiltinFunctionKind::IntRightShift:
    case SemIR::BuiltinFunctionKind::IntRightShiftAssign: {
      // TODO: Split each of these builtins into separate signed and unsigned
      // builtins rather than working out here whether we're performing an
      // arithmetic or logical shift.
      auto lhs_id = context.sem_ir().inst_blocks().Get(
          context.sem_ir().insts().GetAs<SemIR::Call>(inst_id).args_id)[0];
      auto [lhs_type_file, lhs_type_id] = context.GetTypeIdOfInst(lhs_id);
      return CreateIntShift(context,
                            lhs_type_file->types().IsSignedInt(lhs_type_id)
                                ? llvm::Instruction::AShr
                                : llvm::Instruction::LShr,
                            lhs, rhs);
    }
    case SemIR::BuiltinFunctionKind::FloatAdd:
    case SemIR::BuiltinFunctionKind::FloatAddAssign: {
      return context.builder().CreateFAdd(lhs, rhs);
    }
    case SemIR::BuiltinFunctionKind::FloatSub:
    case SemIR::BuiltinFunctionKind::FloatSubAssign: {
      return context.builder().CreateFSub(lhs, rhs);
    }
    case SemIR::BuiltinFunctionKind::FloatMul:
    case SemIR::BuiltinFunctionKind::FloatMulAssign: {
      return context.builder().CreateFMul(lhs, rhs);
    }
    case SemIR::BuiltinFunctionKind::FloatDiv:
    case SemIR::BuiltinFunctionKind::FloatDivAssign: {
      return context.builder().CreateFDiv(lhs, rhs);
    }
    default: {
      CARBON_FATAL("Unexpected binary operator {0}", builtin_kind);
    }
  }
}

// Handles a call to `cpp.std.initializer_list.make`.
static auto StoreArrayAsStdInitializerList(FunctionContext& context,
                                           SemIR::InstId init_list_id,
                                           SemIR::InstId array_inst_id)
    -> void {
  // Extract the bound from the array type.
  auto [array_type_file, array_type_id] =
      context.GetTypeIdOfInst(array_inst_id);
  auto array_type = array_type_file->types().GetAs<SemIR::ArrayType>(
      array_type_file->types().GetObjectRepr(array_type_id));
  auto array_bound = array_type_file->GetZExtIntValue(array_type.bound_id);
  CARBON_CHECK(array_bound, "Array type with non-constant bound");

  // Store the array pointer in the first element of the initializer list.
  auto* array_ptr = context.GetValue(array_inst_id);
  auto* begin_ptr =
      GetAggregateElement(context, init_list_id, SemIR::ElementIndex(0),
                          SemIR::InstId::None, "init_list.begin");
  context.builder().CreateStore(array_ptr, begin_ptr);

  // Store the end or size to the second element, depending on the layout.
  auto init_list_type = context.GetTypeIdOfInst(init_list_id);
  switch (auto layout = SemIR::GetStdInitializerListLayout(
              *init_list_type.file, init_list_type.type_id);
          layout.kind) {
    case SemIR::StdInitializerListLayout::None: {
      CARBON_FATAL("Unrecognized initializer list");
      break;
    }

    case SemIR::StdInitializerListLayout::PointerPointer: {
      auto* end_ptr =
          GetAggregateElement(context, init_list_id, SemIR::ElementIndex(1),
                              SemIR::InstId::None, "init_list.end");
      auto* array_end_ptr = context.builder().CreateConstInBoundsGEP1_32(
          context.GetTypeOfInst(array_inst_id), array_ptr, 1, "array.end");
      context.builder().CreateStore(array_end_ptr, end_ptr);
      break;
    }

    case SemIR::StdInitializerListLayout::PointerInt: {
      auto* size_ptr =
          GetAggregateElement(context, init_list_id, SemIR::ElementIndex(1),
                              SemIR::InstId::None, "init_list.size");
      context.builder().CreateStore(
          llvm::ConstantInt::get(
              context.GetType(FunctionContext::TypeInFile{
                  .file = &context.sem_ir(), .type_id = layout.size_type_id}),
              *array_bound),
          size_ptr);
      break;
    }
  }
}

// Handles a call to a builtin function.
static auto HandleBuiltinCall(FunctionContext& context, SemIR::InstId inst_id,
                              SemIR::BuiltinFunctionKind builtin_kind,
                              llvm::ArrayRef<SemIR::InstId> arg_ids) -> void {
  // TODO: Consider setting this to true in the performance build mode if the
  // result type is a signed integer type.
  constexpr bool SignedOverflowIsUB = false;

  // TODO: Move the instruction names here into InstNamer.
  switch (builtin_kind) {
    case SemIR::BuiltinFunctionKind::None:
      CARBON_FATAL("No callee in function call.");

    case SemIR::BuiltinFunctionKind::NoOp:
      return;

    case SemIR::BuiltinFunctionKind::MakeUninitialized: {
      context.SetLocal(inst_id,
                       llvm::PoisonValue::get(context.GetTypeOfInst(inst_id)));
      return;
    }

    case SemIR::BuiltinFunctionKind::PrimitiveCopy: {
      // A `PrimitiveCopy` call carries the return slot as the trailing arg
      // whenever the call was *built* with one (`PrimitiveCopy` declares
      // exactly one parameter, so two args means a slot). That includes calls
      // built against a symbolic `T: Core.Copy` in a generic body: the
      // dependent init repr forces a slot even when the specific being lowered
      // binds `T` to a by-copy type like `i32`. So arity alone cannot pick the
      // lowering — dispatch on the CONCRETE type's init repr, the same
      // discriminator the initialization consumers use
      // (`FunctionContext::InitializeStorage`'s switch, function_context.cpp).
      //
      // InPlace (e.g. a pointer-rep payload-carrying choice): initialize
      // the slot here — `CopyValue(type, source, dest)` memcpys the object
      // repr by way of `CopyObject` — and forward the slot as the call's
      // value, per the `CppStdInitializerListMake` arm below. Consumers
      // then treat the initialization as already done (the InPlace arm of
      // `InitializeStorage` emits nothing for a non-constant source).
      //
      // Otherwise (ByCopy/None, including monomorphized copy-rep specifics):
      // the call's value is the source value, and the consumer's
      // `InitializeStorage` (ByCopy arm, `CopyValue` -> `StoreObject`) performs
      // the store into the destination storage itself; the unused slot arg
      // needs no store here. Setting the slot pointer as the call's value
      // instead would hand a pointer to value-expecting consumers
      // (`StoreObject`'s `value->getType() == llvm_type` CHECK).
      auto type = context.GetTypeIdOfInst(arg_ids[0]);
      if (arg_ids.size() == 2 &&
          context.GetInitRepr(type).kind == SemIR::InitRepr::InPlace) {
        context.CopyValue(type, arg_ids[0], arg_ids[1]);
        context.SetLocal(inst_id, context.GetValue(arg_ids[1]));
        return;
      }
      context.SetLocal(inst_id, context.GetValue(arg_ids[0]));
      return;
    }

    case SemIR::BuiltinFunctionKind::PrimitiveAssign: {
      // Store the value of the second argument in the object that the first
      // refers to (docs/design/assignment.md, "Built-in types"). This is the
      // copy that an `assign` instruction of the same type performs
      // (`FunctionContext::InitializeStorage`, the `ByCopy` arm).
      context.CopyValue(context.GetTypeIdOfInst(arg_ids[0]), arg_ids[1],
                        arg_ids[0]);
      // TODO: Add a helper to get a "no value representation" value.
      context.SetLocal(inst_id,
                       llvm::PoisonValue::get(context.GetTypeOfInst(inst_id)));
      return;
    }

    case SemIR::BuiltinFunctionKind::TransferObject: {
      context.CopyObject(context.GetTypeIdOfInst(arg_ids[0]),
                         context.GetValue(arg_ids[0]),
                         context.GetValue(arg_ids[1]));
      context.SetLocal(inst_id,
                       llvm::PoisonValue::get(context.GetTypeOfInst(inst_id)));
      return;
    }

    case SemIR::BuiltinFunctionKind::PrintChar: {
      auto* i32_type = llvm::IntegerType::getInt32Ty(context.llvm_context());
      llvm::Value* arg_value = context.builder().CreateSExtOrTrunc(
          context.GetValue(arg_ids[0]), i32_type);
      auto putchar = context.llvm_module().getOrInsertFunction(
          "putchar", i32_type, i32_type);
      auto* result = context.builder().CreateCall(putchar, {arg_value});
      context.SetLocal(inst_id, context.builder().CreateSExtOrTrunc(
                                    result, context.GetTypeOfInst(inst_id)));
      return;
    }

    case SemIR::BuiltinFunctionKind::PrintInt: {
      auto* i32_type = llvm::IntegerType::getInt32Ty(context.llvm_context());
      auto* ptr_type = llvm::PointerType::get(context.llvm_context(), 0);
      auto* printf_type = llvm::FunctionType::get(i32_type, {ptr_type},
                                                  /*isVarArg=*/true);
      llvm::FunctionCallee printf =
          context.llvm_module().getOrInsertFunction("printf", printf_type);

      llvm::Value* format_string = context.printf_int_format_string();
      llvm::Value* arg_value = context.builder().CreateSExtOrTrunc(
          context.GetValue(arg_ids[0]), i32_type);
      context.SetLocal(inst_id, context.builder().CreateCall(
                                    printf, {format_string, arg_value}));
      return;
    }

    case SemIR::BuiltinFunctionKind::ReadChar: {
      auto* i32_type = llvm::IntegerType::getInt32Ty(context.llvm_context());
      auto getchar =
          context.llvm_module().getOrInsertFunction("getchar", i32_type);
      auto* result = context.builder().CreateCall(getchar, {});
      context.SetLocal(inst_id, context.builder().CreateSExtOrTrunc(
                                    result, context.GetTypeOfInst(inst_id)));
      return;
    }

    case SemIR::BuiltinFunctionKind::StringAt: {
      auto string_inst_id = arg_ids[0];
      auto* string_arg = context.GetValue(string_inst_id);

      auto string_type_id = context.GetTypeIdOfInst(string_inst_id);
      auto* string_type = context.GetType(string_type_id);
      auto* string_value =
          context.builder().CreateLoad(string_type, string_arg, "string.load");

      auto* string_ptr_field =
          context.builder().CreateExtractValue(string_value, {0}, "string.ptr");

      auto* index_value = context.GetValue(arg_ids[1]);

      auto* char_ptr = context.builder().CreateInBoundsGEP(
          llvm::Type::getInt8Ty(context.llvm_context()), string_ptr_field,
          index_value, "string.char_ptr");

      auto* char_i8 = context.builder().CreateLoad(
          llvm::Type::getInt8Ty(context.llvm_context()), char_ptr,
          "string.char");

      context.SetLocal(inst_id, context.builder().CreateZExt(
                                    char_i8, context.GetTypeOfInst(inst_id),
                                    "string.char.zext"));
      return;
    }

    case SemIR::BuiltinFunctionKind::TypeAnd: {
      context.SetLocal(inst_id, context.GetTypeAsValue());
      return;
    }

    case SemIR::BuiltinFunctionKind::ArrayMakeType:
    case SemIR::BuiltinFunctionKind::BoolMakeType:
    case SemIR::BuiltinFunctionKind::CharLiteralMakeType:
    case SemIR::BuiltinFunctionKind::FloatLiteralMakeType:
    case SemIR::BuiltinFunctionKind::FloatMakeType:
    case SemIR::BuiltinFunctionKind::FormMakeType:
    case SemIR::BuiltinFunctionKind::IntLiteralMakeType:
    case SemIR::BuiltinFunctionKind::IntMakeTypeSigned:
    case SemIR::BuiltinFunctionKind::IntMakeTypeUnsigned:
    case SemIR::BuiltinFunctionKind::MaybeUnformedMakeType:
      context.SetLocal(inst_id, context.GetTypeAsValue());
      return;

    case SemIR::BuiltinFunctionKind::IntConvertChar:
    case SemIR::BuiltinFunctionKind::IntConvert: {
      context.SetLocal(inst_id,
                       CreateExtOrTrunc(context, context.GetValue(arg_ids[0]),
                                        context.GetTypeOfInst(inst_id),
                                        IsSignedInt(context, arg_ids[0])));
      return;
    }
    case SemIR::BuiltinFunctionKind::IntConvertFloat: {
      auto* operand = context.GetValue(arg_ids[0]);
      auto* dest_type = context.GetTypeOfInst(inst_id);
      bool is_signed = IsSignedInt(context, arg_ids[0]);
      context.SetLocal(
          inst_id, is_signed
                       ? context.builder().CreateSIToFP(operand, dest_type)
                       : context.builder().CreateUIToFP(operand, dest_type));
      return;
    }
    case SemIR::BuiltinFunctionKind::FloatConvert: {
      auto* operand = context.GetValue(arg_ids[0]);
      auto* dest_type = context.GetTypeOfInst(inst_id);
      context.SetLocal(inst_id,
                       context.builder().CreateFPCast(operand, dest_type));
      return;
    }
    case SemIR::BuiltinFunctionKind::FloatConvertInt: {
      auto* operand = context.GetValue(arg_ids[0]);
      auto* dest_type = context.GetTypeOfInst(inst_id);
      bool is_signed = IsSignedInt(context, inst_id);
      context.SetLocal(
          inst_id, is_signed
                       ? context.builder().CreateFPToSI(operand, dest_type)
                       : context.builder().CreateFPToUI(operand, dest_type));
      return;
    }

    case SemIR::BuiltinFunctionKind::IntSNegate: {
      // Lower `-x` as `0 - x`.
      auto* operand = context.GetValue(arg_ids[0]);
      context.SetLocal(
          inst_id,
          context.builder().CreateSub(
              llvm::ConstantInt::getNullValue(operand->getType()), operand, "",
              /*HasNUW=*/false,
              /*HasNSW=*/SignedOverflowIsUB));
      return;
    }
    case SemIR::BuiltinFunctionKind::IntUNegate: {
      // Lower `-x` as `0 - x`.
      auto* operand = context.GetValue(arg_ids[0]);
      context.SetLocal(
          inst_id,
          context.builder().CreateSub(
              llvm::ConstantInt::getNullValue(operand->getType()), operand));
      return;
    }
    case SemIR::BuiltinFunctionKind::IntComplement: {
      // Lower `^x` as `-1 ^ x`.
      auto* operand = context.GetValue(arg_ids[0]);
      context.SetLocal(
          inst_id,
          context.builder().CreateXor(
              llvm::ConstantInt::getSigned(operand->getType(), -1), operand));
      return;
    }
    case SemIR::BuiltinFunctionKind::IntSAdd:
    case SemIR::BuiltinFunctionKind::IntSSub:
    case SemIR::BuiltinFunctionKind::IntSMul:
    case SemIR::BuiltinFunctionKind::IntSDiv:
    case SemIR::BuiltinFunctionKind::IntSMod:
    case SemIR::BuiltinFunctionKind::IntUAdd:
    case SemIR::BuiltinFunctionKind::IntUSub:
    case SemIR::BuiltinFunctionKind::IntUMul:
    case SemIR::BuiltinFunctionKind::IntUDiv:
    case SemIR::BuiltinFunctionKind::IntUMod:
    case SemIR::BuiltinFunctionKind::IntAnd:
    case SemIR::BuiltinFunctionKind::IntOr:
    case SemIR::BuiltinFunctionKind::IntXor:
    case SemIR::BuiltinFunctionKind::IntLeftShift:
    case SemIR::BuiltinFunctionKind::IntRightShift:
    case SemIR::BuiltinFunctionKind::FloatAdd:
    case SemIR::BuiltinFunctionKind::FloatSub:
    case SemIR::BuiltinFunctionKind::FloatMul:
    case SemIR::BuiltinFunctionKind::FloatDiv: {
      context.SetLocal(inst_id, CreateBinaryOperatorForBuiltin(
                                    context, inst_id, builtin_kind,
                                    context.GetValue(arg_ids[0]),
                                    context.GetValue(arg_ids[1])));
      return;
    }
    case SemIR::BuiltinFunctionKind::IntSAddAssign:
    case SemIR::BuiltinFunctionKind::IntSSubAssign:
    case SemIR::BuiltinFunctionKind::IntSMulAssign:
    case SemIR::BuiltinFunctionKind::IntSDivAssign:
    case SemIR::BuiltinFunctionKind::IntSModAssign:
    case SemIR::BuiltinFunctionKind::IntUAddAssign:
    case SemIR::BuiltinFunctionKind::IntUSubAssign:
    case SemIR::BuiltinFunctionKind::IntUMulAssign:
    case SemIR::BuiltinFunctionKind::IntUDivAssign:
    case SemIR::BuiltinFunctionKind::IntUModAssign:
    case SemIR::BuiltinFunctionKind::IntAndAssign:
    case SemIR::BuiltinFunctionKind::IntOrAssign:
    case SemIR::BuiltinFunctionKind::IntXorAssign:
    case SemIR::BuiltinFunctionKind::IntLeftShiftAssign:
    case SemIR::BuiltinFunctionKind::IntRightShiftAssign:
    case SemIR::BuiltinFunctionKind::FloatAddAssign:
    case SemIR::BuiltinFunctionKind::FloatSubAssign:
    case SemIR::BuiltinFunctionKind::FloatMulAssign:
    case SemIR::BuiltinFunctionKind::FloatDivAssign: {
      auto* lhs_ptr = context.GetValue(arg_ids[0]);
      auto lhs_type = context.GetTypeIdOfInst(arg_ids[0]);
      auto* lhs_value = context.LoadObject(lhs_type, lhs_ptr);
      auto* result = CreateBinaryOperatorForBuiltin(
          context, inst_id, builtin_kind, lhs_value,
          context.GetValue(arg_ids[1]));
      context.StoreObject(lhs_type, result, lhs_ptr);
      // TODO: Add a helper to get a "no value representation" value.
      context.SetLocal(inst_id,
                       llvm::PoisonValue::get(context.GetTypeOfInst(inst_id)));
      return;
    }
    case SemIR::BuiltinFunctionKind::IntEq:
    case SemIR::BuiltinFunctionKind::IntNeq:
    case SemIR::BuiltinFunctionKind::IntLess:
    case SemIR::BuiltinFunctionKind::IntLessEq:
    case SemIR::BuiltinFunctionKind::IntGreater:
    case SemIR::BuiltinFunctionKind::IntGreaterEq:
    case SemIR::BuiltinFunctionKind::BoolEq:
    case SemIR::BuiltinFunctionKind::BoolNeq: {
      HandleIntComparison(context, inst_id, builtin_kind, arg_ids[0],
                          arg_ids[1]);
      return;
    }
    case SemIR::BuiltinFunctionKind::FloatNegate: {
      context.SetLocal(
          inst_id, context.builder().CreateFNeg(context.GetValue(arg_ids[0])));
      return;
    }
    case SemIR::BuiltinFunctionKind::FloatEq:
    case SemIR::BuiltinFunctionKind::FloatNeq:
    case SemIR::BuiltinFunctionKind::FloatLess:
    case SemIR::BuiltinFunctionKind::FloatLessEq:
    case SemIR::BuiltinFunctionKind::FloatGreater:
    case SemIR::BuiltinFunctionKind::FloatGreaterEq: {
      context.SetLocal(inst_id, context.builder().CreateFCmp(
                                    GetBuiltinFCmpPredicate(builtin_kind),
                                    context.GetValue(arg_ids[0]),
                                    context.GetValue(arg_ids[1])));
      return;
    }

    case SemIR::BuiltinFunctionKind::CharLiteralAdd:
    case SemIR::BuiltinFunctionKind::CharLiteralConvertChar:
    case SemIR::BuiltinFunctionKind::CharLiteralConvertInt:
    case SemIR::BuiltinFunctionKind::CharLiteralEq:
    case SemIR::BuiltinFunctionKind::CharLiteralGreater:
    case SemIR::BuiltinFunctionKind::CharLiteralGreaterEq:
    case SemIR::BuiltinFunctionKind::CharLiteralLess:
    case SemIR::BuiltinFunctionKind::CharLiteralLessEq:
    case SemIR::BuiltinFunctionKind::CharLiteralNeq:
    case SemIR::BuiltinFunctionKind::CharLiteralSubChar:
    case SemIR::BuiltinFunctionKind::CharLiteralSubInt:
    case SemIR::BuiltinFunctionKind::FloatConvertChecked:
    case SemIR::BuiltinFunctionKind::IntAddCharLiteral:
    case SemIR::BuiltinFunctionKind::IntConvertCharLiteral:
    case SemIR::BuiltinFunctionKind::IntConvertChecked:
    case SemIR::BuiltinFunctionKind::IntConvertFloatChecked: {
      // TODO: Check this statically.
      CARBON_CHECK(builtin_kind.IsCompTimeOnlyCall(context.specific_sem_ir(),
                                                   context.specific_id(),
                                                   context.sem_ir(), inst_id));
      CARBON_FATAL("Missing constant value for call to comptime-only function");
    }

    case SemIR::BuiltinFunctionKind::PointerMakeNull: {
      context.SetLocal(inst_id,
                       llvm::ConstantPointerNull::get(
                           llvm::PointerType::get(context.llvm_context(),
                                                  /*AddressSpace=*/0)));
      return;
    }

    case SemIR::BuiltinFunctionKind::PointerIsNull: {
      context.SetLocal(inst_id, context.builder().CreateIsNull(
                                    context.GetValue(arg_ids[0])));
      return;
    }

    case SemIR::BuiltinFunctionKind::PointerEq: {
      context.SetLocal(inst_id, context.builder().CreateICmpEQ(
                                    context.GetValue(arg_ids[0]),
                                    context.GetValue(arg_ids[1])));
      return;
    }

    case SemIR::BuiltinFunctionKind::PointerNeq: {
      context.SetLocal(inst_id, context.builder().CreateICmpNE(
                                    context.GetValue(arg_ids[0]),
                                    context.GetValue(arg_ids[1])));
      return;
    }

    case SemIR::BuiltinFunctionKind::PointerUnsafeConvert: {
      context.SetLocal(inst_id, context.GetValue(arg_ids[0]));
      return;
    }

    case SemIR::BuiltinFunctionKind::PointerOffset: {
      // The address of the element `n` positions after `*p`. The element type
      // is the pointee of the argument's pointer type, lowered as an array's
      // element type is. The checker completes the pointee at the call
      // (`RequireBuiltinCallPointeeComplete`, check/call.cpp).
      auto* elem_type = context.GetArrayElementType(
          context.GetTypeIdOfInst(arg_ids[0]).GetPointeeType());
      auto* i64_type = llvm::IntegerType::getInt64Ty(context.llvm_context());
      llvm::Value* offset = context.builder().CreateSExtOrTrunc(
          context.GetValue(arg_ids[1]), i64_type);
      context.SetLocal(inst_id, context.builder().CreateInBoundsGEP(
                                    elem_type, context.GetValue(arg_ids[0]),
                                    offset, "ptr.offset"));
      return;
    }

    case SemIR::BuiltinFunctionKind::FailStop: {
      // Write the message to stderr, then abort. The `str` value is loaded as
      // `StringAt` does above, and `write` is declared with the signature the
      // `Core.Result` entry-point epilogue uses (lower/handle.cpp), so both
      // sites share one module-level declaration. No terminator is emitted
      // here: `abort` is `noreturn`, and the checker's own branch after the
      // enclosing `if` body terminates the block.
      auto string_inst_id = arg_ids[0];
      auto* string_type =
          context.GetType(context.GetTypeIdOfInst(string_inst_id));
      auto* string_value = context.builder().CreateLoad(
          string_type, context.GetValue(string_inst_id), "fail_stop.load");
      auto* message_ptr = context.builder().CreateExtractValue(
          string_value, {0}, "fail_stop.ptr");
      auto* message_size = context.builder().CreateExtractValue(
          string_value, {1}, "fail_stop.size");

      auto* i32_type = llvm::IntegerType::getInt32Ty(context.llvm_context());
      auto* i64_type = llvm::IntegerType::getInt64Ty(context.llvm_context());
      auto* ptr_type = llvm::PointerType::get(context.llvm_context(), 0);
      llvm::FunctionCallee write = context.llvm_module().getOrInsertFunction(
          "write", i64_type, i32_type, ptr_type, i64_type);
      context.builder().CreateCall(
          write, {llvm::ConstantInt::get(i32_type, 2), message_ptr,
                  context.builder().CreateSExtOrTrunc(message_size, i64_type)});

      llvm::FunctionCallee abort_fn = context.llvm_module().getOrInsertFunction(
          "abort", llvm::Type::getVoidTy(context.llvm_context()));
      llvm::cast<llvm::Function>(abort_fn.getCallee())->setDoesNotReturn();
      context.builder().CreateCall(abort_fn);
      // TODO: Add a helper to get a "no value representation" value.
      context.SetLocal(inst_id,
                       llvm::PoisonValue::get(context.GetTypeOfInst(inst_id)));
      return;
    }

    case SemIR::BuiltinFunctionKind::HeapAllocate: {
      // `malloc(count * sizeof(T))`. The `generic T` of the declaration is not
      // a call parameter, so the only argument is the count. The element type
      // comes from the RESULT type, which in the prelude is the adapter class
      // `Core.MaybeUnformed(T*)`: unwrap the adapters to the
      // `MaybeUnformedType`, then take the pointee of its inner pointer type.
      CARBON_CHECK(arg_ids.size() == 1,
                   "`heap.allocate` takes only the element count");
      auto result_type = context.GetTypeIdOfInst(inst_id);
      const auto& result_types = result_type.file->types();
      auto maybe_unformed = result_types.TryGetAs<SemIR::MaybeUnformedType>(
          result_types.GetTransitiveAdaptedType(result_type.type_id));
      CARBON_CHECK(maybe_unformed,
                   "`heap.allocate` result is not a `MaybeUnformed(T*)`: {0}",
                   result_type.type_id);
      auto pointer_type_id =
          result_types.GetTypeIdForTypeInstId(maybe_unformed->inner_id);
      FunctionContext::TypeInFile pointee_type = {
          .file = result_type.file,
          .type_id = result_type.file->GetPointeeType(pointer_type_id)};
      // The checker completes the pointee at the call
      // (`RequireBuiltinCallPointeeComplete`, check/call.cpp).
      auto* elem_type = context.GetArrayElementType(pointee_type);
      auto* i64_type = llvm::IntegerType::getInt64Ty(context.llvm_context());
      llvm::Value* count = context.builder().CreateSExtOrTrunc(
          context.GetValue(arg_ids[0]), i64_type);
      uint64_t elem_size = context.llvm_module()
                               .getDataLayout()
                               .getTypeAllocSize(elem_type)
                               .getFixedValue();
      // `count * sizeof(T)` with the wrap detected: a count whose byte size
      // does not fit in `i64` must fail the allocation, not shrink it to the
      // wrapped size and let the caller's fill loop write past the block. The
      // overflow bit joins the null-`malloc` path (a null result), which the
      // prelude turns into the "heap allocation failed" fail-stop
      // (core/prelude/types/buf.carbon `Make`).
      llvm::Value* mul = context.builder().CreateBinaryIntrinsic(
          llvm::Intrinsic::umul_with_overflow, count,
          llvm::ConstantInt::get(i64_type, elem_size), {}, "heap.bytes.mul");
      llvm::Value* bytes =
          context.builder().CreateExtractValue(mul, {0}, "heap.bytes");
      llvm::Value* overflow =
          context.builder().CreateExtractValue(mul, {1}, "heap.bytes.overflow");
      // `malloc(0)` may return null; a zero-length or zero-sized request still
      // yields a unique non-null block.
      llvm::Value* is_zero = context.builder().CreateICmpEQ(
          bytes, llvm::ConstantInt::get(i64_type, 0), "heap.bytes.is_zero");
      bytes = context.builder().CreateSelect(
          is_zero, llvm::ConstantInt::get(i64_type, 1), bytes,
          "heap.bytes.nonzero");

      auto* ptr_type = llvm::PointerType::get(context.llvm_context(), 0);
      llvm::FunctionCallee malloc_fn =
          context.llvm_module().getOrInsertFunction("malloc", ptr_type,
                                                    i64_type);
      llvm::Value* block =
          context.builder().CreateCall(malloc_fn, {bytes}, "heap.block");
      context.SetLocal(inst_id,
                       context.builder().CreateSelect(
                           overflow, llvm::ConstantPointerNull::get(ptr_type),
                           block, "heap.result"));
      return;
    }

    case SemIR::BuiltinFunctionKind::HeapFree: {
      // `free(p)`.
      auto* ptr_type = llvm::PointerType::get(context.llvm_context(), 0);
      llvm::FunctionCallee free_fn = context.llvm_module().getOrInsertFunction(
          "free", llvm::Type::getVoidTy(context.llvm_context()), ptr_type);
      context.builder().CreateCall(free_fn, {context.GetValue(arg_ids[0])});
      // TODO: Add a helper to get a "no value representation" value.
      context.SetLocal(inst_id,
                       llvm::PoisonValue::get(context.GetTypeOfInst(inst_id)));
      return;
    }

    case SemIR::BuiltinFunctionKind::CppStdInitializerListMake: {
      // TODO: We assume that the initializer list uses an in-place initializing
      // representation, but we don't enforce that when type-checking the
      // builtin.
      StoreArrayAsStdInitializerList(context, arg_ids[1], arg_ids[0]);
      context.SetLocal(inst_id, context.GetValue(arg_ids[1]));
      return;
    }
  }

  CARBON_FATAL("Unsupported builtin call.");
}

// Returns whether a virtual call to `function` reads an Itanium-compatible C++
// vtable rather than a Carbon relative vtable. A class keeps its base's vtable
// layout, so this holds both for a C++ method and for a Carbon function of a
// class whose vtable comes from a C++ base.
static auto CallsThroughCppVtable(const SemIR::File& sem_ir,
                                  const SemIR::Function& function) -> bool {
  if (const auto* clang_decl =
          sem_ir.clang_decls().Lookup(function.first_decl_id());
      clang_decl && clang_decl->is_imported) {
    return true;
  }
  // Read the vtable in the file that defines the class, where it is a local
  // instruction rather than an import that may not have been loaded.
  auto [class_file, class_inst_id] = SemIR::GetCanonicalFileAndInstId(
      &sem_ir, sem_ir.name_scopes().Get(function.parent_scope_id).inst_id());
  auto class_decl =
      class_file->insts().TryGetAs<SemIR::ClassDecl>(class_inst_id);
  if (!class_decl) {
    return false;
  }
  const auto& class_info = class_file->classes().Get(class_decl->class_id);
  if (!class_info.vtable_decl_id.has_value()) {
    return false;
  }
  auto vtable_decl = class_file->insts().TryGetAs<SemIR::VtableDecl>(
      class_info.vtable_decl_id);
  if (!vtable_decl) {
    return false;
  }
  return !class_file->vtables()
              .Get(vtable_decl->vtable_id)
              .carbon_native_vtable;
}

// Returns whether the function being lowered is the C++ thunk of `callee`. C++
// reaches that thunk through the vtable, so its call to `callee` is direct.
static auto IsCallFromOwnCppThunk(FunctionContext& context,
                                  const SemIR::File& callee_file,
                                  const SemIR::Function& callee) -> bool {
  const auto& caller = context.specific_sem_ir().functions().Get(
      context.specific_sem_ir_function_id());
  auto cpp_thunk_id = caller.cpp_thunk_id();
  if (!cpp_thunk_id.has_value()) {
    return false;
  }
  auto thunk_callee_id =
      context.specific_sem_ir().thunks().Get(cpp_thunk_id).callee_id;
  return SemIR::GetCanonicalFileAndInstId(&context.specific_sem_ir(),
                                          thunk_callee_id) ==
         SemIR::GetCanonicalFileAndInstId(&callee_file, callee.first_decl_id());
}

// Returns whether `function` is a C++ destructor. Carbon calls one to destroy
// an object or a subobject whose type it knows, as C++ does for a member or a
// base, so the call is direct. Through the vtable, destroying a base subobject
// would call the derived class's destructor again. This assumes no caller
// destroys an object through a pointer to its base: `Core.SelfDestruct` on such
// an object now runs only the base's destructor, and a future `Delete` through
// a base pointer has to dispatch through the vtable instead.
static auto IsCppDestructor(const SemIR::File& sem_ir,
                            const SemIR::Function& function) -> bool {
  const auto* clang_decl =
      sem_ir.clang_decls().Lookup(function.first_decl_id());
  return clang_decl && clang_decl->is_imported &&
         llvm::isa<clang::CXXDestructorDecl>(clang_decl->key.decl);
}

// A base or a potentially overlapping member (including a union) can
// share its tail padding with another field. A complete-object constructor
// can overwrite that field or assume natural alignment on a packed member.
// For a selected constructor that Clang permits us to implement with a
// byte copy, use the data extent and the actual alignment of each pointer.
static auto TryEmitCppCopy(FunctionContext& context,
                           const SemIR::File& callee_file,
                           const SemIR::Function& function,
                           llvm::ArrayRef<SemIR::InstId> arg_ids) -> bool {
  auto thunk_id = function.cpp_thunk_id();
  if (!thunk_id.has_value() || arg_ids.size() != 2) {
    return false;
  }
  auto target_id = callee_file.thunks().Get(thunk_id).callee_id;
  const auto* decl = callee_file.clang_decls().Lookup(target_id);
  if (!decl || !decl->is_imported) {
    return false;
  }
  const auto* ctor = llvm::dyn_cast<clang::CXXConstructorDecl>(decl->key.decl);
  unsigned quals = 0;
  if (!ctor || ctor->getNumParams() != 1 || !ctor->isCopyConstructor(quals) ||
      quals != clang::Qualifiers::Const || !ctor->isTrivial() ||
      !ctor->isMemcpyEquivalentSpecialMember(ctor->getASTContext())) {
    return false;
  }
  const auto* record = ctor->getParent();

  // PerformCppThunkCall passes the const source address first and the
  // output address last. MarkInPlaceInit already names the result slot.
  auto output =
      context.sem_ir().insts().TryGetAs<SemIR::AddrOf>(arg_ids.back());
  if (!output) {
    return false;
  }
  auto type = context.GetTypeIdOfInst(output->lvalue_id);
  const auto& layout =
      type.file->types().GetCompleteTypeInfo(type.type_id).object_layout;
  if (!layout.has_value()) {
    return false;
  }
  auto* source = context.GetValue(arg_ids.front());
  auto* dest = context.GetValue(arg_ids.back());
  auto alignment = context.GetAlignment(type);
  if ((!layout.has_nontrivial_move || layout.tail_padding.bytes() == 0) &&
      context.GetAccessAlignment(source) >= alignment &&
      context.GetAccessAlignment(dest) >= alignment) {
    return false;
  }

  // An aggregate transfer of a volatile member must itself be volatile.
  context.CopyObject(type, source, dest,
                     /*is_volatile=*/record->hasVolatileMember());
  return true;
}

static auto HandleVirtualCall(FunctionContext& context,
                              llvm::ArrayRef<llvm::Value*> args,
                              const SemIR::File& function_file,
                              const SemIR::Function& function,
                              const FunctionInfo& function_info)
    -> llvm::CallInst* {
  // The object is the first parameter. The return slot, if there is one, is
  // passed before it.
  const auto* self_index =
      llvm::find(function_info.lowered_param_indices, SemIR::CallParamIndex(0));
  CARBON_CHECK(self_index != function_info.lowered_param_indices.end(),
               "Virtual functions must have a `self` parameter");
  auto* self = args[self_index - function_info.lowered_param_indices.begin()];
  auto* ptr_type =
      llvm::PointerType::get(context.llvm_context(), /*AddressSpace=*/0);
  // The vtable pointer is always at the start of the object in the Carbon
  // ABI, so a pointer to the object is a pointer to the vtable pointer - load
  // that to get a pointer to the vtable.
  // TODO: Handle the case in C++ interop where the vtable pointer isn't at
  // the start of the object.
  // TODO: Use `context.LoadObject`.
  auto* vtable = context.builder().CreateLoad(ptr_type, self, "vtable");
  auto* i32_type = llvm::IntegerType::getInt32Ty(context.llvm_context());
  auto* pointer_type =
      llvm::PointerType::get(context.llvm_context(), /* address space */ 0);
  llvm::Value* virtual_fn;
  if (CallsThroughCppVtable(function_file, function)) {
    // Use absolute vtables for clang interop - the itanium vtable contains
    // function pointers.
    auto* virtual_function_pointer_address = context.builder().CreateGEP(
        pointer_type, vtable,
        {llvm::ConstantInt::get(
            i32_type, static_cast<uint64_t>(function.virtual_index))});
    virtual_fn = context.builder().CreateLoad(
        pointer_type, virtual_function_pointer_address, "memptr.virtualfn");
  } else {
    // For Carbon, use Relative VTables as pioneered by Fuchsia:
    // https://llvm.org/devmtg/2021-11/slides/2021-RelativeVTablesinC.pdf
    // In this case, the vtable contains an offset from the vtable itself to the
    // function in question. This avoids the use of link-time relocations in the
    // vtable (making object files smaller, improving link time) - at the cost
    // of extra instructions to resolve the offset at the call-site.
    // This uses the `llvm.load.relative` intrinsic (
    // https://llvm.org/docs/LangRef.html#llvm-load-relative-intrinsic ) that
    // essentially does the arithmetic in one-shot: ptr + *(ptr + offset)
    virtual_fn = context.builder().CreateCall(
        llvm::Intrinsic::getOrInsertDeclaration(
            &context.llvm_module(), llvm::Intrinsic::load_relative, {i32_type}),
        {vtable,
         llvm::ConstantInt::get(
             i32_type, static_cast<uint64_t>(function.virtual_index) * 4)});
  }
  auto* call =
      context.builder().CreateCall(function_info.type, virtual_fn, args);
  // The calling convention of the return slot depends on this attribute, which
  // LLVM finds by itself only in a direct call.
  if (function_info.sret_type) {
    call->addParamAttr(0, llvm::Attribute::getWithStructRetType(
                              context.llvm_context(), function_info.sret_type));
  }
  return call;
}

// Returns the function that a call to `callee_id` calls in the specific being
// lowered, and the file that contains it.
static auto GetCalleeInSpecific(FunctionContext& context,
                                SemIR::InstId callee_id)
    -> std::pair<const SemIR::File*, SemIR::CalleeFunction> {
  auto pack_index = context.current_pack_index();
  if (!pack_index || !context.specific_id().has_value()) {
    return SemIR::GetCalleeAsFunction(context.sem_ir(), callee_id,
                                      context.specific_sem_ir(),
                                      context.specific_id());
  }

  // Within an iteration of a pack expansion, the callee is the one of that
  // iteration.
  if (auto bound_method = SemIR::TryGetCalleeAsBoundMethod(
          context.sem_ir(), callee_id, SemIR::SpecificId::None)) {
    callee_id = bound_method->function_decl_id;
  }
  auto [const_file, const_id] = GetConstantValueInSpecific(
      context.specific_sem_ir(), context.specific_id(), context.sem_ir(),
      callee_id, pack_index);
  auto const_inst_id = const_file->constant_values().GetInstIdIfValid(const_id);
  CARBON_CHECK(const_inst_id.has_value(), "Missing callee lowering call to {0}",
               context.sem_ir().insts().Get(callee_id));
  return {const_file, SemIR::GetCalleeAsFunction(*const_file, const_inst_id)};
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::Call inst) -> void {
  llvm::ArrayRef<SemIR::InstId> arg_ids =
      context.sem_ir().inst_blocks().Get(inst.args_id);

  // Find the callee that the call instruction was type-checked against. This
  // determines the meaning of the `arg_ids`.
  auto inst_callee_function =
      SemIR::GetCalleeAsFunction(context.sem_ir(), inst.callee_id);

  // Map to the callee in the specific. This might be in a different file than
  // the one we're currently lowering.
  auto [callee_file, callee_function] =
      GetCalleeInSpecific(context, inst.callee_id);

  const SemIR::Function& function =
      callee_file->functions().Get(callee_function.function_id);

  if (auto builtin_kind = function.GetBuiltinFunctionKind(*callee_file);
      builtin_kind != SemIR::BuiltinFunctionKind::None) {
    // A builtin call is expanded inline: no LLVM function for the callee
    // specific exists in the module, so its specific_id must not be recorded
    // in the coalescer's call list — it names a specific that is never
    // fingerprinted anywhere (and, for a cross-file callee, an id from a
    // foreign SpecificStore). The coalescer's refuse-absent gate would then
    // spuriously refuse every pair of callers differing only in such a
    // callee. Instead, fingerprint the builtin call by value in the common
    // fingerprint: the callee's identity (file + function, via the call
    // record with no specific) plus the builtin kind and the call's lowered
    // result type. The rest of the expansion's specific-dependent content is
    // hashed by the emission itself (`GetType`/`GetValueRepr`/value adds), so
    // two callers merge only when the expanded instructions agree.
    context.AddCallToCurrentFingerprint(callee_file->check_ir_id(),
                                        callee_function.function_id,
                                        SemIR::SpecificId::None);
    context.AddIntToCurrentFingerprint(builtin_kind.AsInt());
    // GetTypeOfInst adds the lowered result type to the fingerprint.
    context.GetTypeOfInst(inst_id);
    HandleBuiltinCall(context, inst_id, builtin_kind, arg_ids);
    return;
  }

  context.AddCallToCurrentFingerprint(callee_file->check_ir_id(),
                                      callee_function.function_id,
                                      callee_function.resolved_specific_id);

  if (TryEmitCppCopy(context, *callee_file, function, arg_ids)) {
    return;
  }

  // Get the function info for the callee. If the callee has incomplete types,
  // fall back to using the information from the call instruction.
  const auto& function_info =
      context.GetFileContext(callee_file)
          .GetOrCreateFunctionInfo(callee_function.function_id,
                                   callee_function.resolved_specific_id,
                                   &context.GetFileContext(&context.sem_ir()),
                                   inst_callee_function.function_id,
                                   inst_callee_function.resolved_specific_id);
  CARBON_CHECK(!function_info->inexact,
               "Attempting to emit call to inexact function: {0}",
               *function_info->llvm_function);

  // Lower args in the LLVM parameter order, rather than the SemIR parameter
  // order.
  std::vector<llvm::Value*> args;
  bool args_ok = true;
  // TODO: We should be able to use function_info->type unconditionally, but
  // that seems to sometimes have the wrong value for C++ thunks.
  auto* callee_type = function_info->llvm_function != nullptr
                          ? cast<llvm::FunctionType>(
                                function_info->llvm_function->getValueType())
                          : function_info->type;
  for (auto index : function_info->lowered_param_indices) {
    args.push_back(context.GetValue(arg_ids[index.index]));

    if (args.size() > callee_type->getNumParams() ||
        callee_type->getParamType(args.size() - 1) != args.back()->getType()) {
      args_ok = false;
    }
  }
  args_ok &= args.size() == callee_type->getNumParams();

  llvm::CallInst* call;
  if (function.virtual_index == -1 ||
      IsCallFromOwnCppThunk(context, *callee_file, function) ||
      IsCppDestructor(*callee_file, function)) {
    auto* llvm_callee = function_info->llvm_function;
    auto describe_call = [&] {
      RawStringOstream out;
      out << "call ";
      llvm_callee->printAsOperand(out);
      out << "(";
      llvm::ListSeparator sep;
      for (auto* arg : args) {
        out << sep;
        arg->printAsOperand(out);
      }
      out << ")\n";
      llvm_callee->print(out);
      return out.TakeStr();
    };
    CARBON_CHECK(args_ok, "Argument mismatch: {0}", describe_call());
    if (function.special_function_kind ==
        SemIR::Function::SpecialFunctionKind::CppFunctionPointerThunk) {
      llvm::ArrayRef<llvm::Value*> args_ref = args;
      llvm::Value* callee_ptr = args_ref.consume_front();
      call =
          context.builder().CreateCall(function_info->type, callee_ptr, args);
    } else {
      call = context.builder().CreateCall(callee_type, llvm_callee, args);
    }
  } else {
    call = HandleVirtualCall(context, args, *callee_file, function,
                             *function_info);
  }

  context.SetLocal(inst_id, call);
}

}  // namespace Carbon::Lower
