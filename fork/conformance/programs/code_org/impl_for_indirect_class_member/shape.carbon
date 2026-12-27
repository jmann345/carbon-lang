// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shape";

import library "owner";

class HasOwner { var owner: Owner; }
class HasCell { var cell: Cell(Out.Mark); }

fn MakeOwner() -> HasOwner { return {.owner = {.value = 0}}; }
fn MakeCell() -> HasCell { return {.cell = {.value = {.number = 0}}}; }
