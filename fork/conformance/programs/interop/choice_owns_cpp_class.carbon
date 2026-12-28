// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   21
//   0
//   21
//   4
//   0
//
// A choice copies and destroys an object of a C++ class with the copy constructor
// and the destructor of the class. An assignment moves it by copying its bytes,
// which the attribute allows, as `std::shared_ptr` does in this toolchain.

import Core library "io";
import Cpp inline '''
inline int copies = 0;
inline int objects = 0;
struct [[clang::trivial_abi]] Counted {
  explicit Counted(int n) : n(n) { ++objects; }
  Counted(const Counted& o) : n(o.n + 10) { ++copies; ++objects; }
  auto operator=(const Counted&) -> Counted& = delete;
  ~Counted() { --objects; }
  int n;
};
''';

choice Holder { Some(c: Cpp.Counted), None }

fn Number(h: Holder) -> i32 {
  match (h) {
    case .Some(c: Cpp.Counted) => { return c.n; }
    case .None => { return 0; }
  }
  return 0;
}

fn Use() {
  var first: Holder = Holder.Some(Cpp.Counted.Counted(1));
  var second: Holder = first;
  var third: Holder = Holder.None;
  Core.Print(Number(first));
  Core.Print(Number(second));
  Core.Print(Number(third));
  third = first;
  Core.Print(Number(third));
  third = Holder.Some(Cpp.Counted.Counted(5));
}

fn Run() {
  Use();
  Core.Print(Cpp.copies);
  Core.Print(Cpp.objects);
}
