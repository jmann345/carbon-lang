// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "library";

fn Get() -> i32;

var from_api: i32 = Get();

fn GetFromApi() -> i32 { return from_api; }
