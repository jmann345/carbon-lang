// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// KNOWN-FAIL: OUTPUT-MISMATCH in a template, the object that a method is bound to by a compound member access is not destroyed when `?` in the arguments returns early
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -1
//   100
//   1
//   -1
//   101
//   1
//   -1
//   102
//   1
//   -1
//   103
//   1
//   -1
//   104
//   1
//   -1
//   105
//   1
//   2
//   -2
//   -1
//   106
//   1
//   -1
//   107
//   -11
//   -10
//
// In a template, only the specific knows what `x.(T.F)` names. A method is bound
// to the object, which the call converts after its arguments. For a field that
// can be called, the access has converted the object already. In both cases the
// object is destroyed once, whether or not a `?` in the arguments returns early.
// The same holds for an element of a tuple. If the object is a tuple literal, its
// elements are destroyed.

import Core library "io";
import Cpp inline '''c++
using Callback = int (*)(int);
inline int Double(int k) { return 2 * k; }
inline Callback GetDouble() { return Double; }
''';

interface Uses {
  fn Make(id: i32) -> Self;
  fn Get(self, k: i32) -> i32;
}
interface Makes { fn Make(id: i32) -> Self; }
interface Eats { fn Eat(self, k: i32) -> i32; }

class HasMethod {
  var id: i32;
  fn F(unused self, k: i32) -> i32 { return k; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
  impl as Makes {
    fn Make(id: i32) -> Self {
      Core.Print(id);
      return {.id = id};
    }
  }
}
class HasField {
  var id: i32;
  var F: Cpp.Callback;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
  impl as Makes {
    fn Make(id: i32) -> Self {
      Core.Print(id);
      return {.id = id, .F = Cpp.GetDouble()};
    }
  }
}

fn Find(id: i32) -> Core.Optional(i32) {
  if (id > 3) { return Core.Optional(i32).Some(id); }
  return Core.Optional(i32).None();
}

fn Call[template T: type](unused type_of: T*, id: i32) -> Core.Optional(i32) {
  return Core.Optional(i32).Some((T as Makes).Make(1).(T.F)(Find(id)?));
}
fn CallElement[template T: type](unused type_of: T*, id: i32)
    -> Core.Optional(i32) {
  return Core.Optional(i32).Some(
      ((T as Makes).Make(1), Cpp.GetDouble()).(1)(Find(id)?));
}
impl forall [T: type] (T, T) as Eats {
  fn Eat(unused self, k: i32) -> i32 { return k; }
}
fn CallLiteral[template T: type](unused type_of: T*, id: i32)
    -> Core.Optional(i32) {
  return Core.Optional(i32).Some(
      ((T as Makes).Make(1), (T as Makes).Make(2)).(Eats.Eat)(Find(id)?));
}

impl HasMethod as Uses {
  fn Make(id: i32) -> Self { return HasMethod.(Makes.Make)(id); }
  fn Get(unused self, k: i32) -> i32 { return k; }
}
fn CallOfConstraint[template T: Uses & Core.Destroy](unused type_of: T*)
    -> Core.Optional(i32) {
  let k: i32 = T.Make(1).(Uses.Get)(Find(3)?);
  return Core.Optional(i32).Some(k);
}

fn Run() -> i32 {
  var method: HasMethod = {.id = 10};
  var field: HasField = {.id = 11, .F = Cpp.GetDouble()};
  Call(&method, 2);
  Core.Print(100);
  Call(&field, 2);
  Core.Print(101);
  CallElement(&method, 2);
  Core.Print(102);
  Call(&method, 5);
  Core.Print(103);
  Call(&field, 5);
  Core.Print(104);
  CallElement(&method, 5);
  Core.Print(105);
  CallLiteral(&method, 2);
  Core.Print(106);
  CallOfConstraint(&method);
  Core.Print(107);
  return 0;
}
