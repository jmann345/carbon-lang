// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// --- min_prelude/parts/swap.carbon

package Core library "prelude/parts/swap";

// Exchanges the values of two objects.
interface Swap {
  fn Op(ref self, ref other: Self);
}
