// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//   5
//   6
//   7
//   8
//   9
//   10
//   11
//
// An `eval fn` turns a `partial` object of an adapter into a complete one
// (docs/design/classes.md, "Partial class type"). The implementations of virtual
// functions are part of the representation that the adapter shares ("Adapters"),
// so the object, which can be a constant, has the vtable pointer of the adapted
// class.

import Core library "io";

base class Shape {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n; }
  eval fn MakePartial(n: i32) -> partial Self { return {.n = n}; }
}

base class Adapter {
  adapt Shape;
  eval fn Make(n: i32) -> partial Self {
    return ({.n = n} as Shape) as (partial Self);
  }
  eval fn FromPartial(n: i32) -> partial Self {
    return Shape.MakePartial(n) as (partial Self);
  }
}

abstract class AbstractAdapter {
  adapt Shape;
  eval fn Make(n: i32) -> partial Self {
    return ({.n = n} as Shape) as (partial Self);
  }
}

base class GenericAdapter(T: type) {
  adapt Shape;
  eval fn Make(n: i32) -> partial Self {
    return ({.n = n} as Shape) as (partial Self);
  }
}

class On { extend base: Adapter; }
class OnAbstract { extend base: AbstractAdapter; }
class OnGeneric { extend base: GenericAdapter(i32); }

eval fn MakeAdapter(n: i32) -> Adapter { return Adapter.Make(n); }
eval fn CompleteAdapter(n: i32) -> Adapter { return Adapter.FromPartial(n); }
eval fn MakeGeneric(n: i32) -> GenericAdapter(i32) {
  return GenericAdapter(i32).Make(n);
}
eval fn MakeOn(n: i32) -> On { return {.base = Adapter.Make(n)}; }
eval fn MakeOnAbstract(n: i32) -> OnAbstract {
  return {.base = AbstractAdapter.Make(n)};
}
eval fn MakeOnGeneric(n: i32) -> OnGeneric {
  return {.base = GenericAdapter(i32).Make(n)};
}

eval fn Read(a: Adapter) -> i32 { return (a as Shape).n; }

let global: On = MakeOn(9);

fn Run() -> i32 {
  var a: Adapter = MakeAdapter(3);
  Core.Print((a as Shape).Get());
  var on: On = MakeOn(4);
  Core.Print((on.base as Shape).Get());
  var completed: Adapter = CompleteAdapter(5);
  Core.Print((completed as Shape).Get());
  var on_abstract: OnAbstract = MakeOnAbstract(6);
  Core.Print((on_abstract.base as Shape).Get());
  var generic_adapter: GenericAdapter(i32) = MakeGeneric(7);
  Core.Print((generic_adapter as Shape).Get());
  var on_generic: OnGeneric = MakeOnGeneric(8);
  Core.Print((on_generic.base as Shape).Get());
  Core.Print((global.base as Shape).Get());

  var array_of_two: array(i32, (MakeAdapter(2) as Shape).n) = (1, 10);
  Core.Print(array_of_two[1]);

  // The object is made at run time, and so the call is not evaluated.
  Core.Print(Read(({.n = 11} as Shape) as (partial Adapter)));
  return 0;
}
