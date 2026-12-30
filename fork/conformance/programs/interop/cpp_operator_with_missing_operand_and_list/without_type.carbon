// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "without_type";

import library "x";
import Cpp;

inline Cpp '''c++
template <class T> concept WithoutType = requires(T& t) { t += {.n = 1}; };
inline int FindsOneWithoutType() { return WithoutType<Carbon::X>; }
''';

fn FindsOneWithoutType() -> i32 { return Cpp.FindsOneWithoutType(); }
