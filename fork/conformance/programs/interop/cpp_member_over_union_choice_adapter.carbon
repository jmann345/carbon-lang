// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ places a member over the bytes of a choice or an adapter, and in the tail padding of a union with a private field, and Carbon overwrites it
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//   42
//   42
//
// An assignment writes all bytes of an object, so nothing else can be there
// ("Memory layout" in docs/design/classes.md). C++ takes the choice and the
// adapter for empty classes.

import Core library "io";
import Cpp;

choice Shape { None, Circle(radius: i64) }
class Pair { var a: i64; var b: i32; }
class Adapter { adapt Pair; }
union Bytes {
  var a: i64;
  private var b: array(i32, 3);
  fn Make() -> Bytes { return {.b = (1, 2, 3)}; }
}

fn SetShape(p: Shape*) { *p = Shape.Circle(1); }
fn SetAdapter(p: Adapter*) { *p = ({.a = 1, .b = 2} as Pair) as Adapter; }
fn SetBytes(p: Bytes*) { *p = Bytes.Make(); }

inline Cpp '''c++
template <typename T> struct Holder {
  [[no_unique_address]] T value;
  signed char next = 42;
};
inline int AfterShape() {
  Holder<Carbon::Shape> holder;
  Carbon::SetShape(&holder.value);
  return holder.next;
}
inline int AfterAdapter() {
  Holder<Carbon::Adapter> holder;
  Carbon::SetAdapter(&holder.value);
  return holder.next;
}
inline int AfterBytes() {
  Holder<Carbon::Bytes> holder;
  Carbon::SetBytes(&holder.value);
  return holder.next;
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.AfterShape());
  Core.Print(Cpp.AfterAdapter());
  Core.Print(Cpp.AfterBytes());
  return 0;
}
