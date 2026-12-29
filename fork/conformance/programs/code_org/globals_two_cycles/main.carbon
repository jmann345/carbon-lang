// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// CARBON-BUILD: s.carbon l.carbon q.carbon i.carbon r.carbon s.impl.carbon l.impl.carbon main.carbon
// COMPILE-ARGS: --optimize=none
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//
// `i` and the implementation file of `l` need each other, and so do `r` and the
// one of `s`. The first cycle also needs `q`, which needs the second. So `q` has
// to be initialized before `i`, which reads its global through `l` (F-079).

import Core library "io";
import library "i";

fn Run() { Core.Print(GetI()); }
