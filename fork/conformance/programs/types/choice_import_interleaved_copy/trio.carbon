// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "trio";

choice Trio(K: Core.Copy, V: Core.Destroy) {
  Full(left: V, key: K, right: V),
  Empty
}

fn Build[K: Core.Copy, V: Core.Destroy](left: V, key: K, right: V)
    -> Trio(K, V) {
  return Trio(K, V).Full(left, key, right);
}
