// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   23
//   37
//
// Flip reverses two type arguments without changing the inherited slot.
// The final classes override Make on opposite specializations. The two
// calls select the i32 field in different positions of the static base.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
''';

class Result { var id: i32; var pad: i64; }

base class Middle {
  extend base: Cpp.Root;
  virtual fn Make(unused self, n: i32) -> Result {
    return {.id = n + 1, .pad = 0};
  }
}

base class Pair(A: type, B: type) {
  extend base: Middle;
  var first: A;
  var second: B;
}

base class Flip(T: type, U: type) {
  extend base: Pair(U, T);
}

class Left {
  extend base: Flip(bool, i32);
  override fn Make(unused self, n: i32) -> Result {
    return {.id = n + 20, .pad = 0};
  }
}

class Right {
  extend base: Flip(i32, bool);
  override fn Make(unused self, n: i32) -> Result {
    return {.id = n + 30, .pad = 0};
  }
}

fn FromFirst(p: Pair(i32, bool)*) -> i32 { return p->Make(p->first).id; }
fn FromSecond(p: Pair(bool, i32)*) -> i32 { return p->Make(p->second).id; }

fn Run() {
  var left: Left = {
    .base = {.base = {
      .base = {.base = Cpp.Root.Root()}, .first = 3, .second = true
    }}
  };
  var right: Right = {
    .base = {.base = {
      .base = {.base = Cpp.Root.Root()}, .first = false, .second = 7
    }}
  };
  Core.Print(FromFirst(&left));
  Core.Print(FromSecond(&right));
}
