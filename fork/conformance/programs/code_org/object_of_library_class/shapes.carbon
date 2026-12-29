// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

import Cpp inline '''c++
using Transform = int (*)(int);
''';

eval fn Twice(n: i32) -> i32 { return n * 2; }

class Buffer(N: i32) { var data: array(i32, Twice(N)); }
class Holder(template T: type) { var value: T; }

// A signature of each kind of virtual function has a type or a pattern that
// another file can't import.
abstract class Shape {
  abstract fn Sides(self) -> i32;
  virtual fn Save(unused self, unused buffer: Buffer(2)*) {}
  virtual fn Hold(unused self, unused holder: Holder(i32)*) {}
}

base class Polygon {
  extend base: Shape;
  var sides: i32;

  fn Make(sides: i32) -> partial Self {
    return {.base = {}, .sides = sides};
  }
  override fn Sides(self) -> i32 { return self.sides; }
  override fn Save(unused self, unused buffer: Buffer(2)*) {}
  virtual fn Move(unused self, {.x = unused x: i32, .y = unused y: i32}) {}
  virtual fn Change(unused self, unused transform: Cpp.Transform) {}
}

// The vtable of this class has functions of a base class in it.
class Square {
  extend base: Polygon;
  override fn Sides(self) -> i32 { return self.base.sides * 10; }
}

// Each file that uses the vtable of a specific emits it.
base class Regular(T: type) {
  extend base: Polygon;
  override fn Sides(self) -> i32 { return self.base.sides * 100; }
}

// This one has a function of a specific of another generic class in it.
base class Labeled(T: type) {
  extend base: Polygon;
  virtual fn Label(self, unused x: T*) -> i32 { return self.base.sides + 1; }
}
class Tile(T: type) {
  extend base: Labeled(i32);
  override fn Sides(self) -> i32 { return self.base.base.sides * 10; }
}

fn CallSides(shape: Shape*) -> i32 { return shape->Sides(); }

fn CallLabel(labeled: Labeled(i32)*) -> i32 {
  var x: i32 = 0;
  return labeled->Label(&x);
}

// So does each file that uses the vtable of a class in a function.
fn CallLocal[T: type](unused x: T*) -> i32 {
  class Local {
    extend base: Polygon;
    override fn Sides(self) -> i32 { return self.base.sides * 1000; }
  }
  var local: Local = {.base = {.base = {}, .sides = 9}};
  return CallSides(&local);
}
