// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";

import library "home";
import Cpp inline '''c++
inline int CallB() { return Next<char>(); }
inline int CountB() { return registered<char> * 0 + count; }
''';

fn CallB() -> i32 { return Cpp.CallB(); }
fn CountB() -> i32 { return Cpp.CountB(); }
