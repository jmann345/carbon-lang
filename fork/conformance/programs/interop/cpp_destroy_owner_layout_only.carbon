// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
//
// Asking for a size and a destructor trait needs the declaration of
// the destructor. No object is created. Instantiating the destructor
// body for this specialization would fail the dependent assertion.

import Cpp;

class Owner(T: type) { var field: T; }

inline Cpp '''c++
struct Cold { static constexpr bool ready = false; };
template<class T> struct Resource {
  int n;
  ~Resource() noexcept { static_assert(T::ready); }
};
using Subject = Carbon::Owner<Resource<Cold>>;
static_assert(sizeof(Subject) > 0);
static_assert(!__is_trivially_destructible(Subject));
''';

fn Run() -> i32 { return 0; }
