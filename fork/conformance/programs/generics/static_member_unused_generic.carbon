// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL the compiler tries to lower a symbolic variable type without a class specific
// EXPECT-EXIT: 0
//
// No particular G is used. There is no concrete type for n to lower.

class G(T: Core.Default) { static var n: T; }

fn Run() {}
