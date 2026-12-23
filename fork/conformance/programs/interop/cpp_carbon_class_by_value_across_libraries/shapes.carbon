// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

import Cpp inline '''c++
#ifndef TRACKED
#define TRACKED
struct Tracked {
  Tracked* self;
  int id;
  explicit Tracked(int id) : self(this), id(id) {}
  Tracked(const Tracked& other) : self(this), id(other.id) {}
  ~Tracked() { id = self == this ? 0 : -1; }
  int Id() const { return self == this ? id : -1; }
};
#endif
''';

class Point { var x: i32; var y: i32; }
class Named {
  var place: Point;
  var tracked: Cpp.Tracked;
}
// The function of the class is a copy constructor in C++.
class Counted {
  var n: i32;
  fn Counted(ref other: Self) -> Self { return {.n = other.n + 100}; }
}

inline Cpp '''c++
int TakePoint(Carbon::Point point) { return point.x * 10 + point.y; }
Carbon::Point MakePoint(int x) { return {x, x + 1}; }
int TakeNamed(Carbon::Named named) {
  return named.place.y * 10 + named.tracked.Id();
}
int TakeCounted(Carbon::Counted counted) { return counted.n; }
Carbon::Named MakeNamed(int n) { return {{n, n + 1}, Tracked(n + 2)}; }
''';

// This file destroys objects of both classes.
fn Sum() -> i32 {
  var point: Point = {.x = 1, .y = 2};
  var named: Named = {.place = {.x = 1, .y = 2}, .tracked = Cpp.Tracked.Tracked(3)};
  return point.x + point.y + named.tracked.Id();
}
