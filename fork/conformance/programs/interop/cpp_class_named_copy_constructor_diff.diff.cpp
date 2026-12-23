// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// The C++ side of cpp_class_named_copy_constructor_diff.carbon: the same
// functions, with C++ classes in place of the Carbon ones.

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

struct Mutable {
  explicit Mutable(int n) : text(n) {}
  explicit Mutable(Mutable& other) : text(other.text.n + 100) {}
  Text text;
};
struct Constant {
  explicit Constant(int n) : n(n) {}
  explicit Constant(const Constant& other) : n(Plus100(other.n)) {}
  int n;
};
struct Step {
  explicit Step(int n) : n(n) {}
  explicit Step(Step& other, int step = 100) : n(other.n + step) {}
  int n;
};
template <typename T>
struct BoxOf {
  int n;
  T t;
};
using Box = BoxOf<Mutable>;
struct HoldsMutable {
  Mutable member;
};
struct ExtendsMutable : Mutable {
  explicit ExtendsMutable(int n) : Mutable(n), n(1) {}
  int n;
};
struct HoldsConstant {
  Constant member;
  int n;
};
struct HoldsStep {
  Step elements[2];
};

inline HoldsMutable MakeMutable(int n) { return {Mutable(n)}; }
inline HoldsConstant MakeConstant(int n) { return {Constant(n), 1}; }
inline int ReadMutable(HoldsMutable holds) { return holds.member.text.Get(); }
inline int ReadConstant(HoldsConstant holds) { return holds.member.n; }

inline int TakeMutable(HoldsMutable holds) { return holds.member.text.Get(); }
inline int TakeConstant(HoldsConstant holds) { return holds.member.n; }
inline HoldsConstant PassConstant(HoldsConstant holds) { return holds; }
inline void Print(const char* what, int value) {
  std::printf("%s: %d\n", what, value);
}
inline void Copies(HoldsMutable& mutable_ref, ExtendsMutable& extends, Box& box,
                   HoldsConstant& constant, HoldsStep& step) {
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

int main() {
  HoldsMutable mutable_object = MakeMutable(1);
  ExtendsMutable extends(2);
  Box box = {1, Mutable(3)};
  HoldsConstant constant = MakeConstant(4);
  HoldsStep step = {{Step(5), Step(6)}};
  Copies(mutable_object, extends, box, constant, step);
  std::printf("%d\n", TakeConstant(constant));
}
