// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "lib";

import library "shape";

// Only this file knows what the class adapts.
class ImplAdapter { adapt Shape(i32); }
base class Outer { adapt ImplAdapter; }

fn MakeOuter(n: i32) -> partial Outer {
  return (MakeShape(n) as ImplAdapter) as (partial Outer);
}

fn UseInImplFile(n: i32) -> i32 {
  var outer: Outer = MakeOuter(n);
  return ReadShape(&((outer as ImplAdapter) as Shape(i32)));
}
