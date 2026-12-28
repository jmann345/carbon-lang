// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL a `where` clause of an impl can't name an associated constant that the impl leaves to its default, which is filled in only when the impl is defined
// EXPECT-EXIT: 7
//
// An impl that leaves `T` to the interface's default can give `U` a value that
// names `T` (docs/design/generics/details.md, "Interface defaults"): `U` is
// `i32*`.

interface I {
  default let T: type = i32;
  let U: type;
}

class A {}
impl A as I where .U = .T* {}

fn Run() -> i32 {
  var n: i32 = 7;
  let p: A.(I.U) = &n;
  return *p;
}
