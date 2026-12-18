// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_CPP_BASE_PATH_H_
#define CARBON_TOOLCHAIN_CHECK_CPP_BASE_PATH_H_

#include "llvm/ADT/SmallVector.h"
#include "toolchain/check/context.h"
#include "toolchain/sem_ir/ids.h"

namespace Carbon::Check {

// Represents an edge in the inheritance graph: a `base` declaration, or a base
// of a class imported from C++.
struct InheritanceEdge {
  // The derived class type.
  SemIR::TypeId derived_type_id;
  // The position of the base class subobject in the derived class.
  SemIR::ElementIndex index;
  // The base class type.
  SemIR::TypeId base_type_id;
};

// An inheritance path is a sequence of `InheritanceEdge`s, in order from
// derived to base.
using InheritancePath = llvm::SmallVector<InheritanceEdge>;

// Appends to `path` the steps from `derived_type_id` toward `base_type_id`,
// both classes, structs or unions imported from C++, along the path that C++
// finds. Returns `None`, possibly after appending some steps, unless
// `base_type_id` is a base of `derived_type_id` that is not ambiguous and is
// reached through non-virtual inheritance alone, and every step from a C++
// class is a base subobject that import gave a field. Otherwise returns
// `base_type_id`, or the first Carbon class on the path, whose `base`
// declaration the caller follows next. Access is not checked.
auto TryAppendCppBasePath(Context& context, SemIR::LocId loc_id,
                          SemIR::TypeId derived_type_id,
                          SemIR::TypeId base_type_id, InheritancePath& path)
    -> SemIR::TypeId;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CPP_BASE_PATH_H_
