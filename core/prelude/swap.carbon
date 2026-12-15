// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Core library "prelude/swap";

// Exchanges the values of two objects.
//
// An imported C++ class or enumeration type implements this interface when
// the unqualified call `swap(a, b)` on two lvalues of the type, with the
// candidates that argument-dependent lookup finds, selects one function that
// returns `void`. A member `swap` is not consulted.
interface Swap {
  fn Op(ref self, ref other: Self);
}
