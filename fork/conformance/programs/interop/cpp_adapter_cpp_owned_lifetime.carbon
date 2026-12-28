// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   107
//   207
//   2
//   0
//   1
//
// A Carbon factory initializes a C++ local. A by-value parameter copies
// from it, and a second local receives it by assignment. Each C++ object
// remembers its own address until destruction.

import Core library "io";
import Cpp inline '''c++
inline int live = 0;
inline int intact = 1;

struct Resource {
  int n;
  __UINTPTR_TYPE__ address;

  explicit Resource(int n = 0)
      : n(n), address(reinterpret_cast<__UINTPTR_TYPE__>(this)) { ++live; }
  Resource(const Resource& x) : Resource(x.n + 100) {}
  Resource(Resource&) : Resource(-1) {}
  Resource& operator=(const Resource& x) {
    n = x.n + 200;
    return *this;
  }
  ~Resource() {
    if (address != reinterpret_cast<__UINTPTR_TYPE__>(this)) intact = 0;
    --live;
  }
};
''';

class Adapter { adapt Cpp.Resource; }

fn Make(n: i32) -> Adapter { return Cpp.Resource.Resource(n) as Adapter; }
fn Read(p: Adapter*) -> i32 { return (*p as Cpp.Resource).n; }
fn Show(n: i32) { Core.Print(n); }

inline Cpp '''c++
[[gnu::noinline]] int Consume(Carbon::Adapter copy) {
  return Carbon::Read(&copy);
}

inline void Exercise() {
  if (__is_empty(Carbon::Adapter)) return;
  Carbon::Adapter x = Carbon::Make(7);
  const Carbon::Adapter& source = x;
  Carbon::Show(Carbon::Read(&x));
  Carbon::Show(Consume(source));
  Carbon::Adapter y;
  y = source;
  Carbon::Show(Carbon::Read(&y));
  Carbon::Show(live);
}
''';

fn Run() {
  Cpp.Exercise();
  Core.Print(Cpp.live);
  Core.Print(Cpp.intact);
}
