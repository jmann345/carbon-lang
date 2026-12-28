// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
//
// Computing an adapter's size needs the layout, but none of the copy
// operations. The exception specification, default argument and deduced
// return type below are ill-formed only if instantiated.

import Cpp inline '''c++
template<typename T> struct Spec {
  T n;
  Spec() = default;
  Spec(const Spec&) noexcept(T::value) {}
};
template<typename T> struct Default {
  T n;
  Default() = default;
  Default(const Default&, int = T::value) {}
};
template<typename T> struct Deduced {
  T n;
  auto& operator=(const Deduced&) { T::missing(); return *this; }
};
using S = Spec<int>;
using D = Default<int>;
using R = Deduced<int>;
''';

class WithSpec { adapt Cpp.S; }
class WithDefault { adapt Cpp.D; }
class WithDeduced { adapt Cpp.R; }

inline Cpp '''c++
static_assert(sizeof(Carbon::WithSpec) == sizeof(S));
static_assert(sizeof(Carbon::WithDefault) == sizeof(D));
static_assert(sizeof(Carbon::WithDeduced) == sizeof(R));
''';

fn Run() -> i32 { return 0; }
