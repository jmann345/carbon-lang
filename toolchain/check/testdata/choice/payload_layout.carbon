// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/uint.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/choice/payload_layout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/choice/payload_layout.carbon

// --- payload_layout.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
// Payload tuples of different sizes: per the F-007k storage contract
// (docs/design/unions.md, "Relationship to choice types"), the payload region
// is sized and aligned by the max-of-fields rule with every payload tuple at
// offset zero: (i64, i32) is 12 bytes with 8-byte alignment, (i32) is 4 bytes
// — the region must be 16 bytes (12 rounded up to alignment 8), not their
// sum.
choice Sized {
  Small(a: i32),
  Large(a: i64, b: i32),
  None
}

fn MakeSmall(n: i32) -> Sized {
  return Sized.Small(n);
}

fn MakeLarge(a: i64, b: i32) -> Sized {
  return Sized.Large(a, b);
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- payload_layout.carbon = $payload_layout
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Sized: type = class_type @Sized [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %a.param_patt.18e: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.3a7: %pattern_type.c0e = wrapper_binding_pattern a, %a.param_patt.18e [concrete]
// CHECK:STDOUT:   %b.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.d94 = wrapper_binding_pattern b, %b.param_patt [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %u2: type = class_type @UInt, @UInt(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.705: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %tuple.type.040: type = tuple_type (%i64, %i32) [concrete]
// CHECK:STDOUT:   %.3a4: type = custom_layout_type {size=16, align=8, .Small@0: %tuple.type.294, .Large@0: %tuple.type.040} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.48a: type = struct_type {.discriminant: %u2, .payload: %.3a4} [concrete]
// CHECK:STDOUT:   %complete_type.ef0: <witness> = complete_type_witness %struct_type.discriminant.payload.48a [concrete]
// CHECK:STDOUT:   %struct_type.discriminant: type = struct_type {.discriminant: %u2} [concrete]
// CHECK:STDOUT:   %_.param_patt.477: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %_.patt.493: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt.477 [concrete]
// CHECK:STDOUT:   %.a72: Core.Form = init_form %Sized [concrete]
// CHECK:STDOUT:   %pattern_type.698: type = pattern_type %Sized [concrete]
// CHECK:STDOUT:   %return.param_patt.590: %pattern_type.698 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.f0c: %pattern_type.698 = return_slot_pattern %return.param_patt.590, %Sized [concrete]
// CHECK:STDOUT:   %Sized.Small.type: type = fn_type @Sized.Small [concrete]
// CHECK:STDOUT:   %Sized.Small: %Sized.Small.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.173: type = facet_type <@ImplicitAs, @ImplicitAs(%u2)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.0b3: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.173 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.0b3) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.824: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u2, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.14a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.824, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.548: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.548 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.950: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.afa: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.fdb: %u2 = int_value 0 [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn.e71: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %_.param_patt.e18: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %_.patt.3a8: %pattern_type.c0e = wrapper_binding_pattern _, %_.param_patt.e18 [concrete]
// CHECK:STDOUT:   %Sized.Large.type: type = fn_type @Sized.Large [concrete]
// CHECK:STDOUT:   %Sized.Large: %Sized.Large.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.d97: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33 [concrete]
// CHECK:STDOUT:   %bound_method.b18: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.cd4: %u2 = int_value 1 [concrete]
// CHECK:STDOUT:   %Copy.facet.46e: %Copy.type = facet_value %i64, (%Copy.impl_witness.705) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.751: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %.85d: type = fn_type_with_self_type %Copy.WithSelf.Op.type.751, %Copy.facet.46e [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.49e: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.7f0: %Int.as.Copy.impl.Op.type.49e = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn.a7e: <specific function> = specific_function %Int.as.Copy.impl.Op.7f0, @Int.as.Copy.impl.Op(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9ae: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33 [concrete]
// CHECK:STDOUT:   %bound_method.7e5: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.830: %u2 = int_value 2 [concrete]
// CHECK:STDOUT:   %struct: %struct_type.discriminant = struct_value (%int_2.830) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.d31: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.97e: %UInt.as.Copy.impl.Op.type.d31 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.655: <witness> = impl_witness imports.%Copy.impl_witness_table.bb0, @UInt.as.Copy.impl(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %Copy.facet.452: %Copy.type = facet_value %u2, (%Copy.impl_witness.655) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.b47: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.452) [concrete]
// CHECK:STDOUT:   %.15f: type = fn_type_with_self_type %Copy.WithSelf.Op.type.b47, %Copy.facet.452 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.406: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.8e1: %UInt.as.Copy.impl.Op.type.406 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.bound: <bound method> = bound_method %int_2.830, %UInt.as.Copy.impl.Op.8e1 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %UInt.as.Copy.impl.Op.8e1, @UInt.as.Copy.impl.Op(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.0e8: <bound method> = bound_method %int_2.830, %UInt.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %uninit: %.3a4 = uninitialized_value [concrete]
// CHECK:STDOUT:   %Sized.val: %Sized = struct_value (%int_2.830, %uninit) [concrete]
// CHECK:STDOUT:   %.b93: ref %Sized = temporary invalid, %Sized.val [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %MakeSmall.type: type = fn_type @MakeSmall [concrete]
// CHECK:STDOUT:   %MakeSmall: %MakeSmall.type = struct_value () [concrete]
// CHECK:STDOUT:   %MakeLarge.type: type = fn_type @MakeLarge [concrete]
// CHECK:STDOUT:   %MakeLarge: %MakeLarge.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/parts/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.6b5: @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op.type (%UInt.as.Copy.impl.Op.type.d31) = import_ref Core//prelude/parts/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op (constants.%UInt.as.Copy.impl.Op.97e)]
// CHECK:STDOUT:   %Copy.impl_witness_table.bb0 = impl_witness_table (%Core.import_ref.6b5), @UInt.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %Sized.Small.decl: %Sized.Small.type = fn_decl @Sized.Small [concrete = constants.%Sized.Small] {
// CHECK:STDOUT:     %_.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%_.param_patt.477]
// CHECK:STDOUT:     %_.patt: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt [concrete = constants.%_.patt.493]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.698 = out_param_pattern [concrete = constants.%return.param_patt.590]
// CHECK:STDOUT:     %return.patt: %pattern_type.698 = return_slot_pattern %return.param_patt, constants.%Sized [concrete = constants.%return.patt.f0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_14.9: Core.Form = init_form constants.%Sized [concrete = constants.%.a72]
// CHECK:STDOUT:     %_.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %_: %i32 = wrapper_binding _, %_.param
// CHECK:STDOUT:     %return.param: ref %Sized = out_param call_param1
// CHECK:STDOUT:     %return: ref %Sized = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Sized.Large.decl: %Sized.Large.type = fn_decl @Sized.Large [concrete = constants.%Sized.Large] {
// CHECK:STDOUT:     %_.param_patt.loc10_14.1: %pattern_type.c0e = value_param_pattern [concrete = constants.%_.param_patt.e18]
// CHECK:STDOUT:     %_.patt.loc10_14.1: %pattern_type.c0e = wrapper_binding_pattern _, %_.param_patt.loc10_14.1 [concrete = constants.%_.patt.3a8]
// CHECK:STDOUT:     %_.param_patt.loc10_14.2: %pattern_type.d94 = value_param_pattern [concrete = constants.%_.param_patt.477]
// CHECK:STDOUT:     %_.patt.loc10_14.2: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt.loc10_14.2 [concrete = constants.%_.patt.493]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.698 = out_param_pattern [concrete = constants.%return.param_patt.590]
// CHECK:STDOUT:     %return.patt: %pattern_type.698 = return_slot_pattern %return.param_patt, constants.%Sized [concrete = constants.%return.patt.f0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_14.8: Core.Form = init_form constants.%Sized [concrete = constants.%.a72]
// CHECK:STDOUT:     %_.param.loc10_14.1: %i64 = value_param call_param0
// CHECK:STDOUT:     %_.loc10_14.1: %i64 = wrapper_binding _, %_.param.loc10_14.1
// CHECK:STDOUT:     %_.param.loc10_14.2: %i32 = value_param call_param1
// CHECK:STDOUT:     %_.loc10_14.2: %i32 = wrapper_binding _, %_.param.loc10_14.2
// CHECK:STDOUT:     %return.param: ref %Sized = out_param call_param2
// CHECK:STDOUT:     %return: ref %Sized = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Sized.decl: type = class_decl @Sized [concrete = constants.%Sized] {} {}
// CHECK:STDOUT:   %MakeSmall.decl: %MakeSmall.type = fn_decl @MakeSmall [concrete = constants.%MakeSmall] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.698 = out_param_pattern [concrete = constants.%return.param_patt.590]
// CHECK:STDOUT:     %return.patt: %pattern_type.698 = return_slot_pattern %return.param_patt, %Sized.ref.loc16 [concrete = constants.%return.patt.f0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Sized.ref.loc16: type = name_ref Sized, file.%Sized.decl [concrete = constants.%Sized]
// CHECK:STDOUT:     %.loc16_25.2: Core.Form = init_form %Sized.ref.loc16 [concrete = constants.%.a72]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %Sized = out_param call_param1
// CHECK:STDOUT:     %return: ref %Sized = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MakeLarge.decl: %MakeLarge.type = fn_decl @MakeLarge [concrete = constants.%MakeLarge] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.c0e = value_param_pattern [concrete = constants.%a.param_patt.18e]
// CHECK:STDOUT:     %a.patt: %pattern_type.c0e = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.3a7]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%b.param_patt]
// CHECK:STDOUT:     %b.patt: %pattern_type.d94 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.698 = out_param_pattern [concrete = constants.%return.param_patt.590]
// CHECK:STDOUT:     %return.patt: %pattern_type.698 = return_slot_pattern %return.param_patt, %Sized.ref.loc20 [concrete = constants.%return.patt.f0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Sized.ref.loc20: type = name_ref Sized, file.%Sized.decl [concrete = constants.%Sized]
// CHECK:STDOUT:     %.loc20_33.2: Core.Form = init_form %Sized.ref.loc20 [concrete = constants.%.a72]
// CHECK:STDOUT:     %a.param: %i64 = value_param call_param0
// CHECK:STDOUT:     %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %a: %i64 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %i32 = value_param call_param1
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %b: %i32 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref %Sized = out_param call_param2
// CHECK:STDOUT:     %return: ref %Sized = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Sized {
// CHECK:STDOUT:   %a.param.loc11: %i32 = value_param call_param0
// CHECK:STDOUT:   %i32.loc11: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %a.loc11: %i32 = wrapper_binding a, %a.param.loc11
// CHECK:STDOUT:   %a.param.loc12: %i64 = value_param call_param0
// CHECK:STDOUT:   %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %a.loc12: %i64 = wrapper_binding a, %a.param.loc12
// CHECK:STDOUT:   %b.param: %i32 = value_param call_param1
// CHECK:STDOUT:   %i32.loc12: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %b: %i32 = wrapper_binding b, %b.param
// CHECK:STDOUT:   %.loc14_1.1: type = custom_layout_type {size=16, align=8, .Small@0: %tuple.type.294, .Large@0: %tuple.type.040} [concrete = constants.%.3a4]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.discriminant.payload.48a [concrete = constants.%complete_type.ef0]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem0.loc14_1.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc14_1.1: <bound method> = bound_method %int_2, %impl.elem0.loc14_1.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9ae]
// CHECK:STDOUT:   %specific_fn.loc14_1.1: <specific function> = specific_function %impl.elem0.loc14_1.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc14_1.2: <bound method> = bound_method %int_2, %specific_fn.loc14_1.1 [concrete = constants.%bound_method.7e5]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc14_1.2(%int_2) [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc14_1.2: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc14_1.3: %u2 = converted %int_2, %.loc14_1.2 [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc14_1.4: %struct_type.discriminant = struct_literal (%.loc14_1.3) [concrete = constants.%struct]
// CHECK:STDOUT:   %impl.elem0.loc14_1.2: %.15f = impl_witness_access constants.%Copy.impl_witness.655, element0 [concrete = constants.%UInt.as.Copy.impl.Op.8e1]
// CHECK:STDOUT:   %bound_method.loc14_1.3: <bound method> = bound_method %.loc14_1.3, %impl.elem0.loc14_1.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound]
// CHECK:STDOUT:   %specific_fn.loc14_1.2: <specific function> = specific_function %impl.elem0.loc14_1.2, @UInt.as.Copy.impl.Op(constants.%int_2.ecc) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc14_1.4: <bound method> = bound_method %.loc14_1.3, %specific_fn.loc14_1.2 [concrete = constants.%bound_method.0e8]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.call: init %u2 = call %bound_method.loc14_1.4(%.loc14_1.3) [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc14_1.5: ref %Sized = temporary_storage
// CHECK:STDOUT:   %.loc14_1.6: ref %u2 = class_element_access %.loc14_1.5, element0
// CHECK:STDOUT:   %.loc14_1.7: init %u2 to %.loc14_1.6 = in_place_init %UInt.as.Copy.impl.Op.call [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc14_1.8: ref %.3a4 = class_element_access %.loc14_1.5, element1
// CHECK:STDOUT:   %uninit: %.3a4 = uninitialized_value [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc14_1.9: init %.3a4 to %.loc14_1.8 = in_place_init %uninit [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc14_1.10: init %Sized to %.loc14_1.5 = class_init (%.loc14_1.7, %.loc14_1.9) [concrete = constants.%Sized.val]
// CHECK:STDOUT:   %.loc14_1.11: init %Sized = converted %.loc14_1.4, %.loc14_1.10 [concrete = constants.%Sized.val]
// CHECK:STDOUT:   %.loc14_1.12: ref %Sized = temporary %.loc14_1.5, %.loc14_1.11 [concrete = constants.%.b93]
// CHECK:STDOUT:   %.loc14_1.13: %Sized = acquire_value %.loc14_1.12 [concrete = constants.%Sized.val]
// CHECK:STDOUT:   %None: %Sized = alias_binding None, %.loc14_1.13 [concrete = constants.%Sized.val]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Sized
// CHECK:STDOUT:   .Small = generated.%Sized.Small.decl
// CHECK:STDOUT:   .Large = generated.%Sized.Large.decl
// CHECK:STDOUT:   .None = %None
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_15.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc11_15.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_15.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc11_15.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_23.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc12_23.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_23.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc12_23.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Sized.Small(%_.param: %i32) -> out %return.param: %Sized {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc10_14.1: ref %u2 = class_element_access %return.param, element0
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc10_14.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc10_14.1: <bound method> = bound_method %int_0, %impl.elem0.loc10_14.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.950]
// CHECK:STDOUT:   %specific_fn.loc10_14.1: <specific function> = specific_function %impl.elem0.loc10_14.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_14.2: <bound method> = bound_method %int_0, %specific_fn.loc10_14.1 [concrete = constants.%bound_method.afa]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc10_14.2(%int_0) [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc10_14.2: init %u2 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc10_14.3: init %u2 to %.loc10_14.1 = in_place_init %.loc10_14.2 [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc10_14.4: ref %.3a4 = class_element_access %return.param, element1
// CHECK:STDOUT:   %.loc10_14.5: ref %tuple.type.294 = class_element_access %.loc10_14.4, element0
// CHECK:STDOUT:   %.loc11_16.1: %tuple.type.294 = tuple_literal (%_.param)
// CHECK:STDOUT:   %impl.elem0.loc10_14.2: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc10_14.3: <bound method> = bound_method %_.param, %impl.elem0.loc10_14.2
// CHECK:STDOUT:   %specific_fn.loc10_14.2: <specific function> = specific_function %impl.elem0.loc10_14.2, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.e71]
// CHECK:STDOUT:   %bound_method.loc10_14.4: <bound method> = bound_method %_.param, %specific_fn.loc10_14.2
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc10_14.4(%_.param)
// CHECK:STDOUT:   %.loc11_16.2: init %tuple.type.294 to %.loc10_14.5 = tuple_init (%Int.as.Copy.impl.Op.call)
// CHECK:STDOUT:   %.loc10_14.6: init %tuple.type.294 = converted %.loc11_16.1, %.loc11_16.2
// CHECK:STDOUT:   %.loc10_14.7: init %tuple.type.294 to %.loc10_14.5 = in_place_init %.loc10_14.6
// CHECK:STDOUT:   %.loc10_14.8: init %Sized to %return.param = class_init (%.loc10_14.3, %.loc10_14.7)
// CHECK:STDOUT:   return %.loc10_14.8 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Sized.Large(%_.param.loc10_14.1: %i64, %_.param.loc10_14.2: %i32) -> out %return.param: %Sized {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc10_14.1: ref %u2 = class_element_access %return.param, element0
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc10_14.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc10_14.1: <bound method> = bound_method %int_1, %impl.elem0.loc10_14.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.d97]
// CHECK:STDOUT:   %specific_fn.loc10_14.1: <specific function> = specific_function %impl.elem0.loc10_14.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_14.2: <bound method> = bound_method %int_1, %specific_fn.loc10_14.1 [concrete = constants.%bound_method.b18]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc10_14.2(%int_1) [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc10_14.2: init %u2 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc10_14.3: init %u2 to %.loc10_14.1 = in_place_init %.loc10_14.2 [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc10_14.4: ref %.3a4 = class_element_access %return.param, element1
// CHECK:STDOUT:   %.loc10_14.5: ref %tuple.type.040 = class_element_access %.loc10_14.4, element1
// CHECK:STDOUT:   %.loc12_24.1: %tuple.type.040 = tuple_literal (%_.param.loc10_14.1, %_.param.loc10_14.2)
// CHECK:STDOUT:   %impl.elem0.loc10_14.2: %.85d = impl_witness_access constants.%Copy.impl_witness.705, element0 [concrete = constants.%Int.as.Copy.impl.Op.7f0]
// CHECK:STDOUT:   %bound_method.loc10_14.3: <bound method> = bound_method %_.param.loc10_14.1, %impl.elem0.loc10_14.2
// CHECK:STDOUT:   %specific_fn.loc10_14.2: <specific function> = specific_function %impl.elem0.loc10_14.2, @Int.as.Copy.impl.Op(constants.%int_64) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.a7e]
// CHECK:STDOUT:   %bound_method.loc10_14.4: <bound method> = bound_method %_.param.loc10_14.1, %specific_fn.loc10_14.2
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc10_14.1: init %i64 = call %bound_method.loc10_14.4(%_.param.loc10_14.1)
// CHECK:STDOUT:   %tuple.elem0: ref %i64 = tuple_access %.loc10_14.5, element0
// CHECK:STDOUT:   %.loc12_24.2: init %i64 to %tuple.elem0 = in_place_init %Int.as.Copy.impl.Op.call.loc10_14.1
// CHECK:STDOUT:   %impl.elem0.loc10_14.3: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc10_14.5: <bound method> = bound_method %_.param.loc10_14.2, %impl.elem0.loc10_14.3
// CHECK:STDOUT:   %specific_fn.loc10_14.3: <specific function> = specific_function %impl.elem0.loc10_14.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.e71]
// CHECK:STDOUT:   %bound_method.loc10_14.6: <bound method> = bound_method %_.param.loc10_14.2, %specific_fn.loc10_14.3
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc10_14.2: init %i32 = call %bound_method.loc10_14.6(%_.param.loc10_14.2)
// CHECK:STDOUT:   %tuple.elem1: ref %i32 = tuple_access %.loc10_14.5, element1
// CHECK:STDOUT:   %.loc12_24.3: init %i32 to %tuple.elem1 = in_place_init %Int.as.Copy.impl.Op.call.loc10_14.2
// CHECK:STDOUT:   %.loc12_24.4: init %tuple.type.040 to %.loc10_14.5 = tuple_init (%.loc12_24.2, %.loc12_24.3)
// CHECK:STDOUT:   %.loc10_14.6: init %tuple.type.040 = converted %.loc12_24.1, %.loc12_24.4
// CHECK:STDOUT:   %.loc10_14.7: init %Sized to %return.param = class_init (%.loc10_14.3, %.loc10_14.6)
// CHECK:STDOUT:   return %.loc10_14.7 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @MakeSmall(%n.param: %i32) -> out %return.param: %Sized {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Sized.ref.loc17: type = name_ref Sized, file.%Sized.decl [concrete = constants.%Sized]
// CHECK:STDOUT:   %Small.ref: %Sized.Small.type = name_ref Small, generated.%Sized.Small.decl [concrete = constants.%Sized.Small]
// CHECK:STDOUT:   %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc16_25.1: ref %Sized = splice_block %return.param {}
// CHECK:STDOUT:   %Sized.Small.call: init %Sized to %.loc16_25.1 = call %Small.ref(%n.ref)
// CHECK:STDOUT:   return %Sized.Small.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @MakeLarge(%a.param: %i64, %b.param: %i32) -> out %return.param: %Sized {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Sized.ref.loc21: type = name_ref Sized, file.%Sized.decl [concrete = constants.%Sized]
// CHECK:STDOUT:   %Large.ref: %Sized.Large.type = name_ref Large, generated.%Sized.Large.decl [concrete = constants.%Sized.Large]
// CHECK:STDOUT:   %a.ref: %i64 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %i32 = name_ref b, %b
// CHECK:STDOUT:   %.loc20_33.1: ref %Sized = splice_block %return.param {}
// CHECK:STDOUT:   %Sized.Large.call: init %Sized to %.loc20_33.1 = call %Large.ref(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Sized.Large.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
