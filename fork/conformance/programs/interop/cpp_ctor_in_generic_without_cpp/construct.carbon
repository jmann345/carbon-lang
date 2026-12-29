// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "construct";

import Cpp inline '''c++
#ifndef CONSTRUCT_FIELD_H_
#define CONSTRUCT_FIELD_H_
struct Field {
  int n;
  Field() : n(42) {}
};
#endif
''';

fn Read[T: type](unused tag: T) -> i32 {
  var field: Cpp.Field = Cpp.Field.Field();
  return field.n;
}
