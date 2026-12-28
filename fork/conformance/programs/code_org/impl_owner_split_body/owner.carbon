// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

interface Op { fn Get(); }
class Token {}
impl Token as Op { fn Get() {} }

class Item {
  var n: i32;
  fn Bump(self) -> i32;
}
private fn Bias() -> i32;

class Wrap(T: type) { var item: Item; }
interface HasValue {
  fn Read(self) -> i32;
  fn Tag() -> i32;
}

impl Wrap(typeof(Token.(Op.Get))) as HasValue {
  fn Read(self) -> i32 { return self.item.Bump(); }
  fn Tag() -> i32 { return Bias(); }
}

fn Make(n: i32) -> Wrap(typeof(Token.(Op.Get))) {
  return {.item = {.n = n}};
}
fn RoundTrip(n: i32) -> i32;
