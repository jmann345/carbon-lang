// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_DRIVER_IMPORT_ORDER_H_
#define CARBON_TOOLCHAIN_DRIVER_IMPORT_ORDER_H_

#include "llvm/ADT/ArrayRef.h"
#include "llvm/ADT/SmallVector.h"
#include "toolchain/sem_ir/file.h"

namespace Carbon {

// Returns the indices of `files` in the order in which their global variables
// should be initialized. A library uses those that one of its files imports, or
// names in an `extern library` declaration. All files of a library come before
// those of a library that uses it, directly or not. The files of one library,
// and of libraries that use each other, stay in the order of `files`.
auto GetImportOrder(llvm::ArrayRef<const SemIR::File*> files)
    -> llvm::SmallVector<int>;

}  // namespace Carbon

#endif  // CARBON_TOOLCHAIN_DRIVER_IMPORT_ORDER_H_
