// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "observer";

import library "worker";
import Cpp;

// This file takes the address only in C++.
inline Cpp '''c++
extern "C" int Same(int (*)(int)) noexcept;
inline int Compare() { return Same(&Carbon::Increment); }
''';

fn CompareByName() -> i32 { return Cpp.Compare(); }
