// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL a generic of a library that does more with the result of an `eval fn` with a dependent argument than return one tuple element of it, such as read a field of a struct result or add to an element, is resolved for each instantiation, and another file can't use such a generic yet
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   21
//
// The library "evlib" defines a generic that reads a field of the struct that
// an `eval fn` returns for an associated constant of its parameter. This file
// makes a specific of it.

import Core library "io";
import library "evlib";

class Seven { extend impl as HasNumber where .Number = 7 {} }

fn Run() -> i32 {
  Core.Print(Product({} as Seven));
  return 0;
}
