// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — importing C++ templates, instantiating on Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH two C++ function pointer types that differ only in an attribute such as `noreturn` have one fingerprint, because Clang gives them one mangled name
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   0
//
// Carbon has a type for each of the two, so an `impl` for one of them isn't for
// the other (docs/design/generics/details.md, "Lookup resolution and
// specialization").

import Core library "io";
import Cpp inline '''c++
using Plain = void (*)(int);
using NoReturn = void (__attribute__((noreturn)) *)(int);
''';

interface Tag { fn Get() -> i32; }
impl forall [T: type] T as Tag {
  fn Get() -> i32 { return 0; }
}
impl Cpp.Plain as Tag {
  fn Get() -> i32 { return 1; }
}

fn GetTag(generic T: type) -> i32 { return T.(Tag.Get)(); }

fn Run() {
  Core.Print(GetTag(Cpp.Plain));
  Core.Print(GetTag(Cpp.NoReturn));
}
