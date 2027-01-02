// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Core library "prelude/operators/bitwise_assign";

import library "prelude/destroy";
import library "prelude/operators/assign";
import library "prelude/operators/bitwise";

// The compound assignment interfaces of the bitwise operators. They have a
// library of their own because their defaults below need `Destroy`, and
// `prelude/destroy` imports `prelude/operators/bitwise`.

// Bitwise AND with assignment: `a &= b`.
interface BitAndAssignWith(Other: type) {
  fn Op(ref self, other: Other);
}

constraint BitAndAssign {
  extend require impls BitAndAssignWith(Self);
}

// Bitwise OR with assignment: `a |= b`.
interface BitOrAssignWith(Other: type) {
  fn Op(ref self, other: Other);
}

constraint BitOrAssign {
  extend require impls BitOrAssignWith(Self);
}

// Bitwise XOR with assignment: `a ^= b`.
interface BitXorAssignWith(Other: type) {
  fn Op(ref self, other: Other);
}

constraint BitXorAssign {
  extend require impls BitXorAssignWith(Self);
}

// Left shift with assignment: `a <<= b`.
interface LeftShiftAssignWith(Other: type) {
  fn Op(ref self, other: Other);
}

constraint LeftShiftAssign {
  extend require impls LeftShiftAssignWith(Self);
}

// Right shift with assignment: `a >>= b`.
interface RightShiftAssignWith(Other: type) {
  fn Op(ref self, other: Other);
}

constraint RightShiftAssign {
  extend require impls RightShiftAssignWith(Self);
}

// Compound assignment defaults: when a type provides both an assignment and a
// bitwise operator `$`, so that `a = a $ b;` is valid, `a $= b;` has the same
// meaning (docs/design/assignment.md, "Defaults"), as for the arithmetic
// operators. A more specific `impl` of the compound assignment interface
// takes precedence.

impl forall [U: type, T: BitAndWith(U) where .Self impls AssignWith(.Self.Result) and .Result impls Destroy]
    T as BitAndAssignWith(U) {
  fn Op(ref self, other: U) { self = self & other; }
}

impl forall [U: type, T: BitOrWith(U) where .Self impls AssignWith(.Self.Result) and .Result impls Destroy]
    T as BitOrAssignWith(U) {
  fn Op(ref self, other: U) { self = self | other; }
}

impl forall [U: type, T: BitXorWith(U) where .Self impls AssignWith(.Self.Result) and .Result impls Destroy]
    T as BitXorAssignWith(U) {
  fn Op(ref self, other: U) { self = self ^ other; }
}

impl forall [U: type, T: LeftShiftWith(U) where .Self impls AssignWith(.Self.Result) and .Result impls Destroy]
    T as LeftShiftAssignWith(U) {
  fn Op(ref self, other: U) { self = self << other; }
}

impl forall [U: type, T: RightShiftWith(U) where .Self impls AssignWith(.Self.Result) and .Result impls Destroy]
    T as RightShiftAssignWith(U) {
  fn Op(ref self, other: U) { self = self >> other; }
}
