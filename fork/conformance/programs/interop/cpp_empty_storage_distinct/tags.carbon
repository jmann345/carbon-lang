// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "tags";

class Tag {}
var first: Tag = {};
var second: Tag = {};

fn First() -> Tag* { return &first; }
fn Second() -> Tag* { return &second; }
