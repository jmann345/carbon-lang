// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// CARBON-BUILD: owner.carbon user.carbon main.carbon
// COMPILE-ARGS: --optimize=none
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// `user` declares a function of `owner`, which it doesn't import, and `owner`
// imports `user`. They use each other and keep their order (F-079).

import Core library "io";
import library "user";

fn Run() { Core.Print(GetValue()); }
