// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   33
//   -3
//   22
//   -2
//   0
//   40
//   20
//   50
//   20
//
// Observe prints the argument in the tens place and the live object's ID
// in the units place. Each selected Tracked must survive that call, then
// print its negative ID before the next element. Zero takes the other arm
// and stops the reduction. Plain needs no cleanup for the same expression.

import Cpp inline '''c++
extern "C" int printf(const char*, ...);
inline int live = 0;

struct Tracked {
  int id;
  explicit Tracked(int n) : id(n) { if (id) live = id; }
  Tracked(const Tracked&) = delete;
  ~Tracked() {
    if (id) {
      printf("%d\\n", -id);
      live = 0;
    }
  }
  static Tracked Make(int n) { return Tracked(n); }
  int Get() const { return id; }
};

struct Plain {
  int id;
  explicit Plain(int n) : id(n) {}
  static Plain Make(int n) { return Plain(n); }
  int Get() const { return id; }
};

[[gnu::noinline]] inline bool Observe(int id) {
  printf("%d\\n", 10 * id + live);
  return id != 0;
}
''';

interface Number { fn Value(self) -> i32; }
impl i32 as Number { fn Value(self) -> i32 { return self; } }
impl bool as Number {
  fn Value(self) -> i32 { return if self then 2 else 0; }
}

fn All[template U: type, ... each T: Number](
    unused ref seed: U, enabled: bool, ... each x: each T) -> bool {
  return enabled and ...and Cpp.Observe(
      if each x.Value() > 0 then U.Make(each x.Value()).Get() else 0);
}

fn Run() -> i32 {
  var tracked: Cpp.Tracked = Cpp.Tracked.Tracked(0);
  var plain: Cpp.Plain = Cpp.Plain.Plain(0);
  if (All(ref tracked, false, 3 as i32, true, 0 as i32, true)) { return 1; }
  if (All(ref tracked, true, 3 as i32, true, 0 as i32, true)) { return 2; }
  if (All(ref plain, true, 4 as i32, true, 5 as i32, true)) { return 0; }
  return 3;
}
