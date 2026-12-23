// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   53
//   111
//   322
//   532
//   53
//   67
//   51
//
// A virtual function can return a class or a tuple, which the caller provides
// the storage for. The call still reaches the override for the object
// (docs/design/classes.md, "Virtual methods"), in Carbon and in C++.

import Core library "io";
import Cpp inline '''c++
struct Big { int a; int b; long c; long d; };
struct Shape {
  virtual ~Shape() {}
  virtual Big Get(int n) { return {n, 1, 2, 3}; }
};
inline Big MakeBig(int a) { return {a, 7, 9, 9}; }
inline int Ask(Shape& shape) {
  Big big = shape.Get(5);
  return big.a * 10 + big.b;
}
''';

class Result { var id: i32; var padding: i64; }
fn MakeResult(id: i32) -> Result { return {.id = id, .padding = 0}; }

base class First {
  var n: i32;
  virtual fn Get(self) -> Result { return MakeResult(1); }
  virtual fn Add(ref self, add: i32) -> (Result, i32) {
    self.n = self.n + add;
    return (MakeResult(self.n), 1);
  }
}

base class Second {
  extend base: First;
  var m: i32;
  override fn Get(self) -> Result { return MakeResult(2); }
  override fn Add(ref self, add: i32) -> (Result, i32) {
    self.m = self.m + add;
    return (MakeResult(self.m), 2);
  }
}

class Third {
  extend base: Second;
  override fn Get(self) -> Result { return MakeResult(self.base.m + 3); }
}

class Square {
  extend base: Cpp.Shape;
  override fn Get(ref self, n: i32) -> Cpp.Big { return Cpp.MakeBig(n + 1); }
}

fn CallGet(object: First*) -> i32 { return object->Get().id; }
fn CallAdd(object: First*, add: i32) -> i32 {
  var result: (Result, i32) = object->Add(add);
  return result.0.id * 10 + result.1;
}

fn Run() -> i32 {
  var first: First = {.n = 10};
  var second: Second = {.base = {.n = 20}, .m = 30};
  var third: Third = {.base = {.base = {.n = 40}, .m = 50}};
  Core.Print(CallGet(&first));
  Core.Print(CallGet(&second));
  Core.Print(CallGet(&third));
  Core.Print(CallAdd(&first, 1));
  Core.Print(CallAdd(&second, 2));
  Core.Print(CallAdd(&third, 3));
  Core.Print(third.base.m);

  var square: Square = {.base = Cpp.Shape.Shape()};
  Core.Print(Cpp.Ask(ref square));
  var shape: Cpp.Shape = Cpp.Shape.Shape();
  Core.Print(Cpp.Ask(ref shape));
  return 0;
}
