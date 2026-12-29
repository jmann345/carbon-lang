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
#include "llvm/ADT/SmallVector.h"
#include "toolchain/check/context.h"
#include "toolchain/check/cpp/export.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace clang {
class CXXRecordDecl;
class EnumDecl;
class FunctionDecl;
class FunctionTemplateDecl;
class NamedDecl;
class Type;
}  // namespace clang

namespace Carbon::Check {

// The operators that a file has exported to C++.
struct ExportedOperators {
  // An impl of this file, or one of another file that is not imported.
  using ImplInFile = std::pair<SemIR::ImportIRId, SemIR::ImplId>;
  using Key = std::pair<ImplInFile, clang::OverloadedOperatorKind>;

  // The C++ function of each operator that an impl has. It is null if there was
  // an error.
  Map<Key, clang::FunctionDecl*> functions;

  // The functions that are only declared.
  struct Undefined {
    SemIR::LocId loc_id;
    ExportedOperator op;
    clang::FunctionDecl* function_decl;
  };
  llvm::SmallVector<Undefined> undefined;

  // The deleted functions of the operators that C++ can't call, by the number
  // of the classes that they exclude, and by the type of the operand, if any.
  Map<std::tuple<Key, size_t, const clang::Type*>, clang::NamedDecl*>
      deleted_functions;
  Map<clang::NamedDecl*, SemIR::ImplId> impls_of_deleted_functions;
  // What these have for a type that this file's C++ code can't have.
  clang::CXXRecordDecl* placeholder_class = nullptr;
  clang::EnumDecl* placeholder_enum = nullptr;

  // What the last answer depends on, when C++ asked for an operator of a class.
  struct Answer {
    // How many impls the file knew.
    int num_impls = -1;
    // The impls that C++ couldn't call, but can call without a new impl: they
    // were not complete, or an operand or the result had no C++ type, or this
    // file's C++ code didn't declare one that they need. Each has the operands
    // of its deleted function, if any.
    llvm::SmallVector<
        std::pair<ImplInFile, std::optional<ExportedOperatorOperands>>>
        uncallable;
  };
  Map<std::pair<const clang::CXXRecordDecl*, clang::OverloadedOperatorKind>,
      Answer>
      answers;
};

// Exports Carbon operator `impl`s on `class_type` corresponding to `op_kind`
// as C++ member operator methods on `record_decl`. If C++ can't call an
// operator, but has the types of the operands, it gets a deleted function. So
// it is an error to choose this operator, and C++ doesn't choose another one
// that Carbon wouldn't. Returns the functions of all `impl`s that are declared
// by now, so this has to be asked again after others follow. Returns `nullopt`
// if nothing can have changed since the last time.
auto ExportOperatorsToCpp(Context& context, clang::CXXRecordDecl* record_decl,
                          SemIR::ClassType class_type,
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
