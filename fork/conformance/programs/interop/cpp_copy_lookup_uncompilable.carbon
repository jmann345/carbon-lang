// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL asking whether the class can be copied instantiates its copy constructor, whose body does not compile
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//
// The copy constructor of a vector of owning pointers is public and not deleted,
// so C++ says that the class can be copied. Only copying it is an error, and
// nothing is copied here.

import Core library "io";
import Cpp inline '''c++
#include <memory>
#include <type_traits>
#include <vector>
using Owners = std::vector<std::unique_ptr<int>>;
static_assert(std::is_copy_constructible_v<Owners>);
''';

interface Kind { fn Get() -> i32; }
match_first {
  impl forall [T: Core.Copy] T as Kind { fn Get() -> i32 { return 1; } }
  impl forall [T: type] T as Kind { fn Get() -> i32 { return 2; } }
}

fn Run() { Core.Print(Cpp.Owners.(Kind.Get)()); }
