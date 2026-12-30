// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib C++ interop: transparent non-owning string mapping
// EXPECT-EXIT: 0
//
// Only the const lvalue conversion borrows the original three bytes.
// A copy, a mutable receiver or a temporary must not supply the view.

import Cpp inline '''c++
#include <string_view>

struct Text {
  char bytes[3] = {'A', 0, 'B'};
  operator std::string_view() & { return "mutable"; }
  operator std::string_view() const& { return {bytes, 3}; }
  operator std::string_view() const&& { return "temporary"; }
};
inline const Text& Source() {
  static const Text text;
  return text;
}
inline bool Borrows(std::string_view view) {
  return view.data() == Source().bytes && view.size() == 3;
}
''';

fn Run() -> i32 {
  let view: str = Cpp.Source();
  if (not Cpp.Borrows(view)) { return 1; }
  return 0;
}
