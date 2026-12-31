// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: OUTPUT-MISMATCH C++ skips the copy and destructor selected for each Packet type
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   100
//   200
//   42
//   31
//   42
//   31
//   2
//
// The two calls initialize their results directly. Copying the named
// objects calls the copy of the corresponding specialization. Both
// copies end before either original, each in reverse order.

import Core library "io";
import Cpp;

choice Packet(T: type) { Empty, Number(n: T) }
alias IntPacket = Packet(i32);
alias FlagPacket = Packet(bool);

impl IntPacket as Core.DestroyImpl {
  fn Op(ref unused self) { Core.Print(31); }
}

impl FlagPacket as Core.DestroyImpl {
  fn Op(ref unused self) { Core.Print(42); }
}

impl IntPacket as Core.Copy {
  fn Op(unused self) -> Self {
    Core.Print(100);
    return IntPacket.Number(3);
  }
}

impl FlagPacket as Core.Copy {
  fn Op(unused self) -> Self {
    Core.Print(200);
    return FlagPacket.Number(true);
  }
}

fn MakeInt() -> IntPacket { return IntPacket.Number(3); }
fn MakeFlag() -> FlagPacket { return FlagPacket.Number(true); }

inline Cpp '''c++
inline void Drop() {
  auto integer = Carbon::MakeInt();
  auto flag = Carbon::MakeFlag();
  auto i2 = integer;
  auto f2 = flag;
  (void)i2;
  (void)f2;
  (void)integer;
  (void)flag;
}
''';

fn Run() {
  Core.Print(1);
  Cpp.Drop();
  Core.Print(2);
}
