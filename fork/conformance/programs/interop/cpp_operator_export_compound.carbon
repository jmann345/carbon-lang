// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//   20
//
// A Carbon class's `Core.AddAssignWith` and `Core.MulAssignWith` impls are
// exported to an `inline Cpp` block, where C++ applies `+=` and `*=` to an
// object; Carbon reads the result back through `Cpp.`.
//
// `Bits` implements all ten compound assignment interfaces, and C++ applies
// each of the ten operators once. The steps take 15 to 20; swapping the C++
// operators of any two interfaces gives another result.

import Core library "io";
import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value += n; }
}

impl Meters as Core.MulAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value *= n; }
}

inline Cpp '''
inline int UpdateMetersInCpp() {
  Carbon::Meters m = Carbon::Meters::Make(5);
  // The exported impls must surface as operator+= and operator*= here.
  m += 2;
  m *= 6;
  return m.value;
}
''';

class Bits {
  var value: i32;
  fn Make(n: i32) -> Bits { return {.value = n}; }
}

impl Bits as Core.AddAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value += n; }
}

impl Bits as Core.SubAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value -= n; }
}

impl Bits as Core.MulAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value *= n; }
}

impl Bits as Core.DivAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value /= n; }
}

impl Bits as Core.ModAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value %= n; }
}

impl Bits as Core.BitAndAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value &= n; }
}

impl Bits as Core.BitOrAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value |= n; }
}

impl Bits as Core.BitXorAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value ^= n; }
}

impl Bits as Core.LeftShiftAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value <<= n; }
}

impl Bits as Core.RightShiftAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value >>= n; }
}

inline Cpp '''
inline int UpdateBitsInCpp() {
  Carbon::Bits b = Carbon::Bits::Make(15);
  // 24, 18, 126, 21, 1, 1, 3, 5, 320, 20.
  b += 9;
  b -= 6;
  b *= 7;
  b /= 6;
  b %= 4;
  b &= 5;
  b |= 2;
  b ^= 6;
  b <<= 6;
  b >>= 4;
  return b.value;
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.UpdateMetersInCpp());
  Core.Print(Cpp.UpdateBitsInCpp());
  return 0;
}
