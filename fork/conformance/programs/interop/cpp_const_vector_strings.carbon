// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib C++ interop: transparent non-owning string mapping
// EXPECT-EXIT: 0
//
// The const vector's subscript returns a const string reference. Both
// views must refer to the element's own storage while the vector lives.

import Cpp inline '''c++
#include <string>
#include <string_view>
#include <vector>

inline const std::vector<std::string>& Names() {
  static const std::vector<std::string> names{
      "Ada", "a name longer than the small string buffer"};
  return names;
}

inline bool SameStorage(std::string_view a, std::string_view b) {
  return a.data() == Names()[0].data() && b.data() == Names()[1].data();
}
''';

fn Run() -> i32 {
  let first: str = Cpp.Names()[0];
  let second: str = Cpp.Names()[1];
  if (first != "Ada") { return 1; }
  if (second != "a name longer than the small string buffer") { return 2; }
  if (not Cpp.SameStorage(first, second)) { return 3; }
  return 0;
}
