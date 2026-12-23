// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/binding_choice_scrutinee.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/binding_choice_scrutinee.carbon

// A `case` binding pattern also binds a choice-typed scrutinee's value, and
// the bound value can itself be matched again in the arm's body — a nested
// match through a case binding (re-platform plan S2b; nested-match stack
// discipline per risks R-2/R-8).
//@dump-sem-ir-begin
choice Signal {
  Go(speed: i32),
  Stop,
  Wait
}

fn Classify(s: Signal) -> i32 {
  match (s) {
    case .Stop => { return 0; }
    case c: Signal => {
      match (c) {
        case .Wait => { return 1; }
        default => { return 2; }
      }
    }
  }
  return -1;
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- binding_choice_scrutinee.carbon = $binding_choice_scrutinee
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Signal: type = class_type @Signal [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %u2: type = class_type @UInt, @UInt(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.b81: type = custom_layout_type {size=4, align=4, .Go@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.167: type = struct_type {.discriminant: %u2, .payload: %.b81} [concrete]
// CHECK:STDOUT:   %complete_type.c56: <witness> = complete_type_witness %struct_type.discriminant.payload.167 [concrete]
// CHECK:STDOUT:   %struct_type.discriminant: type = struct_type {.discriminant: %u2} [concrete]
// CHECK:STDOUT:   %_.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %_.patt: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt [concrete]
// CHECK:STDOUT:   %.1d7: Core.Form = init_form %Signal [concrete]
// CHECK:STDOUT:   %pattern_type.1de: type = pattern_type %Signal [concrete]
// CHECK:STDOUT:   %return.param_patt.463: %pattern_type.1de = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.a55: %pattern_type.1de = return_slot_pattern %return.param_patt.463, %Signal [concrete]
// CHECK:STDOUT:   %Signal.Go.type: type = fn_type @Signal.Go [concrete]
// CHECK:STDOUT:   %Signal.Go: %Signal.Go.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.173: type = facet_type <@ImplicitAs, @ImplicitAs(%u2)> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.280: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.fce: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.280 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.0bf: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.9a7, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.6d6: %ImplicitAs.type.173 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.0bf) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.24b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u2, %ImplicitAs.facet.6d6) [concrete]
// CHECK:STDOUT:   %.1e6: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.24b, %ImplicitAs.facet.6d6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.a9b: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.b90: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.a9b = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.82a: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.b90 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.44f: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.b90, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.4de: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.44f [concrete]
// CHECK:STDOUT:   %int_0.fdb: %u2 = int_value 0 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.ce0: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.21d: %Int.as.Copy.impl.Op.type.ce0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.718: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.29b: type = fn_type_with_self_type %Copy.WithSelf.Op.type.718, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.d54: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.283: %Int.as.Copy.impl.Op.type.d54 = struct_value () [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.283, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.3fc: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.b90 [concrete]
// CHECK:STDOUT:   %bound_method.1ec: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.44f [concrete]
// CHECK:STDOUT:   %int_1.cd4: %u2 = int_value 1 [concrete]
// CHECK:STDOUT:   %struct.a72: %struct_type.discriminant = struct_value (%int_1.cd4) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.663: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.2e5: %UInt.as.Copy.impl.Op.type.663 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.934: <witness> = impl_witness imports.%Copy.impl_witness_table.f41, @UInt.as.Copy.impl(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %Copy.facet.1ac: %Copy.type = facet_value %u2, (%Copy.impl_witness.934) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f3b: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.1ac) [concrete]
// CHECK:STDOUT:   %.be5: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f3b, %Copy.facet.1ac [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.62f: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.187: %UInt.as.Copy.impl.Op.type.62f = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.bound.356: <bound method> = bound_method %int_1.cd4, %UInt.as.Copy.impl.Op.187 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %UInt.as.Copy.impl.Op.187, @UInt.as.Copy.impl.Op(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.074: <bound method> = bound_method %int_1.cd4, %UInt.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %uninit: %.b81 = uninitialized_value [concrete]
// CHECK:STDOUT:   %Signal.val.a10: %Signal = struct_value (%int_1.cd4, %uninit) [concrete]
// CHECK:STDOUT:   %.b23: ref %Signal = temporary invalid, %Signal.val.a10 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.2d5: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.b90 [concrete]
// CHECK:STDOUT:   %bound_method.8fe: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.44f [concrete]
// CHECK:STDOUT:   %int_2.830: %u2 = int_value 2 [concrete]
// CHECK:STDOUT:   %struct.675: %struct_type.discriminant = struct_value (%int_2.830) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.bound.062: <bound method> = bound_method %int_2.830, %UInt.as.Copy.impl.Op.187 [concrete]
// CHECK:STDOUT:   %bound_method.6c0: <bound method> = bound_method %int_2.830, %UInt.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %Signal.val.0f4: %Signal = struct_value (%int_2.830, %uninit) [concrete]
// CHECK:STDOUT:   %.798: ref %Signal = temporary invalid, %Signal.val.0f4 [concrete]
// CHECK:STDOUT:   %s.param_patt: %pattern_type.1de = value_param_pattern [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.1de = wrapper_binding_pattern s, %s.param_patt [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Classify.type: type = fn_type @Classify [concrete]
// CHECK:STDOUT:   %Classify: %Classify.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ca6: type = facet_type <@EqWith, @EqWith(%u2)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.74c: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.b7e: %UInt.as.EqWith.impl.Equal.type.74c = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.358: <witness> = impl_witness imports.%EqWith.impl_witness_table.a6f, @UInt.as.EqWith.impl.dc4(%int_2.ecc, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %EqWith.facet.2f6: %EqWith.type.ca6 = facet_value %u2, (%EqWith.impl_witness.358) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.718: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u2, %EqWith.facet.2f6) [concrete]
// CHECK:STDOUT:   %.6e0: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.718, %EqWith.facet.2f6 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.cf9: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%int_2.ecc, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.27a: %UInt.as.EqWith.impl.Equal.type.cf9 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.a82: <bound method> = bound_method %int_1.cd4, %UInt.as.EqWith.impl.Equal.27a [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.a6b: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.27a, @UInt.as.EqWith.impl.Equal.1(%int_2.ecc, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.835: <bound method> = bound_method %int_1.cd4, %UInt.as.EqWith.impl.Equal.specific_fn.a6b [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.4a8: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.972: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.778: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %.8ee: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.778, %ImplicitAs.facet.972 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e85: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e85 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.e84: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.52d: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.1de = value_binding_pattern c [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.c75: <bound method> = bound_method %int_2.830, %UInt.as.EqWith.impl.Equal.27a [concrete]
// CHECK:STDOUT:   %bound_method.cf9: <bound method> = bound_method %int_2.830, %UInt.as.EqWith.impl.Equal.specific_fn.a6b [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.323: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73 [concrete]
// CHECK:STDOUT:   %bound_method.6ca: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.11c: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73 [concrete]
// CHECK:STDOUT:   %bound_method.6e1: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness imports.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value Core.IntLiteral, (%Negate.impl_witness) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.ed9: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [concrete]
// CHECK:STDOUT:   %.ca8: type = fn_type_with_self_type %Negate.WithSelf.Op.type.ed9, %Negate.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.type: type = fn_type @Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op: %Core.IntLiteral.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-1.638: Core.IntLiteral = int_value -1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.4b6: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73 [concrete]
// CHECK:STDOUT:   %bound_method.9ee: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a [concrete]
// CHECK:STDOUT:   %int_-1.782: %i32 = int_value -1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.814: @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.280) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.fce)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.9a7 = impl_witness_table (%Core.import_ref.814), @Core.IntLiteral.as.ImplicitAs.impl.b0c [concrete]
// CHECK:STDOUT:   %Core.import_ref.857: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.ce0) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.21d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.857), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.29b: @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op.type (%UInt.as.Copy.impl.Op.type.663) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op (constants.%UInt.as.Copy.impl.Op.2e5)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f41 = impl_witness_table (%Core.import_ref.29b), @UInt.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.f50: @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.74c) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.b7e)]
// CHECK:STDOUT:   %Core.import_ref.fff = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a6f = impl_witness_table (%Core.import_ref.f50, %Core.import_ref.fff), @UInt.as.EqWith.impl.dc4 [concrete]
// CHECK:STDOUT:   %Core.import_ref.0ad: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.4a8)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0ad), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.cfa: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.cfa), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %Signal.Go.decl: %Signal.Go.type = fn_decl @Signal.Go [concrete = constants.%Signal.Go] {
// CHECK:STDOUT:     %_.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%_.param_patt]
// CHECK:STDOUT:     %_.patt: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt [concrete = constants.%_.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.1de = out_param_pattern [concrete = constants.%return.param_patt.463]
// CHECK:STDOUT:     %return.patt: %pattern_type.1de = return_slot_pattern %return.param_patt, constants.%Signal [concrete = constants.%return.patt.a55]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc18_15.9: Core.Form = init_form constants.%Signal [concrete = constants.%.1d7]
// CHECK:STDOUT:     %_.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %_: %i32 = wrapper_binding _, %_.param
// CHECK:STDOUT:     %return.param: ref %Signal = out_param call_param1
// CHECK:STDOUT:     %return: ref %Signal = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Signal.decl: type = class_decl @Signal [concrete = constants.%Signal] {} {}
// CHECK:STDOUT:   %Classify.decl: %Classify.type = fn_decl @Classify [concrete = constants.%Classify] {
// CHECK:STDOUT:     %s.param_patt: %pattern_type.1de = value_param_pattern [concrete = constants.%s.param_patt]
// CHECK:STDOUT:     %s.patt: %pattern_type.1de = wrapper_binding_pattern s, %s.param_patt [concrete = constants.%s.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc24: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %s.param: %Signal = value_param call_param0
// CHECK:STDOUT:     %Signal.ref.loc24: type = name_ref Signal, file.%Signal.decl [concrete = constants.%Signal]
// CHECK:STDOUT:     %s: %Signal = wrapper_binding s, %s.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Signal {
// CHECK:STDOUT:   %speed.param: %i32 = value_param call_param0
// CHECK:STDOUT:   %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %speed: %i32 = wrapper_binding speed, %speed.param
// CHECK:STDOUT:   %.loc22_1.1: type = custom_layout_type {size=4, align=4, .Go@0: %tuple.type.294} [concrete = constants.%.b81]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.discriminant.payload.167 [concrete = constants.%complete_type.c56]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc20_7.1: %.1e6 = impl_witness_access constants.%ImplicitAs.impl_witness.0bf, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.b90]
// CHECK:STDOUT:   %bound_method.loc20_7.1: <bound method> = bound_method %int_1, %impl.elem0.loc20_7.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.3fc]
// CHECK:STDOUT:   %specific_fn.loc20_7.1: <specific function> = specific_function %impl.elem0.loc20_7.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.44f]
// CHECK:STDOUT:   %bound_method.loc20_7.2: <bound method> = bound_method %int_1, %specific_fn.loc20_7.1 [concrete = constants.%bound_method.1ec]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20: init %u2 = call %bound_method.loc20_7.2(%int_1) [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc20_7.1: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20 [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc20_7.2: %u2 = converted %int_1, %.loc20_7.1 [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc20_7.3: %struct_type.discriminant = struct_literal (%.loc20_7.2) [concrete = constants.%struct.a72]
// CHECK:STDOUT:   %impl.elem0.loc20_7.2: %.be5 = impl_witness_access constants.%Copy.impl_witness.934, element0 [concrete = constants.%UInt.as.Copy.impl.Op.187]
// CHECK:STDOUT:   %bound_method.loc20_7.3: <bound method> = bound_method %.loc20_7.2, %impl.elem0.loc20_7.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound.356]
// CHECK:STDOUT:   %specific_fn.loc20_7.2: <specific function> = specific_function %impl.elem0.loc20_7.2, @UInt.as.Copy.impl.Op(constants.%int_2.ecc) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc20_7.4: <bound method> = bound_method %.loc20_7.2, %specific_fn.loc20_7.2 [concrete = constants.%bound_method.074]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.call.loc20: init %u2 = call %bound_method.loc20_7.4(%.loc20_7.2) [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc20_7.4: ref %Signal = temporary_storage
// CHECK:STDOUT:   %.loc20_7.5: ref %u2 = class_element_access %.loc20_7.4, element0
// CHECK:STDOUT:   %.loc20_7.6: init %u2 to %.loc20_7.5 = in_place_init %UInt.as.Copy.impl.Op.call.loc20 [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc20_7.7: ref %.b81 = class_element_access %.loc20_7.4, element1
// CHECK:STDOUT:   %uninit.loc20: %.b81 = uninitialized_value [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc20_7.8: init %.b81 to %.loc20_7.7 = in_place_init %uninit.loc20 [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc20_7.9: init %Signal to %.loc20_7.4 = class_init (%.loc20_7.6, %.loc20_7.8) [concrete = constants.%Signal.val.a10]
// CHECK:STDOUT:   %.loc20_7.10: init %Signal = converted %.loc20_7.3, %.loc20_7.9 [concrete = constants.%Signal.val.a10]
// CHECK:STDOUT:   %.loc20_7.11: ref %Signal = temporary %.loc20_7.4, %.loc20_7.10 [concrete = constants.%.b23]
// CHECK:STDOUT:   %.loc20_7.12: %Signal = acquire_value %.loc20_7.11 [concrete = constants.%Signal.val.a10]
// CHECK:STDOUT:   %Stop: %Signal = alias_binding Stop, %.loc20_7.12 [concrete = constants.%Signal.val.a10]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem0.loc22_1.1: %.1e6 = impl_witness_access constants.%ImplicitAs.impl_witness.0bf, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.b90]
// CHECK:STDOUT:   %bound_method.loc22_1.1: <bound method> = bound_method %int_2, %impl.elem0.loc22_1.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.2d5]
// CHECK:STDOUT:   %specific_fn.loc22_1.1: <specific function> = specific_function %impl.elem0.loc22_1.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.44f]
// CHECK:STDOUT:   %bound_method.loc22_1.2: <bound method> = bound_method %int_2, %specific_fn.loc22_1.1 [concrete = constants.%bound_method.8fe]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22: init %u2 = call %bound_method.loc22_1.2(%int_2) [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc22_1.2: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22 [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc22_1.3: %u2 = converted %int_2, %.loc22_1.2 [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc22_1.4: %struct_type.discriminant = struct_literal (%.loc22_1.3) [concrete = constants.%struct.675]
// CHECK:STDOUT:   %impl.elem0.loc22_1.2: %.be5 = impl_witness_access constants.%Copy.impl_witness.934, element0 [concrete = constants.%UInt.as.Copy.impl.Op.187]
// CHECK:STDOUT:   %bound_method.loc22_1.3: <bound method> = bound_method %.loc22_1.3, %impl.elem0.loc22_1.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound.062]
// CHECK:STDOUT:   %specific_fn.loc22_1.2: <specific function> = specific_function %impl.elem0.loc22_1.2, @UInt.as.Copy.impl.Op(constants.%int_2.ecc) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc22_1.4: <bound method> = bound_method %.loc22_1.3, %specific_fn.loc22_1.2 [concrete = constants.%bound_method.6c0]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.call.loc22: init %u2 = call %bound_method.loc22_1.4(%.loc22_1.3) [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc22_1.5: ref %Signal = temporary_storage
// CHECK:STDOUT:   %.loc22_1.6: ref %u2 = class_element_access %.loc22_1.5, element0
// CHECK:STDOUT:   %.loc22_1.7: init %u2 to %.loc22_1.6 = in_place_init %UInt.as.Copy.impl.Op.call.loc22 [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc22_1.8: ref %.b81 = class_element_access %.loc22_1.5, element1
// CHECK:STDOUT:   %uninit.loc22: %.b81 = uninitialized_value [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc22_1.9: init %.b81 to %.loc22_1.8 = in_place_init %uninit.loc22 [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc22_1.10: init %Signal to %.loc22_1.5 = class_init (%.loc22_1.7, %.loc22_1.9) [concrete = constants.%Signal.val.0f4]
// CHECK:STDOUT:   %.loc22_1.11: init %Signal = converted %.loc22_1.4, %.loc22_1.10 [concrete = constants.%Signal.val.0f4]
// CHECK:STDOUT:   %.loc22_1.12: ref %Signal = temporary %.loc22_1.5, %.loc22_1.11 [concrete = constants.%.798]
// CHECK:STDOUT:   %.loc22_1.13: %Signal = acquire_value %.loc22_1.12 [concrete = constants.%Signal.val.0f4]
// CHECK:STDOUT:   %Wait: %Signal = alias_binding Wait, %.loc22_1.13 [concrete = constants.%Signal.val.0f4]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Signal
// CHECK:STDOUT:   .Go = generated.%Signal.Go.decl
// CHECK:STDOUT:   .Stop = %Stop
// CHECK:STDOUT:   .Wait = %Wait
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Signal.Go(%_.param: %i32) -> out %return.param: %Signal {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc18_15.1: ref %u2 = class_element_access %return.param, element0
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc18_15.1: %.1e6 = impl_witness_access constants.%ImplicitAs.impl_witness.0bf, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.b90]
// CHECK:STDOUT:   %bound_method.loc18_15.1: <bound method> = bound_method %int_0, %impl.elem0.loc18_15.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.82a]
// CHECK:STDOUT:   %specific_fn.loc18_15.1: <specific function> = specific_function %impl.elem0.loc18_15.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.44f]
// CHECK:STDOUT:   %bound_method.loc18_15.2: <bound method> = bound_method %int_0, %specific_fn.loc18_15.1 [concrete = constants.%bound_method.4de]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc18_15.2(%int_0) [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc18_15.2: init %u2 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc18_15.3: init %u2 to %.loc18_15.1 = in_place_init %.loc18_15.2 [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc18_15.4: ref %.b81 = class_element_access %return.param, element1
// CHECK:STDOUT:   %.loc18_15.5: ref %tuple.type.294 = class_element_access %.loc18_15.4, element0
// CHECK:STDOUT:   %.loc19_17.1: %tuple.type.294 = tuple_literal (%_.param)
// CHECK:STDOUT:   %impl.elem0.loc18_15.2: %.29b = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.283]
// CHECK:STDOUT:   %bound_method.loc18_15.3: <bound method> = bound_method %_.param, %impl.elem0.loc18_15.2
// CHECK:STDOUT:   %specific_fn.loc18_15.2: <specific function> = specific_function %impl.elem0.loc18_15.2, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc18_15.4: <bound method> = bound_method %_.param, %specific_fn.loc18_15.2
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc18_15.4(%_.param)
// CHECK:STDOUT:   %.loc19_17.2: init %tuple.type.294 to %.loc18_15.5 = tuple_init (%Int.as.Copy.impl.Op.call)
// CHECK:STDOUT:   %.loc18_15.6: init %tuple.type.294 = converted %.loc19_17.1, %.loc19_17.2
// CHECK:STDOUT:   %.loc18_15.7: init %tuple.type.294 to %.loc18_15.5 = in_place_init %.loc18_15.6
// CHECK:STDOUT:   %.loc18_15.8: init %Signal to %return.param = class_init (%.loc18_15.3, %.loc18_15.7)
// CHECK:STDOUT:   return %.loc18_15.8 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Classify(%s.param: %Signal) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %s.ref: %Signal = name_ref s, %s
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt.loc26: %pattern_type.1de = expr_pattern %Stop.ref [concrete] in {
// CHECK:STDOUT:       %Stop.ref: %Signal = name_ref Stop, @Signal.%Stop [concrete = constants.%Signal.val.a10]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Stop.ref: %Signal = name_ref Stop, @Signal.%Stop [concrete = constants.%Signal.val.a10]
// CHECK:STDOUT:   %int_1.loc26: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc26_16.1: %.1e6 = impl_witness_access constants.%ImplicitAs.impl_witness.0bf, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.b90]
// CHECK:STDOUT:   %bound_method.loc26_16.1: <bound method> = bound_method %int_1.loc26, %impl.elem0.loc26_16.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.3fc]
// CHECK:STDOUT:   %specific_fn.loc26_16.1: <specific function> = specific_function %impl.elem0.loc26_16.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.44f]
// CHECK:STDOUT:   %bound_method.loc26_16.2: <bound method> = bound_method %int_1.loc26, %specific_fn.loc26_16.1 [concrete = constants.%bound_method.1ec]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc26_16: init %u2 = call %bound_method.loc26_16.2(%int_1.loc26) [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc26_16.1: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc26_16 [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc26_16.2: %u2 = converted %int_1.loc26, %.loc26_16.1 [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc26_16.3: ref %u2 = class_element_access %s.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc26_16.2: %.6e0 = impl_witness_access constants.%EqWith.impl_witness.358, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.27a]
// CHECK:STDOUT:   %bound_method.loc26_16.3: <bound method> = bound_method %.loc26_16.2, %impl.elem0.loc26_16.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.a82]
// CHECK:STDOUT:   %specific_fn.loc26_16.2: <specific function> = specific_function %impl.elem0.loc26_16.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_2.ecc, constants.%int_2.ecc) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.a6b]
// CHECK:STDOUT:   %bound_method.loc26_16.4: <bound method> = bound_method %.loc26_16.2, %specific_fn.loc26_16.2 [concrete = constants.%bound_method.835]
// CHECK:STDOUT:   %.loc26_16.4: %u2 = acquire_value %.loc26_16.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc26: init bool = call %bound_method.loc26_16.4(%.loc26_16.2, %.loc26_16.4)
// CHECK:STDOUT:   %.loc26_16.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc26
// CHECK:STDOUT:   %.loc26_16.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc26, %.loc26_16.5
// CHECK:STDOUT:   if %.loc26_16.6 br !match.case.then.loc26 else br !match.case.else.loc26
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc26:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc26_29: %.8ee = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c73]
// CHECK:STDOUT:   %bound_method.loc26_29.1: <bound method> = bound_method %int_0, %impl.elem0.loc26_29 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.e84]
// CHECK:STDOUT:   %specific_fn.loc26_29: <specific function> = specific_function %impl.elem0.loc26_29, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a]
// CHECK:STDOUT:   %bound_method.loc26_29.2: <bound method> = bound_method %int_0, %specific_fn.loc26_29 [concrete = constants.%bound_method.52d]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc26_29: init %i32 = call %bound_method.loc26_29.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc26_29: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc26_29 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc26_29
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc26:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %c.patt: %pattern_type.1de = value_binding_pattern c [concrete = constants.%c.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   if %true br !match.case.then.loc27 else br !match.case.else.loc27
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc27:
// CHECK:STDOUT:   %Signal.ref.loc27: type = name_ref Signal, file.%Signal.decl [concrete = constants.%Signal]
// CHECK:STDOUT:   %c: %Signal = wrapper_binding c, %s.ref
// CHECK:STDOUT:   %c.ref: %Signal = name_ref c, %c
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt.loc29: %pattern_type.1de = expr_pattern %Wait.ref [concrete] in {
// CHECK:STDOUT:       %Wait.ref: %Signal = name_ref Wait, @Signal.%Wait [concrete = constants.%Signal.val.0f4]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Wait.ref: %Signal = name_ref Wait, @Signal.%Wait [concrete = constants.%Signal.val.0f4]
// CHECK:STDOUT:   %int_2.loc29: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem0.loc29_20.1: %.1e6 = impl_witness_access constants.%ImplicitAs.impl_witness.0bf, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.b90]
// CHECK:STDOUT:   %bound_method.loc29_20.1: <bound method> = bound_method %int_2.loc29, %impl.elem0.loc29_20.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.2d5]
// CHECK:STDOUT:   %specific_fn.loc29_20.1: <specific function> = specific_function %impl.elem0.loc29_20.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.44f]
// CHECK:STDOUT:   %bound_method.loc29_20.2: <bound method> = bound_method %int_2.loc29, %specific_fn.loc29_20.1 [concrete = constants.%bound_method.8fe]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc29_20: init %u2 = call %bound_method.loc29_20.2(%int_2.loc29) [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc29_20.1: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc29_20 [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc29_20.2: %u2 = converted %int_2.loc29, %.loc29_20.1 [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc29_20.3: ref %u2 = class_element_access %c.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc29_20.2: %.6e0 = impl_witness_access constants.%EqWith.impl_witness.358, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.27a]
// CHECK:STDOUT:   %bound_method.loc29_20.3: <bound method> = bound_method %.loc29_20.2, %impl.elem0.loc29_20.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.c75]
// CHECK:STDOUT:   %specific_fn.loc29_20.2: <specific function> = specific_function %impl.elem0.loc29_20.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_2.ecc, constants.%int_2.ecc) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.a6b]
// CHECK:STDOUT:   %bound_method.loc29_20.4: <bound method> = bound_method %.loc29_20.2, %specific_fn.loc29_20.2 [concrete = constants.%bound_method.cf9]
// CHECK:STDOUT:   %.loc29_20.4: %u2 = acquire_value %.loc29_20.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc29: init bool = call %bound_method.loc29_20.4(%.loc29_20.2, %.loc29_20.4)
// CHECK:STDOUT:   %.loc29_20.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc29
// CHECK:STDOUT:   %.loc29_20.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc29, %.loc29_20.5
// CHECK:STDOUT:   if %.loc29_20.6 br !match.case.then.loc29 else br !match.case.else.loc29
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc29:
// CHECK:STDOUT:   %int_1.loc29: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc29_33: %.8ee = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c73]
// CHECK:STDOUT:   %bound_method.loc29_33.1: <bound method> = bound_method %int_1.loc29, %impl.elem0.loc29_33 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.323]
// CHECK:STDOUT:   %specific_fn.loc29_33: <specific function> = specific_function %impl.elem0.loc29_33, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a]
// CHECK:STDOUT:   %bound_method.loc29_33.2: <bound method> = bound_method %int_1.loc29, %specific_fn.loc29_33 [concrete = constants.%bound_method.6ca]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc29_33: init %i32 = call %bound_method.loc29_33.2(%int_1.loc29) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc29_33: init %i32 = converted %int_1.loc29, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc29_33 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc29_33
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc29:
// CHECK:STDOUT:   %int_2.loc30: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem0.loc30: %.8ee = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c73]
// CHECK:STDOUT:   %bound_method.loc30_30.1: <bound method> = bound_method %int_2.loc30, %impl.elem0.loc30 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.11c]
// CHECK:STDOUT:   %specific_fn.loc30: <specific function> = specific_function %impl.elem0.loc30, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a]
// CHECK:STDOUT:   %bound_method.loc30_30.2: <bound method> = bound_method %int_2.loc30, %specific_fn.loc30 [concrete = constants.%bound_method.6e1]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc30: init %i32 = call %bound_method.loc30_30.2(%int_2.loc30) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc30: init %i32 = converted %int_2.loc30, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc30 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   return %.loc30
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc27:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %int_1.loc34: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1: %.ca8 = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc34_10: <bound method> = bound_method %int_1.loc34, %impl.elem1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc34_10(%int_1.loc34) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %impl.elem0.loc34: %.8ee = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c73]
// CHECK:STDOUT:   %bound_method.loc34_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %impl.elem0.loc34 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.4b6]
// CHECK:STDOUT:   %specific_fn.loc34: <specific function> = specific_function %impl.elem0.loc34, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a]
// CHECK:STDOUT:   %bound_method.loc34_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %specific_fn.loc34 [concrete = constants.%bound_method.9ee]
// CHECK:STDOUT:   %.loc34_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %.loc34_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc34_10.1 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc34: init %i32 = call %bound_method.loc34_12.2(%.loc34_10.2) [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   %.loc34_12: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc34 [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   return %.loc34_12
// CHECK:STDOUT: }
// CHECK:STDOUT:
