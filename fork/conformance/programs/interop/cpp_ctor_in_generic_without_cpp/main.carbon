// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — importing C++ templates, instantiating on Carbon types
// KNOWN-FAIL: COMPILE-FAIL lowering crashes on the C++ constructor in an imported generic when the client has no C++ import
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//
// The signature of Read uses only Carbon types. The constructor and
// the object it initializes are private to the function body.

import Core library "io";
import library "construct";

fn Run() { Core.Print(Read(true)); }
