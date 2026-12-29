// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "lib";

import library "shape";

class Adapter { adapt Shape(i32); }
base class Outer { adapt Adapter; }

fn MakeOuter(n: i32) -> partial Outer {
  return (MakeShape(n) as Adapter) as (partial Outer);
}

fn Go(n: i32) -> i32 {
  var outer: Outer = MakeOuter(n);
  return ReadShape(&((outer as Adapter) as Shape(i32)));
}
