// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "counter";

import Cpp inline '''c++
struct Counter {
  ~Counter() {}
  int Next() { return ++value; }
  int value = 0;
  static inline int made = 0;
};
inline int total = 10;
struct Named {
  virtual ~Named() {}
  virtual int Id() const { return 6; }
};
inline const Named named;
''';

class Item {
  extend base: Cpp.Named;
  var count: i32;
}

fn CountTo(n: i32) -> i32 {
  var counter: Cpp.Counter = Cpp.Counter.Counter();
  Cpp.Counter.made += 1;
  while (counter.Next() < n) {}
  return counter.value;
}

fn AddToTotal(n: i32) -> i32 {
  Cpp.total += n;
  return Cpp.total + Cpp.Counter.made;
}

fn IdOfItem() -> i32 {
  var item: Item = {.base = Cpp.Named.Named(), .count = 1};
  return item.Id() + Cpp.named.Id();
}

fn Twice[T: Core.Copy](t: T) -> (T, T) { return (t, t); }
