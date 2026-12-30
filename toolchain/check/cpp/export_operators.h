// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_CPP_EXPORT_OPERATORS_H_
#define CARBON_TOOLCHAIN_CHECK_CPP_EXPORT_OPERATORS_H_

#include <optional>
#include <utility>

#include "clang/Basic/OperatorKinds.h"
#include "common/map.h"
#include "llvm/ADT/ArrayRef.h"
#include "llvm/ADT/SmallVector.h"
#include "toolchain/check/context.h"
#include "toolchain/check/cpp/export.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace clang {
class CXXRecordDecl;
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

  // The functions for operands of exactly the types of an impl, by the types of
  // the operands: the type `void(X&, Operand&)`. Each has the member that it
  // calls, which is null if it is deleted.
  Map<std::pair<const clang::Type*, clang::OverloadedOperatorKind>,
      std::pair<clang::FunctionTemplateDecl*, clang::CXXMethodDecl*>>
      templates;
  // The types of the operands of the impls that each of these functions is for.
  using OperandLists = llvm::SmallVector<llvm::SmallVector<SemIR::TypeId>>;
  Map<clang::FunctionTemplateDecl*, OperandLists> operands_of_templates;

  // The deleted members for the impls in the files of their classes that have a
  // type which this file's C++ code doesn't declare.
  Map<std::pair<std::pair<SemIR::ImportIRId, SemIR::ImplId>,
                clang::OverloadedOperatorKind>,
      clang::FunctionDecl*>
      deleted_members;

  // What the last answer depends on, when C++ asked for an operator of a class.
  struct Answer {
    // How many impls the file knew.
    int num_impls = -1;
    // The impls that C++ didn't see, but can see without a new impl: they were
    // not complete, or an operand or the result had no C++ type.
    llvm::SmallVector<SemIR::ImplId> unseen_impl_ids;
    // How many classes of Carbon C++ knew.
    int num_classes = 0;
  };
  Map<std::pair<const clang::CXXRecordDecl*, clang::OverloadedOperatorKind>,
      Answer>
      answers;
};

// Exports Carbon operator `impl`s corresponding to `op_kind` for the class of
// `record_decl` as its C++ member operators. Returns those of all `impl`s
// that are complete by now, so this has to be asked again after others follow.
// Returns `nullopt` if nothing can have changed since the last time.
//
// If C++ can't call an operator, but has the types of the operands, it gets a
// deleted function that is only for operands of exactly these types. So it is
// an error to use this operator, and C++ doesn't convert an operand for another
// one.
//
// An operator of an `impl` in the file of another operand's class is a function
// for exactly these types, too.
auto ExportOperatorsToCpp(Context& context, clang::CXXRecordDecl* record_decl,
                          clang::OverloadedOperatorKind op_kind)
    -> std::optional<llvm::SmallVector<clang::NamedDecl*>>;

// Returns the types of the operands of each `impl` that `function_decl` is the
// function for operands of exactly its types for. If it is another function or
// null, returns none.
auto GetOperandsOfOperatorTemplate(Context& context,
                                   const clang::FunctionDecl* function_decl)
    -> llvm::ArrayRef<llvm::SmallVector<SemIR::TypeId>>;

// Defines the exported operators that are used by now, and returns whether
// there are any. An operator that nothing uses stays undefined, so what its
// definition needs can't make the use of another one an error.
auto DefineUsedOperators(Context& context) -> bool;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CPP_EXPORT_OPERATORS_H_
