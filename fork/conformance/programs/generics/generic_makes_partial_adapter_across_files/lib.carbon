// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

base class Shape {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n; }
}

base class Adapter { adapt Shape; }
class OnAdapter { extend base: Adapter; }

base class GenericAdapter(T: type) { adapt Shape; }

fn GetField(generic N: i32) -> i32 {
  let on: OnAdapter = {.base = ({.n = N} as (partial Shape)) as (partial Adapter)};
  return (on.base as Shape).n;
}

fn Call(generic N: i32) -> i32 {
  var on: OnAdapter = {.base = ({.n = N} as (partial Shape)) as (partial Adapter)};
  return (on.base as Shape).Get();
}

fn CallGeneric(generic N: i32) -> i32 {
  let adapter: GenericAdapter(i32) =
      ({.n = N} as (partial Shape)) as (partial GenericAdapter(i32));
  return (adapter as Shape).Get();
}
