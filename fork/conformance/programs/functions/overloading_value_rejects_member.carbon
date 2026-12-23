// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: function overloading (Carbon-native)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   1
//   2
//   2
//   1
//   7
//   309
//   9
//   7
//   9
//   409
//   2
//   1
//   2
//   1
//   2
//   2
//   1
//   3
//   307
//
// A call selects the first member to whose parameters the arguments convert
// (docs/design/functions_overloading.md, "The candidate match test"). A literal
// that a parameter's type can't represent doesn't convert to it, also inside a
// tuple or a class or if a type is `const`, and neither does a value for which a
// user-written conversion fails when it is evaluated. Such a member is
// skipped, and trying it has no effect: the `Item` that the call makes is in the
// argument of the selected member, and it is destroyed once.

import Core library "io";

overload fn Pair(unused x: (i8, i8)) -> i32 { return 1; }
overload fn Pair(unused x: (i32, i32)) -> i32 { return 2; }

overload fn Real(unused x: f32) -> i32 { return 1; }
overload fn Real(unused x: f64) -> i32 { return 2; }

class Item {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(self.id); }
  }
}
fn MakeItem() -> Item {
  Core.Print(7);
  return {.id = 9};
}
class Small { var item: Item; var size: i8; }
class Large { var item: Item; var size: i32; }
overload fn Store(unused x: Small) -> i32 { return 1; }
overload fn Store(x: Large) -> i32 { return x.size + x.item.id; }

// The call is resolved when the template is instantiated.
fn StoreSize[template T: Core.Copy](size: T) -> i32 {
  return Store({.item = MakeItem(), .size = size});
}

class Area { var n: i32; }
impl i32 as Core.ImplicitAs(Area) {
  eval fn Convert(self) -> Area { return {.n = self * self}; }
}
overload fn Measure(unused side: Area) -> i32 { return 1; }
overload fn Measure(unused side: i32) -> i32 { return 2; }

// The conversion for `const Area` accepts every value.
impl i32 as Core.ImplicitAs(const Area) {
  fn Convert(unused self) -> const Area { return {.n = 3}; }
}
overload fn MeasureConstant(side: const Area) -> i32 { return side.n; }
overload fn MeasureConstant(unused side: i32) -> i32 { return 2; }

overload fn Constant(unused x: const i8) -> i32 { return 1; }
overload fn Constant(unused x: i32) -> i32 { return 2; }
overload fn Constant(unused x: (const i8, i32)) -> i32 { return 1; }
overload fn Constant(unused x: (i32, i32)) -> i32 { return 2; }

class Box(T: Core.Copy & Core.Destroy) {
  var value: T;
  var tag: i32;
}
fn MakeBox[T: Core.Copy & Core.Destroy](value: T) -> Box(T) {
  return {.value = value, .tag = 7};
}
overload fn Tag[T: Core.Copy & Core.Destroy](unused x: Box(T),
                                             unused n: i8) -> i32 {
  return 1;
}
overload fn Tag[T: Core.Copy & Core.Destroy](x: Box(T), n: i32) -> i32 {
  return x.tag + n;
}

// The type of the first argument depends on the parameter of this function.
fn TagOf[T: Core.Copy & Core.Destroy](value: T) -> i32 {
  return Tag(MakeBox(value), 300);
}

fn Run() -> i32 {
  Core.Print(Pair((300, 1)));
  Core.Print(Pair((100, 1)));
  Core.Print(Real(1.0e300));
  Core.Print(Real(16777217));
  Core.Print(Real(1.5));
  Core.Print(Store({.item = MakeItem(), .size = 300}));
  Core.Print(StoreSize(400 as i32));
  Core.Print(Measure(100000 as i32));
  Core.Print(Measure(3 as i32));
  Core.Print(Constant(300));
  Core.Print(Constant(3));
  Core.Print(Constant((300, 1)));
  Core.Print(Constant(300 as const Core.IntLiteral));
  Core.Print(Constant(3 as const Core.IntLiteral));
  Core.Print(MeasureConstant(100000 as i32));
  Core.Print(TagOf(1 as i32));
  return 0;
}
