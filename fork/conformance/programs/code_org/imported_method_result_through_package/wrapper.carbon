// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Relay;

import Atlas library "leaf";

class Wrapper { var holder: Atlas.Holder; }

fn Make(n: i32) -> Wrapper { return {.holder = {.n = n}}; }
