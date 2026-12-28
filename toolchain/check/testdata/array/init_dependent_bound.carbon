// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/array.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/array/init_dependent_bound.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/array/init_dependent_bound.carbon

// --- generic_empty.carbon

library "[[@TEST_NAME]]";

fn G(generic T: type) {
  // We can initialize this without knowing T.
  //@dump-sem-ir-begin
  var unused arr: array(T, 0) = ();
  //@dump-sem-ir-end
}

class C {}

fn H() {
  G(C);
}

// --- fail_init_dependent_bound.carbon

library "[[@TEST_NAME]]";

fn F(generic N: i32) {
  // CHECK:STDERR:        ╭─┤ fail_init_dependent_bound.carbon:[[@LINE+9]]:35
  // CHECK:STDERR: ->     │   var unused arr: array(i32, N) = (1, 2, 3);
  // CHECK:STDERR:        ·                                   ┳━━━━━━━━
  // CHECK:STDERR:        ·                                   ┗━━┫ error: cannot initialize array with
  // CHECK:STDERR:        ·                                      ┃        dependent bound from a list of
  // CHECK:STDERR:        ·                                      ┃        initializers
  // CHECK:STDERR:        ·                                      ┃        [ArrayInitDependentBound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused arr: array(i32, N) = (1, 2, 3);
}

// --- fail_init_dependent_bound_in_constant.carbon
library "[[@TEST_NAME]]";

interface Y(T: type, U: T) {}

constraint Z(N: i32) {
  // Forming the specific of `Y` uses constant values which are canonical and
  // have no location. The error should still point somewhere reasonable.
  // CHECK:STDERR:        ╭─┤ fail_init_dependent_bound_in_constant.carbon:[[@LINE+13]]:24
  // CHECK:STDERR:        │ interface Y(T: type, U: T) {}
  // CHECK:STDERR:        ·           ┬
  // CHECK:STDERR:        ·           ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·              │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   extend require impls Y(array((), N), ());
  // CHECK:STDERR:        ·                        ┳━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                        ┗━━┫ error: cannot initialize array with dependent bound
  // CHECK:STDERR:        ·                           ┃        from a list of initializers
  // CHECK:STDERR:        ·                           ┃        [ArrayInitDependentBound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  extend require impls Y(array((), N), ());
}

// --- init_template_dependent_bound.carbon

library "[[@TEST_NAME]]";

fn G(template N: i32) {
  //@dump-sem-ir-begin
  var unused arr: array(i32, N) = (1, 2, 3);
  //@dump-sem-ir-end
}

fn H() { G(3); }

// CHECK:STDOUT: --- generic_empty.carbon = $generic_empty
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %N.5b4: Core.IntLiteral = symbolic_binding N, 1 [symbolic]
// CHECK:STDOUT:   %Array.d93: type = class_type @Array, @Array(%T.d9f, %int_0) [symbolic]
// CHECK:STDOUT:   %require_complete.9d6: <witness> = require_complete_type %Array.d93 [symbolic]
// CHECK:STDOUT:   %pattern_type.5e7: type = pattern_type %Array.d93 [symbolic]
// CHECK:STDOUT:   %arr.patt.0f5: %pattern_type.5e7 = ref_binding_pattern arr [symbolic]
// CHECK:STDOUT:   %arr.var_patt.4b8: %pattern_type.5e7 = var_pattern %arr.patt.0f5 [symbolic]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %array.1fd: %Array.d93 = tuple_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroy.type: type = facet_type <@TrivialDestroy> [concrete]
// CHECK:STDOUT:   %T.3eb: %TrivialDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.type.a70: type = fn_type @Array.as.DestroyImpl.impl.Op.1, @Array.as.DestroyImpl.impl.506(%T.3eb, %N.5b4) [symbolic]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.efa: %Array.as.DestroyImpl.impl.Op.type.a70 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.d17: <witness> = lookup_impl_witness %Array.d93, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.347: <witness> = lookup_impl_witness %Array.d93, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.e12: %Destroy.type = facet_value %Array.d93, (%DestroyImpl.lookup_impl_witness.d17, %SubobjectDestroy.lookup_impl_witness.347) [symbolic]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %Array.184: type = class_type @Array, @Array(%C, %int_0) [concrete]
// CHECK:STDOUT:   %array_type.988: type = array_type %int_0, %C [concrete]
// CHECK:STDOUT:   %complete_type.e80: <witness> = complete_type_witness %array_type.988 [concrete]
// CHECK:STDOUT:   %pattern_type.feb: type = pattern_type %Array.184 [concrete]
// CHECK:STDOUT:   %arr.patt.081: %pattern_type.feb = ref_binding_pattern arr [concrete]
// CHECK:STDOUT:   %arr.var_patt.c85: %pattern_type.feb = var_pattern %arr.patt.081 [concrete]
// CHECK:STDOUT:   %array.27e: %Array.184 = tuple_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc7_3.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4e9: %SubobjectDestroy.type = facet_value %C, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d14: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.4e9) [concrete]
// CHECK:STDOUT:   %custom_witness.447: <witness> = custom_witness (), @TrivialDestroyImpl [concrete]
// CHECK:STDOUT:   %TrivialDestroy.facet: %TrivialDestroy.type = facet_value %C, (%custom_witness.447, %DestroyImpl.impl_witness.d14, %custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.200: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.048, @Array.as.DestroyImpl.impl.506(%TrivialDestroy.facet, %int_0) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc7_3.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.9d4: %Destroy.type = facet_value %Array.184, (%DestroyImpl.impl_witness.200, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.219: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.9d4) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.0fb: @Array.as.DestroyImpl.impl.506.%Array.as.DestroyImpl.impl.Op.type (%Array.as.DestroyImpl.impl.Op.type.a70) = import_ref Core//prelude/parts/array, loc{{\d+_\d+}}, loaded [symbolic = @Array.as.DestroyImpl.impl.506.%Array.as.DestroyImpl.impl.Op (constants.%Array.as.DestroyImpl.impl.Op.efa)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.048 = impl_witness_table (%Core.import_ref.0fb), @Array.as.DestroyImpl.impl.506 [concrete]
// CHECK:STDOUT:   %Core.import_ref.28a7: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/array, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.28a7), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @G(%T.loc4_15.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Array.loc7_29.2: type = class_type @Array, @Array(%T.loc4_15.1, constants.%int_0) [symbolic = %Array.loc7_29.2 (constants.%Array.d93)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Array.loc7_29.2 [symbolic = %require_complete (constants.%require_complete.9d6)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Array.loc7_29.2 [symbolic = %pattern_type (constants.%pattern_type.5e7)]
// CHECK:STDOUT:   %arr.patt.loc7_17.2: @G.%pattern_type (%pattern_type.5e7) = ref_binding_pattern arr [symbolic = %arr.patt.loc7_17.2 (constants.%arr.patt.0f5)]
// CHECK:STDOUT:   %arr.var_patt.loc7_3.2: @G.%pattern_type (%pattern_type.5e7) = var_pattern %arr.patt.loc7_17.2 [symbolic = %arr.var_patt.loc7_3.2 (constants.%arr.var_patt.4b8)]
// CHECK:STDOUT:   %array: @G.%Array.loc7_29.2 (%Array.d93) = tuple_value () [symbolic = %array (constants.%array.1fd)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %Array.loc7_29.2, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.d17)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %Array.loc7_29.2, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.347)]
// CHECK:STDOUT:   %Destroy.facet.loc7_3.3: %Destroy.type = facet_value %Array.loc7_29.2, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc7_3.3 (constants.%Destroy.facet.e12)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %arr.var: ref @G.%Array.loc7_29.2 (%Array.d93) = var_storage %arr.var_patt.loc7_3.1
// CHECK:STDOUT:     %.loc7_34.1: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:     %.loc7_34.2: init @G.%Array.loc7_29.2 (%Array.d93) to %arr.var = array_init () [symbolic = %array (constants.%array.1fd)]
// CHECK:STDOUT:     %.loc7_3.1: init @G.%Array.loc7_29.2 (%Array.d93) = converted %.loc7_34.1, %.loc7_34.2 [symbolic = %array (constants.%array.1fd)]
// CHECK:STDOUT:     assign %arr.var, %.loc7_3.1
// CHECK:STDOUT:     %.loc7_29: type = splice_block %Array.loc7_29.1 [symbolic = %Array.loc7_29.2 (constants.%Array.d93)] {
// CHECK:STDOUT:       %T.ref: type = name_ref T, %T.loc4_15.2 [symbolic = %T.loc4_15.1 (constants.%T.d9f)]
// CHECK:STDOUT:       %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:       %Array.loc7_29.1: type = class_type @Array, @Array(constants.%T.d9f, constants.%int_0) [symbolic = %Array.loc7_29.2 (constants.%Array.d93)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %arr: ref @G.%Array.loc7_29.2 (%Array.d93) = wrapper_binding arr, %arr.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %arr.patt.loc7_17.1: @G.%pattern_type (%pattern_type.5e7) = ref_binding_pattern arr [symbolic = %arr.patt.loc7_17.2 (constants.%arr.patt.0f5)]
// CHECK:STDOUT:       %arr.var_patt.loc7_3.1: @G.%pattern_type (%pattern_type.5e7) = var_pattern %arr.patt.loc7_17.1 [symbolic = %arr.var_patt.loc7_3.2 (constants.%arr.var_patt.4b8)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Destroy.facet.loc7_3.1: %Destroy.type = facet_value constants.%Array.d93, (constants.%DestroyImpl.lookup_impl_witness.d17, constants.%SubobjectDestroy.lookup_impl_witness.347) [symbolic = %Destroy.facet.loc7_3.3 (constants.%Destroy.facet.e12)]
// CHECK:STDOUT:     %.loc7_3.2: %Destroy.type = converted constants.%Array.d93, %Destroy.facet.loc7_3.1 [symbolic = %Destroy.facet.loc7_3.3 (constants.%Destroy.facet.e12)]
// CHECK:STDOUT:     %Destroy.facet.loc7_3.2: %Destroy.type = facet_value constants.%Array.d93, (constants.%DestroyImpl.lookup_impl_witness.d17, constants.%SubobjectDestroy.lookup_impl_witness.347) [symbolic = %Destroy.facet.loc7_3.3 (constants.%Destroy.facet.e12)]
// CHECK:STDOUT:     %.loc7_3.3: %Destroy.type = converted constants.%Array.d93, %Destroy.facet.loc7_3.2 [symbolic = %Destroy.facet.loc7_3.3 (constants.%Destroy.facet.e12)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%arr.var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_3.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_3.2(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_3.3(%self.param: ref %Array.184) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @G(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc4_15.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc4_15.1 => constants.%T.d9f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @G(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc4_15.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc4_15.1 => constants.%C
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Array.loc7_29.2 => constants.%Array.184
// CHECK:STDOUT:   %require_complete => constants.%complete_type.e80
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.feb
// CHECK:STDOUT:   %arr.patt.loc7_17.2 => constants.%arr.patt.081
// CHECK:STDOUT:   %arr.var_patt.loc7_3.2 => constants.%arr.var_patt.c85
// CHECK:STDOUT:   %array => constants.%array.27e
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.impl_witness.200
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%custom_witness.d60edf.3
// CHECK:STDOUT:   %Destroy.facet.loc7_3.3 => constants.%Destroy.facet.9d4
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.219
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- init_template_dependent_bound.carbon = $init_template_dependent_bound
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %N.patt.0d4: %pattern_type.d94 = symbolic_binding_pattern N, 0, template [template]
// CHECK:STDOUT:   %N.ff0: %i32 = symbolic_binding N, 0, template [template]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %.da2: Core.IntLiteral = splice_inst @G.%.loc6_30.2 [template]
// CHECK:STDOUT:   %Array.type: type = parameterized_class_name_type @Array [concrete]
// CHECK:STDOUT:   %Array.generic: %Array.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.5b4: Core.IntLiteral = symbolic_binding N, 1 [symbolic]
// CHECK:STDOUT:   %.d25: type = type_of_inst @G.%.loc6_31.6 [template]
// CHECK:STDOUT:   %.24e: %.d25 = splice_inst @G.%.loc6_31.6 [template]
// CHECK:STDOUT:   %.942: type = splice_inst @G.%.loc6_31.9 [template]
// CHECK:STDOUT:   %require_complete.a9b: <witness> = require_complete_type %.942 [template]
// CHECK:STDOUT:   %pattern_type.23a: type = pattern_type %.942 [template]
// CHECK:STDOUT:   %arr.patt.623: %pattern_type.23a = ref_binding_pattern arr [template]
// CHECK:STDOUT:   %arr.var_patt.145: %pattern_type.23a = var_pattern %arr.patt.623 [template]
// CHECK:STDOUT:   %int_1.5b8115.1: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %int_2.ecc8af.1: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (Core.IntLiteral, Core.IntLiteral, Core.IntLiteral) [concrete]
// CHECK:STDOUT:   %tuple: %tuple.type = tuple_value (%int_1.5b8115.1, %int_2.ecc8af.1, %int_3.1ba) [concrete]
// CHECK:STDOUT:   %.ecf: %.942 = splice_inst @G.%.loc6_3.5 [template]
// CHECK:STDOUT:   %.013: %empty_tuple.type = splice_inst @G.%.loc6_3.7 [template]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %.e88d: type = type_of_inst @G.%.loc6_3.9 [template]
// CHECK:STDOUT:   %.06e: %.e88d = splice_inst @G.%.loc6_3.9 [template]
// CHECK:STDOUT:   %.870: %empty_tuple.type = splice_inst @G.%.loc6_31.11 [template]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %From: Core.IntLiteral = symbolic_binding From, 0 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.7af: type = facet_type <@ImplicitAs, @ImplicitAs(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %Int.as.ImplicitAs.impl.Convert.type.83e: type = fn_type @Int.as.ImplicitAs.impl.Convert, @Int.as.ImplicitAs.impl(%From) [symbolic]
// CHECK:STDOUT:   %Int.as.ImplicitAs.impl.Convert.4d6: %Int.as.ImplicitAs.impl.Convert.type.83e = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.345: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.09c: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.a81: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.04f, @Int.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.00a: %ImplicitAs.type.7af = facet_value %i32, (%ImplicitAs.impl_witness.a81) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.22d: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(Core.IntLiteral, %ImplicitAs.facet.00a) [concrete]
// CHECK:STDOUT:   %.74d: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.22d, %ImplicitAs.facet.00a [concrete]
// CHECK:STDOUT:   %Int.as.ImplicitAs.impl.Convert.type.2ee: type = fn_type @Int.as.ImplicitAs.impl.Convert, @Int.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.ImplicitAs.impl.Convert.f03: %Int.as.ImplicitAs.impl.Convert.type.2ee = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_3.9f3, %Int.as.ImplicitAs.impl.Convert.f03 [concrete]
// CHECK:STDOUT:   %Int.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Int.as.ImplicitAs.impl.Convert.f03, @Int.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.625: <bound method> = bound_method %int_3.9f3, %Int.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.621: Core.IntLiteral = splice_block %.048 [concrete = %int_3.1ba] {
// CHECK:STDOUT:       %impl.elem0.ba9: %.74d = impl_witness_access %ImplicitAs.impl_witness.a81, element0 [concrete = %Int.as.ImplicitAs.impl.Convert.f03]
// CHECK:STDOUT:       %bound_method.7dfb: <bound method> = bound_method %int_3.9f3, %impl.elem0.ba9 [concrete = %Int.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:       %specific_fn.fab: <specific function> = specific_function %impl.elem0.ba9, @Int.as.ImplicitAs.impl.Convert(%int_32) [concrete = %Int.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:       %bound_method.a7c: <bound method> = bound_method %int_3.9f3, %specific_fn.fab [concrete = %bound_method.625]
// CHECK:STDOUT:       %Int.as.ImplicitAs.impl.Convert.call: init Core.IntLiteral = call %bound_method.a7c(%int_3.9f3) [concrete = %int_3.1ba]
// CHECK:STDOUT:       %.048: Core.IntLiteral = value_of_initializer %Int.as.ImplicitAs.impl.Convert.call [concrete = %int_3.1ba]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Array.95c1f3.1: type = class_type @Array, @Array(%i32, %int_3.1ba) [concrete]
// CHECK:STDOUT:   %inst.class_type: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Array.95c1f3.2: type = class_type @Array, @Array(%i32, %int_3.1ba) [concrete = %Array.95c1f3.1]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ce5: type = splice_block %Array.95c1f3.1 [concrete = %Array.95c1f3.1] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %array_type.afd: type = array_type %int_3.1ba, %i32 [concrete]
// CHECK:STDOUT:   %complete_type.4fe: <witness> = complete_type_witness %array_type.afd [concrete]
// CHECK:STDOUT:   %pattern_type.d4e: type = pattern_type %Array.95c1f3.1 [concrete]
// CHECK:STDOUT:   %arr.patt.403: %pattern_type.d4e = ref_binding_pattern arr [concrete]
// CHECK:STDOUT:   %arr.var_patt.074: %pattern_type.d4e = var_pattern %arr.patt.403 [concrete]
// CHECK:STDOUT:   %int_0.5c61a1.1: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8115.1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8115.1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f: <bound method> = bound_method %int_2.ecc8af.1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.7df5: <bound method> = bound_method %int_2.ecc8af.1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %array: %Array.95c1f3.1 = tuple_value (%int_1.68a, %int_2.2e0, %int_3.9f3) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.24c: init %Array.95c1f3.1 = splice_block %.4c7 [concrete = %array] {
// CHECK:STDOUT:       %impl.elem0.2a0c7c.1: %.be9 = impl_witness_access %ImplicitAs.impl_witness.196, element0 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:       %bound_method.7cf: <bound method> = bound_method @G.%int_1, %impl.elem0.2a0c7c.1 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:       %specific_fn.c6b97e.1: <specific function> = specific_function %impl.elem0.2a0c7c.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:       %bound_method.411: <bound method> = bound_method @G.%int_1, %specific_fn.c6b97e.1 [concrete = %bound_method.121]
// CHECK:STDOUT:       %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.184: init %i32 = call %bound_method.411(@G.%int_1) [concrete = %int_1.68a]
// CHECK:STDOUT:       %.e66: init %i32 = converted @G.%int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.184 [concrete = %int_1.68a]
// CHECK:STDOUT:       %.1e2276.2: ref %Array.95c1f3.1 = specific_inst @G.%arr.var, @G(%int_3.9f3)
// CHECK:STDOUT:       %int_0.5c61a1.2: Core.IntLiteral = int_value 0 [concrete = %int_0.5c61a1.1]
// CHECK:STDOUT:       %.dd4: ref %i32 = array_index %.1e2276.2, %int_0.5c61a1.2
// CHECK:STDOUT:       %.1b5: init %i32 to %.dd4 = in_place_init %.e66 [concrete = %int_1.68a]
// CHECK:STDOUT:       %impl.elem0.2a0c7c.2: %.be9 = impl_witness_access %ImplicitAs.impl_witness.196, element0 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:       %bound_method.3f0: <bound method> = bound_method @G.%int_2, %impl.elem0.2a0c7c.2 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f]
// CHECK:STDOUT:       %specific_fn.c6b97e.2: <specific function> = specific_function %impl.elem0.2a0c7c.2, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:       %bound_method.373: <bound method> = bound_method @G.%int_2, %specific_fn.c6b97e.2 [concrete = %bound_method.7df5]
// CHECK:STDOUT:       %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.61c: init %i32 = call %bound_method.373(@G.%int_2) [concrete = %int_2.2e0]
// CHECK:STDOUT:       %.f58: init %i32 = converted @G.%int_2, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.61c [concrete = %int_2.2e0]
// CHECK:STDOUT:       %int_1.5b8115.2: Core.IntLiteral = int_value 1 [concrete = %int_1.5b8115.1]
// CHECK:STDOUT:       %.37e: ref %i32 = array_index %.1e2276.2, %int_1.5b8115.2
// CHECK:STDOUT:       %.0df: init %i32 to %.37e = in_place_init %.f58 [concrete = %int_2.2e0]
// CHECK:STDOUT:       %impl.elem0.2a0c7c.3: %.be9 = impl_witness_access %ImplicitAs.impl_witness.196, element0 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:       %bound_method.328: <bound method> = bound_method @G.%int_3, %impl.elem0.2a0c7c.3 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.345]
// CHECK:STDOUT:       %specific_fn.c6b97e.3: <specific function> = specific_function %impl.elem0.2a0c7c.3, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:       %bound_method.f4b: <bound method> = bound_method @G.%int_3, %specific_fn.c6b97e.3 [concrete = %bound_method.09c]
// CHECK:STDOUT:       %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.2a5: init %i32 = call %bound_method.f4b(@G.%int_3) [concrete = %int_3.9f3]
// CHECK:STDOUT:       %.4bc: init %i32 = converted @G.%int_3, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.2a5 [concrete = %int_3.9f3]
// CHECK:STDOUT:       %int_2.ecc8af.2: Core.IntLiteral = int_value 2 [concrete = %int_2.ecc8af.1]
// CHECK:STDOUT:       %.c10: ref %i32 = array_index %.1e2276.2, %int_2.ecc8af.2
// CHECK:STDOUT:       %.f9f: init %i32 to %.c10 = in_place_init %.4bc [concrete = %int_3.9f3]
// CHECK:STDOUT:       %.4c7: init %Array.95c1f3.1 to %.1e2276.2 = array_init (%.1b5, %.0df, %.f9f) [concrete = %array]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %TrivialDestroy.type: type = facet_type <@TrivialDestroy> [concrete]
// CHECK:STDOUT:   %T.3eb: %TrivialDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.type.a70: type = fn_type @Array.as.DestroyImpl.impl.Op.1, @Array.as.DestroyImpl.impl.506(%T.3eb, %N.5b4) [symbolic]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.efa: %Array.as.DestroyImpl.impl.Op.type.a70 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc6_3.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ac2: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %custom_witness.447: <witness> = custom_witness (), @TrivialDestroyImpl [concrete]
// CHECK:STDOUT:   %TrivialDestroy.facet: %TrivialDestroy.type = facet_value %i32, (%custom_witness.447, %DestroyImpl.impl_witness.ac2, %custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ca5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.048, @Array.as.DestroyImpl.impl.506(%TrivialDestroy.facet, %int_3.1ba) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc6_3.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.ffceb7.1: %Destroy.type = facet_value %Array.95c1f3.1, (%DestroyImpl.impl_witness.ca5, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f1d: init %empty_tuple.type = splice_block %SelfDestruct.call {
// CHECK:STDOUT:       %.1e2276.1: ref %Array.95c1f3.1 = specific_inst @G.%arr.var, @G(%int_3.9f3)
// CHECK:STDOUT:       %Destroy.facet.ffceb7.2: %Destroy.type = facet_value %Array.95c1f3.1, (%DestroyImpl.impl_witness.ca5, %custom_witness.d60edf.3) [concrete = %Destroy.facet.ffceb7.1]
// CHECK:STDOUT:       %.0d409d.1: %Destroy.type = converted %Array.95c1f3.1, %Destroy.facet.ffceb7.2 [concrete = %Destroy.facet.ffceb7.1]
// CHECK:STDOUT:       %Destroy.facet.ffceb7.3: %Destroy.type = facet_value %Array.95c1f3.1, (%DestroyImpl.impl_witness.ca5, %custom_witness.d60edf.3) [concrete = %Destroy.facet.ffceb7.1]
// CHECK:STDOUT:       %.0d409d.2: %Destroy.type = converted %Array.95c1f3.1, %Destroy.facet.ffceb7.3 [concrete = %Destroy.facet.ffceb7.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.7a232b.2(%.1e2276.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cde: @Int.as.ImplicitAs.impl.%Int.as.ImplicitAs.impl.Convert.type (%Int.as.ImplicitAs.impl.Convert.type.83e) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.ImplicitAs.impl.%Int.as.ImplicitAs.impl.Convert (constants.%Int.as.ImplicitAs.impl.Convert.4d6)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.04f = impl_witness_table (%Core.import_ref.cde), @Int.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.0fb: @Array.as.DestroyImpl.impl.506.%Array.as.DestroyImpl.impl.Op.type (%Array.as.DestroyImpl.impl.Op.type.a70) = import_ref Core//prelude/parts/array, loc{{\d+_\d+}}, loaded [symbolic = @Array.as.DestroyImpl.impl.506.%Array.as.DestroyImpl.impl.Op (constants.%Array.as.DestroyImpl.impl.Op.efa)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.048 = impl_witness_table (%Core.import_ref.0fb), @Array.as.DestroyImpl.impl.506 [concrete]
// CHECK:STDOUT:   %Core.import_ref.28a7: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/array, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.28a7), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @G(%N.loc4_16.2: %i32) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %.loc6_30.2: <instruction> = convert_to_value_action %N.ref, Core.IntLiteral [template]
// CHECK:STDOUT:   %.loc6_30.3: Core.IntLiteral = splice_inst %.loc6_30.2 [template = %.loc6_30.3 (constants.%.da2)]
// CHECK:STDOUT:   %.loc6_31.6: <instruction> = call_action (constants.%Array.generic, %i32.loc6, %.loc6_30.1), false [template]
// CHECK:STDOUT:   %.loc6_31.7: type = type_of_inst %.loc6_31.6 [template = %.loc6_31.7 (constants.%.d25)]
// CHECK:STDOUT:   %.loc6_31.8: @G.%.loc6_31.7 (%.d25) = splice_inst %.loc6_31.6 [template = %.loc6_31.8 (constants.%.24e)]
// CHECK:STDOUT:   %.loc6_31.9: <instruction> = convert_to_value_action %.loc6_31.4, type [template]
// CHECK:STDOUT:   %.loc6_31.10: type = splice_inst %.loc6_31.9 [template = %.loc6_31.10 (constants.%.942)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %.loc6_31.10 [template = %require_complete (constants.%require_complete.a9b)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %.loc6_31.10 [template = %pattern_type (constants.%pattern_type.23a)]
// CHECK:STDOUT:   %arr.patt.loc6_17.2: @G.%pattern_type (%pattern_type.23a) = ref_binding_pattern arr [template = %arr.patt.loc6_17.2 (constants.%arr.patt.623)]
// CHECK:STDOUT:   %arr.var_patt.loc6_3.2: @G.%pattern_type (%pattern_type.23a) = var_pattern %arr.patt.loc6_17.2 [template = %arr.var_patt.loc6_3.2 (constants.%arr.var_patt.145)]
// CHECK:STDOUT:   %.loc6_3.5: <instruction> = initialize_action %.loc6_43, %.loc6_31.10, %arr.var, none, false [template]
// CHECK:STDOUT:   %.loc6_3.6: @G.%.loc6_31.10 (%.942) = splice_inst %.loc6_3.5 [template = %.loc6_3.6 (constants.%.ecf)]
// CHECK:STDOUT:   %.loc6_3.7: <instruction> = destroy_temporaries_action (%.loc6_3.5), invalid [template]
// CHECK:STDOUT:   %.loc6_3.8: %empty_tuple.type = splice_inst %.loc6_3.7 [template = %.loc6_3.8 (constants.%.013)]
// CHECK:STDOUT:   %.loc6_3.9: <instruction> = call_action (constants.%SelfDestruct, %arr.var), true [template]
// CHECK:STDOUT:   %.loc6_3.10: type = type_of_inst %.loc6_3.9 [template = %.loc6_3.10 (constants.%.e88d)]
// CHECK:STDOUT:   %.loc6_3.11: @G.%.loc6_3.10 (%.e88d) = splice_inst %.loc6_3.9 [template = %.loc6_3.11 (constants.%.06e)]
// CHECK:STDOUT:   %.loc6_31.11: <instruction> = destroy_temporaries_action (%.loc6_31.6, %.loc6_30.2), invalid [template]
// CHECK:STDOUT:   %.loc6_31.12: %empty_tuple.type = splice_inst %.loc6_31.11 [template = %.loc6_31.12 (constants.%.870)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %arr.var: ref @G.%.loc6_31.10 (%.942) = var_storage %arr.var_patt.loc6_3.1
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8115.1]
// CHECK:STDOUT:     %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc8af.1]
// CHECK:STDOUT:     %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:     %.loc6_43: %tuple.type = tuple_literal (%int_1, %int_2, %int_3) [concrete = constants.%tuple]
// CHECK:STDOUT:     %.loc6_3.1: @G.%.loc6_31.10 (%.942) = splice_inst %.loc6_3.5 [template = %.loc6_3.6 (constants.%.ecf)]
// CHECK:STDOUT:     assign %arr.var, %.loc6_3.1
// CHECK:STDOUT:     %.loc6_31.1: type = splice_block %.loc6_31.5 [template = %.loc6_31.10 (constants.%.942)] {
// CHECK:STDOUT:       %i32.loc6: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %N.ref: %i32 = name_ref N, %N.loc4_16.2 [template = %N.loc4_16.1 (constants.%N.ff0)]
// CHECK:STDOUT:       %.loc6_30.1: Core.IntLiteral = splice_inst %.loc6_30.2 [template = %.loc6_30.3 (constants.%.da2)]
// CHECK:STDOUT:       %.loc6_31.3: type = type_of_inst %.loc6_31.6 [template = %.loc6_31.7 (constants.%.d25)]
// CHECK:STDOUT:       %.loc6_31.4: @G.%.loc6_31.7 (%.d25) = splice_inst %.loc6_31.6 [template = %.loc6_31.8 (constants.%.24e)]
// CHECK:STDOUT:       %.loc6_31.5: type = splice_inst %.loc6_31.9 [template = %.loc6_31.10 (constants.%.942)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %arr: ref @G.%.loc6_31.10 (%.942) = wrapper_binding arr, %arr.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %arr.patt.loc6_17.1: @G.%pattern_type (%pattern_type.23a) = ref_binding_pattern arr [template = %arr.patt.loc6_17.2 (constants.%arr.patt.623)]
// CHECK:STDOUT:       %arr.var_patt.loc6_3.1: @G.%pattern_type (%pattern_type.23a) = var_pattern %arr.patt.loc6_17.1 [template = %arr.var_patt.loc6_3.2 (constants.%arr.var_patt.145)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc6_3.2: %empty_tuple.type = splice_inst %.loc6_3.7 [template = %.loc6_3.8 (constants.%.013)]
// CHECK:STDOUT:     %.loc6_3.3: type = type_of_inst %.loc6_3.9 [template = %.loc6_3.10 (constants.%.e88d)]
// CHECK:STDOUT:     %.loc6_3.4: @G.%.loc6_3.10 (%.e88d) = splice_inst %.loc6_3.9 [template = %.loc6_3.11 (constants.%.06e)]
// CHECK:STDOUT:     %.loc6_31.2: %empty_tuple.type = splice_inst %.loc6_31.11 [template = %.loc6_31.12 (constants.%.870)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_3.3(%self.param: ref %Array.95c1f3.1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @G(constants.%N.ff0) {
// CHECK:STDOUT:   %N.patt.loc4_16.2 => constants.%N.patt.0d4
// CHECK:STDOUT:   %N.loc4_16.1 => constants.%N.ff0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @G(constants.%int_3.9f3) {
// CHECK:STDOUT:   %N.patt.loc4_16.2 => constants.%N.patt.0d4
// CHECK:STDOUT:   %N.loc4_16.1 => constants.%int_3.9f3
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %.loc6_30.2 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc6_30.3 => constants.%int_3.1ba
// CHECK:STDOUT:   %.loc6_31.6 => constants.%inst.class_type
// CHECK:STDOUT:   %.loc6_31.7 => type
// CHECK:STDOUT:   %.loc6_31.8 => constants.%Array.95c1f3.1
// CHECK:STDOUT:   %.loc6_31.9 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc6_31.10 => constants.%Array.95c1f3.1
// CHECK:STDOUT:   %require_complete => constants.%complete_type.4fe
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d4e
// CHECK:STDOUT:   %arr.patt.loc6_17.2 => constants.%arr.patt.403
// CHECK:STDOUT:   %arr.var_patt.loc6_3.2 => constants.%arr.var_patt.074
// CHECK:STDOUT:   %.loc6_3.5 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc6_3.6 => constants.%array
// CHECK:STDOUT:   %.loc6_3.7 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc6_3.8 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc6_3.9 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc6_3.10 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc6_3.11 => <not constant>
// CHECK:STDOUT:   %.loc6_31.11 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc6_31.12 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
