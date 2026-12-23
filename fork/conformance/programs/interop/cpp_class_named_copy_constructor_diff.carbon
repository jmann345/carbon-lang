// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
//
// A function that has the name of its class and takes a reference to an object
// of the class is a copy constructor in C++. Here it adds 100, so that the
// output shows each copy, also of a class that holds or extends the class. The
// other side of the comparison is the same program with C++ classes
// (cpp_class_named_copy_constructor_diff.diff.cpp).

import Core library "io";
import Cpp inline '''c++
#include <cstdio>
#include <vector>

// Knows its own address.
struct Text {
  explicit Text(int n) : n(n), self(this) {}
  Text(const Text& other) : n(other.n), self(this) {}
  ~Text() { n = -1; }
  int Get() const { return self == this ? n : -1; }
  int n;
  Text* self;
};

inline int Plus100(const int& n) { return n + 100; }
''';

base class Mutable {
  var text: Cpp.Text;
  fn Mutable(ref other: Self) -> Self {
    return {.text = Cpp.Text.Text(other.text.n + 100)};
  }
}
class Constant {
  var n: i32;
  fn Constant(ref other: const Self) -> Self {
    return {.n = Cpp.Plus100(other.n)};
  }
}
class Step {
  var n: i32;
  fn Step(ref other: Self, step: i32 = 100) -> Self {
    return {.n = other.n + step};
  }
}
class BoxOf(T: type) {
  var n: i32;
  var t: T;
}
class HoldsMutable { var member: Mutable; }
class ExtendsMutable {
  extend base: Mutable;
  var n: i32;
}
class HoldsConstant {
  var member: Constant;
  var n: i32;
}
class HoldsStep { var elements: array(Step, 2); }

fn MakeMutable(n: i32) -> HoldsMutable {
  return {.member = {.text = Cpp.Text.Text(n)}};
}
fn MakeConstant(n: i32) -> HoldsConstant {
  return {.member = {.n = n}, .n = 1};
}
fn ReadMutable(holds: HoldsMutable) -> i32 { return holds.member.text.Get(); }
fn ReadConstant(holds: HoldsConstant) -> i32 { return holds.member.n; }

inline Cpp '''c++
namespace Classes {
using Carbon::Constant;
using Carbon::ExtendsMutable;
using Carbon::HoldsConstant;
using Carbon::HoldsMutable;
using Carbon::HoldsStep;
using Carbon::MakeConstant;
using Carbon::MakeMutable;
using Carbon::Mutable;
using Carbon::ReadConstant;
using Carbon::ReadMutable;
using Carbon::Step;
using Box = Carbon::BoxOf<Mutable>;
}  // namespace Classes

using namespace Classes;

inline int TakeMutable(HoldsMutable holds) { return holds.member.text.Get(); }
inline int TakeConstant(HoldsConstant holds) { return holds.member.n; }
inline HoldsConstant PassConstant(HoldsConstant holds) { return holds; }
inline void Print(const char* what, int value) {
  std::printf("%s: %d\\n", what, value);
}
inline void Copies(HoldsMutable& mutable_ref, ExtendsMutable& extends,
                   Box& box, HoldsConstant& constant, HoldsStep& step) {
  HoldsMutable once = mutable_ref;
  HoldsMutable twice = once;
  Print("field", twice.member.text.Get());
  ExtendsMutable extends_copy = extends;
  Print("base", extends_copy.text.Get());
  Mutable direct(extends);
  Print("direct", direct.text.Get());
  Box box_copy = box;
  Print("generic", box_copy.t.text.Get());
  HoldsStep step_copy = step;
  Print("default argument", step_copy.elements[1].n);
  Step steps(step.elements[0], 5);
  Print("other argument", steps.n);
  Print("argument", TakeMutable(mutable_ref));
  Print("call result", TakeMutable(MakeMutable(1)));
  Print("constant argument", TakeConstant(constant));
  Print("constant result", PassConstant(constant).member.n);
  Print("read argument", ReadMutable(mutable_ref));
  Print("read call result", ReadConstant(MakeConstant(2)));
  int (*pointer)(HoldsMutable) = &ReadMutable;
  Print("pointer", pointer(mutable_ref));
  auto lambda = [constant] { return constant.member.n; };
  Print("lambda", lambda());
  std::vector<HoldsConstant> elements(2, constant);
  std::vector<HoldsConstant> elements_copy = elements;
  Print("vector", elements_copy[1].member.n);
  Print("original", mutable_ref.member.text.Get());
}
''';

fn Run() -> i32 {
  var mutable: HoldsMutable = MakeMutable(1);
  var extends: ExtendsMutable = {.base = {.text = Cpp.Text.Text(2)}, .n = 1};
  var box: BoxOf(Mutable) = {.n = 1, .t = {.text = Cpp.Text.Text(3)}};
  var constant: HoldsConstant = MakeConstant(4);
  var step: HoldsStep = {.elements = ({.n = 5}, {.n = 6})};
  Cpp.Copies(ref mutable, ref extends, ref box, ref constant, ref step);
  Core.Print(Cpp.TakeConstant(constant));
  return 0;
}
