// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

private fn Pick[T: Core.Copy](x: T, unused y: T) -> T { return x; }

fn PickA[T: Core.Copy](x: T, y: T) -> T { return Pick(x, y); }
