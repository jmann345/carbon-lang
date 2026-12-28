// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-STDOUT:
//   -24
//   -22
//   0
//   -23
//   -21
//   -1
//   -32
//   -31
//   64
//   -31
//   -1
//   -11
//   0
//   -11
//   -1
//   8
//   -1
//   42
//   -41
//   -1
//   -42
//
// A call with `?` stands in a while condition and its loop, between operands
// that are live objects, on both sides of `and` in an if condition, in a
// checked generic function, and in a Carbon method. A failure destroys the
// objects that exist.

import Core library "io";
import Cpp;

inline Cpp '''c++
inline int Check(int n) { if (n < 0) throw 1; return n; }
inline bool Positive(int n) { return Check(n) > 0; }
''';

alias Try = Core.Result(i32, Cpp.Exception);
class Ticket {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
  fn Add(self, n: i32) -> Try { return .Success(Cpp.Check(self.id + n)?); }
}
fn Make(id: i32) -> Ticket { return {.id = id}; }
fn Id(t: Ticket) -> i32 { return t.id; }

fn Loop(n: i32) -> Try {
  var i: i32 = n;
  while (Cpp.Positive(i)?) {
    var unused t: Ticket = Make(20 + i);
    i = Cpp.Check(i - 2)?;
  }
  return .Success(i);
}
fn Operand(n: i32) -> Try { return .Success(Id(Make(31)) + Cpp.Check(n)? + Id(Make(32))); }
fn Both(a: i32, b: i32) -> Try {
  var unused t: Ticket = Make(11);
  if (Cpp.Positive(a)? and Cpp.Positive(b)?) { return .Success(1); }
  return .Success(0);
}
fn Generic[T: type](unused x: T, n: i32) -> Try { return .Success(Cpp.Check(n)?); }
fn Show(r: Try) { if (let .Success(v: i32) = r) { Core.Print(v); } else { Core.Print(-1); } }

fn Run() -> i32 {
  Show(Loop(4)); Show(Loop(3));
  Show(Operand(1)); Show(Operand(-1)); Show(Both(0, -1)); Show(Both(1, -1));
  Show(Generic(true, 8)); Show(Generic(1 as i32, -8));
  Show(Make(41).Add(1)); Show(Make(42).Add(-50));
  return 0;
}
