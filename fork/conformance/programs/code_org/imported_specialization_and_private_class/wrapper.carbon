// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Atlas library "wrapper";

import library "types";
import library "leaf";

class Wrapper { var cell: Cell(Mark); }

fn Make(n: i32) -> Wrapper { return {.cell = {.value = {.n = n}}}; }
