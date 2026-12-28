// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   8
//   21
//   101
//
// A function of an `impl` can be an alias of a method whose return or
// parameter types differ from the interface's but convert to them
// (docs/design/generics/details.md, "Implementing interfaces"): in a generic
// `impl` of a generic class, with two specifics and through a generic caller,
// for a parameter type, and in a non-generic `impl`.

import Core library "io";

interface GetLong { fn Get(self) -> i64; }
interface Scale { fn By(self, k: i32) -> i64; }

class Box(T: type) {
  var n: i32;
  var t: T;
  fn Get32(self) -> i32 { return self.n; }
  fn Times(self, k: i64) -> i32 { return self.n * (k as i32); }
}

impl forall [T: type] Box(T) as GetLong { alias Get = Box(T).Get32; }
impl forall [T: type] Box(T) as Scale { alias By = Box(T).Times; }

class Plain {
  var n: i32;
  fn Get32(self) -> i32 { return self.n + 100; }
}

impl Plain as GetLong { alias Get = Plain.Get32; }

fn Use[U: GetLong](u: U) -> i64 { return u.Get(); }

fn Run() -> i32 {
  let a: Box(bool) = {.n = 7, .t = true};
  let b: Box(i64) = {.n = 8, .t = 1};
  Core.Print(a.(GetLong.Get)() as i32);
  Core.Print(Use(b) as i32);
  Core.Print(a.(Scale.By)(3) as i32);
  let p: Plain = {.n = 1};
  Core.Print(Use(p) as i32);
  return 0;
}
