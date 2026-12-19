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
  // The position of the base class subobject in the derived class, or `None`
  // for a step that `converts_through_cpp_function` describes.
  SemIR::ElementIndex index;
  // The base class type.
  SemIR::TypeId base_type_id;

  // Returns whether the step converts by calling the C++ function that
  // `GetOrBuildCppUpcastFunction` builds. Both classes are imported from C++,
  // and the path between them has a virtual step, so the position of the base
  // depends on the complete object.
  auto converts_through_cpp_function() const -> bool {
    return !index.has_value();
  }
};

// An inheritance path is a sequence of `InheritanceEdge`s, in order from
// derived to base.
using InheritancePath = llvm::SmallVector<InheritanceEdge>;

// Appends to `path` the steps from `derived_type_id` toward `base_type_id`,
// both classes, structs or unions imported from C++, along the path that C++
// finds, and returns `base_type_id`, or the first Carbon class on the path,
// whose `base` declaration the caller follows next. `base_type_id` must be a
// base of `derived_type_id` that is not ambiguous. A path through non-virtual
// inheritance alone appends one step for each C++ class on it, each a base
// subobject that import gave a field, and access is not checked. A path with a
// virtual step appends one step, to `base_type_id`, that converts through a
// C++ function; some path must be public, as C++ requires of the implicit
// conversion, and every class on every path imported from C++.
// Otherwise returns `None`, possibly after appending some steps. The
// conditions hold for every step appended.
auto TryAppendCppBasePath(Context& context, SemIR::LocId loc_id,
                          SemIR::TypeId derived_type_id,
                          SemIR::TypeId base_type_id, InheritancePath& path)
    -> SemIR::TypeId;

// Returns the imported declaration of a C++ function, built for this file,
// that converts a pointer to the C++ class `derived_type_id` to a pointer to
// its base `base_type_id`, so that Clang computes the address of the base
// subobject. Returns `ErrorInst::InstId` if Clang rejects the conversion.
auto GetOrBuildCppUpcastFunction(Context& context, SemIR::LocId loc_id,
                                 SemIR::TypeId derived_type_id,
                                 SemIR::TypeId base_type_id) -> SemIR::InstId;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CPP_BASE_PATH_H_
