// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   59
//   67
//   23
//   63
//   1037
//   28
//
// Differential runtime test for exporting Carbon operator impls to C++:
// arithmetic (`+` overloaded on two RHS types, `-`, `*`, `/`, `%`), unary
// (`-`, `~`), bitwise (`&`, `|`, `^`, `<<`, `>>`), compound assignment
// (`+=` chained, `-=`, `*=`), prefix `++`/`--` chained, equality (`==` and
// defaulted `!=`), relational ordering (`<`, `<=`, `>`, `>=`), subscripting
// (`[]`), and Carbon-side operator use in the same file after export.

import Core library "io";
import Cpp;

class Num {
  var v: i32;
  fn Make(n: i32) -> Num { return {.v = n}; }
}

impl Num as Core.AddWith(Num) where .Result = Num {
  fn Op(self, other: Num) -> Num { return Num.Make(self.v + other.v); }
}

impl Num as Core.AddWith(i32) where .Result = Num {
  fn Op(self, other: i32) -> Num { return Num.Make(self.v + other); }
}

impl Num as Core.SubWith(Num) where .Result = Num {
  fn Op(self, other: Num) -> Num { return Num.Make(self.v - other.v); }
}

impl Num as Core.Negate where .Result = Num {
  fn Op(self) -> Num { return Num.Make(-self.v); }
}

impl Num as Core.MulWith(Num) where .Result = Num {
  fn Op(self, other: Num) -> Num { return Num.Make(self.v * other.v); }
}

impl Num as Core.DivWith(Num) where .Result = Num {
  fn Op(self, other: Num) -> Num { return Num.Make(self.v / other.v); }
}

impl Num as Core.ModWith(Num) where .Result = Num {
  fn Op(self, other: Num) -> Num { return Num.Make(self.v % other.v); }
}

impl Num as Core.BitAndWith(Num) where .Result = Num {
  fn Op(self, other: Num) -> Num { return Num.Make(self.v & other.v); }
}

impl Num as Core.BitOrWith(Num) where .Result = Num {
  fn Op(self, other: Num) -> Num { return Num.Make(self.v | other.v); }
}

impl Num as Core.BitXorWith(Num) where .Result = Num {
  fn Op(self, other: Num) -> Num { return Num.Make(self.v ^ other.v); }
}

impl Num as Core.LeftShiftWith(i32) where .Result = Num {
  fn Op(self, shift: i32) -> Num { return Num.Make(self.v << shift); }
}

impl Num as Core.RightShiftWith(i32) where .Result = Num {
  fn Op(self, shift: i32) -> Num { return Num.Make(self.v >> shift); }
}

impl Num as Core.BitComplement where .Result = Num {
  fn Op(self) -> Num { return Num.Make(^self.v); }
}

impl Num as Core.AddAssignWith(Num) {
  fn Op(ref self, other: Num) { self.v += other.v; }
}

impl Num as Core.SubAssignWith(Num) {
  fn Op(ref self, other: Num) { self.v -= other.v; }
}

impl Num as Core.MulAssignWith(Num) {
  fn Op(ref self, other: Num) { self.v *= other.v; }
}

impl Num as Core.Inc {
  fn Op(ref self) {
    let one: i32 = 1;
    self.v += one;
  }
}

impl Num as Core.Dec {
  fn Op(ref self) {
    let one: i32 = 1;
    self.v -= one;
  }
}

impl Num as Core.EqWith(Num) {
  fn Equal(self, other: Num) -> bool { return self.v == other.v; }
}

impl Num as Core.OrderedWith(Num) {
  fn Less(self, other: Num) -> bool { return self.v < other.v; }
  fn LessOrEquivalent(self, other: Num) -> bool { return self.v <= other.v; }
  fn Greater(self, other: Num) -> bool { return self.v > other.v; }
  fn GreaterOrEquivalent(self, other: Num) -> bool { return self.v >= other.v; }
}

class Triple {
  var a: i32;
  var b: i32;
  var c: i32;
  fn Make(a: i32, b: i32, c: i32) -> Triple { return {.a = a, .b = b, .c = c}; }
}

impl Triple as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, idx: i32) -> i32 {
    let zero: i32 = 0;
    let one: i32 = 1;
    if (idx == zero) { return self.a; }
    if (idx == one) { return self.b; }
    return self.c;
  }
}

inline Cpp '''
volatile int g_seed = 6;

inline int Seed(int delta) { return g_seed + delta; }

inline int EvalArith(int s1, int s2) {
  Carbon::Num a = Carbon::Num::Make(s1);
  Carbon::Num b = Carbon::Num::Make(s2);
  return (a + b).v + (a + 5).v + (a - b).v + (-a).v + (a * b).v + (a / b).v +
         (a % b).v;
}

inline int EvalBitwise(int s1, int s3) {
  Carbon::Num x = Carbon::Num::Make(s1);
  Carbon::Num y = Carbon::Num::Make(s3);
  return (x & y).v + (x | y).v + (x ^ y).v + (x << 2).v + (x >> 1).v + (~y).v;
}

inline int EvalMutating(int s1, int s2) {
  Carbon::Num m = Carbon::Num::Make(s1);
  Carbon::Num b = Carbon::Num::Make(s2);
  (m += b) += Carbon::Num::Make(2);
  m -= Carbon::Num::Make(4);
  m *= Carbon::Num::Make(2);
  ++(++m);
  --m;
  return m.v;
}

inline int EvalCompare(int s1, int s2) {
  Carbon::Num a = Carbon::Num::Make(s1);
  Carbon::Num b = Carbon::Num::Make(s2);
  Carbon::Num a_copy = Carbon::Num::Make(s1);
  int mask = 0;
  if (a == a_copy) mask += 1;
  if (a != b) mask += 2;
  if (b < a) mask += 4;
  if (a <= a_copy) mask += 8;
  if (a > b) mask += 16;
  if (a >= b) mask += 32;
  if (a < b) mask += 64;
  if (a != a_copy) mask += 128;
  return mask;
}

inline int EvalIndex(int s1, int s2, int s3) {
  Carbon::Triple t = Carbon::Triple::Make(s1, s2, s3);
  return t[0] * 100 + t[1] * 10 + t[2];
}
''';

fn Run() -> i32 {
  let s1: i32 = Cpp.Seed(4);
  let s2: i32 = Cpp.Seed(-3);
  let s3: i32 = Cpp.Seed(1);
  Core.Print(Cpp.EvalArith(s1, s2));
  Core.Print(Cpp.EvalBitwise(s1, s3));
  Core.Print(Cpp.EvalMutating(s1, s2));
  Core.Print(Cpp.EvalCompare(s1, s2));
  Core.Print(Cpp.EvalIndex(s1, s2, s3));

  // Verify Carbon-side operators remain unaffected after export to C++.
  let five: i32 = 5;
  let c1: Num = Num.Make(s1) + Num.Make(s2);
  let c2: Num = Num.Make(s1) + five;
  Core.Print(c1.v + c2.v);
  return 0;
}
