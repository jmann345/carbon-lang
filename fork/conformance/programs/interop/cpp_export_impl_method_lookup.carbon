// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   10
//   5
//   6
//   3
//   4
//
// C++ also looks up names that it does not call: to detect a member, and to
// find what a derived class's own member hides. That is no use of the function
// of an impl (F-044), so nothing is reported for one that C++ cannot have or
// cannot call, and an impl that is defined later is no error.

import Core library "io";
import Cpp;

class NoCopy {
  var n: i32;
}

interface HasTake {
  fn Take(self: Self, var x: NoCopy) -> i32;
}

base class Count {
  var n: i32;
  // `Next` returns a `Core.Optional`, which has no C++ type.
  extend impl as Core.Iterate where .ElementType = i32 and .CursorType = i32 {
    fn NewCursor(unused self: Self) -> i32 { return 0; }
    fn Next(self: Self, ref cursor: i32) -> Core.Optional(i32) {
      if (cursor >= self.n) { return Core.Optional(i32).None(); }
      cursor += 1;
      return Core.Optional(i32).Some(cursor);
    }
  }
  extend impl as HasTake {
    fn Take(unused self: Self, var x: NoCopy) -> i32 { return x.n; }
  }
}

inline Cpp '''
struct List { List* tail = nullptr; List* Next() const { return tail; } };
template <class T> auto IsList(const T& t, int) -> decltype(t.Next(), 1) { return 1; }
template <class T> int IsList(const T&, long) { return 0; }
int Detect() { return IsList(List(), 0) * 10 + IsList(Carbon::Count(), 0); }

struct D : Carbon::Count {
  int Next(int x) const { return x; }
  int Take(int x) const { return x + 1; }
};
int CallNext() { return D().Next(5); }
int CallTake() { return D().Take(5); }
''';

interface Tag {}
interface HasGet {
  fn Get(self: Self) -> i32;
}
base class Base {
  extend impl as HasGet {
    fn Get(unused self: Self) -> i32 { return 1; }
  }
}
base class Derived {
  extend base: Base;
  impl as Tag {}
}
impl forall [T: Tag] T as HasGet {
  fn Get(unused self: Self) -> i32 { return 2; }
}
inline Cpp '''
struct E : Carbon::Derived { int Get() const { return 3; } };
int CallGet() { return E().Get(); }
''';
impl Derived as HasGet {
  fn Get(unused self: Self) -> i32 { return 4; }
}

fn Run() -> i32 {
  Core.Print(Cpp.Detect());
  Core.Print(Cpp.CallNext());
  Core.Print(Cpp.CallTake());
  Core.Print(Cpp.CallGet());
  let d: Derived = {.base = {}};
  Core.Print(d.Get());
  return 0;
}
