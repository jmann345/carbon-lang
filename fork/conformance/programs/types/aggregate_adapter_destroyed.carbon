// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   -1
//   7
//   -1
//   100
//   7
//   -2
//   7
//   -2
//   101
//   7
//   -3
//   7
//   -3
//   102
//   7
//   -4
//   7
//   -4
//   103
//   7
//   -5
//   -9
//   7
//   -5
//   -9
//   104
//   7
//   -1
//   7
//   -5
//   -9
//   105
//
// A class that adapts a tuple or a struct has its own destructor, not that of the
// type that it adapts. It runs once for each object that a call returns
// (docs/design/values.md, "Object destruction"), also if the object is only read,
// as an argument or by a `let`. If an element has a destructor, it runs too.

import Core library "io";

class Handle {
  adapt i32;
  impl as Core.DestroyImpl { fn Op(unused ref self) { Core.Print(-9); } }
}

class OneElement {
  adapt (i32,);
  impl as Core.DestroyImpl { fn Op(unused ref self) { Core.Print(-1); } }
}
class OneField {
  adapt {.x: i32};
  impl as Core.DestroyImpl { fn Op(unused ref self) { Core.Print(-2); } }
}
class ThreeElements {
  adapt (i32, i32, i32);
  impl as Core.DestroyImpl { fn Op(unused ref self) { Core.Print(-3); } }
}
class NoElements {
  adapt ();
  impl as Core.DestroyImpl { fn Op(unused ref self) { Core.Print(-4); } }
}
class OneHandle {
  adapt (Handle,);
  impl as Core.DestroyImpl { fn Op(unused ref self) { Core.Print(-5); } }
}

fn Same(n: i32) -> i32 { return n; }
fn MakeOneElement(n: i32) -> OneElement { return (n,) as OneElement; }
fn MakeOneField(n: i32) -> OneField { return {.x = n} as OneField; }
fn MakeThreeElements(n: i32) -> ThreeElements {
  return (n, n, n) as ThreeElements;
}
fn MakeNoElements() -> NoElements { return () as NoElements; }
fn MakeHandles(n: i32) -> (Handle,) { return (Same(n) as Handle,); }
fn MakeOneHandle(n: i32) -> OneHandle { return MakeHandles(n) as OneHandle; }

fn UseOneElement(unused x: OneElement) { Core.Print(7); }
fn UseThreeElements(unused x: ThreeElements) { Core.Print(7); }
fn Use[T: Core.Destroy](unused x: T) { Core.Print(7); }
fn UseTemplate[template T: type](unused x: T) { Core.Print(7); }

fn LetOneElement() {
  let unused x: OneElement = MakeOneElement(1);
  Core.Print(7);
}
fn LetOneField() {
  let unused x: OneField = MakeOneField(1);
  Core.Print(7);
}
fn LetThreeElements() {
  let unused x: ThreeElements = MakeThreeElements(1);
  Core.Print(7);
}
fn LetNoElements() {
  let unused x: NoElements = MakeNoElements();
  Core.Print(7);
}
fn LetOneHandle() {
  let unused x: OneHandle = MakeOneHandle(1);
  Core.Print(7);
}

fn Run() -> i32 {
  UseOneElement(MakeOneElement(1));
  LetOneElement();
  Core.Print(100);
  Use(MakeOneField(1));
  LetOneField();
  Core.Print(101);
  UseThreeElements(MakeThreeElements(1));
  LetThreeElements();
  Core.Print(102);
  Use(MakeNoElements());
  LetNoElements();
  Core.Print(103);
  Use(MakeOneHandle(1));
  LetOneHandle();
  Core.Print(104);
  UseTemplate(MakeOneElement(1));
  UseTemplate(MakeOneHandle(1));
  Core.Print(105);
  return 0;
}
