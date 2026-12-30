// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

import Cpp inline '''c++
struct Record { int n; };
inline Record Make() { return {37}; }
''';

var item: Cpp.Record = Cpp.Make();
alias Address = &item;
fn Original() -> Cpp.Record* { return &item; }
fn Read(p: Cpp.Record*) -> i32 { return p->n; }
