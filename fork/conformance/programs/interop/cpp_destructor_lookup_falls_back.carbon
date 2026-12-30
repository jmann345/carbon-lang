// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the lookup of a C++ destructor that can't be called reports an error, where the answer is that the class can't be destroyed
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   2
//
// A class whose destructor is protected or deleted doesn't implement
// `Core.Destroy` (docs/design/values.md, "`Core.SubobjectDestroy`"). So the
// first `impl` isn't for it, and the lookup takes the second one.

import Core library "io";
import Cpp inline '''c++
struct Item { ~Item() {} };
struct Base { protected: ~Base() {} };
struct Permanent { ~Permanent() = delete; };
''';

interface Kind { fn Get() -> i32; }

match_first {
  impl forall [T: Core.Destroy] T as Kind { fn Get() -> i32 { return 1; } }
  impl forall [T: type] T as Kind { fn Get() -> i32 { return 2; } }
}

fn Run() {
  Core.Print(Cpp.Item.(Kind.Get)());
  Core.Print(Cpp.Base.(Kind.Get)());
  Core.Print(Cpp.Permanent.(Kind.Get)());
}
