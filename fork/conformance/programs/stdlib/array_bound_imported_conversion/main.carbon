// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// KNOWN-FAIL: COMPILE-FAIL an `eval fn` in an imported impl does not supply a constant array bound
// EXPECT-EXIT: 42

import library "extent";

fn Run() -> i32 {
  var pair: array(i32, {} as Width) = (17, 25);
  return pair[0] + pair[1];
}
