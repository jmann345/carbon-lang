// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_unary_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_unary_holdout.carbon

// --- meters.carbon
library "meters";

base class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.Negate where .Result = Meters {
  fn Op(self) -> Meters { return {.value = -self.value}; }
}
impl Meters as Core.SubWith(i32) where .Result = Meters {
  fn Op(self, n: i32) -> Meters { return {.value = self.value - n}; }
}
impl Meters as Core.Inc { fn Op(ref self) { ++self.value; } }

// --- generic_first_cross_library.carbon
library "[[@TEST_NAME]]";

import library "meters";
import Cpp;

inline Cpp '''
struct D : Carbon::Meters {};
inline D MakeD(int v) { return {Carbon::Meters::Make(v)}; }
''';

fn Neg[T: Core.Negate where .Result = Meters](t: T) -> Meters { return -t; }
fn Sub[T: Core.SubWith(i32) where .Result = Meters](t: T, n: i32) -> Meters {
  return t - n;
}
fn Bump[T: Core.Inc](ref t: T) { ++t; }

// No Carbon impl has `Self` `Cpp.D`, so each witness comes from C++. The first
// lookup of `operator-` in `Meters` comes from impl lookup for `Core.Negate`,
// and that one answer must also hold the `SubWith` export from the "meters"
// library.
fn Run() -> i32 {
  var d: Cpp.D = Cpp.MakeD(10);
  //@dump-sem-ir-begin
  let n: Meters = Neg(d);
  let s: Meters = Sub(d, 3);
  Bump(ref d);
  //@dump-sem-ir-end
  return n.value + s.value + d.value;
}

// --- cpp_first_cross_library.carbon
library "[[@TEST_NAME]]";

import library "meters";
import Cpp;

inline Cpp '''
struct D : Carbon::Meters {};
inline D MakeD(int v) { return {Carbon::Meters::Make(v)}; }
inline int MinusInCpp() {
  Carbon::Meters m = Carbon::Meters::Make(10);
  D d = MakeD(3);
  ++d;
  return (-(m - 2)).value + (-d).value + (d - 1).value;
}
''';

fn Run() -> i32 {
  var d: Cpp.D = Cpp.MakeD(1);
  let five: i32 = 5;
  //@dump-sem-ir-begin
  let n: Meters = -d;
  let s: Meters = d - five;
  //@dump-sem-ir-end
  return n.value + s.value + Cpp.MinusInCpp();
}

// --- fail_negate_impl_error.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.SubWith(i32) where .Result = Meters {
  fn Op(self, n: i32) -> Meters { return {.value = self.value - n}; }
}
// CHECK:STDERR:        ╭─┤ fail_negate_impl_error.carbon:[[@LINE+8]]:44
// CHECK:STDERR: ->     │ impl Meters as Core.Negate where .Result = Undeclared {
// CHECK:STDERR:        ·                                            ┳━━━━━━━━━
// CHECK:STDERR:        ·                                            ┗━━┫ error: name `Undeclared` not
// CHECK:STDERR:        ·                                               ┃        found
// CHECK:STDERR:        ·                                               ┃        [NameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl Meters as Core.Negate where .Result = Undeclared {
  fn Op(self) -> Meters { return {.value = -self.value}; }
}

inline Cpp '''
inline int MinusInCpp() {
  Carbon::Meters m = Carbon::Meters::Make(30);
  // CHECK:STDERR:        ╭─┤ fail_negate_impl_error.carbon:[[@LINE+9]]:27
  // CHECK:STDERR: ->     │   return (m - 2).value + (-m).value;
  // CHECK:STDERR:        ·                           ╻╺
  // CHECK:STDERR:        ·                           ┗━━┫ error: invalid argument type 'Carbon::Meters'
  // CHECK:STDERR:        ·                              ┃        (aka 'Carbon::Main::Meters') to unary
  // CHECK:STDERR:        ·                              ┃        expression
  // CHECK:STDERR:        ·                              ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return (m - 2).value + (-m).value;
}
''';

fn Run() -> i32 {
  return Cpp.MinusInCpp();
}

// --- fail_use_inc_result.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.Inc { fn Op(ref self) { ++self.value; } }

inline Cpp '''
inline void UseIncResult() {
  Carbon::Meters m = Carbon::Meters::Make(1);
  // CHECK:STDERR:        ╭─┤ fail_use_inc_result.carbon:[[@LINE+9]]:19
  // CHECK:STDERR: ->     │   Carbon::Meters& r = ++m;
  // CHECK:STDERR:        ·                   ┳   ━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: non-const lvalue reference to type
  // CHECK:STDERR:        ·                      ┃        'Carbon::Meters' (aka 'Carbon::Main::Meters')
  // CHECK:STDERR:        ·                      ┃        cannot bind to a temporary of type 'void'
  // CHECK:STDERR:        ·                      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Carbon::Meters& r = ++m;
}
''';

// CHECK:STDOUT: --- generic_first_cross_library.carbon = $generic_first_cross_library
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %.Self.ee3: %Negate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Negate.lookup_impl_witness.68a: <witness> = lookup_impl_witness %.Self.ee3, @Negate [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.1d4: type = impl_witness_access %Negate.lookup_impl_witness.68a, element0 [symbolic_self]
// CHECK:STDOUT:   %Negate_where.type.99c: type = facet_type <@Negate where %impl.elem0.1d4 = %Meters> [concrete]
// CHECK:STDOUT:   %Neg.type: type = fn_type @Neg [concrete]
// CHECK:STDOUT:   %Neg: %Neg.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubWith.type.65f: type = facet_type <@SubWith, @SubWith(%i32)> [concrete]
// CHECK:STDOUT:   %.Self.653: %SubWith.type.65f = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %SubWith.lookup_impl_witness.6c9: <witness> = lookup_impl_witness %.Self.653, @SubWith, @SubWith(%i32) [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.1b2: type = impl_witness_access %SubWith.lookup_impl_witness.6c9, element0 [symbolic_self]
// CHECK:STDOUT:   %SubWith_where.type.a61: type = facet_type <@SubWith, @SubWith(%i32) where %impl.elem0.1b2 = %Meters> [concrete]
// CHECK:STDOUT:   %Sub.type: type = fn_type @Sub [concrete]
// CHECK:STDOUT:   %Sub: %Sub.type = struct_value () [concrete]
// CHECK:STDOUT:   %Inc.type: type = facet_type <@Inc> [concrete]
// CHECK:STDOUT:   %Bump.type: type = fn_type @Bump [concrete]
// CHECK:STDOUT:   %Bump: %Bump.type = struct_value () [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %n.patt.4be: %pattern_type.8b4 = value_binding_pattern n [concrete]
// CHECK:STDOUT:   %Meters.Op.type.66daca.1: type = fn_type @Meters.Op.1 [concrete]
// CHECK:STDOUT:   %Meters.Op.980f8e.1: %Meters.Op.type.66daca.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.a1a: <witness> = custom_witness (%Meters, %Meters.Op.980f8e.1), @Negate [concrete]
// CHECK:STDOUT:   %facet_value.a5a: %Negate_where.type.99c = facet_value %D, (%custom_witness.a1a) [concrete]
// CHECK:STDOUT:   %Neg.specific_fn: <specific function> = specific_function %Neg, @Neg(%facet_value.a5a) [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.8b4 = value_binding_pattern s [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %Meters.Op.type.66daca.2: type = fn_type @Meters.Op.2 [concrete]
// CHECK:STDOUT:   %Meters.Op.980f8e.2: %Meters.Op.type.66daca.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.f53: <witness> = custom_witness (%Meters, %Meters.Op.980f8e.2), @SubWith, @SubWith(%i32) [concrete]
// CHECK:STDOUT:   %facet_value.044: %SubWith_where.type.a61 = facet_value %D, (%custom_witness.f53) [concrete]
// CHECK:STDOUT:   %Sub.specific_fn: <specific function> = specific_function %Sub, @Sub(%facet_value.044) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.90f: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %bound_method.6d0: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT:   %Meters.Op.type.66daca.3: type = fn_type @Meters.Op.3 [concrete]
// CHECK:STDOUT:   %Meters.Op.980f8e.3: %Meters.Op.type.66daca.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.dff: <witness> = custom_witness (%Meters.Op.980f8e.3), @Inc [concrete]
// CHECK:STDOUT:   %Inc.facet.c51: %Inc.type = facet_value %D, (%custom_witness.dff) [concrete]
// CHECK:STDOUT:   %Bump.specific_fn: <specific function> = specific_function %Bump, @Bump(%Inc.facet.c51) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Meters: type = import_ref Main//meters, Meters, loaded [concrete = constants.%Meters]
// CHECK:STDOUT:   %Meters.decl: type = class_decl @Meters [concrete = constants.%Meters] {} {}
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Neg.ref: %Neg.type = name_ref Neg, file.%Neg.decl [concrete = constants.%Neg]
// CHECK:STDOUT:   %d.ref.loc24: ref %D = name_ref d, %d
// CHECK:STDOUT:   %impl_witness_assoc_constant.loc24: type = impl_witness_assoc_constant imports.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %facet_value.loc24_24.1: %Negate_where.type.99c = facet_value constants.%D, (constants.%custom_witness.a1a) [concrete = constants.%facet_value.a5a]
// CHECK:STDOUT:   %.loc24_24.1: %Negate_where.type.99c = converted constants.%D, %facet_value.loc24_24.1 [concrete = constants.%facet_value.a5a]
// CHECK:STDOUT:   %facet_value.loc24_24.2: %Negate_where.type.99c = facet_value constants.%D, (constants.%custom_witness.a1a) [concrete = constants.%facet_value.a5a]
// CHECK:STDOUT:   %.loc24_24.2: %Negate_where.type.99c = converted constants.%D, %facet_value.loc24_24.2 [concrete = constants.%facet_value.a5a]
// CHECK:STDOUT:   %Neg.specific_fn: <specific function> = specific_function %Neg.ref, @Neg(constants.%facet_value.a5a) [concrete = constants.%Neg.specific_fn]
// CHECK:STDOUT:   %.loc24_24.3: ref %Meters = temporary_storage
// CHECK:STDOUT:   %.loc24_23: %D = acquire_value %d.ref.loc24
// CHECK:STDOUT:   %Neg.call: init %Meters to %.loc24_24.3 = call %Neg.specific_fn(%.loc24_23)
// CHECK:STDOUT:   %.loc24_24.4: ref %Meters = temporary %.loc24_24.3, %Neg.call
// CHECK:STDOUT:   %.loc24_24.5: %Meters = acquire_value %.loc24_24.4
// CHECK:STDOUT:   %Meters.ref.loc24: type = name_ref Meters, imports.%Main.Meters [concrete = constants.%Meters]
// CHECK:STDOUT:   %n: %Meters = wrapper_binding n, %.loc24_24.5
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.8b4 = value_binding_pattern n [concrete = constants.%n.patt.4be]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Sub.ref: %Sub.type = name_ref Sub, file.%Sub.decl [concrete = constants.%Sub]
// CHECK:STDOUT:   %d.ref.loc25: ref %D = name_ref d, %d
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %impl_witness_assoc_constant.loc25: type = impl_witness_assoc_constant imports.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %facet_value.loc25_27.1: %SubWith_where.type.a61 = facet_value constants.%D, (constants.%custom_witness.f53) [concrete = constants.%facet_value.044]
// CHECK:STDOUT:   %.loc25_27.1: %SubWith_where.type.a61 = converted constants.%D, %facet_value.loc25_27.1 [concrete = constants.%facet_value.044]
// CHECK:STDOUT:   %facet_value.loc25_27.2: %SubWith_where.type.a61 = facet_value constants.%D, (constants.%custom_witness.f53) [concrete = constants.%facet_value.044]
// CHECK:STDOUT:   %.loc25_27.2: %SubWith_where.type.a61 = converted constants.%D, %facet_value.loc25_27.2 [concrete = constants.%facet_value.044]
// CHECK:STDOUT:   %Sub.specific_fn: <specific function> = specific_function %Sub.ref, @Sub(constants.%facet_value.044) [concrete = constants.%Sub.specific_fn]
// CHECK:STDOUT:   %.loc25_27.3: ref %Meters = temporary_storage
// CHECK:STDOUT:   %.loc25_23: %D = acquire_value %d.ref.loc25
// CHECK:STDOUT:   %impl.elem0.loc25: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc25_26.1: <bound method> = bound_method %int_3, %impl.elem0.loc25 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.90f]
// CHECK:STDOUT:   %specific_fn.loc25: <specific function> = specific_function %impl.elem0.loc25, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc25_26.2: <bound method> = bound_method %int_3, %specific_fn.loc25 [concrete = constants.%bound_method.6d0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc25: init %i32 = call %bound_method.loc25_26.2(%int_3) [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc25_26.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc25 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc25_26.2: %i32 = converted %int_3, %.loc25_26.1 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %Sub.call: init %Meters to %.loc25_27.3 = call %Sub.specific_fn(%.loc25_23, %.loc25_26.2)
// CHECK:STDOUT:   %.loc25_27.4: ref %Meters = temporary %.loc25_27.3, %Sub.call
// CHECK:STDOUT:   %.loc25_27.5: %Meters = acquire_value %.loc25_27.4
// CHECK:STDOUT:   %Meters.ref.loc25: type = name_ref Meters, imports.%Main.Meters [concrete = constants.%Meters]
// CHECK:STDOUT:   %s: %Meters = wrapper_binding s, %.loc25_27.5
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %s.patt: %pattern_type.8b4 = value_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Bump.ref: %Bump.type = name_ref Bump, file.%Bump.decl [concrete = constants.%Bump]
// CHECK:STDOUT:   %d.ref.loc26: ref %D = name_ref d, %d
// CHECK:STDOUT:   %.loc26_8: %D = ref_tag %d.ref.loc26
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Inc.facet.loc26_13.1: %Inc.type = facet_value constants.%D, (constants.%custom_witness.dff) [concrete = constants.%Inc.facet.c51]
// CHECK:STDOUT:   %.loc26_13.1: %Inc.type = converted constants.%D, %Inc.facet.loc26_13.1 [concrete = constants.%Inc.facet.c51]
// CHECK:STDOUT:   %Inc.facet.loc26_13.2: %Inc.type = facet_value constants.%D, (constants.%custom_witness.dff) [concrete = constants.%Inc.facet.c51]
// CHECK:STDOUT:   %.loc26_13.2: %Inc.type = converted constants.%D, %Inc.facet.loc26_13.2 [concrete = constants.%Inc.facet.c51]
// CHECK:STDOUT:   %Bump.specific_fn: <specific function> = specific_function %Bump.ref, @Bump(constants.%Inc.facet.c51) [concrete = constants.%Bump.specific_fn]
// CHECK:STDOUT:   %Bump.call: init %empty_tuple.type = call %Bump.specific_fn(%d.ref.loc26)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_27.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_27.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_27.3(%self.param: ref %struct_type.value) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_27.4(%self.param: ref %Meters) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- cpp_first_cross_library.carbon = $cpp_first_cross_library
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %n.patt.4be: %pattern_type.8b4 = value_binding_pattern n [concrete]
// CHECK:STDOUT:   %ptr.fc5: type = ptr_type %Meters [concrete]
// CHECK:STDOUT:   %operator_Minus__carbon_thunk.type.4e306f.1: type = fn_type @operator_Minus__carbon_thunk.1 [concrete]
// CHECK:STDOUT:   %operator_Minus__carbon_thunk.dfa27f.1: %operator_Minus__carbon_thunk.type.4e306f.1 = struct_value () [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.8b4 = value_binding_pattern s [concrete]
// CHECK:STDOUT:   %operator_Minus__carbon_thunk.type.4e306f.2: type = fn_type @operator_Minus__carbon_thunk.2 [concrete]
// CHECK:STDOUT:   %operator_Minus__carbon_thunk.dfa27f.2: %operator_Minus__carbon_thunk.type.4e306f.2 = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Meters: type = import_ref Main//meters, Meters, loaded [concrete = constants.%Meters]
// CHECK:STDOUT:   %operator_Minus__carbon_thunk.decl.11e6b2.1: %operator_Minus__carbon_thunk.type.4e306f.1 = fn_decl @operator_Minus__carbon_thunk.1 [concrete = constants.%operator_Minus__carbon_thunk.dfa27f.1] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %operator_Minus__carbon_thunk.decl.11e6b2.2: %operator_Minus__carbon_thunk.type.4e306f.2 = fn_decl @operator_Minus__carbon_thunk.2 [concrete = constants.%operator_Minus__carbon_thunk.dfa27f.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %d.ref.loc21: ref %D = name_ref d, %d
// CHECK:STDOUT:   %.loc21_19.1: ref %Meters = temporary_storage
// CHECK:STDOUT:   %.loc21_20.1: ref %Meters = class_element_access %d.ref.loc21, element0
// CHECK:STDOUT:   %.loc21_20.2: ref %Meters = converted %d.ref.loc21, %.loc21_20.1
// CHECK:STDOUT:   %.loc21_20.3: %Meters = acquire_value %.loc21_20.2
// CHECK:STDOUT:   %addr.loc21: %ptr.fc5 = addr_of %.loc21_19.1
// CHECK:STDOUT:   %operator_Minus__carbon_thunk.call.loc21: init %empty_tuple.type = call imports.%operator_Minus__carbon_thunk.decl.11e6b2.1(%.loc21_20.3, %addr.loc21)
// CHECK:STDOUT:   %.loc21_19.2: init %Meters to %.loc21_19.1 = mark_in_place_init %operator_Minus__carbon_thunk.call.loc21
// CHECK:STDOUT:   %.loc21_19.3: ref %Meters = temporary %.loc21_19.1, %.loc21_19.2
// CHECK:STDOUT:   %.loc21_19.4: %Meters = acquire_value %.loc21_19.3
// CHECK:STDOUT:   %Meters.ref.loc21: type = name_ref Meters, imports.%Main.Meters [concrete = constants.%Meters]
// CHECK:STDOUT:   %n: %Meters = wrapper_binding n, %.loc21_19.4
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.8b4 = value_binding_pattern n [concrete = constants.%n.patt.4be]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %d.ref.loc22: ref %D = name_ref d, %d
// CHECK:STDOUT:   %five.ref: %i32 = name_ref five, %five
// CHECK:STDOUT:   %.loc22_21.1: ref %Meters = temporary_storage
// CHECK:STDOUT:   %.loc22_19.1: ref %Meters = class_element_access %d.ref.loc22, element0
// CHECK:STDOUT:   %.loc22_19.2: ref %Meters = converted %d.ref.loc22, %.loc22_19.1
// CHECK:STDOUT:   %.loc22_19.3: %Meters = acquire_value %.loc22_19.2
// CHECK:STDOUT:   %addr.loc22: %ptr.fc5 = addr_of %.loc22_21.1
// CHECK:STDOUT:   %operator_Minus__carbon_thunk.call.loc22: init %empty_tuple.type = call imports.%operator_Minus__carbon_thunk.decl.11e6b2.2(%.loc22_19.3, %five.ref, %addr.loc22)
// CHECK:STDOUT:   %.loc22_21.2: init %Meters to %.loc22_21.1 = mark_in_place_init %operator_Minus__carbon_thunk.call.loc22
// CHECK:STDOUT:   %.loc22_21.3: ref %Meters = temporary %.loc22_21.1, %.loc22_21.2
// CHECK:STDOUT:   %.loc22_21.4: %Meters = acquire_value %.loc22_21.3
// CHECK:STDOUT:   %Meters.ref.loc22: type = name_ref Meters, imports.%Main.Meters [concrete = constants.%Meters]
// CHECK:STDOUT:   %s: %Meters = wrapper_binding s, %.loc22_21.4
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %s.patt: %pattern_type.8b4 = value_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_21.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_21.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_21.3(%self.param: ref %struct_type.value) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_21.4(%self.param: ref %Meters) = "no_op";
// CHECK:STDOUT:
