// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

import Cpp inline '''c++
int plain = 1;
int Twice(int n) { return 2 * n; }
int (*twice)(int) = Twice;
extern "C" {
int in_c = 3;
int GetInC() { return in_c; }
}
extern "C" int Alias(int n) __attribute__((alias("_Z5Twicei")));
asm(".globl label_in_asm; label_in_asm:");
namespace Outer {
int in_namespace = 4;
struct Counter {
  static int count;
  int Next();
};
int Counter::count = 5;
int Counter::Next() { return ++count; }
}
struct Shape {
  virtual ~Shape();
  virtual int Sides() { return 4; }
};
Shape::~Shape() {}
struct Cube : virtual Shape {
  ~Cube();
  int Sides() override { return 6; }
};
Cube::~Cube() {}
''';
