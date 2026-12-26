// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL no object can be made of a Carbon class that extends a C++ class with several polymorphic base classes
// EXPECT-EXIT: 33
//
// Such an object has a vtable pointer for each of these base classes. A call from
// C++ through any of them finds the override of the Carbon class, as for a C++
// class (docs/design/interoperability/README.md, "Accessing C++ classes, structs,
// and members").

import Cpp;

inline Cpp '''c++
struct First {
  virtual ~First() {}
  virtual int Get() const { return 1; }
};
struct Second {
  virtual ~Second() {}
  virtual int Get() const { return 2; }
};
struct Both : First, Second {
  Both() {}
};
inline int Call(const Both& both) {
  const First& first = both;
  const Second& second = both;
  return first.Get() * 10 + second.Get();
}
''';

class Three {
  extend base: Cpp.Both;
  override fn Get(unused self) -> i32 { return 3; }
}

fn Run() -> i32 {
  var three: Three = {.base = Cpp.Both.Both()};
  return Cpp.Call(three);
}
