// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: RUN-FAIL an adapter gets no vtable pointer when it is completed, if its object comes from an `eval fn` with an argument that depends on a generic parameter
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   7
//
// The object is complete after the conversion from `partial Adapter`
// (docs/design/classes.md, "Partial class type").

import Core library "io";

base class Shape {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n; }
  eval fn Make(n: i32) -> partial Self { return {.n = n}; }
}

base class Adapter {
  adapt Shape;
  eval fn Make(n: i32) -> partial Self {
    return Shape.Make(n) as (partial Self);
  }
}

class OnAdapter { extend base: Adapter; }

fn InVariable(generic N: i32) -> i32 {
  var adapter: Adapter = Adapter.Make(N);
  return (adapter as Shape).Get();
}

fn InBase(generic N: i32) -> i32 {
  var on_adapter: OnAdapter = {.base = Adapter.Make(N)};
  return (on_adapter.base as Shape).Get();
}

fn Run() {
  Core.Print(InVariable(6));
  Core.Print(InBase(7));
}
