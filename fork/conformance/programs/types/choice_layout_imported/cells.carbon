// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Atlas library "cells";

choice Slot(T: Core.Copy & Core.Destroy) {
  Wide(first: i64, second: i64),
  Full(value: T),
  Empty
}

alias Ready = Slot(i32);

fn Blank() -> Ready { return Ready.Empty; }
