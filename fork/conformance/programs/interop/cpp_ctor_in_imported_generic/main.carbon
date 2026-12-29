// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — importing C++ templates, instantiating on Carbon types
// KNOWN-FAIL: LINK-FAIL no definition of the C++ constructor thunk called by an imported generic
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//
// This file sees the same C++ class, but only the imported function
// calls its constructor. Field has no virtual functions.

import Core library "io";
import Cpp inline '''c++
#ifndef CONSTRUCT_FIELD_H_
#define CONSTRUCT_FIELD_H_
struct Field {
  int n;
  Field() : n(42) {}
};
#endif
''';
import library "construct";

fn Run() { Core.Print(Read(true)); }
