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
// have to be initialized. A file comes after each file that it imports. It also
// comes after the implementation files of each library that it imports,
// directly or not, unless they need the file itself first. Files that need each
// other come together: after what one of them needs, and before what needs one
// of them. Otherwise, the order of `files` stays.
auto GetImportOrder(llvm::ArrayRef<const SemIR::File*> files)
    -> llvm::SmallVector<int>;

}  // namespace Carbon

#endif  // CARBON_TOOLCHAIN_DRIVER_IMPORT_ORDER_H_
