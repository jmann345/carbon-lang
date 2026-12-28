// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "label";

import Cpp inline '''c++
#ifndef CARBON_TEST_ORIGIN
#define CARBON_TEST_ORIGIN
struct Origin { virtual ~Origin() {} };
#endif
''';

base class Label {
  extend base: Cpp.Origin;
  virtual fn Name(unused self) -> str { return "base"; }
  virtual fn Code(unused self) -> i32 { return 7; }
}

base class Revised {
  extend base: Label;
  override fn Name(unused self) -> str { return "extended"; }
}

// Neither Carbon class has seen <string_view> here. C++ can still override
// Code, which follows the unnameable Name pair in the primary table.
inline Cpp '''c++
struct Child : Carbon::Revised {
  int Code() const override { return 9; }
};
inline Carbon::Label* _Nonnull GetChild() {
  static Child child;
  return &child;
}
''';

// Force the importer to reconstruct the pair on Child. The unnameable
// slots must still provide a real Carbon override target for Name.
class Reimported {
  extend base: Cpp.Child;
  override fn Name(unused self) -> str { return "again"; }
}

fn GetLabel() -> Label* { return Cpp.GetChild(); }
