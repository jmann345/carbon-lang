// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

interface HasId {
  fn Id() -> i32;
}
class Wrap(T: type) {}

// Two classes with members of the same names.
class Left {
  fn F() -> i32 { return 1; }
  class K {
    fn F() -> i32 { return 1; }
  }
  interface I {
    fn F() -> i32;
  }
  constraint C {
    extend require impls HasId;
  }
}
class Right {
  fn F() -> i32 { return 2; }
  class K {
    fn F() -> i32 { return 2; }
  }
  interface I {
    fn F() -> i32;
  }
  constraint C {
    extend require impls HasId;
  }
}

// The functions of these impls have the same name too. Only the interface or
// the type differs, or only the class that the interface is in.
class X {}
impl X as Left.I { fn F() -> i32 { return 1; } }
impl X as Right.I { fn F() -> i32 { return 2; } }

interface J {
  default fn F() -> i32 { return 1; }
}
class Y(T: type) {}
impl forall [T: type] Y(T) as J {}
impl Left as J { fn F() -> i32 { return 2; } }
impl Right as J { fn F() -> i32 { return 3; } }

impl Wrap(typeof(Left.F)) as HasId { fn Id() -> i32 { return 1; } }
impl Wrap(typeof(Right.F)) as HasId { fn Id() -> i32 { return 2; } }
impl Wrap(typeof(Left.K.F)) as HasId { fn Id() -> i32 { return 3; } }
impl Wrap(typeof(Right.K.F)) as HasId { fn Id() -> i32 { return 4; } }
impl Wrap(Left.I) as HasId { fn Id() -> i32 { return 5; } }
impl Wrap(Right.I) as HasId { fn Id() -> i32 { return 6; } }
impl Wrap(Left.C) as HasId { fn Id() -> i32 { return 7; } }
impl Wrap(Right.C) as HasId { fn Id() -> i32 { return 8; } }
impl Wrap(typeof(X.(Left.I.F))) as HasId { fn Id() -> i32 { return 9; } }
impl Wrap(typeof(X.(Right.I.F))) as HasId { fn Id() -> i32 { return 10; } }
impl Wrap(typeof(Y(i32).(J.F))) as HasId { fn Id() -> i32 { return 11; } }
impl Wrap(typeof(Left.(J.F))) as HasId { fn Id() -> i32 { return 12; } }
impl Wrap(typeof(Right.(J.F))) as HasId { fn Id() -> i32 { return 13; } }
