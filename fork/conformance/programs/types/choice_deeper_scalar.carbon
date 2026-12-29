// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   37
//   37
//   -1
//   -2

import Core library "io";

choice In(T: type) { Has(v: T), No }
choice Out(T: type) { Some(value: In(i32)), None }

fn Show(x: Out(i32)) {
  match (x) {
    case .Some(i: In(i32)) => {
      match (i) {
        case .Has(n: i32) => { Core.Print(n); }
        case .No => { Core.Print(-1); }
      }
    }
    case .None => { Core.Print(-2); }
  }
}

fn Run() {
  var i: In(i32) = In(i32).Has(37);
  var a: Out(i32) = Out(i32).Some(i);
  var b: Out(i32) = a;
  Show(a);
  Show(b);
  Show(Out(i32).Some(In(i32).No));
  Show(Out(i32).None);
}
