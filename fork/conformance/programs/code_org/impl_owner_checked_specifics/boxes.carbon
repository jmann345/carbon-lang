// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "boxes";

interface Key { fn Id() -> i32; }
interface HasValue {
  fn Read(self) -> i32;
  fn Tag() -> i32;
}
class Box(T: type) { var n: i32; }

impl forall [T: Key] Box(T) as HasValue {
  fn Read(self) -> i32 { return self.n + T.(Key.Id)(); }
  fn Tag() -> i32 { return T.(Key.Id)(); }
}

fn Both[T: HasValue](x: T) -> i32 {
  return x.(HasValue.Read)() + T.(HasValue.Tag)();
}
