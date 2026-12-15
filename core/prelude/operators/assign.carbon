// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Core library "prelude/operators/assign";

import library "prelude/operators/as";
import library "prelude/types/bool";

// Simple assignment: `a = b`.
interface AssignWith(Other: type) {
  fn Op(ref self, other: Other);
}

constraint Assign {
  extend require impls AssignWith(Self);
}

// Simple assignment for `bool` and for pointer types.
// Note that these must be provided in this library as `bool` and pointer types
// don't have any associated libraries of their own. As for the integer and
// floating-point types, the impl for a right operand of the same type is
// `final`, and the other one takes a right operand of any type that implicitly
// converts to the type of the left operand.
final impl bool as AssignWith(Self) {
  fn Op(ref self, other: Self) = "primitive_assign";
}

impl forall [U: ImplicitAs(bool)] bool as AssignWith(U) {
  fn Op(ref self, other: Self) = "primitive_assign";
}

final impl forall [T: type] T* as AssignWith(Self) {
  fn Op(ref self, other: Self) = "primitive_assign";
}

impl forall [T: type, U: ImplicitAs(T*)] T* as AssignWith(U) {
  fn Op(ref self, other: Self) = "primitive_assign";
}
