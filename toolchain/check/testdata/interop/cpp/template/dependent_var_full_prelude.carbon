// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/template/dependent_var_full_prelude.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/template/dependent_var_full_prelude.carbon

// Fork (UA-2, fork/upstream/plan.md §0.6 W-043 row; ledger W-127):
// generic_call.carbon's shape under the REAL prelude. generic_call.carbon
// passes under min_prelude/convert.carbon, whose parts/default.carbon:19
// declares an unconstrained `impl forall [T: type] T as DefaultOrUnformed`;
// the real prelude's blanket impl requires `T: UnformedInit`
// (core/prelude/default.carbon:52), which cannot be decided for a
// template-dependent type, so an UNINITIALIZED dependent `var` fails at its
// default initialization. The conformance programs
// interop/cpp_template_symbolic_arg.carbon and
// cpp_template_on_carbon_generic.carbon measured this on hosted run
// 37407530104 (and, at round 2, on upstream nightly 2026.09.28, a
// reproduction whose container has since been recreated — the prelude
// difference above is the evidence of record); this file pins both the
// failing shape and the shape that works (initialization through the C++
// default constructor, class/import/template.carbon's pin).
//
// The failing split is `fail_todo_` (renamed from `fail_unformed_dependent_var`
// at UA-2 round 3, 2026-10-12, per .agents/skills/toolchain_tests/SKILL.md:
// the diagnostic fires but should not). It is an upstream limitation, not the
// intended behavior: the concrete `var b: Cpp.Box(Pt);` compiles
// (fork/conformance/programs/interop/cpp_template_carbon_class.carbon), and a
// correct deferral of the `DefaultOrUnformed` lookup to the specific would
// accept the dependent shape too, as the test prelude's unconstrained impl
// already lets generic_call.carbon:69-71 show. Hosted autoupdate 37411162511
// (8b42d1bc4) filled this split's CHECK lines under the old name, which its
// STDERR lines embed, so the rename cleared them (R16(a): no hand-edited
// expectation); the container arbiter's autoupdate (2026-10-12) refilled the
// split under the new name. W-127 carries the limit and its removal
// condition.
//
// At PR 64's landing (2026-11-02, LAND-1), CT-1's land-time fill renamed the
// split `unformed_dependent_var`: its shape compiles since CT-1
// (fork/cpp-templates/plan.md C-2), so the failure described above and the
// split's prediction are historical.

// --- header.h

struct X {};

template<typename T> struct S {};

// --- unformed_dependent_var.carbon

library "[[@TEST_NAME]]";

import Cpp library "header.h";

// Predicted: `ConversionFailureTypeToFacet` "cannot convert type `<splice of
// ...>` into type implementing `Core.DefaultOrUnformed`" at the `var` (the
// round-2 fill measured exactly this under the old split name; the CHECK
// lines were cleared for the rename, see the header).
fn F[T: type](unused x: T) {
  var unused v: Cpp.S(T);
}

fn G() {
  F({} as Cpp.X);
}

// --- ctor_init_dependent_var.carbon

library "[[@TEST_NAME]]";

import Cpp library "header.h";

// Predicted: no diagnostic; the constructor call and the return are
// template-dependent actions instantiated for `F(Cpp.X)`.
//@dump-sem-ir-begin
fn F[T: type](unused x: T) -> Cpp.S(T) {
  var v: Cpp.S(T) = Cpp.S(T).S();
  return v;
}
//@dump-sem-ir-end

fn G() -> Cpp.S(Cpp.X) {
  return F({} as Cpp.X);
}

// CHECK:STDOUT: --- ctor_init_dependent_var.carbon = $ctor_init_dependent_var
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.9a587c.1: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.51d: type = pattern_type %T.67d [symbolic]
// CHECK:STDOUT:   %x.param_patt.91d: %pattern_type.51d = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.260: %pattern_type.51d = wrapper_binding_pattern x, %x.param_patt.91d [symbolic]
// CHECK:STDOUT:   %S.type: type = cpp_type_template_type S [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %S.template: %S.type = struct_value () [concrete]
// CHECK:STDOUT:   %.a92: type = template_inst %T.67d [template]
// CHECK:STDOUT:   %.d46302.1: type = type_of_inst @F.%.loc9_38.1 [template]
// CHECK:STDOUT:   %.de1469.1: %.d46302.1 = splice_inst @F.%.loc9_38.1 [template]
// CHECK:STDOUT:   %.5372ba.1: type = splice_inst @F.%.loc9_38.4 [template]
// CHECK:STDOUT:   %.cd79f1.1: Core.Form = init_form %.5372ba.1 [template]
// CHECK:STDOUT:   %pattern_type.fcb8f3.1: type = pattern_type %.5372ba.1 [template]
// CHECK:STDOUT:   %return.param_patt.2e9ac5.1: %pattern_type.fcb8f3.1 = out_param_pattern [template]
// CHECK:STDOUT:   %return.patt.7fc6a1.1: %pattern_type.fcb8f3.1 = return_slot_pattern %return.param_patt.2e9ac5.1, %.5372ba.1 [template]
// CHECK:STDOUT:   %.961: <instruction> = call_action (%S.template, %.a92), false [template]
// CHECK:STDOUT:   %.7d1: type = type_of_inst %.961 [template]
// CHECK:STDOUT:   %.774: %.7d1 = splice_inst %.961 [template]
// CHECK:STDOUT:   %.c8c: <instruction> = convert_to_value_action %.774, type [template]
// CHECK:STDOUT:   %.5372ba.2: type = splice_inst %.c8c [template]
// CHECK:STDOUT:   %.cd79f1.2: Core.Form = init_form %.5372ba.2 [template]
// CHECK:STDOUT:   %pattern_type.fcb8f3.2: type = pattern_type %.5372ba.2 [template]
// CHECK:STDOUT:   %return.param_patt.2e9ac5.2: %pattern_type.fcb8f3.2 = out_param_pattern [template]
// CHECK:STDOUT:   %return.patt.7fc6a1.2: %pattern_type.fcb8f3.2 = return_slot_pattern %return.param_patt.2e9ac5.2, %.5372ba.2 [template]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.944: <witness> = require_complete_type %T.67d [symbolic]
// CHECK:STDOUT:   %require_complete.cb0614.1: <witness> = require_complete_type %.5372ba.1 [template]
// CHECK:STDOUT:   %.d46302.2: type = type_of_inst @F.%.loc10_17.6 [template]
// CHECK:STDOUT:   %.de1469.2: %.d46302.2 = splice_inst @F.%.loc10_17.6 [template]
// CHECK:STDOUT:   %.5372ba.3: type = splice_inst @F.%.loc10_17.9 [template]
// CHECK:STDOUT:   %require_complete.cb0614.2: <witness> = require_complete_type %.5372ba.3 [template]
// CHECK:STDOUT:   %pattern_type.fcb8f3.3: type = pattern_type %.5372ba.3 [template]
// CHECK:STDOUT:   %v.patt.126: %pattern_type.fcb8f3.3 = ref_binding_pattern v [template]
// CHECK:STDOUT:   %v.var_patt.768: %pattern_type.fcb8f3.3 = var_pattern %v.patt.126 [template]
// CHECK:STDOUT:   %.d46302.3: type = type_of_inst @F.%.loc10_28.3 [template]
// CHECK:STDOUT:   %.de1469.3: %.d46302.3 = splice_inst @F.%.loc10_28.3 [template]
// CHECK:STDOUT:   %.bdb: type = type_of_inst @F.%.loc10_29.3 [template]
// CHECK:STDOUT:   %.e48: %.bdb = splice_inst @F.%.loc10_29.3 [template]
// CHECK:STDOUT:   %.5d9: type = type_of_inst @F.%.loc10_32.3 [template]
// CHECK:STDOUT:   %.3a4: %.5d9 = splice_inst @F.%.loc10_32.3 [template]
// CHECK:STDOUT:   %tuple.type.f7a: type = tuple_type (<instruction>) [concrete]
// CHECK:STDOUT:   %.5d6323.1: %.5372ba.3 = splice_inst @F.%tuple.elem0.loc10 [template]
// CHECK:STDOUT:   %.5d6323.2: %.5372ba.1 = splice_inst @F.%tuple.elem0.loc11 [template]
// CHECK:STDOUT:   %.c44: %empty_tuple.type = splice_inst @F.%.loc11_11.5 [template]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %.5a2: type = type_of_inst @F.%.loc10_3.6 [template]
// CHECK:STDOUT:   %.13c: %.5a2 = splice_inst @F.%.loc10_3.6 [template]
// CHECK:STDOUT:   %.596: %empty_tuple.type = splice_inst @F.%.loc10_17.11 [template]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT:   %S: type = class_type @S [concrete]
// CHECK:STDOUT:   %.cb5: Core.Form = init_form %S [concrete]
// CHECK:STDOUT:   %pattern_type.981: type = pattern_type %S [concrete]
// CHECK:STDOUT:   %return.param_patt.c2b: %pattern_type.981 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.36a: %pattern_type.981 = return_slot_pattern %return.param_patt.c2b, %S [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %pattern_type.fa7: type = pattern_type %X [concrete]
// CHECK:STDOUT:   %x.param_patt.468: %pattern_type.fa7 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.af8: %pattern_type.fa7 = wrapper_binding_pattern x, %x.param_patt.468 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.788c94.1: type = splice_block imports.%S.decl [concrete = %S] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.895013.1: type = splice_block %S [concrete = %S] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.788c94.2: type = splice_block imports.%S.decl [concrete = %S] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.895013.2: type = splice_block %S [concrete = %S] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %v.patt.5fa: %pattern_type.981 = ref_binding_pattern v [concrete]
// CHECK:STDOUT:   %v.var_patt.e69: %pattern_type.981 = var_pattern %v.patt.5fa [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.788c94.3: type = splice_block imports.%S.decl [concrete = %S] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %S.S.cpp_overload_set.type: type = cpp_overload_set_type @S.S.cpp_overload_set [concrete]
// CHECK:STDOUT:   %S.S.cpp_overload_set.value: %S.S.cpp_overload_set.type = cpp_overload_set_value @S.S.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.name_ref: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %S.ref: %S.S.cpp_overload_set.type = name_ref S, imports.%S.S.cpp_overload_set.value [concrete = %S.S.cpp_overload_set.value]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ptr.c75: type = ptr_type %S [concrete]
// CHECK:STDOUT:   %S__carbon_thunk.type.a385a5.1: type = fn_type @S__carbon_thunk.1 [concrete]
// CHECK:STDOUT:   %S__carbon_thunk.3db2cd.1: %S__carbon_thunk.type.a385a5.1 = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.e86: init %S = splice_block %.4d5 {
// CHECK:STDOUT:       %.104182.2: ref %S = specific_inst @F.%v.var, @F(%X)
// CHECK:STDOUT:       %addr.562: %ptr.c75 = addr_of %.104182.2
// CHECK:STDOUT:       %S__carbon_thunk.call.7db: init %empty_tuple.type = call imports.%S__carbon_thunk.decl.377064.1(%addr.562)
// CHECK:STDOUT:       %.4d5: init %S to %.104182.2 = mark_in_place_init %S__carbon_thunk.call.7db
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.b77: init %S = splice_block %.e86 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.24243e.1: %tuple.type.f7a = tuple_value (%inst.splice_block.426619.7) [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %S.S.type.0e9520.2: type = fn_type @S.S.2 [concrete]
// CHECK:STDOUT:   %S.S.ce82cd.2: %S.S.type.0e9520.2 = struct_value () [concrete]
// CHECK:STDOUT:   %const.91b: type = const_type %S [concrete]
// CHECK:STDOUT:   %ptr.0dc: type = ptr_type %const.91b [concrete]
// CHECK:STDOUT:   %S__carbon_thunk.type.a385a5.2: type = fn_type @S__carbon_thunk.2 [concrete]
// CHECK:STDOUT:   %S__carbon_thunk.3db2cd.2: %S__carbon_thunk.type.a385a5.2 = struct_value () [concrete]
// CHECK:STDOUT:   %S.Op.type: type = fn_type @S.Op [concrete]
// CHECK:STDOUT:   %S.Op: %S.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d0d: <witness> = custom_witness (%S.Op), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.1b5: %Copy.type = facet_value %S, (%custom_witness.d0d) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.485: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.1b5) [concrete]
// CHECK:STDOUT:   %.715: type = fn_type_with_self_type %Copy.WithSelf.Op.type.485, %Copy.facet.1b5 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.7f6: init %S = splice_block %.600 {
// CHECK:STDOUT:       %.37e: ref %S = specific_inst @F.%v.ref, @F(%X)
// CHECK:STDOUT:       %.f85: %S = acquire_value %.37e
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %impl.elem0.a23: %.715 = impl_witness_access %custom_witness.d0d, element0 [concrete = %S.Op]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %.f85, %impl.elem0.a23
// CHECK:STDOUT:       %.746: ref %S = temporary_storage
// CHECK:STDOUT:       %Op.ref: %S.S.type.0e9520.2 = name_ref Op, imports.%S.S.decl.11684c.2 [concrete = %S.S.ce82cd.2]
// CHECK:STDOUT:       %.33b: ref %S = specific_inst @F.%return.param, @F(%X)
// CHECK:STDOUT:       %.65c: ref %S = value_as_ref %.f85
// CHECK:STDOUT:       %addr.8c6: %ptr.c75 = addr_of %.65c
// CHECK:STDOUT:       %.b70: %ptr.0dc = as_compatible %addr.8c6
// CHECK:STDOUT:       %.b18: %ptr.0dc = converted %addr.8c6, %.b70
// CHECK:STDOUT:       %addr.28d: %ptr.c75 = addr_of %.33b
// CHECK:STDOUT:       %S__carbon_thunk.call.01a: init %empty_tuple.type = call imports.%S__carbon_thunk.decl.377064.2(%.b18, %addr.28d)
// CHECK:STDOUT:       %.600: init %S to %.33b = mark_in_place_init %S__carbon_thunk.call.01a
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.24243e.2: %tuple.type.f7a = tuple_value (%inst.splice_block.426619.8) [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %S.cpp_destructor.type: type = fn_type @S.cpp_destructor [concrete]
// CHECK:STDOUT:   %S.cpp_destructor: %S.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.fe1878.2: <witness> = custom_witness (%S.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b06: %SubobjectDestroy.type = facet_value %S, (%custom_witness.fe1878.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6f9: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b06) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e50728.1: %Destroy.type = facet_value %S, (%DestroyImpl.impl_witness.6f9, %custom_witness.fe1878.2) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.10: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.0e6: init %empty_tuple.type = splice_block %SelfDestruct.call {
// CHECK:STDOUT:       %.104182.1: ref %S = specific_inst @F.%v.var, @F(%X)
// CHECK:STDOUT:       %Destroy.facet.e50728.2: %Destroy.type = facet_value %S, (%DestroyImpl.impl_witness.6f9, %custom_witness.fe1878.2) [concrete = %Destroy.facet.e50728.1]
// CHECK:STDOUT:       %.89008d.1: %Destroy.type = converted %S, %Destroy.facet.e50728.2 [concrete = %Destroy.facet.e50728.1]
// CHECK:STDOUT:       %Destroy.facet.e50728.3: %Destroy.type = facet_value %S, (%DestroyImpl.impl_witness.6f9, %custom_witness.fe1878.2) [concrete = %Destroy.facet.e50728.1]
// CHECK:STDOUT:       %.89008d.2: %Destroy.type = converted %S, %Destroy.facet.e50728.3 [concrete = %Destroy.facet.e50728.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.aed42d.2(%.104182.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.11: <instruction> = inst_value [concrete] {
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
// CHECK:STDOUT:   %X.decl: type = class_decl @X [concrete = constants.%X] {} {}
// CHECK:STDOUT:   %S.decl: type = class_decl @S [concrete = constants.%S] {} {}
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %S.S.cpp_overload_set.value: %S.S.cpp_overload_set.type = cpp_overload_set_value @S.S.cpp_overload_set [concrete = constants.%S.S.cpp_overload_set.value]
// CHECK:STDOUT:   %S__carbon_thunk.decl.377064.1: %S__carbon_thunk.type.a385a5.1 = fn_decl @S__carbon_thunk.1 [concrete = constants.%S__carbon_thunk.3db2cd.1] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %S.S.decl.11684c.2: %S.S.type.0e9520.2 = fn_decl @S.S.2 [concrete = constants.%S.S.ce82cd.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %S__carbon_thunk.decl.377064.2: %S__carbon_thunk.type.a385a5.2 = fn_decl @S__carbon_thunk.2 [concrete = constants.%S__carbon_thunk.3db2cd.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %T.patt.loc9_7.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc9_7.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:     %x.param_patt.loc9_23.1: @F.%pattern_type.loc9_23 (%pattern_type.51d) = value_param_pattern [symbolic = %x.param_patt.loc9_23.2 (constants.%x.param_patt.91d)]
// CHECK:STDOUT:     %x.patt.loc9_23.1: @F.%pattern_type.loc9_23 (%pattern_type.51d) = wrapper_binding_pattern x, %x.param_patt.loc9_23.1 [symbolic = %x.patt.loc9_23.2 (constants.%x.patt.260)]
// CHECK:STDOUT:     %return.param_patt.loc9_38.1: @F.%pattern_type.loc9_38 (%pattern_type.fcb8f3.1) = out_param_pattern [template = %return.param_patt.loc9_38.2 (constants.%return.param_patt.2e9ac5.1)]
// CHECK:STDOUT:     %return.patt.loc9_28.1: @F.%pattern_type.loc9_38 (%pattern_type.fcb8f3.1) = return_slot_pattern %return.param_patt.loc9_38.1, %.loc9_38.9 [template = %return.patt.loc9_28.2 (constants.%return.patt.7fc6a1.1)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Cpp.ref.loc9: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %S.ref.loc9: %S.type = name_ref S, imports.%S.template [concrete = constants.%S.template]
// CHECK:STDOUT:     %T.ref.loc9_37: type = name_ref T, %T.loc9_7.2 [symbolic = %T.loc9_7.1 (constants.%T.67d)]
// CHECK:STDOUT:     %.loc9_37.2: type = template_inst %T.ref.loc9_37 [template = %.loc9_37.1 (constants.%.a92)]
// CHECK:STDOUT:     %.loc9_38.7: type = type_of_inst %.loc9_38.1 [template = %.loc9_38.2 (constants.%.d46302.1)]
// CHECK:STDOUT:     %.loc9_38.8: @F.%.loc9_38.2 (%.d46302.1) = splice_inst %.loc9_38.1 [template = %.loc9_38.3 (constants.%.de1469.1)]
// CHECK:STDOUT:     %.loc9_38.9: type = splice_inst %.loc9_38.4 [template = %.loc9_38.5 (constants.%.5372ba.1)]
// CHECK:STDOUT:     %.loc9_38.10: Core.Form = init_form %.loc9_38.9 [template = %.loc9_38.6 (constants.%.cd79f1.1)]
// CHECK:STDOUT:     %.loc9_9.1: type = splice_block %.loc9_9.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc9_9.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc9_7.2: type = symbolic_binding T, 0 [symbolic = %T.loc9_7.1 (constants.%T.67d)]
// CHECK:STDOUT:     %x.param: @F.%T.loc9_7.1 (%T.67d) = value_param call_param0
// CHECK:STDOUT:     %T.ref.loc9_25: type = name_ref T, %T.loc9_7.2 [symbolic = %T.loc9_7.1 (constants.%T.67d)]
// CHECK:STDOUT:     %x: @F.%T.loc9_7.1 (%T.67d) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref @F.%.loc9_38.5 (%.5372ba.1) = out_param call_param1
// CHECK:STDOUT:     %return: ref @F.%.loc9_38.5 (%.5372ba.1) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc9_7.2: type) {
// CHECK:STDOUT:   %T.patt.loc9_7.2: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc9_7.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:   %T.loc9_7.1: type = symbolic_binding T, 0 [symbolic = %T.loc9_7.1 (constants.%T.67d)]
// CHECK:STDOUT:   %pattern_type.loc9_23: type = pattern_type %T.loc9_7.1 [symbolic = %pattern_type.loc9_23 (constants.%pattern_type.51d)]
// CHECK:STDOUT:   %x.param_patt.loc9_23.2: @F.%pattern_type.loc9_23 (%pattern_type.51d) = value_param_pattern [symbolic = %x.param_patt.loc9_23.2 (constants.%x.param_patt.91d)]
// CHECK:STDOUT:   %x.patt.loc9_23.2: @F.%pattern_type.loc9_23 (%pattern_type.51d) = wrapper_binding_pattern x, %x.param_patt.loc9_23.2 [symbolic = %x.patt.loc9_23.2 (constants.%x.patt.260)]
// CHECK:STDOUT:   %.loc9_37.1: type = template_inst %T.loc9_7.1 [template = %.loc9_37.1 (constants.%.a92)]
// CHECK:STDOUT:   %.loc9_38.1: <instruction> = call_action (%S.ref.loc9, %.loc9_37.2), false [template]
// CHECK:STDOUT:   %.loc9_38.2: type = type_of_inst %.loc9_38.1 [template = %.loc9_38.2 (constants.%.d46302.1)]
// CHECK:STDOUT:   %.loc9_38.3: @F.%.loc9_38.2 (%.d46302.1) = splice_inst %.loc9_38.1 [template = %.loc9_38.3 (constants.%.de1469.1)]
// CHECK:STDOUT:   %.loc9_38.4: <instruction> = convert_to_value_action %.loc9_38.8, type [template]
// CHECK:STDOUT:   %.loc9_38.5: type = splice_inst %.loc9_38.4 [template = %.loc9_38.5 (constants.%.5372ba.1)]
// CHECK:STDOUT:   %.loc9_38.6: Core.Form = init_form %.loc9_38.5 [template = %.loc9_38.6 (constants.%.cd79f1.1)]
// CHECK:STDOUT:   %pattern_type.loc9_38: type = pattern_type %.loc9_38.5 [template = %pattern_type.loc9_38 (constants.%pattern_type.fcb8f3.1)]
// CHECK:STDOUT:   %return.param_patt.loc9_38.2: @F.%pattern_type.loc9_38 (%pattern_type.fcb8f3.1) = out_param_pattern [template = %return.param_patt.loc9_38.2 (constants.%return.param_patt.2e9ac5.1)]
// CHECK:STDOUT:   %return.patt.loc9_28.2: @F.%pattern_type.loc9_38 (%pattern_type.fcb8f3.1) = return_slot_pattern %return.param_patt.loc9_38.2, %.loc9_38.5 [template = %return.patt.loc9_28.2 (constants.%return.patt.7fc6a1.1)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc9_23: <witness> = require_complete_type %T.loc9_7.1 [symbolic = %require_complete.loc9_23 (constants.%require_complete.944)]
// CHECK:STDOUT:   %require_complete.loc9_28: <witness> = require_complete_type %.loc9_38.5 [template = %require_complete.loc9_28 (constants.%require_complete.cb0614.1)]
// CHECK:STDOUT:   %.loc10_17.6: <instruction> = call_action (%S.ref.loc10_13, %.loc10_16), false [template]
// CHECK:STDOUT:   %.loc10_17.7: type = type_of_inst %.loc10_17.6 [template = %.loc10_17.7 (constants.%.d46302.2)]
// CHECK:STDOUT:   %.loc10_17.8: @F.%.loc10_17.7 (%.d46302.2) = splice_inst %.loc10_17.6 [template = %.loc10_17.8 (constants.%.de1469.2)]
// CHECK:STDOUT:   %.loc10_17.9: <instruction> = convert_to_value_action %.loc10_17.4, type [template]
// CHECK:STDOUT:   %.loc10_17.10: type = splice_inst %.loc10_17.9 [template = %.loc10_17.10 (constants.%.5372ba.3)]
// CHECK:STDOUT:   %require_complete.loc10: <witness> = require_complete_type %.loc10_17.10 [template = %require_complete.loc10 (constants.%require_complete.cb0614.2)]
// CHECK:STDOUT:   %pattern_type.loc10: type = pattern_type %.loc10_17.10 [template = %pattern_type.loc10 (constants.%pattern_type.fcb8f3.3)]
// CHECK:STDOUT:   %v.patt.loc10_8.2: @F.%pattern_type.loc10 (%pattern_type.fcb8f3.3) = ref_binding_pattern v [template = %v.patt.loc10_8.2 (constants.%v.patt.126)]
// CHECK:STDOUT:   %v.var_patt.loc10_3.2: @F.%pattern_type.loc10 (%pattern_type.fcb8f3.3) = var_pattern %v.patt.loc10_8.2 [template = %v.var_patt.loc10_3.2 (constants.%v.var_patt.768)]
// CHECK:STDOUT:   %.loc10_28.3: <instruction> = call_action (%S.ref.loc10_24, %.loc10_27), false [template]
// CHECK:STDOUT:   %.loc10_28.4: type = type_of_inst %.loc10_28.3 [template = %.loc10_28.4 (constants.%.d46302.3)]
// CHECK:STDOUT:   %.loc10_28.5: @F.%.loc10_28.4 (%.d46302.3) = splice_inst %.loc10_28.3 [template = %.loc10_28.5 (constants.%.de1469.3)]
// CHECK:STDOUT:   %.loc10_29.3: <instruction> = access_member_action %.loc10_28.2, S [template]
// CHECK:STDOUT:   %.loc10_29.4: type = type_of_inst %.loc10_29.3 [template = %.loc10_29.4 (constants.%.bdb)]
// CHECK:STDOUT:   %.loc10_29.5: @F.%.loc10_29.4 (%.bdb) = splice_inst %.loc10_29.3 [template = %.loc10_29.5 (constants.%.e48)]
// CHECK:STDOUT:   %.loc10_32.3: <instruction> = call_action (%.loc10_29.2), false [template]
// CHECK:STDOUT:   %.loc10_32.4: type = type_of_inst %.loc10_32.3 [template = %.loc10_32.4 (constants.%.5d9)]
// CHECK:STDOUT:   %.loc10_32.5: @F.%.loc10_32.4 (%.5d9) = splice_inst %.loc10_32.3 [template = %.loc10_32.5 (constants.%.3a4)]
// CHECK:STDOUT:   %.loc10_3.4: %tuple.type.f7a = initialize_action %.loc10_32.2, %.loc10_17.10, %v.var, none, false [template]
// CHECK:STDOUT:   %tuple.elem0.loc10: <instruction> = tuple_access %.loc10_3.4, element0 [template]
// CHECK:STDOUT:   %.loc10_3.5: @F.%.loc10_17.10 (%.5372ba.3) = splice_inst %tuple.elem0.loc10 [template = %.loc10_3.5 (constants.%.5d6323.1)]
// CHECK:STDOUT:   %.loc11_11.3: %tuple.type.f7a = initialize_action %v.ref, %.loc9_38.5, %return.param, none, false [template]
// CHECK:STDOUT:   %tuple.elem0.loc11: <instruction> = tuple_access %.loc11_11.3, element0 [template]
// CHECK:STDOUT:   %.loc11_11.4: @F.%.loc9_38.5 (%.5372ba.1) = splice_inst %tuple.elem0.loc11 [template = %.loc11_11.4 (constants.%.5d6323.2)]
// CHECK:STDOUT:   %.loc11_11.5: <instruction> = destroy_temporaries_action (%.loc11_11.3, %.loc10_3.4, %.loc10_32.3, %.loc10_29.3, %.loc10_28.3), invalid [template]
// CHECK:STDOUT:   %.loc11_11.6: %empty_tuple.type = splice_inst %.loc11_11.5 [template = %.loc11_11.6 (constants.%.c44)]
// CHECK:STDOUT:   %.loc10_3.6: <instruction> = call_action (constants.%SelfDestruct, %v.var), true [template]
// CHECK:STDOUT:   %.loc10_3.7: type = type_of_inst %.loc10_3.6 [template = %.loc10_3.7 (constants.%.5a2)]
// CHECK:STDOUT:   %.loc10_3.8: @F.%.loc10_3.7 (%.5a2) = splice_inst %.loc10_3.6 [template = %.loc10_3.8 (constants.%.13c)]
// CHECK:STDOUT:   %.loc10_17.11: <instruction> = destroy_temporaries_action (%.loc10_17.6), invalid [template]
// CHECK:STDOUT:   %.loc10_17.12: %empty_tuple.type = splice_inst %.loc10_17.11 [template = %.loc10_17.12 (constants.%.596)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @F.%T.loc9_7.1 (%T.67d)) -> out %return.param: @F.%.loc9_38.5 (%.5372ba.1) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %v.var: ref @F.%.loc10_17.10 (%.5372ba.3) = var_storage %v.var_patt.loc10_3.1
// CHECK:STDOUT:     %Cpp.ref.loc10_21: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %S.ref.loc10_24: %S.type = name_ref S, imports.%S.template [concrete = constants.%S.template]
// CHECK:STDOUT:     %T.ref.loc10_27: type = name_ref T, %T.loc9_7.2 [symbolic = %T.loc9_7.1 (constants.%T.67d)]
// CHECK:STDOUT:     %.loc10_27: type = template_inst %T.ref.loc10_27 [template = %.loc9_37.1 (constants.%.a92)]
// CHECK:STDOUT:     %.loc10_28.1: type = type_of_inst %.loc10_28.3 [template = %.loc10_28.4 (constants.%.d46302.3)]
// CHECK:STDOUT:     %.loc10_28.2: @F.%.loc10_28.4 (%.d46302.3) = splice_inst %.loc10_28.3 [template = %.loc10_28.5 (constants.%.de1469.3)]
// CHECK:STDOUT:     %.loc10_29.1: type = type_of_inst %.loc10_29.3 [template = %.loc10_29.4 (constants.%.bdb)]
// CHECK:STDOUT:     %.loc10_29.2: @F.%.loc10_29.4 (%.bdb) = splice_inst %.loc10_29.3 [template = %.loc10_29.5 (constants.%.e48)]
// CHECK:STDOUT:     %.loc10_32.1: type = type_of_inst %.loc10_32.3 [template = %.loc10_32.4 (constants.%.5d9)]
// CHECK:STDOUT:     %.loc10_32.2: @F.%.loc10_32.4 (%.5d9) = splice_inst %.loc10_32.3 [template = %.loc10_32.5 (constants.%.3a4)]
// CHECK:STDOUT:     %.loc10_3.1: @F.%.loc10_17.10 (%.5372ba.3) = splice_inst %tuple.elem0.loc10 [template = %.loc10_3.5 (constants.%.5d6323.1)]
// CHECK:STDOUT:     assign %v.var, %.loc10_3.1
// CHECK:STDOUT:     %.loc10_17.1: type = splice_block %.loc10_17.5 [template = %.loc10_17.10 (constants.%.5372ba.3)] {
// CHECK:STDOUT:       %Cpp.ref.loc10_10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %S.ref.loc10_13: %S.type = name_ref S, imports.%S.template [concrete = constants.%S.template]
// CHECK:STDOUT:       %T.ref.loc10_16: type = name_ref T, %T.loc9_7.2 [symbolic = %T.loc9_7.1 (constants.%T.67d)]
// CHECK:STDOUT:       %.loc10_16: type = template_inst %T.ref.loc10_16 [template = %.loc9_37.1 (constants.%.a92)]
// CHECK:STDOUT:       %.loc10_17.3: type = type_of_inst %.loc10_17.6 [template = %.loc10_17.7 (constants.%.d46302.2)]
// CHECK:STDOUT:       %.loc10_17.4: @F.%.loc10_17.7 (%.d46302.2) = splice_inst %.loc10_17.6 [template = %.loc10_17.8 (constants.%.de1469.2)]
// CHECK:STDOUT:       %.loc10_17.5: type = splice_inst %.loc10_17.9 [template = %.loc10_17.10 (constants.%.5372ba.3)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %v: ref @F.%.loc10_17.10 (%.5372ba.3) = wrapper_binding v, %v.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %v.patt.loc10_8.1: @F.%pattern_type.loc10 (%pattern_type.fcb8f3.3) = ref_binding_pattern v [template = %v.patt.loc10_8.2 (constants.%v.patt.126)]
// CHECK:STDOUT:       %v.var_patt.loc10_3.1: @F.%pattern_type.loc10 (%pattern_type.fcb8f3.3) = var_pattern %v.patt.loc10_8.1 [template = %v.var_patt.loc10_3.2 (constants.%v.var_patt.768)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %v.ref: ref @F.%.loc10_17.10 (%.5372ba.3) = name_ref v, %v
// CHECK:STDOUT:     %.loc11_11.1: @F.%.loc9_38.5 (%.5372ba.1) = splice_inst %tuple.elem0.loc11 [template = %.loc11_11.4 (constants.%.5d6323.2)]
// CHECK:STDOUT:     %.loc11_11.2: %empty_tuple.type = splice_inst %.loc11_11.5 [template = %.loc11_11.6 (constants.%.c44)]
// CHECK:STDOUT:     %.loc10_3.2: type = type_of_inst %.loc10_3.6 [template = %.loc10_3.7 (constants.%.5a2)]
// CHECK:STDOUT:     %.loc10_3.3: @F.%.loc10_3.7 (%.5a2) = splice_inst %.loc10_3.6 [template = %.loc10_3.8 (constants.%.13c)]
// CHECK:STDOUT:     %.loc10_17.2: %empty_tuple.type = splice_inst %.loc10_17.11 [template = %.loc10_17.12 (constants.%.596)]
// CHECK:STDOUT:     return %.loc11_11.1 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.67d) {
// CHECK:STDOUT:   %T.patt.loc9_7.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc9_7.1 => constants.%T.67d
// CHECK:STDOUT:   %pattern_type.loc9_23 => constants.%pattern_type.51d
// CHECK:STDOUT:   %x.param_patt.loc9_23.2 => constants.%x.param_patt.91d
// CHECK:STDOUT:   %x.patt.loc9_23.2 => constants.%x.patt.260
// CHECK:STDOUT:   %.loc9_37.1 => constants.%.a92
// CHECK:STDOUT:   %.loc9_38.1 => constants.%.961
// CHECK:STDOUT:   %.loc9_38.2 => constants.%.7d1
// CHECK:STDOUT:   %.loc9_38.3 => constants.%.774
// CHECK:STDOUT:   %.loc9_38.4 => constants.%.c8c
// CHECK:STDOUT:   %.loc9_38.5 => constants.%.5372ba.2
// CHECK:STDOUT:   %.loc9_38.6 => constants.%.cd79f1.2
// CHECK:STDOUT:   %pattern_type.loc9_38 => constants.%pattern_type.fcb8f3.2
// CHECK:STDOUT:   %return.param_patt.loc9_38.2 => constants.%return.param_patt.2e9ac5.2
// CHECK:STDOUT:   %return.patt.loc9_28.2 => constants.%return.patt.7fc6a1.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%X) {
// CHECK:STDOUT:   %T.patt.loc9_7.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc9_7.1 => constants.%X
// CHECK:STDOUT:   %pattern_type.loc9_23 => constants.%pattern_type.fa7
// CHECK:STDOUT:   %x.param_patt.loc9_23.2 => constants.%x.param_patt.468
// CHECK:STDOUT:   %x.patt.loc9_23.2 => constants.%x.patt.af8
// CHECK:STDOUT:   %.loc9_37.1 => constants.%X
// CHECK:STDOUT:   %.loc9_38.1 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc9_38.2 => type
// CHECK:STDOUT:   %.loc9_38.3 => constants.%S
// CHECK:STDOUT:   %.loc9_38.4 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc9_38.5 => constants.%S
// CHECK:STDOUT:   %.loc9_38.6 => constants.%.cb5
// CHECK:STDOUT:   %pattern_type.loc9_38 => constants.%pattern_type.981
// CHECK:STDOUT:   %return.param_patt.loc9_38.2 => constants.%return.param_patt.c2b
// CHECK:STDOUT:   %return.patt.loc9_28.2 => constants.%return.patt.36a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc9_23 => constants.%complete_type
// CHECK:STDOUT:   %require_complete.loc9_28 => constants.%complete_type
// CHECK:STDOUT:   %.loc10_17.6 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc10_17.7 => type
// CHECK:STDOUT:   %.loc10_17.8 => constants.%S
// CHECK:STDOUT:   %.loc10_17.9 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc10_17.10 => constants.%S
// CHECK:STDOUT:   %require_complete.loc10 => constants.%complete_type
// CHECK:STDOUT:   %pattern_type.loc10 => constants.%pattern_type.981
// CHECK:STDOUT:   %v.patt.loc10_8.2 => constants.%v.patt.5fa
// CHECK:STDOUT:   %v.var_patt.loc10_3.2 => constants.%v.var_patt.e69
// CHECK:STDOUT:   %.loc10_28.3 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc10_28.4 => type
// CHECK:STDOUT:   %.loc10_28.5 => constants.%S
// CHECK:STDOUT:   %.loc10_29.3 => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc10_29.4 => constants.%S.S.cpp_overload_set.type
// CHECK:STDOUT:   %.loc10_29.5 => constants.%S.S.cpp_overload_set.value
// CHECK:STDOUT:   %.loc10_32.3 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc10_32.4 => constants.%S
// CHECK:STDOUT:   %.loc10_32.5 => <not constant>
// CHECK:STDOUT:   %.loc10_3.4 => constants.%tuple.24243e.1
// CHECK:STDOUT:   %tuple.elem0.loc10 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc10_3.5 => <not constant>
// CHECK:STDOUT:   %.loc11_11.3 => constants.%tuple.24243e.2
// CHECK:STDOUT:   %tuple.elem0.loc11 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc11_11.4 => <not constant>
// CHECK:STDOUT:   %.loc11_11.5 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc11_11.6 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc10_3.6 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc10_3.7 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc10_3.8 => <not constant>
// CHECK:STDOUT:   %.loc10_17.11 => constants.%inst.splice_block.426619.11
// CHECK:STDOUT:   %.loc10_17.12 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
