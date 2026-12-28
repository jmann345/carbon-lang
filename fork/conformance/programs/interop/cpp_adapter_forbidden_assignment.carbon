// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
//
// The member assignment is well-formed in an unevaluated expression but
// forbidden in generated code. Assigning the adapter must not call it.

import Cpp inline '''c++
inline volatile int assigned = 0;

struct T {
  int n = 1;
  T() = default;
  T(const T&) {}
  T& operator=(const T& other)
      __attribute__((noinline, error("forbidden assignment"))) {
    assigned = other.n;
    return *this;
  }
};
static_assert(__is_assignable(T&, const T&));
''';

class Adapter { adapt Cpp.T; }

inline Cpp '''c++
inline int Exercise() {
  Carbon::Adapter a, b(a);
  b = a;
  return assigned;
}
''';

fn Run() -> i32 { return Cpp.Exercise(); }
