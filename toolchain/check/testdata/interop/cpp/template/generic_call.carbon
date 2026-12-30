// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
// EXTRA-ARGS: --clang-arg=--std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/template/generic_call.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/template/generic_call.carbon

// --- header.h

struct X {};

template<typename T> struct S {};

// --- generic_call.carbon

library "[[@TEST_NAME]]";

import Cpp library "header.h";

//@dump-sem-ir-begin
fn F[T: type](unused x: T) {
  var unused v: Cpp.S(T);
}
//@dump-sem-ir-end

fn G() {
  F({} as Cpp.X);
}

// CHECK:STDOUT: --- generic_call.carbon = $generic_call
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.e68: type = pattern_type %T.d9f [symbolic]
// CHECK:STDOUT:   %x.param_patt.488: %pattern_type.e68 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.c5e: %pattern_type.e68 = wrapper_binding_pattern x, %x.param_patt.488 [symbolic]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.4b7: <witness> = require_complete_type %T.d9f [symbolic]
// CHECK:STDOUT:   %S.type: type = cpp_type_template_type S [concrete]
// CHECK:STDOUT:   %S.template: %S.type = struct_value () [concrete]
// CHECK:STDOUT:   %.a3c: type = template_inst %T.d9f [template]
// CHECK:STDOUT:   %.45d: type = type_of_inst @F.%.loc8_24.6 [template]
// CHECK:STDOUT:   %.abe: %.45d = splice_inst @F.%.loc8_24.6 [template]
// CHECK:STDOUT:   %.942b: type = splice_inst @F.%.loc8_24.9 [template]
// CHECK:STDOUT:   %require_complete.a9b: <witness> = require_complete_type %.942b [template]
// CHECK:STDOUT:   %pattern_type.23a: type = pattern_type %.942b [template]
// CHECK:STDOUT:   %v.patt.c38: %pattern_type.23a = ref_binding_pattern v [template]
// CHECK:STDOUT:   %v.var_patt.1f7: %pattern_type.23a = var_pattern %v.patt.c38 [template]
// CHECK:STDOUT:   %DefaultOrUnformed.type: type = facet_type <@DefaultOrUnformed> [concrete]
// CHECK:STDOUT:   %Self.7b8: %DefaultOrUnformed.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOrUnformed.WithSelf.Op.type.e0c: type = fn_type @DefaultOrUnformed.WithSelf.Op, @DefaultOrUnformed.WithSelf(%Self.7b8) [symbolic]
// CHECK:STDOUT:   %DefaultOrUnformed.WithSelf.Op.dc3: %DefaultOrUnformed.WithSelf.Op.type.e0c = struct_value () [symbolic]
// CHECK:STDOUT:   %DefaultOrUnformed.lookup_impl_witness: <witness> = lookup_impl_witness %.942b, @DefaultOrUnformed [template]
// CHECK:STDOUT:   %DefaultOrUnformed.facet.34c: %DefaultOrUnformed.type = facet_value %.942b, (%DefaultOrUnformed.lookup_impl_witness) [template]
// CHECK:STDOUT:   %.77d: type = type_of_inst @F.%Op [template]
// CHECK:STDOUT:   %.984: %.77d = splice_inst @F.%Op [template]
// CHECK:STDOUT:   %.b48: type = type_of_inst @F.%.loc8_25.8 [template]
// CHECK:STDOUT:   %.e18: %.b48 = splice_inst @F.%.loc8_25.8 [template]
// CHECK:STDOUT:   %.ecf: %.942b = splice_inst @F.%.loc8_3.5 [template]
// CHECK:STDOUT:   %.44c: %empty_tuple.type = splice_inst @F.%.loc8_3.7 [template]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %.ca8: type = type_of_inst @F.%.loc8_3.9 [template]
// CHECK:STDOUT:   %.942a: %.ca8 = splice_inst @F.%.loc8_3.9 [template]
// CHECK:STDOUT:   %.be5: %empty_tuple.type = splice_inst @F.%.loc8_24.11 [template]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT:   %.26519c.1: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d4708f.1: <witness> = complete_type_witness %.26519c.1 [concrete]
// CHECK:STDOUT:   %pattern_type.fa7: type = pattern_type %X [concrete]
// CHECK:STDOUT:   %x.param_patt.468: %pattern_type.fa7 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.af8: %pattern_type.fa7 = wrapper_binding_pattern x, %x.param_patt.468 [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %S: type = class_type @S [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.788: type = splice_block imports.%S.decl [concrete = %S] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.895: type = splice_block %S [concrete = %S] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.26519c.2: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d4708f.2: <witness> = complete_type_witness %.26519c.2 [concrete]
// CHECK:STDOUT:   %pattern_type.981: type = pattern_type %S [concrete]
// CHECK:STDOUT:   %v.patt.5fa: %pattern_type.981 = ref_binding_pattern v [concrete]
// CHECK:STDOUT:   %v.var_patt.e69: %pattern_type.981 = var_pattern %v.patt.5fa [concrete]
// CHECK:STDOUT:   %Default.type: type = facet_type <@Default> [concrete]
// CHECK:STDOUT:   %T.c09: %Default.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DefaultOrUnformed.impl.Op.type.73a: type = fn_type @T.as_type.as.DefaultOrUnformed.impl.Op, @T.as_type.as.DefaultOrUnformed.impl(%T.c09) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DefaultOrUnformed.impl.Op.4d8: %T.as_type.as.DefaultOrUnformed.impl.Op.type.73a = struct_value () [symbolic]
// CHECK:STDOUT:   %S.Op.type: type = fn_type @S.Op [concrete]
// CHECK:STDOUT:   %S.Op: %S.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.007: <witness> = custom_witness (%S.Op), @Default [concrete]
// CHECK:STDOUT:   %Default.facet.65a: %Default.type = facet_value %S, (%custom_witness.007) [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.impl_witness.cb9: <witness> = impl_witness imports.%DefaultOrUnformed.impl_witness_table.1ae, @T.as_type.as.DefaultOrUnformed.impl(%Default.facet.65a) [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.facet.16d: %DefaultOrUnformed.type = facet_value %S, (%DefaultOrUnformed.impl_witness.cb9) [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.WithSelf.Op.type.29c: type = fn_type @DefaultOrUnformed.WithSelf.Op, @DefaultOrUnformed.WithSelf(%DefaultOrUnformed.facet.16d) [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.assoc_type: type = assoc_entity_type @DefaultOrUnformed [concrete]
// CHECK:STDOUT:   %assoc0.7e3: %DefaultOrUnformed.assoc_type = assoc_entity element0, imports.%Core.Op.c0d [concrete]
// CHECK:STDOUT:   %.d12: type = fn_type_with_self_type %DefaultOrUnformed.WithSelf.Op.type.29c, %DefaultOrUnformed.facet.16d [concrete]
// CHECK:STDOUT:   %T.as_type.as.DefaultOrUnformed.impl.Op.type.99c: type = fn_type @T.as_type.as.DefaultOrUnformed.impl.Op, @T.as_type.as.DefaultOrUnformed.impl(%Default.facet.65a) [concrete]
// CHECK:STDOUT:   %T.as_type.as.DefaultOrUnformed.impl.Op.721: %T.as_type.as.DefaultOrUnformed.impl.Op.type.99c = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.4f7: %.d12 = splice_block %impl.elem0.e95 [concrete = %T.as_type.as.DefaultOrUnformed.impl.Op.721] {
// CHECK:STDOUT:       %as_type: type = facet_access_type %DefaultOrUnformed.facet.16d [concrete = %S]
// CHECK:STDOUT:       %.f2d: type = converted %DefaultOrUnformed.facet.16d, %as_type [concrete = %S]
// CHECK:STDOUT:       %Op.ref: %DefaultOrUnformed.assoc_type = name_ref Op, imports.%Core.import_ref.c4b [concrete = %assoc0.7e3]
// CHECK:STDOUT:       %impl.elem0.e95: %.d12 = impl_witness_access %DefaultOrUnformed.impl_witness.cb9, element0 [concrete = %T.as_type.as.DefaultOrUnformed.impl.Op.721]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.e0d: init %S = splice_block %T.as_type.as.DefaultOrUnformed.impl.Op.call {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %.4a29b0.2: ref %S = specific_inst @F.%v.var, @F(%X)
// CHECK:STDOUT:       %T.as_type.as.DefaultOrUnformed.impl.Op.call: init %S to %.4a29b0.2 = call %T.as_type.as.DefaultOrUnformed.impl.Op.specific_fn.ea3eec.2()
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.96b: init %S = splice_block %.e0d {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %S.cpp_destructor.type: type = fn_type @S.cpp_destructor [concrete]
// CHECK:STDOUT:   %S.cpp_destructor: %S.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.27c: <witness> = custom_witness (%S.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.0b3: %SubobjectDestroy.type = facet_value %S, (%custom_witness.27c) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.456: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.0b3) [concrete]
// CHECK:STDOUT:   %Destroy.facet.0e67e6.1: %Destroy.type = facet_value %S, (%DestroyImpl.impl_witness.456, %custom_witness.27c) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f06: init %empty_tuple.type = splice_block %SelfDestruct.call {
// CHECK:STDOUT:       %.4a29b0.1: ref %S = specific_inst @F.%v.var, @F(%X)
// CHECK:STDOUT:       %Destroy.facet.0e67e6.2: %Destroy.type = facet_value %S, (%DestroyImpl.impl_witness.456, %custom_witness.27c) [concrete = %Destroy.facet.0e67e6.1]
// CHECK:STDOUT:       %.b58661.1: %Destroy.type = converted %S, %Destroy.facet.0e67e6.2 [concrete = %Destroy.facet.0e67e6.1]
// CHECK:STDOUT:       %Destroy.facet.0e67e6.3: %Destroy.type = facet_value %S, (%DestroyImpl.impl_witness.456, %custom_witness.27c) [concrete = %Destroy.facet.0e67e6.1]
// CHECK:STDOUT:       %.b58661.2: %Destroy.type = converted %S, %Destroy.facet.0e67e6.3 [concrete = %Destroy.facet.0e67e6.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.427d53.2(%.4a29b0.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .S = %S.template
// CHECK:STDOUT:     .X = %X.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %S.template: %S.type = struct_value () [concrete = constants.%S.template]
// CHECK:STDOUT:   %Core.import_ref.c4b: %DefaultOrUnformed.assoc_type = import_ref Core//prelude/parts/default, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc0.7e3]
// CHECK:STDOUT:   %Core.Op.c0d: @DefaultOrUnformed.WithSelf.%DefaultOrUnformed.WithSelf.Op.type (%DefaultOrUnformed.WithSelf.Op.type.e0c) = import_ref Core//prelude/parts/default, Op, loaded [symbolic = @DefaultOrUnformed.WithSelf.%DefaultOrUnformed.WithSelf.Op (constants.%DefaultOrUnformed.WithSelf.Op.dc3)]
// CHECK:STDOUT:   %X.decl: type = class_decl @X [concrete = constants.%X] {} {}
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %S.decl: type = class_decl @S [concrete = constants.%S] {} {}
// CHECK:STDOUT:   %Core.import_ref.4e6: @T.as_type.as.DefaultOrUnformed.impl.%T.as_type.as.DefaultOrUnformed.impl.Op.type (%T.as_type.as.DefaultOrUnformed.impl.Op.type.73a) = import_ref Core//prelude/parts/default, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DefaultOrUnformed.impl.%T.as_type.as.DefaultOrUnformed.impl.Op (constants.%T.as_type.as.DefaultOrUnformed.impl.Op.4d8)]
// CHECK:STDOUT:   %DefaultOrUnformed.impl_witness_table.1ae = impl_witness_table (%Core.import_ref.4e6), @T.as_type.as.DefaultOrUnformed.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %T.patt.loc7_7.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc7_7.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:     %x.param_patt.loc7_23.1: @F.%pattern_type.loc7 (%pattern_type.e68) = value_param_pattern [symbolic = %x.param_patt.loc7_23.2 (constants.%x.param_patt.488)]
// CHECK:STDOUT:     %x.patt.loc7_23.1: @F.%pattern_type.loc7 (%pattern_type.e68) = wrapper_binding_pattern x, %x.param_patt.loc7_23.1 [symbolic = %x.patt.loc7_23.2 (constants.%x.patt.c5e)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc7_9.1: type = splice_block %.loc7_9.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc7_9.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc7_7.2: type = symbolic_binding T, 0 [symbolic = %T.loc7_7.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %x.param: @F.%T.loc7_7.1 (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %T.ref.loc7: type = name_ref T, %T.loc7_7.2 [symbolic = %T.loc7_7.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %x: @F.%T.loc7_7.1 (%T.d9f) = wrapper_binding x, %x.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc7_7.2: type) {
// CHECK:STDOUT:   %T.patt.loc7_7.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc7_7.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc7_7.1: type = symbolic_binding T, 0 [symbolic = %T.loc7_7.1 (constants.%T.d9f)]
// CHECK:STDOUT:   %pattern_type.loc7: type = pattern_type %T.loc7_7.1 [symbolic = %pattern_type.loc7 (constants.%pattern_type.e68)]
// CHECK:STDOUT:   %x.param_patt.loc7_23.2: @F.%pattern_type.loc7 (%pattern_type.e68) = value_param_pattern [symbolic = %x.param_patt.loc7_23.2 (constants.%x.param_patt.488)]
// CHECK:STDOUT:   %x.patt.loc7_23.2: @F.%pattern_type.loc7 (%pattern_type.e68) = wrapper_binding_pattern x, %x.param_patt.loc7_23.2 [symbolic = %x.patt.loc7_23.2 (constants.%x.patt.c5e)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc7: <witness> = require_complete_type %T.loc7_7.1 [symbolic = %require_complete.loc7 (constants.%require_complete.4b7)]
// CHECK:STDOUT:   %.loc8_23.2: type = template_inst %T.loc7_7.1 [template = %.loc8_23.2 (constants.%.a3c)]
// CHECK:STDOUT:   %.loc8_24.6: <instruction> = call_action (%S.ref, %.loc8_23.1), false [template]
// CHECK:STDOUT:   %.loc8_24.7: type = type_of_inst %.loc8_24.6 [template = %.loc8_24.7 (constants.%.45d)]
// CHECK:STDOUT:   %.loc8_24.8: @F.%.loc8_24.7 (%.45d) = splice_inst %.loc8_24.6 [template = %.loc8_24.8 (constants.%.abe)]
// CHECK:STDOUT:   %.loc8_24.9: <instruction> = convert_to_value_action %.loc8_24.4, type [template]
// CHECK:STDOUT:   %.loc8_24.10: type = splice_inst %.loc8_24.9 [template = %.loc8_24.10 (constants.%.942b)]
// CHECK:STDOUT:   %require_complete.loc8: <witness> = require_complete_type %.loc8_24.10 [template = %require_complete.loc8 (constants.%require_complete.a9b)]
// CHECK:STDOUT:   %pattern_type.loc8: type = pattern_type %.loc8_24.10 [template = %pattern_type.loc8 (constants.%pattern_type.23a)]
// CHECK:STDOUT:   %v.patt.loc8_15.2: @F.%pattern_type.loc8 (%pattern_type.23a) = ref_binding_pattern v [template = %v.patt.loc8_15.2 (constants.%v.patt.c38)]
// CHECK:STDOUT:   %v.var_patt.loc8_3.2: @F.%pattern_type.loc8 (%pattern_type.23a) = var_pattern %v.patt.loc8_15.2 [template = %v.var_patt.loc8_3.2 (constants.%v.var_patt.1f7)]
// CHECK:STDOUT:   %DefaultOrUnformed.lookup_impl_witness: <witness> = lookup_impl_witness %.loc8_24.10, @DefaultOrUnformed [template = %DefaultOrUnformed.lookup_impl_witness (constants.%DefaultOrUnformed.lookup_impl_witness)]
// CHECK:STDOUT:   %DefaultOrUnformed.facet.loc8_25.2: %DefaultOrUnformed.type = facet_value %.loc8_24.10, (%DefaultOrUnformed.lookup_impl_witness) [template = %DefaultOrUnformed.facet.loc8_25.2 (constants.%DefaultOrUnformed.facet.34c)]
// CHECK:STDOUT:   %Op: <instruction> = access_member_action %.loc8_25.1, Op [template]
// CHECK:STDOUT:   %.loc8_25.6: type = type_of_inst %Op [template = %.loc8_25.6 (constants.%.77d)]
// CHECK:STDOUT:   %.loc8_25.7: @F.%.loc8_25.6 (%.77d) = splice_inst %Op [template = %.loc8_25.7 (constants.%.984)]
// CHECK:STDOUT:   %.loc8_25.8: <instruction> = call_action (%.loc8_25.3), false [template]
// CHECK:STDOUT:   %.loc8_25.9: type = type_of_inst %.loc8_25.8 [template = %.loc8_25.9 (constants.%.b48)]
// CHECK:STDOUT:   %.loc8_25.10: @F.%.loc8_25.9 (%.b48) = splice_inst %.loc8_25.8 [template = %.loc8_25.10 (constants.%.e18)]
// CHECK:STDOUT:   %.loc8_3.5: <instruction> = initialize_action %.loc8_25.5, %.loc8_24.10, %v.var, none, false [template]
// CHECK:STDOUT:   %.loc8_3.6: @F.%.loc8_24.10 (%.942b) = splice_inst %.loc8_3.5 [template = %.loc8_3.6 (constants.%.ecf)]
// CHECK:STDOUT:   %.loc8_3.7: <instruction> = destroy_temporaries_action (%.loc8_3.5, %.loc8_25.8, %Op), invalid [template]
// CHECK:STDOUT:   %.loc8_3.8: %empty_tuple.type = splice_inst %.loc8_3.7 [template = %.loc8_3.8 (constants.%.44c)]
// CHECK:STDOUT:   %.loc8_3.9: <instruction> = call_action (constants.%SelfDestruct, %v.var), true [template]
// CHECK:STDOUT:   %.loc8_3.10: type = type_of_inst %.loc8_3.9 [template = %.loc8_3.10 (constants.%.ca8)]
// CHECK:STDOUT:   %.loc8_3.11: @F.%.loc8_3.10 (%.ca8) = splice_inst %.loc8_3.9 [template = %.loc8_3.11 (constants.%.942a)]
// CHECK:STDOUT:   %.loc8_24.11: <instruction> = destroy_temporaries_action (%.loc8_24.6), invalid [template]
// CHECK:STDOUT:   %.loc8_24.12: %empty_tuple.type = splice_inst %.loc8_24.11 [template = %.loc8_24.12 (constants.%.be5)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @F.%T.loc7_7.1 (%T.d9f)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %v.var: ref @F.%.loc8_24.10 (%.942b) = var_storage %v.var_patt.loc8_3.1
// CHECK:STDOUT:     %DefaultOrUnformed.facet.loc8_25.1: %DefaultOrUnformed.type = facet_value constants.%.942b, (constants.%DefaultOrUnformed.lookup_impl_witness) [template = %DefaultOrUnformed.facet.loc8_25.2 (constants.%DefaultOrUnformed.facet.34c)]
// CHECK:STDOUT:     %.loc8_25.1: %DefaultOrUnformed.type = converted constants.%.942b, %DefaultOrUnformed.facet.loc8_25.1 [template = %DefaultOrUnformed.facet.loc8_25.2 (constants.%DefaultOrUnformed.facet.34c)]
// CHECK:STDOUT:     %.loc8_25.2: type = type_of_inst %Op [template = %.loc8_25.6 (constants.%.77d)]
// CHECK:STDOUT:     %.loc8_25.3: @F.%.loc8_25.6 (%.77d) = splice_inst %Op [template = %.loc8_25.7 (constants.%.984)]
// CHECK:STDOUT:     %.loc8_25.4: type = type_of_inst %.loc8_25.8 [template = %.loc8_25.9 (constants.%.b48)]
// CHECK:STDOUT:     %.loc8_25.5: @F.%.loc8_25.9 (%.b48) = splice_inst %.loc8_25.8 [template = %.loc8_25.10 (constants.%.e18)]
// CHECK:STDOUT:     %.loc8_3.1: @F.%.loc8_24.10 (%.942b) = splice_inst %.loc8_3.5 [template = %.loc8_3.6 (constants.%.ecf)]
// CHECK:STDOUT:     assign %v.var, %.loc8_3.1
// CHECK:STDOUT:     %.loc8_24.1: type = splice_block %.loc8_24.5 [template = %.loc8_24.10 (constants.%.942b)] {
// CHECK:STDOUT:       %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %S.ref: %S.type = name_ref S, imports.%S.template [concrete = constants.%S.template]
// CHECK:STDOUT:       %T.ref.loc8: type = name_ref T, %T.loc7_7.2 [symbolic = %T.loc7_7.1 (constants.%T.d9f)]
// CHECK:STDOUT:       %.loc8_23.1: type = template_inst %T.ref.loc8 [template = %.loc8_23.2 (constants.%.a3c)]
// CHECK:STDOUT:       %.loc8_24.3: type = type_of_inst %.loc8_24.6 [template = %.loc8_24.7 (constants.%.45d)]
// CHECK:STDOUT:       %.loc8_24.4: @F.%.loc8_24.7 (%.45d) = splice_inst %.loc8_24.6 [template = %.loc8_24.8 (constants.%.abe)]
// CHECK:STDOUT:       %.loc8_24.5: type = splice_inst %.loc8_24.9 [template = %.loc8_24.10 (constants.%.942b)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %v: ref @F.%.loc8_24.10 (%.942b) = wrapper_binding v, %v.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %v.patt.loc8_15.1: @F.%pattern_type.loc8 (%pattern_type.23a) = ref_binding_pattern v [template = %v.patt.loc8_15.2 (constants.%v.patt.c38)]
// CHECK:STDOUT:       %v.var_patt.loc8_3.1: @F.%pattern_type.loc8 (%pattern_type.23a) = var_pattern %v.patt.loc8_15.1 [template = %v.var_patt.loc8_3.2 (constants.%v.var_patt.1f7)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc8_3.2: %empty_tuple.type = splice_inst %.loc8_3.7 [template = %.loc8_3.8 (constants.%.44c)]
// CHECK:STDOUT:     %.loc8_3.3: type = type_of_inst %.loc8_3.9 [template = %.loc8_3.10 (constants.%.ca8)]
// CHECK:STDOUT:     %.loc8_3.4: @F.%.loc8_3.10 (%.ca8) = splice_inst %.loc8_3.9 [template = %.loc8_3.11 (constants.%.942a)]
// CHECK:STDOUT:     %.loc8_24.2: %empty_tuple.type = splice_inst %.loc8_24.11 [template = %.loc8_24.12 (constants.%.be5)]
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc7_7.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc7_7.1 => constants.%T.d9f
// CHECK:STDOUT:   %pattern_type.loc7 => constants.%pattern_type.e68
// CHECK:STDOUT:   %x.param_patt.loc7_23.2 => constants.%x.param_patt.488
// CHECK:STDOUT:   %x.patt.loc7_23.2 => constants.%x.patt.c5e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%X) {
// CHECK:STDOUT:   %T.patt.loc7_7.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc7_7.1 => constants.%X
// CHECK:STDOUT:   %pattern_type.loc7 => constants.%pattern_type.fa7
// CHECK:STDOUT:   %x.param_patt.loc7_23.2 => constants.%x.param_patt.468
// CHECK:STDOUT:   %x.patt.loc7_23.2 => constants.%x.patt.af8
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc7 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %.loc8_23.2 => constants.%X
// CHECK:STDOUT:   %.loc8_24.6 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc8_24.7 => type
// CHECK:STDOUT:   %.loc8_24.8 => constants.%S
// CHECK:STDOUT:   %.loc8_24.9 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc8_24.10 => constants.%S
// CHECK:STDOUT:   %require_complete.loc8 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %pattern_type.loc8 => constants.%pattern_type.981
// CHECK:STDOUT:   %v.patt.loc8_15.2 => constants.%v.patt.5fa
// CHECK:STDOUT:   %v.var_patt.loc8_3.2 => constants.%v.var_patt.e69
// CHECK:STDOUT:   %DefaultOrUnformed.lookup_impl_witness => constants.%DefaultOrUnformed.impl_witness.cb9
// CHECK:STDOUT:   %DefaultOrUnformed.facet.loc8_25.2 => constants.%DefaultOrUnformed.facet.16d
// CHECK:STDOUT:   %Op => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc8_25.6 => constants.%.d12
// CHECK:STDOUT:   %.loc8_25.7 => constants.%T.as_type.as.DefaultOrUnformed.impl.Op.721
// CHECK:STDOUT:   %.loc8_25.8 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc8_25.9 => constants.%S
// CHECK:STDOUT:   %.loc8_25.10 => <not constant>
// CHECK:STDOUT:   %.loc8_3.5 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc8_3.6 => <not constant>
// CHECK:STDOUT:   %.loc8_3.7 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc8_3.8 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc8_3.9 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc8_3.10 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc8_3.11 => <not constant>
// CHECK:STDOUT:   %.loc8_24.11 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc8_24.12 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
