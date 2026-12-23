// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//   105
//   6
//   7
//   108
//   9
//   10
//   11
//   12
//   13
//   14
//   15
//   16
//   17
//   18
//   19
//   20
//   21
//   22
//
// A generic copies its argument into a variable and uses the value of that
// variable. A value of a tuple type is made from the values of the elements
// (docs/design/values.md, "Value expressions"), also in a generic, which does
// not know that `T` is a tuple.

import Core library "io";

class C { var id: i32; var padding: i64; }
impl C as Core.Copy {
  fn Op(self) -> C { return {.id = self.id, .padding = self.padding}; }
}

// Each copy adds 100.
class Counted { var id: i32; var padding: i64; }
impl Counted as Core.Copy {
  fn Op(self) -> Counted { return {.id = self.id + 100, .padding = 0}; }
}

class Adapter { adapt (C, i32); }
impl Adapter as Core.Copy {
  fn Op(self) -> Adapter { return (self as (C, i32)) as Adapter; }
}

fn CopyTwice[T: Core.Copy & Core.Destroy](x: T) -> T {
  var variable: T = x;
  let value: T = variable;
  return value;
}

interface GetId { fn Get(self) -> i32; }
impl (Counted, i32) as GetId { fn Get(self) -> i32 { return self.0.id; } }
impl i32 as GetId { fn Get(self) -> i32 { return self; } }

// Uses the value without a second copy.
fn IdOfVariable[T: Core.Copy & Core.Destroy & GetId](x: T) -> i32 {
  var variable: T = x;
  let value: T = variable;
  return value.(GetId.Get)();
}

class Box(T: type) { adapt T; }

fn Unbox[T: Core.Copy & Core.Destroy](x: T) -> T {
  var box: Box(const T) = (x.(Core.Copy.Op)() as const T) as Box(const T);
  let value: Box(const T) = box;
  return (value as const T) as T;
}

interface FirstId { fn First(self) -> i32; }
impl (C, i32) as FirstId { fn First(self) -> i32 { return self.0.id; } }
impl (C,) as FirstId { fn First(self) -> i32 { return self.0.id; } }

fn IdInBox[T: Core.Copy & Core.Destroy & FirstId](x: T) -> i32 {
  return Unbox(x).(FirstId.First)();
}

class Holder(T: Core.Copy & Core.Destroy) {
  var first: T;
  var second: T;
  fn GetFirst(self) -> T {
    let value: T = self.first;
    return value;
  }
  fn GetSecond(ref self) -> T {
    let pointer: T* = &self.second;
    return *pointer;
  }
}

fn PrintFormed(p: Core.MaybeUnformed((C, i32))*) {
  let maybe: Core.MaybeUnformed((C, i32)) = *p;
  let pair: (C, i32) = maybe unsafe as (C, i32);
  Core.Print(pair.0.id);
  Core.Print(pair.1);
}

fn Run() -> i32 {
  let c: C = {.id = 3, .padding = 0};
  let pair: (C, i32) = CopyTwice((c, 4 as i32));
  Core.Print(pair.0.id);
  Core.Print(pair.1);

  Core.Print(IdOfVariable(({.id = 5, .padding = 0} as Counted, 1 as i32)));
  Core.Print(IdOfVariable(6 as i32));

  // Elements that are tuples, with one element and with nothing to copy.
  let nested: (((C, i32), (Counted,)), (), i32) =
      CopyTwice(((({.id = 7, .padding = 0} as C, 9 as i32),
                  ({.id = -92, .padding = 0} as Counted,)), (), 10 as i32));
  Core.Print(nested.0.0.0.id);
  Core.Print(nested.0.1.0.id);
  Core.Print(nested.0.0.1);
  Core.Print(nested.2);

  // A field and a pointer.
  var holder: Holder((C, i32)) = {.first = ({.id = 11, .padding = 0}, 12),
                                  .second = ({.id = 13, .padding = 0}, 14)};
  let first: (C, i32) = holder.GetFirst();
  Core.Print(first.0.id);
  Core.Print(first.1);
  let second: (C, i32) = holder.GetSecond();
  Core.Print(second.0.id);
  Core.Print(second.1);

  let adapter: Adapter =
      CopyTwice(({.id = 15, .padding = 0} as C, 16 as i32) as Adapter);
  Core.Print((adapter as (C, i32)).0.id);
  Core.Print((adapter as (C, i32)).1);

  // An adapter in code that is not generic, and generic ones for a `const` type.
  var plain: Adapter = ({.id = 17, .padding = 0} as C, 18 as i32) as Adapter;
  let plain_value: Adapter = plain;
  Core.Print((plain_value as (C, i32)).0.id);
  Core.Print((plain_value as (C, i32)).1);
  Core.Print(IdInBox((({.id = 19, .padding = 0} as C, 1 as i32))));
  Core.Print(IdInBox(({.id = 20, .padding = 0} as C,)));

  // An object that is known to be formed.
  var formed: (C, i32) = ({.id = 21, .padding = 0}, 22);
  PrintFormed(&formed unsafe as Core.MaybeUnformed((C, i32))*);
  return 0;
}
