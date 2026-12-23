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
// CHECK:STDOUT:   %Result.Failure.type.5a0: type = fn_type @Result.Failure, @Result(%T.67db0b.2, %E) [symbolic]
// CHECK:STDOUT:   %Result.Failure.0ba: %Result.Failure.type.5a0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.Success.type.1d4: type = fn_type @Result.Success, @Result(%T.67db0b.2, %E) [symbolic]
// CHECK:STDOUT:   %Result.Success.4c8: %Result.Success.type.1d4 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Cpp.Exception: type = class_type @Exception [concrete]
// CHECK:STDOUT:   %Cpp.void: type = class_type @VoidBase [concrete]
// CHECK:STDOUT:   %ptr.00a: type = ptr_type %Cpp.void [concrete]
// CHECK:STDOUT:   %Result.a3c: type = class_type @Result, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %tuple.type.b42: type = tuple_type (%Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Success.type.7f0: type = fn_type @Result.Success, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Success.876: %Result.Success.type.7f0 = struct_value () [concrete]
// CHECK:STDOUT:   %Result.Failure.type.db9: type = fn_type @Result.Failure, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Failure.e9d: %Result.Failure.type.db9 = struct_value () [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.972: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet.972 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ef6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.79d: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %EqWith.type.4ba: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.1cb: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.6da(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.4d5: %Int.as.EqWith.impl.Equal.type.1cb = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.5b6: <witness> = impl_witness imports.%EqWith.impl_witness_table.a10, @Int.as.EqWith.impl.6da(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %EqWith.facet.984: %EqWith.type.4ba = facet_value %i32, (%EqWith.impl_witness.5b6) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.cc1: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.984) [concrete]
// CHECK:STDOUT:   %.ea6: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.cc1, %EqWith.facet.984 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.6ca: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.6da(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.439: %Int.as.EqWith.impl.Equal.type.6ca = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.df4: <specific function> = specific_function %Int.as.EqWith.impl.Equal.439, @Int.as.EqWith.impl.Equal.1(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Result.Success.876, @Result.Success(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Failure.specific_fn.956: <specific function> = specific_function %Result.Failure.e9d, @Result.Failure(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.af2: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%T.67db0b.2, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.7cb: %Result.as.Try.impl.FromBreak.type.af2 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.9ef: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%T.67db0b.2, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.f4f: %Result.as.Try.impl.Branch.type.9ef = struct_value () [symbolic]
// CHECK:STDOUT:   %Try.impl_witness.c14: <witness> = impl_witness imports.%Try.impl_witness_table, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Try.facet.42e: %Try.type = facet_value %Result.a3c, (%Try.impl_witness.c14) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.477: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.42e) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.903: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.42e) [concrete]
// CHECK:STDOUT:   %.0b5: type = fn_type_with_self_type %Try.WithSelf.Branch.type.477, %Try.facet.42e [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.078: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.81a: %Result.as.Try.impl.Branch.type.078 = struct_value () [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.eac: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.1f2: %Result.as.Try.impl.FromBreak.type.eac = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.9be: type = class_type @ControlFlow, @ControlFlow(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.specific_fn.105: <specific function> = specific_function %Result.as.Try.impl.Branch.81a, @Result.as.Try.impl.Branch(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %.3ddc: type = custom_layout_type {size=8, align=8, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.b42} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.f0d: type = struct_type {.discriminant: %u1, .payload: %.3ddc} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.291: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.9a7, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.178: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.291) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6ab: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.178) [concrete]
// CHECK:STDOUT:   %.8e1: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6ab, %ImplicitAs.facet.178 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.761: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.50f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.761 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.761, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.564: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014 [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.4f4: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.ea9: %UInt.as.EqWith.impl.Equal.type.4f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.077: <witness> = impl_witness imports.%EqWith.impl_witness_table.a6f, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.152: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.077) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.d99: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.152) [concrete]
// CHECK:STDOUT:   %.de2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.d99, %EqWith.facet.152 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.ac7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.c2c: %UInt.as.EqWith.impl.Equal.type.ac7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.c2c [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.1d6: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.c2c, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.1d9: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.1d6 [concrete]
// CHECK:STDOUT:   %.bfe: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.903, %Try.facet.42e [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Result.as.Try.impl.FromBreak.1f2, @Result.as.Try.impl.FromBreak(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %x.patt.0f7826.2: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt.051 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Exception = constants.%Cpp.Exception
// CHECK:STDOUT:     .may_throw = %may_throw.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.5a43: @Result.%Result.Success.type (%Result.Success.type.1d4) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Success (constants.%Result.Success.4c8)]
// CHECK:STDOUT:   %Core.import_ref.c7f: @Result.%Result.Failure.type (%Result.Failure.type.5a0) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Failure (constants.%Result.Failure.0ba)]
// CHECK:STDOUT:   %may_throw.cpp_overload_set.value: %may_throw.cpp_overload_set.type = cpp_overload_set_value @may_throw.cpp_overload_set [concrete = constants.%may_throw.cpp_overload_set.value]
// CHECK:STDOUT:   %may_throw__carbon_catching_thunk.decl: %may_throw__carbon_catching_thunk.type = fn_decl @may_throw__carbon_catching_thunk [concrete = constants.%may_throw__carbon_catching_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.b6c: @Int.as.EqWith.impl.6da.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.1cb) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.6da.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.4d5)]
// CHECK:STDOUT:   %Core.import_ref.07d = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a10 = impl_witness_table (%Core.import_ref.b6c, %Core.import_ref.07d), @Int.as.EqWith.impl.6da [concrete]
// CHECK:STDOUT:   %Core.import_ref.0b3 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.6e9 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.425: @Result.as.Try.impl.%Result.as.Try.impl.Branch.type (%Result.as.Try.impl.Branch.type.9ef) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.Branch (constants.%Result.as.Try.impl.Branch.f4f)]
// CHECK:STDOUT:   %Core.import_ref.464: @Result.as.Try.impl.%Result.as.Try.impl.FromBreak.type (%Result.as.Try.impl.FromBreak.type.af2) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.FromBreak (constants.%Result.as.Try.impl.FromBreak.7cb)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.0b3, %Core.import_ref.6e9, %Core.import_ref.425, %Core.import_ref.464), @Result.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ac4: @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.9a7 = impl_witness_table (%Core.import_ref.ac4), @Core.IntLiteral.as.ImplicitAs.impl.b0c [concrete]
// CHECK:STDOUT:   %Core.import_ref.602: @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.4f4) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.ea9)]
// CHECK:STDOUT:   %Core.import_ref.3bd = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a6f = impl_witness_table (%Core.import_ref.602, %Core.import_ref.3bd), @UInt.as.EqWith.impl.dc4 [concrete]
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
// CHECK:STDOUT:     %impl.elem0.loc13_18.1: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:     %bound_method.loc13_18.1: <bound method> = bound_method %int_0, %impl.elem0.loc13_18.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ef6]
// CHECK:STDOUT:     %specific_fn.loc13_18.1: <specific function> = specific_function %impl.elem0.loc13_18.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:     %bound_method.loc13_18.2: <bound method> = bound_method %int_0, %specific_fn.loc13_18.1 [concrete = constants.%bound_method.79d]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_18: init %i32 = call %bound_method.loc13_18.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %.loc13_18.3: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_18 [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %.loc13_18.4: %i32 = converted %int_0, %.loc13_18.3 [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %impl.elem0.loc13_18.2: %.ea6 = impl_witness_access constants.%EqWith.impl_witness.5b6, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.439]
// CHECK:STDOUT:     %bound_method.loc13_18.3: <bound method> = bound_method %may_throw__carbon_catching_thunk.call, %impl.elem0.loc13_18.2
// CHECK:STDOUT:     %specific_fn.loc13_18.2: <specific function> = specific_function %impl.elem0.loc13_18.2, @Int.as.EqWith.impl.Equal.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.df4]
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
// CHECK:STDOUT:     %.loc13_18.11: %Result.Success.type.7f0 = specific_constant imports.%Core.import_ref.5a43, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:     %Success.ref.loc13: %Result.Success.type.7f0 = name_ref Success, %.loc13_18.11 [concrete = constants.%Result.Success.876]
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
// CHECK:STDOUT:     %.loc13_18.16: %Result.Failure.type.db9 = specific_constant imports.%Core.import_ref.c7f, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.e9d]
// CHECK:STDOUT:     %Failure.ref: %Result.Failure.type.db9 = name_ref Failure, %.loc13_18.16 [concrete = constants.%Result.Failure.e9d]
// CHECK:STDOUT:     %Result.Failure.specific_fn: <specific function> = specific_function %Failure.ref, @Result.Failure(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.specific_fn.956]
// CHECK:STDOUT:     %.loc13_18.17: ref %Result.a3c = splice_block %.loc13_18.9 {}
// CHECK:STDOUT:     %Result.Failure.call: init %Result.a3c to %.loc13_18.17 = call %Result.Failure.specific_fn(%.loc13_18.15)
// CHECK:STDOUT:     assign %.loc13_18.9, %Result.Failure.call
// CHECK:STDOUT:     br !.loc13_18.3
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc13_18.3:
// CHECK:STDOUT:     %.loc13_18.18: %Result.a3c = acquire_value %.loc13_18.9
// CHECK:STDOUT:     %impl.elem2: %.0b5 = impl_witness_access constants.%Try.impl_witness.c14, element2 [concrete = constants.%Result.as.Try.impl.Branch.81a]
// CHECK:STDOUT:     %bound_method.loc13_19.1: <bound method> = bound_method %.loc13_18.18, %impl.elem2
// CHECK:STDOUT:     %specific_fn.loc13_19.1: <specific function> = specific_function %impl.elem2, @Result.as.Try.impl.Branch(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.105]
// CHECK:STDOUT:     %bound_method.loc13_19.2: <bound method> = bound_method %.loc13_18.18, %specific_fn.loc13_19.1
// CHECK:STDOUT:     %.loc13_19.1: ref %ControlFlow.9be = temporary_storage
// CHECK:STDOUT:     %Result.as.Try.impl.Branch.call: init %ControlFlow.9be to %.loc13_19.1 = call %bound_method.loc13_19.2(%.loc13_18.18)
// CHECK:STDOUT:     %.loc13_19.2: ref %ControlFlow.9be = temporary %.loc13_19.1, %Result.as.Try.impl.Branch.call
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc13_19.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:     %bound_method.loc13_19.3: <bound method> = bound_method %int_1, %impl.elem0.loc13_19.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.50f]
// CHECK:STDOUT:     %specific_fn.loc13_19.2: <specific function> = specific_function %impl.elem0.loc13_19.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014]
// CHECK:STDOUT:     %bound_method.loc13_19.4: <bound method> = bound_method %int_1, %specific_fn.loc13_19.2 [concrete = constants.%bound_method.564]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_19: init %u1 = call %bound_method.loc13_19.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc13_19.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_19 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc13_19.4: %u1 = converted %int_1, %.loc13_19.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc13_19.5: ref %u1 = class_element_access %.loc13_19.2, element0
// CHECK:STDOUT:     %impl.elem0.loc13_19.2: %.de2 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:     %bound_method.loc13_19.5: <bound method> = bound_method %.loc13_19.4, %impl.elem0.loc13_19.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:     %specific_fn.loc13_19.3: <specific function> = specific_function %impl.elem0.loc13_19.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:     %bound_method.loc13_19.6: <bound method> = bound_method %.loc13_19.4, %specific_fn.loc13_19.3 [concrete = constants.%bound_method.1d9]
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
// CHECK:STDOUT:     %impl.elem3: %.bfe = impl_witness_access constants.%Try.impl_witness.c14, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.1f2]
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
