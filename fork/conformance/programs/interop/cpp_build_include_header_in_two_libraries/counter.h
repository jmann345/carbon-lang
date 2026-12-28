// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// A header with internal state.

#ifndef CARBON_FORK_CONFORMANCE_PROGRAMS_INTEROP_CPP_BUILD_INCLUDE_HEADER_IN_TWO_LIBRARIES_COUNTER_H_
#define CARBON_FORK_CONFORMANCE_PROGRAMS_INTEROP_CPP_BUILD_INCLUDE_HEADER_IN_TWO_LIBRARIES_COUNTER_H_

inline static int Count() {
  static int n = 0;
  return ++n;
}

namespace {
inline int Hidden() {
  static int n = 10;
  return ++n;
}
}  // namespace

#endif  // CARBON_FORK_CONFORMANCE_PROGRAMS_INTEROP_CPP_BUILD_INCLUDE_HEADER_IN_TWO_LIBRARIES_COUNTER_H_
