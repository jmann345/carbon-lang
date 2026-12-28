// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

import library "home";
import Cpp inline '''c++
inline int CallA() { return Next<char>(); }
inline int CountA() { return registered<char> * 0 + count; }
''';

fn CallA() -> i32 { return Cpp.CallA(); }
fn CountA() -> i32 { return Cpp.CountA(); }
