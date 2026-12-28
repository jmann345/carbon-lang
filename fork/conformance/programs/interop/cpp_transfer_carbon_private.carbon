// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// KNOWN-FAIL: OUTPUT-MISMATCH a checked operator needlessly copies its second argument
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   21
//   1
//   141
//   1
//   21
//
// An explicit Carbon copy is available even though the C++ copy
// constructor is private. It must not affect overload selection.

import Core library "io";
import Cpp inline '''c++
inline int copies = 0;
inline int Copies() { return copies; }
struct Offset {
  int n;
  explicit Offset(int i) : n(i) {}
 private:
  Offset(const Offset& x) : n(x.n) {}
};
inline Offset Clone(const Offset& x) { ++copies; return Offset(x.n); }
struct Total {
  int n;
  explicit Total(int i) : n(i) {}
  void operator+=(Offset&& y) & { n += ++y.n; }
  void operator+=(const Offset&& y) & { n += 100 + y.n; }
};
''';

impl Cpp.Offset as Core.Copy {
  fn Op(self) -> Self { return Cpp.Clone(self); }
}

fn Accumulate[U: Core.Copy, T: Core.AddAssignWith(U)](ref x: T, y: U) {
  x += y;
}

fn Run() {
  var x: Cpp.Total = Cpp.Total.Total(20);
  var y: Cpp.Offset = Cpp.Offset.Offset(21);
  var z: Cpp.Offset = y.(Core.Copy.Op)();
  Core.Print(z.n);
  Core.Print(Cpp.Copies());
  Accumulate(ref x, y);
  Core.Print(x.n);
  Core.Print(Cpp.Copies());
  Core.Print(y.n);
}
