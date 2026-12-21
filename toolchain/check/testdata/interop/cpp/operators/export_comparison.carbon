// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_comparison.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_comparison.carbon

// --- eq.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.EqWith(Meters) {
  fn Equal(self, other: Meters) -> bool { return self.value == other.value; }
  fn NotEqual(self, other: Meters) -> bool {
    return self.value != other.value;
  }
}

inline Cpp '''
inline bool SameInCpp(int a, int b) {
  return Carbon::Meters::Make(a) == Carbon::Meters::Make(b);
}
inline bool DifferentInCpp(int a, int b) {
  return Carbon::Meters::Make(a) != Carbon::Meters::Make(b);
}
''';

fn Check() -> bool {
  return Cpp.SameInCpp(1, 1) and Cpp.DifferentInCpp(1, 2);
}

// --- default_not_equal.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

//@dump-sem-ir-begin
impl Meters as Core.EqWith(Meters) {
  fn Equal(self, other: Meters) -> bool { return self.value == other.value; }
}
//@dump-sem-ir-end

inline Cpp '''
inline bool DifferentInCpp(int a, int b) {
  return Carbon::Meters::Make(a) != Carbon::Meters::Make(b);
}
''';

fn Check() -> bool {
  return Cpp.DifferentInCpp(1, 2);
}

// --- ordered.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.OrderedWith(Meters) {
  fn Less(self, other: Meters) -> bool { return self.value < other.value; }
  fn LessOrEquivalent(self, other: Meters) -> bool {
    return self.value <= other.value;
  }
  fn Greater(self, other: Meters) -> bool { return self.value > other.value; }
  fn GreaterOrEquivalent(self, other: Meters) -> bool {
    return self.value >= other.value;
  }
}

inline Cpp '''
inline int CountTrue(int a, int b) {
  Carbon::Meters x = Carbon::Meters::Make(a);
  Carbon::Meters y = Carbon::Meters::Make(b);
  return (x < y) + (x <= y) + (x > y) + (x >= y);
}
''';

fn Run() -> i32 {
  return Cpp.CountTrue(1, 2);
}

// --- carbon_after_cpp_use.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.EqWith(Meters) {
  fn Equal(self, other: Meters) -> bool { return self.value == other.value; }
}

inline Cpp '''
inline bool SameInCpp(int a, int b) {
  return Carbon::Meters::Make(a) == Carbon::Meters::Make(b);
}
''';

fn Check() -> bool {
  //@dump-sem-ir-begin
  let same: bool = Meters.Make(1) == Meters.Make(1);
  //@dump-sem-ir-end
  return same and Cpp.SameInCpp(1, 1);
}

// --- reversed_mixed.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.EqWith(i32) {
  fn Equal(self, other: i32) -> bool { return self.value == other; }
}

inline Cpp '''
inline bool BothWays(int a) {
  Carbon::Meters m = Carbon::Meters::Make(a);
  return m == a && a == m;
}
''';

fn Check() -> bool {
  return Cpp.BothWays(3);
}

// --- fail_no_ordered_impl.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.EqWith(Meters) {
  fn Equal(self, other: Meters) -> bool { return self.value == other.value; }
}

inline Cpp '''
inline bool LessInCpp() {
  // CHECK:STDERR:        ╭─┤ fail_no_ordered_impl.carbon:[[@LINE+9]]:34
  // CHECK:STDERR: ->     │   return Carbon::Meters::Make(1) < Carbon::Meters::Make(2);
  // CHECK:STDERR:        ·          ─────────────────────── ┳ ───────────────────────
  // CHECK:STDERR:        ·                                  ┗━━┫ error: invalid operands to binary
  // CHECK:STDERR:        ·                                     ┃        expression ('Carbon::Main::Meters'
  // CHECK:STDERR:        ·                                     ┃        and 'Carbon::Main::Meters')
  // CHECK:STDERR:        ·                                     ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Carbon::Meters::Make(1) < Carbon::Meters::Make(2);
}
''';


// --- fail_cpp_left_operand_reversed.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct X { int v; };
inline X MakeX(int v) { return {v}; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.EqWith(Cpp.X) {
  fn Equal(self, x: Cpp.X) -> bool { return self.value == x.v; }
  fn NotEqual(self, x: Cpp.X) -> bool { return self.value != x.v; }
}

inline Cpp '''
inline bool SameInCpp(int a) {
  return Carbon::Meters::Make(a) == MakeX(a);
}
''';

// The impl writes `NotEqual`, so `operator!=` is exported beside `operator==`,
// and C++20 does not use that `operator==` reversed or rewritten. C++ has no
// candidate for `x == m` or `x != m`.
fn Check() -> bool {
  let m: Meters = Meters.Make(1);
  let x: Cpp.X = Cpp.MakeX(1);
  // CHECK:STDERR:        ╭─┤ fail_cpp_left_operand_reversed.carbon:[[@LINE+21]]:31
  // CHECK:STDERR: ->     │   return Cpp.SameInCpp(1) and x == m and not (x != m);
  // CHECK:STDERR:        ·                               ┳━━━━━
  // CHECK:STDERR:        ·                               ┗━━┫ error: cannot access member of interface
  // CHECK:STDERR:        ·                                  ┃        `Core.EqWith(Meters)` in type `Cpp.X`
  // CHECK:STDERR:        ·                                  ┃        that does not implement that interface
  // CHECK:STDERR:        ·                                  ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_cpp_left_operand_reversed.carbon:[[@LINE+12]]:47
  // CHECK:STDERR: ->     │   return Cpp.SameInCpp(1) and x == m and not (x != m);
  // CHECK:STDERR:        ·                                               ┳━━━━━
  // CHECK:STDERR:        ·                                               ┗━━┫ error: cannot access member
  // CHECK:STDERR:        ·                                                  ┃        of interface
  // CHECK:STDERR:        ·                                                  ┃        `Core.EqWith(Meters)`
  // CHECK:STDERR:        ·                                                  ┃        in type `Cpp.X` that
  // CHECK:STDERR:        ·                                                  ┃        does not implement
  // CHECK:STDERR:        ·                                                  ┃        that interface
  // CHECK:STDERR:        ·                                                  ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Cpp.SameInCpp(1) and x == m and not (x != m);
}

// --- cpp_left_operand_cpp_operator.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct X { int v; };
inline X MakeX(int v) { return {v}; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.EqWith(Cpp.X) {
  fn Equal(self, x: Cpp.X) -> bool { return self.value == x.v; }
  fn NotEqual(self, x: Cpp.X) -> bool { return self.value != x.v; }
}

inline Cpp '''
inline bool operator==(const X& x, const Carbon::Meters& m) {
  return x.v == m.value;
}
inline bool SameInCpp(int a) {
  return Carbon::Meters::Make(a) == MakeX(a);
}
''';

// The impl writes `NotEqual`, so C++20 has no reversed candidate from the
// export, and Carbon's `x == m` calls the C++ operator.
fn Check() -> bool {
  let m: Meters = Meters.Make(1);
  let x: Cpp.X = Cpp.MakeX(1);
  //@dump-sem-ir-begin
  let same: bool = x == m;
  //@dump-sem-ir-end
  return Cpp.SameInCpp(1) and same;
}

// --- fail_cpp_derived_left_operand_reversed.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct X { int v; };
struct D : X {};
inline D MakeD(int v) { return {{v}}; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.EqWith(Cpp.X) {
  fn Equal(self, x: Cpp.X) -> bool { return self.value == x.v; }
  fn NotEqual(self, x: Cpp.X) -> bool { return self.value != x.v; }
}

// The impl writes `NotEqual`, so C++20 has no reversed candidate from the
// export for `d == m`.
fn Check() -> bool {
  let m: Meters = Meters.Make(1);
  let d: Cpp.D = Cpp.MakeD(1);
  // CHECK:STDERR:        ╭─┤ fail_cpp_derived_left_operand_reversed.carbon:[[@LINE+8]]:10
  // CHECK:STDERR: ->     │   return d == m;
  // CHECK:STDERR:        ·          ┳━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot access member of interface `Core.EqWith(Meters)` in
  // CHECK:STDERR:        ·             ┃        type `Cpp.D` that does not implement that interface
  // CHECK:STDERR:        ·             ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return d == m;
}


// --- fail_cpp_left_operand_reversed_equal_only.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct X { int v; };
inline X MakeX(int v) { return {v}; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.EqWith(Cpp.X) {
  fn Equal(self, x: Cpp.X) -> bool { return self.value == x.v; }
}

inline Cpp '''
inline bool ReversedInCpp(int a) {
  return MakeX(a) == Carbon::Meters::Make(a) &&
         !(MakeX(a) != Carbon::Meters::Make(a));
}
''';

fn Check() -> bool {
  let m: Meters = Meters.Make(1);
  let x: Cpp.X = Cpp.MakeX(1);
  // CHECK:STDERR:        ╭─┤ fail_cpp_left_operand_reversed_equal_only.carbon:[[@LINE+19]]:35
  // CHECK:STDERR: ->     │   return Cpp.ReversedInCpp(1) and x == m and not (x != m);
  // CHECK:STDERR:        ·                                   ┳━━━━━
  // CHECK:STDERR:        ·                                   ┗━━┫ error: cannot access member of interface
  // CHECK:STDERR:        ·                                      ┃        `Core.EqWith(Meters)` in type
  // CHECK:STDERR:        ·                                      ┃        `Cpp.X` that does not implement
  // CHECK:STDERR:        ·                                      ┃        that interface
  // CHECK:STDERR:        ·                                      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_cpp_left_operand_reversed_equal_only.carbon:[[@LINE+9]]:51
  // CHECK:STDERR: ->     │   return Cpp.ReversedInCpp(1) and x == m and not (x != m);
  // CHECK:STDERR:        ·                                                   ━━━┳━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: cannot access member of interface `Core.EqWith(Meters)` in type `Cpp.X`
  // CHECK:STDERR:        · ┃        that does not implement that interface
  // CHECK:STDERR:        · ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Cpp.ReversedInCpp(1) and x == m and not (x != m);
}

// --- fail_todo_cpp_derived_left_operand_reversed_equal_only.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct X { int v; };
struct D : X {};
inline D MakeD(int v) { return {{v}}; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.EqWith(Cpp.X) {
  fn Equal(self, x: Cpp.X) -> bool { return self.value == x.v; }
}

inline Cpp '''
inline bool DerivedReversedInCpp(int a) {
  return MakeD(a) == Carbon::Meters::Make(a);
}
''';

fn Check() -> bool {
  let m: Meters = Meters.Make(1);
  let d: Cpp.D = Cpp.MakeD(1);
  // CHECK:STDERR:        ╭─┤ fail_todo_cpp_derived_left_operand_reversed_equal_only.carbon:[[@LINE+9]]:42
  // CHECK:STDERR: ->     │   return Cpp.DerivedReversedInCpp(1) and d == m;
  // CHECK:STDERR:        ·                                          ━━━┳━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `Rewriting operator== using operator== is not supported`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Cpp.DerivedReversedInCpp(1) and d == m;
}

// --- fail_cpp_derived_left_operand_cpp_operator_equal_only.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct X { int v; };
struct D : X {};
inline D MakeD(int v) { return {{v}}; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.EqWith(Cpp.D) {
  // CHECK:STDERR:        ╭─┤ fail_cpp_derived_left_operand_cpp_operator_equal_only.carbon:[[@LINE+6]]:18
  // CHECK:STDERR: ->     │   fn Equal(self, d: Cpp.D) -> bool { return self.value == 1; }
  // CHECK:STDERR:        ·                  ━━━━┳━━━
  // CHECK:STDERR:        ·                      ┗━━┫ warning: binding `d` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Equal(self, d: Cpp.D) -> bool { return self.value == 1; }
}

inline Cpp '''
inline bool operator==(const X& x, const Carbon::Meters& m) {
  return x.v == m.value;
}
inline bool SameInCpp(int a) {
  return Carbon::Meters::Make(a) == MakeD(a);
}
''';

fn Check() -> bool {
  let m: Meters = Meters.Make(1);
  let d: Cpp.D = Cpp.MakeD(1);
  // CHECK:STDERR:        ╭─┤ fail_cpp_derived_left_operand_cpp_operator_equal_only.carbon:[[@LINE+9]]:31
  // CHECK:STDERR: ->     │   return Cpp.SameInCpp(1) and d == m;
  // CHECK:STDERR:        ·                               ┳━━━━━
  // CHECK:STDERR:        ·                               ┗━━┫ error: cannot access member of interface
  // CHECK:STDERR:        ·                                  ┃        `Core.EqWith(Meters)` in type `Cpp.D`
  // CHECK:STDERR:        ·                                  ┃        that does not implement that interface
  // CHECK:STDERR:        ·                                  ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Cpp.SameInCpp(1) and d == m;
}

// --- cpp_left_operand_cpp_operator_equal_only.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct X { int v; };
inline X MakeX(int v) { return {v}; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.EqWith(Cpp.X) {
  fn Equal(self, x: Cpp.X) -> bool { return self.value == x.v; }
}

inline Cpp '''
inline bool operator==(const X& x, const Carbon::Meters& m) {
  return x.v == m.value;
}
''';

fn Check() -> bool {
  let m: Meters = Meters.Make(1);
  let x: Cpp.X = Cpp.MakeX(1);
  //@dump-sem-ir-begin
  let same: bool = x == m;
  //@dump-sem-ir-end
  return same;
}

// CHECK:STDOUT: --- default_not_equal.carbon = $default_not_equal
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Meters.elem: type = unbound_element_type %Meters, %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %EqWith.type.b8c: type = facet_type <@EqWith, @EqWith(%Meters)> [concrete]
// CHECK:STDOUT:   %.159: <witness> = impl_self_witness %Meters, @EqWith, @EqWith(%Meters) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.45e: <witness> = impl_witness @Meters.as.EqWith.impl.%EqWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %self.param_patt.637: %pattern_type.8b4 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.840: %pattern_type.8b4 = wrapper_binding_pattern self, %self.param_patt.637 [concrete]
// CHECK:STDOUT:   %other.param_patt.8b8: %pattern_type.8b4 = value_param_pattern [concrete]
// CHECK:STDOUT:   %other.patt.2d5: %pattern_type.8b4 = wrapper_binding_pattern other, %other.param_patt.8b8 [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Meters.as.EqWith.impl.Equal.type: type = fn_type @Meters.as.EqWith.impl.Equal [concrete]
// CHECK:STDOUT:   %Meters.as.EqWith.impl.Equal: %Meters.as.EqWith.impl.Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.facet.fe5: %EqWith.type.b8c = facet_value %Meters, (%EqWith.impl_witness.45e) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.e35: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%Meters, %EqWith.facet.fe5) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.1a0: %EqWith.WithSelf.NotEqual.type.e35 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.2bc: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.802: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.c0a: %Int.as.EqWith.impl.Equal.type.802 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.9a0: <witness> = impl_witness imports.%EqWith.impl_witness_table.b09, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %EqWith.facet.552: %EqWith.type.2bc = facet_value %i32, (%EqWith.impl_witness.9a0) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ebc: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.552) [concrete]
// CHECK:STDOUT:   %.d01: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ebc, %EqWith.facet.552 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.973: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.42c: %Int.as.EqWith.impl.Equal.type.973 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.eb0: <specific function> = specific_function %Int.as.EqWith.impl.Equal.42c, @Int.as.EqWith.impl.Equal.1(%int_32, %int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.import_ref.35a: @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.802) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.c0a)]
// CHECK:STDOUT:   %Core.import_ref.6f7 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.b09 = impl_witness_table (%Core.import_ref.35a, %Core.import_ref.6f7), @Int.as.EqWith.impl.add [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @Meters.as.EqWith.impl [concrete] {} {
// CHECK:STDOUT:     %Meters.ref.loc11_6: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %EqWith.ref: %EqWith.type.f77 = name_ref EqWith, imports.%Core.EqWith [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:     %Meters.ref.loc11_28: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:     %EqWith.type: type = facet_type <@EqWith, @EqWith(constants.%Meters)> [concrete = constants.%EqWith.type.b8c]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc11: <witness> = impl_self_witness @Meters.as.EqWith.impl.%Meters.ref.loc11_6, @EqWith, @EqWith(constants.%Meters) [concrete = constants.%.159]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @Meters.as.EqWith.impl: %Meters.ref.loc11_6 as %EqWith.type {
// CHECK:STDOUT:   %Meters.as.EqWith.impl.Equal.decl: %Meters.as.EqWith.impl.Equal.type = fn_decl @Meters.as.EqWith.impl.Equal [concrete = constants.%Meters.as.EqWith.impl.Equal] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.8b4 = value_param_pattern [concrete = constants.%self.param_patt.637]
// CHECK:STDOUT:     %self.patt: %pattern_type.8b4 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.840]
// CHECK:STDOUT:     %other.param_patt: %pattern_type.8b4 = value_param_pattern [concrete = constants.%other.param_patt.8b8]
// CHECK:STDOUT:     %other.patt: %pattern_type.8b4 = wrapper_binding_pattern other, %other.param_patt [concrete = constants.%other.patt.2d5]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc12_36.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc12_36.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc12_36.2: Core.Form = init_form %.loc12_36.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %self.param: %Meters = value_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, @Meters.as.EqWith.impl.%Meters.ref.loc11_6 [concrete = constants.%Meters]
// CHECK:STDOUT:     %self: %Meters = wrapper_binding self, %self.param
// CHECK:STDOUT:     %other.param: %Meters = value_param call_param1
// CHECK:STDOUT:     %Meters.ref: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:     %other: %Meters = wrapper_binding other, %other.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %EqWith.impl_witness_table = impl_witness_table (%Meters.as.EqWith.impl.Equal.decl, constants.%EqWith.WithSelf.NotEqual.1a0), @Meters.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness: <witness> = impl_witness %EqWith.impl_witness_table [concrete = constants.%EqWith.impl_witness.45e]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Meters = <poisoned>
// CHECK:STDOUT:   .Equal = %Meters.as.EqWith.impl.Equal.decl
// CHECK:STDOUT:   .NotEqual = <poisoned>
// CHECK:STDOUT:   extend %EqWith.type
// CHECK:STDOUT:   witness = %EqWith.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Meters.as.EqWith.impl.Equal(%self.param: %Meters, %other.param: %Meters) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %self.ref: %Meters = name_ref self, %self
// CHECK:STDOUT:   %value.ref.loc12_54: %Meters.elem = name_ref value, @Meters.%field_decl [concrete = @Meters.%field_decl]
// CHECK:STDOUT:   %.loc12_54.1: ref %i32 = class_element_access %self.ref, element0
// CHECK:STDOUT:   %.loc12_54.2: %i32 = acquire_value %.loc12_54.1
// CHECK:STDOUT:   %other.ref: %Meters = name_ref other, %other
// CHECK:STDOUT:   %value.ref.loc12_69: %Meters.elem = name_ref value, @Meters.%field_decl [concrete = @Meters.%field_decl]
// CHECK:STDOUT:   %.loc12_69.1: ref %i32 = class_element_access %other.ref, element0
// CHECK:STDOUT:   %.loc12_69.2: %i32 = acquire_value %.loc12_69.1
// CHECK:STDOUT:   %impl.elem0: %.d01 = impl_witness_access constants.%EqWith.impl_witness.9a0, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.42c]
// CHECK:STDOUT:   %bound_method.loc12_61.1: <bound method> = bound_method %.loc12_54.2, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.EqWith.impl.Equal.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.eb0]
// CHECK:STDOUT:   %bound_method.loc12_61.2: <bound method> = bound_method %.loc12_54.2, %specific_fn
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc12_61.2(%.loc12_54.2, %.loc12_69.2)
// CHECK:STDOUT:   return %Int.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Meters.Equal__carbon_thunk.EqWith.Equal.44e831d6e88fe267(%self.param: ref %Meters, %_.param.loc11_36.1: ref %Meters, %_.param.loc11_36.2: ref bool) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Equal__carbon_thunk.EqWith.Equal.44e831d6e88fe267.ref: %Meters.as.EqWith.impl.Equal.type = name_ref Equal__carbon_thunk.EqWith.Equal.44e831d6e88fe267, @Meters.as.EqWith.impl.%Meters.as.EqWith.impl.Equal.decl [concrete = constants.%Meters.as.EqWith.impl.Equal]
// CHECK:STDOUT:   %Meters.as.EqWith.impl.Equal.bound: <bound method> = bound_method %self.param, %Equal__carbon_thunk.EqWith.Equal.44e831d6e88fe267.ref
// CHECK:STDOUT:   %.loc11_36.1: %Meters = acquire_value %self.param
// CHECK:STDOUT:   %.loc11_36.2: %Meters = acquire_value %_.param.loc11_36.1
// CHECK:STDOUT:   %Meters.as.EqWith.impl.Equal.call: init bool = call %Meters.as.EqWith.impl.Equal.bound(%.loc11_36.1, %.loc11_36.2)
// CHECK:STDOUT:   assign %_.param.loc11_36.2, %Meters.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- carbon_after_cpp_use.carbon = $carbon_after_cpp_use
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Meters.elem: type = unbound_element_type %Meters, %i32 [concrete]
// CHECK:STDOUT:   %Meters.Make.type: type = fn_type @Meters.Make [concrete]
// CHECK:STDOUT:   %Meters.Make: %Meters.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %EqWith.type.b8c: type = facet_type <@EqWith, @EqWith(%Meters)> [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.45e: <witness> = impl_witness @Meters.as.EqWith.impl.%EqWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %Meters.as.EqWith.impl.Equal.type: type = fn_type @Meters.as.EqWith.impl.Equal [concrete]
// CHECK:STDOUT:   %Meters.as.EqWith.impl.Equal: %Meters.as.EqWith.impl.Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.facet.fe5: %EqWith.type.b8c = facet_value %Meters, (%EqWith.impl_witness.45e) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.7b9: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Meters, %EqWith.facet.fe5) [concrete]
// CHECK:STDOUT:   %same.patt: %pattern_type.831 = value_binding_pattern same [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %.1c2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.7b9, %EqWith.facet.fe5 [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_51.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_51.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d89: %SubobjectDestroy.type = facet_value %Meters, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.261: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.859: %Destroy.type = facet_value %Meters, (%DestroyImpl.impl_witness.261, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Check() -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Meters.ref.loc22_20: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %Make.ref.loc22_26: %Meters.Make.type = name_ref Make, @Meters.%Meters.Make.decl [concrete = constants.%Meters.Make]
// CHECK:STDOUT:   %int_1.loc22_32: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc22_33.1: ref %Meters = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc22_32: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc22_32.1: <bound method> = bound_method %int_1.loc22_32, %impl.elem0.loc22_32 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc22_32: <specific function> = specific_function %impl.elem0.loc22_32, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc22_32.2: <bound method> = bound_method %int_1.loc22_32, %specific_fn.loc22_32 [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_32: init %i32 = call %bound_method.loc22_32.2(%int_1.loc22_32) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc22_32.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_32 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc22_32.2: %i32 = converted %int_1.loc22_32, %.loc22_32.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Meters.Make.call.loc22_33: init %Meters to %.loc22_33.1 = call %Make.ref.loc22_26(%.loc22_32.2)
// CHECK:STDOUT:   %Meters.ref.loc22_38: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %Make.ref.loc22_44: %Meters.Make.type = name_ref Make, @Meters.%Meters.Make.decl [concrete = constants.%Meters.Make]
// CHECK:STDOUT:   %int_1.loc22_50: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc22_51.1: ref %Meters = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc22_50: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc22_50.1: <bound method> = bound_method %int_1.loc22_50, %impl.elem0.loc22_50 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc22_50: <specific function> = specific_function %impl.elem0.loc22_50, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc22_50.2: <bound method> = bound_method %int_1.loc22_50, %specific_fn.loc22_50 [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_50: init %i32 = call %bound_method.loc22_50.2(%int_1.loc22_50) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc22_50.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_50 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc22_50.2: %i32 = converted %int_1.loc22_50, %.loc22_50.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Meters.Make.call.loc22_51: init %Meters to %.loc22_51.1 = call %Make.ref.loc22_44(%.loc22_50.2)
// CHECK:STDOUT:   %impl.elem0.loc22_35: %.1c2 = impl_witness_access constants.%EqWith.impl_witness.45e, element0 [concrete = constants.%Meters.as.EqWith.impl.Equal]
// CHECK:STDOUT:   %bound_method.loc22_35: <bound method> = bound_method %Meters.Make.call.loc22_33, %impl.elem0.loc22_35
// CHECK:STDOUT:   %.loc22_33.2: ref %Meters = temporary %.loc22_33.1, %Meters.Make.call.loc22_33
// CHECK:STDOUT:   %.loc22_33.3: %Meters = acquire_value %.loc22_33.2
// CHECK:STDOUT:   %.loc22_51.2: ref %Meters = temporary %.loc22_51.1, %Meters.Make.call.loc22_51
// CHECK:STDOUT:   %.loc22_51.3: %Meters = acquire_value %.loc22_51.2
// CHECK:STDOUT:   %Meters.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc22_35(%.loc22_33.3, %.loc22_51.3)
// CHECK:STDOUT:   %.loc22_35.1: bool = value_of_initializer %Meters.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc22_35.2: bool = converted %Meters.as.EqWith.impl.Equal.call, %.loc22_35.1
// CHECK:STDOUT:   %.loc22_13: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:   %same: bool = wrapper_binding same, %.loc22_35.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %same.patt: %pattern_type.831 = value_binding_pattern same [concrete = constants.%same.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !and.rhs:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !and.result:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc22_51.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc22_51.4: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc22_51.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc22_51.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc22_51.5: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc22_51.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc22_51: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc22_51.2)
// CHECK:STDOUT:   %Destroy.facet.loc22_33.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc22_33.4: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc22_33.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc22_33.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc22_33.5: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc22_33.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc22_33: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc22_33.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_51.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_51.2(%self.param: ref %struct_type.value) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc22_51.1: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc22_51.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc22_51.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc22_51.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc22_51.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc22_51.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc22_51.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc22_51.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_51.3(%self.param: ref %Meters) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %value.ref: %Meters.elem = name_ref value, @Meters.%field_decl [concrete = @Meters.%field_decl]
// CHECK:STDOUT:   %.loc22_51.1: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc22_51.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc22_51.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc22_51.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc22_51.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc22_51.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc22_51.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc22_51.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- cpp_left_operand_cpp_operator.carbon = $cpp_left_operand_cpp_operator
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT:   %ptr.ca1: type = ptr_type %X [concrete]
// CHECK:STDOUT:   %same.patt: %pattern_type.831 = value_binding_pattern same [concrete]
// CHECK:STDOUT:   %const.483: type = const_type %X [concrete]
// CHECK:STDOUT:   %ptr.57c: type = ptr_type %const.483 [concrete]
// CHECK:STDOUT:   %const.af0: type = const_type %Meters [concrete]
// CHECK:STDOUT:   %ptr.36c: type = ptr_type %const.af0 [concrete]
// CHECK:STDOUT:   %ptr.bb2: type = ptr_type bool [concrete]
// CHECK:STDOUT:   %operator_EqualEqual__carbon_thunk.type: type = fn_type @operator_EqualEqual__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_EqualEqual__carbon_thunk: %operator_EqualEqual__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.fc5: type = ptr_type %Meters [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc37 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a87: %SubobjectDestroy.type = facet_value bool, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.778: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a87) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e68: %Destroy.type = facet_value bool, (%DestroyImpl.impl_witness.778, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_EqualEqual__carbon_thunk.decl: %operator_EqualEqual__carbon_thunk.type = fn_decl @operator_EqualEqual__carbon_thunk [concrete = constants.%operator_EqualEqual__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Check() -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %x.ref: %X = name_ref x, %x
// CHECK:STDOUT:   %m.ref: %Meters = name_ref m, %m
// CHECK:STDOUT:   %.loc35_20: ref %X = value_as_ref %x.ref
// CHECK:STDOUT:   %addr.loc35_22.1: %ptr.ca1 = addr_of %.loc35_20
// CHECK:STDOUT:   %.loc35_22.1: %ptr.57c = as_compatible %addr.loc35_22.1
// CHECK:STDOUT:   %.loc35_22.2: %ptr.57c = converted %addr.loc35_22.1, %.loc35_22.1
// CHECK:STDOUT:   %.loc35_25: ref %Meters = value_as_ref %m.ref
// CHECK:STDOUT:   %addr.loc35_22.2: %ptr.fc5 = addr_of %.loc35_25
// CHECK:STDOUT:   %.loc35_22.3: %ptr.36c = as_compatible %addr.loc35_22.2
// CHECK:STDOUT:   %.loc35_22.4: %ptr.36c = converted %addr.loc35_22.2, %.loc35_22.3
// CHECK:STDOUT:   %.loc35_22.5: ref bool = temporary_storage
// CHECK:STDOUT:   %addr.loc35_22.3: %ptr.bb2 = addr_of %.loc35_22.5
// CHECK:STDOUT:   %operator_EqualEqual__carbon_thunk.call: init %empty_tuple.type = call imports.%operator_EqualEqual__carbon_thunk.decl(%.loc35_22.2, %.loc35_22.4, %addr.loc35_22.3)
// CHECK:STDOUT:   %.loc35_22.6: init bool to %.loc35_22.5 = mark_in_place_init %operator_EqualEqual__carbon_thunk.call
// CHECK:STDOUT:   %.loc35_22.7: ref bool = temporary %.loc35_22.5, %.loc35_22.6
// CHECK:STDOUT:   %.loc35_22.8: bool = acquire_value %.loc35_22.7
// CHECK:STDOUT:   %.loc35_13: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:   %same: bool = wrapper_binding same, %.loc35_22.8
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %same.patt: %pattern_type.831 = value_binding_pattern same [concrete = constants.%same.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !and.rhs:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !and.result:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc35_22.1: %Destroy.type = facet_value bool, (constants.%DestroyImpl.impl_witness.778, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %.loc35_22.9: %Destroy.type = converted bool, %Destroy.facet.loc35_22.1 [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %Destroy.facet.loc35_22.2: %Destroy.type = facet_value bool, (constants.%DestroyImpl.impl_witness.778, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %.loc35_22.10: %Destroy.type = converted bool, %Destroy.facet.loc35_22.2 [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc35: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc35_22.7)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- cpp_left_operand_cpp_operator_equal_only.carbon = $cpp_left_operand_cpp_operator_equal_only
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT:   %ptr.ca1: type = ptr_type %X [concrete]
// CHECK:STDOUT:   %same.patt: %pattern_type.831 = value_binding_pattern same [concrete]
// CHECK:STDOUT:   %const.483: type = const_type %X [concrete]
// CHECK:STDOUT:   %ptr.57c: type = ptr_type %const.483 [concrete]
// CHECK:STDOUT:   %const.af0: type = const_type %Meters [concrete]
// CHECK:STDOUT:   %ptr.36c: type = ptr_type %const.af0 [concrete]
// CHECK:STDOUT:   %ptr.bb2: type = ptr_type bool [concrete]
// CHECK:STDOUT:   %operator_EqualEqual__carbon_thunk.type: type = fn_type @operator_EqualEqual__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_EqualEqual__carbon_thunk: %operator_EqualEqual__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.fc5: type = ptr_type %Meters [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc29 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a87: %SubobjectDestroy.type = facet_value bool, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.778: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a87) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e68: %Destroy.type = facet_value bool, (%DestroyImpl.impl_witness.778, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_EqualEqual__carbon_thunk.decl: %operator_EqualEqual__carbon_thunk.type = fn_decl @operator_EqualEqual__carbon_thunk [concrete = constants.%operator_EqualEqual__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Check() -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %x.ref: %X = name_ref x, %x
// CHECK:STDOUT:   %m.ref: %Meters = name_ref m, %m
// CHECK:STDOUT:   %.loc29_20: ref %X = value_as_ref %x.ref
// CHECK:STDOUT:   %addr.loc29_22.1: %ptr.ca1 = addr_of %.loc29_20
// CHECK:STDOUT:   %.loc29_22.1: %ptr.57c = as_compatible %addr.loc29_22.1
// CHECK:STDOUT:   %.loc29_22.2: %ptr.57c = converted %addr.loc29_22.1, %.loc29_22.1
// CHECK:STDOUT:   %.loc29_25: ref %Meters = value_as_ref %m.ref
// CHECK:STDOUT:   %addr.loc29_22.2: %ptr.fc5 = addr_of %.loc29_25
// CHECK:STDOUT:   %.loc29_22.3: %ptr.36c = as_compatible %addr.loc29_22.2
// CHECK:STDOUT:   %.loc29_22.4: %ptr.36c = converted %addr.loc29_22.2, %.loc29_22.3
// CHECK:STDOUT:   %.loc29_22.5: ref bool = temporary_storage
// CHECK:STDOUT:   %addr.loc29_22.3: %ptr.bb2 = addr_of %.loc29_22.5
// CHECK:STDOUT:   %operator_EqualEqual__carbon_thunk.call: init %empty_tuple.type = call imports.%operator_EqualEqual__carbon_thunk.decl(%.loc29_22.2, %.loc29_22.4, %addr.loc29_22.3)
// CHECK:STDOUT:   %.loc29_22.6: init bool to %.loc29_22.5 = mark_in_place_init %operator_EqualEqual__carbon_thunk.call
// CHECK:STDOUT:   %.loc29_22.7: ref bool = temporary %.loc29_22.5, %.loc29_22.6
// CHECK:STDOUT:   %.loc29_22.8: bool = acquire_value %.loc29_22.7
// CHECK:STDOUT:   %.loc29_13: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:   %same: bool = wrapper_binding same, %.loc29_22.8
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %same.patt: %pattern_type.831 = value_binding_pattern same [concrete = constants.%same.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc29_22.1: %Destroy.type = facet_value bool, (constants.%DestroyImpl.impl_witness.778, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %.loc29_22.9: %Destroy.type = converted bool, %Destroy.facet.loc29_22.1 [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %Destroy.facet.loc29_22.2: %Destroy.type = facet_value bool, (constants.%DestroyImpl.impl_witness.778, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %.loc29_22.10: %Destroy.type = converted bool, %Destroy.facet.loc29_22.2 [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc29: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc29_22.7)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc29(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
