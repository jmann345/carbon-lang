// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   17
//   0
//   27
//   1
//   17
//   1
//
// Both a template and a checked generic initialize the slot by copying.
// Passing a live reference to Set invokes operator= exactly once.

import Core library "io";
import Cpp inline '''c++
inline int assigns = 0;
struct Sample {
  int n;
  explicit Sample(int n) : n(n) {}
  Sample(const Sample& s) : n(s.n + 10) {}
  Sample& operator=(const Sample& s) {
    ++assigns;
    n = s.n + 20;
    return *this;
  }
  ~Sample() {}
};
''';

fn Init[template T: Core.Destroy](ref raw: Core.MaybeUnformed(T), src: T) {
  raw unsafe as T = src;
}

fn Checked[T: Core.Copy & Core.Assign & Core.Destroy](
    ref raw: Core.MaybeUnformed(T), src: T) {
  raw unsafe as T = src;
}

fn Set[template T: type](ref dst: T, src: T) { dst = src; }

fn Run() -> i32 {
  var source: Cpp.Sample = Cpp.Sample.Sample(7);
  var raw: Core.MaybeUnformed(Cpp.Sample);
  Init(ref raw, source);
  Core.Print((raw unsafe as Cpp.Sample).n);
  Core.Print(Cpp.assigns);
  Set(ref (raw unsafe as Cpp.Sample), source);
  Core.Print((raw unsafe as Cpp.Sample).n);
  Core.Print(Cpp.assigns);
  Core.SelfDestruct(ref (raw unsafe as Cpp.Sample));
  Checked(ref raw, source);
  Core.Print((raw unsafe as Cpp.Sample).n);
  Core.Print(Cpp.assigns);
  Core.SelfDestruct(ref (raw unsafe as Cpp.Sample));
  return 0;
}
