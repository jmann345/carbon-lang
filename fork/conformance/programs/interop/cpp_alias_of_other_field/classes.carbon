// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "classes";

base class Base {
  var x: i32;
  var y: i32;
}

base class Derived {
  extend base: Base;
  alias x = Base.y;
}
