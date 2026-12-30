// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "relay";

import Core library "io";

fn Relay[T: type](p: T*) -> T* { return p; }
fn Take[T: type](unused p: T*) { Core.Print(1); }

fn Checked[T: type](p: T*) {
  Take(Relay(p));
  Core.Print(2);
}
