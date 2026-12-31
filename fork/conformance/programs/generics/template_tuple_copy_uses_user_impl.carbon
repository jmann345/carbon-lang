// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   888
//   201
//   777
//   101
//   777
//   101
//   5
//
// An instantiation of a template copies a tuple or struct value with the most
// specific `impl` of `Core.Copy` for its type, also for a returned value and
// for a `var` parameter (docs/design/generics/details.md, "Lookup resolution
// and specialization"). A type without such an `impl` is copied field by
// field.

import Core library "io";

class Tag {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n}; } }
}

impl forall [T: Core.Copy] {.a: T, .g: Tag} as Core.Copy {
  fn Op(self) -> {.a: T, .g: Tag} {
    Core.Print(777);
    return {.a = self.a, .g = {.n = self.g.n + 100}};
  }
}

impl forall [T: Core.Copy] (T, Tag) as Core.Copy {
  fn Op(self) -> (T, Tag) {
    Core.Print(888);
    return (self.0, {.n = self.1.n + 200});
  }
}

fn CopyTuple[template T: type](x: T) -> i32 {
  let s: (T, Tag) = (x, {.n = 1});
  var t: (T, Tag) = s;
  return t.1.n;
}

fn Return[template T: type](x: T) -> {.a: T, .g: Tag} {
  let s: {.a: T, .g: Tag} = {.a = x, .g = {.n = 1}};
  return s;
}

fn Take(var x: {.a: bool, .g: Tag}) -> i32 { return x.g.n; }

fn PassToVar[template T: type](x: T) -> i32 {
  let s: {.a: T, .g: Tag} = {.a = x, .g = {.n = 1}};
  return Take(s);
}

fn CopyPlain[template T: type](x: T) -> i32 {
  let s: {.a: T, .b: i32} = {.a = x, .b = 5};
  var t: {.a: T, .b: i32} = s;
  return t.b;
}

fn Run() -> i32 {
  Core.Print(CopyTuple(true));
  Core.Print(Return(true).g.n);
  Core.Print(PassToVar(true));
  Core.Print(CopyPlain(true));
  return 0;
}
