// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/export/non_type_generic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/export/non_type_generic.carbon

// --- int_param.carbon
library "[[@TEST_NAME]]";

import Cpp;

//@dump-sem-ir-begin
fn Constant[N: i32]() -> i32 { return N; }
//@dump-sem-ir-end

inline Cpp '''
int CallConstant() { return Carbon::Constant<3>() + Carbon::Constant<-4>(); }
''';

// --- bool_param.carbon
library "[[@TEST_NAME]]";

import Cpp;

fn Pick[B: bool]() -> i32 { if (B) { return 1; } return 2; }

inline Cpp '''
int CallPick() { return Carbon::Pick<true>() + Carbon::Pick<false>(); }
''';

// --- mixed_params.carbon
library "[[@TEST_NAME]]";

import Cpp;

fn Count[T: type, N: i64](unused p: T*) -> i64 { return N; }

inline Cpp '''
long long CallCount() {
  int x = 0;
  return Carbon::Count<int, 5>(&x);
}
''';

// --- unsigned_param.carbon
library "[[@TEST_NAME]]";

import Cpp;

fn Big[N: u32]() -> u32 { return N; }

inline Cpp '''
unsigned CallBig() { return Carbon::Big<4000000000u>(); }
''';

// --- fail_out_of_range.carbon
library "[[@TEST_NAME]]";

import Cpp;

fn Small[unused N: i8]() {}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_out_of_range.carbon:[[@LINE+15]]:20
// CHECK:STDERR:        │ fn Small[unused N: i8]() {}
// CHECK:STDERR:        ·                          ┬
// CHECK:STDERR:        ·                          ╰──┤ candidate template ignored: non-type template
// CHECK:STDERR:        ·                             │ argument evaluates to 300, which cannot be
// CHECK:STDERR:        ·                             │ narrowed to type 'signed char' for template
// CHECK:STDERR:        ·                             │ parameter 'N'
// CHECK:STDERR:        ·                             │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ void CallSmall() { Carbon::Small<300>(); }
// CHECK:STDERR:        ·                    ━━━━━━━━━┳━━━━━━━━
// CHECK:STDERR:        ·                             ┗━━┫ error: no matching function for call to 'Small'
// CHECK:STDERR:        ·                                ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
void CallSmall() { Carbon::Small<300>(); }
''';

// --- fail_class_param.carbon
library "[[@TEST_NAME]]";

import Cpp;

// CHECK:STDERR:        ╭─┤ fail_class_param.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ class Fixed(N: i32) {}
// CHECK:STDERR:        · ━━━━━┳━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·      ┗━━┫ error: semantics TODO: `binding maps to a non-type template parameter`
// CHECK:STDERR:        ·         ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class Fixed(N: i32) {}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_class_param.carbon:[[@LINE+7]]:9
// CHECK:STDERR: ->     │ Carbon::Fixed<2>* p;
// CHECK:STDERR:        · ───────╴╻
// CHECK:STDERR:        ·         ┗━━┫ error: no template named 'Fixed' in namespace 'Carbon'
// CHECK:STDERR:        ·            ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
Carbon::Fixed<2>* p;
''';

// CHECK:STDOUT: --- int_param.carbon = $int_param
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %N.patt.d64: %pattern_type.d94 = symbolic_binding_pattern N, 0 [symbolic]
// CHECK:STDOUT:   %N.c34: %i32 = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Constant.type: type = fn_type @Constant [concrete]
// CHECK:STDOUT:   %Constant: %Constant.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound.ed4: <bound method> = bound_method %N.c34, %Int.as.Copy.impl.Op.cae [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.a53: <bound method> = bound_method %N.c34, %Int.as.Copy.impl.Op.specific_fn [symbolic]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b3c: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.fb0: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT:   %Constant.specific_fn.be2: <specific function> = specific_function %Constant, @Constant(%int_3.9f3) [concrete]
// CHECK:STDOUT:   %int_-4.7c4: Core.IntLiteral = int_value -4 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5ae: <bound method> = bound_method %int_-4.7c4, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.395: <bound method> = bound_method %int_-4.7c4, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_-4.d3d: %i32 = int_value -4 [concrete]
// CHECK:STDOUT:   %Constant.specific_fn.3ec: <specific function> = specific_function %Constant, @Constant(%int_-4.d3d) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound.a06: <bound method> = bound_method %int_3.9f3, %Int.as.Copy.impl.Op.cae [concrete]
// CHECK:STDOUT:   %bound_method.c89: <bound method> = bound_method %int_3.9f3, %Int.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound.2a2: <bound method> = bound_method %int_-4.d3d, %Int.as.Copy.impl.Op.cae [concrete]
// CHECK:STDOUT:   %bound_method.feb: <bound method> = bound_method %int_-4.d3d, %Int.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Constant.decl: %Constant.type = fn_decl @Constant [concrete = constants.%Constant] {
// CHECK:STDOUT:     %N.patt.loc6_14.1: %pattern_type.d94 = symbolic_binding_pattern N, 0 [symbolic = %N.patt.loc6_14.2 (constants.%N.patt.d64)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc6_26 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc6_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc6_26: Core.Form = init_form %i32.loc6_26 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %.loc6_16: type = splice_block %i32.loc6_16 [concrete = constants.%i32] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %i32.loc6_16: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %N.loc6_14.2: %i32 = symbolic_binding N, 0 [symbolic = %N.loc6_14.1 (constants.%N.c34)]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %impl.elem0.loc6_30.1: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc6_30.1: <bound method> = bound_method constants.%int_3.1ba, %impl.elem0.loc6_30.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b3c]
// CHECK:STDOUT:   %specific_fn.loc6_30.1: <specific function> = specific_function %impl.elem0.loc6_30.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_30.2: <bound method> = bound_method constants.%int_3.1ba, %specific_fn.loc6_30.1 [concrete = constants.%bound_method.fb0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc6_30.1: init %i32 = call %bound_method.loc6_30.2(constants.%int_3.1ba) [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc6_30.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc6_30.1 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc6_30.2: %i32 = converted constants.%int_3.1ba, %.loc6_30.1 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %impl.elem0.loc6_30.2: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc6_30.3: <bound method> = bound_method constants.%int_-4.7c4, %impl.elem0.loc6_30.2 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5ae]
// CHECK:STDOUT:   %specific_fn.loc6_30.2: <specific function> = specific_function %impl.elem0.loc6_30.2, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_30.4: <bound method> = bound_method constants.%int_-4.7c4, %specific_fn.loc6_30.2 [concrete = constants.%bound_method.395]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc6_30.2: init %i32 = call %bound_method.loc6_30.4(constants.%int_-4.7c4) [concrete = constants.%int_-4.d3d]
// CHECK:STDOUT:   %.loc6_30.3: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc6_30.2 [concrete = constants.%int_-4.d3d]
// CHECK:STDOUT:   %.loc6_30.4: %i32 = converted constants.%int_-4.7c4, %.loc6_30.3 [concrete = constants.%int_-4.d3d]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Constant(%N.loc6_14.2: %i32) {
// CHECK:STDOUT:   %N.patt.loc6_14.2: %pattern_type.d94 = symbolic_binding_pattern N, 0 [symbolic = %N.patt.loc6_14.2 (constants.%N.patt.d64)]
// CHECK:STDOUT:   %N.loc6_14.1: %i32 = symbolic_binding N, 0 [symbolic = %N.loc6_14.1 (constants.%N.c34)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound: <bound method> = bound_method %N.loc6_14.1, constants.%Int.as.Copy.impl.Op.cae [symbolic = %Int.as.Copy.impl.Op.bound (constants.%Int.as.Copy.impl.Op.bound.ed4)]
// CHECK:STDOUT:   %bound_method.loc6_39.3: <bound method> = bound_method %N.loc6_14.1, constants.%Int.as.Copy.impl.Op.specific_fn [symbolic = %bound_method.loc6_39.3 (constants.%bound_method.a53)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %N.ref: %i32 = name_ref N, %N.loc6_14.2 [symbolic = %N.loc6_14.1 (constants.%N.c34)]
// CHECK:STDOUT:     %impl.elem0: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:     %bound_method.loc6_39.1: <bound method> = bound_method %N.ref, %impl.elem0 [symbolic = %Int.as.Copy.impl.Op.bound (constants.%Int.as.Copy.impl.Op.bound.ed4)]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc6_39.2: <bound method> = bound_method %N.ref, %specific_fn [symbolic = %bound_method.loc6_39.3 (constants.%bound_method.a53)]
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc6_39.2(%N.ref) [symbolic = %N.loc6_14.1 (constants.%N.c34)]
// CHECK:STDOUT:     return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Constant__carbon_thunk.e5213e63d0e37a17(%_.param: ref %i32) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Constant__carbon_thunk.e5213e63d0e37a17.ref: %Constant.type = name_ref Constant__carbon_thunk.e5213e63d0e37a17, file.%Constant.decl [concrete = constants.%Constant]
// CHECK:STDOUT:   %Constant.specific_fn: <specific function> = specific_function %Constant__carbon_thunk.e5213e63d0e37a17.ref, @Constant(constants.%int_3.9f3) [concrete = constants.%Constant.specific_fn.be2]
// CHECK:STDOUT:   %Constant.call: init %i32 = call %Constant.specific_fn()
// CHECK:STDOUT:   assign %_.param, %Constant.call
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Constant__carbon_thunk.a621b629ebdabac4(%_.param: ref %i32) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Constant__carbon_thunk.a621b629ebdabac4.ref: %Constant.type = name_ref Constant__carbon_thunk.a621b629ebdabac4, file.%Constant.decl [concrete = constants.%Constant]
// CHECK:STDOUT:   %Constant.specific_fn: <specific function> = specific_function %Constant__carbon_thunk.a621b629ebdabac4.ref, @Constant(constants.%int_-4.d3d) [concrete = constants.%Constant.specific_fn.3ec]
// CHECK:STDOUT:   %Constant.call: init %i32 = call %Constant.specific_fn()
// CHECK:STDOUT:   assign %_.param, %Constant.call
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Constant(constants.%N.c34) {
// CHECK:STDOUT:   %N.patt.loc6_14.2 => constants.%N.patt.d64
// CHECK:STDOUT:   %N.loc6_14.1 => constants.%N.c34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Constant(constants.%int_3.9f3) {
// CHECK:STDOUT:   %N.patt.loc6_14.2 => constants.%N.patt.d64
// CHECK:STDOUT:   %N.loc6_14.1 => constants.%int_3.9f3
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound => constants.%Int.as.Copy.impl.Op.bound.a06
// CHECK:STDOUT:   %bound_method.loc6_39.3 => constants.%bound_method.c89
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Constant(constants.%int_-4.d3d) {
// CHECK:STDOUT:   %N.patt.loc6_14.2 => constants.%N.patt.d64
// CHECK:STDOUT:   %N.loc6_14.1 => constants.%int_-4.d3d
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound => constants.%Int.as.Copy.impl.Op.bound.2a2
// CHECK:STDOUT:   %bound_method.loc6_39.3 => constants.%bound_method.feb
// CHECK:STDOUT: }
// CHECK:STDOUT:
