// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "variables";

var a: i32 = 3;
let ref a_view: const i32 = a;
let ref a_same: i32 = a;

var b: i32 = 3;
let ref b_view: const i32 = b;
let ref b_same: i32 = b;

fn SetBoth(n: i32) {
  a = n;
  b = n;
}
