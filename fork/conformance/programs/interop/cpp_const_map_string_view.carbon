// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib C++ interop: transparent non-owning string mapping
// EXPECT-EXIT: 0
//
// A view returned through a local const iterator still points into
// the caller's map. Check the counted length across a zero byte too.

import Cpp inline '''c++
#include <map>
#include <string>
#include <string_view>

using Values = std::map<int, std::string>;
using Position = Values::const_iterator;
inline Values Make() {
  return {{0, std::string{'A', char{}, 'B'}}, {1, std::string(96, 'x')}};
}
inline bool Same(const Values& values, int key, std::string_view view) {
  const auto& text = values.at(key);
  return view.data() == text.data() && view.size() == text.size();
}
''';

fn Lookup(values: Cpp.Values, key: i32) -> str {
  let pos: Cpp.Position = values.find(key);
  return pos->second;
}

fn Run() -> i32 {
  let values: Cpp.Values = Cpp.Make();
  let small: str = Lookup(values, 0);
  let large: str = Lookup(values, 1);
  if (not Cpp.Same(values, 0, small)) { return 1; }
  if (not Cpp.Same(values, 1, large)) { return 2; }
  return 0;
}
