// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH the names of two C++ function pointer types are the same in a fingerprint, so classes in the functions of their impls are taken for one
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// Two impls for different C++ function pointer types each have a class in a
// function.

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
impl Pair(i32, Cpp.IntFunction) as MakesType {
  musteval fn Make() -> type {
    class Local {}
    return Local;
  }
}
impl Pair(i32, Cpp.LongFunction) as MakesType {
  musteval fn Make() -> type {
    class Local {}
    return Local;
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
