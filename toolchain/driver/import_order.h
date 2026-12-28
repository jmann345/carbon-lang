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
// should be initialized. A file needs the files that it imports, directly or
// not, and the implementation files of those libraries. It comes after them,
// except those that need it too: files that need each other stay in the order
// of `files`. So if `files` has a file after one that it needs, the result has
// too.
auto GetImportOrder(llvm::ArrayRef<const SemIR::File*> files)
    -> llvm::SmallVector<int>;

}  // namespace Carbon

#endif  // CARBON_TOOLCHAIN_DRIVER_IMPORT_ORDER_H_
