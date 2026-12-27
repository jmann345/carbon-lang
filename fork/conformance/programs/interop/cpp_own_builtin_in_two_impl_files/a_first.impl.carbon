// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "a";
import Cpp;

class W { fn Step(a: i32, b: i32) -> i32 = "int.sadd"; }

inline Cpp '''c++
inline int ApplyFirst() noexcept { return Carbon::W::Step(7, 4); }
''';

fn CallFirst() -> i32 { return Cpp.ApplyFirst(); }
