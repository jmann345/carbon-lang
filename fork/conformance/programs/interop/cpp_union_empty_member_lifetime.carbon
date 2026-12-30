// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Unions (un-discriminated) + C++ union mapping
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
//
// The left union stores a constant and the right one stores a call result.
// Only the middle union holds a live Holder. Its C++ destructor explicitly
// ends the lifetime of that member between the two Number destructors.

import Core library "io";
import Cpp inline '''c++
inline unsigned trace = 0;
inline int Record(int digit) {
  trace = 10 * trace + static_cast<unsigned>(digit);
  return digit;
}
inline int Trace() { return static_cast<int>(trace); }

struct Token {
  ~Token() { Record(3); }
};
struct alignas(16) Holder {
  [[no_unique_address]] Token token;
};
static_assert(__is_empty(Holder) && __is_aggregate(Holder));

union Number {
  int n;
  Holder inactive;
  ~Number() { Record(n); }
};
union Live {
  Holder item;
  int inactive;
  ~Live() {
    Record(2);
    item.~Holder();
  }
};
static_assert(__is_aggregate(Number) && __is_aggregate(Live));
''';

alias Row = {.left: Cpp.Number, .owned: Cpp.Live, .right: Cpp.Number};
alias Frame = {.prefix: i32, .row: Row, .suffix: i32};

fn Hold() {
  var p: Frame = {
      .prefix = Cpp.Record(4),
      .row = {.left = {.n = 6},
              .owned = {.item = {}},
              .right = {.n = Cpp.Record(5)}},
      .suffix = 7};
  Core.Print(Cpp.Trace());
  Core.Print(p.prefix);
  Core.Print(p.row.left.n);
  Core.Print(p.row.right.n);
  Core.Print(p.suffix);
}

fn Run() {
  Hold();
  Core.Print(Cpp.Trace());
}
