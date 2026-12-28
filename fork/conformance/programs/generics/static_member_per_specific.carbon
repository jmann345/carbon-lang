// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: RUN-FAIL the two distinct class types share the same static variable and return 46
// EXPECT-EXIT: 42
//
// Each static member belongs to its class type. Both members have the same
// type, so their identity has to include the enclosing class arguments.

class G(T: type) { static var n: i32; }

fn Run() -> i32 {
  G(i32).n = 19;
  G(i64).n = 23;
  return G(i32).n + G(i64).n;
}
