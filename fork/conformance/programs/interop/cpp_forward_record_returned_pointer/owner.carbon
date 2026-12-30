// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

import Cpp inline '''c++
struct Record { int n; };
Record item{37};
''';

fn Original() -> Cpp.Record* { return &Cpp.item; }
fn Read(p: Cpp.Record*) -> i32 { return p->n; }
