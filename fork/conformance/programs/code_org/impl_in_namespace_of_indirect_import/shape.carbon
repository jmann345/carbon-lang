// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shape";

import library "owner";

class Shape { var owner: NS.Owner; }

fn Make(n: i32) -> Shape { return {.owner = {.n = n}}; }
