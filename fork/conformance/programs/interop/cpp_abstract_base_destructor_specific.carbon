// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   1
//   0
//   7
//
// An impl for Root(i64) applies only to that specific. Both adapters over
// Root(i32) must retain their data, including through a second abstract base.
// The 1 for Of64 records a current export limitation. C++ sees no bytes for
// an adapter with an own destructor anywhere in its Carbon representation.
// A change to how arguments travel across a call should preserve these
// results. Revisit the 1 when C++ learns to copy such adapters.

import Core library "io";
import Cpp;

abstract class Root(T: type) { var a: T; }
impl Root(i64) as Core.DestroyImpl { fn Op(unused ref self) {} }

class Leaf32 { extend base: Root(i32); var n: i32; }
class Leaf64 { extend base: Root(i64); var n: i32; }
abstract class Middle { extend base: Root(i32); var m: i32; }
class Deep { extend base: Middle; var n: i32; }

class Of32 { adapt Leaf32; }
class Of64 { adapt Leaf64; }
class OfDeep { adapt Deep; }

fn Make(n: i32) -> OfDeep {
  return ({.base = {.base = {.a = 1}, .m = 2}, .n = n} as Deep) as OfDeep;
}
fn Get(p: OfDeep*) -> i32 { return (*p as Deep).n; }

inline Cpp '''c++
inline int Empty32() { return __is_empty(Carbon::Of32); }
inline int Empty64() { return __is_empty(Carbon::Of64); }
inline int EmptyDeep() { return __is_empty(Carbon::OfDeep); }
inline int RoundTrip() {
  if (__is_empty(Carbon::OfDeep)) return -1;
  Carbon::OfDeep first = Carbon::Make(7);
  Carbon::OfDeep second = first;
  return Carbon::Get(&second);
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.Empty32());
  Core.Print(Cpp.Empty64());
  Core.Print(Cpp.EmptyDeep());
  Core.Print(Cpp.RoundTrip());
  return 0;
}
