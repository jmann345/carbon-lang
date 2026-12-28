// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   -8
//   7
//   -7
//   -70
//   6
//   -60
//   5
//   -5
//
// The end of a scope runs the destructor of a C++ object, wherever C++ defines
// it: outside of the class, for a class with a base class and one with a virtual
// function, and for one that is a field of a Carbon class.

import Core library "io";
import Cpp inline '''c++
#include <cstdio>
inline void Print(int n) {
  std::printf("%d\\n", n);
  std::fflush(stdout);
}

struct Plain {
  int z = 8;
  ~Plain();
};
Plain::~Plain() { Print(-z); }

struct Base {
  ~Base();
};
Base::~Base() { Print(-70); }
struct Derived : Base {
  int z = 7;
  ~Derived();
};
Derived::~Derived() { Print(-z); }

struct Member {
  ~Member() { Print(-60); }
};
struct Defaulted {
  Member member;
  int z = 6;
  ~Defaulted();
};
Defaulted::~Defaulted() = default;

struct Virtual {
  int z = 5;
  virtual ~Virtual();
};
Virtual::~Virtual() { Print(-z); }
''';

class Holder { var member: Cpp.Virtual; }

fn UsePlain() {
  var object: Cpp.Plain = Cpp.Plain.Plain();
  Core.Print(object.z);
}
fn UseDerived() {
  var object: Cpp.Derived = Cpp.Derived.Derived();
  Core.Print(object.z);
}
fn UseDefaulted() {
  var object: Cpp.Defaulted = Cpp.Defaulted.Defaulted();
  Core.Print(object.z);
}
fn UseVirtual() {
  var holder: Holder = {.member = Cpp.Virtual.Virtual()};
  Core.Print(holder.member.z);
}

fn Run() {
  UsePlain();
  UseDerived();
  UseDefaulted();
  UseVirtual();
}
