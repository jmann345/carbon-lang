// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -7
//   -7
//   -7
//   -14
//   12
//   25
//
// C++ passes, returns and stores an adapter of a number with its value.

import Core library "io";
import Cpp;

class Cents { adapt i32; }
impl Cents as Core.Copy {
  fn Op(self) -> Self = "primitive_copy";
}
class Ratio { adapt f64; }
impl Ratio as Core.Copy {
  fn Op(self) -> Self = "primitive_copy";
}

class Account {
  var before: i32;
  var balance: Cents;
  var after: i32;
  fn Balance(self) -> Cents { return self.balance; }
}

fn Make(n: i32) -> Cents { return n as Cents; }
fn Value(c: Cents) -> i32 { return c as i32; }
fn Sum(a: Cents, b: Cents) -> Cents {
  return ((a as i32) + (b as i32)) as Cents;
}
fn Half() -> Ratio { return (2.5 as f64) as Ratio; }
fn TimesTen(r: Ratio) -> i32 {
  return if (r as f64) > 2.4 and (r as f64) < 2.6 then 25 else 0;
}

inline Cpp '''c++
inline int FromFunction(int n) { return Carbon::Value(Carbon::Make(n)); }
inline int FromMethod(const Carbon::Account& a) {
  return Carbon::Value(a.Balance());
}
inline Carbon::Cents Pass(Carbon::Cents c) {
  Carbon::Cents copy = c;
  return copy;
}
inline int Twice(Carbon::Cents c) {
  Carbon::Cents both[2] = {c, c};
  return Carbon::Value(Carbon::Sum(both[0], both[1]));
}
inline int Neighbours(const Carbon::Account& a) {
  Carbon::Account copy = a;
  return copy.before * 10 + copy.after;
}
inline int Ratio() { return Carbon::TimesTen(Carbon::Half()); }
''';

fn Run() {
  let account: Account = {.before = 1, .balance = Make(-7), .after = 2};
  Core.Print(Cpp.FromFunction(-7));
  Core.Print(Cpp.FromMethod(account));
  Core.Print(Value(Cpp.Pass(Make(-7))));
  Core.Print(Cpp.Twice(Make(-7)));
  Core.Print(Cpp.Neighbours(account));
  Core.Print(Cpp.Ratio());
}
