// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/exceptions/catching_in_template.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/exceptions/catching_in_template.carbon

// Catching a C++ exception with `?` in a template (docs/design/error_handling.md,
// "Catching imports").

// --- independent_argument.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
int may_throw(int x);
''';

// The call does not depend on `T`, so it catches as in other code.
fn F[template T: type](unused x: T, y: i32) -> Core.Result(i32, Cpp.Exception) {
  //@dump-sem-ir-begin
  Cpp.may_throw(y)?;
  //@dump-sem-ir-end
  return Core.Result(i32, Cpp.Exception).Success(y);
}

fn Call() {
  F(1 as i32, 2);
}

// --- fail_todo_dependent_argument.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
int may_throw(int x);
''';

// TODO: The call is resolved in the specific, where it is not known to be the
// operand of `?`, so it does not catch.
fn F[template T: type](x: T) -> Core.Result(i32, Cpp.Exception) {
  // CHECK:STDERR:        ╭─┤ fail_todo_dependent_argument.carbon:[[@LINE+12]]:3
  // CHECK:STDERR: ->     │   Cpp.may_throw(x)?;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot access member of interface `Core.Try` in type `i32` that
  // CHECK:STDERR:        ·      ┃        does not implement that interface
  // CHECK:STDERR:        ·      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   F(1 as i32);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ in monomorphization of `F(i32)` here [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.may_throw(x)?;
  return Core.Result(i32, Cpp.Exception).Success(1);
}

fn Call() {
  F(1 as i32);
}

// CHECK:STDOUT: --- independent_argument.carbon = $independent_argument
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.a4c109.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %x.param_patt.91d: %pattern_type.51d1c4.1 = value_param_pattern [template]
// CHECK:STDOUT:   %x.patt.260: %pattern_type.51d1c4.1 = wrapper_binding_pattern x, %x.param_patt.91d [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %T.67db0b.2: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %Result.Failure.type.9ad: type = fn_type @Result.Failure, @Result(%T.67db0b.2, %E) [symbolic]
// CHECK:STDOUT:   %Result.Failure.38b: %Result.Failure.type.9ad = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.Success.type.8b7: type = fn_type @Result.Success, @Result(%T.67db0b.2, %E) [symbolic]
// CHECK:STDOUT:   %Result.Success.7aa: %Result.Success.type.8b7 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Cpp.Exception: type = class_type @Exception [concrete]
// CHECK:STDOUT:   %Cpp.void: type = class_type @VoidBase [concrete]
// CHECK:STDOUT:   %ptr.00a: type = ptr_type %Cpp.void [concrete]
// CHECK:STDOUT:   %Result.a3c: type = class_type @Result, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %tuple.type.b42: type = tuple_type (%Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Success.type.8e5: type = fn_type @Result.Success, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Success.b8a: %Result.Success.type.8e5 = struct_value () [concrete]
// CHECK:STDOUT:   %Result.Failure.type.192: type = fn_type @Result.Failure, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Failure.7a6: %Result.Failure.type.192 = struct_value () [concrete]
// CHECK:STDOUT:   %may_throw.cpp_overload_set.type: type = cpp_overload_set_type @may_throw.cpp_overload_set [concrete]
// CHECK:STDOUT:   %may_throw.cpp_overload_set.value: %may_throw.cpp_overload_set.type = cpp_overload_set_value @may_throw.cpp_overload_set [concrete]
// CHECK:STDOUT:   %x.param_patt.051: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %ptr.6f9: type = ptr_type %ptr.00a [concrete]
// CHECK:STDOUT:   %may_throw__carbon_catching_thunk.type: type = fn_type @may_throw__carbon_catching_thunk [concrete]
// CHECK:STDOUT:   %may_throw__carbon_catching_thunk: %may_throw__carbon_catching_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.4a8: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.972: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.778: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %.8ee: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.778, %ImplicitAs.facet.972 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e85: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e85 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.e84: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.52d: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %EqWith.type.4ba: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.a1b: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.6da(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.74b: %Int.as.EqWith.impl.Equal.type.a1b = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.5b6: <witness> = impl_witness imports.%EqWith.impl_witness_table.a10, @Int.as.EqWith.impl.6da(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %EqWith.facet.984: %EqWith.type.4ba = facet_value %i32, (%EqWith.impl_witness.5b6) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.2b1: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.984) [concrete]
// CHECK:STDOUT:   %.59b: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.2b1, %EqWith.facet.984 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.813: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.6da(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.a6c: %Int.as.EqWith.impl.Equal.type.813 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.af1: <specific function> = specific_function %Int.as.EqWith.impl.Equal.a6c, @Int.as.EqWith.impl.Equal.1(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Result.Success.b8a, @Result.Success(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Failure.specific_fn.730: <specific function> = specific_function %Result.Failure.7a6, @Result.Failure(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.9df: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%T.67db0b.2, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.19b: %Result.as.Try.impl.FromBreak.type.9df = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.43d: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%T.67db0b.2, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.772: %Result.as.Try.impl.Branch.type.43d = struct_value () [symbolic]
// CHECK:STDOUT:   %Try.impl_witness.c14: <witness> = impl_witness imports.%Try.impl_witness_table, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Try.facet.42e: %Try.type = facet_value %Result.a3c, (%Try.impl_witness.c14) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.b84: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.42e) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.b0c: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.42e) [concrete]
// CHECK:STDOUT:   %.2aa: type = fn_type_with_self_type %Try.WithSelf.Branch.type.b84, %Try.facet.42e [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.4bf: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.d96: %Result.as.Try.impl.Branch.type.4bf = struct_value () [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.544: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.d4f: %Result.as.Try.impl.FromBreak.type.544 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.9be: type = class_type @ControlFlow, @ControlFlow(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.specific_fn.265: <specific function> = specific_function %Result.as.Try.impl.Branch.d96, @Result.as.Try.impl.Branch(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %.3ddc: type = custom_layout_type {size=8, align=8, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.b42} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.f0d: type = struct_type {.discriminant: %u1, .payload: %.3ddc} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.280: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.fce: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.280 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.291: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.9a7, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.178: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.291) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.11c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.178) [concrete]
// CHECK:STDOUT:   %.dc9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.11c, %ImplicitAs.facet.178 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b0e: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d7e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b0e = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.a6a: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d7e [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3ac: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d7e, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.be1: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3ac [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.74c: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.b7e: %UInt.as.EqWith.impl.Equal.type.74c = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.077: <witness> = impl_witness imports.%EqWith.impl_witness_table.a6f, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.152: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.077) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.557: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.152) [concrete]
// CHECK:STDOUT:   %.02f: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.557, %EqWith.facet.152 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.215: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.34f: %UInt.as.EqWith.impl.Equal.type.215 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.34f [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.2e7: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.34f, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.f21: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.2e7 [concrete]
// CHECK:STDOUT:   %.7be: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.b0c, %Try.facet.42e [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Result.as.Try.impl.FromBreak.d4f, @Result.as.Try.impl.FromBreak(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %x.patt.0f7826.2: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt.051 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Exception = constants.%Cpp.Exception
// CHECK:STDOUT:     .may_throw = %may_throw.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.727: @Result.%Result.Success.type (%Result.Success.type.8b7) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Success (constants.%Result.Success.7aa)]
// CHECK:STDOUT:   %Core.import_ref.acc: @Result.%Result.Failure.type (%Result.Failure.type.9ad) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Failure (constants.%Result.Failure.38b)]
// CHECK:STDOUT:   %may_throw.cpp_overload_set.value: %may_throw.cpp_overload_set.type = cpp_overload_set_value @may_throw.cpp_overload_set [concrete = constants.%may_throw.cpp_overload_set.value]
// CHECK:STDOUT:   %may_throw__carbon_catching_thunk.decl: %may_throw__carbon_catching_thunk.type = fn_decl @may_throw__carbon_catching_thunk [concrete = constants.%may_throw__carbon_catching_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.0ad: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.4a8)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0ad), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.0dc: @Int.as.EqWith.impl.6da.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.a1b) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.6da.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.74b)]
// CHECK:STDOUT:   %Core.import_ref.f57 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a10 = impl_witness_table (%Core.import_ref.0dc, %Core.import_ref.f57), @Int.as.EqWith.impl.6da [concrete]
// CHECK:STDOUT:   %Core.import_ref.0b3 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.6e9 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.e02: @Result.as.Try.impl.%Result.as.Try.impl.Branch.type (%Result.as.Try.impl.Branch.type.43d) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.Branch (constants.%Result.as.Try.impl.Branch.772)]
// CHECK:STDOUT:   %Core.import_ref.f4e: @Result.as.Try.impl.%Result.as.Try.impl.FromBreak.type (%Result.as.Try.impl.FromBreak.type.9df) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.FromBreak (constants.%Result.as.Try.impl.FromBreak.19b)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.0b3, %Core.import_ref.6e9, %Core.import_ref.e02, %Core.import_ref.f4e), @Result.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.814: @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.280) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.fce)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.9a7 = impl_witness_table (%Core.import_ref.814), @Core.IntLiteral.as.ImplicitAs.impl.b0c [concrete]
// CHECK:STDOUT:   %Core.import_ref.f50d: @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.74c) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.b7e)]
// CHECK:STDOUT:   %Core.import_ref.fff = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a6f = impl_witness_table (%Core.import_ref.f50d, %Core.import_ref.fff), @UInt.as.EqWith.impl.dc4 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc11_16.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @F.%T.loc11_16.1 (%T.67db0b.1), %y.param: %i32) -> out %return.param: %Result.a3c {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Cpp.ref.loc13: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %may_throw.ref: %may_throw.cpp_overload_set.type = name_ref may_throw, imports.%may_throw.cpp_overload_set.value [concrete = constants.%may_throw.cpp_overload_set.value]
// CHECK:STDOUT:     %y.ref.loc13: %i32 = name_ref y, %y
// CHECK:STDOUT:     %Result.loc13: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:     %.loc13_18.1: ref %i32 = temporary_storage
// CHECK:STDOUT:     %addr.loc13_18.1: %ptr.a17 = addr_of %.loc13_18.1
// CHECK:STDOUT:     %.loc13_18.2: ref %ptr.00a = temporary_storage
// CHECK:STDOUT:     %addr.loc13_18.2: %ptr.6f9 = addr_of %.loc13_18.2
// CHECK:STDOUT:     %may_throw__carbon_catching_thunk.call: init %i32 = call imports.%may_throw__carbon_catching_thunk.decl(%y.ref.loc13, %addr.loc13_18.1, %addr.loc13_18.2)
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc13_18.1: %.8ee = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c73]
// CHECK:STDOUT:     %bound_method.loc13_18.1: <bound method> = bound_method %int_0, %impl.elem0.loc13_18.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.e84]
// CHECK:STDOUT:     %specific_fn.loc13_18.1: <specific function> = specific_function %impl.elem0.loc13_18.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a]
// CHECK:STDOUT:     %bound_method.loc13_18.2: <bound method> = bound_method %int_0, %specific_fn.loc13_18.1 [concrete = constants.%bound_method.52d]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_18: init %i32 = call %bound_method.loc13_18.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %.loc13_18.3: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_18 [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %.loc13_18.4: %i32 = converted %int_0, %.loc13_18.3 [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %impl.elem0.loc13_18.2: %.59b = impl_witness_access constants.%EqWith.impl_witness.5b6, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.a6c]
// CHECK:STDOUT:     %bound_method.loc13_18.3: <bound method> = bound_method %may_throw__carbon_catching_thunk.call, %impl.elem0.loc13_18.2
// CHECK:STDOUT:     %specific_fn.loc13_18.2: <specific function> = specific_function %impl.elem0.loc13_18.2, @Int.as.EqWith.impl.Equal.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.af1]
// CHECK:STDOUT:     %bound_method.loc13_18.4: <bound method> = bound_method %may_throw__carbon_catching_thunk.call, %specific_fn.loc13_18.2
// CHECK:STDOUT:     %.loc13_18.5: %i32 = value_of_initializer %may_throw__carbon_catching_thunk.call
// CHECK:STDOUT:     %.loc13_18.6: %i32 = converted %may_throw__carbon_catching_thunk.call, %.loc13_18.5
// CHECK:STDOUT:     %Int.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc13_18.4(%.loc13_18.6, %.loc13_18.4)
// CHECK:STDOUT:     %.loc13_18.7: bool = value_of_initializer %Int.as.EqWith.impl.Equal.call
// CHECK:STDOUT:     %.loc13_18.8: bool = converted %Int.as.EqWith.impl.Equal.call, %.loc13_18.7
// CHECK:STDOUT:     %.loc13_18.9: ref %Result.a3c = temporary_storage
// CHECK:STDOUT:     if %.loc13_18.8 br !.loc13_18.1 else br !.loc13_18.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc13_18.1:
// CHECK:STDOUT:     %.loc13_18.10: %i32 = acquire_value %.loc13_18.1
// CHECK:STDOUT:     %.loc13_18.11: %Result.Success.type.8e5 = specific_constant imports.%Core.import_ref.727, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.b8a]
// CHECK:STDOUT:     %Success.ref.loc13: %Result.Success.type.8e5 = name_ref Success, %.loc13_18.11 [concrete = constants.%Result.Success.b8a]
// CHECK:STDOUT:     %Result.Success.specific_fn.loc13: <specific function> = specific_function %Success.ref.loc13, @Result.Success(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:     %.loc13_18.12: ref %Result.a3c = splice_block %.loc13_18.9 {}
// CHECK:STDOUT:     %Result.Success.call.loc13: init %Result.a3c to %.loc13_18.12 = call %Result.Success.specific_fn.loc13(%.loc13_18.10)
// CHECK:STDOUT:     assign %.loc13_18.9, %Result.Success.call.loc13
// CHECK:STDOUT:     br !.loc13_18.3
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc13_18.2:
// CHECK:STDOUT:     %.loc13_18.13: %ptr.00a = acquire_value %.loc13_18.2
// CHECK:STDOUT:     %.loc13_18.14: %Cpp.Exception = as_compatible %.loc13_18.13
// CHECK:STDOUT:     %.loc13_18.15: %Cpp.Exception = converted %.loc13_18.13, %.loc13_18.14
// CHECK:STDOUT:     %.loc13_18.16: %Result.Failure.type.192 = specific_constant imports.%Core.import_ref.acc, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.7a6]
// CHECK:STDOUT:     %Failure.ref: %Result.Failure.type.192 = name_ref Failure, %.loc13_18.16 [concrete = constants.%Result.Failure.7a6]
// CHECK:STDOUT:     %Result.Failure.specific_fn: <specific function> = specific_function %Failure.ref, @Result.Failure(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.specific_fn.730]
// CHECK:STDOUT:     %.loc13_18.17: ref %Result.a3c = splice_block %.loc13_18.9 {}
// CHECK:STDOUT:     %Result.Failure.call: init %Result.a3c to %.loc13_18.17 = call %Result.Failure.specific_fn(%.loc13_18.15)
// CHECK:STDOUT:     assign %.loc13_18.9, %Result.Failure.call
// CHECK:STDOUT:     br !.loc13_18.3
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc13_18.3:
// CHECK:STDOUT:     %.loc13_18.18: %Result.a3c = acquire_value %.loc13_18.9
// CHECK:STDOUT:     %impl.elem2: %.2aa = impl_witness_access constants.%Try.impl_witness.c14, element2 [concrete = constants.%Result.as.Try.impl.Branch.d96]
// CHECK:STDOUT:     %bound_method.loc13_19.1: <bound method> = bound_method %.loc13_18.18, %impl.elem2
// CHECK:STDOUT:     %specific_fn.loc13_19.1: <specific function> = specific_function %impl.elem2, @Result.as.Try.impl.Branch(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.265]
// CHECK:STDOUT:     %bound_method.loc13_19.2: <bound method> = bound_method %.loc13_18.18, %specific_fn.loc13_19.1
// CHECK:STDOUT:     %.loc13_19.1: ref %ControlFlow.9be = temporary_storage
// CHECK:STDOUT:     %Result.as.Try.impl.Branch.call: init %ControlFlow.9be to %.loc13_19.1 = call %bound_method.loc13_19.2(%.loc13_18.18)
// CHECK:STDOUT:     %.loc13_19.2: ref %ControlFlow.9be = temporary %.loc13_19.1, %Result.as.Try.impl.Branch.call
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc13_19.1: %.dc9 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d7e]
// CHECK:STDOUT:     %bound_method.loc13_19.3: <bound method> = bound_method %int_1, %impl.elem0.loc13_19.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.a6a]
// CHECK:STDOUT:     %specific_fn.loc13_19.2: <specific function> = specific_function %impl.elem0.loc13_19.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3ac]
// CHECK:STDOUT:     %bound_method.loc13_19.4: <bound method> = bound_method %int_1, %specific_fn.loc13_19.2 [concrete = constants.%bound_method.be1]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_19: init %u1 = call %bound_method.loc13_19.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc13_19.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_19 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc13_19.4: %u1 = converted %int_1, %.loc13_19.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc13_19.5: ref %u1 = class_element_access %.loc13_19.2, element0
// CHECK:STDOUT:     %impl.elem0.loc13_19.2: %.02f = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.34f]
// CHECK:STDOUT:     %bound_method.loc13_19.5: <bound method> = bound_method %.loc13_19.4, %impl.elem0.loc13_19.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:     %specific_fn.loc13_19.3: <specific function> = specific_function %impl.elem0.loc13_19.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.2e7]
// CHECK:STDOUT:     %bound_method.loc13_19.6: <bound method> = bound_method %.loc13_19.4, %specific_fn.loc13_19.3 [concrete = constants.%bound_method.f21]
// CHECK:STDOUT:     %.loc13_19.6: %u1 = acquire_value %.loc13_19.5
// CHECK:STDOUT:     %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc13_19.6(%.loc13_19.4, %.loc13_19.6)
// CHECK:STDOUT:     %.loc13_19.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:     %.loc13_19.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc13_19.7
// CHECK:STDOUT:     if %.loc13_19.8 br !.loc13_19.1 else br !.loc13_19.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc13_19.1:
// CHECK:STDOUT:     %.loc13_19.9: ref %.3ddc = class_element_access %.loc13_19.2, element1
// CHECK:STDOUT:     %.loc13_19.10: ref %tuple.type.b42 = class_element_access %.loc13_19.9, element1
// CHECK:STDOUT:     %tuple.elem0.loc13_19.1: ref %Cpp.Exception = tuple_access %.loc13_19.10, element0
// CHECK:STDOUT:     %.loc13_19.11: %Cpp.Exception = acquire_value %tuple.elem0.loc13_19.1
// CHECK:STDOUT:     %Try.facet: %Try.type = facet_value constants.%Result.a3c, (constants.%Try.impl_witness.c14) [concrete = constants.%Try.facet.42e]
// CHECK:STDOUT:     %.loc13_19.12: %Try.type = converted constants.%Result.a3c, %Try.facet [concrete = constants.%Try.facet.42e]
// CHECK:STDOUT:     %impl.elem3: %.7be = impl_witness_access constants.%Try.impl_witness.c14, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.d4f]
// CHECK:STDOUT:     %specific_fn.loc13_19.4: <specific function> = specific_function %impl.elem3, @Result.as.Try.impl.FromBreak(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %Result.as.Try.impl.FromBreak.call: init %Result.a3c to %.loc11_78.1 = call %specific_fn.loc13_19.4(%.loc13_19.11)
// CHECK:STDOUT:     return %Result.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc13_19.2:
// CHECK:STDOUT:     %.loc13_19.13: ref %.3ddc = class_element_access %.loc13_19.2, element1
// CHECK:STDOUT:     %.loc13_19.14: ref %tuple.type.294 = class_element_access %.loc13_19.13, element0
// CHECK:STDOUT:     %tuple.elem0.loc13_19.2: ref %i32 = tuple_access %.loc13_19.14, element0
// CHECK:STDOUT:     %.loc13_19.15: %i32 = acquire_value %tuple.elem0.loc13_19.2
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_19.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_19.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_19.3(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_19.4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_19.5(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_19.6(%self.param: ref %ptr.00a) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_19.7(%self.param: ref %Cpp.Exception) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_19.8(%self.param: ref %tuple.type.b42) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_19.9(%self.param: ref %.3ddc) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_19.10(%self.param: ref %struct_type.discriminant.payload.f0d) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_19.11(%self.param: ref %ControlFlow.9be) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc11_16.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc11_16.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %x.param_patt.loc11_32.2 => constants.%x.param_patt.91d
// CHECK:STDOUT:   %x.patt.loc11_32.2 => constants.%x.patt.260
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc11_16.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc11_16.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %x.param_patt.loc11_32.2 => constants.%x.param_patt.051
// CHECK:STDOUT:   %x.patt.loc11_32.2 => constants.%x.patt.0f7826.2
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.f8a
// CHECK:STDOUT: }
// CHECK:STDOUT:
