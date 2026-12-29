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
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace clang {
class CXXRecordDecl;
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

  // How many impls the file knew when C++ last asked for an operator of a
  // class, if nothing else can change the answer.
  Map<std::pair<const clang::CXXRecordDecl*, clang::OverloadedOperatorKind>,
      int>
      num_impls_seen;

  // The impls that were imported from other files.
  Set<std::pair<SemIR::ImportIRId, SemIR::ImplId>> imported_impls;
};

// What `ExportOperatorsToCpp` returns.
struct ExportedOperatorDecls {
  llvm::SmallVector<clang::NamedDecl*> visible;
  // Those that were visible earlier, and that others replace now.
  llvm::SmallVector<clang::NamedDecl*> hidden;
};

// Exports Carbon operator `impl`s on `class_type` corresponding to `op_kind`
// as C++ member operator methods on `record_decl`. Returns those of all `impl`s
// that are complete by now, so this has to be asked again after others follow.
// Returns nothing if that can't have changed since the last time.
auto ExportOperatorsToCpp(Context& context, clang::CXXRecordDecl* record_decl,
                          SemIR::ClassType class_type,
                          clang::OverloadedOperatorKind op_kind)
    -> ExportedOperatorDecls;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CPP_EXPORT_OPERATORS_H_
