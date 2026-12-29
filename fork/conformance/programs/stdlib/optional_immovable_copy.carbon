// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: Optional
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   4
//   3
//   6543
//   0
//
// Some, copying the Optional and Get each make one copy from a const
// source. Each copy has its own address. The deleted move constructor
// must have no effect on the creation of these objects.

import Core library "io";
import Cpp inline '''c++
using Addr = __UINTPTR_TYPE__;
inline int live, copies, trace, errors;
struct alignas(32) Seal {
  int n;
  Addr home;
  explicit Seal(int v) noexcept : n(v), home(reinterpret_cast<Addr>(this)) {
    ++live;
  }
  Seal(Seal&) = delete;
  Seal(Seal&&) = delete;
  Seal(const Seal& other) noexcept : Seal(other.n + 1) {
    if (other.home != reinterpret_cast<Addr>(&other)) ++errors;
    ++copies;
  }
  ~Seal() noexcept {
    volatile Addr actual = reinterpret_cast<Addr>(this);
    if (home != actual || actual % alignof(Seal)) ++errors;
    if (trace < 1000000) { trace = 10 * trace + n; }
    --live;
  }
};
static_assert(__is_constructible(Seal, const Seal&));
static_assert(!__is_constructible(Seal, Seal&));
static_assert(!__is_constructible(Seal, Seal&&));
''';

alias Box = Core.Optional(Cpp.Seal);

fn Wrap[T: Core.Copy & Core.Destroy](x: T) -> Core.Optional(T) {
  return Core.Optional(T).Some(x);
}

fn Use() {
  var src: Cpp.Seal = Cpp.Seal.Seal(3);
  var empty: Box = Box.None();
  var unused also_empty: Box = empty;
  var first: Box = Wrap(src);
  var second: Box = first;
  var read: Cpp.Seal = second.Get();
  Core.Print(read.n);
  Core.Print(Cpp.live);
}

fn Run() {
  Use();
  Core.Print(Cpp.copies);
  Core.Print(Cpp.trace);
  Core.Print(if Cpp.live == 0 then Cpp.errors else -1);
}
