// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shape";

import Cpp inline '''c++
#ifndef HOLDER_H_
#define HOLDER_H_
template <class T> struct Holder { int count; };
#endif
template <class T> inline Holder<T>* _Nonnull NewHolder(T) {
  static Holder<T> holder{5};
  return &holder;
}
''';

class Shape { var sides: i32; }

fn GetHolder() -> Cpp.Holder(Shape)* {
  return Cpp.NewHolder({.sides = 3} as Shape);
}
