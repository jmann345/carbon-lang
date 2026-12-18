// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_CPP_BASE_PATH_H_
#define CARBON_TOOLCHAIN_CHECK_CPP_BASE_PATH_H_

#include <optional>

#include "llvm/ADT/SmallVector.h"
#include "toolchain/check/context.h"
#include "toolchain/sem_ir/ids.h"

namespace Carbon::Check {

// One step of a derived-to-base path between classes imported from C++.
struct CppBaseStep {
  // The derived class.
  SemIR::TypeId derived_type_id;
  // The position of the base class subobject in the derived class's layout.
  SemIR::ElementIndex index;
  // The base class.
  SemIR::TypeId base_type_id;
};

// Computes the path from `derived_type_id` to `base_type_id`, both classes,
// structs or unions imported from C++, as C++ finds it. Returns nullopt unless
// `base_type_id` is a base of `derived_type_id` that is not ambiguous and is
// reached through non-virtual inheritance alone, and every step is a base
// subobject that import gave a field. Access is not checked.
auto ComputeCppBasePath(Context& context, SemIR::LocId loc_id,
                        SemIR::TypeId derived_type_id,
                        SemIR::TypeId base_type_id)
    -> std::optional<llvm::SmallVector<CppBaseStep>>;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CPP_BASE_PATH_H_
