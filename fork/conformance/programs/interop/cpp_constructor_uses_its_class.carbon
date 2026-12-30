// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   11
//   5
//   4
//
// The code of a constructor gives an object of its class to a C++ template. C++
// uses a class whose constructor has an error that C++ never comes to.

import Core library "io";
import Cpp;

inline Cpp '''c++
template <typename T, int N = sizeof(T)>
int ConsumePointer(T* t) { return t->k + N; }
template <typename T>
int ConsumeCopy(T t) { return t.k + static_cast<int>(sizeof(T)); }
''';

class Pointer(T: Core.Copy) {
  var k: i32;
  fn Pointer(unused v: T) -> auto {
    var r: Self = {.k = 7};
    return {.k = Cpp.ConsumePointer(&r)} as Self;
  }
}
class Copied(T: Core.Copy) {
  var k: i32;
  fn Copied(unused v: T) -> auto {
    return {.k = Cpp.ConsumeCopy({.k = 7} as Self)} as Self;
  }
}
class ErrorInBody(template T: type) {
  var k: i32;
  fn ErrorInBody(v: T*) -> auto { return v->Foo(); }
}
class ErrorInParameter(template T: type) {
  var k: i32;
  fn ErrorInParameter(unused v: T.Inner*) -> Self { return {.k = 1}; }
}

inline Cpp '''c++
inline int CallPointer() {
  Carbon::Pointer<int> object(3);
  return object.k;
}
inline int CallCopied() {
  Carbon::Copied<int> object(3);
  return object.k;
}
inline int UseErrorInBody() {
  Carbon::ErrorInBody<int> object{5};
  return object.k;
}
inline int UseErrorInParameter() {
  return sizeof(Carbon::ErrorInParameter<int>);
}
''';

fn Run() {
  Core.Print(Cpp.CallPointer());
  Core.Print(Cpp.CallCopied());
  Core.Print(Cpp.UseErrorInBody());
  Core.Print(Cpp.UseErrorInParameter());
}
