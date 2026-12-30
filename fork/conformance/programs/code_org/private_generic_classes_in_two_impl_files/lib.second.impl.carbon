// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "lib";

private class G(T: type) {
  fn F() -> i32 { return 200; }
}

private fn Use[T: type](unused x: T) -> i32 { return G(T).F(); }

fn Second(c: C) -> i32 { return Use(c) + c.n; }
