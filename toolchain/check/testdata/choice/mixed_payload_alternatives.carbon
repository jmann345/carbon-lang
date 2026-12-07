// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/uint.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/choice/mixed_payload_alternatives.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/choice/mixed_payload_alternatives.carbon

// --- mixed_payload_alternatives.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
choice MaybeInt {
  None(),
  Missing,
  Some(x: i64)
}

// A zero-parameter function alternative of a payload-carrying choice: its
// constructor must cover the payload region with an uninitialized value so
// the class_init's element count matches the object representation.
fn MakeNone() -> MaybeInt {
  return MaybeInt.None();
}

// A parenless constant alternative: the conversion covers the payload field.
let missing: MaybeInt = MaybeInt.Missing;

// A payload-carrying alternative.
fn MakeSome(x: i64) -> MaybeInt {
  return MaybeInt.Some(x);
}

let none: MaybeInt = MakeNone();
let some: MaybeInt = MakeSome(42);
//@dump-sem-ir-end

// CHECK:STDOUT: --- mixed_payload_alternatives.carbon = $mixed_payload_alternatives
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %MaybeInt: type = class_type @MaybeInt [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %x.param_patt: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt: %pattern_type.c0e = wrapper_binding_pattern x, %x.param_patt [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %u2: type = class_type @UInt, @UInt(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %tuple.type.27c: type = tuple_type (%i64) [concrete]
// CHECK:STDOUT:   %.baa5: type = custom_layout_type {size=8, align=8, .Some@0: %tuple.type.27c} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.86f: type = struct_type {.discriminant: %u2, .payload: %.baa5} [concrete]
// CHECK:STDOUT:   %complete_type.e4b: <witness> = complete_type_witness %struct_type.discriminant.payload.86f [concrete]
// CHECK:STDOUT:   %struct_type.discriminant: type = struct_type {.discriminant: %u2} [concrete]
// CHECK:STDOUT:   %.159: Core.Form = init_form %MaybeInt [concrete]
// CHECK:STDOUT:   %pattern_type.e20: type = pattern_type %MaybeInt [concrete]
// CHECK:STDOUT:   %return.param_patt.728: %pattern_type.e20 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.af0: %pattern_type.e20 = return_slot_pattern %return.param_patt.728, %MaybeInt [concrete]
// CHECK:STDOUT:   %MaybeInt.None.type: type = fn_type @MaybeInt.None [concrete]
// CHECK:STDOUT:   %MaybeInt.None: %MaybeInt.None.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.666: type = facet_type <@ImplicitAs, @ImplicitAs(%u2)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.28a: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.854: %ImplicitAs.type.666 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.28a) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.e12: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u2, %ImplicitAs.facet.854) [concrete]
// CHECK:STDOUT:   %.935: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.e12, %ImplicitAs.facet.854 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.303: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.303 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.0c6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcc [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c52: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcc, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.0f4: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c52 [concrete]
// CHECK:STDOUT:   %int_0.fdb: %u2 = int_value 0 [concrete]
// CHECK:STDOUT:   %uninit: %.baa5 = uninitialized_value [concrete]
// CHECK:STDOUT:   %MaybeInt.val.d84: %MaybeInt = struct_value (%int_0.fdb, %uninit) [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.758: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcc [concrete]
// CHECK:STDOUT:   %bound_method.e14: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c52 [concrete]
// CHECK:STDOUT:   %int_1.cd4: %u2 = int_value 1 [concrete]
// CHECK:STDOUT:   %struct: %struct_type.discriminant = struct_value (%int_1.cd4) [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.97a: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.2a0: %UInt.as.Copy.impl.Op.type.97a = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.81e: <witness> = impl_witness imports.%Copy.impl_witness_table.238, @UInt.as.Copy.impl(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %Copy.facet.340: %Copy.type = facet_value %u2, (%Copy.impl_witness.81e) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7a4: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.340) [concrete]
// CHECK:STDOUT:   %.7ec: type = fn_type_with_self_type %Copy.WithSelf.Op.type.7a4, %Copy.facet.340 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.141: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.c78: %UInt.as.Copy.impl.Op.type.141 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.bound: <bound method> = bound_method %int_1.cd4, %UInt.as.Copy.impl.Op.c78 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %UInt.as.Copy.impl.Op.c78, @UInt.as.Copy.impl.Op(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.bff: <bound method> = bound_method %int_1.cd4, %UInt.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %MaybeInt.val.fa7: %MaybeInt = struct_value (%int_1.cd4, %uninit) [concrete]
// CHECK:STDOUT:   %.17c: ref %MaybeInt = temporary invalid, %MaybeInt.val.fa7 [concrete]
// CHECK:STDOUT:   %_.param_patt: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %_.patt: %pattern_type.c0e = wrapper_binding_pattern _, %_.param_patt [concrete]
// CHECK:STDOUT:   %MaybeInt.Some.type: type = fn_type @MaybeInt.Some [concrete]
// CHECK:STDOUT:   %MaybeInt.Some: %MaybeInt.Some.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5fc: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcc [concrete]
// CHECK:STDOUT:   %bound_method.89e: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c52 [concrete]
// CHECK:STDOUT:   %int_2.830: %u2 = int_value 2 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.ecc: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.facet.85f: %Copy.type = facet_value %i64, (%Copy.impl_witness.ecc) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.bb9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %.828: type = fn_type_with_self_type %Copy.WithSelf.Op.type.bb9, %Copy.facet.85f [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.92c: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.f9d: %Int.as.Copy.impl.Op.type.92c = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.f9d, @Int.as.Copy.impl.Op(%int_64) [concrete]
// CHECK:STDOUT:   %MakeNone.type: type = fn_type @MakeNone [concrete]
// CHECK:STDOUT:   %MakeNone: %MakeNone.type = struct_value () [concrete]
// CHECK:STDOUT:   %missing.patt: %pattern_type.e20 = value_binding_pattern missing [concrete]
// CHECK:STDOUT:   %MakeSome.type: type = fn_type @MakeSome [concrete]
// CHECK:STDOUT:   %MakeSome: %MakeSome.type = struct_value () [concrete]
// CHECK:STDOUT:   %none.patt: %pattern_type.e20 = value_binding_pattern none [concrete]
// CHECK:STDOUT:   %some.patt: %pattern_type.e20 = value_binding_pattern some [concrete]
// CHECK:STDOUT:   %int_42.20e: Core.IntLiteral = int_value 42 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.e56: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.b1b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.246: %ImplicitAs.type.e56 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.b1b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.4cd: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.246) [concrete]
// CHECK:STDOUT:   %.7ee: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.4cd, %ImplicitAs.facet.246 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.8f5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.8f5 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.55c: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.099: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method.aa9: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.099 [concrete]
// CHECK:STDOUT:   %int_42.2ac: %i64 = int_value 42 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/parts/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.079: @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op.type (%UInt.as.Copy.impl.Op.type.97a) = import_ref Core//prelude/parts/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op (constants.%UInt.as.Copy.impl.Op.2a0)]
// CHECK:STDOUT:   %Copy.impl_witness_table.238 = impl_witness_table (%Core.import_ref.079), @UInt.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %MaybeInt.None.decl: %MaybeInt.None.type = fn_decl @MaybeInt.None [concrete = constants.%MaybeInt.None] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.e20 = out_param_pattern [concrete = constants.%return.param_patt.728]
// CHECK:STDOUT:     %return.patt: %pattern_type.e20 = return_slot_pattern %return.param_patt, constants.%MaybeInt [concrete = constants.%return.patt.af0]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc4_17.7: Core.Form = init_form constants.%MaybeInt [concrete = constants.%.159]
// CHECK:STDOUT:     %return.param: ref %MaybeInt = out_param call_param0
// CHECK:STDOUT:     %return: ref %MaybeInt = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MaybeInt.Some.decl: %MaybeInt.Some.type = fn_decl @MaybeInt.Some [concrete = constants.%MaybeInt.Some] {
// CHECK:STDOUT:     %_.param_patt: %pattern_type.c0e = value_param_pattern [concrete = constants.%_.param_patt]
// CHECK:STDOUT:     %_.patt: %pattern_type.c0e = wrapper_binding_pattern _, %_.param_patt [concrete = constants.%_.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.e20 = out_param_pattern [concrete = constants.%return.param_patt.728]
// CHECK:STDOUT:     %return.patt: %pattern_type.e20 = return_slot_pattern %return.param_patt, constants.%MaybeInt [concrete = constants.%return.patt.af0]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc4_17.9: Core.Form = init_form constants.%MaybeInt [concrete = constants.%.159]
// CHECK:STDOUT:     %_.param: %i64 = value_param call_param0
// CHECK:STDOUT:     %_: %i64 = wrapper_binding _, %_.param
// CHECK:STDOUT:     %return.param: ref %MaybeInt = out_param call_param1
// CHECK:STDOUT:     %return: ref %MaybeInt = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %MaybeInt.decl: type = class_decl @MaybeInt [concrete = constants.%MaybeInt] {} {}
// CHECK:STDOUT:   %MakeNone.decl: %MakeNone.type = fn_decl @MakeNone [concrete = constants.%MakeNone] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.e20 = out_param_pattern [concrete = constants.%return.param_patt.728]
// CHECK:STDOUT:     %return.patt: %pattern_type.e20 = return_slot_pattern %return.param_patt, %MaybeInt.ref.loc13 [concrete = constants.%return.patt.af0]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %MaybeInt.ref.loc13: type = name_ref MaybeInt, file.%MaybeInt.decl [concrete = constants.%MaybeInt]
// CHECK:STDOUT:     %.loc13_18.2: Core.Form = init_form %MaybeInt.ref.loc13 [concrete = constants.%.159]
// CHECK:STDOUT:     %return.param: ref %MaybeInt = out_param call_param0
// CHECK:STDOUT:     %return: ref %MaybeInt = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MaybeInt.ref.loc18: type = name_ref MaybeInt, %MaybeInt.decl [concrete = constants.%MaybeInt]
// CHECK:STDOUT:   %missing: %MaybeInt = wrapper_binding missing, @__global_init.%Missing.ref
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %missing.patt: %pattern_type.e20 = value_binding_pattern missing [concrete = constants.%missing.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MakeSome.decl: %MakeSome.type = fn_decl @MakeSome [concrete = constants.%MakeSome] {
// CHECK:STDOUT:     %x.param_patt: %pattern_type.c0e = value_param_pattern [concrete = constants.%x.param_patt]
// CHECK:STDOUT:     %x.patt: %pattern_type.c0e = wrapper_binding_pattern x, %x.param_patt [concrete = constants.%x.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.e20 = out_param_pattern [concrete = constants.%return.param_patt.728]
// CHECK:STDOUT:     %return.patt: %pattern_type.e20 = return_slot_pattern %return.param_patt, %MaybeInt.ref.loc21 [concrete = constants.%return.patt.af0]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %MaybeInt.ref.loc21: type = name_ref MaybeInt, file.%MaybeInt.decl [concrete = constants.%MaybeInt]
// CHECK:STDOUT:     %.loc21_24.2: Core.Form = init_form %MaybeInt.ref.loc21 [concrete = constants.%.159]
// CHECK:STDOUT:     %x.param: %i64 = value_param call_param0
// CHECK:STDOUT:     %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %x: %i64 = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref %MaybeInt = out_param call_param1
// CHECK:STDOUT:     %return: ref %MaybeInt = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MaybeInt.ref.loc25: type = name_ref MaybeInt, %MaybeInt.decl [concrete = constants.%MaybeInt]
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %none.patt: %pattern_type.e20 = value_binding_pattern none [concrete = constants.%none.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MaybeInt.ref.loc26: type = name_ref MaybeInt, %MaybeInt.decl [concrete = constants.%MaybeInt]
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %some.patt: %pattern_type.e20 = value_binding_pattern some [concrete = constants.%some.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @MaybeInt {
// CHECK:STDOUT:   %x.param: %i64 = value_param call_param0
// CHECK:STDOUT:   %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %x: %i64 = wrapper_binding x, %x.param
// CHECK:STDOUT:   %.loc8: type = custom_layout_type {size=8, align=8, .Some@0: %tuple.type.27c} [concrete = constants.%.baa5]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.discriminant.payload.86f [concrete = constants.%complete_type.e4b]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc6_10.1: %.935 = impl_witness_access constants.%ImplicitAs.impl_witness.28a, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.dcc]
// CHECK:STDOUT:   %bound_method.loc6_10.1: <bound method> = bound_method %int_1, %impl.elem0.loc6_10.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.758]
// CHECK:STDOUT:   %specific_fn.loc6_10.1: <specific function> = specific_function %impl.elem0.loc6_10.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c52]
// CHECK:STDOUT:   %bound_method.loc6_10.2: <bound method> = bound_method %int_1, %specific_fn.loc6_10.1 [concrete = constants.%bound_method.e14]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc6_10.2(%int_1) [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc6_10.1: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc6_10.2: %u2 = converted %int_1, %.loc6_10.1 [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc6_10.3: %struct_type.discriminant = struct_literal (%.loc6_10.2) [concrete = constants.%struct]
// CHECK:STDOUT:   %impl.elem0.loc6_10.2: %.7ec = impl_witness_access constants.%Copy.impl_witness.81e, element0 [concrete = constants.%UInt.as.Copy.impl.Op.c78]
// CHECK:STDOUT:   %bound_method.loc6_10.3: <bound method> = bound_method %.loc6_10.2, %impl.elem0.loc6_10.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound]
// CHECK:STDOUT:   %specific_fn.loc6_10.2: <specific function> = specific_function %impl.elem0.loc6_10.2, @UInt.as.Copy.impl.Op(constants.%int_2.ecc) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_10.4: <bound method> = bound_method %.loc6_10.2, %specific_fn.loc6_10.2 [concrete = constants.%bound_method.bff]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.call: init %u2 = call %bound_method.loc6_10.4(%.loc6_10.2) [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc6_10.4: ref %MaybeInt = temporary_storage
// CHECK:STDOUT:   %.loc6_10.5: ref %u2 = class_element_access %.loc6_10.4, element0
// CHECK:STDOUT:   %.loc6_10.6: init %u2 to %.loc6_10.5 = in_place_init %UInt.as.Copy.impl.Op.call [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc6_10.7: ref %.baa5 = class_element_access %.loc6_10.4, element1
// CHECK:STDOUT:   %uninit: %.baa5 = uninitialized_value [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc6_10.8: init %.baa5 to %.loc6_10.7 = in_place_init %uninit [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc6_10.9: init %MaybeInt to %.loc6_10.4 = class_init (%.loc6_10.6, %.loc6_10.8) [concrete = constants.%MaybeInt.val.fa7]
// CHECK:STDOUT:   %.loc6_10.10: init %MaybeInt = converted %.loc6_10.3, %.loc6_10.9 [concrete = constants.%MaybeInt.val.fa7]
// CHECK:STDOUT:   %.loc6_10.11: ref %MaybeInt = temporary %.loc6_10.4, %.loc6_10.10 [concrete = constants.%.17c]
// CHECK:STDOUT:   %.loc6_10.12: %MaybeInt = acquire_value %.loc6_10.11 [concrete = constants.%MaybeInt.val.fa7]
// CHECK:STDOUT:   %Missing: %MaybeInt = alias_binding Missing, %.loc6_10.12 [concrete = constants.%MaybeInt.val.fa7]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%MaybeInt
// CHECK:STDOUT:   .None = generated.%MaybeInt.None.decl
// CHECK:STDOUT:   .Missing = %Missing
// CHECK:STDOUT:   .Some = generated.%MaybeInt.Some.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @MaybeInt.None() -> out %return.param: %MaybeInt {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc4_17.1: ref %u2 = class_element_access %return.param, element0
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0: %.935 = impl_witness_access constants.%ImplicitAs.impl_witness.28a, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.dcc]
// CHECK:STDOUT:   %bound_method.loc4_17.1: <bound method> = bound_method %int_0, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.0c6]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c52]
// CHECK:STDOUT:   %bound_method.loc4_17.2: <bound method> = bound_method %int_0, %specific_fn [concrete = constants.%bound_method.0f4]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc4_17.2(%int_0) [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc4_17.2: init %u2 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc4_17.3: init %u2 to %.loc4_17.1 = in_place_init %.loc4_17.2 [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc4_17.4: ref %.baa5 = class_element_access %return.param, element1
// CHECK:STDOUT:   %uninit: %.baa5 = uninitialized_value [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc4_17.5: init %.baa5 to %.loc4_17.4 = in_place_init %uninit [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc4_17.6: init %MaybeInt to %return.param = class_init (%.loc4_17.3, %.loc4_17.5) [concrete = constants.%MaybeInt.val.d84]
// CHECK:STDOUT:   return %.loc4_17.6 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @MaybeInt.Some(%_.param: %i64) -> out %return.param: %MaybeInt {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc4_17.1: ref %u2 = class_element_access %return.param, element0
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem0.loc4_17.1: %.935 = impl_witness_access constants.%ImplicitAs.impl_witness.28a, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.dcc]
// CHECK:STDOUT:   %bound_method.loc4_17.1: <bound method> = bound_method %int_2, %impl.elem0.loc4_17.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5fc]
// CHECK:STDOUT:   %specific_fn.loc4_17.1: <specific function> = specific_function %impl.elem0.loc4_17.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c52]
// CHECK:STDOUT:   %bound_method.loc4_17.2: <bound method> = bound_method %int_2, %specific_fn.loc4_17.1 [concrete = constants.%bound_method.89e]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc4_17.2(%int_2) [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc4_17.2: init %u2 = converted %int_2, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc4_17.3: init %u2 to %.loc4_17.1 = in_place_init %.loc4_17.2 [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc4_17.4: ref %.baa5 = class_element_access %return.param, element1
// CHECK:STDOUT:   %.loc4_17.5: ref %tuple.type.27c = class_element_access %.loc4_17.4, element0
// CHECK:STDOUT:   %.loc8_1.1: %tuple.type.27c = tuple_literal (%_.param)
// CHECK:STDOUT:   %impl.elem0.loc4_17.2: %.828 = impl_witness_access constants.%Copy.impl_witness.ecc, element0 [concrete = constants.%Int.as.Copy.impl.Op.f9d]
// CHECK:STDOUT:   %bound_method.loc4_17.3: <bound method> = bound_method %_.param, %impl.elem0.loc4_17.2
// CHECK:STDOUT:   %specific_fn.loc4_17.2: <specific function> = specific_function %impl.elem0.loc4_17.2, @Int.as.Copy.impl.Op(constants.%int_64) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc4_17.4: <bound method> = bound_method %_.param, %specific_fn.loc4_17.2
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i64 = call %bound_method.loc4_17.4(%_.param)
// CHECK:STDOUT:   %.loc8_1.2: init %tuple.type.27c to %.loc4_17.5 = tuple_init (%Int.as.Copy.impl.Op.call)
// CHECK:STDOUT:   %.loc4_17.6: init %tuple.type.27c = converted %.loc8_1.1, %.loc8_1.2
// CHECK:STDOUT:   %.loc4_17.7: init %tuple.type.27c to %.loc4_17.5 = in_place_init %.loc4_17.6
// CHECK:STDOUT:   %.loc4_17.8: init %MaybeInt to %return.param = class_init (%.loc4_17.3, %.loc4_17.7)
// CHECK:STDOUT:   return %.loc4_17.8 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @MakeNone() -> out %return.param: %MaybeInt {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %MaybeInt.ref.loc14: type = name_ref MaybeInt, file.%MaybeInt.decl [concrete = constants.%MaybeInt]
// CHECK:STDOUT:   %None.ref: %MaybeInt.None.type = name_ref None, generated.%MaybeInt.None.decl [concrete = constants.%MaybeInt.None]
// CHECK:STDOUT:   %.loc13_18.1: ref %MaybeInt = splice_block %return.param {}
// CHECK:STDOUT:   %MaybeInt.None.call: init %MaybeInt to %.loc13_18.1 = call %None.ref()
// CHECK:STDOUT:   return %MaybeInt.None.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @MakeSome(%x.param: %i64) -> out %return.param: %MaybeInt {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %MaybeInt.ref.loc22: type = name_ref MaybeInt, file.%MaybeInt.decl [concrete = constants.%MaybeInt]
// CHECK:STDOUT:   %Some.ref: %MaybeInt.Some.type = name_ref Some, generated.%MaybeInt.Some.decl [concrete = constants.%MaybeInt.Some]
// CHECK:STDOUT:   %x.ref: %i64 = name_ref x, %x
// CHECK:STDOUT:   %.loc21_24.1: ref %MaybeInt = splice_block %return.param {}
// CHECK:STDOUT:   %MaybeInt.Some.call: init %MaybeInt to %.loc21_24.1 = call %Some.ref(%x.ref)
// CHECK:STDOUT:   return %MaybeInt.Some.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @__global_init() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %MaybeInt.ref: type = name_ref MaybeInt, file.%MaybeInt.decl [concrete = constants.%MaybeInt]
// CHECK:STDOUT:   %Missing.ref: %MaybeInt = name_ref Missing, @MaybeInt.%Missing [concrete = constants.%MaybeInt.val.fa7]
// CHECK:STDOUT:   %MakeNone.ref: %MakeNone.type = name_ref MakeNone, file.%MakeNone.decl [concrete = constants.%MakeNone]
// CHECK:STDOUT:   %.loc25_31.1: ref %MaybeInt = temporary_storage
// CHECK:STDOUT:   %MakeNone.call: init %MaybeInt to %.loc25_31.1 = call %MakeNone.ref()
// CHECK:STDOUT:   %.loc25_31.2: ref %MaybeInt = temporary %.loc25_31.1, %MakeNone.call
// CHECK:STDOUT:   %.loc25_31.3: %MaybeInt = acquire_value %.loc25_31.2
// CHECK:STDOUT:   %none: %MaybeInt = wrapper_binding none, %.loc25_31.3
// CHECK:STDOUT:   %MakeSome.ref: %MakeSome.type = name_ref MakeSome, file.%MakeSome.decl [concrete = constants.%MakeSome]
// CHECK:STDOUT:   %int_42: Core.IntLiteral = int_value 42 [concrete = constants.%int_42.20e]
// CHECK:STDOUT:   %.loc26_33.1: ref %MaybeInt = temporary_storage
// CHECK:STDOUT:   %impl.elem0: %.7ee = impl_witness_access constants.%ImplicitAs.impl_witness.b1b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd]
// CHECK:STDOUT:   %bound_method.loc26_31.1: <bound method> = bound_method %int_42, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.55c]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.099]
// CHECK:STDOUT:   %bound_method.loc26_31.2: <bound method> = bound_method %int_42, %specific_fn [concrete = constants.%bound_method.aa9]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i64 = call %bound_method.loc26_31.2(%int_42) [concrete = constants.%int_42.2ac]
// CHECK:STDOUT:   %.loc26_31.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_42.2ac]
// CHECK:STDOUT:   %.loc26_31.2: %i64 = converted %int_42, %.loc26_31.1 [concrete = constants.%int_42.2ac]
// CHECK:STDOUT:   %MakeSome.call: init %MaybeInt to %.loc26_33.1 = call %MakeSome.ref(%.loc26_31.2)
// CHECK:STDOUT:   %.loc26_33.2: ref %MaybeInt = temporary %.loc26_33.1, %MakeSome.call
// CHECK:STDOUT:   %.loc26_33.3: %MaybeInt = acquire_value %.loc26_33.2
// CHECK:STDOUT:   %some: %MaybeInt = wrapper_binding some, %.loc26_33.3
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
