// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/nested_choice_designator.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/nested_choice_designator.carbon

// Designator patterns in a match nested inside another match's arms: the
// designator's scrutinee lookup and the node-stack scrutinee protocol must
// hold across the per-arm pattern context (re-platform plan R-8).

//@dump-sem-ir-begin
choice Color {
  Red,
  Green
}

choice Shape {
  Circle,
  Square
}

fn F(c: Color, s: Shape) -> i32 {
  match (c) {
    case .Red => {
      match (s) {
        case .Circle => { return 1; }
        default => { return 2; }
      }
    }
    default => {
      match (s) {
        case .Square => { return 3; }
        default => { return 4; }
      }
    }
  }
  return 0;
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- nested_choice_designator.carbon = $nested_choice_designator
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Color: type = class_type @Color [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %struct_type.discriminant: type = struct_type {.discriminant: %u1} [concrete]
// CHECK:STDOUT:   %complete_type.bbb: <witness> = complete_type_witness %struct_type.discriminant [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.035: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.5f2(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.973: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.035 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.23c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.1c3, @Core.IntLiteral.as.ImplicitAs.impl.5f2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.8ab: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.23c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c25: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.8ab) [concrete]
// CHECK:STDOUT:   %.1ac: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c25, %ImplicitAs.facet.8ab [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.249: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.5f2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.249 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.82f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.ea6: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.c15: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.ea6 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %struct.d67: %struct_type.discriminant = struct_value (%int_0.97a) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.48b: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.f68: %UInt.as.Copy.impl.Op.type.48b = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.f70: <witness> = impl_witness imports.%Copy.impl_witness_table.c61, @UInt.as.Copy.impl(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Copy.facet.4e9: %Copy.type = facet_value %u1, (%Copy.impl_witness.f70) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.9eb: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.4e9) [concrete]
// CHECK:STDOUT:   %.409: type = fn_type_with_self_type %Copy.WithSelf.Op.type.9eb, %Copy.facet.4e9 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.bd6: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.dd9: %UInt.as.Copy.impl.Op.type.bd6 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.bound.201: <bound method> = bound_method %int_0.97a, %UInt.as.Copy.impl.Op.dd9 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %UInt.as.Copy.impl.Op.dd9, @UInt.as.Copy.impl.Op(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.77e: <bound method> = bound_method %int_0.97a, %UInt.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %Color.val.acb: %Color = struct_value (%int_0.97a) [concrete]
// CHECK:STDOUT:   %.ff4: ref %Color = temporary invalid, %Color.val.acb [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b09: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac [concrete]
// CHECK:STDOUT:   %bound_method.ea0: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.ea6 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %struct.d56: %struct_type.discriminant = struct_value (%int_1.5c2) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.bound.042: <bound method> = bound_method %int_1.5c2, %UInt.as.Copy.impl.Op.dd9 [concrete]
// CHECK:STDOUT:   %bound_method.202: <bound method> = bound_method %int_1.5c2, %UInt.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %Color.val.999: %Color = struct_value (%int_1.5c2) [concrete]
// CHECK:STDOUT:   %.096: ref %Color = temporary invalid, %Color.val.999 [concrete]
// CHECK:STDOUT:   %Shape: type = class_type @Shape [concrete]
// CHECK:STDOUT:   %Shape.val.1a3: %Shape = struct_value (%int_0.97a) [concrete]
// CHECK:STDOUT:   %.f71: ref %Shape = temporary invalid, %Shape.val.1a3 [concrete]
// CHECK:STDOUT:   %Shape.val.c7e: %Shape = struct_value (%int_1.5c2) [concrete]
// CHECK:STDOUT:   %.3f8: ref %Shape = temporary invalid, %Shape.val.c7e [concrete]
// CHECK:STDOUT:   %pattern_type.423: type = pattern_type %Color [concrete]
// CHECK:STDOUT:   %c.param_patt: %pattern_type.423 = value_param_pattern [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.423 = wrapper_binding_pattern c, %c.param_patt [concrete]
// CHECK:STDOUT:   %pattern_type.6e5: type = pattern_type %Shape [concrete]
// CHECK:STDOUT:   %s.param_patt: %pattern_type.6e5 = value_param_pattern [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.6e5 = wrapper_binding_pattern s, %s.param_patt [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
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
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.a0d: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.e1e [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.ddd: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.e1e, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.093: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.ddd [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0f1(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.998: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.485: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.0dc, @Core.IntLiteral.as.ImplicitAs.impl.0f1(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d56: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.485) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.035: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d56) [concrete]
// CHECK:STDOUT:   %.bdd: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.035, %ImplicitAs.facet.d56 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.ce3: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0f1(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.ce3 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.993: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.e95: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.063: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.e95 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.7d2: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b [concrete]
// CHECK:STDOUT:   %bound_method.365: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.e95 [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.0fc: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.e1e [concrete]
// CHECK:STDOUT:   %bound_method.3d7: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.ddd [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.a8f: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b [concrete]
// CHECK:STDOUT:   %bound_method.bd5: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.e95 [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT:   %int_4.0c1: Core.IntLiteral = int_value 4 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.940: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b [concrete]
// CHECK:STDOUT:   %bound_method.7a6: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.e95 [concrete]
// CHECK:STDOUT:   %int_4.6bf: %i32 = int_value 4 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.c34: @Core.IntLiteral.as.ImplicitAs.impl.5f2.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.035) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.5f2.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.973)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.1c3 = impl_witness_table (%Core.import_ref.c34), @Core.IntLiteral.as.ImplicitAs.impl.5f2 [concrete]
// CHECK:STDOUT:   %Core.import_ref.b3c: @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op.type (%UInt.as.Copy.impl.Op.type.48b) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op (constants.%UInt.as.Copy.impl.Op.f68)]
// CHECK:STDOUT:   %Copy.impl_witness_table.c61 = impl_witness_table (%Core.import_ref.b3c), @UInt.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.dcb: @UInt.as.EqWith.impl.9a2.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.8ae) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.9a2.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.b74)]
// CHECK:STDOUT:   %Core.import_ref.fff = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.0bb = impl_witness_table (%Core.import_ref.dcb, %Core.import_ref.fff), @UInt.as.EqWith.impl.9a2 [concrete]
// CHECK:STDOUT:   %Core.import_ref.c31: @Core.IntLiteral.as.ImplicitAs.impl.0f1.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0f1.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.998)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.0dc = impl_witness_table (%Core.import_ref.c31), @Core.IntLiteral.as.ImplicitAs.impl.0f1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Color.decl: type = class_decl @Color [concrete = constants.%Color] {} {}
// CHECK:STDOUT:   %Shape.decl: type = class_decl @Shape [concrete = constants.%Shape] {} {}
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %c.param_patt: %pattern_type.423 = value_param_pattern [concrete = constants.%c.param_patt]
// CHECK:STDOUT:     %c.patt: %pattern_type.423 = wrapper_binding_pattern c, %c.param_patt [concrete = constants.%c.patt]
// CHECK:STDOUT:     %s.param_patt: %pattern_type.6e5 = value_param_pattern [concrete = constants.%s.param_patt]
// CHECK:STDOUT:     %s.patt: %pattern_type.6e5 = wrapper_binding_pattern s, %s.param_patt [concrete = constants.%s.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc28: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %c.param: %Color = value_param call_param0
// CHECK:STDOUT:     %Color.ref: type = name_ref Color, file.%Color.decl [concrete = constants.%Color]
// CHECK:STDOUT:     %c: %Color = wrapper_binding c, %c.param
// CHECK:STDOUT:     %s.param: %Shape = value_param call_param1
// CHECK:STDOUT:     %Shape.ref: type = name_ref Shape, file.%Shape.decl [concrete = constants.%Shape]
// CHECK:STDOUT:     %s: %Shape = wrapper_binding s, %s.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param2
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Color {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.discriminant [concrete = constants.%complete_type.bbb]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc19_6.1: %.1ac = impl_witness_access constants.%ImplicitAs.impl_witness.23c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac]
// CHECK:STDOUT:   %bound_method.loc19_6.1: <bound method> = bound_method %int_0, %impl.elem0.loc19_6.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.82f]
// CHECK:STDOUT:   %specific_fn.loc19_6.1: <specific function> = specific_function %impl.elem0.loc19_6.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.ea6]
// CHECK:STDOUT:   %bound_method.loc19_6.2: <bound method> = bound_method %int_0, %specific_fn.loc19_6.1 [concrete = constants.%bound_method.c15]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19: init %u1 = call %bound_method.loc19_6.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc19_6.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc19_6.2: %u1 = converted %int_0, %.loc19_6.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc19_6.3: %struct_type.discriminant = struct_literal (%.loc19_6.2) [concrete = constants.%struct.d67]
// CHECK:STDOUT:   %impl.elem0.loc19_6.2: %.409 = impl_witness_access constants.%Copy.impl_witness.f70, element0 [concrete = constants.%UInt.as.Copy.impl.Op.dd9]
// CHECK:STDOUT:   %bound_method.loc19_6.3: <bound method> = bound_method %.loc19_6.2, %impl.elem0.loc19_6.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound.201]
// CHECK:STDOUT:   %specific_fn.loc19_6.2: <specific function> = specific_function %impl.elem0.loc19_6.2, @UInt.as.Copy.impl.Op(constants.%int_1.5b8) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc19_6.4: <bound method> = bound_method %.loc19_6.2, %specific_fn.loc19_6.2 [concrete = constants.%bound_method.77e]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.call.loc19: init %u1 = call %bound_method.loc19_6.4(%.loc19_6.2) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc19_6.4: ref %Color = temporary_storage
// CHECK:STDOUT:   %.loc19_6.5: ref %u1 = class_element_access %.loc19_6.4, element0
// CHECK:STDOUT:   %.loc19_6.6: init %u1 to %.loc19_6.5 = in_place_init %UInt.as.Copy.impl.Op.call.loc19 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc19_6.7: init %Color to %.loc19_6.4 = class_init (%.loc19_6.6) [concrete = constants.%Color.val.acb]
// CHECK:STDOUT:   %.loc19_6.8: init %Color = converted %.loc19_6.3, %.loc19_6.7 [concrete = constants.%Color.val.acb]
// CHECK:STDOUT:   %.loc19_6.9: ref %Color = temporary %.loc19_6.4, %.loc19_6.8 [concrete = constants.%.ff4]
// CHECK:STDOUT:   %.loc19_6.10: %Color = acquire_value %.loc19_6.9 [concrete = constants.%Color.val.acb]
// CHECK:STDOUT:   %Red: %Color = alias_binding Red, %.loc19_6.10 [concrete = constants.%Color.val.acb]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc21_1.1: %.1ac = impl_witness_access constants.%ImplicitAs.impl_witness.23c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac]
// CHECK:STDOUT:   %bound_method.loc21_1.1: <bound method> = bound_method %int_1, %impl.elem0.loc21_1.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b09]
// CHECK:STDOUT:   %specific_fn.loc21_1.1: <specific function> = specific_function %impl.elem0.loc21_1.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.ea6]
// CHECK:STDOUT:   %bound_method.loc21_1.2: <bound method> = bound_method %int_1, %specific_fn.loc21_1.1 [concrete = constants.%bound_method.ea0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21: init %u1 = call %bound_method.loc21_1.2(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc21_1.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc21_1.2: %u1 = converted %int_1, %.loc21_1.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc21_1.3: %struct_type.discriminant = struct_literal (%.loc21_1.2) [concrete = constants.%struct.d56]
// CHECK:STDOUT:   %impl.elem0.loc21_1.2: %.409 = impl_witness_access constants.%Copy.impl_witness.f70, element0 [concrete = constants.%UInt.as.Copy.impl.Op.dd9]
// CHECK:STDOUT:   %bound_method.loc21_1.3: <bound method> = bound_method %.loc21_1.2, %impl.elem0.loc21_1.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound.042]
// CHECK:STDOUT:   %specific_fn.loc21_1.2: <specific function> = specific_function %impl.elem0.loc21_1.2, @UInt.as.Copy.impl.Op(constants.%int_1.5b8) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc21_1.4: <bound method> = bound_method %.loc21_1.2, %specific_fn.loc21_1.2 [concrete = constants.%bound_method.202]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.call.loc21: init %u1 = call %bound_method.loc21_1.4(%.loc21_1.2) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc21_1.4: ref %Color = temporary_storage
// CHECK:STDOUT:   %.loc21_1.5: ref %u1 = class_element_access %.loc21_1.4, element0
// CHECK:STDOUT:   %.loc21_1.6: init %u1 to %.loc21_1.5 = in_place_init %UInt.as.Copy.impl.Op.call.loc21 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc21_1.7: init %Color to %.loc21_1.4 = class_init (%.loc21_1.6) [concrete = constants.%Color.val.999]
// CHECK:STDOUT:   %.loc21_1.8: init %Color = converted %.loc21_1.3, %.loc21_1.7 [concrete = constants.%Color.val.999]
// CHECK:STDOUT:   %.loc21_1.9: ref %Color = temporary %.loc21_1.4, %.loc21_1.8 [concrete = constants.%.096]
// CHECK:STDOUT:   %.loc21_1.10: %Color = acquire_value %.loc21_1.9 [concrete = constants.%Color.val.999]
// CHECK:STDOUT:   %Green: %Color = alias_binding Green, %.loc21_1.10 [concrete = constants.%Color.val.999]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Color
// CHECK:STDOUT:   .Red = %Red
// CHECK:STDOUT:   .Green = %Green
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Shape {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.discriminant [concrete = constants.%complete_type.bbb]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc24_9.1: %.1ac = impl_witness_access constants.%ImplicitAs.impl_witness.23c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac]
// CHECK:STDOUT:   %bound_method.loc24_9.1: <bound method> = bound_method %int_0, %impl.elem0.loc24_9.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.82f]
// CHECK:STDOUT:   %specific_fn.loc24_9.1: <specific function> = specific_function %impl.elem0.loc24_9.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.ea6]
// CHECK:STDOUT:   %bound_method.loc24_9.2: <bound method> = bound_method %int_0, %specific_fn.loc24_9.1 [concrete = constants.%bound_method.c15]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24: init %u1 = call %bound_method.loc24_9.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc24_9.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc24_9.2: %u1 = converted %int_0, %.loc24_9.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc24_9.3: %struct_type.discriminant = struct_literal (%.loc24_9.2) [concrete = constants.%struct.d67]
// CHECK:STDOUT:   %impl.elem0.loc24_9.2: %.409 = impl_witness_access constants.%Copy.impl_witness.f70, element0 [concrete = constants.%UInt.as.Copy.impl.Op.dd9]
// CHECK:STDOUT:   %bound_method.loc24_9.3: <bound method> = bound_method %.loc24_9.2, %impl.elem0.loc24_9.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound.201]
// CHECK:STDOUT:   %specific_fn.loc24_9.2: <specific function> = specific_function %impl.elem0.loc24_9.2, @UInt.as.Copy.impl.Op(constants.%int_1.5b8) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc24_9.4: <bound method> = bound_method %.loc24_9.2, %specific_fn.loc24_9.2 [concrete = constants.%bound_method.77e]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.call.loc24: init %u1 = call %bound_method.loc24_9.4(%.loc24_9.2) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc24_9.4: ref %Shape = temporary_storage
// CHECK:STDOUT:   %.loc24_9.5: ref %u1 = class_element_access %.loc24_9.4, element0
// CHECK:STDOUT:   %.loc24_9.6: init %u1 to %.loc24_9.5 = in_place_init %UInt.as.Copy.impl.Op.call.loc24 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc24_9.7: init %Shape to %.loc24_9.4 = class_init (%.loc24_9.6) [concrete = constants.%Shape.val.1a3]
// CHECK:STDOUT:   %.loc24_9.8: init %Shape = converted %.loc24_9.3, %.loc24_9.7 [concrete = constants.%Shape.val.1a3]
// CHECK:STDOUT:   %.loc24_9.9: ref %Shape = temporary %.loc24_9.4, %.loc24_9.8 [concrete = constants.%.f71]
// CHECK:STDOUT:   %.loc24_9.10: %Shape = acquire_value %.loc24_9.9 [concrete = constants.%Shape.val.1a3]
// CHECK:STDOUT:   %Circle: %Shape = alias_binding Circle, %.loc24_9.10 [concrete = constants.%Shape.val.1a3]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc26_1.1: %.1ac = impl_witness_access constants.%ImplicitAs.impl_witness.23c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac]
// CHECK:STDOUT:   %bound_method.loc26_1.1: <bound method> = bound_method %int_1, %impl.elem0.loc26_1.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b09]
// CHECK:STDOUT:   %specific_fn.loc26_1.1: <specific function> = specific_function %impl.elem0.loc26_1.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.ea6]
// CHECK:STDOUT:   %bound_method.loc26_1.2: <bound method> = bound_method %int_1, %specific_fn.loc26_1.1 [concrete = constants.%bound_method.ea0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc26: init %u1 = call %bound_method.loc26_1.2(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc26_1.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc26 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc26_1.2: %u1 = converted %int_1, %.loc26_1.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc26_1.3: %struct_type.discriminant = struct_literal (%.loc26_1.2) [concrete = constants.%struct.d56]
// CHECK:STDOUT:   %impl.elem0.loc26_1.2: %.409 = impl_witness_access constants.%Copy.impl_witness.f70, element0 [concrete = constants.%UInt.as.Copy.impl.Op.dd9]
// CHECK:STDOUT:   %bound_method.loc26_1.3: <bound method> = bound_method %.loc26_1.2, %impl.elem0.loc26_1.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound.042]
// CHECK:STDOUT:   %specific_fn.loc26_1.2: <specific function> = specific_function %impl.elem0.loc26_1.2, @UInt.as.Copy.impl.Op(constants.%int_1.5b8) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc26_1.4: <bound method> = bound_method %.loc26_1.2, %specific_fn.loc26_1.2 [concrete = constants.%bound_method.202]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.call.loc26: init %u1 = call %bound_method.loc26_1.4(%.loc26_1.2) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc26_1.4: ref %Shape = temporary_storage
// CHECK:STDOUT:   %.loc26_1.5: ref %u1 = class_element_access %.loc26_1.4, element0
// CHECK:STDOUT:   %.loc26_1.6: init %u1 to %.loc26_1.5 = in_place_init %UInt.as.Copy.impl.Op.call.loc26 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc26_1.7: init %Shape to %.loc26_1.4 = class_init (%.loc26_1.6) [concrete = constants.%Shape.val.c7e]
// CHECK:STDOUT:   %.loc26_1.8: init %Shape = converted %.loc26_1.3, %.loc26_1.7 [concrete = constants.%Shape.val.c7e]
// CHECK:STDOUT:   %.loc26_1.9: ref %Shape = temporary %.loc26_1.4, %.loc26_1.8 [concrete = constants.%.3f8]
// CHECK:STDOUT:   %.loc26_1.10: %Shape = acquire_value %.loc26_1.9 [concrete = constants.%Shape.val.c7e]
// CHECK:STDOUT:   %Square: %Shape = alias_binding Square, %.loc26_1.10 [concrete = constants.%Shape.val.c7e]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Shape
// CHECK:STDOUT:   .Circle = %Circle
// CHECK:STDOUT:   .Square = %Square
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%c.param: %Color, %s.param: %Shape) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: %Color = name_ref c, %c
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt.loc30: %pattern_type.423 = expr_pattern %Red.ref [concrete] in {
// CHECK:STDOUT:       %Red.ref: %Color = name_ref Red, @Color.%Red [concrete = constants.%Color.val.acb]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Red.ref: %Color = name_ref Red, @Color.%Red [concrete = constants.%Color.val.acb]
// CHECK:STDOUT:   %int_0.loc30: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc30_15.1: %.1ac = impl_witness_access constants.%ImplicitAs.impl_witness.23c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac]
// CHECK:STDOUT:   %bound_method.loc30_15.1: <bound method> = bound_method %int_0.loc30, %impl.elem0.loc30_15.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.82f]
// CHECK:STDOUT:   %specific_fn.loc30_15.1: <specific function> = specific_function %impl.elem0.loc30_15.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.ea6]
// CHECK:STDOUT:   %bound_method.loc30_15.2: <bound method> = bound_method %int_0.loc30, %specific_fn.loc30_15.1 [concrete = constants.%bound_method.c15]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc30: init %u1 = call %bound_method.loc30_15.2(%int_0.loc30) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc30_15.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc30 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc30_15.2: %u1 = converted %int_0.loc30, %.loc30_15.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc30_15.3: ref %u1 = class_element_access %c.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc30_15.2: %.f16 = impl_witness_access constants.%EqWith.impl_witness.eae, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.e1e]
// CHECK:STDOUT:   %bound_method.loc30_15.3: <bound method> = bound_method %.loc30_15.2, %impl.elem0.loc30_15.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.a0d]
// CHECK:STDOUT:   %specific_fn.loc30_15.2: <specific function> = specific_function %impl.elem0.loc30_15.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.ddd]
// CHECK:STDOUT:   %bound_method.loc30_15.4: <bound method> = bound_method %.loc30_15.2, %specific_fn.loc30_15.2 [concrete = constants.%bound_method.093]
// CHECK:STDOUT:   %.loc30_15.4: %u1 = acquire_value %.loc30_15.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc30: init bool = call %bound_method.loc30_15.4(%.loc30_15.2, %.loc30_15.4)
// CHECK:STDOUT:   %.loc30_15.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc30
// CHECK:STDOUT:   %.loc30_15.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc30, %.loc30_15.5
// CHECK:STDOUT:   if %.loc30_15.6 br !match.case.then.loc30 else br !match.case.else.loc30
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc30:
// CHECK:STDOUT:   %s.ref.loc31: %Shape = name_ref s, %s
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt.loc32: %pattern_type.6e5 = expr_pattern %Circle.ref [concrete] in {
// CHECK:STDOUT:       %Circle.ref: %Shape = name_ref Circle, @Shape.%Circle [concrete = constants.%Shape.val.1a3]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Circle.ref: %Shape = name_ref Circle, @Shape.%Circle [concrete = constants.%Shape.val.1a3]
// CHECK:STDOUT:   %int_0.loc32: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc32_22.1: %.1ac = impl_witness_access constants.%ImplicitAs.impl_witness.23c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac]
// CHECK:STDOUT:   %bound_method.loc32_22.1: <bound method> = bound_method %int_0.loc32, %impl.elem0.loc32_22.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.82f]
// CHECK:STDOUT:   %specific_fn.loc32_22.1: <specific function> = specific_function %impl.elem0.loc32_22.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.ea6]
// CHECK:STDOUT:   %bound_method.loc32_22.2: <bound method> = bound_method %int_0.loc32, %specific_fn.loc32_22.1 [concrete = constants.%bound_method.c15]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc32_22: init %u1 = call %bound_method.loc32_22.2(%int_0.loc32) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc32_22.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc32_22 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc32_22.2: %u1 = converted %int_0.loc32, %.loc32_22.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc32_22.3: ref %u1 = class_element_access %s.ref.loc31, element0
// CHECK:STDOUT:   %impl.elem0.loc32_22.2: %.f16 = impl_witness_access constants.%EqWith.impl_witness.eae, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.e1e]
// CHECK:STDOUT:   %bound_method.loc32_22.3: <bound method> = bound_method %.loc32_22.2, %impl.elem0.loc32_22.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.a0d]
// CHECK:STDOUT:   %specific_fn.loc32_22.2: <specific function> = specific_function %impl.elem0.loc32_22.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.ddd]
// CHECK:STDOUT:   %bound_method.loc32_22.4: <bound method> = bound_method %.loc32_22.2, %specific_fn.loc32_22.2 [concrete = constants.%bound_method.093]
// CHECK:STDOUT:   %.loc32_22.4: %u1 = acquire_value %.loc32_22.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc32: init bool = call %bound_method.loc32_22.4(%.loc32_22.2, %.loc32_22.4)
// CHECK:STDOUT:   %.loc32_22.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc32
// CHECK:STDOUT:   %.loc32_22.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc32, %.loc32_22.5
// CHECK:STDOUT:   if %.loc32_22.6 br !match.case.then.loc32 else br !match.case.else.loc32
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc32:
// CHECK:STDOUT:   %int_1.loc32: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc32_35: %.bdd = impl_witness_access constants.%ImplicitAs.impl_witness.485, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b]
// CHECK:STDOUT:   %bound_method.loc32_35.1: <bound method> = bound_method %int_1.loc32, %impl.elem0.loc32_35 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.993]
// CHECK:STDOUT:   %specific_fn.loc32_35: <specific function> = specific_function %impl.elem0.loc32_35, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.e95]
// CHECK:STDOUT:   %bound_method.loc32_35.2: <bound method> = bound_method %int_1.loc32, %specific_fn.loc32_35 [concrete = constants.%bound_method.063]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc32_35: init %i32 = call %bound_method.loc32_35.2(%int_1.loc32) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc32_35: init %i32 = converted %int_1.loc32, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc32_35 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc32_35
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc32:
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem0.loc33: %.bdd = impl_witness_access constants.%ImplicitAs.impl_witness.485, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b]
// CHECK:STDOUT:   %bound_method.loc33_30.1: <bound method> = bound_method %int_2, %impl.elem0.loc33 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.7d2]
// CHECK:STDOUT:   %specific_fn.loc33: <specific function> = specific_function %impl.elem0.loc33, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.e95]
// CHECK:STDOUT:   %bound_method.loc33_30.2: <bound method> = bound_method %int_2, %specific_fn.loc33 [concrete = constants.%bound_method.365]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc33: init %i32 = call %bound_method.loc33_30.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc33: init %i32 = converted %int_2, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc33 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   return %.loc33
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc30:
// CHECK:STDOUT:   %s.ref.loc37: %Shape = name_ref s, %s
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt.loc38: %pattern_type.6e5 = expr_pattern %Square.ref [concrete] in {
// CHECK:STDOUT:       %Square.ref: %Shape = name_ref Square, @Shape.%Square [concrete = constants.%Shape.val.c7e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Square.ref: %Shape = name_ref Square, @Shape.%Square [concrete = constants.%Shape.val.c7e]
// CHECK:STDOUT:   %int_1.loc38: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc38_22.1: %.1ac = impl_witness_access constants.%ImplicitAs.impl_witness.23c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac]
// CHECK:STDOUT:   %bound_method.loc38_22.1: <bound method> = bound_method %int_1.loc38, %impl.elem0.loc38_22.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b09]
// CHECK:STDOUT:   %specific_fn.loc38_22.1: <specific function> = specific_function %impl.elem0.loc38_22.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.ea6]
// CHECK:STDOUT:   %bound_method.loc38_22.2: <bound method> = bound_method %int_1.loc38, %specific_fn.loc38_22.1 [concrete = constants.%bound_method.ea0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc38_22: init %u1 = call %bound_method.loc38_22.2(%int_1.loc38) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc38_22.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc38_22 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc38_22.2: %u1 = converted %int_1.loc38, %.loc38_22.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc38_22.3: ref %u1 = class_element_access %s.ref.loc37, element0
// CHECK:STDOUT:   %impl.elem0.loc38_22.2: %.f16 = impl_witness_access constants.%EqWith.impl_witness.eae, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.e1e]
// CHECK:STDOUT:   %bound_method.loc38_22.3: <bound method> = bound_method %.loc38_22.2, %impl.elem0.loc38_22.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.0fc]
// CHECK:STDOUT:   %specific_fn.loc38_22.2: <specific function> = specific_function %impl.elem0.loc38_22.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.ddd]
// CHECK:STDOUT:   %bound_method.loc38_22.4: <bound method> = bound_method %.loc38_22.2, %specific_fn.loc38_22.2 [concrete = constants.%bound_method.3d7]
// CHECK:STDOUT:   %.loc38_22.4: %u1 = acquire_value %.loc38_22.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc38: init bool = call %bound_method.loc38_22.4(%.loc38_22.2, %.loc38_22.4)
// CHECK:STDOUT:   %.loc38_22.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc38
// CHECK:STDOUT:   %.loc38_22.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc38, %.loc38_22.5
// CHECK:STDOUT:   if %.loc38_22.6 br !match.case.then.loc38 else br !match.case.else.loc38
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc38:
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %impl.elem0.loc38_35: %.bdd = impl_witness_access constants.%ImplicitAs.impl_witness.485, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b]
// CHECK:STDOUT:   %bound_method.loc38_35.1: <bound method> = bound_method %int_3, %impl.elem0.loc38_35 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.a8f]
// CHECK:STDOUT:   %specific_fn.loc38_35: <specific function> = specific_function %impl.elem0.loc38_35, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.e95]
// CHECK:STDOUT:   %bound_method.loc38_35.2: <bound method> = bound_method %int_3, %specific_fn.loc38_35 [concrete = constants.%bound_method.bd5]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc38_35: init %i32 = call %bound_method.loc38_35.2(%int_3) [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc38_35: init %i32 = converted %int_3, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc38_35 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   return %.loc38_35
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc38:
// CHECK:STDOUT:   %int_4: Core.IntLiteral = int_value 4 [concrete = constants.%int_4.0c1]
// CHECK:STDOUT:   %impl.elem0.loc39: %.bdd = impl_witness_access constants.%ImplicitAs.impl_witness.485, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b]
// CHECK:STDOUT:   %bound_method.loc39_30.1: <bound method> = bound_method %int_4, %impl.elem0.loc39 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.940]
// CHECK:STDOUT:   %specific_fn.loc39: <specific function> = specific_function %impl.elem0.loc39, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.e95]
// CHECK:STDOUT:   %bound_method.loc39_30.2: <bound method> = bound_method %int_4, %specific_fn.loc39 [concrete = constants.%bound_method.7a6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc39: init %i32 = call %bound_method.loc39_30.2(%int_4) [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc39: init %i32 = converted %int_4, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc39 [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   return %.loc39
// CHECK:STDOUT: }
// CHECK:STDOUT:
