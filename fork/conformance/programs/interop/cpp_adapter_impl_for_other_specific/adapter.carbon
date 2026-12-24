// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "adapter";

import Cpp;

class Box(T: type) { var value: T; }
class Adapter { adapt Box(i32); }

fn Make(n: i32) -> Adapter { return ({.value = n} as Box(i32)) as Adapter; }
fn Get(p: Adapter*) -> i32 { return (*p as Box(i32)).value; }

inline Cpp '''c++
int TakeAdapter(Carbon::Adapter adapter) { return Carbon::Get(&adapter); }
Carbon::Adapter ReturnAdapter(int n) { return Carbon::Make(n); }
''';
