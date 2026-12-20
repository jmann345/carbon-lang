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

// Carbon uses `a + n` first. Its lookup can export `operator+`, which is never
// one of its own candidates, and the C++ use below finds it.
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

fn F[T: Core.AddWith(Cpp.Num) where .Result = Meters](x: T, n: Cpp.Num)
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
  // CHECK:STDERR:        ╭─┤ fail_impl_in_operand_library.carbon:[[@LINE+17]]:13
  // CHECK:STDERR: ->     │   return (a + f).value;
  // CHECK:STDERR:        ·           ─ ┳ ─
  // CHECK:STDERR:        ·             ┗━━┫ error: invalid operands to binary expression ('Carbon::Meters'
  // CHECK:STDERR:        ·                ┃        (aka 'Carbon::Main::Meters') and 'Carbon::Feet' (aka
  // CHECK:STDERR:        ·                ┃        'Carbon::Main::Feet'))
  // CHECK:STDERR:        ·                ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ meters.carbon
  // CHECK:STDERR:        │ impl Meters as Core.AddWith(Meters) where .Result = Meters {
  // CHECK:STDERR:        ·                                                            ┬
  // CHECK:STDERR:        · ╭──────────────────────────────────────────────────────────╯
  // CHECK:STDERR:        · │ candidate function not viable: no known conversion from 'Carbon::Feet' (aka
  // CHECK:STDERR:        · │ 'Carbon::Main::Feet') to 'const Carbon::Main::Meters' for 1st argument
  // CHECK:STDERR:        · │ [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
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
  // CHECK:STDERR:        ╭─┤ fail_late_impl.carbon:[[@LINE+15]]:13
  // CHECK:STDERR:        │ impl Meters as Core.AddWith(Meters) where .Result = Meters {
  // CHECK:STDERR:        ·                                                            ┬
  // CHECK:STDERR:        · ╭──────────────────────────────────────────────────────────╯
  // CHECK:STDERR:        · │ candidate function not viable: no known conversion from 'int' to 'const
  // CHECK:STDERR:        · │ Carbon::Main::Meters' for 1st argument
  // CHECK:STDERR:        · │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return (a + 12).value;
  // CHECK:STDERR:        ·           ─ ┳ ──
  // CHECK:STDERR:        ·             ┗━━┫ error: invalid operands to binary expression ('Carbon::Meters'
  // CHECK:STDERR:        ·                ┃        (aka 'Carbon::Main::Meters') and 'int')
  // CHECK:STDERR:        ·                ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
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

class Box(T: type) {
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
  // CHECK:STDERR:        ╭─┤ fail_generic_class.carbon:[[@LINE+8]]:13
  // CHECK:STDERR: ->     │   return (a + a).v;
  // CHECK:STDERR:        ·           ─ ┳ ─
  // CHECK:STDERR:        ·             ┗━━┫ error: invalid operands to binary expression ('Carbon::BoxInt'
  // CHECK:STDERR:        ·                ┃        (aka 'Carbon::Main::Box<int>') and 'Carbon::BoxInt')
  // CHECK:STDERR:        ·                ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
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

impl forall [U: Core.ImplicitAs(i32)] Meters as Core.AddWith(U)
    where .Result = Meters {
  fn Op(self, unused n: U) -> Meters { return Meters.Make(self.value); }
}

// Operators from a generic impl are not exported.
inline Cpp '''
inline int AddInt() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  // CHECK:STDERR:        ╭─┤ fail_generic_impl.carbon:[[@LINE+8]]:13
  // CHECK:STDERR: ->     │   return (a + 12).value;
  // CHECK:STDERR:        ·           ─ ┳ ──
  // CHECK:STDERR:        ·             ┗━━┫ error: invalid operands to binary expression ('Carbon::Meters'
  // CHECK:STDERR:        ·                ┃        (aka 'Carbon::Main::Meters') and 'int')
  // CHECK:STDERR:        ·                ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return (a + 12).value;
}
''';

fn Run() -> i32 {
  return Cpp.AddInt();
}

// --- nested_check_during_carbon_lookup.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Num { int v; };
inline Num MakeNum(int v) { return {v}; }
template <typename T>
auto operator*(T a, Num n) -> decltype(a + n) { return a + n; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(Cpp.Num) where .Result = Meters {
  fn Op(self, n: Cpp.Num) -> Meters { return Meters.Make(self.value + n.v); }
}
impl Meters as Core.MulWith(Cpp.Num) where .Result = Meters {
  fn Op(self, n: Cpp.Num) -> Meters { return Meters.Make(self.value * n.v); }
}

// C++ would pick the exported `operator*` over the template, as a non-template
// with the same conversions, so Carbon uses its `MulWith` impl.
fn BeforeCppUse() -> i32 {
  let a: Meters = Meters.Make(3);
  let n: Cpp.Num = Cpp.MakeNum(2);
  //@dump-sem-ir-begin
  let p: Meters = a * n;
  //@dump-sem-ir-end
  return p.value;
}

inline Cpp '''
inline int UseInCpp() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  return (a + MakeNum(12)).value + (a * MakeNum(2)).value;
}
''';

// The same after C++ uses `a + n` and `a * n`.
fn AfterCppUse() -> i32 {
  let a: Meters = Meters.Make(3);
  let n: Cpp.Num = Cpp.MakeNum(2);
  //@dump-sem-ir-begin
  let p: Meters = a * n;
  //@dump-sem-ir-end
  return p.value;
}

fn Run() -> i32 {
  return BeforeCppUse() + Cpp.UseInCpp() + AfterCppUse();
}

// --- nested_check_without_carbon_impl.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Num { int v; };
inline Num MakeNum(int v) { return {v}; }
template <typename T>
auto operator*(T a, Num n) -> decltype(a + n) { return a + n; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(Cpp.Num) where .Result = Meters {
  fn Op(self, n: Cpp.Num) -> Meters { return Meters.Make(self.value + n.v); }
}

// With no `MulWith` impl, the template is the only candidate. Its check of
// `a + n` exports `operator+`, and Carbon calls the template.
fn Run() -> i32 {
  let a: Meters = Meters.Make(3);
  let n: Cpp.Num = Cpp.MakeNum(2);
  //@dump-sem-ir-begin
  let p: Meters = a * n;
  //@dump-sem-ir-end
  return p.value;
}

// --- unmappable_impl_skipped.carbon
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
// This impl's operand type has no C++ type, so it is not exported, and the
// Carbon-only `a + n` below has no diagnostic.
impl Meters as Core.AddWith(()) where .Result = Meters {
  fn Op(self, unused other: ()) -> Meters { return Meters.Make(self.value); }
}

fn Run() -> i32 {
  let a: Meters = Meters.Make(3);
  let n: Cpp.Num = Cpp.MakeNum(2);
  //@dump-sem-ir-begin
  let p: Meters = a + n;
  //@dump-sem-ir-end
  return p.value;
}

// --- fail_unmappable_only_impl.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(()) where .Result = Meters {
  fn Op(self, unused other: ()) -> Meters { return Meters.Make(self.value); }
}

// The only impl is not exported, so C++ finds no `operator+`.
inline Cpp '''
inline int AddMeters() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  // CHECK:STDERR:        ╭─┤ fail_unmappable_only_impl.carbon:[[@LINE+8]]:13
  // CHECK:STDERR: ->     │   return (a + a).value;
  // CHECK:STDERR:        ·           ─ ┳ ─
  // CHECK:STDERR:        ·             ┗━━┫ error: invalid operands to binary expression ('Carbon::Meters'
  // CHECK:STDERR:        ·                ┃        (aka 'Carbon::Main::Meters') and 'Carbon::Meters')
  // CHECK:STDERR:        ·                ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return (a + a).value;
}
''';

fn Run() -> i32 {
  return Cpp.AddMeters();
}

// --- fail_carbon_lookup_fixes_set.carbon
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

// Carbon's lookup of `a + n` exports `operator+` and fixes C++'s set.
fn AddInCarbon() -> i32 {
  let a: Meters = Meters.Make(3);
  let n: Cpp.Num = Cpp.MakeNum(2);
  //@dump-sem-ir-begin
  let p: Meters = a + n;
  //@dump-sem-ir-end
  return p.value;
}

impl Meters as Core.AddWith(i32) where .Result = Meters {
  fn Op(self, n: i32) -> Meters { return Meters.Make(self.value + n); }
}

// So the impl declared above is not seen by C++.
inline Cpp '''
inline int AddInt() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  // CHECK:STDERR:        ╭─┤ fail_carbon_lookup_fixes_set.carbon:[[@LINE+20]]:13
  // CHECK:STDERR:        │ impl Meters as Core.AddWith(Cpp.Num) where .Result = Meters {
  // CHECK:STDERR:        ·                                                             ┬
  // CHECK:STDERR:        ·                                                             ╰──┤ candidate
  // CHECK:STDERR:        ·                                                                │ function not
  // CHECK:STDERR:        ·                                                                │ viable: no
  // CHECK:STDERR:        ·                                                                │ known
  // CHECK:STDERR:        ·                                                                │ conversion from
  // CHECK:STDERR:        ·                                                                │ 'int' to 'const
  // CHECK:STDERR:        ·                                                                │ Num' for 1st
  // CHECK:STDERR:        ·                                                                │ argument
  // CHECK:STDERR:        ·                                                                │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return (a + 12).value;
  // CHECK:STDERR:        ·           ─ ┳ ──
  // CHECK:STDERR:        ·             ┗━━┫ error: invalid operands to binary expression ('Carbon::Meters'
  // CHECK:STDERR:        ·                ┃        (aka 'Carbon::Main::Meters') and 'int')
  // CHECK:STDERR:        ·                ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return (a + 12).value;
}
''';

fn Run() -> i32 {
  return AddInCarbon() + Cpp.AddInt();
}

// --- fail_fixed_set_hides_nested_check.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Num { int v; };
inline Num MakeNum(int v) { return {v}; }
template <typename T>
auto operator*(T a, Num n) -> decltype(a + n) { return a + n; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(i32) where .Result = Meters {
  fn Op(self, n: i32) -> Meters { return Meters.Make(self.value + n); }
}

inline Cpp '''
inline int AddInt() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  return (a + 12).value;
}
''';

impl Meters as Core.AddWith(Cpp.Num) where .Result = Meters {
  fn Op(self, n: Cpp.Num) -> Meters { return Meters.Make(self.value + n.v); }
}

// C++'s set for `operator+` was fixed above without the `AddWith(Cpp.Num)`
// impl, so the template's check of `a + n` fails, and Carbon has no `MulWith`
// impl to use.
fn Run() -> i32 {
  let a: Meters = Meters.Make(3);
  let n: Cpp.Num = Cpp.MakeNum(2);
  // CHECK:STDERR:        ╭─┤ fail_fixed_set_hides_nested_check.carbon:[[@LINE+9]]:19
  // CHECK:STDERR: ->     │   let p: Meters = a * n;
  // CHECK:STDERR:        ·                   ┳━━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: cannot access member of interface
  // CHECK:STDERR:        ·                      ┃        `Core.MulWith(Cpp.Num)` in type `Meters` that does
  // CHECK:STDERR:        ·                      ┃        not implement that interface
  // CHECK:STDERR:        ·                      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let p: Meters = a * n;
  return p.value + Cpp.AddInt();
}

// --- generic_first_export_from_impl_lookup.carbon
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

fn F[T: Core.AddWith(Cpp.Num) where .Result = Meters](x: T, n: Cpp.Num)
    -> Meters {
  return x + n;
}

fn G[T: Core.AddWith(Cpp.Num) where .Result = Meters](x: T, n: Cpp.Num)
    -> Meters {
  return F(x, n);
}

// The first export of `operator+` happens inside impl lookup for these calls,
// before any C++ use. The witness is the Carbon impl's.
fn Run() -> i32 {
  let a: Meters = Meters.Make(1);
  //@dump-sem-ir-begin
  let f: Meters = F(a, Cpp.MakeNum(2));
  let g: Meters = G(a, Cpp.MakeNum(3));
  //@dump-sem-ir-end
  return f.value + g.value;
}

inline Cpp '''
inline int AddInCpp() {
  return (Carbon::Meters::Make(30) + MakeNum(12)).value;
}
''';

fn RunCpp() -> i32 {
  return Cpp.AddInCpp();
}

// --- converting_constructor.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Other { int v; };
struct Num {
  int v;
  Num(int v) : v(v) {}
  Num(Other o) : v(o.v) {}
};
inline Other MakeOther(int v) { return {v}; }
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
  return (a + MakeOther(12)).value;
}
''';

// C++ calls the export through `Num`'s converting constructor, so Carbon calls
// the export too.
fn Run() -> i32 {
  let a: Meters = Meters.Make(3);
  let o: Cpp.Other = Cpp.MakeOther(2);
  //@dump-sem-ir-begin
  let p: Meters = a + o;
  //@dump-sem-ir-end
  return p.value + Cpp.AddInCpp();
}

// --- export_beats_template_by_conversion.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Other { int v; };
struct Num {
  int v;
  Num(int v) : v(v) {}
  Num(Other o) : v(o.v) {}
};
inline Other MakeOther(int v) { return {v}; }
''';

inline Cpp '''
struct Wrapper {
  int v;
  Wrapper(Other o) : v(o.v) {}
};
template <typename T>
int operator+(const T& a, Wrapper w) { return w.v; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(Cpp.Num) where .Result = Meters {
  fn Op(self, n: Cpp.Num) -> Meters { return Meters.Make(self.value + n.v); }
}

// Both candidates convert `o` by a constructor, so C++ prefers the export, a
// non-template, over the template, and so does Carbon.
fn Run() -> i32 {
  let a: Meters = Meters.Make(3);
  let o: Cpp.Other = Cpp.MakeOther(2);
  //@dump-sem-ir-begin
  let p: Meters = a + o;
  //@dump-sem-ir-end
  return p.value;
}

// --- derived_class_operand.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Num { int v; };
inline Num MakeNum(int v) { return {v}; }
''';

base class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

class Feet {
  extend base: Meters;
  fn Make(n: i32) -> Feet { return {.base = {.value = n}}; }
}

impl Meters as Core.AddWith(Cpp.Num) where .Result = Meters {
  fn Op(self, n: Cpp.Num) -> Meters { return Meters.Make(self.value + n.v); }
}

// C++ finds the base's `operator+` for a `Feet` object by a derived-to-base
// conversion, so Carbon calls the export.
fn Run() -> i32 {
  let f: Feet = Feet.Make(3);
  let n: Cpp.Num = Cpp.MakeNum(2);
  //@dump-sem-ir-begin
  let p: Meters = f + n;
  //@dump-sem-ir-end
  return p.value;
}

// --- fail_ambiguous_with_cpp_operator.carbon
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

inline Cpp '''
inline Carbon::Meters operator+(const Carbon::Meters& a, const Num& n) {
  return Carbon::Meters::Make(a.value + n.v);
}
''';

// The C++ `operator+` and the export bind their arguments the same way, so
// adding this impl makes the Carbon `a + n` below ambiguous.
impl Meters as Core.AddWith(Cpp.Num) where .Result = Meters {
  fn Op(self, n: Cpp.Num) -> Meters { return Meters.Make(self.value + n.v); }
}

fn Run() -> i32 {
  let a: Meters = Meters.Make(3);
  let n: Cpp.Num = Cpp.MakeNum(2);
  // CHECK:STDERR:        ╭─┤ fail_ambiguous_with_cpp_operator.carbon:[[@LINE+19]]:21
  // CHECK:STDERR:        │ inline Carbon::Meters operator+(const Carbon::Meters& a, const Num& n) {
  // CHECK:STDERR:        ·                       ┬
  // CHECK:STDERR:        ·                       ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ impl Meters as Core.AddWith(Cpp.Num) where .Result = Meters {
  // CHECK:STDERR:        ·                                                             ┬
  // CHECK:STDERR:        ·                                                             ╰──┤ candidate
  // CHECK:STDERR:        ·                                                                │ function
  // CHECK:STDERR:        ·                                                                │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   let p: Meters = a + n;
  // CHECK:STDERR:        ·                     ┳
  // CHECK:STDERR:        ·                     ┗━━┫ error: use of overloaded operator '+' is ambiguous
  // CHECK:STDERR:        ·                        ┃        (with operand types 'const Carbon::Main::Meters'
  // CHECK:STDERR:        ·                        ┃        and 'const Num')
  // CHECK:STDERR:        ·                        ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let p: Meters = a + n;
  return p.value;
}

// --- fail_unary_use_fixes_set.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.BitAndWith(i32) where .Result = Meters {
  fn Op(self, n: i32) -> Meters { return Meters.Make(self.value & n); }
}

// C++ `&a` looks up `operator&` in the class too, which exports the
// `BitAndWith(i32)` impl and fixes the set.
inline Cpp '''
inline int TakeAddress() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  Carbon::Meters* p = &a;
  return p->value;
}
''';

impl Meters as Core.BitAndWith(Meters) where .Result = Meters {
  fn Op(self, other: Meters) -> Meters {
    return Meters.Make(self.value & other.value);
  }
}

inline Cpp '''
inline int BitAnd() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  // CHECK:STDERR:        ╭─┤ fail_unary_use_fixes_set.carbon:[[@LINE+15]]:13
  // CHECK:STDERR:        │ impl Meters as Core.BitAndWith(i32) where .Result = Meters {
  // CHECK:STDERR:        ·                                                            ┬
  // CHECK:STDERR:        · ╭──────────────────────────────────────────────────────────╯
  // CHECK:STDERR:        · │ candidate function not viable: no known conversion from 'Carbon::Meters' (aka
  // CHECK:STDERR:        · │ 'Carbon::Main::Meters') to 'int' for 1st argument
  // CHECK:STDERR:        · │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return (a & a).value;
  // CHECK:STDERR:        ·           ─ ┳ ─
  // CHECK:STDERR:        ·             ┗━━┫ error: invalid operands to binary expression ('Carbon::Meters'
  // CHECK:STDERR:        ·                ┃        (aka 'Carbon::Main::Meters') and 'Carbon::Meters')
  // CHECK:STDERR:        ·                ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return (a & a).value;
}
''';

fn Run() -> i32 {
  return Cpp.TakeAddress() + Cpp.BitAnd();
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
  // CHECK:STDERR:        ╭─┤ fail_no_impl.carbon:[[@LINE+8]]:13
  // CHECK:STDERR: ->     │   return (a - a).value;
  // CHECK:STDERR:        ·           ─ ┳ ─
  // CHECK:STDERR:        ·             ┗━━┫ error: invalid operands to binary expression ('Carbon::Meters'
  // CHECK:STDERR:        ·                ┃        (aka 'Carbon::Main::Meters') and 'Carbon::Meters')
  // CHECK:STDERR:        ·                ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return (a - a).value;
}
''';

fn Run() -> i32 {
  return Cpp.Sub();
}

// --- fail_cpp_ambiguous_with_cpp_operator.carbon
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

// C++ `a + n` is ambiguous between the export and this `operator+`, and both
// are noted.
inline Cpp '''
inline Carbon::Meters operator+(const Carbon::Meters& a, const Num& n) {
  return Carbon::Meters::Make(a.value + n.v);
}
// CHECK:STDERR:        ╭─┤ fail_cpp_ambiguous_with_cpp_operator.carbon:[[@LINE+19]]:53
// CHECK:STDERR:        │ impl Meters as Core.AddWith(Cpp.Num) where .Result = Meters {
// CHECK:STDERR:        ·                                                             ┬
// CHECK:STDERR:        ·                                                             ╰──┤ candidate
// CHECK:STDERR:        ·                                                                │ function
// CHECK:STDERR:        ·                                                                │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ inline Carbon::Meters operator+(const Carbon::Meters& a, const Num& n) {
// CHECK:STDERR:        ·                       ┬
// CHECK:STDERR:        ·                       ╰──┤ candidate function [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ inline int Use(const Carbon::Meters& a) { return (a + MakeNum(1)).value; }
// CHECK:STDERR:        ·                                                   ─ ┳ ──────────
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: use of overloaded operator '+' is ambiguous (with operand types 'const
// CHECK:STDERR:        · ┃        Carbon::Meters' (aka 'const Carbon::Main::Meters') and 'Num')
// CHECK:STDERR:        · ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline int Use(const Carbon::Meters& a) { return (a + MakeNum(1)).value; }
''';

// --- fail_cpp_no_viable_lists_export.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Num { int v; };
struct Other {};
''';

class Meters {
  var value: i32;
}

impl Meters as Core.AddWith(Cpp.Num) where .Result = Meters {
  fn Op(self, unused n: Cpp.Num) -> Meters { return {.value = self.value}; }
}

// No candidate takes an `Other`; the notes list the export and this
// `operator+`.
inline Cpp '''
inline int operator+(const Carbon::Meters&, int) { return 0; }
// CHECK:STDERR:        ╭─┤ fail_cpp_no_viable_lists_export.carbon:[[@LINE+33]]:46
// CHECK:STDERR:        │ impl Meters as Core.AddWith(Cpp.Num) where .Result = Meters {
// CHECK:STDERR:        ·                                                             ┬
// CHECK:STDERR:        ·                                                             ╰──┤ candidate
// CHECK:STDERR:        ·                                                                │ function not
// CHECK:STDERR:        ·                                                                │ viable: no
// CHECK:STDERR:        ·                                                                │ known
// CHECK:STDERR:        ·                                                                │ conversion from
// CHECK:STDERR:        ·                                                                │ 'Other' to
// CHECK:STDERR:        ·                                                                │ 'const Num' for
// CHECK:STDERR:        ·                                                                │ 1st argument
// CHECK:STDERR:        ·                                                                │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ inline int operator+(const Carbon::Meters&, int) { return 0; }
// CHECK:STDERR:        ·            ┬                                ┬──
// CHECK:STDERR:        ·            ╰───────────────────────────────────┤ candidate function not viable
// CHECK:STDERR:        ·                                             │  │ [CppInteropParseNote]
// CHECK:STDERR:        ·                                             ╰────┤ no known conversion from
// CHECK:STDERR:        ·                                                  │ 'Other' to 'int' for 2nd
// CHECK:STDERR:        ·                                                  │ argument
// CHECK:STDERR:        ·                                                  │ [CppInteropParseNoteReason]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ inline void Use(const Carbon::Meters& a) { a + Other(); }
// CHECK:STDERR:        ·                                            ─ ┳ ───────
// CHECK:STDERR:        ·                                              ┗━━┫ error: invalid operands to
// CHECK:STDERR:        ·                                                 ┃        binary expression
// CHECK:STDERR:        ·                                                 ┃        ('const Carbon::Meters'
// CHECK:STDERR:        ·                                                 ┃        (aka 'const
// CHECK:STDERR:        ·                                                 ┃        Carbon::Main::Meters')
// CHECK:STDERR:        ·                                                 ┃        and 'Other')
// CHECK:STDERR:        ·                                                 ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline void Use(const Carbon::Meters& a) { a + Other(); }
''';

// --- fail_const_operand.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Num { int v; };
inline Num MakeNum(int v) { return {v}; }
template <typename T> int operator+(const T&, const Num&) { return 7; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(Cpp.Num) where .Result = Meters {
  fn Op(self, n: Cpp.Num) -> Meters { return Meters.Make(self.value + n.v); }
}

// A `const Cpp.Num` binds to the export's `const Num&` as is, so Carbon looks
// for an impl of `AddWith(const Cpp.Num)`, which there is none of. A
// documented limitation.
fn F(a: Meters, x: const Cpp.Num) -> i32 {
  //@dump-sem-ir-begin
  // CHECK:STDERR:        ╭─┤ fail_const_operand.carbon:[[@LINE+9]]:19
  // CHECK:STDERR: ->     │   let p: Meters = a + x;
  // CHECK:STDERR:        ·                   ┳━━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: cannot access member of interface
  // CHECK:STDERR:        ·                      ┃        `Core.AddWith(const Cpp.Num)` in type `Meters`
  // CHECK:STDERR:        ·                      ┃        that does not implement that interface
  // CHECK:STDERR:        ·                      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let p: Meters = a + x;
  //@dump-sem-ir-end
  return p.value;
}

// --- generic_impl_lookup_through_export.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Other { int v; };
struct Num {
  int v;
  Num(int v) : v(v) {}
  Num(Other o) : v(o.v) {}
};
inline Other MakeOther(int v) { return {v}; }
inline Num MakeNum(int v) { return Num(v); }
''';

base class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

class Feet {
  extend base: Meters;
  fn Make(n: i32) -> Feet { return {.base = {.value = n}}; }
}

impl Meters as Core.AddWith(Cpp.Num) where .Result = Meters {
  fn Op(self, n: Cpp.Num) -> Meters { return Meters.Make(self.value + n.v); }
}

fn AddOther[T: Core.AddWith(Cpp.Other) where .Result = Meters](a: T, o: Cpp.Other) -> Meters {
  return a + o;
}

fn AddNum[T: Core.AddWith(Cpp.Num) where .Result = Meters](a: T, n: Cpp.Num) -> Meters {
  return a + n;
}

// No Carbon impl answers either query, so the witness comes from C++, which
// reaches the export by a conversion: `Other` to `Num`, and `Feet` to
// `Meters`.
fn Run() -> i32 {
  let a: Meters = Meters.Make(3);
  let f: Feet = Feet.Make(4);
  //@dump-sem-ir-begin
  let p: Meters = AddOther(a, Cpp.MakeOther(2));
  let q: Meters = AddNum(f, Cpp.MakeNum(5));
  //@dump-sem-ir-end
  return p.value + q.value;
}


// --- fail_const_left_operand.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Num { int v; };
inline Num MakeNum(int v) { return {v}; }
template <typename T> int operator+(const T&, const Num&) { return 7; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(Cpp.Num) where .Result = Meters {
  fn Op(self, n: Cpp.Num) -> Meters { return Meters.Make(self.value + n.v); }
}

// A `const Meters` binds to the export's implicit object parameter as is, so
// Carbon looks for an impl for `const Meters`, which there is none of. The
// same documented limitation as for a `const` right operand.
fn F(a: const Meters, n: Cpp.Num) -> i32 {
  //@dump-sem-ir-begin
  // CHECK:STDERR:        ╭─┤ fail_const_left_operand.carbon:[[@LINE+9]]:19
  // CHECK:STDERR: ->     │   let p: Meters = a + n;
  // CHECK:STDERR:        ·                   ┳━━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: cannot access member of interface
  // CHECK:STDERR:        ·                      ┃        `Core.AddWith(Cpp.Num)` in type `const Meters`
  // CHECK:STDERR:        ·                      ┃        that does not implement that interface
  // CHECK:STDERR:        ·                      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let p: Meters = a + n;
  //@dump-sem-ir-end
  return p.value;
}

// --- const_and_non_const_impls.carbon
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

impl Meters as Core.AddWith(const Cpp.Num) where .Result = i32 {
  fn Op(self, n: const Cpp.Num) -> i32 { return self.value - n.v; }
}

// Both impls' members would be `operator+(const Num&) const` in C++, so only
// the `AddWith(Cpp.Num)` impl's is exported. Carbon uses each impl directly.
fn F(a: Meters, n: Cpp.Num, x: const Cpp.Num) -> i32 {
  //@dump-sem-ir-begin
  let p: Meters = a + n;
  let q: i32 = a + x;
  //@dump-sem-ir-end
  return p.value + q;
}

// --- cpp_uses_non_const_impl.carbon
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

impl Meters as Core.AddWith(const Cpp.Num) where .Result = i32 {
  fn Op(self, n: const Cpp.Num) -> i32 { return self.value - n.v; }
}

// C++ sees only the `AddWith(Cpp.Num)` impl's member, so `a + n` is a
// `Meters`.
inline Cpp '''
inline int AddInCpp() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  Carbon::Meters r = a + MakeNum(12);
  return r.value;
}
// A `const` operand also reaches the `AddWith(Cpp.Num)` impl's member here,
// where Carbon's `a + x` uses the `AddWith(const Cpp.Num)` impl.
inline int AddConstInCpp() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  const Num cx = MakeNum(12);
  Carbon::Meters r = a + cx;
  return r.value;
}
''';

fn Run() -> i32 {
  return Cpp.AddInCpp() + Cpp.AddConstInCpp();
}


// --- fail_const_impl_non_const_operand.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Num { int v; };
inline Num MakeNum(int v) { return {v}; }
template <typename T> int operator+(const T&, const Num&) { return 7; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(const Cpp.Num) where .Result = Meters {
  fn Op(self, n: const Cpp.Num) -> Meters {
    return Meters.Make(self.value + n.v);
  }
}

// A `Cpp.Num` binds to the export's `const Num&` as is, so Carbon looks for an
// impl of `AddWith(Cpp.Num)`, which there is none of. The mirror of the
// documented `const` operand limitation.
fn F(a: Meters, n: Cpp.Num) -> i32 {
  //@dump-sem-ir-begin
  // CHECK:STDERR:        ╭─┤ fail_const_impl_non_const_operand.carbon:[[@LINE+9]]:19
  // CHECK:STDERR: ->     │   let p: Meters = a + n;
  // CHECK:STDERR:        ·                   ┳━━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: cannot access member of interface
  // CHECK:STDERR:        ·                      ┃        `Core.AddWith(Cpp.Num)` in type `Meters` that does
  // CHECK:STDERR:        ·                      ┃        not implement that interface
  // CHECK:STDERR:        ·                      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let p: Meters = a + n;
  //@dump-sem-ir-end
  return p.value;
}

// --- fail_same_signature_none_exported.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Num { int v; };
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(Cpp.Num*) where .Result = Meters {
  fn Op(self, unused p: Cpp.Num*) -> Meters { return Meters.Make(self.value); }
}

impl Meters as Core.AddWith(Core.Optional(Cpp.Num*)) where .Result = Meters {
  fn Op(self, unused p: Core.Optional(Cpp.Num*)) -> Meters {
    return Meters.Make(self.value);
  }
}

// Both members would be `operator+(Num*) const` in C++, and neither impl's
// operand is `const`, so C++ sees neither.
inline Cpp '''
inline int AddPointerInCpp(Num* p) {
  Carbon::Meters a = Carbon::Meters::Make(30);
  // CHECK:STDERR:        ╭─┤ fail_same_signature_none_exported.carbon:[[@LINE+8]]:13
  // CHECK:STDERR: ->     │   return (a + p).value;
  // CHECK:STDERR:        ·           ─ ┳ ─
  // CHECK:STDERR:        ·             ┗━━┫ error: invalid operands to binary expression ('Carbon::Meters'
  // CHECK:STDERR:        ·                ┃        (aka 'Carbon::Main::Meters') and 'Num *')
  // CHECK:STDERR:        ·                ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return (a + p).value;
}
''';


// --- generic_impl_loses_to_converted_export.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Other { int v; };
struct Num {
  int v;
  Num(int v) : v(v) {}
  Num(Other o) : v(o.v) {}
};
inline Other MakeOther(int v) { return {v}; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(Cpp.Num) where .Result = Meters {
  fn Op(self, n: Cpp.Num) -> Meters { return Meters.Make(self.value + n.v); }
}

impl forall [U: type] Meters as Core.AddWith(U) where .Result = i32 {
  fn Op(self, unused u: U) -> i32 { return self.value; }
}

// The generic impl is not exported. The `AddWith(Cpp.Num)` export wins through
// `Num`'s converting constructor, so `a + o` is a `Meters`, where `trunk`
// uses the generic impl and gives an `i32`. A documented limitation.
fn Run() -> i32 {
  let a: Meters = Meters.Make(3);
  let o: Cpp.Other = Cpp.MakeOther(2);
  //@dump-sem-ir-begin
  let p: Meters = a + o;
  //@dump-sem-ir-end
  return p.value;
}

// --- late_impl_loses_to_converted_export.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Other { int v; };
struct Num {
  int v;
  Num(int v) : v(v) {}
  Num(Other o) : v(o.v) {}
};
inline Num MakeNum(int v) { return Num(v); }
inline Other MakeOther(int v) { return {v}; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(Cpp.Num) where .Result = Meters {
  fn Op(self, n: Cpp.Num) -> Meters { return Meters.Make(self.value + n.v); }
}

// This Carbon `a + n` fixes the set to the `AddWith(Cpp.Num)` export.
fn F(a: Meters, n: Cpp.Num) -> Meters { return a + n; }

impl Meters as Core.AddWith(Cpp.Other) where .Result = i32 {
  fn Op(self, o: Cpp.Other) -> i32 { return self.value + o.v; }
}

fn G[T: Core.AddWith(Cpp.Other)](x: T, o: Cpp.Other)
    -> T.(Core.AddWith(Cpp.Other).Result) {
  return x + o;
}

// The `AddWith(Cpp.Other)` impl came after the set was fixed, so the
// `AddWith(Cpp.Num)` export wins through `Num`'s converting constructor and
// `a + o` is a `Meters`. Impl lookup for `G(a, o)` finds the export too. A
// documented limitation.
fn Run() -> i32 {
  let a: Meters = Meters.Make(3);
  let o: Cpp.Other = Cpp.MakeOther(2);
  //@dump-sem-ir-begin
  let p: Meters = a + o;
  let q: Meters = G(a, o);
  //@dump-sem-ir-end
  return p.value + q.value + F(a, Cpp.MakeNum(1)).value;
}

// CHECK:STDOUT: --- carbon_after_cpp_use.carbon = $carbon_after_cpp_use
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Meters.elem: type = unbound_element_type %Meters, %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %Num: type = class_type @Num [concrete]
// CHECK:STDOUT:   %AddWith.type.841: type = facet_type <@AddWith, @AddWith(%Num)> [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.57b: <witness> = impl_witness @Meters.as.AddWith.impl.%AddWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %Meters.as.AddWith.impl.Op.type: type = fn_type @Meters.as.AddWith.impl.Op [concrete]
// CHECK:STDOUT:   %Meters.as.AddWith.impl.Op: %Meters.as.AddWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.facet.a39: %AddWith.type.841 = facet_value %Meters, (%AddWith.impl_witness.57b) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.887: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%Num, %AddWith.facet.a39) [concrete]
// CHECK:STDOUT:   %sum.patt: %pattern_type.8b4 = value_binding_pattern sum [concrete]
// CHECK:STDOUT:   %.3db: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.887, %AddWith.facet.a39 [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc32_23.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc32_23.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d89: %SubobjectDestroy.type = facet_value %Meters, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.261: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.859: %Destroy.type = facet_value %Meters, (%DestroyImpl.impl_witness.261, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %a.ref: %Meters = name_ref a, %a
// CHECK:STDOUT:   %n.ref: %Num = name_ref n, %n
// CHECK:STDOUT:   %impl.elem1.loc32: %.3db = impl_witness_access constants.%AddWith.impl_witness.57b, element1 [concrete = constants.%Meters.as.AddWith.impl.Op]
// CHECK:STDOUT:   %bound_method.loc32: <bound method> = bound_method %a.ref, %impl.elem1.loc32
// CHECK:STDOUT:   %.loc32_23.1: ref %Meters = temporary_storage
// CHECK:STDOUT:   %Meters.as.AddWith.impl.Op.call: init %Meters to %.loc32_23.1 = call %bound_method.loc32(%a.ref, %n.ref)
// CHECK:STDOUT:   %.loc32_23.2: ref %Meters = temporary %.loc32_23.1, %Meters.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc32_23.3: %Meters = acquire_value %.loc32_23.2
// CHECK:STDOUT:   %Meters.ref.loc32: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %sum: %Meters = wrapper_binding sum, %.loc32_23.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %sum.patt: %pattern_type.8b4 = value_binding_pattern sum [concrete = constants.%sum.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc32_23.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc32_23.4: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc32_23.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc32_23.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc32_23.5: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc32_23.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc32: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc32_23.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc32_23.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc32_23.2(%self.param: ref %struct_type.value) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc32_23.1: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc32_23.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc32_23.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc32_23.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc32_23.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc32_23.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc32_23.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc32_23.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc32_23.3(%self.param: ref %Meters) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %value.ref: %Meters.elem = name_ref value, @Meters.%field_decl [concrete = @Meters.%field_decl]
// CHECK:STDOUT:   %.loc32_23.1: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc32_23.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc32_23.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc32_23.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc32_23.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc32_23.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc32_23.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc32_23.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- carbon_before_cpp_use.carbon = $carbon_before_cpp_use
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Meters.elem: type = unbound_element_type %Meters, %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %Num: type = class_type @Num [concrete]
// CHECK:STDOUT:   %AddWith.type.841: type = facet_type <@AddWith, @AddWith(%Num)> [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.57b: <witness> = impl_witness @Meters.as.AddWith.impl.%AddWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %Meters.as.AddWith.impl.Op.type: type = fn_type @Meters.as.AddWith.impl.Op [concrete]
// CHECK:STDOUT:   %Meters.as.AddWith.impl.Op: %Meters.as.AddWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.facet.a39: %AddWith.type.841 = facet_value %Meters, (%AddWith.impl_witness.57b) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.887: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%Num, %AddWith.facet.a39) [concrete]
// CHECK:STDOUT:   %sum.patt: %pattern_type.8b4 = value_binding_pattern sum [concrete]
// CHECK:STDOUT:   %.3db: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.887, %AddWith.facet.a39 [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc25_23.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc25_23.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d89: %SubobjectDestroy.type = facet_value %Meters, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.261: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.859: %Destroy.type = facet_value %Meters, (%DestroyImpl.impl_witness.261, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @AddInCarbon() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %a.ref: %Meters = name_ref a, %a
// CHECK:STDOUT:   %n.ref: %Num = name_ref n, %n
// CHECK:STDOUT:   %impl.elem1: %.3db = impl_witness_access constants.%AddWith.impl_witness.57b, element1 [concrete = constants.%Meters.as.AddWith.impl.Op]
// CHECK:STDOUT:   %bound_method.loc25: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   %.loc25_23.1: ref %Meters = temporary_storage
// CHECK:STDOUT:   %Meters.as.AddWith.impl.Op.call: init %Meters to %.loc25_23.1 = call %bound_method.loc25(%a.ref, %n.ref)
// CHECK:STDOUT:   %.loc25_23.2: ref %Meters = temporary %.loc25_23.1, %Meters.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc25_23.3: %Meters = acquire_value %.loc25_23.2
// CHECK:STDOUT:   %Meters.ref.loc25: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %sum: %Meters = wrapper_binding sum, %.loc25_23.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %sum.patt: %pattern_type.8b4 = value_binding_pattern sum [concrete = constants.%sum.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc25_23.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc25_23.4: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc25_23.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc25_23.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc25_23.5: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc25_23.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc25: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc25_23.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_23.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_23.2(%self.param: ref %struct_type.value) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc25_23.1: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc25_23.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc25_23.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc25_23.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc25_23.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc25_23.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc25_23.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc25_23.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_23.3(%self.param: ref %Meters) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %value.ref: %Meters.elem = name_ref value, @Meters.%field_decl [concrete = @Meters.%field_decl]
// CHECK:STDOUT:   %.loc25_23.1: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc25_23.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc25_23.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc25_23.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc25_23.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc25_23.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc25_23.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc25_23.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_after_cpp_use.carbon = $generic_after_cpp_use
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Meters.elem: type = unbound_element_type %Meters, %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %Num: type = class_type @Num [concrete]
// CHECK:STDOUT:   %AddWith.type.841: type = facet_type <@AddWith, @AddWith(%Num)> [concrete]
// CHECK:STDOUT:   %.Self.eb4: %AddWith.type.841 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %AddWith.impl_witness.57b: <witness> = impl_witness @Meters.as.AddWith.impl.%AddWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %AddWith.lookup_impl_witness.08d: <witness> = lookup_impl_witness %.Self.eb4, @AddWith, @AddWith(%Num) [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.f48: type = impl_witness_access %AddWith.lookup_impl_witness.08d, element0 [symbolic_self]
// CHECK:STDOUT:   %AddWith_where.type.01e: type = facet_type <@AddWith, @AddWith(%Num) where %impl.elem0.f48 = %Meters> [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %sum.patt: %pattern_type.8b4 = value_binding_pattern sum [concrete]
// CHECK:STDOUT:   %MakeNum.cpp_overload_set.type: type = cpp_overload_set_type @MakeNum.cpp_overload_set [concrete]
// CHECK:STDOUT:   %MakeNum.cpp_overload_set.value: %MakeNum.cpp_overload_set.type = cpp_overload_set_value @MakeNum.cpp_overload_set [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %ptr.1ef: type = ptr_type %Num [concrete]
// CHECK:STDOUT:   %MakeNum__carbon_thunk.type: type = fn_type @MakeNum__carbon_thunk [concrete]
// CHECK:STDOUT:   %MakeNum__carbon_thunk: %MakeNum__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8a6: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.a55: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %facet_value: %AddWith_where.type.01e = facet_value %Meters, (%AddWith.impl_witness.57b) [concrete]
// CHECK:STDOUT:   %F.specific_fn: <specific function> = specific_function %F, @F(%facet_value) [concrete]
// CHECK:STDOUT:   %AddInCpp.cpp_overload_set.type: type = cpp_overload_set_type @AddInCpp.cpp_overload_set [concrete]
// CHECK:STDOUT:   %AddInCpp.cpp_overload_set.value: %AddInCpp.cpp_overload_set.type = cpp_overload_set_value @AddInCpp.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc35_40.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc35_40.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d89: %SubobjectDestroy.type = facet_value %Meters, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.261: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.859: %Destroy.type = facet_value %Meters, (%DestroyImpl.impl_witness.261, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %Num.Op.type: type = fn_type @Num.Op [concrete]
// CHECK:STDOUT:   %Num.Op: %Num.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.576: <witness> = custom_witness (%Num.Op), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.cac: %SubobjectDestroy.type = facet_value %Num, (%custom_witness.576) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d0c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.cac) [concrete]
// CHECK:STDOUT:   %Destroy.facet.6d4: %Destroy.type = facet_value %Num, (%DestroyImpl.impl_witness.d0c, %custom_witness.576) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Num = %Num.decl
// CHECK:STDOUT:     .MakeNum = %MakeNum.cpp_overload_set.value
// CHECK:STDOUT:     .AddInCpp = %AddInCpp.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Num.decl: type = class_decl @Num [concrete = constants.%Num] {} {}
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %MakeNum.cpp_overload_set.value: %MakeNum.cpp_overload_set.type = cpp_overload_set_value @MakeNum.cpp_overload_set [concrete = constants.%MakeNum.cpp_overload_set.value]
// CHECK:STDOUT:   %MakeNum__carbon_thunk.decl: %MakeNum__carbon_thunk.type = fn_decl @MakeNum__carbon_thunk [concrete = constants.%MakeNum__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %AddInCpp.cpp_overload_set.value: %AddInCpp.cpp_overload_set.type = cpp_overload_set_value @AddInCpp.cpp_overload_set [concrete = constants.%AddInCpp.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %F.ref: %F.type = name_ref F, file.%F.decl [concrete = constants.%F]
// CHECK:STDOUT:   %a.ref: %Meters = name_ref a, %a
// CHECK:STDOUT:   %Cpp.ref.loc35: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %MakeNum.ref: %MakeNum.cpp_overload_set.type = name_ref MakeNum, imports.%MakeNum.cpp_overload_set.value [concrete = constants.%MakeNum.cpp_overload_set.value]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc35_39.1: ref %Num = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc35: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc35_38.1: <bound method> = bound_method %int_2, %impl.elem0.loc35 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8a6]
// CHECK:STDOUT:   %specific_fn.loc35: <specific function> = specific_function %impl.elem0.loc35, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc35_38.2: <bound method> = bound_method %int_2, %specific_fn.loc35 [concrete = constants.%bound_method.a55]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc35: init %i32 = call %bound_method.loc35_38.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc35_38.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc35 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc35_38.2: %i32 = converted %int_2, %.loc35_38.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %addr: %ptr.1ef = addr_of %.loc35_39.1
// CHECK:STDOUT:   %MakeNum__carbon_thunk.call: init %empty_tuple.type = call imports.%MakeNum__carbon_thunk.decl(%.loc35_38.2, %addr)
// CHECK:STDOUT:   %.loc35_39.2: init %Num to %.loc35_39.1 = mark_in_place_init %MakeNum__carbon_thunk.call
// CHECK:STDOUT:   %facet_value.loc35_40.1: %AddWith_where.type.01e = facet_value constants.%Meters, (constants.%AddWith.impl_witness.57b) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc35_40.1: %AddWith_where.type.01e = converted constants.%Meters, %facet_value.loc35_40.1 [concrete = constants.%facet_value]
// CHECK:STDOUT:   %facet_value.loc35_40.2: %AddWith_where.type.01e = facet_value constants.%Meters, (constants.%AddWith.impl_witness.57b) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc35_40.2: %AddWith_where.type.01e = converted constants.%Meters, %facet_value.loc35_40.2 [concrete = constants.%facet_value]
// CHECK:STDOUT:   %F.specific_fn: <specific function> = specific_function %F.ref, @F(constants.%facet_value) [concrete = constants.%F.specific_fn]
// CHECK:STDOUT:   %.loc35_40.3: ref %Meters = temporary_storage
// CHECK:STDOUT:   %.loc35_39.3: ref %Num = temporary %.loc35_39.1, %.loc35_39.2
// CHECK:STDOUT:   %.loc35_39.4: %Num = acquire_value %.loc35_39.3
// CHECK:STDOUT:   %F.call: init %Meters to %.loc35_40.3 = call %F.specific_fn(%a.ref, %.loc35_39.4)
// CHECK:STDOUT:   %.loc35_40.4: ref %Meters = temporary %.loc35_40.3, %F.call
// CHECK:STDOUT:   %.loc35_40.5: %Meters = acquire_value %.loc35_40.4
// CHECK:STDOUT:   %Meters.ref.loc35: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %sum: %Meters = wrapper_binding sum, %.loc35_40.5
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %sum.patt: %pattern_type.8b4 = value_binding_pattern sum [concrete = constants.%sum.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc35_40.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc35_40.6: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc35_40.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc35_40.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc35_40.7: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc35_40.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc35_40: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc35_40.4)
// CHECK:STDOUT:   %Destroy.facet.loc35_39.1: %Destroy.type = facet_value constants.%Num, (constants.%DestroyImpl.impl_witness.d0c, constants.%custom_witness.576) [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %.loc35_39.5: %Destroy.type = converted constants.%Num, %Destroy.facet.loc35_39.1 [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %Destroy.facet.loc35_39.2: %Destroy.type = facet_value constants.%Num, (constants.%DestroyImpl.impl_witness.d0c, constants.%custom_witness.576) [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %.loc35_39.6: %Destroy.type = converted constants.%Num, %Destroy.facet.loc35_39.2 [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc35_39: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc35_39.3)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_40.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_40.2(%self.param: ref %struct_type.value) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc35_40.1: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc35_40.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc35_40.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc35_40.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc35_40.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc35_40.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc35_40.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc35_40.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_40.3(%self.param: ref %Meters) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %value.ref: %Meters.elem = name_ref value, @Meters.%field_decl [concrete = @Meters.%field_decl]
// CHECK:STDOUT:   %.loc35_40.1: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc35_40.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc35_40.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc35_40.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc35_40.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc35_40.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc35_40.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc35_40.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nested_check_during_carbon_lookup.carbon = $nested_check_during_carbon_lookup
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Meters.elem: type = unbound_element_type %Meters, %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %Num: type = class_type @Num [concrete]
// CHECK:STDOUT:   %MulWith.type.44a: type = facet_type <@MulWith, @MulWith(%Num)> [concrete]
// CHECK:STDOUT:   %MulWith.impl_witness.245: <witness> = impl_witness @Meters.as.MulWith.impl.%MulWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %Meters.as.MulWith.impl.Op.type: type = fn_type @Meters.as.MulWith.impl.Op [concrete]
// CHECK:STDOUT:   %Meters.as.MulWith.impl.Op: %Meters.as.MulWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %MulWith.facet.fbc: %MulWith.type.44a = facet_value %Meters, (%MulWith.impl_witness.245) [concrete]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type.947: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(%Num, %MulWith.facet.fbc) [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete]
// CHECK:STDOUT:   %.c2f8: type = fn_type_with_self_type %MulWith.WithSelf.Op.type.947, %MulWith.facet.fbc [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc30_21.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc30_21.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d89: %SubobjectDestroy.type = facet_value %Meters, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.261: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.859: %Destroy.type = facet_value %Meters, (%DestroyImpl.impl_witness.261, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @BeforeCppUse() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %a.ref: %Meters = name_ref a, %a
// CHECK:STDOUT:   %n.ref: %Num = name_ref n, %n
// CHECK:STDOUT:   %impl.elem1: %.c2f8 = impl_witness_access constants.%MulWith.impl_witness.245, element1 [concrete = constants.%Meters.as.MulWith.impl.Op]
// CHECK:STDOUT:   %bound_method.loc30: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   %.loc30_21.1: ref %Meters = temporary_storage
// CHECK:STDOUT:   %Meters.as.MulWith.impl.Op.call: init %Meters to %.loc30_21.1 = call %bound_method.loc30(%a.ref, %n.ref)
// CHECK:STDOUT:   %.loc30_21.2: ref %Meters = temporary %.loc30_21.1, %Meters.as.MulWith.impl.Op.call
// CHECK:STDOUT:   %.loc30_21.3: %Meters = acquire_value %.loc30_21.2
// CHECK:STDOUT:   %Meters.ref.loc30: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %p: %Meters = wrapper_binding p, %.loc30_21.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc30_21.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc30_21.4: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc30_21.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc30_21.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc30_21.5: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc30_21.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc30: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc30_21.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc30_21.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc30_21.2(%self.param: ref %struct_type.value) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc30_21.1: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc30_21.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc30_21.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc30_21.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc30_21.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc30_21.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc30_21.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc30_21.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc30_21.3(%self.param: ref %Meters) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %value.ref: %Meters.elem = name_ref value, @Meters.%field_decl [concrete = @Meters.%field_decl]
// CHECK:STDOUT:   %.loc30_21.1: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc30_21.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc30_21.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc30_21.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc30_21.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc30_21.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc30_21.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc30_21.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @AfterCppUse() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %a.ref: %Meters = name_ref a, %a
// CHECK:STDOUT:   %n.ref: %Num = name_ref n, %n
// CHECK:STDOUT:   %impl.elem1: %.c2f8 = impl_witness_access constants.%MulWith.impl_witness.245, element1 [concrete = constants.%Meters.as.MulWith.impl.Op]
// CHECK:STDOUT:   %bound_method.loc47: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   %.loc47_21.1: ref %Meters = temporary_storage
// CHECK:STDOUT:   %Meters.as.MulWith.impl.Op.call: init %Meters to %.loc47_21.1 = call %bound_method.loc47(%a.ref, %n.ref)
// CHECK:STDOUT:   %.loc47_21.2: ref %Meters = temporary %.loc47_21.1, %Meters.as.MulWith.impl.Op.call
// CHECK:STDOUT:   %.loc47_21.3: %Meters = acquire_value %.loc47_21.2
// CHECK:STDOUT:   %Meters.ref.loc47: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %p: %Meters = wrapper_binding p, %.loc47_21.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc47_21.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc47_21.4: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc47_21.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc47_21.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc47_21.5: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc47_21.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc47: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc47_21.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nested_check_without_carbon_impl.carbon = $nested_check_without_carbon_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Meters.elem: type = unbound_element_type %Meters, %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %Num: type = class_type @Num [concrete]
// CHECK:STDOUT:   %ptr.1ef: type = ptr_type %Num [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete]
// CHECK:STDOUT:   %ptr.fc5: type = ptr_type %Meters [concrete]
// CHECK:STDOUT:   %operator_Star__carbon_thunk.type: type = fn_type @operator_Star__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Star__carbon_thunk: %operator_Star__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc27_21.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc27_21.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d89: %SubobjectDestroy.type = facet_value %Meters, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.261: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.859: %Destroy.type = facet_value %Meters, (%DestroyImpl.impl_witness.261, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_Star__carbon_thunk.decl: %operator_Star__carbon_thunk.type = fn_decl @operator_Star__carbon_thunk [concrete = constants.%operator_Star__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %a.ref: %Meters = name_ref a, %a
// CHECK:STDOUT:   %n.ref: %Num = name_ref n, %n
// CHECK:STDOUT:   %.loc27_21.1: ref %Meters = temporary_storage
// CHECK:STDOUT:   %.loc27_19: ref %Meters = value_as_ref %a.ref
// CHECK:STDOUT:   %addr.loc27_21.1: %ptr.fc5 = addr_of %.loc27_19
// CHECK:STDOUT:   %.loc27_23: ref %Num = value_as_ref %n.ref
// CHECK:STDOUT:   %addr.loc27_21.2: %ptr.1ef = addr_of %.loc27_23
// CHECK:STDOUT:   %addr.loc27_21.3: %ptr.fc5 = addr_of %.loc27_21.1
// CHECK:STDOUT:   %operator_Star__carbon_thunk.call: init %empty_tuple.type = call imports.%operator_Star__carbon_thunk.decl(%addr.loc27_21.1, %addr.loc27_21.2, %addr.loc27_21.3)
// CHECK:STDOUT:   %.loc27_21.2: init %Meters to %.loc27_21.1 = mark_in_place_init %operator_Star__carbon_thunk.call
// CHECK:STDOUT:   %.loc27_21.3: ref %Meters = temporary %.loc27_21.1, %.loc27_21.2
// CHECK:STDOUT:   %.loc27_21.4: %Meters = acquire_value %.loc27_21.3
// CHECK:STDOUT:   %Meters.ref.loc27: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %p: %Meters = wrapper_binding p, %.loc27_21.4
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc27_21.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc27_21.5: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc27_21.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc27_21.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc27_21.6: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc27_21.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc27: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc27_21.3)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_21.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_21.2(%self.param: ref %struct_type.value) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc27_21.1: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc27_21.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc27_21.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc27_21.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc27_21.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc27_21.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc27_21.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc27_21.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_21.3(%self.param: ref %Meters) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %value.ref: %Meters.elem = name_ref value, @Meters.%field_decl [concrete = @Meters.%field_decl]
// CHECK:STDOUT:   %.loc27_21.1: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc27_21.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc27_21.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc27_21.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc27_21.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc27_21.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc27_21.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc27_21.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- unmappable_impl_skipped.carbon = $unmappable_impl_skipped
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Meters.elem: type = unbound_element_type %Meters, %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %Num: type = class_type @Num [concrete]
// CHECK:STDOUT:   %AddWith.type.841: type = facet_type <@AddWith, @AddWith(%Num)> [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.57b: <witness> = impl_witness @Meters.as.AddWith.impl.ee5.%AddWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %Meters.as.AddWith.impl.Op.type.66daca.1: type = fn_type @Meters.as.AddWith.impl.Op.loc16 [concrete]
// CHECK:STDOUT:   %Meters.as.AddWith.impl.Op.980f8e.1: %Meters.as.AddWith.impl.Op.type.66daca.1 = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.facet.a39: %AddWith.type.841 = facet_value %Meters, (%AddWith.impl_witness.57b) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.887: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%Num, %AddWith.facet.a39) [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete]
// CHECK:STDOUT:   %.3db: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.887, %AddWith.facet.a39 [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc28_21.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc28_21.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d89: %SubobjectDestroy.type = facet_value %Meters, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.261: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.859: %Destroy.type = facet_value %Meters, (%DestroyImpl.impl_witness.261, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %a.ref: %Meters = name_ref a, %a
// CHECK:STDOUT:   %n.ref: %Num = name_ref n, %n
// CHECK:STDOUT:   %impl.elem1: %.3db = impl_witness_access constants.%AddWith.impl_witness.57b, element1 [concrete = constants.%Meters.as.AddWith.impl.Op.980f8e.1]
// CHECK:STDOUT:   %bound_method.loc28: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   %.loc28_21.1: ref %Meters = temporary_storage
// CHECK:STDOUT:   %Meters.as.AddWith.impl.Op.call: init %Meters to %.loc28_21.1 = call %bound_method.loc28(%a.ref, %n.ref)
// CHECK:STDOUT:   %.loc28_21.2: ref %Meters = temporary %.loc28_21.1, %Meters.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc28_21.3: %Meters = acquire_value %.loc28_21.2
// CHECK:STDOUT:   %Meters.ref.loc28: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %p: %Meters = wrapper_binding p, %.loc28_21.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc28_21.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc28_21.4: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc28_21.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc28_21.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc28_21.5: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc28_21.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc28: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc28_21.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_21.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_21.2(%self.param: ref %struct_type.value) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc28_21.1: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc28_21.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc28_21.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc28_21.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc28_21.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc28_21.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc28_21.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc28_21.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_21.3(%self.param: ref %Meters) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %value.ref: %Meters.elem = name_ref value, @Meters.%field_decl [concrete = @Meters.%field_decl]
// CHECK:STDOUT:   %.loc28_21.1: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc28_21.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc28_21.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc28_21.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc28_21.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc28_21.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc28_21.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc28_21.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_carbon_lookup_fixes_set.carbon = $fail_carbon_lookup_fixes_set
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Meters.elem: type = unbound_element_type %Meters, %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %Num: type = class_type @Num [concrete]
// CHECK:STDOUT:   %AddWith.type.841: type = facet_type <@AddWith, @AddWith(%Num)> [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.57b: <witness> = impl_witness @Meters.as.AddWith.impl.ee5.%AddWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %Meters.as.AddWith.impl.Op.type.66daca.1: type = fn_type @Meters.as.AddWith.impl.Op.loc16 [concrete]
// CHECK:STDOUT:   %Meters.as.AddWith.impl.Op.980f8e.1: %Meters.as.AddWith.impl.Op.type.66daca.1 = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.facet.a39: %AddWith.type.841 = facet_value %Meters, (%AddWith.impl_witness.57b) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.887: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%Num, %AddWith.facet.a39) [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete]
// CHECK:STDOUT:   %.3db: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.887, %AddWith.facet.a39 [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc24_21.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc24_21.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d89: %SubobjectDestroy.type = facet_value %Meters, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.261: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.859: %Destroy.type = facet_value %Meters, (%DestroyImpl.impl_witness.261, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @AddInCarbon() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %a.ref: %Meters = name_ref a, %a
// CHECK:STDOUT:   %n.ref: %Num = name_ref n, %n
// CHECK:STDOUT:   %impl.elem1: %.3db = impl_witness_access constants.%AddWith.impl_witness.57b, element1 [concrete = constants.%Meters.as.AddWith.impl.Op.980f8e.1]
// CHECK:STDOUT:   %bound_method.loc24: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   %.loc24_21.1: ref %Meters = temporary_storage
// CHECK:STDOUT:   %Meters.as.AddWith.impl.Op.call: init %Meters to %.loc24_21.1 = call %bound_method.loc24(%a.ref, %n.ref)
// CHECK:STDOUT:   %.loc24_21.2: ref %Meters = temporary %.loc24_21.1, %Meters.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc24_21.3: %Meters = acquire_value %.loc24_21.2
// CHECK:STDOUT:   %Meters.ref.loc24: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %p: %Meters = wrapper_binding p, %.loc24_21.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc24_21.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc24_21.4: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc24_21.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc24_21.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc24_21.5: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc24_21.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc24: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc24_21.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_21.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_21.2(%self.param: ref %struct_type.value) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc24_21.1: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc24_21.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc24_21.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc24_21.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc24_21.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc24_21.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc24_21.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc24_21.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_21.3(%self.param: ref %Meters) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %value.ref: %Meters.elem = name_ref value, @Meters.%field_decl [concrete = @Meters.%field_decl]
// CHECK:STDOUT:   %.loc24_21.1: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc24_21.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc24_21.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc24_21.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc24_21.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc24_21.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc24_21.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc24_21.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_first_export_from_impl_lookup.carbon = $generic_first_export_from_impl_lookup
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Meters.elem: type = unbound_element_type %Meters, %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %Num: type = class_type @Num [concrete]
// CHECK:STDOUT:   %AddWith.type.841: type = facet_type <@AddWith, @AddWith(%Num)> [concrete]
// CHECK:STDOUT:   %.Self.eb4: %AddWith.type.841 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %AddWith.impl_witness.57b: <witness> = impl_witness @Meters.as.AddWith.impl.%AddWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %AddWith.lookup_impl_witness.08d: <witness> = lookup_impl_witness %.Self.eb4, @AddWith, @AddWith(%Num) [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.f48: type = impl_witness_access %AddWith.lookup_impl_witness.08d, element0 [symbolic_self]
// CHECK:STDOUT:   %AddWith_where.type.01e: type = facet_type <@AddWith, @AddWith(%Num) where %impl.elem0.f48 = %Meters> [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %f.patt: %pattern_type.8b4 = value_binding_pattern f [concrete]
// CHECK:STDOUT:   %MakeNum.cpp_overload_set.type: type = cpp_overload_set_type @MakeNum.cpp_overload_set [concrete]
// CHECK:STDOUT:   %MakeNum.cpp_overload_set.value: %MakeNum.cpp_overload_set.type = cpp_overload_set_value @MakeNum.cpp_overload_set [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %ptr.1ef: type = ptr_type %Num [concrete]
// CHECK:STDOUT:   %MakeNum__carbon_thunk.type: type = fn_type @MakeNum__carbon_thunk [concrete]
// CHECK:STDOUT:   %MakeNum__carbon_thunk: %MakeNum__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8a6: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.a55: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %facet_value: %AddWith_where.type.01e = facet_value %Meters, (%AddWith.impl_witness.57b) [concrete]
// CHECK:STDOUT:   %F.specific_fn.66a: <specific function> = specific_function %F, @F(%facet_value) [concrete]
// CHECK:STDOUT:   %g.patt: %pattern_type.8b4 = value_binding_pattern g [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b3c: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.fb0: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT:   %G.specific_fn: <specific function> = specific_function %G, @G(%facet_value) [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc35_38.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc35_38.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d89: %SubobjectDestroy.type = facet_value %Meters, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.261: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.859: %Destroy.type = facet_value %Meters, (%DestroyImpl.impl_witness.261, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %Num.Op.type: type = fn_type @Num.Op [concrete]
// CHECK:STDOUT:   %Num.Op: %Num.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.576: <witness> = custom_witness (%Num.Op), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.cac: %SubobjectDestroy.type = facet_value %Num, (%custom_witness.576) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d0c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.cac) [concrete]
// CHECK:STDOUT:   %Destroy.facet.6d4: %Destroy.type = facet_value %Num, (%DestroyImpl.impl_witness.d0c, %custom_witness.576) [concrete]
// CHECK:STDOUT:   %AddInCpp.cpp_overload_set.type: type = cpp_overload_set_type @AddInCpp.cpp_overload_set [concrete]
// CHECK:STDOUT:   %AddInCpp.cpp_overload_set.value: %AddInCpp.cpp_overload_set.type = cpp_overload_set_value @AddInCpp.cpp_overload_set [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Num = %Num.decl
// CHECK:STDOUT:     .MakeNum = %MakeNum.cpp_overload_set.value
// CHECK:STDOUT:     .AddInCpp = %AddInCpp.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Num.decl: type = class_decl @Num [concrete = constants.%Num] {} {}
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %MakeNum.cpp_overload_set.value: %MakeNum.cpp_overload_set.type = cpp_overload_set_value @MakeNum.cpp_overload_set [concrete = constants.%MakeNum.cpp_overload_set.value]
// CHECK:STDOUT:   %MakeNum__carbon_thunk.decl: %MakeNum__carbon_thunk.type = fn_decl @MakeNum__carbon_thunk [concrete = constants.%MakeNum__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %AddInCpp.cpp_overload_set.value: %AddInCpp.cpp_overload_set.type = cpp_overload_set_value @AddInCpp.cpp_overload_set [concrete = constants.%AddInCpp.cpp_overload_set.value]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %F.ref: %F.type = name_ref F, file.%F.decl [concrete = constants.%F]
// CHECK:STDOUT:   %a.ref.loc34: %Meters = name_ref a, %a
// CHECK:STDOUT:   %Cpp.ref.loc34: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %MakeNum.ref.loc34: %MakeNum.cpp_overload_set.type = name_ref MakeNum, imports.%MakeNum.cpp_overload_set.value [concrete = constants.%MakeNum.cpp_overload_set.value]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc34_37.1: ref %Num = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc34: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc34_36.1: <bound method> = bound_method %int_2, %impl.elem0.loc34 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8a6]
// CHECK:STDOUT:   %specific_fn.loc34: <specific function> = specific_function %impl.elem0.loc34, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc34_36.2: <bound method> = bound_method %int_2, %specific_fn.loc34 [concrete = constants.%bound_method.a55]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc34: init %i32 = call %bound_method.loc34_36.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc34_36.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc34 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc34_36.2: %i32 = converted %int_2, %.loc34_36.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %addr.loc34: %ptr.1ef = addr_of %.loc34_37.1
// CHECK:STDOUT:   %MakeNum__carbon_thunk.call.loc34: init %empty_tuple.type = call imports.%MakeNum__carbon_thunk.decl(%.loc34_36.2, %addr.loc34)
// CHECK:STDOUT:   %.loc34_37.2: init %Num to %.loc34_37.1 = mark_in_place_init %MakeNum__carbon_thunk.call.loc34
// CHECK:STDOUT:   %facet_value.loc34_38.1: %AddWith_where.type.01e = facet_value constants.%Meters, (constants.%AddWith.impl_witness.57b) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc34_38.1: %AddWith_where.type.01e = converted constants.%Meters, %facet_value.loc34_38.1 [concrete = constants.%facet_value]
// CHECK:STDOUT:   %facet_value.loc34_38.2: %AddWith_where.type.01e = facet_value constants.%Meters, (constants.%AddWith.impl_witness.57b) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc34_38.2: %AddWith_where.type.01e = converted constants.%Meters, %facet_value.loc34_38.2 [concrete = constants.%facet_value]
// CHECK:STDOUT:   %F.specific_fn: <specific function> = specific_function %F.ref, @F(constants.%facet_value) [concrete = constants.%F.specific_fn.66a]
// CHECK:STDOUT:   %.loc34_38.3: ref %Meters = temporary_storage
// CHECK:STDOUT:   %.loc34_37.3: ref %Num = temporary %.loc34_37.1, %.loc34_37.2
// CHECK:STDOUT:   %.loc34_37.4: %Num = acquire_value %.loc34_37.3
// CHECK:STDOUT:   %F.call: init %Meters to %.loc34_38.3 = call %F.specific_fn(%a.ref.loc34, %.loc34_37.4)
// CHECK:STDOUT:   %.loc34_38.4: ref %Meters = temporary %.loc34_38.3, %F.call
// CHECK:STDOUT:   %.loc34_38.5: %Meters = acquire_value %.loc34_38.4
// CHECK:STDOUT:   %Meters.ref.loc34: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %f: %Meters = wrapper_binding f, %.loc34_38.5
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %f.patt: %pattern_type.8b4 = value_binding_pattern f [concrete = constants.%f.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %G.ref: %G.type = name_ref G, file.%G.decl [concrete = constants.%G]
// CHECK:STDOUT:   %a.ref.loc35: %Meters = name_ref a, %a
// CHECK:STDOUT:   %Cpp.ref.loc35: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %MakeNum.ref.loc35: %MakeNum.cpp_overload_set.type = name_ref MakeNum, imports.%MakeNum.cpp_overload_set.value [concrete = constants.%MakeNum.cpp_overload_set.value]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %.loc35_37.1: ref %Num = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc35: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc35_36.1: <bound method> = bound_method %int_3, %impl.elem0.loc35 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b3c]
// CHECK:STDOUT:   %specific_fn.loc35: <specific function> = specific_function %impl.elem0.loc35, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc35_36.2: <bound method> = bound_method %int_3, %specific_fn.loc35 [concrete = constants.%bound_method.fb0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc35: init %i32 = call %bound_method.loc35_36.2(%int_3) [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc35_36.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc35 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc35_36.2: %i32 = converted %int_3, %.loc35_36.1 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %addr.loc35: %ptr.1ef = addr_of %.loc35_37.1
// CHECK:STDOUT:   %MakeNum__carbon_thunk.call.loc35: init %empty_tuple.type = call imports.%MakeNum__carbon_thunk.decl(%.loc35_36.2, %addr.loc35)
// CHECK:STDOUT:   %.loc35_37.2: init %Num to %.loc35_37.1 = mark_in_place_init %MakeNum__carbon_thunk.call.loc35
// CHECK:STDOUT:   %facet_value.loc35_38.1: %AddWith_where.type.01e = facet_value constants.%Meters, (constants.%AddWith.impl_witness.57b) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc35_38.1: %AddWith_where.type.01e = converted constants.%Meters, %facet_value.loc35_38.1 [concrete = constants.%facet_value]
// CHECK:STDOUT:   %facet_value.loc35_38.2: %AddWith_where.type.01e = facet_value constants.%Meters, (constants.%AddWith.impl_witness.57b) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc35_38.2: %AddWith_where.type.01e = converted constants.%Meters, %facet_value.loc35_38.2 [concrete = constants.%facet_value]
// CHECK:STDOUT:   %G.specific_fn: <specific function> = specific_function %G.ref, @G(constants.%facet_value) [concrete = constants.%G.specific_fn]
// CHECK:STDOUT:   %.loc35_38.3: ref %Meters = temporary_storage
// CHECK:STDOUT:   %.loc35_37.3: ref %Num = temporary %.loc35_37.1, %.loc35_37.2
// CHECK:STDOUT:   %.loc35_37.4: %Num = acquire_value %.loc35_37.3
// CHECK:STDOUT:   %G.call: init %Meters to %.loc35_38.3 = call %G.specific_fn(%a.ref.loc35, %.loc35_37.4)
// CHECK:STDOUT:   %.loc35_38.4: ref %Meters = temporary %.loc35_38.3, %G.call
// CHECK:STDOUT:   %.loc35_38.5: %Meters = acquire_value %.loc35_38.4
// CHECK:STDOUT:   %Meters.ref.loc35: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %g: %Meters = wrapper_binding g, %.loc35_38.5
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %g.patt: %pattern_type.8b4 = value_binding_pattern g [concrete = constants.%g.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc35_38.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc35_38.6: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc35_38.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc35_38.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc35_38.7: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc35_38.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc35_38: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc35_38.4)
// CHECK:STDOUT:   %Destroy.facet.loc35_37.1: %Destroy.type = facet_value constants.%Num, (constants.%DestroyImpl.impl_witness.d0c, constants.%custom_witness.576) [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %.loc35_37.5: %Destroy.type = converted constants.%Num, %Destroy.facet.loc35_37.1 [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %Destroy.facet.loc35_37.2: %Destroy.type = facet_value constants.%Num, (constants.%DestroyImpl.impl_witness.d0c, constants.%custom_witness.576) [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %.loc35_37.6: %Destroy.type = converted constants.%Num, %Destroy.facet.loc35_37.2 [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc35_37: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc35_37.3)
// CHECK:STDOUT:   %Destroy.facet.loc34_38.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc34_38.6: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc34_38.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc34_38.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc34_38.7: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc34_38.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc34_38: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc34_38.4)
// CHECK:STDOUT:   %Destroy.facet.loc34_37.1: %Destroy.type = facet_value constants.%Num, (constants.%DestroyImpl.impl_witness.d0c, constants.%custom_witness.576) [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %.loc34_37.5: %Destroy.type = converted constants.%Num, %Destroy.facet.loc34_37.1 [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %Destroy.facet.loc34_37.2: %Destroy.type = facet_value constants.%Num, (constants.%DestroyImpl.impl_witness.d0c, constants.%custom_witness.576) [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %.loc34_37.6: %Destroy.type = converted constants.%Num, %Destroy.facet.loc34_37.2 [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc34_37: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc34_37.3)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_38.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_38.2(%self.param: ref %struct_type.value) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc35_38.1: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc35_38.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc35_38.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc35_38.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc35_38.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc35_38.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc35_38.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc35_38.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_38.3(%self.param: ref %Meters) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %value.ref: %Meters.elem = name_ref value, @Meters.%field_decl [concrete = @Meters.%field_decl]
// CHECK:STDOUT:   %.loc35_38.1: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc35_38.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc35_38.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc35_38.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc35_38.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc35_38.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc35_38.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc35_38.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- converting_constructor.carbon = $converting_constructor
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Meters.elem: type = unbound_element_type %Meters, %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %Num: type = class_type @Num [concrete]
// CHECK:STDOUT:   %Other.1a4: type = class_type @Other [concrete]
// CHECK:STDOUT:   %ptr.394: type = ptr_type %Other.1a4 [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete]
// CHECK:STDOUT:   %const.86a: type = const_type %Num [concrete]
// CHECK:STDOUT:   %ptr.6db: type = ptr_type %const.86a [concrete]
// CHECK:STDOUT:   %ptr.fc5: type = ptr_type %Meters [concrete]
// CHECK:STDOUT:   %operator_Plus__carbon_thunk.type: type = fn_type @operator_Plus__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Plus__carbon_thunk: %operator_Plus__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.1ef: type = ptr_type %Num [concrete]
// CHECK:STDOUT:   %Num__carbon_thunk.type: type = fn_type @Num__carbon_thunk [concrete]
// CHECK:STDOUT:   %Num__carbon_thunk: %Num__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc37_21.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc37_21.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d89: %SubobjectDestroy.type = facet_value %Meters, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.261: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.859: %Destroy.type = facet_value %Meters, (%DestroyImpl.impl_witness.261, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %Num.Op.type: type = fn_type @Num.Op [concrete]
// CHECK:STDOUT:   %Num.Op: %Num.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5760f4.1: <witness> = custom_witness (%Num.Op), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.cac: %SubobjectDestroy.type = facet_value %Num, (%custom_witness.5760f4.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d0c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.cac) [concrete]
// CHECK:STDOUT:   %Destroy.facet.6d4: %Destroy.type = facet_value %Num, (%DestroyImpl.impl_witness.d0c, %custom_witness.5760f4.1) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_Plus__carbon_thunk.decl: %operator_Plus__carbon_thunk.type = fn_decl @operator_Plus__carbon_thunk [concrete = constants.%operator_Plus__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Num__carbon_thunk.decl: %Num__carbon_thunk.type = fn_decl @Num__carbon_thunk [concrete = constants.%Num__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %a.ref: %Meters = name_ref a, %a
// CHECK:STDOUT:   %o.ref: %Other.1a4 = name_ref o, %o
// CHECK:STDOUT:   %.loc37_21.1: ref %Meters = temporary_storage
// CHECK:STDOUT:   %.loc37_23.1: ref %Num = temporary_storage
// CHECK:STDOUT:   %.loc37_23.2: ref %Other.1a4 = value_as_ref %o.ref
// CHECK:STDOUT:   %addr.loc37_23.1: %ptr.394 = addr_of %.loc37_23.2
// CHECK:STDOUT:   %addr.loc37_23.2: %ptr.1ef = addr_of %.loc37_23.1
// CHECK:STDOUT:   %Num__carbon_thunk.call: init %empty_tuple.type = call imports.%Num__carbon_thunk.decl(%addr.loc37_23.1, %addr.loc37_23.2)
// CHECK:STDOUT:   %.loc37_23.3: init %Num to %.loc37_23.1 = mark_in_place_init %Num__carbon_thunk.call
// CHECK:STDOUT:   %.loc37_23.4: init %Num = converted %o.ref, %.loc37_23.3
// CHECK:STDOUT:   %.loc37_23.5: ref %Num = temporary %.loc37_23.1, %.loc37_23.4
// CHECK:STDOUT:   %.loc37_23.6: %Num = acquire_value %.loc37_23.5
// CHECK:STDOUT:   %.loc37_23.7: ref %Num = value_as_ref %.loc37_23.6
// CHECK:STDOUT:   %addr.loc37_21.1: %ptr.1ef = addr_of %.loc37_23.7
// CHECK:STDOUT:   %.loc37_21.2: %ptr.6db = as_compatible %addr.loc37_21.1
// CHECK:STDOUT:   %.loc37_21.3: %ptr.6db = converted %addr.loc37_21.1, %.loc37_21.2
// CHECK:STDOUT:   %addr.loc37_21.2: %ptr.fc5 = addr_of %.loc37_21.1
// CHECK:STDOUT:   %operator_Plus__carbon_thunk.call: init %empty_tuple.type = call imports.%operator_Plus__carbon_thunk.decl(%a.ref, %.loc37_21.3, %addr.loc37_21.2)
// CHECK:STDOUT:   %.loc37_21.4: init %Meters to %.loc37_21.1 = mark_in_place_init %operator_Plus__carbon_thunk.call
// CHECK:STDOUT:   %.loc37_21.5: ref %Meters = temporary %.loc37_21.1, %.loc37_21.4
// CHECK:STDOUT:   %.loc37_21.6: %Meters = acquire_value %.loc37_21.5
// CHECK:STDOUT:   %Meters.ref.loc37: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %p: %Meters = wrapper_binding p, %.loc37_21.6
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc37_21.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc37_21.7: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc37_21.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc37_21.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc37_21.8: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc37_21.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc37_21: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc37_21.5)
// CHECK:STDOUT:   %Destroy.facet.loc37_23.1: %Destroy.type = facet_value constants.%Num, (constants.%DestroyImpl.impl_witness.d0c, constants.%custom_witness.5760f4.1) [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %.loc37_23.8: %Destroy.type = converted constants.%Num, %Destroy.facet.loc37_23.1 [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %Destroy.facet.loc37_23.2: %Destroy.type = facet_value constants.%Num, (constants.%DestroyImpl.impl_witness.d0c, constants.%custom_witness.5760f4.1) [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %.loc37_23.9: %Destroy.type = converted constants.%Num, %Destroy.facet.loc37_23.2 [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc37_23: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc37_23.5)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc37_21.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc37_21.2(%self.param: ref %struct_type.value) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc37_21.1: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc37_21.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc37_21.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc37_21.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc37_21.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc37_21.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc37_21.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc37_21.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc37_21.3(%self.param: ref %Meters) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %value.ref: %Meters.elem = name_ref value, @Meters.%field_decl [concrete = @Meters.%field_decl]
// CHECK:STDOUT:   %.loc37_21.1: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc37_21.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc37_21.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc37_21.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc37_21.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc37_21.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc37_21.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc37_21.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- export_beats_template_by_conversion.carbon = $export_beats_template_by_conversion
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Meters.elem: type = unbound_element_type %Meters, %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %Num: type = class_type @Num [concrete]
// CHECK:STDOUT:   %Other.1a4: type = class_type @Other [concrete]
// CHECK:STDOUT:   %ptr.394: type = ptr_type %Other.1a4 [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete]
// CHECK:STDOUT:   %const.86a: type = const_type %Num [concrete]
// CHECK:STDOUT:   %ptr.6db: type = ptr_type %const.86a [concrete]
// CHECK:STDOUT:   %ptr.fc5: type = ptr_type %Meters [concrete]
// CHECK:STDOUT:   %operator_Plus__carbon_thunk.type: type = fn_type @operator_Plus__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Plus__carbon_thunk: %operator_Plus__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.1ef: type = ptr_type %Num [concrete]
// CHECK:STDOUT:   %Num__carbon_thunk.type: type = fn_type @Num__carbon_thunk [concrete]
// CHECK:STDOUT:   %Num__carbon_thunk: %Num__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc39_21.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc39_21.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d89: %SubobjectDestroy.type = facet_value %Meters, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.261: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.859: %Destroy.type = facet_value %Meters, (%DestroyImpl.impl_witness.261, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %Num.Op.type: type = fn_type @Num.Op [concrete]
// CHECK:STDOUT:   %Num.Op: %Num.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5760f4.1: <witness> = custom_witness (%Num.Op), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.cac: %SubobjectDestroy.type = facet_value %Num, (%custom_witness.5760f4.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d0c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.cac) [concrete]
// CHECK:STDOUT:   %Destroy.facet.6d4: %Destroy.type = facet_value %Num, (%DestroyImpl.impl_witness.d0c, %custom_witness.5760f4.1) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_Plus__carbon_thunk.decl: %operator_Plus__carbon_thunk.type = fn_decl @operator_Plus__carbon_thunk [concrete = constants.%operator_Plus__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Num__carbon_thunk.decl: %Num__carbon_thunk.type = fn_decl @Num__carbon_thunk [concrete = constants.%Num__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %a.ref: %Meters = name_ref a, %a
// CHECK:STDOUT:   %o.ref: %Other.1a4 = name_ref o, %o
// CHECK:STDOUT:   %.loc39_21.1: ref %Meters = temporary_storage
// CHECK:STDOUT:   %.loc39_23.1: ref %Num = temporary_storage
// CHECK:STDOUT:   %.loc39_23.2: ref %Other.1a4 = value_as_ref %o.ref
// CHECK:STDOUT:   %addr.loc39_23.1: %ptr.394 = addr_of %.loc39_23.2
// CHECK:STDOUT:   %addr.loc39_23.2: %ptr.1ef = addr_of %.loc39_23.1
// CHECK:STDOUT:   %Num__carbon_thunk.call: init %empty_tuple.type = call imports.%Num__carbon_thunk.decl(%addr.loc39_23.1, %addr.loc39_23.2)
// CHECK:STDOUT:   %.loc39_23.3: init %Num to %.loc39_23.1 = mark_in_place_init %Num__carbon_thunk.call
// CHECK:STDOUT:   %.loc39_23.4: init %Num = converted %o.ref, %.loc39_23.3
// CHECK:STDOUT:   %.loc39_23.5: ref %Num = temporary %.loc39_23.1, %.loc39_23.4
// CHECK:STDOUT:   %.loc39_23.6: %Num = acquire_value %.loc39_23.5
// CHECK:STDOUT:   %.loc39_23.7: ref %Num = value_as_ref %.loc39_23.6
// CHECK:STDOUT:   %addr.loc39_21.1: %ptr.1ef = addr_of %.loc39_23.7
// CHECK:STDOUT:   %.loc39_21.2: %ptr.6db = as_compatible %addr.loc39_21.1
// CHECK:STDOUT:   %.loc39_21.3: %ptr.6db = converted %addr.loc39_21.1, %.loc39_21.2
// CHECK:STDOUT:   %addr.loc39_21.2: %ptr.fc5 = addr_of %.loc39_21.1
// CHECK:STDOUT:   %operator_Plus__carbon_thunk.call: init %empty_tuple.type = call imports.%operator_Plus__carbon_thunk.decl(%a.ref, %.loc39_21.3, %addr.loc39_21.2)
// CHECK:STDOUT:   %.loc39_21.4: init %Meters to %.loc39_21.1 = mark_in_place_init %operator_Plus__carbon_thunk.call
// CHECK:STDOUT:   %.loc39_21.5: ref %Meters = temporary %.loc39_21.1, %.loc39_21.4
// CHECK:STDOUT:   %.loc39_21.6: %Meters = acquire_value %.loc39_21.5
// CHECK:STDOUT:   %Meters.ref.loc39: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %p: %Meters = wrapper_binding p, %.loc39_21.6
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc39_21.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc39_21.7: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc39_21.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc39_21.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc39_21.8: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc39_21.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc39_21: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc39_21.5)
// CHECK:STDOUT:   %Destroy.facet.loc39_23.1: %Destroy.type = facet_value constants.%Num, (constants.%DestroyImpl.impl_witness.d0c, constants.%custom_witness.5760f4.1) [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %.loc39_23.8: %Destroy.type = converted constants.%Num, %Destroy.facet.loc39_23.1 [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %Destroy.facet.loc39_23.2: %Destroy.type = facet_value constants.%Num, (constants.%DestroyImpl.impl_witness.d0c, constants.%custom_witness.5760f4.1) [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %.loc39_23.9: %Destroy.type = converted constants.%Num, %Destroy.facet.loc39_23.2 [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc39_23: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc39_23.5)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc39_21.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc39_21.2(%self.param: ref %struct_type.value) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc39_21.1: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc39_21.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc39_21.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc39_21.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc39_21.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc39_21.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc39_21.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc39_21.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc39_21.3(%self.param: ref %Meters) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %value.ref: %Meters.elem = name_ref value, @Meters.%field_decl [concrete = @Meters.%field_decl]
// CHECK:STDOUT:   %.loc39_21.1: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc39_21.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc39_21.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc39_21.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc39_21.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc39_21.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc39_21.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc39_21.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- derived_class_operand.carbon = $derived_class_operand
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %Feet: type = class_type @Feet [concrete]
// CHECK:STDOUT:   %Num: type = class_type @Num [concrete]
// CHECK:STDOUT:   %ptr.1ef: type = ptr_type %Num [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_12.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d89: %SubobjectDestroy.type = facet_value %Meters, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.261: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.859: %Destroy.type = facet_value %Meters, (%DestroyImpl.impl_witness.261, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %const.86a: type = const_type %Num [concrete]
// CHECK:STDOUT:   %ptr.6db: type = ptr_type %const.86a [concrete]
// CHECK:STDOUT:   %ptr.fc5: type = ptr_type %Meters [concrete]
// CHECK:STDOUT:   %operator_Plus__carbon_thunk.type: type = fn_type @operator_Plus__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Plus__carbon_thunk: %operator_Plus__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %operator_Plus__carbon_thunk.decl: %operator_Plus__carbon_thunk.type = fn_decl @operator_Plus__carbon_thunk [concrete = constants.%operator_Plus__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %f.ref: %Feet = name_ref f, %f
// CHECK:STDOUT:   %n.ref: %Num = name_ref n, %n
// CHECK:STDOUT:   %.loc30_21.1: ref %Meters = temporary_storage
// CHECK:STDOUT:   %.loc30_19.1: ref %Meters = class_element_access %f.ref, element0
// CHECK:STDOUT:   %.loc30_19.2: ref %Meters = converted %f.ref, %.loc30_19.1
// CHECK:STDOUT:   %.loc30_19.3: %Meters = acquire_value %.loc30_19.2
// CHECK:STDOUT:   %.loc30_23: ref %Num = value_as_ref %n.ref
// CHECK:STDOUT:   %addr.loc30_21.1: %ptr.1ef = addr_of %.loc30_23
// CHECK:STDOUT:   %.loc30_21.2: %ptr.6db = as_compatible %addr.loc30_21.1
// CHECK:STDOUT:   %.loc30_21.3: %ptr.6db = converted %addr.loc30_21.1, %.loc30_21.2
// CHECK:STDOUT:   %addr.loc30_21.2: %ptr.fc5 = addr_of %.loc30_21.1
// CHECK:STDOUT:   %operator_Plus__carbon_thunk.call: init %empty_tuple.type = call imports.%operator_Plus__carbon_thunk.decl(%.loc30_19.3, %.loc30_21.3, %addr.loc30_21.2)
// CHECK:STDOUT:   %.loc30_21.4: init %Meters to %.loc30_21.1 = mark_in_place_init %operator_Plus__carbon_thunk.call
// CHECK:STDOUT:   %.loc30_21.5: ref %Meters = temporary %.loc30_21.1, %.loc30_21.4
// CHECK:STDOUT:   %.loc30_21.6: %Meters = acquire_value %.loc30_21.5
// CHECK:STDOUT:   %Meters.ref: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %p: %Meters = wrapper_binding p, %.loc30_21.6
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc30_21.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc30_21.7: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc30_21.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc30_21.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc30_21.8: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc30_21.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc30: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc30_21.5)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_const_operand.carbon = $fail_const_operand
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %Num: type = class_type @Num [concrete]
// CHECK:STDOUT:   %const.86a: type = const_type %Num [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: %Meters, %x.param: %const.86a) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Meters = name_ref a, %a
// CHECK:STDOUT:   %x.ref: %const.86a = name_ref x, %x
// CHECK:STDOUT:   %Meters.ref.loc34: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %p: %Meters = wrapper_binding p, <error> [concrete = <error>]
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_impl_lookup_through_export.carbon = $generic_impl_lookup_through_export
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %Feet: type = class_type @Feet [concrete]
// CHECK:STDOUT:   %Num: type = class_type @Num [concrete]
// CHECK:STDOUT:   %AddWith.type.841: type = facet_type <@AddWith, @AddWith(%Num)> [concrete]
// CHECK:STDOUT:   %.Self.eb4: %AddWith.type.841 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Other.1a4: type = class_type @Other [concrete]
// CHECK:STDOUT:   %AddWith.type.00d: type = facet_type <@AddWith, @AddWith(%Other.1a4)> [concrete]
// CHECK:STDOUT:   %.Self.cdb: %AddWith.type.00d = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %AddWith.lookup_impl_witness.993: <witness> = lookup_impl_witness %.Self.cdb, @AddWith, @AddWith(%Other.1a4) [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.c97: type = impl_witness_access %AddWith.lookup_impl_witness.993, element0 [symbolic_self]
// CHECK:STDOUT:   %AddWith_where.type.065: type = facet_type <@AddWith, @AddWith(%Other.1a4) where %impl.elem0.c97 = %Meters> [concrete]
// CHECK:STDOUT:   %AddOther.type: type = fn_type @AddOther [concrete]
// CHECK:STDOUT:   %AddOther: %AddOther.type = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.lookup_impl_witness.08d: <witness> = lookup_impl_witness %.Self.eb4, @AddWith, @AddWith(%Num) [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.f48: type = impl_witness_access %AddWith.lookup_impl_witness.08d, element0 [symbolic_self]
// CHECK:STDOUT:   %AddWith_where.type.01e: type = facet_type <@AddWith, @AddWith(%Num) where %impl.elem0.f48 = %Meters> [concrete]
// CHECK:STDOUT:   %AddNum.type: type = fn_type @AddNum [concrete]
// CHECK:STDOUT:   %AddNum: %AddNum.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete]
// CHECK:STDOUT:   %MakeOther.cpp_overload_set.type: type = cpp_overload_set_type @MakeOther.cpp_overload_set [concrete]
// CHECK:STDOUT:   %MakeOther.cpp_overload_set.value: %MakeOther.cpp_overload_set.type = cpp_overload_set_value @MakeOther.cpp_overload_set [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %ptr.394: type = ptr_type %Other.1a4 [concrete]
// CHECK:STDOUT:   %MakeOther__carbon_thunk.type: type = fn_type @MakeOther__carbon_thunk [concrete]
// CHECK:STDOUT:   %MakeOther__carbon_thunk: %MakeOther__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8a6: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.a55: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %Meters.Op.type.66daca.1: type = fn_type @Meters.Op.1 [concrete]
// CHECK:STDOUT:   %Meters.Op.980f8e.1: %Meters.Op.type.66daca.1 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.1ef: type = ptr_type %Num [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %Num.Op.type: type = fn_type @Num.Op [concrete]
// CHECK:STDOUT:   %Num.Op: %Num.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5760f4.1: <witness> = custom_witness (%Num.Op), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.cac: %SubobjectDestroy.type = facet_value %Num, (%custom_witness.5760f4.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d0c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.cac) [concrete]
// CHECK:STDOUT:   %Destroy.facet.6d4: %Destroy.type = facet_value %Num, (%DestroyImpl.impl_witness.d0c, %custom_witness.5760f4.1) [concrete]
// CHECK:STDOUT:   %custom_witness.342: <witness> = custom_witness (%Meters, %Meters.Op.980f8e.1), @AddWith, @AddWith(%Other.1a4) [concrete]
// CHECK:STDOUT:   %facet_value.651: %AddWith_where.type.065 = facet_value %Meters, (%custom_witness.342) [concrete]
// CHECK:STDOUT:   %AddOther.specific_fn: <specific function> = specific_function %AddOther, @AddOther(%facet_value.651) [concrete]
// CHECK:STDOUT:   %q.patt: %pattern_type.8b4 = value_binding_pattern q [concrete]
// CHECK:STDOUT:   %MakeNum.cpp_overload_set.type: type = cpp_overload_set_type @MakeNum.cpp_overload_set [concrete]
// CHECK:STDOUT:   %MakeNum.cpp_overload_set.value: %MakeNum.cpp_overload_set.type = cpp_overload_set_value @MakeNum.cpp_overload_set [concrete]
// CHECK:STDOUT:   %int_5.64b: Core.IntLiteral = int_value 5 [concrete]
// CHECK:STDOUT:   %MakeNum__carbon_thunk.type: type = fn_type @MakeNum__carbon_thunk [concrete]
// CHECK:STDOUT:   %MakeNum__carbon_thunk: %MakeNum__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f65: <bound method> = bound_method %int_5.64b, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.ab2: <bound method> = bound_method %int_5.64b, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_5.708: %i32 = int_value 5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_12.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d89: %SubobjectDestroy.type = facet_value %Meters, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.261: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.859: %Destroy.type = facet_value %Meters, (%DestroyImpl.impl_witness.261, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %Meters.Op.type.66daca.2: type = fn_type @Meters.Op.2 [concrete]
// CHECK:STDOUT:   %Meters.Op.980f8e.2: %Meters.Op.type.66daca.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.11e: <witness> = custom_witness (%Meters, %Meters.Op.980f8e.2), @AddWith, @AddWith(%Num) [concrete]
// CHECK:STDOUT:   %facet_value.b9c: %AddWith_where.type.01e = facet_value %Feet, (%custom_witness.11e) [concrete]
// CHECK:STDOUT:   %AddNum.specific_fn: <specific function> = specific_function %AddNum, @AddNum(%facet_value.b9c) [concrete]
// CHECK:STDOUT:   %Other.Op.type: type = fn_type @Other.Op [concrete]
// CHECK:STDOUT:   %Other.Op: %Other.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5760f4.2: <witness> = custom_witness (%Other.Op), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6a3: %SubobjectDestroy.type = facet_value %Other.1a4, (%custom_witness.5760f4.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.578: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6a3) [concrete]
// CHECK:STDOUT:   %Destroy.facet.b6e: %Destroy.type = facet_value %Other.1a4, (%DestroyImpl.impl_witness.578, %custom_witness.5760f4.2) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Num = %Num.decl
// CHECK:STDOUT:     .Other = %Other.decl
// CHECK:STDOUT:     .MakeOther = %MakeOther.cpp_overload_set.value
// CHECK:STDOUT:     .MakeNum = %MakeNum.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Num.decl: type = class_decl @Num [concrete = constants.%Num] {} {}
// CHECK:STDOUT:   %Other.decl: type = class_decl @Other [concrete = constants.%Other.1a4] {} {}
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %MakeOther.cpp_overload_set.value: %MakeOther.cpp_overload_set.type = cpp_overload_set_value @MakeOther.cpp_overload_set [concrete = constants.%MakeOther.cpp_overload_set.value]
// CHECK:STDOUT:   %MakeOther__carbon_thunk.decl: %MakeOther__carbon_thunk.type = fn_decl @MakeOther__carbon_thunk [concrete = constants.%MakeOther__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %MakeNum.cpp_overload_set.value: %MakeNum.cpp_overload_set.type = cpp_overload_set_value @MakeNum.cpp_overload_set [concrete = constants.%MakeNum.cpp_overload_set.value]
// CHECK:STDOUT:   %MakeNum__carbon_thunk.decl: %MakeNum__carbon_thunk.type = fn_decl @MakeNum__carbon_thunk [concrete = constants.%MakeNum__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AddOther.ref: %AddOther.type = name_ref AddOther, file.%AddOther.decl [concrete = constants.%AddOther]
// CHECK:STDOUT:   %a.ref: %Meters = name_ref a, %a
// CHECK:STDOUT:   %Cpp.ref.loc45: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %MakeOther.ref: %MakeOther.cpp_overload_set.type = name_ref MakeOther, imports.%MakeOther.cpp_overload_set.value [concrete = constants.%MakeOther.cpp_overload_set.value]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc45_46.1: ref %Other.1a4 = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc45: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc45_45.1: <bound method> = bound_method %int_2, %impl.elem0.loc45 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8a6]
// CHECK:STDOUT:   %specific_fn.loc45: <specific function> = specific_function %impl.elem0.loc45, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc45_45.2: <bound method> = bound_method %int_2, %specific_fn.loc45 [concrete = constants.%bound_method.a55]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc45: init %i32 = call %bound_method.loc45_45.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc45_45.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc45 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc45_45.2: %i32 = converted %int_2, %.loc45_45.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %addr.loc45: %ptr.394 = addr_of %.loc45_46.1
// CHECK:STDOUT:   %MakeOther__carbon_thunk.call: init %empty_tuple.type = call imports.%MakeOther__carbon_thunk.decl(%.loc45_45.2, %addr.loc45)
// CHECK:STDOUT:   %.loc45_46.2: init %Other.1a4 to %.loc45_46.1 = mark_in_place_init %MakeOther__carbon_thunk.call
// CHECK:STDOUT:   %impl_witness_assoc_constant.loc45: type = impl_witness_assoc_constant file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %facet_value.loc45_47.1: %AddWith_where.type.065 = facet_value constants.%Meters, (constants.%custom_witness.342) [concrete = constants.%facet_value.651]
// CHECK:STDOUT:   %.loc45_47.1: %AddWith_where.type.065 = converted constants.%Meters, %facet_value.loc45_47.1 [concrete = constants.%facet_value.651]
// CHECK:STDOUT:   %facet_value.loc45_47.2: %AddWith_where.type.065 = facet_value constants.%Meters, (constants.%custom_witness.342) [concrete = constants.%facet_value.651]
// CHECK:STDOUT:   %.loc45_47.2: %AddWith_where.type.065 = converted constants.%Meters, %facet_value.loc45_47.2 [concrete = constants.%facet_value.651]
// CHECK:STDOUT:   %AddOther.specific_fn: <specific function> = specific_function %AddOther.ref, @AddOther(constants.%facet_value.651) [concrete = constants.%AddOther.specific_fn]
// CHECK:STDOUT:   %.loc45_47.3: ref %Meters = temporary_storage
// CHECK:STDOUT:   %.loc45_46.3: ref %Other.1a4 = temporary %.loc45_46.1, %.loc45_46.2
// CHECK:STDOUT:   %.loc45_46.4: %Other.1a4 = acquire_value %.loc45_46.3
// CHECK:STDOUT:   %AddOther.call: init %Meters to %.loc45_47.3 = call %AddOther.specific_fn(%a.ref, %.loc45_46.4)
// CHECK:STDOUT:   %.loc45_47.4: ref %Meters = temporary %.loc45_47.3, %AddOther.call
// CHECK:STDOUT:   %.loc45_47.5: %Meters = acquire_value %.loc45_47.4
// CHECK:STDOUT:   %Meters.ref.loc45: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %p: %Meters = wrapper_binding p, %.loc45_47.5
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %AddNum.ref: %AddNum.type = name_ref AddNum, file.%AddNum.decl [concrete = constants.%AddNum]
// CHECK:STDOUT:   %f.ref: %Feet = name_ref f, %f
// CHECK:STDOUT:   %Cpp.ref.loc46: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %MakeNum.ref: %MakeNum.cpp_overload_set.type = name_ref MakeNum, imports.%MakeNum.cpp_overload_set.value [concrete = constants.%MakeNum.cpp_overload_set.value]
// CHECK:STDOUT:   %int_5: Core.IntLiteral = int_value 5 [concrete = constants.%int_5.64b]
// CHECK:STDOUT:   %.loc46_42.1: ref %Num = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc46: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc46_41.1: <bound method> = bound_method %int_5, %impl.elem0.loc46 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f65]
// CHECK:STDOUT:   %specific_fn.loc46: <specific function> = specific_function %impl.elem0.loc46, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc46_41.2: <bound method> = bound_method %int_5, %specific_fn.loc46 [concrete = constants.%bound_method.ab2]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc46: init %i32 = call %bound_method.loc46_41.2(%int_5) [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc46_41.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc46 [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc46_41.2: %i32 = converted %int_5, %.loc46_41.1 [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %addr.loc46: %ptr.1ef = addr_of %.loc46_42.1
// CHECK:STDOUT:   %MakeNum__carbon_thunk.call: init %empty_tuple.type = call imports.%MakeNum__carbon_thunk.decl(%.loc46_41.2, %addr.loc46)
// CHECK:STDOUT:   %.loc46_42.2: init %Num to %.loc46_42.1 = mark_in_place_init %MakeNum__carbon_thunk.call
// CHECK:STDOUT:   %impl_witness_assoc_constant.loc46: type = impl_witness_assoc_constant file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %facet_value.loc46_43.1: %AddWith_where.type.01e = facet_value constants.%Feet, (constants.%custom_witness.11e) [concrete = constants.%facet_value.b9c]
// CHECK:STDOUT:   %.loc46_43.1: %AddWith_where.type.01e = converted constants.%Feet, %facet_value.loc46_43.1 [concrete = constants.%facet_value.b9c]
// CHECK:STDOUT:   %facet_value.loc46_43.2: %AddWith_where.type.01e = facet_value constants.%Feet, (constants.%custom_witness.11e) [concrete = constants.%facet_value.b9c]
// CHECK:STDOUT:   %.loc46_43.2: %AddWith_where.type.01e = converted constants.%Feet, %facet_value.loc46_43.2 [concrete = constants.%facet_value.b9c]
// CHECK:STDOUT:   %AddNum.specific_fn: <specific function> = specific_function %AddNum.ref, @AddNum(constants.%facet_value.b9c) [concrete = constants.%AddNum.specific_fn]
// CHECK:STDOUT:   %.loc46_43.3: ref %Meters = temporary_storage
// CHECK:STDOUT:   %.loc46_42.3: ref %Num = temporary %.loc46_42.1, %.loc46_42.2
// CHECK:STDOUT:   %.loc46_42.4: %Num = acquire_value %.loc46_42.3
// CHECK:STDOUT:   %AddNum.call: init %Meters to %.loc46_43.3 = call %AddNum.specific_fn(%f.ref, %.loc46_42.4)
// CHECK:STDOUT:   %.loc46_43.4: ref %Meters = temporary %.loc46_43.3, %AddNum.call
// CHECK:STDOUT:   %.loc46_43.5: %Meters = acquire_value %.loc46_43.4
// CHECK:STDOUT:   %Meters.ref.loc46: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %q: %Meters = wrapper_binding q, %.loc46_43.5
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %q.patt: %pattern_type.8b4 = value_binding_pattern q [concrete = constants.%q.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc46_43.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc46_43.6: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc46_43.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc46_43.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc46_43.7: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc46_43.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc46_43: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc46_43.4)
// CHECK:STDOUT:   %Destroy.facet.loc46_42.1: %Destroy.type = facet_value constants.%Num, (constants.%DestroyImpl.impl_witness.d0c, constants.%custom_witness.5760f4.1) [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %.loc46_42.5: %Destroy.type = converted constants.%Num, %Destroy.facet.loc46_42.1 [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %Destroy.facet.loc46_42.2: %Destroy.type = facet_value constants.%Num, (constants.%DestroyImpl.impl_witness.d0c, constants.%custom_witness.5760f4.1) [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %.loc46_42.6: %Destroy.type = converted constants.%Num, %Destroy.facet.loc46_42.2 [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc46_42: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc46_42.3)
// CHECK:STDOUT:   %Destroy.facet.loc45_47.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc45_47.6: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc45_47.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc45_47.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc45_47.7: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc45_47.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_47: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc45_47.4)
// CHECK:STDOUT:   %Destroy.facet.loc45_46.1: %Destroy.type = facet_value constants.%Other.1a4, (constants.%DestroyImpl.impl_witness.578, constants.%custom_witness.5760f4.2) [concrete = constants.%Destroy.facet.b6e]
// CHECK:STDOUT:   %.loc45_46.5: %Destroy.type = converted constants.%Other.1a4, %Destroy.facet.loc45_46.1 [concrete = constants.%Destroy.facet.b6e]
// CHECK:STDOUT:   %Destroy.facet.loc45_46.2: %Destroy.type = facet_value constants.%Other.1a4, (constants.%DestroyImpl.impl_witness.578, constants.%custom_witness.5760f4.2) [concrete = constants.%Destroy.facet.b6e]
// CHECK:STDOUT:   %.loc45_46.6: %Destroy.type = converted constants.%Other.1a4, %Destroy.facet.loc45_46.2 [concrete = constants.%Destroy.facet.b6e]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_46: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc45_46.3)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_const_left_operand.carbon = $fail_const_left_operand
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %Num: type = class_type @Num [concrete]
// CHECK:STDOUT:   %const.af0: type = const_type %Meters [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: %const.af0, %n.param: %Num) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %const.af0 = name_ref a, %a
// CHECK:STDOUT:   %n.ref: %Num = name_ref n, %n
// CHECK:STDOUT:   %Meters.ref.loc34: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %p: %Meters = wrapper_binding p, <error> [concrete = <error>]
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- const_and_non_const_impls.carbon = $const_and_non_const_impls
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %Meters.elem: type = unbound_element_type %Meters, %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %Num: type = class_type @Num [concrete]
// CHECK:STDOUT:   %AddWith.type.841: type = facet_type <@AddWith, @AddWith(%Num)> [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.57b: <witness> = impl_witness @Meters.as.AddWith.impl.ee5.%AddWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %Meters.as.AddWith.impl.Op.type.66daca.1: type = fn_type @Meters.as.AddWith.impl.Op.loc16 [concrete]
// CHECK:STDOUT:   %Meters.as.AddWith.impl.Op.980f8e.1: %Meters.as.AddWith.impl.Op.type.66daca.1 = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.facet.a39: %AddWith.type.841 = facet_value %Meters, (%AddWith.impl_witness.57b) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.887: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%Num, %AddWith.facet.a39) [concrete]
// CHECK:STDOUT:   %const.86a: type = const_type %Num [concrete]
// CHECK:STDOUT:   %AddWith.type.199: type = facet_type <@AddWith, @AddWith(%const.86a)> [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.f97: <witness> = impl_witness @Meters.as.AddWith.impl.cc9.%AddWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %Meters.as.AddWith.impl.Op.type.66daca.2: type = fn_type @Meters.as.AddWith.impl.Op.loc20 [concrete]
// CHECK:STDOUT:   %Meters.as.AddWith.impl.Op.980f8e.2: %Meters.as.AddWith.impl.Op.type.66daca.2 = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.facet.40a: %AddWith.type.199 = facet_value %Meters, (%AddWith.impl_witness.f97) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.4ac: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%const.86a, %AddWith.facet.40a) [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete]
// CHECK:STDOUT:   %.3db: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.887, %AddWith.facet.a39 [concrete]
// CHECK:STDOUT:   %q.patt: %pattern_type.d94 = value_binding_pattern q [concrete]
// CHECK:STDOUT:   %.614: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.4ac, %AddWith.facet.40a [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc27_21.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc27_21.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d89: %SubobjectDestroy.type = facet_value %Meters, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.261: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.859: %Destroy.type = facet_value %Meters, (%DestroyImpl.impl_witness.261, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: %Meters, %n.param: %Num, %x.param: %const.86a) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref.loc27: %Meters = name_ref a, %a
// CHECK:STDOUT:   %n.ref: %Num = name_ref n, %n
// CHECK:STDOUT:   %impl.elem1.loc27: %.3db = impl_witness_access constants.%AddWith.impl_witness.57b, element1 [concrete = constants.%Meters.as.AddWith.impl.Op.980f8e.1]
// CHECK:STDOUT:   %bound_method.loc27: <bound method> = bound_method %a.ref.loc27, %impl.elem1.loc27
// CHECK:STDOUT:   %.loc27_21.1: ref %Meters = temporary_storage
// CHECK:STDOUT:   %Meters.as.AddWith.impl.Op.call.loc27: init %Meters to %.loc27_21.1 = call %bound_method.loc27(%a.ref.loc27, %n.ref)
// CHECK:STDOUT:   %.loc27_21.2: ref %Meters = temporary %.loc27_21.1, %Meters.as.AddWith.impl.Op.call.loc27
// CHECK:STDOUT:   %.loc27_21.3: %Meters = acquire_value %.loc27_21.2
// CHECK:STDOUT:   %Meters.ref.loc27: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %p: %Meters = wrapper_binding p, %.loc27_21.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %a.ref.loc28: %Meters = name_ref a, %a
// CHECK:STDOUT:   %x.ref: %const.86a = name_ref x, %x
// CHECK:STDOUT:   %impl.elem1.loc28: %.614 = impl_witness_access constants.%AddWith.impl_witness.f97, element1 [concrete = constants.%Meters.as.AddWith.impl.Op.980f8e.2]
// CHECK:STDOUT:   %bound_method.loc28: <bound method> = bound_method %a.ref.loc28, %impl.elem1.loc28
// CHECK:STDOUT:   %Meters.as.AddWith.impl.Op.call.loc28: init %i32 = call %bound_method.loc28(%a.ref.loc28, %x.ref)
// CHECK:STDOUT:   %.loc28_18.1: %i32 = value_of_initializer %Meters.as.AddWith.impl.Op.call.loc28
// CHECK:STDOUT:   %.loc28_18.2: %i32 = converted %Meters.as.AddWith.impl.Op.call.loc28, %.loc28_18.1
// CHECK:STDOUT:   %i32.loc28: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %q: %i32 = wrapper_binding q, %.loc28_18.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %q.patt: %pattern_type.d94 = value_binding_pattern q [concrete = constants.%q.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc27_21.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc27_21.4: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc27_21.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc27_21.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc27_21.5: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc27_21.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc27_21.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_21.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_21.2(%self.param: ref %struct_type.value) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc27_21.1: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc27_21.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc27_21.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc27_21.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc27_21.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc27_21.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc27_21.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc27_21.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_21.3(%self.param: ref %Meters) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %value.ref: %Meters.elem = name_ref value, @Meters.%field_decl [concrete = @Meters.%field_decl]
// CHECK:STDOUT:   %.loc27_21.1: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc27_21.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc27_21.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc27_21.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc27_21.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc27_21.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc27_21.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc27_21.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_const_impl_non_const_operand.carbon = $fail_const_impl_non_const_operand
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %Num: type = class_type @Num [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: %Meters, %n.param: %Num) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Meters = name_ref a, %a
// CHECK:STDOUT:   %n.ref: %Num = name_ref n, %n
// CHECK:STDOUT:   %Meters.ref.loc36: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %p: %Meters = wrapper_binding p, <error> [concrete = <error>]
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_impl_loses_to_converted_export.carbon = $generic_impl_loses_to_converted_export
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Meters.elem: type = unbound_element_type %Meters, %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %Num: type = class_type @Num [concrete]
// CHECK:STDOUT:   %Other.1a4: type = class_type @Other [concrete]
// CHECK:STDOUT:   %ptr.394: type = ptr_type %Other.1a4 [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete]
// CHECK:STDOUT:   %const.86a: type = const_type %Num [concrete]
// CHECK:STDOUT:   %ptr.6db: type = ptr_type %const.86a [concrete]
// CHECK:STDOUT:   %ptr.fc5: type = ptr_type %Meters [concrete]
// CHECK:STDOUT:   %operator_Plus__carbon_thunk.type: type = fn_type @operator_Plus__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Plus__carbon_thunk: %operator_Plus__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.1ef: type = ptr_type %Num [concrete]
// CHECK:STDOUT:   %Num__carbon_thunk.type: type = fn_type @Num__carbon_thunk [concrete]
// CHECK:STDOUT:   %Num__carbon_thunk: %Num__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc35_21.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc35_21.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d89: %SubobjectDestroy.type = facet_value %Meters, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.261: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.859: %Destroy.type = facet_value %Meters, (%DestroyImpl.impl_witness.261, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %Num.Op.type: type = fn_type @Num.Op [concrete]
// CHECK:STDOUT:   %Num.Op: %Num.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5760f4.1: <witness> = custom_witness (%Num.Op), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.cac: %SubobjectDestroy.type = facet_value %Num, (%custom_witness.5760f4.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d0c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.cac) [concrete]
// CHECK:STDOUT:   %Destroy.facet.6d4: %Destroy.type = facet_value %Num, (%DestroyImpl.impl_witness.d0c, %custom_witness.5760f4.1) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_Plus__carbon_thunk.decl: %operator_Plus__carbon_thunk.type = fn_decl @operator_Plus__carbon_thunk [concrete = constants.%operator_Plus__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Num__carbon_thunk.decl: %Num__carbon_thunk.type = fn_decl @Num__carbon_thunk [concrete = constants.%Num__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %a.ref: %Meters = name_ref a, %a
// CHECK:STDOUT:   %o.ref: %Other.1a4 = name_ref o, %o
// CHECK:STDOUT:   %.loc35_21.1: ref %Meters = temporary_storage
// CHECK:STDOUT:   %.loc35_23.1: ref %Num = temporary_storage
// CHECK:STDOUT:   %.loc35_23.2: ref %Other.1a4 = value_as_ref %o.ref
// CHECK:STDOUT:   %addr.loc35_23.1: %ptr.394 = addr_of %.loc35_23.2
// CHECK:STDOUT:   %addr.loc35_23.2: %ptr.1ef = addr_of %.loc35_23.1
// CHECK:STDOUT:   %Num__carbon_thunk.call: init %empty_tuple.type = call imports.%Num__carbon_thunk.decl(%addr.loc35_23.1, %addr.loc35_23.2)
// CHECK:STDOUT:   %.loc35_23.3: init %Num to %.loc35_23.1 = mark_in_place_init %Num__carbon_thunk.call
// CHECK:STDOUT:   %.loc35_23.4: init %Num = converted %o.ref, %.loc35_23.3
// CHECK:STDOUT:   %.loc35_23.5: ref %Num = temporary %.loc35_23.1, %.loc35_23.4
// CHECK:STDOUT:   %.loc35_23.6: %Num = acquire_value %.loc35_23.5
// CHECK:STDOUT:   %.loc35_23.7: ref %Num = value_as_ref %.loc35_23.6
// CHECK:STDOUT:   %addr.loc35_21.1: %ptr.1ef = addr_of %.loc35_23.7
// CHECK:STDOUT:   %.loc35_21.2: %ptr.6db = as_compatible %addr.loc35_21.1
// CHECK:STDOUT:   %.loc35_21.3: %ptr.6db = converted %addr.loc35_21.1, %.loc35_21.2
// CHECK:STDOUT:   %addr.loc35_21.2: %ptr.fc5 = addr_of %.loc35_21.1
// CHECK:STDOUT:   %operator_Plus__carbon_thunk.call: init %empty_tuple.type = call imports.%operator_Plus__carbon_thunk.decl(%a.ref, %.loc35_21.3, %addr.loc35_21.2)
// CHECK:STDOUT:   %.loc35_21.4: init %Meters to %.loc35_21.1 = mark_in_place_init %operator_Plus__carbon_thunk.call
// CHECK:STDOUT:   %.loc35_21.5: ref %Meters = temporary %.loc35_21.1, %.loc35_21.4
// CHECK:STDOUT:   %.loc35_21.6: %Meters = acquire_value %.loc35_21.5
// CHECK:STDOUT:   %Meters.ref.loc35: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %p: %Meters = wrapper_binding p, %.loc35_21.6
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc35_21.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc35_21.7: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc35_21.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc35_21.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc35_21.8: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc35_21.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc35_21: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc35_21.5)
// CHECK:STDOUT:   %Destroy.facet.loc35_23.1: %Destroy.type = facet_value constants.%Num, (constants.%DestroyImpl.impl_witness.d0c, constants.%custom_witness.5760f4.1) [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %.loc35_23.8: %Destroy.type = converted constants.%Num, %Destroy.facet.loc35_23.1 [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %Destroy.facet.loc35_23.2: %Destroy.type = facet_value constants.%Num, (constants.%DestroyImpl.impl_witness.d0c, constants.%custom_witness.5760f4.1) [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %.loc35_23.9: %Destroy.type = converted constants.%Num, %Destroy.facet.loc35_23.2 [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc35_23: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc35_23.5)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_21.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_21.2(%self.param: ref %struct_type.value) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc35_21.1: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc35_21.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc35_21.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc35_21.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc35_21.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc35_21.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc35_21.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc35_21.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_21.3(%self.param: ref %Meters) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %value.ref: %Meters.elem = name_ref value, @Meters.%field_decl [concrete = @Meters.%field_decl]
// CHECK:STDOUT:   %.loc35_21.1: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc35_21.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc35_21.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc35_21.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc35_21.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc35_21.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc35_21.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc35_21.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- late_impl_loses_to_converted_export.carbon = $late_impl_loses_to_converted_export
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %Num: type = class_type @Num [concrete]
// CHECK:STDOUT:   %Other.1a4: type = class_type @Other [concrete]
// CHECK:STDOUT:   %AddWith.type.00d: type = facet_type <@AddWith, @AddWith(%Other.1a4)> [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.394: type = ptr_type %Other.1a4 [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete]
// CHECK:STDOUT:   %const.86a: type = const_type %Num [concrete]
// CHECK:STDOUT:   %ptr.6db: type = ptr_type %const.86a [concrete]
// CHECK:STDOUT:   %ptr.fc5: type = ptr_type %Meters [concrete]
// CHECK:STDOUT:   %operator_Plus__carbon_thunk.type: type = fn_type @operator_Plus__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Plus__carbon_thunk: %operator_Plus__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.1ef: type = ptr_type %Num [concrete]
// CHECK:STDOUT:   %Num__carbon_thunk.type: type = fn_type @Num__carbon_thunk [concrete]
// CHECK:STDOUT:   %Num__carbon_thunk: %Num__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %q.patt: %pattern_type.8b4 = value_binding_pattern q [concrete]
// CHECK:STDOUT:   %Meters.Op.type: type = fn_type @Meters.Op [concrete]
// CHECK:STDOUT:   %Meters.Op: %Meters.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %Num.Op.type: type = fn_type @Num.Op [concrete]
// CHECK:STDOUT:   %Num.Op: %Num.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5760f4.1: <witness> = custom_witness (%Num.Op), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.cac: %SubobjectDestroy.type = facet_value %Num, (%custom_witness.5760f4.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d0c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.cac) [concrete]
// CHECK:STDOUT:   %Destroy.facet.6d4: %Destroy.type = facet_value %Num, (%DestroyImpl.impl_witness.d0c, %custom_witness.5760f4.1) [concrete]
// CHECK:STDOUT:   %custom_witness.342: <witness> = custom_witness (%Meters, %Meters.Op), @AddWith, @AddWith(%Other.1a4) [concrete]
// CHECK:STDOUT:   %AddWith.facet.608: %AddWith.type.00d = facet_value %Meters, (%custom_witness.342) [concrete]
// CHECK:STDOUT:   %G.specific_fn: <specific function> = specific_function %G, @G(%AddWith.facet.608) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc48_49.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d89: %SubobjectDestroy.type = facet_value %Meters, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.261: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.859: %Destroy.type = facet_value %Meters, (%DestroyImpl.impl_witness.261, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_Plus__carbon_thunk.decl: %operator_Plus__carbon_thunk.type = fn_decl @operator_Plus__carbon_thunk [concrete = constants.%operator_Plus__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Num__carbon_thunk.decl: %Num__carbon_thunk.type = fn_decl @Num__carbon_thunk [concrete = constants.%Num__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %a.ref.loc45: %Meters = name_ref a, %a
// CHECK:STDOUT:   %o.ref.loc45: %Other.1a4 = name_ref o, %o
// CHECK:STDOUT:   %.loc45_21.1: ref %Meters = temporary_storage
// CHECK:STDOUT:   %.loc45_23.1: ref %Num = temporary_storage
// CHECK:STDOUT:   %.loc45_23.2: ref %Other.1a4 = value_as_ref %o.ref.loc45
// CHECK:STDOUT:   %addr.loc45_23.1: %ptr.394 = addr_of %.loc45_23.2
// CHECK:STDOUT:   %addr.loc45_23.2: %ptr.1ef = addr_of %.loc45_23.1
// CHECK:STDOUT:   %Num__carbon_thunk.call: init %empty_tuple.type = call imports.%Num__carbon_thunk.decl(%addr.loc45_23.1, %addr.loc45_23.2)
// CHECK:STDOUT:   %.loc45_23.3: init %Num to %.loc45_23.1 = mark_in_place_init %Num__carbon_thunk.call
// CHECK:STDOUT:   %.loc45_23.4: init %Num = converted %o.ref.loc45, %.loc45_23.3
// CHECK:STDOUT:   %.loc45_23.5: ref %Num = temporary %.loc45_23.1, %.loc45_23.4
// CHECK:STDOUT:   %.loc45_23.6: %Num = acquire_value %.loc45_23.5
// CHECK:STDOUT:   %.loc45_23.7: ref %Num = value_as_ref %.loc45_23.6
// CHECK:STDOUT:   %addr.loc45_21.1: %ptr.1ef = addr_of %.loc45_23.7
// CHECK:STDOUT:   %.loc45_21.2: %ptr.6db = as_compatible %addr.loc45_21.1
// CHECK:STDOUT:   %.loc45_21.3: %ptr.6db = converted %addr.loc45_21.1, %.loc45_21.2
// CHECK:STDOUT:   %addr.loc45_21.2: %ptr.fc5 = addr_of %.loc45_21.1
// CHECK:STDOUT:   %operator_Plus__carbon_thunk.call: init %empty_tuple.type = call imports.%operator_Plus__carbon_thunk.decl(%a.ref.loc45, %.loc45_21.3, %addr.loc45_21.2)
// CHECK:STDOUT:   %.loc45_21.4: init %Meters to %.loc45_21.1 = mark_in_place_init %operator_Plus__carbon_thunk.call
// CHECK:STDOUT:   %.loc45_21.5: ref %Meters = temporary %.loc45_21.1, %.loc45_21.4
// CHECK:STDOUT:   %.loc45_21.6: %Meters = acquire_value %.loc45_21.5
// CHECK:STDOUT:   %Meters.ref.loc45: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %p: %Meters = wrapper_binding p, %.loc45_21.6
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.8b4 = value_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %G.ref: %G.type = name_ref G, file.%G.decl [concrete = constants.%G]
// CHECK:STDOUT:   %a.ref.loc46: %Meters = name_ref a, %a
// CHECK:STDOUT:   %o.ref.loc46: %Other.1a4 = name_ref o, %o
// CHECK:STDOUT:   %impl_witness_assoc_constant: type = impl_witness_assoc_constant file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AddWith.facet.loc46_25.1: %AddWith.type.00d = facet_value constants.%Meters, (constants.%custom_witness.342) [concrete = constants.%AddWith.facet.608]
// CHECK:STDOUT:   %.loc46_25.1: %AddWith.type.00d = converted constants.%Meters, %AddWith.facet.loc46_25.1 [concrete = constants.%AddWith.facet.608]
// CHECK:STDOUT:   %AddWith.facet.loc46_25.2: %AddWith.type.00d = facet_value constants.%Meters, (constants.%custom_witness.342) [concrete = constants.%AddWith.facet.608]
// CHECK:STDOUT:   %.loc46_25.2: %AddWith.type.00d = converted constants.%Meters, %AddWith.facet.loc46_25.2 [concrete = constants.%AddWith.facet.608]
// CHECK:STDOUT:   %G.specific_fn: <specific function> = specific_function %G.ref, @G(constants.%AddWith.facet.608) [concrete = constants.%G.specific_fn]
// CHECK:STDOUT:   %.loc46_25.3: ref %Meters = temporary_storage
// CHECK:STDOUT:   %G.call: init %Meters to %.loc46_25.3 = call %G.specific_fn(%a.ref.loc46, %o.ref.loc46)
// CHECK:STDOUT:   %.loc46_25.4: ref %Meters = temporary %.loc46_25.3, %G.call
// CHECK:STDOUT:   %.loc46_25.5: %Meters = acquire_value %.loc46_25.4
// CHECK:STDOUT:   %Meters.ref.loc46: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %q: %Meters = wrapper_binding q, %.loc46_25.5
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %q.patt: %pattern_type.8b4 = value_binding_pattern q [concrete = constants.%q.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc46_25.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc46_25.6: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc46_25.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc46_25.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc46_25.7: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc46_25.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc46: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc46_25.4)
// CHECK:STDOUT:   %Destroy.facet.loc45_21.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc45_21.7: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc45_21.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc45_21.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc45_21.8: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc45_21.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_21: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc45_21.5)
// CHECK:STDOUT:   %Destroy.facet.loc45_23.1: %Destroy.type = facet_value constants.%Num, (constants.%DestroyImpl.impl_witness.d0c, constants.%custom_witness.5760f4.1) [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %.loc45_23.8: %Destroy.type = converted constants.%Num, %Destroy.facet.loc45_23.1 [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %Destroy.facet.loc45_23.2: %Destroy.type = facet_value constants.%Num, (constants.%DestroyImpl.impl_witness.d0c, constants.%custom_witness.5760f4.1) [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   %.loc45_23.9: %Destroy.type = converted constants.%Num, %Destroy.facet.loc45_23.2 [concrete = constants.%Destroy.facet.6d4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_23: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc45_23.5)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
