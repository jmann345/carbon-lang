// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_binary.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_binary.carbon

// --- add.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(Meters) where .Result = Meters {
  fn Op(self, other: Meters) -> Meters {
    return Meters.Make(self.value + other.value);
  }
}

inline Cpp '''
inline int AddMetersInCpp() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  Carbon::Meters b = Carbon::Meters::Make(12);
  return (a + b).value;
}
''';

fn Run() -> i32 {
  return Cpp.AddMetersInCpp();
}

// --- all_ten.carbon
library "[[@TEST_NAME]]";

import Cpp;

class B {
  var v: i32;
  fn Make(n: i32) -> B { return {.v = n}; }
}

impl B as Core.SubWith(B) where .Result = B {
  fn Op(self, o: B) -> B { return B.Make(self.v - o.v); }
}
impl B as Core.MulWith(B) where .Result = B {
  fn Op(self, o: B) -> B { return B.Make(self.v * o.v); }
}
impl B as Core.DivWith(B) where .Result = B {
  fn Op(self, o: B) -> B { return B.Make(self.v / o.v); }
}
impl B as Core.ModWith(B) where .Result = B {
  fn Op(self, o: B) -> B { return B.Make(self.v % o.v); }
}
impl B as Core.BitAndWith(B) where .Result = B {
  fn Op(self, o: B) -> B { return B.Make(self.v & o.v); }
}
impl B as Core.BitOrWith(B) where .Result = B {
  fn Op(self, o: B) -> B { return B.Make(self.v | o.v); }
}
impl B as Core.BitXorWith(B) where .Result = B {
  fn Op(self, o: B) -> B { return B.Make(self.v ^ o.v); }
}
impl B as Core.LeftShiftWith(i32) where .Result = B {
  fn Op(self, o: i32) -> B { return B.Make(self.v << o); }
}
impl B as Core.RightShiftWith(i32) where .Result = B {
  fn Op(self, o: i32) -> B { return B.Make(self.v >> o); }
}

inline Cpp '''
inline int All() {
  Carbon::B a = Carbon::B::Make(12);
  Carbon::B b = Carbon::B::Make(5);
  return (a - b).v + (a * b).v + (a / b).v + (a % b).v + (a & b).v +
         (a | b).v + (a ^ b).v + (a << 2).v + (a >> 1).v;
}
''';

fn Run() -> i32 {
  return Cpp.All();
}

// --- carbon_after_cpp_use.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Num { int v; };
inline Num MakeNum(int v) { return {v}; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(Cpp.Num) where .Result = Meters {
  fn Op(self, n: Cpp.Num) -> Meters { return Meters.Make(self.value + n.v); }
}

inline Cpp '''
inline int AddInCpp() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  return (a + MakeNum(12)).value;
}
''';

// C++ code used `a + n` above, so `Meters` now has an exported `operator+`.
// Carbon still calls its own impl's `Op`.
fn Run() -> i32 {
  let a: Meters = Meters.Make(1);
  let n: Cpp.Num = Cpp.MakeNum(2);
  //@dump-sem-ir-begin
  let sum: Meters = a + n;
  //@dump-sem-ir-end
  return sum.value + Cpp.AddInCpp();
}

// --- carbon_before_cpp_use.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Num { int v; };
inline Num MakeNum(int v) { return {v}; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(Cpp.Num) where .Result = Meters {
  fn Op(self, n: Cpp.Num) -> Meters { return Meters.Make(self.value + n.v); }
}

// Carbon uses `a + n` first. Its lookup does not export `operator+`, and does
// not stop the C++ use below from finding it.
fn AddInCarbon() -> i32 {
  let a: Meters = Meters.Make(1);
  let n: Cpp.Num = Cpp.MakeNum(2);
  //@dump-sem-ir-begin
  let sum: Meters = a + n;
  //@dump-sem-ir-end
  return sum.value;
}

inline Cpp '''
inline int AddInCpp() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  return (a + MakeNum(12)).value;
}
''';

fn Run() -> i32 {
  return AddInCarbon() + Cpp.AddInCpp();
}

// --- generic_after_cpp_use.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Num { int v; };
inline Num MakeNum(int v) { return {v}; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(Cpp.Num) where .Result = Meters {
  fn Op(self, n: Cpp.Num) -> Meters { return Meters.Make(self.value + n.v); }
}

inline Cpp '''
inline int AddInCpp() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  return (a + MakeNum(12)).value;
}
''';

fn F[T:! Core.AddWith(Cpp.Num) where .Result = Meters](x: T, n: Cpp.Num)
    -> Meters {
  return x + n;
}

// The witness passed to `F` is the Carbon impl's.
fn Run() -> i32 {
  let a: Meters = Meters.Make(1);
  //@dump-sem-ir-begin
  let sum: Meters = F(a, Cpp.MakeNum(2));
  //@dump-sem-ir-end
  return sum.value + Cpp.AddInCpp();
}

// --- meters.carbon
library "meters";

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(Meters) where .Result = Meters {
  fn Op(self, other: Meters) -> Meters {
    return Meters.Make(self.value + other.value);
  }
}

// --- feet.carbon
library "feet";

import library "meters";

class Feet {
  var value: i32;
  fn Make(n: i32) -> Feet { return {.value = n}; }
}

impl Meters as Core.AddWith(Feet) where .Result = Meters {
  fn Op(self, other: Feet) -> Meters {
    return Meters.Make(self.value + other.value);
  }
}

// --- impl_in_class_library.carbon
library "[[@TEST_NAME]]";

import library "meters";
import Cpp;

inline Cpp '''
inline int AddInCpp() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  return (a + a).value;
}
''';

fn Run() -> i32 {
  return Cpp.AddInCpp();
}

// --- fail_impl_in_operand_library.carbon
library "[[@TEST_NAME]]";

import library "meters";
import library "feet";
import Cpp;

// Only impls in this library or in the library that defines `Meters` are
// exported, so the impl in the `Feet` library is not.
inline Cpp '''
inline int AddInCpp() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  Carbon::Feet f = Carbon::Feet::Make(12);
  return (a + f).value;
}
''';

fn Run() -> i32 {
  return Cpp.AddInCpp();
}

// --- fail_late_impl.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(Meters) where .Result = Meters {
  fn Op(self, other: Meters) -> Meters {
    return Meters.Make(self.value + other.value);
  }
}

inline Cpp '''
inline int AddMeters() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  return (a + a).value;
}
''';

// `operator+` was exported above, so an impl declared after that is not.
impl Meters as Core.AddWith(i32) where .Result = Meters {
  fn Op(self, n: i32) -> Meters { return Meters.Make(self.value + n); }
}

inline Cpp '''
inline int AddInt() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  return (a + 12).value;
}
''';

fn Run() -> i32 {
  return Cpp.AddMeters() + Cpp.AddInt();
}

// --- late_impl_after_empty_lookup.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

// C++ code asks for `operator+` before any impl exists.
inline Cpp '''
template <typename T>
constexpr bool CanAdd = requires(T a) { a + a; };
static_assert(!CanAdd<Carbon::Meters>);
''';

impl Meters as Core.AddWith(Meters) where .Result = Meters {
  fn Op(self, other: Meters) -> Meters {
    return Meters.Make(self.value + other.value);
  }
}

inline Cpp '''
inline int AddMeters() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  return (a + a).value;
}
''';

fn Run() -> i32 {
  return Cpp.AddMeters();
}

// --- fail_generic_class.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Box(T:! type) {
  var v: i32;
}
alias BoxInt = Box(i32);

impl Box(i32) as Core.AddWith(Box(i32)) where .Result = Box(i32) {
  fn Op(self, other: Box(i32)) -> Box(i32) {
    return {.v = self.v + other.v};
  }
}

// Operators of a generic class are not exported.
inline Cpp '''
inline int AddBoxes() {
  Carbon::BoxInt a;
  a.v = 1;
  return (a + a).v;
}
''';

fn Run() -> i32 {
  return Cpp.AddBoxes();
}

// --- fail_generic_impl.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl forall [U:! Core.ImplicitAs(i32)] Meters as Core.AddWith(U)
    where .Result = Meters {
  fn Op(self, n: U) -> Meters { return Meters.Make(self.value + n); }
}

// Operators from a generic impl are not exported.
inline Cpp '''
inline int AddInt() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  return (a + 12).value;
}
''';

fn Run() -> i32 {
  return Cpp.AddInt();
}

// --- fail_no_impl.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

inline Cpp '''
inline int Sub() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  return (a - a).value;
}
''';

fn Run() -> i32 {
  return Cpp.Sub();
}
