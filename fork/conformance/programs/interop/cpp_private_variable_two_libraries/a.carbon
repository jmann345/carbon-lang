// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

import Cpp;

private var num: i32 = 1;
alias num_a = num;

fn GetA() -> i32 { return num; }

inline Cpp '''c++
template <int* P> inline int ReadPointer() { return *P; }

inline int ReadInA() { return ReadPointer<&Carbon::num>(); }
''';

fn ReadInA() -> i32 { return Cpp.ReadInA(); }
