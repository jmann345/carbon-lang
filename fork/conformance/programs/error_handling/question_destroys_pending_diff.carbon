// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// EXPECT-EXIT: 0
//
// When `?` returns early in the middle of an expression, it destroys the objects
// that the expression has made so far, each once and in the reverse order, as a
// C++ exception that is thrown at that place does
// (docs/design/error_handling.md, "Semantics and desugaring"). The C++ version
// throws where this one returns early. Each object prints its number when it is
// made and the negative number when it is destroyed.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
  fn Get(self, k: i32) -> i32 { return k; }
}
impl Object as Core.AddWith(i32) where .Result = i32 {
  fn Op(unused self, k: i32) -> i32 { return k; }
}
fn Make(id: i32) -> Object {
  Core.Print(id);
  return {.id = id};
}

fn Find(id: i32) -> Core.Optional(i32) {
  if (id > 3) { return Core.Optional(i32).Some(id); }
  return Core.Optional(i32).None();
}

fn Use(unused a: Object, unused b: Object, k: i32) -> i32 { return k; }
fn UseVar(var unused a: Object, k: i32) -> i32 { return k; }

class Inner {
  var object: Object;
  var k: i32;
}
class Record {
  var first: Object;
  var inner: Inner;
  var last: Object;
}
base class Base {
  var object: Object;
}
class Derived {
  extend base: Base;
  var k: i32;
}

fn UseClass(unused x: Inner, unused y: Object, unused k: i32) {}
fn UseConst(unused x: const Object, unused y: Object, unused k: i32) {}
fn VarMid(unused x: Object, var unused y: Object, unused k: i32) {}
fn Read(unused x: Object, k: i32) -> i32 { return k; }

fn Arguments(id: i32) -> Core.Optional(i32) {
  Use(Make(1), Make(2), Find(id)?);
  return Core.Optional(i32).None();
}
fn NestedCalls(id: i32) -> Core.Optional(i32) {
  Use(Make(1), Make(2), UseVar(Make(3), Find(id)?));
  return Core.Optional(i32).None();
}
fn ClassArg(id: i32) -> Core.Optional(i32) {
  UseClass({.object = Make(1), .k = 5}, Make(2), Find(id)?);
  return Core.Optional(i32).None();
}
fn ScalarField(id: i32, n: i32) -> Core.Optional(i32) {
  UseClass({.object = Make(1), .k = n}, Make(2), Find(id)?);
  return Core.Optional(i32).None();
}
fn ConstArg(id: i32) -> Core.Optional(i32) {
  UseConst(Make(1), Make(2), Find(id)?);
  return Core.Optional(i32).None();
}
fn VarArg(id: i32) -> Core.Optional(i32) {
  VarMid(Make(1), Make(2), Read(Make(3), Find(id)?));
  return Core.Optional(i32).None();
}
fn Operand(id: i32) -> Core.Optional(i32) {
  Make(1) + Make(2).Get(Find(id)?);
  return Core.Optional(i32).None();
}
fn Variable(id: i32) -> Core.Optional(i32) {
  var unused a: Object = Make(1);
  var unused b: Object = Make(Find(id)?);
  return Core.Optional(i32).None();
}
fn Fields(id: i32) -> Core.Optional(i32) {
  var unused record: Record = {.first = Make(1),
                               .inner = {.object = Make(2), .k = Find(id)?},
                               .last = Make(3)};
  return Core.Optional(i32).None();
}
fn BasePart(id: i32) -> Core.Optional(i32) {
  var unused derived: Derived = {.base = {.object = Make(1)}, .k = Find(id)?};
  return Core.Optional(i32).None();
}
fn Elements(id: i32) -> Core.Optional(i32) {
  var unused objects: array(Object, 2) = (Make(1), Make(Find(id)?));
  return Core.Optional(i32).None();
}
fn Arm(id: i32) -> Core.Optional(i32) {
  Use(Make(1), Make(2), if id < 9 then UseVar(Make(3), Find(id)?) else 0);
  return Core.Optional(i32).None();
}
fn Assigned(id: i32) -> Core.Optional(i32) {
  var inner: Inner = {.object = Make(1), .k = 0};
  inner = {.object = Make(2), .k = Find(id)?};
  return Core.Optional(i32).Some(inner.k);
}

// The parts of an unfinished result are destroyed before the result of the
// early return takes their place, and so is what was made after them.
class Outcome {
  var object: Object;
  var k: i32;
}
impl Outcome as Core.Try where .ContinueType = i32 and .BreakType = () {
  fn Branch(self) -> Core.ControlFlow(i32, ());
  fn FromBreak(unused b: ()) -> Self { return {.object = Make(9), .k = 0}; }
}
fn Result(id: i32) -> Outcome { return {.object = Make(1), .k = Find(id)?}; }
fn CallInResult(id: i32) -> Outcome {
  return {.object = Make(1), .k = Use(Make(2), Make(3), Find(id)?)};
}
fn MethodInResult(id: i32) -> Outcome {
  return {.object = Make(1), .k = Make(2).Get(Find(id)?)};
}

// Compare normal completion and early return for the same expressions.
fn Common(id: i32) {
  Core.Print(100);
  Arguments(id);
  Core.Print(101);
  Variable(id);
  Core.Print(102);
  Fields(id);
  Core.Print(103);
  BasePart(id);
  Core.Print(104);
  Elements(id);
  Core.Print(105);
  Arm(id);
  Core.Print(106);
  Result(id);
  Core.Print(107);
  CallInResult(id);
  Core.Print(108);
  MethodInResult(id);
  // The inner call can materialize its argument before the outer call
  // materializes earlier arguments. Both paths destroy the newest object first.
  Core.Print(109);
  NestedCalls(id);
  Core.Print(110);
  Operand(id);
  // The first object is older even when the outer call converts its first
  // argument after checking Make(2).
  Core.Print(112);
  ClassArg(id);
  Core.Print(113);
  ConstArg(id);
  // The third object belongs to Read, outside the initializer of y.
  Core.Print(114);
  VarArg(id);
  // Copying an integer field leaves the order at 112 unchanged.
  Core.Print(115);
  ScalarField(id, 5);
}

fn Run() -> i32 {
  Common(5);
  Common(2);
  // An assignment does not destroy the old value yet
  // (types/class_assign_destroys_old_value.carbon).
  Core.Print(111);
  Assigned(2);
  return 0;
}
