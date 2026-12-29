// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "library";

import Cpp;

class C { var n: i32; }

inline Cpp '''c++
using ClassFn = int (*)(const Carbon::C*);
inline int GetN(const Carbon::C* c) { return c->n; }
inline ClassFn GetGetN() { return &GetN; }
''';

fn Apply(f: Cpp.ClassFn, c: const C*) -> i32 { return f(c); }
fn Get() -> Cpp.ClassFn { return Cpp.GetGetN(); }
