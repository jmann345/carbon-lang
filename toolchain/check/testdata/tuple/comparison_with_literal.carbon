// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/tuple/comparison_with_literal.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/tuple/comparison_with_literal.carbon

// A tuple is compared with a tuple literal of another type by converting the
// literal to the tuple's type first, which gives the same result as comparing
// element by element (docs/design/tuples.md, "Operations performed
// field-wise").

// --- equality.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn IsOrigin(p: (i32, i32)) -> bool {
  return p == (0, 0);
}
//@dump-sem-ir-end

fn LiteralFirst(p: (i32, i64)) -> bool {
  return (1, 2) != p;
}

// --- ordered.carbon
library "[[@TEST_NAME]]";

fn Less(p: (i32, i64)) -> bool {
  return p < (1, 3);
}

fn GreaterOrEquivalent(p: (i32, i64)) -> bool {
  return (0, 5) >= p;
}

// --- fail_not_convertible.carbon
library "[[@TEST_NAME]]";

// The literal doesn't convert, so the comparison is looked up as before.
fn WrongSize(p: (i32, i32)) -> bool {
  // CHECK:STDERR:        ╭─┤ fail_not_convertible.carbon:[[@LINE+10]]:10
  // CHECK:STDERR: ->     │   return p == (0, 0, 0);
  // CHECK:STDERR:        ·          ━━━━━━━┳━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: cannot access member of interface
  // CHECK:STDERR:        · ┃        `Core.EqWith((Core.IntLiteral, Core.IntLiteral, Core.IntLiteral))` in
  // CHECK:STDERR:        · ┃        type `(i32, i32)` that does not implement that interface
  // CHECK:STDERR:        · ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return p == (0, 0, 0);
}

// CHECK:STDOUT: --- equality.carbon = $equality
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.315: type = tuple_type (type, type) [concrete]
// CHECK:STDOUT:   %tuple.be0: %tuple.type.315 = tuple_value (%i32, %i32) [concrete]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %pattern_type.354: type = pattern_type %tuple.type.35f [concrete]
// CHECK:STDOUT:   %p.param_patt.8a3: %pattern_type.354 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt.d82: %pattern_type.354 = wrapper_binding_pattern p, %p.param_patt.8a3 [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %IsOrigin.type: type = fn_type @IsOrigin [concrete]
// CHECK:STDOUT:   %IsOrigin: %IsOrigin.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %tuple.type.f94: type = tuple_type (Core.IntLiteral, Core.IntLiteral) [concrete]
// CHECK:STDOUT:   %tuple.ae9: %tuple.type.f94 = tuple_value (%int_0.5c6, %int_0.5c6) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.98b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %tuple.654: %tuple.type.35f = tuple_value (%int_0.753, %int_0.753) [concrete]
// CHECK:STDOUT:   %EqWith.type.d41: type = facet_type <@EqWith, @EqWith(%tuple.type.35f)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.185: type = fn_type @Int.as.EqWith.impl.NotEqual.1, @Int.as.EqWith.impl.da0(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.66d: %Int.as.EqWith.impl.NotEqual.type.185 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.777: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.da0(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.7d0: %Int.as.EqWith.impl.Equal.type.777 = struct_value () [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %Eq.type: type = facet_type <@Eq> [concrete]
// CHECK:STDOUT:   %pack_type.175: type = pack_type %Eq.type, %arity [symbolic]
// CHECK:STDOUT:   %T.1ff: %pack_type.175 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.NotEqual.type.064: type = fn_type @tuple.type.as.EqWith.impl.NotEqual, @tuple.type.as.EqWith.impl(%arity, %T.1ff) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.NotEqual.5b7: %tuple.type.as.EqWith.impl.NotEqual.type.064 = struct_value () [symbolic]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.type.0f4: type = fn_type @tuple.type.as.EqWith.impl.Equal, @tuple.type.as.EqWith.impl(%arity, %T.1ff) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.efb: %tuple.type.as.EqWith.impl.Equal.type.0f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.b7f: type = pack_type type, %int_2.ecc [concrete]
// CHECK:STDOUT:   %.672: %pack_type.b7f = pack_value (%i32, %i32) [concrete]
// CHECK:STDOUT:   %pack_type.10a: type = pack_type %Eq.type, %int_2.ecc [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.027: <witness> = impl_witness imports.%EqWith.impl_witness_table.6ce, @Int.as.EqWith.impl.da0(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Eq.facet.e8c: %Eq.type = facet_value %i32, (%EqWith.impl_witness.027) [concrete]
// CHECK:STDOUT:   %.31c: %pack_type.10a = pack_value (%Eq.facet.e8c, %Eq.facet.e8c) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.2dc: <witness> = impl_witness imports.%EqWith.impl_witness_table.3cb, @tuple.type.as.EqWith.impl(%int_2.ecc, %.31c) [concrete]
// CHECK:STDOUT:   %EqWith.facet.d2a: %EqWith.type.d41 = facet_value %tuple.type.35f, (%EqWith.impl_witness.2dc) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.4bb: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%tuple.type.35f, %EqWith.facet.d2a) [concrete]
// CHECK:STDOUT:   %.002: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.4bb, %EqWith.facet.d2a [concrete]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.type.059: type = fn_type @tuple.type.as.EqWith.impl.Equal, @tuple.type.as.EqWith.impl(%int_2.ecc, %.31c) [concrete]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.061: %tuple.type.as.EqWith.impl.Equal.type.059 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %tuple.type.as.EqWith.impl.Equal.061, @tuple.type.as.EqWith.impl.Equal(%int_2.ecc, %.31c) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.760: @Int.as.EqWith.impl.da0.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.777) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.da0.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.7d0)]
// CHECK:STDOUT:   %Core.import_ref.eb4: @Int.as.EqWith.impl.da0.%Int.as.EqWith.impl.NotEqual.type (%Int.as.EqWith.impl.NotEqual.type.185) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.da0.%Int.as.EqWith.impl.NotEqual (constants.%Int.as.EqWith.impl.NotEqual.66d)]
// CHECK:STDOUT:   %EqWith.impl_witness_table.6ce = impl_witness_table (%Core.import_ref.760, %Core.import_ref.eb4), @Int.as.EqWith.impl.da0 [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebf: @tuple.type.as.EqWith.impl.%tuple.type.as.EqWith.impl.Equal.type (%tuple.type.as.EqWith.impl.Equal.type.0f4) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @tuple.type.as.EqWith.impl.%tuple.type.as.EqWith.impl.Equal (constants.%tuple.type.as.EqWith.impl.Equal.efb)]
// CHECK:STDOUT:   %Core.import_ref.244: @tuple.type.as.EqWith.impl.%tuple.type.as.EqWith.impl.NotEqual.type (%tuple.type.as.EqWith.impl.NotEqual.type.064) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @tuple.type.as.EqWith.impl.%tuple.type.as.EqWith.impl.NotEqual (constants.%tuple.type.as.EqWith.impl.NotEqual.5b7)]
// CHECK:STDOUT:   %EqWith.impl_witness_table.3cb = impl_witness_table (%Core.import_ref.ebf, %Core.import_ref.244), @tuple.type.as.EqWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %IsOrigin.decl: %IsOrigin.type = fn_decl @IsOrigin [concrete = constants.%IsOrigin] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.354 = value_param_pattern [concrete = constants.%p.param_patt.8a3]
// CHECK:STDOUT:     %p.patt: %pattern_type.354 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt.d82]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc4_31.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc4_31.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc4_31.2: Core.Form = init_form %.loc4_31.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %p.param: %tuple.type.35f = value_param call_param0
// CHECK:STDOUT:     %.loc4_25.1: type = splice_block %.loc4_25.3 [concrete = constants.%tuple.type.35f] {
// CHECK:STDOUT:       %i32.loc4_17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %i32.loc4_22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %.loc4_25.2: %tuple.type.315 = tuple_literal (%i32.loc4_17, %i32.loc4_22) [concrete = constants.%tuple.be0]
// CHECK:STDOUT:       %.loc4_25.3: type = converted %.loc4_25.2, constants.%tuple.type.35f [concrete = constants.%tuple.type.35f]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %tuple.type.35f = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param1
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsOrigin(%p.param: %tuple.type.35f) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %tuple.type.35f = name_ref p, %p
// CHECK:STDOUT:   %int_0.loc5_16: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %int_0.loc5_19: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %.loc5_20.1: %tuple.type.f94 = tuple_literal (%int_0.loc5_16, %int_0.loc5_19) [concrete = constants.%tuple.ae9]
// CHECK:STDOUT:   %impl.elem0.loc5_20.1: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc5_20.1: <bound method> = bound_method %int_0.loc5_16, %impl.elem0.loc5_20.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc5_20.1: <specific function> = specific_function %impl.elem0.loc5_20.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc5_20.2: <bound method> = bound_method %int_0.loc5_16, %specific_fn.loc5_20.1 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_20.1: init %i32 = call %bound_method.loc5_20.2(%int_0.loc5_16) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc5_20.2: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_20.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc5_20.3: %i32 = converted %int_0.loc5_16, %.loc5_20.2 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %impl.elem0.loc5_20.2: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc5_20.3: <bound method> = bound_method %int_0.loc5_19, %impl.elem0.loc5_20.2 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc5_20.2: <specific function> = specific_function %impl.elem0.loc5_20.2, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc5_20.4: <bound method> = bound_method %int_0.loc5_19, %specific_fn.loc5_20.2 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_20.2: init %i32 = call %bound_method.loc5_20.4(%int_0.loc5_19) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc5_20.4: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_20.2 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc5_20.5: %i32 = converted %int_0.loc5_19, %.loc5_20.4 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %tuple: %tuple.type.35f = tuple_value (%.loc5_20.3, %.loc5_20.5) [concrete = constants.%tuple.654]
// CHECK:STDOUT:   %.loc5_12.1: %tuple.type.35f = converted %.loc5_20.1, %tuple [concrete = constants.%tuple.654]
// CHECK:STDOUT:   %impl.elem0.loc5_12: %.002 = impl_witness_access constants.%EqWith.impl_witness.2dc, element0 [concrete = constants.%tuple.type.as.EqWith.impl.Equal.061]
// CHECK:STDOUT:   %bound_method.loc5_12.1: <bound method> = bound_method %p.ref, %impl.elem0.loc5_12
// CHECK:STDOUT:   %int_2.loc5_12.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc5_12.2: %pack_type.b7f = pack_value (constants.%i32, constants.%i32) [concrete = constants.%.672]
// CHECK:STDOUT:   %int_2.loc5_12.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc5_12.3: %pack_type.b7f = pack_value (constants.%i32, constants.%i32) [concrete = constants.%.672]
// CHECK:STDOUT:   %int_2.loc5_12.3: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc5_12.4: %pack_type.b7f = pack_value (constants.%i32, constants.%i32) [concrete = constants.%.672]
// CHECK:STDOUT:   %int_2.loc5_12.4: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc5_12.5: %pack_type.b7f = pack_value (constants.%i32, constants.%i32) [concrete = constants.%.672]
// CHECK:STDOUT:   %specific_fn.loc5_12: <specific function> = specific_function %impl.elem0.loc5_12, @tuple.type.as.EqWith.impl.Equal(constants.%int_2.ecc, constants.%.31c) [concrete = constants.%tuple.type.as.EqWith.impl.Equal.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_12.2: <bound method> = bound_method %p.ref, %specific_fn.loc5_12
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc5_12.2(%p.ref, %.loc5_12.1)
// CHECK:STDOUT:   return %tuple.type.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
