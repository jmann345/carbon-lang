// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Shapes library "box";

import library "owner";

class Box { var owner: Detail.Inner.Owner; }

fn Make(value: i32) -> Box { return {.owner = {.value = value}}; }
