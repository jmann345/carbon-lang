// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   -2
//   -1
//   100
//   1
//   -1
//   101
//   1
//   2
//   -2
//   -1
//   102
//   1
//   2
//   3
//   -3
//   -2
//   -1
//   9
//   -9
//   103
//   1
//   2
//   -2
//   -1
//   9
//   -9
//   104
//   1
//   2
//   -2
//   -1
//   9
//   -9
//   0
//   200
//   1
//   2
//   -2
//   -1
//   100
//   1
//   -1
//   101
//   1
//   2
//   -2
//   -1
//   102
//   1
//   2
//   3
//   -3
//   -2
//   -1
//   9
//   -9
//   103
//   1
//   2
//   -2
//   -1
//   9
//   -9
//   104
//   1
//   2
//   -2
//   -1
//   9
//   -9
//   0
//   1
//   2
//   -2
//   -1
//   0
//   1
//   2
//   -2
//   0
//   -200
//   -100
//
// In a template and in a checked generic, `?` destroys the objects that the
// expression has made when it returns early, also those that a deferred call
// makes. In an assignment, the new value is made in a temporary, which nothing
// else destroys. But in a checked generic, that of a class with a C++ object that
// is not trivially relocatable is still made in the variable itself, so the
// variable destroys its parts, and nothing destroys the old value, object 1.
// Which of the two applies is known only when the type is. The finished parts of
// a result and what was made after them are destroyed before
// the result of the early return, object 9, is made.

import Core library "io";
import Cpp inline '''c++
extern "C" int printf(const char*, ...);
struct CppObject {
  explicit CppObject(int id) : id(id) { printf("%d\\n", id); }
  CppObject(const CppObject& other) : id(other.id) {}
  ~CppObject() { printf("%d\\n", -id); }
  int Get(int k) const { return k; }
  int id;
};
inline CppObject MakeCpp(int id) { return CppObject(id); }
''';

interface Makes {
  fn Make(id: i32) -> Self;
  fn Get(self, k: i32) -> i32;
}
class Object {
  var id: i32;
  fn Get(unused self, k: i32) -> i32 { return k; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
impl Object as Makes {
  fn Make(id: i32) -> Self {
    Core.Print(id);
    return {.id = id};
  }
  fn Get(unused self, k: i32) -> i32 { return k; }
}
impl Cpp.CppObject as Makes {
  fn Make(id: i32) -> Self { return Cpp.MakeCpp(id); }
  fn Get(unused self, k: i32) -> i32 { return k; }
}

fn Find(id: i32) -> Core.Optional(i32) {
  if (id > 3) { return Core.Optional(i32).Some(id); }
  return Core.Optional(i32).None();
}

fn Use[T: Core.Destroy](unused a: T, unused b: T, k: i32) -> i32 { return k; }

class Holder(T: Core.Destroy) {
  var object: T;
  var k: i32;
}
final impl forall [T: Makes & Core.Destroy] Holder(T) as Core.Try
    where .ContinueType = i32 and .BreakType = () {
  fn Branch(self) -> Core.ControlFlow(i32, ()) {
    return Core.ControlFlow(i32, ()).Continue(self.k);
  }
  fn FromBreak(unused b: ()) -> Self { return {.object = T.Make(9), .k = 0}; }
}

fn Arguments[template T: type](unused type_of: T*) -> Core.Optional(i32) {
  Use((T as Makes).Make(1), (T as Makes).Make(2), Find(3)?);
  return Core.Optional(i32).None();
}
fn Field[template T: type](unused type_of: T*) -> Core.Optional(i32) {
  var unused holder: Holder(T) =
      {.object = (T as Makes).Make(1), .k = Find(3)?};
  return Core.Optional(i32).None();
}
fn Assign[template T: type](unused type_of: T*) -> Core.Optional(i32) {
  var holder: Holder(T) = {.object = (T as Makes).Make(1), .k = 0};
  holder = {.object = (T as Makes).Make(2), .k = Find(3)?};
  return Core.Optional(i32).Some(holder.k);
}
fn AssignChecked[T: Makes & Core.Destroy](unused type_of: T*)
    -> Core.Optional(i32) {
  var holder: Holder(T) = {.object = T.Make(1), .k = 0};
  holder = {.object = T.Make(2), .k = Find(3)?};
  return Core.Optional(i32).Some(holder.k);
}
fn CallInResult[template T: Makes & Core.Destroy](unused type_of: T*)
    -> Holder(T) {
  return {.object = T.Make(1), .k = Use(T.Make(2), T.Make(3), Find(3)?)};
}
fn MethodInResult[template T: Makes & Core.Destroy](unused type_of: T*)
    -> Holder(T) {
  return {.object = T.Make(1), .k = T.Make(2).Get(Find(3)?)};
}
fn MethodInResultChecked[T: Makes & Core.Destroy](unused type_of: T*)
    -> Holder(T) {
  return {.object = T.Make(1), .k = T.Make(2).Get(Find(3)?)};
}

fn All[template T: Makes & Core.Destroy](type_of: T*) {
  Arguments(type_of);
  Core.Print(100);
  Field(type_of);
  Core.Print(101);
  Assign(type_of);
  Core.Print(102);
  CallInResult(type_of);
  Core.Print(103);
  MethodInResult(type_of);
  Core.Print(104);
  MethodInResultChecked(type_of);
}

fn Run() -> i32 {
  var object: Object = {.id = 100};
  All(&object);
  Core.Print(0);
  var cpp_object: Cpp.CppObject = Cpp.MakeCpp(200);
  All(&cpp_object);
  Core.Print(0);
  AssignChecked(&object);
  Core.Print(0);
  AssignChecked(&cpp_object);
  Core.Print(0);
  return 0;
}
