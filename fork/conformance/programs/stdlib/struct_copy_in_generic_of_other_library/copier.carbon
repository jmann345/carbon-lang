// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "copier";

// This library sees no `impl` of `Core.Copy` for a struct type.
fn Copy[T: Core.Copy & Core.Destroy, U: Core.Copy & Core.Destroy](
    s: {.a: T, .g: U}) -> {.a: T, .g: U} {
  var t: {.a: T, .g: U} = s;
  return t;
}
