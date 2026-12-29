// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Atlas library "frames";

export import library "cells";

choice Frame(T: Core.Copy & Core.Destroy) {
  Item(value: T),
  Wide(a: i64, b: i64, c: i64, d: i64),
  Empty
}
