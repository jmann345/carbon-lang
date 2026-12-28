// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   13
//   13
//   25
//   25
//   2
//
// Both the bool and i32 instantiations of Via call the same non-template
// overload. The method of passing the Ticket cannot affect that selection.
// The factory, callee and destructor must all see one address per call.

import Core library "io";
import Cpp inline '''c++
using Address = __UINTPTR_TYPE__;
static Address origin;
static int drops, last;
inline void Born(int* _Nonnull p) noexcept {
  origin = reinterpret_cast<Address>(p);
}
inline void Drop(int* _Nonnull p) noexcept {
  last = reinterpret_cast<Address>(p) == origin ? *p : -2;
  ++drops;
}
inline int Last() noexcept { return last; }
inline int Drops() noexcept { return drops; }
''';

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Cpp.Drop(&self.id); } }
}

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.id = n};
  Cpp.Born(&t.id);
  return var;
}

inline Cpp '''c++
template <typename T>
int Take(T, int) noexcept { return -3; }

[[gnu::noinline]] int Take(Carbon::Ticket t, int n) noexcept {
  if (reinterpret_cast<Address>(&t.id) != origin) return -1;
  t.id += n;
  return t.id;
}
''';

fn Via[T: type](unused tag: T, n: i32, step: i32) -> i32 {
  return Cpp.Take(Make(n), step);
}

fn Run() -> i32 {
  let tag: i32 = 0;
  Core.Print(Via(true, 3, 10));
  Core.Print(Cpp.Last());
  Core.Print(Via(tag, 5, 20));
  Core.Print(Cpp.Last());
  Core.Print(Cpp.Drops());
  return 0;
}
