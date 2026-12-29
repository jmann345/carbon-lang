// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_CPP_EXPORT_OPERATORS_H_
#define CARBON_TOOLCHAIN_CHECK_CPP_EXPORT_OPERATORS_H_

#include <utility>

#include "clang/Basic/OperatorKinds.h"
#include "common/map.h"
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
  // The C++ function of each operator that an impl has. It is null if there was
  // an error.
  Map<std::pair<SemIR::ImplId, clang::OverloadedOperatorKind>,
      clang::FunctionDecl*>
      functions;
};

// Exports Carbon operator `impl`s on `class_type` corresponding to `op_kind`
// as C++ member operator methods on `record_decl`. Returns those of all `impl`s
// that are complete by now, so this has to be asked again after others follow.
auto ExportOperatorsToCpp(Context& context, clang::CXXRecordDecl* record_decl,
                          SemIR::ClassType class_type,
                          clang::OverloadedOperatorKind op_kind)
    -> llvm::SmallVector<clang::NamedDecl*>;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CPP_EXPORT_OPERATORS_H_
