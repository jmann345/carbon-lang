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
// CHECK:STDOUT:   %Result.Success.type.8b7: type = fn_type @Result.Success, @Result(%T, %E) [symbolic]
// CHECK:STDOUT:   %Result.Success.7aa: %Result.Success.type.8b7 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %Result.Success.type.ca3: type = fn_type @Result.Success, @Result(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %Result.Success.619: %Result.Success.type.ca3 = struct_value () [concrete]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Result.Success.619, @Result.Success(%empty_tuple.type, %i32) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.727: @Result.%Result.Success.type (%Result.Success.type.8b7) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Success (constants.%Result.Success.7aa)]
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
// CHECK:STDOUT:   %.loc5_30: %Result.Success.type.ca3 = specific_constant imports.%Core.import_ref.727, @Result(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.Success.619]
// CHECK:STDOUT:   %Success.ref: %Result.Success.type.ca3 = name_ref Success, %.loc5_30 [concrete = constants.%Result.Success.619]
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
// CHECK:STDOUT:   %Result.Success.type.8b7: type = fn_type @Result.Success, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Success.7aa: %Result.Success.type.8b7 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %Result.Success.type.a4d: type = fn_type @Result.Success, @Result(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Result.Success.0c2: %Result.Success.type.a4d = struct_value () [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Result.Success.0c2, @Result.Success(%i32, %i32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0f1(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.998: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.485: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.0dc, @Core.IntLiteral.as.ImplicitAs.impl.0f1(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.485) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.035: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.bdd: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.035, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.ce3: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0f1(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.ce3 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.727: @Result.%Result.Success.type (%Result.Success.type.8b7) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Success (constants.%Result.Success.7aa)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.c31: @Core.IntLiteral.as.ImplicitAs.impl.0f1.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0f1.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.998)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.0dc = impl_witness_table (%Core.import_ref.c31), @Core.IntLiteral.as.ImplicitAs.impl.0f1 [concrete]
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
// CHECK:STDOUT:   %.loc5_31: %Result.Success.type.a4d = specific_constant imports.%Core.import_ref.727, @Result(constants.%i32, constants.%i32) [concrete = constants.%Result.Success.0c2]
// CHECK:STDOUT:   %Success.ref: %Result.Success.type.a4d = name_ref Success, %.loc5_31 [concrete = constants.%Result.Success.0c2]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Success.ref, @Result.Success(constants.%i32, constants.%i32) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc4_33.1: ref %Result.355 = splice_block %return.param {}
// CHECK:STDOUT:   %impl.elem0: %.bdd = impl_witness_access constants.%ImplicitAs.impl_witness.485, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b]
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
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %Result.Success.type.8b7: type = fn_type @Result.Success, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Success.7aa: %Result.Success.type.8b7 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %Result.1fb: type = class_type @Result, @Result(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %.e99: Core.Form = init_form %Result.1fb [concrete]
// CHECK:STDOUT:   %pattern_type.14a: type = pattern_type %Result.1fb [concrete]
// CHECK:STDOUT:   %return.param_patt.ecf: %pattern_type.14a = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.486: %pattern_type.14a = return_slot_pattern %return.param_patt.ecf, %Result.1fb [concrete]
// CHECK:STDOUT:   %Fails.type: type = fn_type @Fails [concrete]
// CHECK:STDOUT:   %Fails: %Fails.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %tuple.type.9fb: type = tuple_type (%empty_tuple.type) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.9f5: type = custom_layout_type {size=4, align=4, .Success@0: %tuple.type.9fb, .Failure@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.7a5: type = struct_type {.discriminant: %u1, .payload: %.9f5} [concrete]
// CHECK:STDOUT:   %Result.Success.type.ca3: type = fn_type @Result.Success, @Result(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %Result.Success.619: %Result.Success.type.ca3 = struct_value () [concrete]
// CHECK:STDOUT:   %Run.type: type = fn_type @Run [concrete]
// CHECK:STDOUT:   %Run: %Run.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.0f1(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.998: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.485: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.0dc, @Core.IntLiteral.as.ImplicitAs.impl.0f1(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d56: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.485) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.035: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d56) [concrete]
// CHECK:STDOUT:   %.bdd: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.035, %ImplicitAs.facet.d56 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.ce3: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.0f1(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.ce3 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.90b: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.e95: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.866: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.e95 [concrete]
// CHECK:STDOUT:   %int_7.a13: %i32 = int_value 7 [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.602: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.eee: %Result.as.Try.impl.FromBreak.type.602 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.181: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.60a: %Result.as.Try.impl.Branch.type.181 = struct_value () [symbolic]
// CHECK:STDOUT:   %Try.impl_witness.0db: <witness> = impl_witness imports.%Try.impl_witness_table, @Result.as.Try.impl(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %Try.facet.ea1: %Try.type = facet_value %Result.1fb, (%Try.impl_witness.0db) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.bdd: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.ea1) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.f0d: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.ea1) [concrete]
// CHECK:STDOUT:   %.df1: type = fn_type_with_self_type %Try.WithSelf.Branch.type.bdd, %Try.facet.ea1 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.3ad: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.ef8: %Result.as.Try.impl.Branch.type.3ad = struct_value () [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.abc: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.c9f: %Result.as.Try.impl.FromBreak.type.abc = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.794: type = class_type @ControlFlow, @ControlFlow(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.specific_fn.4ba: <specific function> = specific_function %Result.as.Try.impl.Branch.ef8, @Result.as.Try.impl.Branch(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %.a9b6: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.9fb, .Break@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.6e4: type = struct_type {.discriminant: %u1, .payload: %.a9b6} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.035: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.5f2(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.973: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.035 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.23c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.1c3, @Core.IntLiteral.as.ImplicitAs.impl.5f2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.8ab: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.23c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c25: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.8ab) [concrete]
// CHECK:STDOUT:   %.1ac: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c25, %ImplicitAs.facet.8ab [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.249: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.5f2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.249 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b09: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.ea6: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ea0: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.ea6 [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.8ae: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.9a2(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.b74: %UInt.as.EqWith.impl.Equal.type.8ae = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.eae: <witness> = impl_witness imports.%EqWith.impl_witness_table.0bb, @UInt.as.EqWith.impl.9a2(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.c93: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.eae) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.85d: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.c93) [concrete]
// CHECK:STDOUT:   %.f16: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.85d, %EqWith.facet.c93 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.4a6: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.9a2(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.e1e: %UInt.as.EqWith.impl.Equal.type.4a6 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.e1e [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.ddd: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.e1e, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.3d7: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.ddd [concrete]
// CHECK:STDOUT:   %.f2f: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.f0d, %Try.facet.ea1 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Result.as.Try.impl.FromBreak.c9f, @Result.as.Try.impl.FromBreak(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Result.Success.619, @Result.Success(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Result = %Core.Result
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .Try = %Core.Try
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Result: %Result.type = import_ref Core//prelude/types/result, Result, loaded [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %Core.import_ref.727: @Result.%Result.Success.type (%Result.Success.type.8b7) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Success (constants.%Result.Success.7aa)]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.c31: @Core.IntLiteral.as.ImplicitAs.impl.0f1.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0f1.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.998)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.0dc = impl_witness_table (%Core.import_ref.c31), @Core.IntLiteral.as.ImplicitAs.impl.0f1 [concrete]
// CHECK:STDOUT:   %Core.Try: type = import_ref Core//prelude/try, Try, loaded [concrete = constants.%Try.type]
// CHECK:STDOUT:   %Core.import_ref.0b3 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.6e9 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.0c1: @Result.as.Try.impl.%Result.as.Try.impl.Branch.type (%Result.as.Try.impl.Branch.type.181) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.Branch (constants.%Result.as.Try.impl.Branch.60a)]
// CHECK:STDOUT:   %Core.import_ref.63b: @Result.as.Try.impl.%Result.as.Try.impl.FromBreak.type (%Result.as.Try.impl.FromBreak.type.602) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.FromBreak (constants.%Result.as.Try.impl.FromBreak.eee)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.0b3, %Core.import_ref.6e9, %Core.import_ref.0c1, %Core.import_ref.63b), @Result.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.c34: @Core.IntLiteral.as.ImplicitAs.impl.5f2.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.035) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.5f2.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.973)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.1c3 = impl_witness_table (%Core.import_ref.c34), @Core.IntLiteral.as.ImplicitAs.impl.5f2 [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.dcb: @UInt.as.EqWith.impl.9a2.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.8ae) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.9a2.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.b74)]
// CHECK:STDOUT:   %Core.import_ref.fff = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.0bb = impl_witness_table (%Core.import_ref.dcb, %Core.import_ref.fff), @UInt.as.EqWith.impl.9a2 [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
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
// CHECK:STDOUT:   %impl.elem0.loc9_9: %.bdd = impl_witness_access constants.%ImplicitAs.impl_witness.485, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b]
// CHECK:STDOUT:   %bound_method.loc9_9.1: <bound method> = bound_method %int_7, %impl.elem0.loc9_9 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.90b]
// CHECK:STDOUT:   %specific_fn.loc9_9: <specific function> = specific_function %impl.elem0.loc9_9, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.e95]
// CHECK:STDOUT:   %bound_method.loc9_9.2: <bound method> = bound_method %int_7, %specific_fn.loc9_9 [concrete = constants.%bound_method.866]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_9: init %i32 = call %bound_method.loc9_9.2(%int_7) [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc9_9.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_9 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc9_9.2: %i32 = converted %int_7, %.loc9_9.1 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %Fails.call: init %Result.1fb to %.loc9_10.1 = call %Fails.ref(%.loc9_9.2)
// CHECK:STDOUT:   %.loc9_10.2: ref %Result.1fb = temporary %.loc9_10.1, %Fails.call
// CHECK:STDOUT:   %impl.elem2: %.df1 = impl_witness_access constants.%Try.impl_witness.0db, element2 [concrete = constants.%Result.as.Try.impl.Branch.ef8]
// CHECK:STDOUT:   %bound_method.loc9_11.1: <bound method> = bound_method %.loc9_10.2, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc9_11.1: <specific function> = specific_function %impl.elem2, @Result.as.Try.impl.Branch(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.4ba]
// CHECK:STDOUT:   %bound_method.loc9_11.2: <bound method> = bound_method %.loc9_10.2, %specific_fn.loc9_11.1
// CHECK:STDOUT:   %.loc9_11.1: ref %ControlFlow.794 = temporary_storage
// CHECK:STDOUT:   %.loc9_10.3: %Result.1fb = acquire_value %.loc9_10.2
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.call: init %ControlFlow.794 to %.loc9_11.1 = call %bound_method.loc9_11.2(%.loc9_10.3)
// CHECK:STDOUT:   %.loc9_11.2: ref %ControlFlow.794 = temporary %.loc9_11.1, %Result.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc9_11.1: %.1ac = impl_witness_access constants.%ImplicitAs.impl_witness.23c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac]
// CHECK:STDOUT:   %bound_method.loc9_11.3: <bound method> = bound_method %int_1, %impl.elem0.loc9_11.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b09]
// CHECK:STDOUT:   %specific_fn.loc9_11.2: <specific function> = specific_function %impl.elem0.loc9_11.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.ea6]
// CHECK:STDOUT:   %bound_method.loc9_11.4: <bound method> = bound_method %int_1, %specific_fn.loc9_11.2 [concrete = constants.%bound_method.ea0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_11: init %u1 = call %bound_method.loc9_11.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc9_11.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_11 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc9_11.4: %u1 = converted %int_1, %.loc9_11.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc9_11.5: ref %u1 = class_element_access %.loc9_11.2, element0
// CHECK:STDOUT:   %impl.elem0.loc9_11.2: %.f16 = impl_witness_access constants.%EqWith.impl_witness.eae, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.e1e]
// CHECK:STDOUT:   %bound_method.loc9_11.5: <bound method> = bound_method %.loc9_11.4, %impl.elem0.loc9_11.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc9_11.3: <specific function> = specific_function %impl.elem0.loc9_11.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.ddd]
// CHECK:STDOUT:   %bound_method.loc9_11.6: <bound method> = bound_method %.loc9_11.4, %specific_fn.loc9_11.3 [concrete = constants.%bound_method.3d7]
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
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Result.1fb, (constants.%Try.impl_witness.0db) [concrete = constants.%Try.facet.ea1]
// CHECK:STDOUT:   %.loc9_11.12: %Try.type = converted constants.%Result.1fb, %Try.facet [concrete = constants.%Try.facet.ea1]
// CHECK:STDOUT:   %impl.elem3: %.f2f = impl_witness_access constants.%Try.impl_witness.0db, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.c9f]
// CHECK:STDOUT:   %specific_fn.loc9_11.4: <specific function> = specific_function %impl.elem3, @Result.as.Try.impl.FromBreak(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc8_32.1: ref %Result.1fb = splice_block %return.param {}
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.call: init %Result.1fb to %.loc8_32.1 = call %specific_fn.loc9_11.4(%.loc9_11.11)
// CHECK:STDOUT:   return %Result.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc9_11.2:
// CHECK:STDOUT:   %.loc9_11.13: ref %.a9b6 = class_element_access %.loc9_11.2, element1
// CHECK:STDOUT:   %.loc9_11.14: ref %tuple.type.9fb = class_element_access %.loc9_11.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc9_11.2: ref %empty_tuple.type = tuple_access %.loc9_11.14, element0
// CHECK:STDOUT:   %empty_tuple.loc9: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc9_11.15: %empty_tuple.type = converted %tuple.elem0.loc9_11.2, %empty_tuple.loc9 [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Core.ref.loc10: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Result.ref.loc10: %Result.type = name_ref Result, imports.%Core.Result [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %.loc10_23: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %i32.loc10: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %.loc10_29: type = converted %.loc10_23, constants.%empty_tuple.type [concrete = constants.%empty_tuple.type]
// CHECK:STDOUT:   %Result.loc10: type = class_type @Result, @Result(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.1fb]
// CHECK:STDOUT:   %.loc10_30: %Result.Success.type.ca3 = specific_constant imports.%Core.import_ref.727, @Result(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.Success.619]
// CHECK:STDOUT:   %Success.ref: %Result.Success.type.ca3 = name_ref Success, %.loc10_30 [concrete = constants.%Result.Success.619]
// CHECK:STDOUT:   %.loc10_40.1: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Success.ref, @Result.Success(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc8_32.2: ref %Result.1fb = splice_block %return.param {}
// CHECK:STDOUT:   %empty_tuple.loc10: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc10_40.2: %empty_tuple.type = converted %.loc10_40.1, %empty_tuple.loc10 [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Result.Success.call: init %Result.1fb to %.loc8_32.2 = call %Result.Success.specific_fn(%.loc10_40.2)
// CHECK:STDOUT:   return %Result.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_11.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_11.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_11.3(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_11.4(%self.param: ref %tuple.type.9fb) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_11.5(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_11.6(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_11.7(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_11.8(%self.param: ref %.a9b6) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_11.9(%self.param: ref %struct_type.discriminant.payload.6e4) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_11.10(%self.param: ref %ControlFlow.794) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_10.1(%self.param: ref %.9f5) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_10.2(%self.param: ref %struct_type.discriminant.payload.7a5) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_10.3(%self.param: ref %Result.1fb) = "no_op";
// CHECK:STDOUT:
