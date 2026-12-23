// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "named";

interface Named {
  fn Name(self) -> i32;
}

fn GetName[T: Named](x: T) -> i32 { return x.(Named.Name)(); }
