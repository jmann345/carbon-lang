// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   4
//   5
//   6
//   7
//
// Named constraints of the same name in different classes, and interfaces of
// the same name in generic classes, are different arguments of a class, so each
// gets its own `impl` of an interface.

import Core library "io";

class Left { constraint N {} }
class Right { constraint N {} }
class A(T: type) { interface I {} }
class B(T: type) { interface I {} }

class Wrap(T: type) {}
interface HasId { fn Id() -> i32; }

impl Wrap(Left.N) as HasId { fn Id() -> i32 { return 1; } }
impl Wrap(Right.N) as HasId { fn Id() -> i32 { return 2; } }
impl Wrap(A(i32).I) as HasId { fn Id() -> i32 { return 3; } }
impl Wrap(A(bool).I) as HasId { fn Id() -> i32 { return 4; } }
impl Wrap(B(i32).I) as HasId { fn Id() -> i32 { return 5; } }
impl Wrap(B(bool).I) as HasId { fn Id() -> i32 { return 6; } }
impl Wrap(Left) as HasId { fn Id() -> i32 { return 7; } }

fn Run() {
  Core.Print(Wrap(Left.N).(HasId.Id)());
  Core.Print(Wrap(Right.N).(HasId.Id)());
  Core.Print(Wrap(A(i32).I).(HasId.Id)());
  Core.Print(Wrap(A(bool).I).(HasId.Id)());
  Core.Print(Wrap(B(i32).I).(HasId.Id)());
  Core.Print(Wrap(B(bool).I).(HasId.Id)());
  Core.Print(Wrap(Left).(HasId.Id)());
}
