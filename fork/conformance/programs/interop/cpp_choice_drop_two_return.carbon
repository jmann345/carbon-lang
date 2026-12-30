// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: OUTPUT-MISMATCH C++ skips the distinct destructors of Packet(bool) and Packet(i32)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   42
//   31
//   2
//
// The two specializations need distinct destructors. The flag object
// is constructed last and must be destroyed first.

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

fn MakeInt() -> IntPacket { return IntPacket.Number(3); }
fn MakeFlag() -> FlagPacket { return FlagPacket.Number(true); }

inline Cpp '''c++
inline void Drop() {
  auto integer = Carbon::MakeInt();
  auto flag = Carbon::MakeFlag();
  (void)integer;
  (void)flag;
}
''';

fn Run() {
  Core.Print(1);
  Cpp.Drop();
  Core.Print(2);
}
