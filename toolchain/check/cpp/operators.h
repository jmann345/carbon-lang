// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_CPP_OPERATORS_H_
#define CARBON_TOOLCHAIN_CHECK_CPP_OPERATORS_H_

#include <cstdint>

#include "clang/Basic/OperatorKinds.h"
#include "llvm/ADT/SmallVector.h"
#include "toolchain/check/context.h"
#include "toolchain/check/core_identifier.h"
#include "toolchain/check/operator.h"
#include "toolchain/sem_ir/ids.h"

namespace Carbon::Check {

// Looks up the given operator in the Clang AST generated when importing C++
// code using argument dependent lookup (ADL) and return overload set
// instruction.
auto LookupCppOperator(Context& context, SemIR::LocId loc_id, Operator op,
                       llvm::ArrayRef<SemIR::InstId> arg_ids) -> SemIR::InstId;

// Looks up the given operator in the Clang AST generated when importing C++
// code using argument dependent lookup (ADL) and return overload set
// instruction.
//
// This overload synthesises objects in an unevaluated context within the Clang
// AST based on the types it is provided: it performs
// `LookupCppOperatorRequiringCompleteOperands` with each operand as a
// `WitnessValue`.
auto LookupCppOperator(Context& context, SemIR::LocId loc_id, Operator op,
                       llvm::ArrayRef<SemIR::TypeId> arg_type_ids)
    -> SemIR::InstId;

// The value category that a type-based C++ operator lookup gives an operand.
enum class CppOperandCategory : uint8_t {
  // A non-const lvalue, as for the object that a `ref self` parameter binds.
  NonConstLValue,
  // A Carbon value: a `const` prvalue of a class type and a prvalue of any
  // other type, as a value argument of a call to C++ is modeled.
  Value,
  // An operand of a value-taking operator interface. Lookup can bind a
  // mutable rvalue reference to an independent var parameter, but must
  // not give a mutable reference to the borrowed value itself.
  WitnessValue,
  // A prvalue of the operand type as it maps to C++.
  AsMappedPRValue,
};

// An operand of a type-based C++ operator lookup.
struct CppOperatorOperand {
  SemIR::TypeId type_id;
  CppOperandCategory category;
};

// Looks up a C++ operator for one or two operands, each modeled with the value
// category that it names, after any reference is removed from the mapped type.
// The operand types are not completed here: an incomplete operand type is
// passed to overload resolution as it is, so a caller that requires complete
// types completes them first. Returns `None` if an operand type does not map to
// C++ or if no candidate is viable. Returns `ErrorInst::InstId` after
// diagnosing a deleted, ambiguous or unsupported operator. An inaccessible
// operator is diagnosed and still returned. If the best candidate is a built-in
// operator, returns what `TryBuildBuiltinOperator` builds; C++ has no built-in
// `=` candidate for a class left operand.
auto LookupCppOperatorForOperands(Context& context, SemIR::LocId loc_id,
                                  Operator op,
                                  llvm::ArrayRef<CppOperatorOperand> operands)
    -> SemIR::InstId;

// Completes each operand type, diagnosing one that cannot be completed and
// returning `ErrorInst::InstId`, and then performs
// `LookupCppOperatorForOperands`. An `ImplicitAs` or `As` operator is not yet
// supported and is diagnosed as a TODO.
auto LookupCppOperatorRequiringCompleteOperands(
    Context& context, SemIR::LocId loc_id, Operator op,
    llvm::ArrayRef<CppOperatorOperand> operands) -> SemIR::InstId;

// Returns whether the decl is an operator member function.
auto IsCppOperatorMethodDecl(clang::Decl* decl) -> bool;

// A `Core` interface and its member function that implements a C++ operator.
struct CoreOperatorMember {
  CoreIdentifier interface_name;
  CoreIdentifier op_name;
};

// Returns the `Core` interface members that implement the C++ operator
// `op_kind`: the arithmetic, bitwise, shift, comparison, compound assignment,
// increment, decrement and subscript operators. `-` has two, unary
// `Core.Negate` and binary `Core.SubWith`; the others have one or none.
auto GetCoreOperatorMembers(clang::OverloadedOperatorKind op_kind)
    -> llvm::SmallVector<CoreOperatorMember, 2>;

// Returns whether the specified instruction refers to a C++ constructor or
// non-operator method. If so, when mapping from a Carbon interface to a C++
// call, we pass a `self` parameter as the first argument instead.
auto IsCppConstructorOrNonMethod(Context& context, SemIR::InstId inst_id)
    -> bool;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CPP_OPERATORS_H_
