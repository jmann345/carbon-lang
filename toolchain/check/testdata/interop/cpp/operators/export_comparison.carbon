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

// CHECK:STDERR:        ╭─┤ eq.carbon:[[@LINE+9]]:1
// CHECK:STDERR: ->     │ fn Run() -> bool {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: invalid return type for `Main.Run` function; expected `fn (...)`,
// CHECK:STDERR:        ·    ┃        `fn (...) -> i32`, `fn (...) -> Core.Result((), E)`, or
// CHECK:STDERR:        ·    ┃        `fn (...) -> Core.Result(i32, E)`
// CHECK:STDERR:        ·    ┃        [InvalidMainRunReturnType]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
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

impl Meters as Core.EqWith(Meters) {
  fn Equal(self, other: Meters) -> bool { return self.value == other.value; }
}

inline Cpp '''
inline bool DifferentInCpp(int a, int b) {
  return Carbon::Meters::Make(a) != Carbon::Meters::Make(b);
}
''';

// CHECK:STDERR:        ╭─┤ default_not_equal.carbon:[[@LINE+9]]:1
// CHECK:STDERR: ->     │ fn Run() -> bool {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: invalid return type for `Main.Run` function; expected `fn (...)`,
// CHECK:STDERR:        ·    ┃        `fn (...) -> i32`, `fn (...) -> Core.Result((), E)`, or
// CHECK:STDERR:        ·    ┃        `fn (...) -> Core.Result(i32, E)`
// CHECK:STDERR:        ·    ┃        [InvalidMainRunReturnType]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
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

// CHECK:STDERR:        ╭─┤ carbon_after_cpp_use.carbon:[[@LINE+9]]:1
// CHECK:STDERR: ->     │ fn Run() -> bool {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: invalid return type for `Main.Run` function; expected `fn (...)`,
// CHECK:STDERR:        ·    ┃        `fn (...) -> i32`, `fn (...) -> Core.Result((), E)`, or
// CHECK:STDERR:        ·    ┃        `fn (...) -> Core.Result(i32, E)`
// CHECK:STDERR:        ·    ┃        [InvalidMainRunReturnType]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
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

// CHECK:STDERR:        ╭─┤ reversed_mixed.carbon:[[@LINE+9]]:1
// CHECK:STDERR: ->     │ fn Run() -> bool {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: invalid return type for `Main.Run` function; expected `fn (...)`,
// CHECK:STDERR:        ·    ┃        `fn (...) -> i32`, `fn (...) -> Core.Result((), E)`, or
// CHECK:STDERR:        ·    ┃        `fn (...) -> Core.Result(i32, E)`
// CHECK:STDERR:        ·    ┃        [InvalidMainRunReturnType]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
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
// CHECK:STDOUT: fn @Run() -> out %return.param: bool {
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
