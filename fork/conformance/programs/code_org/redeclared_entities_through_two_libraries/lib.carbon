// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

class Box(T: type);
class Box(T: type) {
  var value: T;
  fn Count(self) -> i32;
}
fn Box(T: type).Count(unused self) -> i32 { return 1; }

class Length;
class Length {
  var n: i32;
  fn Doubled(self) -> i32 { return self.n * 2; }
}

interface HasSize;
interface HasSize {
  let Unit: type;
  fn Size(self) -> i32;
}

impl Length as HasSize where .Unit = i32;
impl Length as HasSize where .Unit = i32 {
  fn Size(self) -> i32 { return self.n + 100; }
}

impl forall [T: type] Box(T) as HasSize where .Unit = T;
impl forall [T: type] Box(T) as HasSize where .Unit = T {
  fn Size(self) -> i32 { return self.Count() + 200; }
}

fn SizeOf[T: HasSize](x: T) -> i32;
fn SizeOf[T: HasSize](x: T) -> i32 { return x.Size(); }
