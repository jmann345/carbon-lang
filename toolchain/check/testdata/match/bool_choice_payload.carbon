// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/bool_choice_payload.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/bool_choice_payload.carbon

// Bool constants as choice-alternative payload subpatterns (W-076 plan
// §1.7): the constant admission in `DoMatchCaseExprPattern` is the single
// shared leaf lane for every expression-pattern position, and `bool` is
// an in-slice choice payload type (`IsInSliceChoicePayloadType`), so
// `case .Tag(true)` goes live with the W-076 widening through the same
// generic lane as tuple elements — no payload-specific code. Coverage
// treats `bool` like a choice inside a payload too
// (docs/design/pattern_matching.md): `.Tag(true)` and `.Tag(false)` together
// cover `.Tag`, so with `.None` the match is exhaustive without a `default`
// arm.

//@dump-sem-ir-begin
choice Wrap {
  Tag(b: bool),
  None
}

fn F(w: Wrap) -> i32 {
  match (w) {
    case .Tag(true) => { return 1; }
    case .Tag(false) => { return 0; }
    case .None => { return 2; }
  }
  return -1;
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- bool_choice_payload.carbon = $bool_choice_payload
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Wrap: type = class_type @Wrap [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.d17: <witness> = impl_witness imports.%Copy.impl_witness_table.99c [concrete]
// CHECK:STDOUT:   %tuple.type.bc0: type = tuple_type (bool) [concrete]
// CHECK:STDOUT:   %.f86: type = custom_layout_type {size=1, align=1, .Tag@0: %tuple.type.bc0} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.abf: type = struct_type {.discriminant: %u1, .payload: %.f86} [concrete]
// CHECK:STDOUT:   %complete_type.490: <witness> = complete_type_witness %struct_type.discriminant.payload.abf [concrete]
// CHECK:STDOUT:   %struct_type.discriminant: type = struct_type {.discriminant: %u1} [concrete]
// CHECK:STDOUT:   %_.param_patt: %pattern_type.831 = value_param_pattern [concrete]
// CHECK:STDOUT:   %_.patt: %pattern_type.831 = wrapper_binding_pattern _, %_.param_patt [concrete]
// CHECK:STDOUT:   %.7c1: Core.Form = init_form %Wrap [concrete]
// CHECK:STDOUT:   %pattern_type.c16: type = pattern_type %Wrap [concrete]
// CHECK:STDOUT:   %return.param_patt.b76: %pattern_type.c16 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.41d: %pattern_type.c16 = return_slot_pattern %return.param_patt.b76, %Wrap [concrete]
// CHECK:STDOUT:   %Wrap.Tag.type: type = fn_type @Wrap.Tag [concrete]
// CHECK:STDOUT:   %Wrap.Tag: %Wrap.Tag.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.bab: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.f70: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.bab) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.d2c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.f70) [concrete]
// CHECK:STDOUT:   %.771: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.d2c, %ImplicitAs.facet.f70 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ba0: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %Copy.facet.ed3: %Copy.type = facet_value bool, (%Copy.impl_witness.d17) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.8ad: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.ed3) [concrete]
// CHECK:STDOUT:   %.690: type = fn_type_with_self_type %Copy.WithSelf.Op.type.8ad, %Copy.facet.ed3 [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %bound_method.86b: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %struct: %struct_type.discriminant = struct_value (%int_1.5c2) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.d31: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.97e: %UInt.as.Copy.impl.Op.type.d31 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.dff: <witness> = impl_witness imports.%Copy.impl_witness_table.bb0, @UInt.as.Copy.impl(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Copy.facet.47c: %Copy.type = facet_value %u1, (%Copy.impl_witness.dff) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.333: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.47c) [concrete]
// CHECK:STDOUT:   %.b74: type = fn_type_with_self_type %Copy.WithSelf.Op.type.333, %Copy.facet.47c [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.116: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.028: %UInt.as.Copy.impl.Op.type.116 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.Copy.impl.Op.028 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %UInt.as.Copy.impl.Op.028, @UInt.as.Copy.impl.Op(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.357: <bound method> = bound_method %int_1.5c2, %UInt.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %uninit: %.f86 = uninitialized_value [concrete]
// CHECK:STDOUT:   %Wrap.val: %Wrap = struct_value (%int_1.5c2, %uninit) [concrete]
// CHECK:STDOUT:   %.7a8: ref %Wrap = temporary invalid, %Wrap.val [concrete]
// CHECK:STDOUT:   %w.param_patt: %pattern_type.c16 = value_param_pattern [concrete]
// CHECK:STDOUT:   %w.patt: %pattern_type.c16 = wrapper_binding_pattern w, %w.param_patt [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %pattern_type.d79: type = pattern_type %tuple.type.bc0 [concrete]
// CHECK:STDOUT:   %.4bb: %pattern_type.d79 = tuple_pattern (@F.%expr_patt.loc32) [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %EqWith.type.289: type = facet_type <@EqWith, @EqWith(bool)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.002: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.65a: %UInt.as.EqWith.impl.Equal.type.002 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.356: <witness> = impl_witness imports.%EqWith.impl_witness_table.fe4, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.a57: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.356) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ed9: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.a57) [concrete]
// CHECK:STDOUT:   %.b6b: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ed9, %EqWith.facet.a57 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.9d7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.310: %UInt.as.EqWith.impl.Equal.type.9d7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.fd1: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.c9f: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.310, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.c5d: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.da9: <witness> = impl_witness imports.%EqWith.impl_witness_table.4f9 [concrete]
// CHECK:STDOUT:   %EqWith.facet.2d8: %EqWith.type.289 = facet_value bool, (%EqWith.impl_witness.da9) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.316: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(bool, %EqWith.facet.2d8) [concrete]
// CHECK:STDOUT:   %.bd3: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.316, %EqWith.facet.2d8 [concrete]
// CHECK:STDOUT:   %bool.as.EqWith.impl.Equal.type: type = fn_type @bool.as.EqWith.impl.Equal [concrete]
// CHECK:STDOUT:   %bool.as.EqWith.impl.Equal: %bool.as.EqWith.impl.Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %bool.as.EqWith.impl.Equal.bound.97c: <bound method> = bound_method %true, %bool.as.EqWith.impl.Equal [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %.2e4: %pattern_type.d79 = tuple_pattern (@F.%expr_patt.loc33) [concrete]
// CHECK:STDOUT:   %bool.as.EqWith.impl.Equal.bound.1d9: <bound method> = bound_method %false, %bool.as.EqWith.impl.Equal [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.98b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.aad: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %bound_method.6e8: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.7df: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness imports.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value Core.IntLiteral, (%Negate.impl_witness) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.43b: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [concrete]
// CHECK:STDOUT:   %.325: type = fn_type_with_self_type %Negate.WithSelf.Op.type.43b, %Negate.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.type: type = fn_type @Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op: %Core.IntLiteral.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-1.638: Core.IntLiteral = int_value -1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.0c3: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.8ca: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_-1.782: %i32 = int_value -1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.613: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.99c = impl_witness_table (%Core.import_ref.613), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6b5: @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op.type (%UInt.as.Copy.impl.Op.type.d31) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op (constants.%UInt.as.Copy.impl.Op.97e)]
// CHECK:STDOUT:   %Copy.impl_witness_table.bb0 = impl_witness_table (%Core.import_ref.6b5), @UInt.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.a4d: %bool.as.EqWith.impl.Equal.type = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.EqWith.impl.Equal]
// CHECK:STDOUT:   %Core.import_ref.a82a = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.4f9 = impl_witness_table (%Core.import_ref.a4d, %Core.import_ref.a82a), @bool.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9009: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.9009), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %Wrap.Tag.decl: %Wrap.Tag.type = fn_decl @Wrap.Tag [concrete = constants.%Wrap.Tag] {
// CHECK:STDOUT:     %_.param_patt: %pattern_type.831 = value_param_pattern [concrete = constants.%_.param_patt]
// CHECK:STDOUT:     %_.patt: %pattern_type.831 = wrapper_binding_pattern _, %_.param_patt [concrete = constants.%_.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.c16 = out_param_pattern [concrete = constants.%return.param_patt.b76]
// CHECK:STDOUT:     %return.patt: %pattern_type.c16 = return_slot_pattern %return.param_patt, constants.%Wrap [concrete = constants.%return.patt.41d]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc25_13.9: Core.Form = init_form constants.%Wrap [concrete = constants.%.7c1]
// CHECK:STDOUT:     %_.param: bool = value_param call_param0
// CHECK:STDOUT:     %_: bool = wrapper_binding _, %_.param
// CHECK:STDOUT:     %return.param: ref %Wrap = out_param call_param1
// CHECK:STDOUT:     %return: ref %Wrap = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Wrap.decl: type = class_decl @Wrap [concrete = constants.%Wrap] {} {}
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %w.param_patt: %pattern_type.c16 = value_param_pattern [concrete = constants.%w.param_patt]
// CHECK:STDOUT:     %w.patt: %pattern_type.c16 = wrapper_binding_pattern w, %w.param_patt [concrete = constants.%w.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc30: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %w.param: %Wrap = value_param call_param0
// CHECK:STDOUT:     %Wrap.ref: type = name_ref Wrap, file.%Wrap.decl [concrete = constants.%Wrap]
// CHECK:STDOUT:     %w: %Wrap = wrapper_binding w, %w.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Wrap {
// CHECK:STDOUT:   %b.param: bool = value_param call_param0
// CHECK:STDOUT:   %.loc26: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:   %b: bool = wrapper_binding b, %b.param
// CHECK:STDOUT:   %.loc28_1.1: type = custom_layout_type {size=1, align=1, .Tag@0: %tuple.type.bc0} [concrete = constants.%.f86]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.discriminant.payload.abf [concrete = constants.%complete_type.490]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc28_1.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc28_1.1: <bound method> = bound_method %int_1, %impl.elem0.loc28_1.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc28_1.1: <specific function> = specific_function %impl.elem0.loc28_1.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc28_1.2: <bound method> = bound_method %int_1, %specific_fn.loc28_1.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc28_1.2(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc28_1.2: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc28_1.3: %u1 = converted %int_1, %.loc28_1.2 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc28_1.4: %struct_type.discriminant = struct_literal (%.loc28_1.3) [concrete = constants.%struct]
// CHECK:STDOUT:   %impl.elem0.loc28_1.2: %.b74 = impl_witness_access constants.%Copy.impl_witness.dff, element0 [concrete = constants.%UInt.as.Copy.impl.Op.028]
// CHECK:STDOUT:   %bound_method.loc28_1.3: <bound method> = bound_method %.loc28_1.3, %impl.elem0.loc28_1.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound]
// CHECK:STDOUT:   %specific_fn.loc28_1.2: <specific function> = specific_function %impl.elem0.loc28_1.2, @UInt.as.Copy.impl.Op(constants.%int_1.5b8) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc28_1.4: <bound method> = bound_method %.loc28_1.3, %specific_fn.loc28_1.2 [concrete = constants.%bound_method.357]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.call: init %u1 = call %bound_method.loc28_1.4(%.loc28_1.3) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc28_1.5: ref %Wrap = temporary_storage
// CHECK:STDOUT:   %.loc28_1.6: ref %u1 = class_element_access %.loc28_1.5, element0
// CHECK:STDOUT:   %.loc28_1.7: init %u1 to %.loc28_1.6 = in_place_init %UInt.as.Copy.impl.Op.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc28_1.8: ref %.f86 = class_element_access %.loc28_1.5, element1
// CHECK:STDOUT:   %uninit: %.f86 = uninitialized_value [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc28_1.9: init %.f86 to %.loc28_1.8 = in_place_init %uninit [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc28_1.10: init %Wrap to %.loc28_1.5 = class_init (%.loc28_1.7, %.loc28_1.9) [concrete = constants.%Wrap.val]
// CHECK:STDOUT:   %.loc28_1.11: init %Wrap = converted %.loc28_1.4, %.loc28_1.10 [concrete = constants.%Wrap.val]
// CHECK:STDOUT:   %.loc28_1.12: ref %Wrap = temporary %.loc28_1.5, %.loc28_1.11 [concrete = constants.%.7a8]
// CHECK:STDOUT:   %.loc28_1.13: %Wrap = acquire_value %.loc28_1.12 [concrete = constants.%Wrap.val]
// CHECK:STDOUT:   %None: %Wrap = alias_binding None, %.loc28_1.13 [concrete = constants.%Wrap.val]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Wrap
// CHECK:STDOUT:   .Tag = generated.%Wrap.Tag.decl
// CHECK:STDOUT:   .None = %None
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc26(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Wrap.Tag(%_.param: bool) -> out %return.param: %Wrap {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc25_13.1: ref %u1 = class_element_access %return.param, element0
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc25_13.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc25_13.1: <bound method> = bound_method %int_0, %impl.elem0.loc25_13.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0.loc25_13.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc25_13.2: <bound method> = bound_method %int_0, %specific_fn [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc25_13.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc25_13.2: init %u1 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc25_13.3: init %u1 to %.loc25_13.1 = in_place_init %.loc25_13.2 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc25_13.4: ref %.f86 = class_element_access %return.param, element1
// CHECK:STDOUT:   %.loc25_13.5: ref %tuple.type.bc0 = class_element_access %.loc25_13.4, element0
// CHECK:STDOUT:   %.loc26_15.1: %tuple.type.bc0 = tuple_literal (%_.param)
// CHECK:STDOUT:   %impl.elem0.loc25_13.2: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc25_13.3: <bound method> = bound_method %_.param, %impl.elem0.loc25_13.2
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call: init bool = call %bound_method.loc25_13.3(%_.param)
// CHECK:STDOUT:   %.loc26_15.2: init %tuple.type.bc0 to %.loc25_13.5 = tuple_init (%bool.as.Copy.impl.Op.call)
// CHECK:STDOUT:   %.loc25_13.6: init %tuple.type.bc0 = converted %.loc26_15.1, %.loc26_15.2
// CHECK:STDOUT:   %.loc25_13.7: init %tuple.type.bc0 to %.loc25_13.5 = in_place_init %.loc25_13.6
// CHECK:STDOUT:   %.loc25_13.8: init %Wrap to %return.param = class_init (%.loc25_13.3, %.loc25_13.7)
// CHECK:STDOUT:   return %.loc25_13.8 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%w.param: %Wrap) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %w.ref: %Wrap = name_ref w, %w
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt.loc32: %pattern_type.831 = expr_pattern %true [concrete] in {
// CHECK:STDOUT:       %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc32_15: %pattern_type.d79 = tuple_pattern (%expr_patt.loc32) [concrete = constants.%.4bb]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc32: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc32_21.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc32_21.1: <bound method> = bound_method %int_0.loc32, %impl.elem0.loc32_21.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc32_21.1: <specific function> = specific_function %impl.elem0.loc32_21.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc32_21.2: <bound method> = bound_method %int_0.loc32, %specific_fn.loc32_21.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc32_21: init %u1 = call %bound_method.loc32_21.2(%int_0.loc32) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc32_21.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc32_21 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc32_21.2: %u1 = converted %int_0.loc32, %.loc32_21.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc32_21.3: ref %u1 = class_element_access %w.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc32_21.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc32_21.3: <bound method> = bound_method %.loc32_21.2, %impl.elem0.loc32_21.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.fd1]
// CHECK:STDOUT:   %specific_fn.loc32_21.2: <specific function> = specific_function %impl.elem0.loc32_21.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc32_21.4: <bound method> = bound_method %.loc32_21.2, %specific_fn.loc32_21.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:   %.loc32_21.4: %u1 = acquire_value %.loc32_21.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc32: init bool = call %bound_method.loc32_21.4(%.loc32_21.2, %.loc32_21.4)
// CHECK:STDOUT:   %.loc32_21.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc32
// CHECK:STDOUT:   %.loc32_21.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc32, %.loc32_21.5
// CHECK:STDOUT:   %false.loc32: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   if %.loc32_21.6 br !match.case.then.loc32_21.1 else br !match.<unexpected BranchWithArg>.loc32(%false.loc32)
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc32_21.1:
// CHECK:STDOUT:   %.loc32_21.7: ref %.f86 = class_element_access %w.ref, element1
// CHECK:STDOUT:   %.loc32_21.8: ref %tuple.type.bc0 = class_element_access %.loc32_21.7, element0
// CHECK:STDOUT:   %tuple.elem0.loc32: ref bool = tuple_access %.loc32_21.8, element0
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %impl.elem0.loc32_21.3: %.bd3 = impl_witness_access constants.%EqWith.impl_witness.da9, element0 [concrete = constants.%bool.as.EqWith.impl.Equal]
// CHECK:STDOUT:   %bound_method.loc32_21.5: <bound method> = bound_method %true, %impl.elem0.loc32_21.3 [concrete = constants.%bool.as.EqWith.impl.Equal.bound.97c]
// CHECK:STDOUT:   %.loc32_21.9: bool = acquire_value %tuple.elem0.loc32
// CHECK:STDOUT:   %bool.as.EqWith.impl.Equal.call.loc32: init bool = call %bound_method.loc32_21.5(%true, %.loc32_21.9)
// CHECK:STDOUT:   %.loc32_21.10: bool = value_of_initializer %bool.as.EqWith.impl.Equal.call.loc32
// CHECK:STDOUT:   %.loc32_21.11: bool = converted %bool.as.EqWith.impl.Equal.call.loc32, %.loc32_21.10
// CHECK:STDOUT:   br !match.<unexpected BranchWithArg>.loc32(%.loc32_21.11)
// CHECK:STDOUT:
// CHECK:STDOUT: !match.<unexpected BranchWithArg>.loc32:
// CHECK:STDOUT:   %.loc32_21.12: bool = block_arg !match.<unexpected BranchWithArg>.loc32
// CHECK:STDOUT:   if %.loc32_21.12 br !match.case.then.loc32_21.2 else br !match.case.else.loc32
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc32_21.2:
// CHECK:STDOUT:   %int_1.loc32: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc32_34: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc32_34.1: <bound method> = bound_method %int_1.loc32, %impl.elem0.loc32_34 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc32_34: <specific function> = specific_function %impl.elem0.loc32_34, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc32_34.2: <bound method> = bound_method %int_1.loc32, %specific_fn.loc32_34 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc32_34: init %i32 = call %bound_method.loc32_34.2(%int_1.loc32) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc32_34: init %i32 = converted %int_1.loc32, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc32_34 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc32_34
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc32:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt.loc33: %pattern_type.831 = expr_pattern %false.loc33_15 [concrete] in {
// CHECK:STDOUT:       %false.loc33_15: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc33_15: %pattern_type.d79 = tuple_pattern (%expr_patt.loc33) [concrete = constants.%.2e4]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc33_22: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc33_22.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc33_22.1: <bound method> = bound_method %int_0.loc33_22, %impl.elem0.loc33_22.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc33_22.1: <specific function> = specific_function %impl.elem0.loc33_22.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc33_22.2: <bound method> = bound_method %int_0.loc33_22, %specific_fn.loc33_22.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc33_22: init %u1 = call %bound_method.loc33_22.2(%int_0.loc33_22) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc33_22.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc33_22 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc33_22.2: %u1 = converted %int_0.loc33_22, %.loc33_22.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc33_22.3: ref %u1 = class_element_access %w.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc33_22.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc33_22.3: <bound method> = bound_method %.loc33_22.2, %impl.elem0.loc33_22.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.fd1]
// CHECK:STDOUT:   %specific_fn.loc33_22.2: <specific function> = specific_function %impl.elem0.loc33_22.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc33_22.4: <bound method> = bound_method %.loc33_22.2, %specific_fn.loc33_22.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:   %.loc33_22.4: %u1 = acquire_value %.loc33_22.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc33: init bool = call %bound_method.loc33_22.4(%.loc33_22.2, %.loc33_22.4)
// CHECK:STDOUT:   %.loc33_22.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc33
// CHECK:STDOUT:   %.loc33_22.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc33, %.loc33_22.5
// CHECK:STDOUT:   %false.loc33_22: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   if %.loc33_22.6 br !match.case.then.loc33_22.1 else br !match.<unexpected BranchWithArg>.loc33(%false.loc33_22)
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc33_22.1:
// CHECK:STDOUT:   %.loc33_22.7: ref %.f86 = class_element_access %w.ref, element1
// CHECK:STDOUT:   %.loc33_22.8: ref %tuple.type.bc0 = class_element_access %.loc33_22.7, element0
// CHECK:STDOUT:   %tuple.elem0.loc33: ref bool = tuple_access %.loc33_22.8, element0
// CHECK:STDOUT:   %false.loc33_15: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   %impl.elem0.loc33_22.3: %.bd3 = impl_witness_access constants.%EqWith.impl_witness.da9, element0 [concrete = constants.%bool.as.EqWith.impl.Equal]
// CHECK:STDOUT:   %bound_method.loc33_22.5: <bound method> = bound_method %false.loc33_15, %impl.elem0.loc33_22.3 [concrete = constants.%bool.as.EqWith.impl.Equal.bound.1d9]
// CHECK:STDOUT:   %.loc33_22.9: bool = acquire_value %tuple.elem0.loc33
// CHECK:STDOUT:   %bool.as.EqWith.impl.Equal.call.loc33: init bool = call %bound_method.loc33_22.5(%false.loc33_15, %.loc33_22.9)
// CHECK:STDOUT:   %.loc33_22.10: bool = value_of_initializer %bool.as.EqWith.impl.Equal.call.loc33
// CHECK:STDOUT:   %.loc33_22.11: bool = converted %bool.as.EqWith.impl.Equal.call.loc33, %.loc33_22.10
// CHECK:STDOUT:   br !match.<unexpected BranchWithArg>.loc33(%.loc33_22.11)
// CHECK:STDOUT:
// CHECK:STDOUT: !match.<unexpected BranchWithArg>.loc33:
// CHECK:STDOUT:   %.loc33_22.12: bool = block_arg !match.<unexpected BranchWithArg>.loc33
// CHECK:STDOUT:   if %.loc33_22.12 br !match.case.then.loc33_22.2 else br !match.case.else.loc33
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc33_22.2:
// CHECK:STDOUT:   %int_0.loc33_34: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc33_35: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc33_35.1: <bound method> = bound_method %int_0.loc33_34, %impl.elem0.loc33_35 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc33_35: <specific function> = specific_function %impl.elem0.loc33_35, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc33_35.2: <bound method> = bound_method %int_0.loc33_34, %specific_fn.loc33_35 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc33_35: init %i32 = call %bound_method.loc33_35.2(%int_0.loc33_34) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc33_35: init %i32 = converted %int_0.loc33_34, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc33_35 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc33_35
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc33:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt.loc34: %pattern_type.c16 = expr_pattern %None.ref [concrete] in {
// CHECK:STDOUT:       %None.ref: %Wrap = name_ref None, @Wrap.%None [concrete = constants.%Wrap.val]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %None.ref: %Wrap = name_ref None, @Wrap.%None [concrete = constants.%Wrap.val]
// CHECK:STDOUT:   %int_1.loc34: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc34_16.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc34_16.1: <bound method> = bound_method %int_1.loc34, %impl.elem0.loc34_16.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc34_16.1: <specific function> = specific_function %impl.elem0.loc34_16.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc34_16.2: <bound method> = bound_method %int_1.loc34, %specific_fn.loc34_16.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc34_16: init %u1 = call %bound_method.loc34_16.2(%int_1.loc34) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc34_16.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc34_16 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc34_16.2: %u1 = converted %int_1.loc34, %.loc34_16.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc34_16.3: ref %u1 = class_element_access %w.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc34_16.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc34_16.3: <bound method> = bound_method %.loc34_16.2, %impl.elem0.loc34_16.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc34_16.2: <specific function> = specific_function %impl.elem0.loc34_16.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc34_16.4: <bound method> = bound_method %.loc34_16.2, %specific_fn.loc34_16.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:   %.loc34_16.4: %u1 = acquire_value %.loc34_16.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc34: init bool = call %bound_method.loc34_16.4(%.loc34_16.2, %.loc34_16.4)
// CHECK:STDOUT:   %.loc34_16.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc34
// CHECK:STDOUT:   %.loc34_16.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc34, %.loc34_16.5
// CHECK:STDOUT:   if %.loc34_16.6 br !match.case.then.loc34 else br !match.case.else.loc34
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc34:
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem0.loc34_29: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc34_29.1: <bound method> = bound_method %int_2, %impl.elem0.loc34_29 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f]
// CHECK:STDOUT:   %specific_fn.loc34_29: <specific function> = specific_function %impl.elem0.loc34_29, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc34_29.2: <bound method> = bound_method %int_2, %specific_fn.loc34_29 [concrete = constants.%bound_method.7df]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc34_29: init %i32 = call %bound_method.loc34_29.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc34_29: init %i32 = converted %int_2, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc34_29 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   return %.loc34_29
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc34:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %int_1.loc36: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1: %.325 = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc36_10: <bound method> = bound_method %int_1.loc36, %impl.elem1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc36_10(%int_1.loc36) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %impl.elem0.loc36: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc36_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %impl.elem0.loc36 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.0c3]
// CHECK:STDOUT:   %specific_fn.loc36: <specific function> = specific_function %impl.elem0.loc36, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc36_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %specific_fn.loc36 [concrete = constants.%bound_method.8ca]
// CHECK:STDOUT:   %.loc36_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %.loc36_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc36_10.1 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc36: init %i32 = call %bound_method.loc36_12.2(%.loc36_10.2) [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   %.loc36_12: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc36 [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   return %.loc36_12
// CHECK:STDOUT: }
// CHECK:STDOUT:
