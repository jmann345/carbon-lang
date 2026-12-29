// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "layer";

import Cpp inline '''c++
#ifndef VIRTUAL_ROOT_H_
#define VIRTUAL_ROOT_H_
inline int trace = 0;
struct Root {
  virtual ~Root() { trace = 10 * trace + 1; }
};
struct Field {
  Field() {}
  Field(const Field&) {}
  ~Field() { trace = 10 * trace + 2; }
};
#endif
''';

base class Layer(T: type) {
  extend base: Cpp.Root;
  var field: T;
}

fn Fill(ref raw: Core.MaybeUnformed(Layer(Cpp.Field))) {
  raw unsafe as Layer(Cpp.Field) =
      {.base = Cpp.Root.Root(), .field = Cpp.Field.Field()};
}
