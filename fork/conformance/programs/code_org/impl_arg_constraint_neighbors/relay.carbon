// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "relay";
import library "a";
import library "b";

fn GetA() -> typeof(MakeA()) { return MakeA(); }
fn GetB() -> typeof(MakeB()) { return MakeB(); }
