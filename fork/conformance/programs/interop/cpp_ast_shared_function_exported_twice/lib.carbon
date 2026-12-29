// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

import Cpp;

fn AddOne(n: i32) -> i32 { return n + 1; }

inline Cpp '''c++
[[gnu::used]] inline int CallInLib(int n) { return Carbon::AddOne(n); }
''';

fn AddOneThroughCpp(n: i32) -> i32 { return Cpp.CallInLib(n); }
