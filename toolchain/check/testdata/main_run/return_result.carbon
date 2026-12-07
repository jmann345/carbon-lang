// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/main_run/return_result.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/main_run/return_result.carbon

// The `Result` entry-point shapes of decision D10 (docs/design/
// error_handling.md, "Entry point"; fork/eh/plan.md §1.A.5):
// `IsValidEntryPointReturnType` accepts a `Core.Result(T, E)` specific whose
// success type is exactly `()` or `i32`, for any `E`, so `?` is usable in
// `Run` itself. The success type is matched by `TypeId` equality like the
// plain `-> i32` shape — `fail_adapter_success_type` pins that an adapter
// over `i32` is rejected in the `Result` position exactly as `-> Adapter`
// is rejected today. Lowering (lower/testdata/main_run/return_result.carbon)
// gives these functions the C ABI `i32 main()` and the exit-code epilogue.

// --- unit_success.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Run() -> Core.Result((), i32) {
  return Core.Result((), i32).Success(());
}
//@dump-sem-ir-end

// --- i32_success.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Run() -> Core.Result(i32, i32) {
  return Core.Result(i32, i32).Success(3);
}
//@dump-sem-ir-end

// --- with_question.carbon
library "[[@TEST_NAME]]";

fn Fails(n: i32) -> Core.Result((), i32) {
  return Core.Result((), i32).Failure(n);
}

//@dump-sem-ir-begin
fn Run() -> Core.Result((), i32) {
  Fails(7)?;
  return Core.Result((), i32).Success(());
}
//@dump-sem-ir-end

// --- fail_bad_success_type.carbon
library "[[@TEST_NAME]]";

// Only `()` and `i32` are D10 success types.
// CHECK:STDERR:        ╭─┤ fail_bad_success_type.carbon:[[@LINE+9]]:1
// CHECK:STDERR: ->     │ fn Run() -> Core.Result(i64, i32) {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: invalid return type for `Main.Run` function; expected `fn (...)`,
// CHECK:STDERR:        ·    ┃        `fn (...) -> i32`, `fn (...) -> Core.Result((), E)`, or
// CHECK:STDERR:        ·    ┃        `fn (...) -> Core.Result(i32, E)`
// CHECK:STDERR:        ·    ┃        [InvalidMainRunReturnType]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Run() -> Core.Result(i64, i32) {
  return Core.Result(i64, i32).Success(0);
}

// --- fail_non_result_class.carbon
library "[[@TEST_NAME]]";

class C {
  var x: i32;
}

// CHECK:STDERR:        ╭─┤ fail_non_result_class.carbon:[[@LINE+9]]:1
// CHECK:STDERR: ->     │ fn Run() -> C {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: invalid return type for `Main.Run` function; expected `fn (...)`,
// CHECK:STDERR:        ·    ┃        `fn (...) -> i32`, `fn (...) -> Core.Result((), E)`, or
// CHECK:STDERR:        ·    ┃        `fn (...) -> Core.Result(i32, E)`
// CHECK:STDERR:        ·    ┃        [InvalidMainRunReturnType]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Run() -> C {
  return {.x = 0};
}

// --- fail_adapter_success_type.carbon
library "[[@TEST_NAME]]";

// An adapter over `i32` is an SF-6-admissible payload, so the specific
// itself is fine; the entry-point check still rejects it, as it rejects the
// plain `fn Run() -> Code` shape.
class Code {
  adapt i32;
}

// CHECK:STDERR:        ╭─┤ fail_adapter_success_type.carbon:[[@LINE+9]]:1
// CHECK:STDERR: ->     │ fn Run() -> Core.Result(Code, i32) {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: invalid return type for `Main.Run` function; expected `fn (...)`,
// CHECK:STDERR:        ·    ┃        `fn (...) -> i32`, `fn (...) -> Core.Result((), E)`, or
// CHECK:STDERR:        ·    ┃        `fn (...) -> Core.Result(i32, E)`
// CHECK:STDERR:        ·    ┃        [InvalidMainRunReturnType]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Run() -> Core.Result(Code, i32) {
  return Core.Result(Code, i32).Failure(1);
}

// CHECK:STDOUT: --- unit_success.carbon = $unit_success
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Result.type: type = parameterized_class_name_type @Result [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Result.generic: %Result.type = struct_value () [concrete]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Result.Success.type.1d4: type = fn_type @Result.Success, @Result(%T, %E) [symbolic]
// CHECK:STDOUT:   %Result.Success.4c8: %Result.Success.type.1d4 = struct_value () [symbolic]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Result.1fb: type = class_type @Result, @Result(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %.e99: Core.Form = init_form %Result.1fb [concrete]
// CHECK:STDOUT:   %pattern_type.14a: type = pattern_type %Result.1fb [concrete]
// CHECK:STDOUT:   %return.param_patt.ecf: %pattern_type.14a = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.486: %pattern_type.14a = return_slot_pattern %return.param_patt.ecf, %Result.1fb [concrete]
// CHECK:STDOUT:   %Run.type: type = fn_type @Run [concrete]
// CHECK:STDOUT:   %Run: %Run.type = struct_value () [concrete]
// CHECK:STDOUT:   %Result.Success.type.634: type = fn_type @Result.Success, @Result(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %Result.Success.91d: %Result.Success.type.634 = struct_value () [concrete]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Result.Success.91d, @Result.Success(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Result = %Core.Result
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Result: %Result.type = import_ref Core//prelude/types/result, Result, loaded [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %Core.import_ref.5a4: @Result.%Result.Success.type (%Result.Success.type.1d4) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Success (constants.%Result.Success.4c8)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Run.decl: %Run.type = fn_decl @Run [concrete = constants.%Run] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.14a = out_param_pattern [concrete = constants.%return.param_patt.ecf]
// CHECK:STDOUT:     %return.patt: %pattern_type.14a = return_slot_pattern %return.param_patt, %Result.loc4 [concrete = constants.%return.patt.486]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc4: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Result.ref.loc4: %Result.type = name_ref Result, imports.%Core.Result [concrete = constants.%Result.generic]
// CHECK:STDOUT:     %.loc4_26: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:     %i32.loc4: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc4_32.2: type = converted %.loc4_26, constants.%empty_tuple.type [concrete = constants.%empty_tuple.type]
// CHECK:STDOUT:     %Result.loc4: type = class_type @Result, @Result(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.1fb]
// CHECK:STDOUT:     %.loc4_32.3: Core.Form = init_form %Result.loc4 [concrete = constants.%.e99]
// CHECK:STDOUT:     %return.param: ref %Result.1fb = out_param call_param0
// CHECK:STDOUT:     %return: ref %Result.1fb = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %Result.1fb {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Core.ref.loc5: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Result.ref.loc5: %Result.type = name_ref Result, imports.%Core.Result [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %.loc5_23: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %i32.loc5: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %.loc5_29: type = converted %.loc5_23, constants.%empty_tuple.type [concrete = constants.%empty_tuple.type]
// CHECK:STDOUT:   %Result.loc5: type = class_type @Result, @Result(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.1fb]
// CHECK:STDOUT:   %.loc5_30: %Result.Success.type.634 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.Success.91d]
// CHECK:STDOUT:   %Success.ref: %Result.Success.type.634 = name_ref Success, %.loc5_30 [concrete = constants.%Result.Success.91d]
// CHECK:STDOUT:   %.loc5_40.1: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Success.ref, @Result.Success(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc4_32.1: ref %Result.1fb = splice_block %return.param {}
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc5_40.2: %empty_tuple.type = converted %.loc5_40.1, %empty_tuple [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Result.Success.call: init %Result.1fb to %.loc4_32.1 = call %Result.Success.specific_fn(%.loc5_40.2)
// CHECK:STDOUT:   return %Result.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- i32_success.carbon = $i32_success
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Result.type: type = parameterized_class_name_type @Result [concrete]
// CHECK:STDOUT:   %Result.generic: %Result.type = struct_value () [concrete]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Result.Success.type.1d4: type = fn_type @Result.Success, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Success.4c8: %Result.Success.type.1d4 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Result.355: type = class_type @Result, @Result(%i32, %i32) [concrete]
// CHECK:STDOUT:   %.170: Core.Form = init_form %Result.355 [concrete]
// CHECK:STDOUT:   %pattern_type.af3: type = pattern_type %Result.355 [concrete]
// CHECK:STDOUT:   %return.param_patt.eff: %pattern_type.af3 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.432: %pattern_type.af3 = return_slot_pattern %return.param_patt.eff, %Result.355 [concrete]
// CHECK:STDOUT:   %Run.type: type = fn_type @Run [concrete]
// CHECK:STDOUT:   %Run: %Run.type = struct_value () [concrete]
// CHECK:STDOUT:   %Result.Success.type.fd8: type = fn_type @Result.Success, @Result(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Result.Success.4f7: %Result.Success.type.fd8 = struct_value () [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Result.Success.4f7, @Result.Success(%i32, %i32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Result = %Core.Result
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Result: %Result.type = import_ref Core//prelude/types/result, Result, loaded [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %Core.import_ref.5a4: @Result.%Result.Success.type (%Result.Success.type.1d4) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Success (constants.%Result.Success.4c8)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Run.decl: %Run.type = fn_decl @Run [concrete = constants.%Run] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.af3 = out_param_pattern [concrete = constants.%return.param_patt.eff]
// CHECK:STDOUT:     %return.patt: %pattern_type.af3 = return_slot_pattern %return.param_patt, %Result.loc4 [concrete = constants.%return.patt.432]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc4: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Result.ref.loc4: %Result.type = name_ref Result, imports.%Core.Result [concrete = constants.%Result.generic]
// CHECK:STDOUT:     %i32.loc4_25: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.loc4_30: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Result.loc4: type = class_type @Result, @Result(constants.%i32, constants.%i32) [concrete = constants.%Result.355]
// CHECK:STDOUT:     %.loc4_33.2: Core.Form = init_form %Result.loc4 [concrete = constants.%.170]
// CHECK:STDOUT:     %return.param: ref %Result.355 = out_param call_param0
// CHECK:STDOUT:     %return: ref %Result.355 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %Result.355 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Core.ref.loc5: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Result.ref.loc5: %Result.type = name_ref Result, imports.%Core.Result [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %i32.loc5_22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc5_27: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Result.loc5: type = class_type @Result, @Result(constants.%i32, constants.%i32) [concrete = constants.%Result.355]
// CHECK:STDOUT:   %.loc5_31: %Result.Success.type.fd8 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%i32, constants.%i32) [concrete = constants.%Result.Success.4f7]
// CHECK:STDOUT:   %Success.ref: %Result.Success.type.fd8 = name_ref Success, %.loc5_31 [concrete = constants.%Result.Success.4f7]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Success.ref, @Result.Success(constants.%i32, constants.%i32) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc4_33.1: ref %Result.355 = splice_block %return.param {}
// CHECK:STDOUT:   %impl.elem0: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc5_40.1: <bound method> = bound_method %int_3, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_40.2: <bound method> = bound_method %int_3, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc5_40.2(%int_3) [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc5_40.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc5_40.2: %i32 = converted %int_3, %.loc5_40.1 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %Result.Success.call: init %Result.355 to %.loc4_33.1 = call %Result.Success.specific_fn(%.loc5_40.2)
// CHECK:STDOUT:   return %Result.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- with_question.carbon = $with_question
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Result.type: type = parameterized_class_name_type @Result [concrete]
// CHECK:STDOUT:   %Result.generic: %Result.type = struct_value () [concrete]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Result.Success.type.1d4: type = fn_type @Result.Success, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Success.4c8: %Result.Success.type.1d4 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %Result.1fb: type = class_type @Result, @Result(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %.e99: Core.Form = init_form %Result.1fb [concrete]
// CHECK:STDOUT:   %pattern_type.14a: type = pattern_type %Result.1fb [concrete]
// CHECK:STDOUT:   %return.param_patt.ecf: %pattern_type.14a = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.486: %pattern_type.14a = return_slot_pattern %return.param_patt.ecf, %Result.1fb [concrete]
// CHECK:STDOUT:   %Fails.type: type = fn_type @Fails [concrete]
// CHECK:STDOUT:   %Fails: %Fails.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.9fb: type = tuple_type (%empty_tuple.type) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.9f5: type = custom_layout_type {size=4, align=4, .Success@0: %tuple.type.9fb, .Failure@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.7a5: type = struct_type {.discriminant: %u1, .payload: %.9f5} [concrete]
// CHECK:STDOUT:   %Result.Success.type.634: type = fn_type @Result.Success, @Result(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %Result.Success.91d: %Result.Success.type.634 = struct_value () [concrete]
// CHECK:STDOUT:   %Run.type: type = fn_type @Run [concrete]
// CHECK:STDOUT:   %Run: %Run.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f1: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.a5e: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_7.a13: %i32 = int_value 7 [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.a33: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.ec5: %Result.as.Try.impl.FromBreak.type.a33 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.0b5: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.a20: %Result.as.Try.impl.Branch.type.0b5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Try.impl_witness.d4b: <witness> = impl_witness imports.%Try.impl_witness_table, @Result.as.Try.impl(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %Try.facet.af3: %Try.type = facet_value %Result.1fb, (%Try.impl_witness.d4b) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.4c0: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.af3) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.699: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.af3) [concrete]
// CHECK:STDOUT:   %.201: type = fn_type_with_self_type %Try.WithSelf.Branch.type.4c0, %Try.facet.af3 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.3a1: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.014: %Result.as.Try.impl.Branch.type.3a1 = struct_value () [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.ee0: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.021: %Result.as.Try.impl.FromBreak.type.ee0 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.794: type = class_type @ControlFlow, @ControlFlow(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.specific_fn.b5c: <specific function> = specific_function %Result.as.Try.impl.Branch.014, @Result.as.Try.impl.Branch(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %.a9b6: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.9fb, .Break@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.6e4: type = struct_type {.discriminant: %u1, .payload: %.a9b6} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.87c: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %.55c: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.699, %Try.facet.af3 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Result.as.Try.impl.FromBreak.021, @Result.as.Try.impl.FromBreak(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_11.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_11.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f89: %SubobjectDestroy.type = facet_value %empty_tuple.type, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.674: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.939: %Destroy.type = facet_value %empty_tuple.type, (%DestroyImpl.impl_witness.674, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_11.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_11.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6fc: %SubobjectDestroy.type = facet_value %.a9b6, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.c2d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6fc) [concrete]
// CHECK:STDOUT:   %Destroy.facet.b29: %Destroy.type = facet_value %.a9b6, (%DestroyImpl.impl_witness.c2d, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_11.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.330: %SubobjectDestroy.type = facet_value %ControlFlow.794, (%custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.a20: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.330) [concrete]
// CHECK:STDOUT:   %Destroy.facet.783: %Destroy.type = facet_value %ControlFlow.794, (%DestroyImpl.impl_witness.a20, %custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_10.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.9: %SubobjectDestroy.WithSelf.Op.type.6870fd.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.810: %SubobjectDestroy.type = facet_value %.9f5, (%custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.737: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.810) [concrete]
// CHECK:STDOUT:   %Destroy.facet.f83: %Destroy.type = facet_value %.9f5, (%DestroyImpl.impl_witness.737, %custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.11: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_10.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.11: %SubobjectDestroy.WithSelf.Op.type.6870fd.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.11: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.11), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.0ee: %SubobjectDestroy.type = facet_value %Result.1fb, (%custom_witness.b80ef6.11) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ac7: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.0ee) [concrete]
// CHECK:STDOUT:   %Destroy.facet.38a: %Destroy.type = facet_value %Result.1fb, (%DestroyImpl.impl_witness.ac7, %custom_witness.b80ef6.11) [concrete]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Result.Success.91d, @Result.Success(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Result = %Core.Result
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .Try = %Core.Try
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Result: %Result.type = import_ref Core//prelude/types/result, Result, loaded [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %Core.import_ref.5a4: @Result.%Result.Success.type (%Result.Success.type.1d4) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Success (constants.%Result.Success.4c8)]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.Try: type = import_ref Core//prelude/try, Try, loaded [concrete = constants.%Try.type]
// CHECK:STDOUT:   %Core.import_ref.0b3 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.6e9 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f1b: @Result.as.Try.impl.%Result.as.Try.impl.Branch.type (%Result.as.Try.impl.Branch.type.0b5) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.Branch (constants.%Result.as.Try.impl.Branch.a20)]
// CHECK:STDOUT:   %Core.import_ref.98d: @Result.as.Try.impl.%Result.as.Try.impl.FromBreak.type (%Result.as.Try.impl.FromBreak.type.a33) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.FromBreak (constants.%Result.as.Try.impl.FromBreak.ec5)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.0b3, %Core.import_ref.6e9, %Core.import_ref.f1b, %Core.import_ref.98d), @Result.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Run.decl: %Run.type = fn_decl @Run [concrete = constants.%Run] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.14a = out_param_pattern [concrete = constants.%return.param_patt.ecf]
// CHECK:STDOUT:     %return.patt: %pattern_type.14a = return_slot_pattern %return.param_patt, %Result.loc8 [concrete = constants.%return.patt.486]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc8: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Result.ref.loc8: %Result.type = name_ref Result, imports.%Core.Result [concrete = constants.%Result.generic]
// CHECK:STDOUT:     %.loc8_26: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:     %i32.loc8: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc8_32.3: type = converted %.loc8_26, constants.%empty_tuple.type [concrete = constants.%empty_tuple.type]
// CHECK:STDOUT:     %Result.loc8: type = class_type @Result, @Result(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.1fb]
// CHECK:STDOUT:     %.loc8_32.4: Core.Form = init_form %Result.loc8 [concrete = constants.%.e99]
// CHECK:STDOUT:     %return.param: ref %Result.1fb = out_param call_param0
// CHECK:STDOUT:     %return: ref %Result.1fb = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %Result.1fb {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Fails.ref: %Fails.type = name_ref Fails, file.%Fails.decl [concrete = constants.%Fails]
// CHECK:STDOUT:   %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:   %.loc9_10.1: ref %Result.1fb = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc9_9: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc9_9.1: <bound method> = bound_method %int_7, %impl.elem0.loc9_9 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f1]
// CHECK:STDOUT:   %specific_fn.loc9_9: <specific function> = specific_function %impl.elem0.loc9_9, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc9_9.2: <bound method> = bound_method %int_7, %specific_fn.loc9_9 [concrete = constants.%bound_method.a5e]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_9: init %i32 = call %bound_method.loc9_9.2(%int_7) [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc9_9.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_9 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc9_9.2: %i32 = converted %int_7, %.loc9_9.1 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %Fails.call: init %Result.1fb to %.loc9_10.1 = call %Fails.ref(%.loc9_9.2)
// CHECK:STDOUT:   %.loc9_10.2: ref %Result.1fb = temporary %.loc9_10.1, %Fails.call
// CHECK:STDOUT:   %impl.elem2: %.201 = impl_witness_access constants.%Try.impl_witness.d4b, element2 [concrete = constants.%Result.as.Try.impl.Branch.014]
// CHECK:STDOUT:   %bound_method.loc9_11.1: <bound method> = bound_method %.loc9_10.2, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc9_11.1: <specific function> = specific_function %impl.elem2, @Result.as.Try.impl.Branch(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.b5c]
// CHECK:STDOUT:   %bound_method.loc9_11.2: <bound method> = bound_method %.loc9_10.2, %specific_fn.loc9_11.1
// CHECK:STDOUT:   %.loc9_11.1: ref %ControlFlow.794 = temporary_storage
// CHECK:STDOUT:   %.loc9_10.3: %Result.1fb = acquire_value %.loc9_10.2
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.call: init %ControlFlow.794 to %.loc9_11.1 = call %bound_method.loc9_11.2(%.loc9_10.3)
// CHECK:STDOUT:   %.loc9_11.2: ref %ControlFlow.794 = temporary %.loc9_11.1, %Result.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc9_11.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc9_11.3: <bound method> = bound_method %int_1, %impl.elem0.loc9_11.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc9_11.2: <specific function> = specific_function %impl.elem0.loc9_11.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc9_11.4: <bound method> = bound_method %int_1, %specific_fn.loc9_11.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_11: init %u1 = call %bound_method.loc9_11.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc9_11.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_11 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc9_11.4: %u1 = converted %int_1, %.loc9_11.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc9_11.5: ref %u1 = class_element_access %.loc9_11.2, element0
// CHECK:STDOUT:   %impl.elem0.loc9_11.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc9_11.5: <bound method> = bound_method %.loc9_11.4, %impl.elem0.loc9_11.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc9_11.3: <specific function> = specific_function %impl.elem0.loc9_11.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc9_11.6: <bound method> = bound_method %.loc9_11.4, %specific_fn.loc9_11.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc9_11.6: %u1 = acquire_value %.loc9_11.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc9_11.6(%.loc9_11.4, %.loc9_11.6)
// CHECK:STDOUT:   %.loc9_11.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc9_11.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc9_11.7
// CHECK:STDOUT:   if %.loc9_11.8 br !.loc9_11.1 else br !.loc9_11.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc9_11.1:
// CHECK:STDOUT:   %.loc9_11.9: ref %.a9b6 = class_element_access %.loc9_11.2, element1
// CHECK:STDOUT:   %.loc9_11.10: ref %tuple.type.294 = class_element_access %.loc9_11.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc9_11.1: ref %i32 = tuple_access %.loc9_11.10, element0
// CHECK:STDOUT:   %.loc9_11.11: %i32 = acquire_value %tuple.elem0.loc9_11.1
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Result.1fb, (constants.%Try.impl_witness.d4b) [concrete = constants.%Try.facet.af3]
// CHECK:STDOUT:   %.loc9_11.12: %Try.type = converted constants.%Result.1fb, %Try.facet [concrete = constants.%Try.facet.af3]
// CHECK:STDOUT:   %impl.elem3: %.55c = impl_witness_access constants.%Try.impl_witness.d4b, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.021]
// CHECK:STDOUT:   %specific_fn.loc9_11.4: <specific function> = specific_function %impl.elem3, @Result.as.Try.impl.FromBreak(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc8_32.1: ref %Result.1fb = splice_block %return.param {}
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.call: init %Result.1fb to %.loc8_32.1 = call %specific_fn.loc9_11.4(%.loc9_11.11)
// CHECK:STDOUT:   %Destroy.facet.loc9_11.1: %Destroy.type = facet_value constants.%ControlFlow.794, (constants.%DestroyImpl.impl_witness.a20, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   %.loc9_11.13: %Destroy.type = converted constants.%ControlFlow.794, %Destroy.facet.loc9_11.1 [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   %Destroy.facet.loc9_11.2: %Destroy.type = facet_value constants.%ControlFlow.794, (constants.%DestroyImpl.impl_witness.a20, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   %.loc9_11.14: %Destroy.type = converted constants.%ControlFlow.794, %Destroy.facet.loc9_11.2 [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_11.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc9_11.2)
// CHECK:STDOUT:   %Destroy.facet.loc9_10.1: %Destroy.type = facet_value constants.%Result.1fb, (constants.%DestroyImpl.impl_witness.ac7, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   %.loc9_10.4: %Destroy.type = converted constants.%Result.1fb, %Destroy.facet.loc9_10.1 [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   %Destroy.facet.loc9_10.2: %Destroy.type = facet_value constants.%Result.1fb, (constants.%DestroyImpl.impl_witness.ac7, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   %.loc9_10.5: %Destroy.type = converted constants.%Result.1fb, %Destroy.facet.loc9_10.2 [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_10.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc9_10.2)
// CHECK:STDOUT:   return %Result.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc9_11.2:
// CHECK:STDOUT:   %.loc9_11.15: ref %.a9b6 = class_element_access %.loc9_11.2, element1
// CHECK:STDOUT:   %.loc9_11.16: ref %tuple.type.9fb = class_element_access %.loc9_11.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc9_11.2: ref %empty_tuple.type = tuple_access %.loc9_11.16, element0
// CHECK:STDOUT:   %empty_tuple.loc9: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc9_11.17: %empty_tuple.type = converted %tuple.elem0.loc9_11.2, %empty_tuple.loc9 [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Destroy.facet.loc9_11.3: %Destroy.type = facet_value constants.%ControlFlow.794, (constants.%DestroyImpl.impl_witness.a20, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   %.loc9_11.18: %Destroy.type = converted constants.%ControlFlow.794, %Destroy.facet.loc9_11.3 [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   %Destroy.facet.loc9_11.4: %Destroy.type = facet_value constants.%ControlFlow.794, (constants.%DestroyImpl.impl_witness.a20, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   %.loc9_11.19: %Destroy.type = converted constants.%ControlFlow.794, %Destroy.facet.loc9_11.4 [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_11.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc9_11.2)
// CHECK:STDOUT:   %Destroy.facet.loc9_10.3: %Destroy.type = facet_value constants.%Result.1fb, (constants.%DestroyImpl.impl_witness.ac7, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   %.loc9_10.6: %Destroy.type = converted constants.%Result.1fb, %Destroy.facet.loc9_10.3 [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   %Destroy.facet.loc9_10.4: %Destroy.type = facet_value constants.%Result.1fb, (constants.%DestroyImpl.impl_witness.ac7, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   %.loc9_10.7: %Destroy.type = converted constants.%Result.1fb, %Destroy.facet.loc9_10.4 [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_10.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc9_10.2)
// CHECK:STDOUT:   %Core.ref.loc10: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Result.ref.loc10: %Result.type = name_ref Result, imports.%Core.Result [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %.loc10_23: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %i32.loc10: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %.loc10_29: type = converted %.loc10_23, constants.%empty_tuple.type [concrete = constants.%empty_tuple.type]
// CHECK:STDOUT:   %Result.loc10: type = class_type @Result, @Result(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.1fb]
// CHECK:STDOUT:   %.loc10_30: %Result.Success.type.634 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.Success.91d]
// CHECK:STDOUT:   %Success.ref: %Result.Success.type.634 = name_ref Success, %.loc10_30 [concrete = constants.%Result.Success.91d]
// CHECK:STDOUT:   %.loc10_40.1: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Success.ref, @Result.Success(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc8_32.2: ref %Result.1fb = splice_block %return.param {}
// CHECK:STDOUT:   %empty_tuple.loc10: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc10_40.2: %empty_tuple.type = converted %.loc10_40.1, %empty_tuple.loc10 [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Result.Success.call: init %Result.1fb to %.loc8_32.2 = call %Result.Success.specific_fn(%.loc10_40.2)
// CHECK:STDOUT:   return %Result.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_11.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_11.2(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_11.3(%self.param: ref %tuple.type.9fb) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %empty_tuple.type = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc9_11.1: %Destroy.type = facet_value constants.%empty_tuple.type, (constants.%DestroyImpl.impl_witness.674, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.939]
// CHECK:STDOUT:   %.loc9_11.1: %Destroy.type = converted constants.%empty_tuple.type, %Destroy.facet.loc9_11.1 [concrete = constants.%Destroy.facet.939]
// CHECK:STDOUT:   %Destroy.facet.loc9_11.2: %Destroy.type = facet_value constants.%empty_tuple.type, (constants.%DestroyImpl.impl_witness.674, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.939]
// CHECK:STDOUT:   %.loc9_11.2: %Destroy.type = converted constants.%empty_tuple.type, %Destroy.facet.loc9_11.2 [concrete = constants.%Destroy.facet.939]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_11.4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_11.5(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc9_11.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc9_11.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc9_11.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc9_11.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc9_11.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc9_11.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_11.6(%self.param: ref %.a9b6) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_11.7(%self.param: ref %struct_type.discriminant.payload.6e4) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc9_11.1: ref %.a9b6 = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc9_11.1: %Destroy.type = facet_value constants.%.a9b6, (constants.%DestroyImpl.impl_witness.c2d, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.b29]
// CHECK:STDOUT:   %.loc9_11.2: %Destroy.type = converted constants.%.a9b6, %Destroy.facet.loc9_11.1 [concrete = constants.%Destroy.facet.b29]
// CHECK:STDOUT:   %Destroy.facet.loc9_11.2: %Destroy.type = facet_value constants.%.a9b6, (constants.%DestroyImpl.impl_witness.c2d, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.b29]
// CHECK:STDOUT:   %.loc9_11.3: %Destroy.type = converted constants.%.a9b6, %Destroy.facet.loc9_11.2 [concrete = constants.%Destroy.facet.b29]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_11.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc9_11.1)
// CHECK:STDOUT:   %.loc9_11.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc9_11.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc9_11.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc9_11.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc9_11.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc9_11.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc9_11.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_11.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc9_11.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_11.8(%self.param: ref %ControlFlow.794) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_10.1(%self.param: ref %.9f5) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_10.2(%self.param: ref %struct_type.discriminant.payload.7a5) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc9_10.1: ref %.9f5 = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc9_10.1: %Destroy.type = facet_value constants.%.9f5, (constants.%DestroyImpl.impl_witness.737, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.f83]
// CHECK:STDOUT:   %.loc9_10.2: %Destroy.type = converted constants.%.9f5, %Destroy.facet.loc9_10.1 [concrete = constants.%Destroy.facet.f83]
// CHECK:STDOUT:   %Destroy.facet.loc9_10.2: %Destroy.type = facet_value constants.%.9f5, (constants.%DestroyImpl.impl_witness.737, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.f83]
// CHECK:STDOUT:   %.loc9_10.3: %Destroy.type = converted constants.%.9f5, %Destroy.facet.loc9_10.2 [concrete = constants.%Destroy.facet.f83]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_10.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc9_10.1)
// CHECK:STDOUT:   %.loc9_10.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc9_10.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc9_10.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc9_10.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc9_10.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc9_10.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc9_10.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_10.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc9_10.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_10.3(%self.param: ref %Result.1fb) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
