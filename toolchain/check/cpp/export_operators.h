// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_CPP_EXPORT_OPERATORS_H_
#define CARBON_TOOLCHAIN_CHECK_CPP_EXPORT_OPERATORS_H_

#include <optional>
#include <tuple>
#include <utility>

#include "clang/Basic/OperatorKinds.h"
#include "common/map.h"
#include "common/set.h"
#include "llvm/ADT/SmallVector.h"
#include "toolchain/check/context.h"
#include "toolchain/check/cpp/export.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace clang {
class CXXRecordDecl;
class DeclContext;
class EnumDecl;
class FunctionDecl;
class FunctionTemplateDecl;
class NamedDecl;
class Type;
}  // namespace clang

namespace Carbon::Check {

// The operators that a file has exported to C++.
struct ExportedOperators {
  // The C++ function of each operator that an impl has. It is null if there was
  // an error.
  Map<std::pair<SemIR::ImplId, clang::OverloadedOperatorKind>,
      clang::FunctionDecl*>
      functions;

  // The functions that are only declared.
  struct Undefined {
    SemIR::LocId loc_id;
    ExportedOperator op;
    clang::FunctionDecl* function_decl;
  };
  llvm::SmallVector<Undefined> undefined;

  // The operators that C++ can't call, and have a deleted function.
  Set<std::pair<SemIR::ImplId, clang::OverloadedOperatorKind>>
      deleted_functions;
  Map<clang::FunctionTemplateDecl*, SemIR::ImplId> impls_of_deleted_functions;

  // The deleted members for the impls in the files of their classes that have a
  // type which this file's C++ code doesn't declare, by the type of the
  // operand, if any.
  using MemberKey =
      std::tuple<SemIR::ImportIRId, SemIR::ImplId,
                 clang::OverloadedOperatorKind, const clang::Type*>;
  Map<MemberKey, clang::FunctionDecl*> deleted_members;
  // What these have for a type that C++ can't have here.
  clang::CXXRecordDecl* placeholder_class = nullptr;
  clang::EnumDecl* placeholder_enum = nullptr;

  // What the last answer depends on, when C++ asked for an operator in a
  // context.
  struct Answer {
    // How many impls the file knew.
    int num_impls = -1;
    // How many exported classes it knew, if the answer depends on them.
    int num_classes = 0;
    // The impls that C++ didn't see, but can see without a new impl: they were
    // not complete, or an operand or the result had no C++ type.
    llvm::SmallVector<SemIR::ImplId> unseen_impl_ids;
  };
  Map<std::pair<const clang::DeclContext*, clang::OverloadedOperatorKind>,
      Answer>
      answers;
};

// Exports the operators `op_kind` of Carbon `impl`s that C++ finds in
// `decl_context`. For an exported Carbon class, these are its members: the
// operators of the `impl`s for this class that are in the file of the class or
// in this file. For the namespace of an exported class, they are the friends of
// the classes in it: the operators of the `impl`s in the file of such a class
// that are for another class. Returns those of all `impl`s that are complete by
// now, so this has to be asked again after others follow. Returns `nullopt` if
// nothing can have changed since the last time.
//
// If C++ can't call an operator, but has the types of the operands, it gets a
// deleted function that is only for operands of exactly these types. So it is
// an error to use this operator, and C++ doesn't convert an operand for another
// one.
auto ExportOperatorsToCpp(Context& context, clang::DeclContext* decl_context,
                          clang::OverloadedOperatorKind op_kind)
    -> std::optional<llvm::SmallVector<clang::NamedDecl*>>;

// Returns the `impl` whose operator C++ can't call if `function_decl` is the
// deleted function for it. Otherwise, or if it is null, returns `None`.
auto GetImplOfDeletedOperator(Context& context,
                              const clang::FunctionDecl* function_decl)
    -> SemIR::ImplId;

// Defines the exported operators that are used by now, and returns whether
// there are any. An operator that nothing uses stays undefined, so what its
// definition needs can't make the use of another one an error.
auto DefineUsedOperators(Context& context) -> bool;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CPP_EXPORT_OPERATORS_H_
