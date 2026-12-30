// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

import Core library "io";

interface Maker { fn Make(id: i32) -> partial Self; }

class Box(T: Core.Destroy) { var value: partial T; }

fn MakeBox[T: Maker & Core.Destroy](unused p: T*, id: i32) -> Box(T) {
  return {.value = T.(Maker.Make)(id)};
}

fn Take[T: Core.Destroy](var unused box: Box(T)) { Core.Print(1); }

fn Discard[T: Maker & Core.Destroy](unused p: T*, id: i32) {
  T.(Maker.Make)(id);
}

base class Shape {
  var id: i32;
  fn Make(id: i32) -> partial Self { return {.id = id}; }
  virtual fn Get(self) -> i32 { return self.id; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.id); } }
}
