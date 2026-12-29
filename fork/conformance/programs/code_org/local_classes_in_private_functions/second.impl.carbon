// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "lib";

private fn Make[T: type](unused x: T) -> auto {
  class W { extend base: Q; }
  return {.base = {}} as W;
}
private musteval fn Kind() -> type {
  class W { extend base: Q; }
  return W;
}

fn FromGeneric2() -> i32 {
  var w: typeof(Make(1 as i32)) = {.base = {}};
  return CallQ(&w);
}
fn FromMusteval2() -> i32 {
  var w: Kind() = {.base = {}};
  return CallQ(&w);
}
