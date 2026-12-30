// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "slot";

class Slot(T: Core.UnformedInit) { static var value: T; }

alias Current = Slot(i32).value;
