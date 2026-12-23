// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH a class that ends with a field of an empty C++ class has no byte for that field, so it is behind the end of the object
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//
// An object of an empty C++ class has one byte, and a field is inside of the
// object that it belongs to.

import Core library "io";
import Cpp inline '''c++
struct Empty {};
''';

class Holder {
  var a: i64;
  var e: Cpp.Empty;
}

inline Cpp '''c++
inline int IsInside(const Carbon::Holder& holder) {
  auto* begin = reinterpret_cast<const char*>(&holder);
  auto* field = reinterpret_cast<const char*>(&holder.e);
  return field - begin < static_cast<long>(sizeof(Carbon::Holder));
}
''';

fn Run() -> i32 {
  var holder: Holder = {.a = 1, .e = {}};
  Core.Print(Cpp.IsInside(holder));
  return 0;
}
