// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "lib";

import Core library "io";

abstract class Shape(T: type) {
  abstract fn Area(self, x: T) -> i32;
  virtual fn Twice(self, x: T) -> i32 { return self.Area(x) + 1; }
  var id: i32;
}

class IntShape {
  extend base: Shape(i32);
  override fn Area(self, x: i32) -> i32 { return self.id * x; }
}

class BoolShape {
  extend base: Shape(bool);
  override fn Area(self, x: bool) -> i32 {
    if (x) { return self.id; }
    return 0;
  }
}

abstract class Middle {
  extend base: Shape(i32);
  abstract fn Extra(self) -> i32;
}

class Leaf {
  extend base: Middle;
  override fn Area(unused self, x: i32) -> i32 { return x - 1; }
  override fn Extra(unused self) -> i32 { return 100; }
}

fn UseShapes(n: i32) {
  var int_shape: IntShape = {.base = {.id = 3}};
  var bool_shape: BoolShape = {.base = {.id = 7}};
  var leaf: Leaf = {.base = {.base = {.id = 7}}};
  var int_ptr: Shape(i32)* = &int_shape;
  var bool_ptr: Shape(bool)* = &bool_shape;
  var leaf_ptr: Shape(i32)* = &leaf;
  var middle_ptr: Middle* = &leaf;
  Core.Print(int_ptr->Area(n));
  Core.Print(int_ptr->Twice(n));
  Core.Print(bool_ptr->Area(true));
  Core.Print(bool_ptr->Twice(false));
  Core.Print(leaf_ptr->Twice(n));
  Core.Print(middle_ptr->Extra());
}
