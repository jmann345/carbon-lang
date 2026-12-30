// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "without_type";

import library "x";
import Cpp inline '''c++
#ifndef JSON_H_
#define JSON_H_
struct Json {
  template <class T> operator T() const { return T{7}; }
};
#endif
''';

inline Cpp '''c++
template <class T> concept WithoutType = requires(const T& t) { t + Json(); };
inline int FindsOneWithoutType() { return WithoutType<Carbon::X>; }
''';

fn FindsOneWithoutType() -> i32 { return Cpp.FindsOneWithoutType(); }
