// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package P library "user";

extern library "owner" fn Get() -> i32;

var value: i32 = Get();

fn GetValue() -> i32 { return value; }
