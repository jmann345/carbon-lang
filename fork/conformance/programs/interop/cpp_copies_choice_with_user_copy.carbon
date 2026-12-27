// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   999
//   7
//   999
//   7
//
// A choice with its own `impl` of `Core.Copy` is copied by that impl
// (docs/design/generics/details.md, "Lookup resolution and specialization"),
// both when Carbon copies it and when C++ copies it.

import Core library "io";
import Cpp;

choice K {
  A,
  B(n: i32)
}

impl K as Core.Copy {
  fn Op(self) -> K {
    Core.Print(999);
    match (self) {
      case .B(n: i32) => { return K.B(n); }
      default => { return K.B(7); }
    }
  }
}

fn Show(p: K*) {
  match (*p) {
    case .B(n: i32) => { Core.Print(n); }
    default => { Core.Print(0); }
  }
}

inline Cpp '''c++
inline void CopyAndShow(Carbon::K* p) {
  Carbon::K copy = *p;
  Carbon::Show(&copy);
}
''';

fn Run() -> i32 {
  var k: K = K.A;
  Cpp.CopyAndShow(&k);
  var c: K = k;
  Show(&c);
  return 0;
}
