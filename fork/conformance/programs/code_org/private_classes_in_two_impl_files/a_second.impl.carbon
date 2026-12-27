// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "a";

private class W { fn G() -> i32 { return 3; } }

fn CallSecond() -> i32 { return W.G(); }
