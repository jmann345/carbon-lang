// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_OPERATOR_H_
#define CARBON_TOOLCHAIN_CHECK_OPERATOR_H_

#include <cstdint>
#include <optional>

#include "toolchain/check/context.h"
#include "toolchain/check/core_identifier.h"
#include "toolchain/parse/node_ids.h"
#include "toolchain/sem_ir/ids.h"

namespace Carbon::Check {

struct Operator {
  CoreIdentifier interface_name;
  llvm::ArrayRef<SemIR::InstId> interface_args_ref = {};
  CoreIdentifier op_name = CoreIdentifier::Op;
};

// Checks and builds SemIR for a unary operator expression. For example,
// `*operand` or `operand*`.
//
// On failure, an ErrorInst is returned and a diagnostic is produced unless
// `diagnose` is false. It is incorrect to specify `diagnose` as false if the
// resulting ErrorInst may appear in the produced SemIR.
//
// If specified, `missing_impl_diagnostic` builds the diagnostic for a failed
// impl lookup for the operator in place of the generic missing-impl
// diagnostic, for a caller that can describe the failure in terms of its own
// operation, such as a conversion.
auto BuildUnaryOperator(Context& context, SemIR::LocId loc_id, Operator op,
                        SemIR::InstId operand_id, bool diagnose = true,
                        Diagnoser missing_impl_diagnostic = nullptr)
    -> SemIR::InstId;

// Checks and builds SemIR for a binary operator expression. For example,
// `lhs_id * rhs_id`.
//
// // On failure, an ErrorInst is returned and a diagnostic is produced unless
// `diagnose` is false. It is incorrect to specify `diagnose` as false if the
// resulting ErrorInst may appear in the produced SemIR.
//
// If specified, `missing_impl_diagnostic` builds the diagnostic for a failed
// impl lookup for the operator in place of the generic missing-impl
// diagnostic, for a caller that can describe the failure in terms of its own
// operation, such as a conversion.
auto BuildBinaryOperator(Context& context, SemIR::LocId loc_id, Operator op,
                         SemIR::InstId lhs_id, SemIR::InstId rhs_id,
                         bool diagnose = true,
                         Diagnoser missing_impl_diagnostic = nullptr)
    -> SemIR::InstId;

// The answer of `ProbeBinaryOperatorImpl`.
enum class OperatorImplProbe : int8_t {
  // The question has no answer here. Either it cannot be asked without
  // diagnosing (no such interface in `Core`, or one that is not a generic
  // interface over a single `type` parameter), and a dispatch through
  // `BuildBinaryOperator` then reports that exactly once. Or a type depends on
  // a template parameter: such an impl lookup is resolved when the template is
  // instantiated, where a failed lookup is an error and not an answer.
  NotAnswered,
  // Impl lookup found no impl.
  Missing,
  // Impl lookup found an impl.
  Found,
};

// Shared by indexing and simple assignment. Returns whether `self_type_id`
// implements `Core.<interface_name>(arg_type_id)`, from an impl lookup that
// does not diagnose.
//
// The probe emits no diagnostic and adds nothing to any block. Each call that
// reaches impl lookup leaves one unreferenced `lookup_impl_witness`
// instruction in the instruction store, as every impl lookup does, and a
// lookup that finds no impl is not cached. It also shares the dispatch's
// file-level footprint: the name lookup loads (or poisons) that name in the
// `Core` scope exactly as `BuildBinaryOperator` does. Callers therefore probe
// only where a dispatch through the interface could follow, and never for an
// erroneous operand, which `BuildBinaryOperator` rejects before any lookup. A
// name probed there that the dispatch then does not look up stays loaded all
// the same.
auto ProbeBinaryOperatorImpl(Context& context, SemIR::LocId loc_id,
                             CoreIdentifier interface_name,
                             SemIR::TypeId self_type_id,
                             SemIR::TypeId arg_type_id) -> OperatorImplProbe;

// Returns whether the impl that `self_type_id` uses for
// `Core.<interface_name>(arg_type_id)` is a blanket impl in `Core` whose self
// type is a bare binding, as in `impl forall [T: X] T as Y`. If `const_self`
// is set, the self type must instead be `const` of a bare binding, as in
// `const T as Y`. Like `ProbeBinaryOperatorImpl`, this adds nothing to any
// block. It passes `diagnose=false` to impl lookup, but a custom witness built
// during the lookup can still diagnose an incomplete `self_type_id`, so callers
// check that it is complete first. Returns false where
// `ProbeBinaryOperatorImpl` would not answer.
auto IsOperatorImplCoreBlanket(Context& context, SemIR::LocId loc_id,
                               CoreIdentifier interface_name,
                               SemIR::TypeId self_type_id,
                               SemIR::TypeId arg_type_id,
                               bool const_self = false) -> bool;

// Returns whether the destruction of an object of type `type_id` does nothing.
// It is not known to be so for a symbolic type. Returns nullopt after
// diagnosing a prelude without the interface that tells.
auto HasTrivialDestruction(Context& context, SemIR::LocId loc_id,
                           SemIR::TypeId type_id) -> std::optional<bool>;

// Returns whether an object of type `type_id` that is held by value needs a
// destructor call. Its bytes alone don't say so: a class that adapts `i32` is
// passed by copy and can still have a destructor. The kinds that never have one
// are left out first, so that a file without a prelude can use them. For a
// symbolic class, only a specific can tell, and the answer is true.
auto NeedsDestruction(Context& context, SemIR::LocId loc_id,
                      SemIR::TypeId type_id) -> bool;

// Builds `<object>.(Destroy.SelfDestruct)()`, converting adapters to their
// underlying types in the process.
auto BuildSelfDestructCall(Context& context, SemIR::InstId object_id)
    -> SemIR::InstId;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_OPERATOR_H_
