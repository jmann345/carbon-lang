// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   34
//   56
//   45
//   67
//   383
//   604
//   789
//
// C++ functions of a library take and return the library's Carbon classes by
// value, and C++ in another file calls them. Both files have to agree on how
// C++ passes the classes: a class with only scalar fields in registers, also in
// the file that imports it, and one that holds a C++ object by address. For an
// adapter, that depends on what it adapts.

import Core library "io";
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
import library "shapes";

inline Cpp '''c++
int TakePoint(Carbon::Point point);
Carbon::Point MakePoint(int x);
int TakeWeight(Carbon::Weight weight, int n);
Carbon::Weight MakeWeight(int x);
int CallWithWeight(Carbon::Weight weight, int n) {
  return TakeWeight(weight, n);
}
int TakeNamed(Carbon::Named named);
Carbon::Named MakeNamed(int n);
int TakeFile(Carbon::File file);
Carbon::File MakeFile(int n);
int TakePlace(Carbon::Place place);
Carbon::Place MakePlace(int n);
int TakeAnswer(Carbon::Answer answer);
Carbon::Answer MakeAnswer(int n);
int PassFilePlaceAndAnswer() {
  return TakeFile(MakeFile(7)) * 100 + TakePlace(MakePlace(8)) * 10 +
         TakeAnswer(MakeAnswer(9));
}
''';

fn GetPoint() -> Point { return {.x = 3, .y = 4}; }
fn GetNamed() -> Named {
  return {.place = GetPoint(), .tracked = Cpp.Tracked.Tracked(5)};
}

fn Run() -> i32 {
  Core.Print(Sum());
  Core.Print(Cpp.TakePoint(GetPoint()));
  Core.Print(Cpp.TakePoint(Cpp.MakePoint(5)));
  Core.Print(Cpp.TakeNamed(GetNamed()));
  Core.Print(Cpp.TakeNamed(Cpp.MakeNamed(5)));
  Core.Print(Cpp.TakeWeight({.x = 3.5, .w = 3.0}, 3));
  Core.Print(Cpp.CallWithWeight(Cpp.MakeWeight(5), 2));
  Core.Print(Cpp.PassFilePlaceAndAnswer());
  return 0;
}
