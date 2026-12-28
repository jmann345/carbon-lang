// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH an initializer from another delayed action interrupts cleanup ordering
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   21
//   -21
//   -2
//   -1

// Make(1) and M.Make(2) finish before the conversion to W completes.
// M.Make is delayed separately. Its result must outlive the W parameter.

import Core library "io";

class A {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.id); }
  }
}

class W {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.id); }
  }
}

fn Make(id: i32) -> A {
  Core.Print(id);
  return {.id = id};
}

impl A as Core.ImplicitAs(W) {
  fn Convert(self) -> W {
    Core.Print(self.id + 20);
    return {.id = self.id + 20};
  }
}

class S {
  fn Two(var unused a: W, unused b: A) {}
}

class M {
  fn Make(id: i32) -> A { return package.Make(id); }
}

fn Across[template T: type, template U: type](unused s: T, unused m: U) {
  T.Two(Make(1), U.Make(2));
}

fn Run() {
  let s: S = {};
  let m: M = {};
  Across(s, m);
}
