// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   -2
//   3
//   9
//   2
//   -2
//   90
//   -9
//
// The same dependent call borrows an Object in one specific and takes
// an integer in another. Only the former makes an object to destroy.
// Choosing the named object skips both dependent calls.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn MakeObject() -> Object { return {.id = 2}; }
fn ReadObject(x: Object) -> i32 { return x.id; }
fn MakeNumber() -> i32 { return 3; }
fn ReadNumber(x: i32) -> i32 { return x; }

fn Show[template F: type, template G: type](make: F, read: G, named: Object,
                                           use_named: bool) {
  Core.Print(if use_named then named.id else read(make()));
}

fn Run() -> i32 {
  var named: Object = {.id = 9};
  Show(MakeObject, ReadObject, named, false);
  Show(MakeNumber, ReadNumber, named, false);
  Show(MakeObject, ReadObject, named, true);
  Show(MakeObject, ReadObject, named, false);
  Core.Print(90);
  return 0;
}
