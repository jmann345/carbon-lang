// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   102
//   2
//   103
//   3
//   104
//   4
//   5
//   206
//   6
//   207
//   7
//
// With `extend adapt`, lookup repeats on the adapted type until it finds an
// impl (docs/design/generics/details.md, "Extending adapter"). Item prints
// 100 + n, including when copied as a tuple element. Local prints 200 + n,
// even when the search starts one level further out.

import Core library "io";

class Number { extend adapt i32; }

class Item {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(100 + self.n);
      return {.n = self.n};
    }
  }
}

fn MakeItem(n: i32) -> Item { return {.n = n}; }

class Wrapper { extend adapt Item; }
class Outer { extend adapt Wrapper; }
class Pair { extend adapt (Item, i32); }

class Local {
  extend adapt Item;
  extend impl as Core.Copy {
    fn Op(self) -> Self {
      let n: i32 = (self as Item).n;
      Core.Print(200 + n);
      return MakeItem(n) as Self;
    }
  }
}

class OverLocal { extend adapt Local; }

fn Dup[T: Core.Copy](x: T) -> T { return x.(Core.Copy.Op)(); }

fn Run() {
  let number: Number = (1 as i32) as Number;
  let number_copy: Number = Dup(number);
  Core.Print(number_copy as i32);

  let wrapper: Wrapper = MakeItem(2) as Wrapper;
  let wrapper_copy: Wrapper = wrapper.(Core.Copy.Op)();
  Core.Print((wrapper_copy as Item).n);

  let outer: Outer = (MakeItem(3) as Wrapper) as Outer;
  let outer_copy: Outer = Dup(outer);
  Core.Print(((outer_copy as Wrapper) as Item).n);

  let values: (Item, i32) = (MakeItem(4), 5);
  let pair_copy: Pair = Dup(values as Pair);
  Core.Print((pair_copy as (Item, i32)).0.n);
  Core.Print((pair_copy as (Item, i32)).1);

  let local: Local = MakeItem(6) as Local;
  let local_copy: Local = local.(Core.Copy.Op)();
  Core.Print((local_copy as Item).n);

  let over: OverLocal = (MakeItem(7) as Local) as OverLocal;
  let over_copy: OverLocal = Dup(over);
  Core.Print(((over_copy as Local) as Item).n);
}
