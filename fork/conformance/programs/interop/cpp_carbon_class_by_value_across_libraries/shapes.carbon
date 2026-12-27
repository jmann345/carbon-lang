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
// This has padding at the end, in the half that also holds `w`.
class Weight { var x: f64; var w: f32; }
class Named {
  var place: Point;
  var tracked: Cpp.Tracked;
}

// C++ doesn't know the object in a `File`, because an `impl` destroys it.
class Handle {
  var descriptor: i32;
  impl as Core.DestroyImpl { fn Op(ref unused self) {} }
}
class File { adapt Handle; }
class Place { adapt Point; }
choice Answer { None, Some(value: i32) }

fn OpenFile(n: i32) -> File { return ({.descriptor = n} as Handle) as File; }
fn Descriptor(file: File*) -> i32 { return (*file as Handle).descriptor; }
fn PlaceAt(n: i32) -> Place { return ({.x = 0, .y = n} as Point) as Place; }
fn Height(place: Place) -> i32 { return (place as Point).y; }
fn Say(n: i32) -> Answer { return Answer.Some(n); }
fn Hear(answer: Answer*) -> i32 {
  match (*answer) {
    case .Some(value: i32) => { return value; }
    default => { return 0; }
  }
}

inline Cpp '''c++
int TakePoint(Carbon::Point point) { return point.x * 10 + point.y; }
Carbon::Point MakePoint(int x) { return {x, x + 1}; }
int TakeWeight(Carbon::Weight weight, int n) {
  return static_cast<int>(weight.x * 100 + weight.w * 10) + n;
}
Carbon::Weight MakeWeight(int x) { return {x + 0.5, x + 0.25f}; }
int TakeNamed(Carbon::Named named) {
  return named.place.y * 10 + named.tracked.Id();
}
Carbon::Named MakeNamed(int n) { return {{n, n + 1}, Tracked(n + 2)}; }
int TakeFile(Carbon::File file) { return Carbon::Descriptor(&file); }
Carbon::File MakeFile(int n) { return Carbon::OpenFile(n); }
int TakePlace(Carbon::Place place) { return Carbon::Height(place); }
Carbon::Place MakePlace(int n) { return Carbon::PlaceAt(n); }
int TakeAnswer(Carbon::Answer answer) { return Carbon::Hear(&answer); }
Carbon::Answer MakeAnswer(int n) { return Carbon::Say(n); }
''';

// This file destroys objects of both classes.
fn Sum() -> i32 {
  var point: Point = {.x = 1, .y = 2};
  var named: Named = {.place = {.x = 1, .y = 2}, .tracked = Cpp.Tracked.Tracked(3)};
  var weight: Weight = {.x = 1.0, .w = 2.0};
  return point.x + point.y + named.tracked.Id() +
         Cpp.TakeWeight(weight, -120);
}
