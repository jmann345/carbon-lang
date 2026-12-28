// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   9
//   6
//   16
//   10
//
// An initializer of a class initializes a variable of an adapter of the class
// in place (docs/design/generics/details.md, "Adapting types"): an adapter, an
// adapter of an adapter, a generic adapter of a generic adapter, an adapter of
// a derived class, an extending adapter, adapters in a tuple, and a `const`
// generic adapter. Only the generic adapters crashed in lowering; the others
// are coverage.

import Core library "io";

class C {
  var id: i32;
  var padding: i64;
}
class A1 { adapt C; }
class A2(T: type) { adapt T; }
class AA { adapt A1; }
base class B { var b: i32; }
class D {
  extend base: B;
  var d: i32;
}
class AD { adapt D; }
class E { extend adapt C; }

fn Run() -> i32 {
  var x: A1 = ({.id = 1, .padding = 0} as C) as A1;
  Core.Print((x as C).id);
  var y: AA = (({.id = 2, .padding = 0} as C) as A1) as AA;
  Core.Print(((y as A1) as C).id);
  var z: A2(A2(C)) = (({.id = 3, .padding = 0} as C) as A2(C)) as A2(A2(C));
  Core.Print(((z as A2(C)) as C).id);
  var w: AD = ({.base = {.b = 4}, .d = 5} as D) as AD;
  Core.Print((w as D).b + (w as D).d);
  var e: E = ({.id = 6, .padding = 0} as C) as E;
  Core.Print((e as C).id);
  var t: (A1, AD) = (({.id = 7, .padding = 0} as C) as A1,
                     ({.base = {.b = 8}, .d = 9} as D) as AD);
  Core.Print((t.0 as C).id + (t.1 as D).d);
  var k: const A2(C) = ({.id = 10, .padding = 0} as C) as const A2(C);
  Core.Print((k as const C).id);
  return 0;
}
