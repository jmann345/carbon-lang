// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib C++ interop: transparent non-owning string mapping
// KNOWN-FAIL: COMPILE-FAIL a `const` C++ string does not convert to `str`
// EXPECT-EXIT: 3
//
// A `const std::string&` that C++ returns converts to `str`, as a `std::string`
// does: impl lookup ignores the `const` qualification (docs/design/values.md,
// "`const`-qualified types").

import Cpp inline '''c++
#include <string>
struct User {
  std::string name_ = "Ada";
  const std::string& name() const { return name_; }
};
''';

fn Length(s: str) -> i32 { return s.Size() as i32; }

fn Run() -> i32 {
  let user: Cpp.User = Cpp.User.User();
  return Length(user.name());
}
