// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// Two impls for different C++ function pointer types each have a lambda. Each
// function has a type of its own (docs/design/functions.md, "Function types and
// values"), also if nothing else tells the two impls apart.

import Core library "io";
import Cpp inline '''c++
using IntFunction = int (*)(int);
using LongFunction = long long (*)(long long);
''';

interface HasValue { fn Value() -> i32; }
fn GetValue(generic T: HasValue) -> i32 { return T.Value(); }

class Pair(T: type, U: type) {}
class Result(T: type, U: type) {}

interface MakesType { musteval fn Make() -> type; }
impl forall [T: type] Pair(T, Cpp.IntFunction) as MakesType {
  musteval fn Make() -> type {
    let unnamed: auto = fn () {};
    return typeof(unnamed);
  }
}
impl forall [T: type] Pair(T, Cpp.LongFunction) as MakesType {
  musteval fn Make() -> type {
    let unnamed: auto = fn () {};
    return typeof(unnamed);
  }
}

alias OfInt = Pair(i32, Cpp.IntFunction).(MakesType.Make);
alias OfLong = Pair(i32, Cpp.LongFunction).(MakesType.Make);

impl forall [T: type] Result(T, OfInt()) as HasValue {
  fn Value() -> i32 { return 1; }
}
impl forall [T: type] Result(T, OfLong()) as HasValue {
  fn Value() -> i32 { return 2; }
}

fn Run() {
  Core.Print(GetValue(Result(i32, OfInt())));
  Core.Print(GetValue(Result(i32, OfLong())));
}
