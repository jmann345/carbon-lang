// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 0
//
// Differential pair: known_class_argument_diff.diff.cpp makes the same calls
// to member functions of C++ class template specializations, so C++ is the
// oracle for every printed line (no EXPECT-STDOUT). An argument for a parameter
// whose type names a constrained parameter of the enclosing class, or one that
// the call gives explicitly, converts to the type that is known: "Argument
// deduction is performed by ... deducing values for implicit arguments", and
// the others are substituted before the argument is matched
// (docs/design/functions.md, "Direct calls"). The arguments are literals,
// narrower integers and a struct literal, whose own types either do not
// implement `Hashable` or implement it differently.

import Core library "io";

interface Hashable {
  fn Hash(self) -> i32;
}

impl i32 as Hashable {
  fn Hash(self) -> i32 { return self % 7; }
}

impl i64 as Hashable {
  fn Hash(self) -> i32 { return (self % 5) as i32; }
}

class Point {
  impl as Hashable {
    fn Hash(self) -> i32 { return self.x * 3 + self.y; }
  }
  impl as Core.Copy {
    fn Op(self) -> Self { return {.x = self.x, .y = self.y}; }
  }
  var x: i32;
  var y: i32;
}

class Hasher(K: Hashable & Core.Copy) {
  fn Of(key: K) -> i32 { return key.Hash(); }
  fn OfPair(keys: (K, K)) -> i32 {
    return keys.0.Hash() * 100 + keys.1.Hash();
  }
  fn OfField(key: {.key: K}) -> i32 { return key.key.Hash(); }
  // `K` is known, and `V` is deduced.
  fn Mix[V: Hashable](self, key: K, value: V) -> i32 {
    return key.Hash() * self.factor + value.Hash();
  }
  fn AddFactor(ref self, key: K) { self.factor += key.Hash(); }
  var factor: i32;
}

fn HashAs(generic K: Hashable, key: K) -> i32 { return key.Hash(); }

interface Lookup(K: Hashable) {
  fn Find(self, key: K) -> i32;
}

class Table {
  impl as Lookup(i64) {
    fn Find(self, key: i64) -> i32 {
      return self.start + key.(Hashable.Hash)();
    }
  }
  var start: i32;
}

fn FindEight[T: Lookup(i64)](table: T) -> i32 { return table.Find(8); }

fn Run() -> i32 {
  let small: i16 = 9;
  Core.Print(Hasher(i32).Of(12));
  Core.Print(Hasher(i32).Of(small));
  Core.Print(Hasher(i64).Of(small as i32));
  Core.Print(Hasher(Point).Of({.x = 4, .y = 5}));
  Core.Print(Hasher(i32).OfPair((8, 9)));
  Core.Print(Hasher(i32).OfField({.key = 13}));
  var hasher: Hasher(i32) = {.factor = 10};
  hasher.AddFactor(16);
  Core.Print(hasher.Mix(3, small as i64));
  Core.Print(HashAs(i32, 20));
  let table: Table = {.start = 40};
  Core.Print(FindEight(table));
  Core.Print(Core.Optional(Point).Some({.x = 1, .y = 2}).Get().y);
  return 0;
}
