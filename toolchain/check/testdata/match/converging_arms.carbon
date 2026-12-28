// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// TODO: Extend the "int" min_prelude to support basic integer operations, so we
// can use it here.
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/converging_arms.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/converging_arms.carbon

fn A() {}
fn B() {}

//@dump-sem-ir-begin
fn F(n: i32) -> i32 {
  match (n) {
    case 0 => { return 1; }
    case 1 => { A(); }
    default => { B(); }
  }
  return 0;
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- converging_arms.carbon = $converging_arms
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %A.type: type = fn_type @A [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %A: %A.type = struct_value () [concrete]
// CHECK:STDOUT:   %B.type: type = fn_type @B [concrete]
// CHECK:STDOUT:   %B: %B.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %EqWith.type.4ba: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2af437.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %T.4e4: %ImplicitAs.type.2af437.1 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.aea12d.1: type = fn_type @T.as_type.as.EqWith.impl.Equal.1, @T.as_type.as.EqWith.impl(%N, %T.4e4) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.090112.1: %T.as_type.as.EqWith.impl.Equal.type.aea12d.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.aea12d.2: type = fn_type @T.as_type.as.EqWith.impl.Equal.2, @T.as_type.as.EqWith.impl(%N, %T.4e4) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.090112.2: %T.as_type.as.EqWith.impl.Equal.type.aea12d.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.4a8: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.504: <witness> = impl_witness imports.%EqWith.impl_witness_table.e0c, @T.as_type.as.EqWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %EqWith.facet.294: %EqWith.type.4ba = facet_value Core.IntLiteral, (%EqWith.impl_witness.504) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.5e9: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.294) [concrete]
// CHECK:STDOUT:   %.b83: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.5e9, %EqWith.facet.294 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.5eb93f.1: type = fn_type @T.as_type.as.EqWith.impl.Equal.2, @T.as_type.as.EqWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.e62ec2.1: %T.as_type.as.EqWith.impl.Equal.type.5eb93f.1 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.5eb93f.2: type = fn_type @T.as_type.as.EqWith.impl.Equal.1, @T.as_type.as.EqWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.e62ec2.2: %T.as_type.as.EqWith.impl.Equal.type.5eb93f.2 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.5afb69.1: <bound method> = bound_method %int_0.5c6, %T.as_type.as.EqWith.impl.Equal.e62ec2.2 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.4c2701.1: <specific function> = specific_function %T.as_type.as.EqWith.impl.Equal.e62ec2.2, @T.as_type.as.EqWith.impl.Equal.1(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %bound_method.d201aa.1: <bound method> = bound_method %int_0.5c6, %T.as_type.as.EqWith.impl.Equal.specific_fn.4c2701.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.5afb69.2: <bound method> = bound_method %int_0.5c6, %T.as_type.as.EqWith.impl.Equal.e62ec2.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.4c2701.2: <specific function> = specific_function %T.as_type.as.EqWith.impl.Equal.e62ec2.1, @T.as_type.as.EqWith.impl.Equal.2(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %bound_method.d201aa.2: <bound method> = bound_method %int_0.5c6, %T.as_type.as.EqWith.impl.Equal.specific_fn.4c2701.2 [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.778: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.8ee: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.778, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e85: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e85 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.e84: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.52d: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.323: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73 [concrete]
// CHECK:STDOUT:   %bound_method.6ca: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.c2cd7d.1: <bound method> = bound_method %int_1.5b8, %T.as_type.as.EqWith.impl.Equal.e62ec2.2 [concrete]
// CHECK:STDOUT:   %bound_method.289890.1: <bound method> = bound_method %int_1.5b8, %T.as_type.as.EqWith.impl.Equal.specific_fn.4c2701.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.c2cd7d.2: <bound method> = bound_method %int_1.5b8, %T.as_type.as.EqWith.impl.Equal.e62ec2.1 [concrete]
// CHECK:STDOUT:   %bound_method.289890.2: <bound method> = bound_method %int_1.5b8, %T.as_type.as.EqWith.impl.Equal.specific_fn.4c2701.2 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.1d1: @T.as_type.as.EqWith.impl.%T.as_type.as.EqWith.impl.Equal.type.2 (%T.as_type.as.EqWith.impl.Equal.type.aea12d.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.EqWith.impl.%T.as_type.as.EqWith.impl.Equal.2 (constants.%T.as_type.as.EqWith.impl.Equal.090112.1)]
// CHECK:STDOUT:   %Core.import_ref.201 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.e0c = impl_witness_table (%Core.import_ref.1d1, %Core.import_ref.201), @T.as_type.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Core.Equal.f0c: @T.as_type.as.EqWith.impl.%T.as_type.as.EqWith.impl.Equal.type.1 (%T.as_type.as.EqWith.impl.Equal.type.aea12d.2) = import_ref Core//prelude/types/int, Equal, loaded [symbolic = @T.as_type.as.EqWith.impl.%T.as_type.as.EqWith.impl.Equal.1 (constants.%T.as_type.as.EqWith.impl.Equal.090112.2)]
// CHECK:STDOUT:   %Core.import_ref.0ad: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.4a8)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0ad), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc19_17 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc19_17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc19: Core.Form = init_form %i32.loc19_17 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc19_9: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%n.param: %i32) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt.loc21: %pattern_type.dc0 = expr_pattern %int_0.loc21 [concrete] in {
// CHECK:STDOUT:       %int_0.loc21: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc21: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc21_12: %.b83 = impl_witness_access constants.%EqWith.impl_witness.504, element0 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.e62ec2.2]
// CHECK:STDOUT:   %bound_method.loc21_12.1: <bound method> = bound_method %int_0.loc21, %impl.elem0.loc21_12 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.5afb69.1]
// CHECK:STDOUT:   %specific_fn.loc21_12: <specific function> = specific_function %impl.elem0.loc21_12, @T.as_type.as.EqWith.impl.Equal.1(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.4c2701.1]
// CHECK:STDOUT:   %bound_method.loc21_12.2: <bound method> = bound_method %int_0.loc21, %specific_fn.loc21_12 [concrete = constants.%bound_method.d201aa.1]
// CHECK:STDOUT:   %.loc21_12.1: %T.as_type.as.EqWith.impl.Equal.type.5eb93f.1 = specific_constant imports.%Core.Equal.f0c, @T.as_type.as.EqWith.impl(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.e62ec2.1]
// CHECK:STDOUT:   %Equal.ref.loc21: %T.as_type.as.EqWith.impl.Equal.type.5eb93f.1 = name_ref Equal, %.loc21_12.1 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.e62ec2.1]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.loc21: <bound method> = bound_method %int_0.loc21, %Equal.ref.loc21 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.5afb69.2]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.loc21: <specific function> = specific_function %Equal.ref.loc21, @T.as_type.as.EqWith.impl.Equal.2(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.4c2701.2]
// CHECK:STDOUT:   %bound_method.loc21_12.3: <bound method> = bound_method %int_0.loc21, %T.as_type.as.EqWith.impl.Equal.specific_fn.loc21 [concrete = constants.%bound_method.d201aa.2]
// CHECK:STDOUT:   %impl.elem0.loc21_10: %.8ee = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c73]
// CHECK:STDOUT:   %bound_method.loc21_10.1: <bound method> = bound_method %int_0.loc21, %impl.elem0.loc21_10 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.e84]
// CHECK:STDOUT:   %specific_fn.loc21_10: <specific function> = specific_function %impl.elem0.loc21_10, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc21_10.2: <bound method> = bound_method %int_0.loc21, %specific_fn.loc21_10 [concrete = constants.%bound_method.52d]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21_10: init %i32 = call %bound_method.loc21_10.2(%int_0.loc21) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc21_10.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21_10 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc21_10.2: %i32 = converted %int_0.loc21, %.loc21_10.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call.loc21: init bool = call %bound_method.loc21_12.3(%.loc21_10.2, %n.ref)
// CHECK:STDOUT:   %.loc21_12.2: bool = value_of_initializer %T.as_type.as.EqWith.impl.Equal.call.loc21
// CHECK:STDOUT:   %.loc21_12.3: bool = converted %T.as_type.as.EqWith.impl.Equal.call.loc21, %.loc21_12.2
// CHECK:STDOUT:   if %.loc21_12.3 br !match.case.then.loc21 else br !match.case.else.loc21
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc21:
// CHECK:STDOUT:   %int_1.loc21: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc21_25: %.8ee = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c73]
// CHECK:STDOUT:   %bound_method.loc21_25.1: <bound method> = bound_method %int_1.loc21, %impl.elem0.loc21_25 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.323]
// CHECK:STDOUT:   %specific_fn.loc21_25: <specific function> = specific_function %impl.elem0.loc21_25, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc21_25.2: <bound method> = bound_method %int_1.loc21, %specific_fn.loc21_25 [concrete = constants.%bound_method.6ca]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21_25: init %i32 = call %bound_method.loc21_25.2(%int_1.loc21) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc21_25: init %i32 = converted %int_1.loc21, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21_25 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc21_25
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc21:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt.loc22: %pattern_type.dc0 = expr_pattern %int_1.loc22 [concrete] in {
// CHECK:STDOUT:       %int_1.loc22: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1.loc22: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc22_12: %.b83 = impl_witness_access constants.%EqWith.impl_witness.504, element0 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.e62ec2.2]
// CHECK:STDOUT:   %bound_method.loc22_12.1: <bound method> = bound_method %int_1.loc22, %impl.elem0.loc22_12 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.c2cd7d.1]
// CHECK:STDOUT:   %specific_fn.loc22_12: <specific function> = specific_function %impl.elem0.loc22_12, @T.as_type.as.EqWith.impl.Equal.1(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.4c2701.1]
// CHECK:STDOUT:   %bound_method.loc22_12.2: <bound method> = bound_method %int_1.loc22, %specific_fn.loc22_12 [concrete = constants.%bound_method.289890.1]
// CHECK:STDOUT:   %.loc22_12.1: %T.as_type.as.EqWith.impl.Equal.type.5eb93f.1 = specific_constant imports.%Core.Equal.f0c, @T.as_type.as.EqWith.impl(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.e62ec2.1]
// CHECK:STDOUT:   %Equal.ref.loc22: %T.as_type.as.EqWith.impl.Equal.type.5eb93f.1 = name_ref Equal, %.loc22_12.1 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.e62ec2.1]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.loc22: <bound method> = bound_method %int_1.loc22, %Equal.ref.loc22 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.c2cd7d.2]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.loc22: <specific function> = specific_function %Equal.ref.loc22, @T.as_type.as.EqWith.impl.Equal.2(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.4c2701.2]
// CHECK:STDOUT:   %bound_method.loc22_12.3: <bound method> = bound_method %int_1.loc22, %T.as_type.as.EqWith.impl.Equal.specific_fn.loc22 [concrete = constants.%bound_method.289890.2]
// CHECK:STDOUT:   %impl.elem0.loc22_10: %.8ee = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c73]
// CHECK:STDOUT:   %bound_method.loc22_10.1: <bound method> = bound_method %int_1.loc22, %impl.elem0.loc22_10 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.323]
// CHECK:STDOUT:   %specific_fn.loc22_10: <specific function> = specific_function %impl.elem0.loc22_10, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc22_10.2: <bound method> = bound_method %int_1.loc22, %specific_fn.loc22_10 [concrete = constants.%bound_method.6ca]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22: init %i32 = call %bound_method.loc22_10.2(%int_1.loc22) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc22_10.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc22_10.2: %i32 = converted %int_1.loc22, %.loc22_10.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call.loc22: init bool = call %bound_method.loc22_12.3(%.loc22_10.2, %n.ref)
// CHECK:STDOUT:   %.loc22_12.2: bool = value_of_initializer %T.as_type.as.EqWith.impl.Equal.call.loc22
// CHECK:STDOUT:   %.loc22_12.3: bool = converted %T.as_type.as.EqWith.impl.Equal.call.loc22, %.loc22_12.2
// CHECK:STDOUT:   if %.loc22_12.3 br !match.case.then.loc22 else br !match.case.else.loc22
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc22:
// CHECK:STDOUT:   %A.ref: %A.type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:   %A.call: init %empty_tuple.type = call %A.ref()
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc22:
// CHECK:STDOUT:   %B.ref: %B.type = name_ref B, file.%B.decl [concrete = constants.%B]
// CHECK:STDOUT:   %B.call: init %empty_tuple.type = call %B.ref()
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %int_0.loc25: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc25: %.8ee = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c73]
// CHECK:STDOUT:   %bound_method.loc25_11.1: <bound method> = bound_method %int_0.loc25, %impl.elem0.loc25 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.e84]
// CHECK:STDOUT:   %specific_fn.loc25: <specific function> = specific_function %impl.elem0.loc25, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc25_11.2: <bound method> = bound_method %int_0.loc25, %specific_fn.loc25 [concrete = constants.%bound_method.52d]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc25: init %i32 = call %bound_method.loc25_11.2(%int_0.loc25) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc25: init %i32 = converted %int_0.loc25, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc25 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc25
// CHECK:STDOUT: }
// CHECK:STDOUT:
