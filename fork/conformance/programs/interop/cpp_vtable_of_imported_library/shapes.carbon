// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

import Cpp inline '''c++
#include <string>

// The position of a macro's expansion is behind that of all included sources. So
// it does not exist in the sources of the other file, which Clang checks in a
// build with assertions.
#define POLYGON(Name, N)                      \
  struct Name {                               \
    virtual int Sides() const { return N; }   \
    virtual ~Name() {}                        \
  }
POLYGON(Square, 4);
''';

fn SidesOf(square: Cpp.Square*) -> i32 { return square->Sides(); }

fn SidesOfLocal() -> i32 {
  var square: Cpp.Square = Cpp.Square.Square();
  return SidesOf(&square);
}

fn Twice[T: Core.Copy](t: T) -> (T, T) { return (t, t); }
