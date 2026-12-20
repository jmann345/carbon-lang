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
int CallConstant() {
  return Carbon::Constant<3>() + Carbon::Constant<3>() + Carbon::Constant<-4>();
}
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

// --- fail_todo_class_param.carbon
library "[[@TEST_NAME]]";

// A class with a non-type binding is not exported yet.

import Cpp;

// CHECK:STDERR:        ╭─┤ fail_todo_class_param.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ class Fixed(N: i32) {}
// CHECK:STDERR:        · ━━━━━┳━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·      ┗━━┫ error: semantics TODO: `binding maps to a non-type template parameter`
// CHECK:STDERR:        ·         ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class Fixed(N: i32) {}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_class_param.carbon:[[@LINE+7]]:9
// CHECK:STDERR: ->     │ Carbon::Fixed<2>* p;
// CHECK:STDERR:        · ───────╴╻
// CHECK:STDERR:        ·         ┗━━┫ error: no template named 'Fixed' in namespace 'Carbon'
// CHECK:STDERR:        ·            ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
Carbon::Fixed<2>* p;
''';

// --- fail_todo_dependent_array_param.carbon
library "[[@TEST_NAME]]";

// A parameter type that depends on a non-type binding has no C++ type yet.

import Cpp;

// CHECK:STDERR:        ╭─┤ fail_todo_dependent_array_param.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn Fill[N: i32](p: array(i32, N)*) { (*p)[0] = N; }
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                   ┗━━┫ error: semantics TODO: `failed to map Carbon type to C++`
// CHECK:STDERR:        ·                      ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Fill[N: i32](p: array(i32, N)*) { (*p)[0] = N; }

inline Cpp '''
int CallFill() {
  int a[2] = {0, 0};
  // CHECK:STDERR:        ╭─┤ fail_todo_dependent_array_param.carbon:[[@LINE+7]]:11
  // CHECK:STDERR: ->     │   Carbon::Fill<2>(&a);
  // CHECK:STDERR:        ·           ━━┳━
  // CHECK:STDERR:        ·             ┗━━┫ error: no member named 'Fill' in namespace 'Carbon'
  // CHECK:STDERR:        ·                ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Carbon::Fill<2>(&a);
  return a[0];
}
''';

// --- other_constant.carbon
library "[[@TEST_NAME]]";

fn Twice[N: i32]() -> i32 { return N * 2; }

// --- imported_generic.carbon
library "[[@TEST_NAME]]";

import Cpp;
import library "other_constant";

inline Cpp '''
int CallTwice() { return Carbon::Twice<21>(); }
''';

// --- fail_todo_char_param.carbon
library "[[@TEST_NAME]]";

// `char` bindings are not exported as non-type template parameters yet.

import Cpp;

// CHECK:STDERR:        ╭─┤ fail_todo_char_param.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn Letter[unused C: char]() {}
// CHECK:STDERR:        · ━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·      ┗━━┫ error: semantics TODO: `binding maps to a non-type template parameter`
// CHECK:STDERR:        ·         ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Letter[unused C: char]() {}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_char_param.carbon:[[@LINE+15]]:29
// CHECK:STDERR: ->     │ void CallLetter() { Carbon::Letter<'a'>(); }
// CHECK:STDERR:        ·                             ┳━━━━━
// CHECK:STDERR:        ·                             ┗━━┫ error: no member named 'Letter' in namespace
// CHECK:STDERR:        ·                                ┃        'Carbon'
// CHECK:STDERR:        ·                                ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_char_param.carbon:[[@LINE+7]]:41
// CHECK:STDERR: ->     │ void CallLetter() { Carbon::Letter<'a'>(); }
// CHECK:STDERR:        ·                                         ┳
// CHECK:STDERR:        ·                                         ┗━━┫ error: expected expression
// CHECK:STDERR:        ·                                            ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
void CallLetter() { Carbon::Letter<'a'>(); }
''';

// --- fail_todo_enum_param.carbon
library "[[@TEST_NAME]]";

// C++ enum bindings are not exported as non-type template parameters yet.

import Cpp;

inline Cpp '''
enum Color { Red, Green };
''';

// CHECK:STDERR:        ╭─┤ fail_todo_enum_param.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn Paint[unused C: Cpp.Color]() {}
// CHECK:STDERR:        · ━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·      ┗━━┫ error: semantics TODO: `binding maps to a non-type template parameter`
// CHECK:STDERR:        ·         ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Paint[unused C: Cpp.Color]() {}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_enum_param.carbon:[[@LINE+15]]:28
// CHECK:STDERR: ->     │ void CallPaint() { Carbon::Paint<Green>(); }
// CHECK:STDERR:        ·                            ┳━━━━
// CHECK:STDERR:        ·                            ┗━━┫ error: no member named 'Paint' in namespace
// CHECK:STDERR:        ·                               ┃        'Carbon'
// CHECK:STDERR:        ·                               ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_enum_param.carbon:[[@LINE+7]]:41
// CHECK:STDERR: ->     │ void CallPaint() { Carbon::Paint<Green>(); }
// CHECK:STDERR:        ·                                         ┳
// CHECK:STDERR:        ·                                         ┗━━┫ error: expected expression
// CHECK:STDERR:        ·                                            ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
void CallPaint() { Carbon::Paint<Green>(); }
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
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound.ed4: <bound method> = bound_method %N.c34, %Int.as.Copy.impl.Op.cae [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.a53: <bound method> = bound_method %N.c34, %Int.as.Copy.impl.Op.specific_fn [symbolic]
// CHECK:STDOUT:   %int_3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT:   %Constant.specific_fn.be2: <specific function> = specific_function %Constant, @Constant(%int_3) [concrete]
// CHECK:STDOUT:   %int_-4: %i32 = int_value -4 [concrete]
// CHECK:STDOUT:   %Constant.specific_fn.3ec: <specific function> = specific_function %Constant, @Constant(%int_-4) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound.a06: <bound method> = bound_method %int_3, %Int.as.Copy.impl.Op.cae [concrete]
// CHECK:STDOUT:   %bound_method.c89: <bound method> = bound_method %int_3, %Int.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound.2a2: <bound method> = bound_method %int_-4, %Int.as.Copy.impl.Op.cae [concrete]
// CHECK:STDOUT:   %bound_method.feb: <bound method> = bound_method %int_-4, %Int.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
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
// CHECK:STDOUT:   %Constant.specific_fn: <specific function> = specific_function %Constant__carbon_thunk.e5213e63d0e37a17.ref, @Constant(constants.%int_3) [concrete = constants.%Constant.specific_fn.be2]
// CHECK:STDOUT:   %Constant.call: init %i32 = call %Constant.specific_fn()
// CHECK:STDOUT:   assign %_.param, %Constant.call
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Constant__carbon_thunk.a621b629ebdabac4(%_.param: ref %i32) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Constant__carbon_thunk.a621b629ebdabac4.ref: %Constant.type = name_ref Constant__carbon_thunk.a621b629ebdabac4, file.%Constant.decl [concrete = constants.%Constant]
// CHECK:STDOUT:   %Constant.specific_fn: <specific function> = specific_function %Constant__carbon_thunk.a621b629ebdabac4.ref, @Constant(constants.%int_-4) [concrete = constants.%Constant.specific_fn.3ec]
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
// CHECK:STDOUT: specific @Constant(constants.%int_3) {
// CHECK:STDOUT:   %N.patt.loc6_14.2 => constants.%N.patt.d64
// CHECK:STDOUT:   %N.loc6_14.1 => constants.%int_3
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound => constants.%Int.as.Copy.impl.Op.bound.a06
// CHECK:STDOUT:   %bound_method.loc6_39.3 => constants.%bound_method.c89
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Constant(constants.%int_-4) {
// CHECK:STDOUT:   %N.patt.loc6_14.2 => constants.%N.patt.d64
// CHECK:STDOUT:   %N.loc6_14.1 => constants.%int_-4
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound => constants.%Int.as.Copy.impl.Op.bound.2a2
// CHECK:STDOUT:   %bound_method.loc6_39.3 => constants.%bound_method.feb
// CHECK:STDOUT: }
// CHECK:STDOUT:
