// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: pointer types
// EXPECT-EXIT: 0
//
// Differential test for pointer address equality (`T* as Core.EqWith(Self)`)
// across mutable pointers (`i32*`), const pointers (`const i32*`), array
// element addresses, class pointers, `Core.Optional(i32*)`, and checked
// generics (`T: Core.Eq`).

import Core library "io";

class Node {
  var value: i32;
}

fn NextStep(ref state: i32) -> i32 {
  state = (state * 59 + 17) % 251;
  return state;
}

fn BoolToInt(b: bool) -> i32 {
  return if b then 1 else 0;
}

fn GenericEq[T: Core.Eq](a: T, b: T) -> i32 {
  return BoolToInt(a == b) * 10 + BoolToInt(a != b);
}

fn Run() -> i32 {
  var seed: i32 = 23;
  let v0: i32 = NextStep(ref seed);
  let v1: i32 = NextStep(ref seed);
  let v2: i32 = NextStep(ref seed);
  let v3: i32 = NextStep(ref seed);
  var arr: array(i32, 4) = (v0, v1, v2, v3);
  // Make two elements hold identical values at distinct addresses.
  arr[2] = arr[0];

  var n1: Node = {.value = arr[0]};
  var n2: Node = {.value = arr[0]};

  var i: i32 = 0;
  while (i < 4) {
    let idx: i32 = NextStep(ref seed) % 4;
    let p_i: i32* = &arr[i];
    let p_idx: i32* = &arr[idx];
    let cp_i: const i32* = p_i;
    let cp_idx: const i32* = p_idx;

    Core.Print(BoolToInt(p_i == p_idx));
    Core.Print(BoolToInt(p_i != p_idx));
    Core.Print(BoolToInt(cp_i == cp_idx));
    Core.Print(BoolToInt(cp_i != cp_idx));
    Core.Print(GenericEq(p_i, p_idx));

    let opt_i: Core.Optional(i32*) = Core.Optional(i32*).Some(p_i);
    let opt_idx: Core.Optional(i32*) = Core.Optional(i32*).Some(p_idx);
    let opt_none: Core.Optional(i32*) = Core.Optional(i32*).None();
    Core.Print(GenericEq(opt_i, opt_idx));
    Core.Print(GenericEq(opt_i, opt_none));
    Core.Print(GenericEq(opt_none, Core.Optional(i32*).None()));

    i = i + 1;
  }

  // Distinct objects with identical payloads compare unequal by address.
  Core.Print(GenericEq(&n1, &n1));
  Core.Print(GenericEq(&n1, &n2));
  Core.Print(GenericEq(&arr[0], &arr[2]));
  return 0;
}
