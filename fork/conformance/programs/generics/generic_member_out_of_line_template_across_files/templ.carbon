// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "templ";

class Templ(template T: type) {
  fn Id(p: T*) -> T*;
}

fn Templ(template T: type).Id(p: T*) -> T* { return p; }
