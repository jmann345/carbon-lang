// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "without_type";

import library "x";
import Cpp inline '''c++
#ifndef INT_FN_H_
#define INT_FN_H_
using IntFn = int (*)(int);
#endif
#ifndef SIZE_H_
#define SIZE_H_
template <class T> int Size(T) { return sizeof(T); }
#endif
''';

inline Cpp '''c++
template <class T> concept WithoutType = requires(const T& t) { t + Size; };
inline int FindsOneWithoutType() { return WithoutType<Carbon::X>; }
''';

fn FindsOneWithoutType() -> i32 { return Cpp.FindsOneWithoutType(); }
