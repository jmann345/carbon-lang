// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_CPP_EXPORT_OPERATORS_H_
#define CARBON_TOOLCHAIN_CHECK_CPP_EXPORT_OPERATORS_H_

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
class DeclContext;
class FunctionDecl;
class NamedDecl;
}  // namespace clang

namespace Carbon::Check {

// The operators that a file has exported to C++.
struct ExportedOperators {
  using Key = std::pair<SemIR::ImplId, clang::OverloadedOperatorKind>;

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

  // An impl that C++ didn't see, but can see without a new impl, with the file
  // that it is in. One of this file was not complete, or an operand or the
  // result had no C++ type. One of another file is not imported, because it has
  // a type that this file can't have yet.
  using UnseenImpl = std::pair<SemIR::ImportIRId, SemIR::ImplId>;

  // What the last answer depends on, when C++ asked for an operator in a
  // context.
  struct Answer {
    // How many impls the file knew.
    int num_impls = -1;
    // How many exported classes it knew, if the answer depends on them.
    int num_classes = 0;
    llvm::SmallVector<UnseenImpl> unseen;
  };
  Map<std::pair<const clang::DeclContext*, clang::OverloadedOperatorKind>,
      Answer>
      answers;

  // The impls that were imported from other files.
  Set<std::pair<SemIR::ImportIRId, SemIR::ImplId>> imported_impls;
};

// What `ExportOperatorsToCpp` returns.
struct ExportedOperatorDecls {
  llvm::SmallVector<clang::NamedDecl*> visible;
  // Those that were visible earlier, and that others replace now.
  llvm::SmallVector<clang::NamedDecl*> hidden;
};

// Exports the operators `op_kind` of Carbon `impl`s that C++ finds in
// `decl_context`. For an exported Carbon class, these are its members: the
// operators of the `impl`s for this class that are in the file of the class or
// in this file. For the namespace of an exported class, they are the friends of
// the classes in it: the operators of the `impl`s in the file of such a class
// that are for another class.
//
// Returns those of all `impl`s that are complete by now, so this has to be
// asked again after others follow. Returns nothing if that can't have changed
// since the last time.
auto ExportOperatorsToCpp(Context& context, clang::DeclContext* decl_context,
                          clang::OverloadedOperatorKind op_kind)
    -> ExportedOperatorDecls;

// Defines the exported operators that are used by now, and returns whether
// there are any. An operator that nothing uses stays undefined, so what its
// definition needs can't make the use of another one an error.
auto DefineUsedOperators(Context& context) -> bool;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CPP_EXPORT_OPERATORS_H_
