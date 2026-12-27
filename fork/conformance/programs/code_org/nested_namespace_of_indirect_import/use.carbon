// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Shapes library "use";

import library "box";

fn DestroyBox() {
  var unused box: Box = Make(7);
}
