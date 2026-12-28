// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   50000
//   1001
//   -1
//   -11
//   2
//   1003
//   -3
//   1013
//   4
//   -13
//   -23
//   50001
//   1005
//   -5
//   1006
//   -6
//   1007
//   -7
//   48
//   -17
//   -16
//   -15
//   50002
//   1008
//   -8
//   1018
//   28
//   -28
//   -18
//   50003
//   1009
//   1019
//   -29
//   -19
//   -9
//   50004
//   1020
//   -20
//   1030
//   -77
//   -30
//   50005
//   1041
//   -41
//   -51
//   1042
//   -42
//   -52
//   50006
//   1050
//   -50
//   1060
//   70
//   -70
//   -60
//   50007
//   1060
//   -60
//   1070
//   80
//   -80
//   -70
//   50008
//   1070
//   -70
//   1080
//   -90
//   -80
//   50009
//
// A choice that owns its payload can be used where a class can: each object is
// copied and destroyed once, also when its alternative changes.

import Core library "io";

// Prints 1000 plus its number when it is copied, which adds 10, and the negative
// number when it is destroyed.
class Resource {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(self.n + 1000);
      return {.n = self.n + 10};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}

choice Holder { Some(r: Resource), None }
choice Nested { In(h: Holder), Out(n: i32) }
choice Single { Only(r: Resource) }
class Box { var h: Holder; var k: i32; }

fn Make(n: i32) -> Holder {
  if (n == 0) { return Holder.None; }
  return Holder.Some({.n = n});
}
fn Number(h: Holder) -> i32 {
  if (let .Some(r: Resource) = h) { return r.n; }
  return 0;
}
fn Return(var h: Holder) -> Holder { return h; }
fn Generic[T: Core.Copy](x: T) -> T { return x; }
fn Template[template T: type](p: T*) { var unused copy: T = *p; }

fn Assign() {
  var h: Holder = Make(1);
  h = Holder.None;
  Core.Print(2);
  var other: Holder = Make(3);
  h = other;
  Core.Print(4);
}
fn Fields() {
  var b: Box = {.h = Make(5), .k = 2};
  var a: array(Holder, 2) = (Make(0), Make(6));
  var t: (Holder, i32) = (Make(7), 5);
  Core.Print(Number(b.h) + Number(a[0]) + Number(a[1]) + Number(t.0));
}
fn Nest() {
  var h: Holder = Make(8);
  var n: Nested = Nested.In(h);
  match (n) {
    case .In(inner: Holder) => { Core.Print(Number(inner)); }
    case .Out(k: i32) => { Core.Print(k); }
  }
}
fn One() {
  var r: Resource = {.n = 9};
  var s: Single = Single.Only(r);
  var unused copy: Single = s;
}
fn Bind() {
  var h: Holder = Make(20);
  match (h) {
    case .Some(var r: Resource) => { r.n = 77; }
    case .None => {}
  }
}
fn Loop() {
  var i: i32 = 40;
  while (true) {
    i += 1;
    var unused h: Holder = Make(i);
    if (i == 41) { continue; }
    break;
  }
}

fn Run() {
  Core.Print(50000);
  Assign();
  Core.Print(50001);
  Fields();
  Core.Print(50002);
  Nest();
  Core.Print(50003);
  One();
  Core.Print(50004);
  Bind();
  Core.Print(50005);
  Loop();
  Core.Print(50006);
  Core.Print(Number(Return(Make(50))));
  Core.Print(50007);
  Core.Print(Number(Generic(Make(60))));
  Core.Print(50008);
  if (true) {
    var h: Holder = Make(70);
    Template(&h);
  }
  Core.Print(50009);
}
