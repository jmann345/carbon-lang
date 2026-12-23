// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: function overloading (Carbon-native)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   2
//   3
//   1
//   3
//   100
//   1
//   2
//   3
//
// The type of a member's parameter `x: K` is known when `K` is a parameter of
// the class, so an argument matches the member if it converts to that type,
// also when its own type doesn't implement the constraint of `K`. The first
// member that matches is called, "even when the later one is exact and the
// earlier one requires conversions" (docs/design/functions_overloading.md, "No
// ranking, no subsumption").

import Core library "io";

interface Key {}
impl i8 as Key {}
impl i32 as Key {}
impl f32 as Key {}

base class Base {
  impl as Key {}
  var n: i32;
}
class Derived { extend base: Base; }

class Meters {
  impl as Key {}
  var n: i32;
}
class Feet {
  impl as Core.ImplicitAs(Meters) {
    fn Convert(self) -> Meters {
      Core.Print(100);
      return {.n = self.n / 3};
    }
  }
  var n: i32;
}

class Set(K: Key) {
  overload fn Add(unused x: K) -> i32 { return 1; }
  overload fn Add(unused x: bool) -> i32 { return 2; }
  overload fn Add[T: type](unused x: T) -> i32 { return 3; }

  overload fn At(unused x: K*) -> i32 { return 1; }
  overload fn At[T: type](unused x: T*) -> i32 { return 3; }

  overload fn Exact(unused x: K) -> i32 { return 1; }
  overload fn Exact(unused x: Feet) -> i32 { return 2; }

  overload fn Range(unused x: (K, K)) -> i32 { return 1; }
  overload fn Range(unused x: (i32, i32)) -> i32 { return 2; }
  overload fn Range(unused x: (f64, f64)) -> i32 { return 3; }
}

fn Run() -> i32 {
  let small: i16 = 4;
  Core.Print(Set(i32).Add(5));
  Core.Print(Set(i32).Add(small));
  Core.Print(Set(i32).Add(true));
  Core.Print(Set(i32).Add(small as i64));

  var derived: Derived = {.base = {.n = 1}};
  var number: i32 = 1;
  Core.Print(Set(Base).At(&derived));
  Core.Print(Set(Base).At(&number));

  let feet: Feet = {.n = 9};
  Core.Print(Set(Meters).Exact(feet));

  // A value that doesn't fit doesn't convert.
  Core.Print(Set(i8).Range((300, 1)));
  Core.Print(Set(f32).Range((1.0e300, 1.0)));
  return 0;
}
