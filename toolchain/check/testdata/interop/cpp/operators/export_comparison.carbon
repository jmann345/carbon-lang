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
  // CHECK:STDERR:        ·          ━━━━━━━━━━━━━━━━━━━━━━━ ┳ ━━━━━━━━━━━━━━━━━━━━━━━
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
// CHECK:STDOUT:   %EqWith.type.e1e: type = facet_type <@EqWith, @EqWith(%Meters)> [concrete]
// CHECK:STDOUT:   %.159: <witness> = impl_self_witness %Meters, @EqWith, @EqWith(%Meters) [symbolic_self]
// CHECK:STDOUT:   %EqWith.impl_witness.73c: <witness> = impl_witness @Meters.as.EqWith.impl.%EqWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %self.param_patt.637: %pattern_type.8b4 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.840: %pattern_type.8b4 = wrapper_binding_pattern self, %self.param_patt.637 [concrete]
// CHECK:STDOUT:   %other.param_patt.8b8: %pattern_type.8b4 = value_param_pattern [concrete]
// CHECK:STDOUT:   %other.patt.2d5: %pattern_type.8b4 = wrapper_binding_pattern other, %other.param_patt.8b8 [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Meters.as.EqWith.impl.Equal.type: type = fn_type @Meters.as.EqWith.impl.Equal [concrete]
// CHECK:STDOUT:   %Meters.as.EqWith.impl.Equal: %Meters.as.EqWith.impl.Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.facet.22e: %EqWith.type.e1e = facet_value %Meters, (%EqWith.impl_witness.73c) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.8e4: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%Meters, %EqWith.facet.22e) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.1d3: %EqWith.WithSelf.NotEqual.type.8e4 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.4ba: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.777: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.da0(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.7d0: %Int.as.EqWith.impl.Equal.type.777 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.027: <witness> = impl_witness imports.%EqWith.impl_witness_table.6ce, @Int.as.EqWith.impl.da0(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %EqWith.facet.210: %EqWith.type.4ba = facet_value %i32, (%EqWith.impl_witness.027) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.3d9: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.210) [concrete]
// CHECK:STDOUT:   %.431: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.3d9, %EqWith.facet.210 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.95a: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.da0(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.3a6: %Int.as.EqWith.impl.Equal.type.95a = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.ae2: <specific function> = specific_function %Int.as.EqWith.impl.Equal.3a6, @Int.as.EqWith.impl.Equal.1(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.import_ref.760: @Int.as.EqWith.impl.da0.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.777) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.da0.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.7d0)]
// CHECK:STDOUT:   %Core.import_ref.2b8 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.6ce = impl_witness_table (%Core.import_ref.760, %Core.import_ref.2b8), @Int.as.EqWith.impl.da0 [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @Meters.as.EqWith.impl [concrete] {} {
// CHECK:STDOUT:     %Meters.ref.loc11_6: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %EqWith.ref: %EqWith.type.f77 = name_ref EqWith, imports.%Core.EqWith [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:     %Meters.ref.loc11_28: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:     %EqWith.type: type = facet_type <@EqWith, @EqWith(constants.%Meters)> [concrete = constants.%EqWith.type.e1e]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc11: <witness> = impl_self_witness @Meters.as.EqWith.impl.%Meters.ref.loc11_6, @EqWith, @EqWith(constants.%Meters) [symbolic_self = constants.%.159]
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
// CHECK:STDOUT:   %EqWith.impl_witness_table = impl_witness_table (%Meters.as.EqWith.impl.Equal.decl, constants.%EqWith.WithSelf.NotEqual.1d3), @Meters.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness: <witness> = impl_witness %EqWith.impl_witness_table [concrete = constants.%EqWith.impl_witness.73c]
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
// CHECK:STDOUT:   %impl.elem0: %.431 = impl_witness_access constants.%EqWith.impl_witness.027, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.3a6]
// CHECK:STDOUT:   %bound_method.loc12_61.1: <bound method> = bound_method %.loc12_54.2, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.EqWith.impl.Equal.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.ae2]
// CHECK:STDOUT:   %bound_method.loc12_61.2: <bound method> = bound_method %.loc12_54.2, %specific_fn
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc12_61.2(%.loc12_54.2, %.loc12_69.2)
// CHECK:STDOUT:   return %Int.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Meters.as.EqWith.impl.Equal.cpp_thunk(%self.param: ref %Meters, %_.param.loc11_36.1: ref %Meters, %_.param.loc11_36.2: ref bool) [cpp_thunk @Meters.as.EqWith.impl.%Meters.as.EqWith.impl.Equal.decl] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Equal.ref: %Meters.as.EqWith.impl.Equal.type = name_ref Equal, @Meters.as.EqWith.impl.%Meters.as.EqWith.impl.Equal.decl [concrete = constants.%Meters.as.EqWith.impl.Equal]
// CHECK:STDOUT:   %Meters.as.EqWith.impl.Equal.bound: <bound method> = bound_method %self.param, %Equal.ref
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
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Meters.Make.type: type = fn_type @Meters.Make [concrete]
// CHECK:STDOUT:   %Meters.Make: %Meters.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %EqWith.type.e1e: type = facet_type <@EqWith, @EqWith(%Meters)> [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.73c: <witness> = impl_witness @Meters.as.EqWith.impl.%EqWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %Meters.as.EqWith.impl.Equal.type: type = fn_type @Meters.as.EqWith.impl.Equal [concrete]
// CHECK:STDOUT:   %Meters.as.EqWith.impl.Equal: %Meters.as.EqWith.impl.Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.facet.22e: %EqWith.type.e1e = facet_value %Meters, (%EqWith.impl_witness.73c) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.2ca: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Meters, %EqWith.facet.22e) [concrete]
// CHECK:STDOUT:   %same.patt: %pattern_type.831 = value_binding_pattern same [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %.45b: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.2ca, %EqWith.facet.22e [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Check() -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Meters.ref.loc22_20: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %Make.ref.loc22_26: %Meters.Make.type = name_ref Make, @Meters.%Meters.Make.decl [concrete = constants.%Meters.Make]
// CHECK:STDOUT:   %int_1.loc22_32: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc22_33.1: ref %Meters = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc22_32: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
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
// CHECK:STDOUT:   %impl.elem0.loc22_50: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc22_50.1: <bound method> = bound_method %int_1.loc22_50, %impl.elem0.loc22_50 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc22_50: <specific function> = specific_function %impl.elem0.loc22_50, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc22_50.2: <bound method> = bound_method %int_1.loc22_50, %specific_fn.loc22_50 [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_50: init %i32 = call %bound_method.loc22_50.2(%int_1.loc22_50) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc22_50.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_50 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc22_50.2: %i32 = converted %int_1.loc22_50, %.loc22_50.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Meters.Make.call.loc22_51: init %Meters to %.loc22_51.1 = call %Make.ref.loc22_44(%.loc22_50.2)
// CHECK:STDOUT:   %impl.elem0.loc22_35: %.45b = impl_witness_access constants.%EqWith.impl_witness.73c, element0 [concrete = constants.%Meters.as.EqWith.impl.Equal]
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
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22(%self.param: ref bool) = "no_op";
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
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_EqualEqual__carbon_thunk.decl: %operator_EqualEqual__carbon_thunk.type = fn_decl @operator_EqualEqual__carbon_thunk [concrete = constants.%operator_EqualEqual__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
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
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_EqualEqual__carbon_thunk.decl: %operator_EqualEqual__carbon_thunk.type = fn_decl @operator_EqualEqual__carbon_thunk [concrete = constants.%operator_EqualEqual__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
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
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc29(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
