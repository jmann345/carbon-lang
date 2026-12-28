// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// CARBON-BUILD: library.carbon second.impl.carbon first.impl.carbon seven.carbon main.carbon
// COMPILE-ARGS: --optimize=none
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// One implementation file of `library` reads a global of the other, through a
// function of the API. The files of a library keep their order, also when one of
// them has to wait for `seven` (F-079).

import Core library "io";
import library "library";

fn Run() { Core.Print(GetFirst()); }
