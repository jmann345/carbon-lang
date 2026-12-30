// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   31
//   31
//   31
//   41
//   41
//   31
//
// Carbon borrows the two-word view. A C++ override can replace its own
// view without changing the caller's pointer or counted length.

import Core library "io";
import Cpp inline '''c++
#include <string_view>
struct Root { virtual ~Root() {} };
inline std::string_view Source() {
  static const char bytes[] = {'A', 0, 'B'};
  return {bytes, sizeof(bytes)};
}
inline int Code(std::string_view text) {
  return text.size() == 3 && text.data() == Source().data() ? 31 : -1;
}
''';

class Result { var id: i32; }

base class Middle {
  extend base: Cpp.Root;
  virtual fn Inspect(unused self, text: str) -> Result {
    return {.id = Cpp.Code(text)};
  }
}

inline Cpp '''c++
struct Leaf : Carbon::Middle {
  Carbon::Result Inspect(std::string_view text) const override {
    Carbon::Result r{};
    r.id = Code(text);
    text = {};
    if (text.empty()) r.id += 10;
    return r;
  }
};
inline int Visible(const Carbon::Middle& m) { return m.Inspect(Source()).id; }
''';

fn Compare(m: Middle*) {
  var text: str = Cpp.Source();
  Core.Print(Cpp.Visible(*m));
  let r: Result = m->Inspect(text);
  Core.Print(r.id);
  Core.Print(Cpp.Code(text));
}

fn Run() {
  var middle: Middle = {.base = Cpp.Root.Root()};
  var leaf: Cpp.Leaf = Cpp.Leaf.Leaf();
  Compare(&middle);
  Compare(&leaf);
}
