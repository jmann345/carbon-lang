// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -21
//   21
//   -22
//   40
//   43
//   50
//   66
//
// Both interfaces omit the result. The two additions return fresh tags,
// but simple assignment returns a reference to a tag that stays alive.
// The running totals count each operation once.

import Core library "io";
import Cpp inline '''c++
enum class Tag : int { First = 21, Second = 22, Borrowed = 23 };
struct Total {
  int sum;
  static auto Make() -> Total { return Total{0}; }
  auto operator+=(int n) noexcept -> Tag {
    sum += n;
    return static_cast<Tag>(n);
  }
  auto operator=(int n) noexcept -> Tag& {
    sum += n;
    static Tag held = Tag::Borrowed;
    return held;
  }
};
''';

impl Cpp.Tag as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(-(self as i32)); }
}

fn Add[T: Core.AddAssignWith(i32)](ref dst: T, n: i32) {
  dst += n;
  Core.Print(40);
}

fn Set[T: Core.AssignWith(i32)](ref dst: T, n: i32) {
  dst = n;
  Core.Print(50);
}

fn Run() {
  var total: Cpp.Total = Cpp.Total.Make();
  let first: i32 = 21;
  total += first;
  Core.Print(total.sum);
  Add(ref total, 22);
  Core.Print(total.sum);
  Set(ref total, 23);
  Core.Print(total.sum);
}
