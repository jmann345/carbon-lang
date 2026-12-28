// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/dependent_param.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/dependent_param.carbon

// --- nested_class.carbon

library "[[@TEST_NAME]]";

class Outer(T: Core.Copy) {
  class Inner(U: T) {
    //@dump-sem-ir-begin
    fn Get() -> T { return U; }
    //@dump-sem-ir-end
  }
}

//@dump-sem-ir-begin
var n: i32 = Outer(i32).Inner(42).Get();
//@dump-sem-ir-end


// CHECK:STDOUT: --- nested_class.carbon = $nested_class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %pattern_type.966: type = pattern_type %Copy.type [concrete]
// CHECK:STDOUT:   %T.patt.b0b: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.dd2: %Copy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Outer.type: type = parameterized_class_name_type @Outer [concrete]
// CHECK:STDOUT:   %Outer.generic: %Outer.type = struct_value () [concrete]
// CHECK:STDOUT:   %Outer.724: type = class_type @Outer, @Outer(%T.dd2) [symbolic]
// CHECK:STDOUT:   %T.as_type: type = facet_access_type %T.dd2 [symbolic]
// CHECK:STDOUT:   %pattern_type.4af751.2: type = pattern_type %T.as_type [symbolic]
// CHECK:STDOUT:   %U.patt.49f: %pattern_type.4af751.2 = symbolic_binding_pattern U, 1 [symbolic]
// CHECK:STDOUT:   %U.2d0: %T.as_type = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Inner.type.244: type = parameterized_class_name_type @Inner, @Outer(%T.dd2) [symbolic]
// CHECK:STDOUT:   %Inner.generic.c90: %Inner.type.244 = struct_value () [symbolic]
// CHECK:STDOUT:   %Inner.a1a: type = class_type @Inner, @Inner(%T.dd2, %U.2d0) [symbolic]
// CHECK:STDOUT:   %.762d30.2: Core.Form = init_form %T.as_type [symbolic]
// CHECK:STDOUT:   %return.param_patt.70fc53.2: %pattern_type.4af751.2 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.fa7: %pattern_type.4af751.2 = return_slot_pattern %return.param_patt.70fc53.2, %T.as_type [symbolic]
// CHECK:STDOUT:   %Inner.Get.type.547: type = fn_type @Inner.Get, @Inner(%T.dd2, %U.2d0) [symbolic]
// CHECK:STDOUT:   %Inner.Get.bf2: %Inner.Get.type.547 = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.c97: <witness> = require_complete_type %T.as_type [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.f23: <witness> = lookup_impl_witness %T.dd2, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.169228.2: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%T.dd2) [symbolic]
// CHECK:STDOUT:   %.92d: type = fn_type_with_self_type %Copy.WithSelf.Op.type.169228.2, %T.dd2 [symbolic]
// CHECK:STDOUT:   %impl.elem0.878: %.92d = impl_witness_access %Copy.lookup_impl_witness.f23, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.80a: <specific function> = specific_impl_function %impl.elem0.878, @Copy.WithSelf.Op(%T.dd2) [symbolic]
// CHECK:STDOUT:   %bound_method.216: <bound method> = bound_method %U.2d0, %impl.elem0.878 [symbolic]
// CHECK:STDOUT:   %bound_method.69b: <bound method> = bound_method %U.2d0, %specific_impl_fn.80a [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = ref_binding_pattern n [concrete]
// CHECK:STDOUT:   %n.var_patt: %pattern_type.d94 = var_pattern %n.patt [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.14d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.d86: %Int.as.Copy.impl.Op.type.14d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.879: <witness> = impl_witness imports.%Copy.impl_witness_table.936, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i32, (%Copy.impl_witness.879) [concrete]
// CHECK:STDOUT:   %Outer.99f: type = class_type @Outer, @Outer(%Copy.facet) [concrete]
// CHECK:STDOUT:   %Inner.type.958: type = parameterized_class_name_type @Inner, @Outer(%Copy.facet) [concrete]
// CHECK:STDOUT:   %Inner.generic.bab: %Inner.type.958 = struct_value () [concrete]
// CHECK:STDOUT:   %int_42.20e: Core.IntLiteral = int_value 42 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.998: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.485: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.0dc, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.485) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.035: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.bdd: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.035, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.ce3: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.ce3 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.17b: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_42.db5: %i32 = int_value 42 [concrete]
// CHECK:STDOUT:   %U.patt.b85: %pattern_type.d94 = symbolic_binding_pattern U, 1 [symbolic]
// CHECK:STDOUT:   %Inner.ebb: type = class_type @Inner, @Inner(%Copy.facet, %int_42.db5) [concrete]
// CHECK:STDOUT:   %Inner.Get.type.1cb: type = fn_type @Inner.Get, @Inner(%Copy.facet, %int_42.db5) [concrete]
// CHECK:STDOUT:   %Inner.Get.eaa: %Inner.Get.type.1cb = struct_value () [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Inner.Get.specific_fn: <specific function> = specific_function %Inner.Get.eaa, @Inner.Get(%Copy.facet, %int_42.db5) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.be4: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.661: type = fn_type_with_self_type %Copy.WithSelf.Op.type.be4, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.e66: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.556: %Int.as.Copy.impl.Op.type.e66 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound: <bound method> = bound_method %int_42.db5, %Int.as.Copy.impl.Op.556 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.556, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.9a7: <bound method> = bound_method %int_42.db5, %Int.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.14b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.14d) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.d86)]
// CHECK:STDOUT:   %Copy.impl_witness_table.936 = impl_witness_table (%Core.import_ref.14b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.c31: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.998)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.0dc = impl_witness_table (%Core.import_ref.c31), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %n.var: ref %i32 = var_storage %n.var_patt [concrete]
// CHECK:STDOUT:   %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %n: ref %i32 = wrapper_binding n, %n.var [concrete = %n.var]
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = ref_binding_pattern n [concrete = constants.%n.patt]
// CHECK:STDOUT:     %n.var_patt: %pattern_type.d94 = var_pattern %n.patt [concrete = constants.%n.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @Outer(%T.loc4_14.2: %Copy.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%Outer.724
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .Inner = %Inner.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @Inner(@Outer.%T.loc4_14.2: %Copy.type, %U.loc5_16.2: @Inner.%T.as_type.loc5_18.1 (%T.as_type)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Inner.Get.type: type = fn_type @Inner.Get, @Inner(%T, %U.loc5_16.1) [symbolic = %Inner.Get.type (constants.%Inner.Get.type.547)]
// CHECK:STDOUT:   %Inner.Get: @Inner.%Inner.Get.type (%Inner.Get.type.547) = struct_value () [symbolic = %Inner.Get (constants.%Inner.Get.bf2)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %Inner.Get.decl: @Inner.%Inner.Get.type (%Inner.Get.type.547) = fn_decl @Inner.Get [symbolic = @Inner.%Inner.Get (constants.%Inner.Get.bf2)] {
// CHECK:STDOUT:       %return.param_patt.loc7_17.1: @Inner.Get.%pattern_type (%pattern_type.4af751.2) = out_param_pattern [symbolic = %return.param_patt.loc7_17.2 (constants.%return.param_patt.70fc53.2)]
// CHECK:STDOUT:       %return.patt.loc7_14.1: @Inner.Get.%pattern_type (%pattern_type.4af751.2) = return_slot_pattern %return.param_patt.loc7_17.1, %.loc7_17.4 [symbolic = %return.patt.loc7_14.2 (constants.%return.patt.fa7)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %.loc7_17.3: %Copy.type = specific_constant @Outer.%T.loc4_14.2, @Outer(constants.%T.dd2) [symbolic = %T (constants.%T.dd2)]
// CHECK:STDOUT:       %T.ref: %Copy.type = name_ref T, %.loc7_17.3 [symbolic = %T (constants.%T.dd2)]
// CHECK:STDOUT:       %T.as_type.loc7_17.2: type = facet_access_type %T.ref [symbolic = %T.as_type.loc7_17.1 (constants.%T.as_type)]
// CHECK:STDOUT:       %.loc7_17.4: type = converted %T.ref, %T.as_type.loc7_17.2 [symbolic = %T.as_type.loc7_17.1 (constants.%T.as_type)]
// CHECK:STDOUT:       %.loc7_17.5: Core.Form = init_form %.loc7_17.4 [symbolic = %.loc7_17.2 (constants.%.762d30.2)]
// CHECK:STDOUT:       %return.param: ref @Inner.Get.%T.as_type.loc7_17.1 (%T.as_type) = out_param call_param0
// CHECK:STDOUT:       %return: ref @Inner.Get.%T.as_type.loc7_17.1 (%T.as_type) = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%Inner.a1a
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .Get = %Inner.Get.decl
// CHECK:STDOUT:     .U = <poisoned>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Inner.Get(@Outer.%T.loc4_14.2: %Copy.type, @Inner.%U.loc5_16.2: @Inner.%T.as_type.loc5_18.1 (%T.as_type)) {
// CHECK:STDOUT:   %T: %Copy.type = symbolic_binding T, 0 [symbolic = %T (constants.%T.dd2)]
// CHECK:STDOUT:   %T.as_type.loc7_17.1: type = facet_access_type %T [symbolic = %T.as_type.loc7_17.1 (constants.%T.as_type)]
// CHECK:STDOUT:   %.loc7_17.2: Core.Form = init_form %T.as_type.loc7_17.1 [symbolic = %.loc7_17.2 (constants.%.762d30.2)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.as_type.loc7_17.1 [symbolic = %pattern_type (constants.%pattern_type.4af751.2)]
// CHECK:STDOUT:   %return.param_patt.loc7_17.2: @Inner.Get.%pattern_type (%pattern_type.4af751.2) = out_param_pattern [symbolic = %return.param_patt.loc7_17.2 (constants.%return.param_patt.70fc53.2)]
// CHECK:STDOUT:   %return.patt.loc7_14.2: @Inner.Get.%pattern_type (%pattern_type.4af751.2) = return_slot_pattern %return.param_patt.loc7_17.2, %T.as_type.loc7_17.1 [symbolic = %return.patt.loc7_14.2 (constants.%return.patt.fa7)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.as_type.loc7_17.1 [symbolic = %require_complete (constants.%require_complete.c97)]
// CHECK:STDOUT:   %U: @Inner.Get.%T.as_type.loc7_17.1 (%T.as_type) = symbolic_binding U, 1 [symbolic = %U (constants.%U.2d0)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%T) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.169228.2)]
// CHECK:STDOUT:   %.loc7_28.2: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %T [symbolic = %.loc7_28.2 (constants.%.92d)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %T, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.f23)]
// CHECK:STDOUT:   %impl.elem0.loc7_28.2: @Inner.Get.%.loc7_28.2 (%.92d) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc7_28.2 (constants.%impl.elem0.878)]
// CHECK:STDOUT:   %bound_method.loc7_28.3: <bound method> = bound_method %U, %impl.elem0.loc7_28.2 [symbolic = %bound_method.loc7_28.3 (constants.%bound_method.216)]
// CHECK:STDOUT:   %specific_impl_fn.loc7_28.2: <specific function> = specific_impl_function %impl.elem0.loc7_28.2, @Copy.WithSelf.Op(%T) [symbolic = %specific_impl_fn.loc7_28.2 (constants.%specific_impl_fn.80a)]
// CHECK:STDOUT:   %bound_method.loc7_28.4: <bound method> = bound_method %U, %specific_impl_fn.loc7_28.2 [symbolic = %bound_method.loc7_28.4 (constants.%bound_method.69b)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() -> out %return.param: @Inner.Get.%T.as_type.loc7_17.1 (%T.as_type) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc7_28.1: @Inner.Get.%T.as_type.loc7_17.1 (%T.as_type) = specific_constant @Inner.%U.loc5_16.2, @Inner(constants.%T.dd2, constants.%U.2d0) [symbolic = %U (constants.%U.2d0)]
// CHECK:STDOUT:     %U.ref: @Inner.Get.%T.as_type.loc7_17.1 (%T.as_type) = name_ref U, %.loc7_28.1 [symbolic = %U (constants.%U.2d0)]
// CHECK:STDOUT:     %impl.elem0.loc7_28.1: @Inner.Get.%.loc7_28.2 (%.92d) = impl_witness_access constants.%Copy.lookup_impl_witness.f23, element0 [symbolic = %impl.elem0.loc7_28.2 (constants.%impl.elem0.878)]
// CHECK:STDOUT:     %bound_method.loc7_28.1: <bound method> = bound_method %U.ref, %impl.elem0.loc7_28.1 [symbolic = %bound_method.loc7_28.3 (constants.%bound_method.216)]
// CHECK:STDOUT:     %specific_impl_fn.loc7_28.1: <specific function> = specific_impl_function %impl.elem0.loc7_28.1, @Copy.WithSelf.Op(constants.%T.dd2) [symbolic = %specific_impl_fn.loc7_28.2 (constants.%specific_impl_fn.80a)]
// CHECK:STDOUT:     %bound_method.loc7_28.2: <bound method> = bound_method %U.ref, %specific_impl_fn.loc7_28.1 [symbolic = %bound_method.loc7_28.4 (constants.%bound_method.69b)]
// CHECK:STDOUT:     %.loc7_17.1: ref @Inner.Get.%T.as_type.loc7_17.1 (%T.as_type) = splice_block %return.param {}
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @Inner.Get.%T.as_type.loc7_17.1 (%T.as_type) to %.loc7_17.1 = call %bound_method.loc7_28.2(%U.ref)
// CHECK:STDOUT:     return %Copy.WithSelf.Op.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @__global_init() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Outer.ref: %Outer.type = name_ref Outer, file.%Outer.decl [concrete = constants.%Outer.generic]
// CHECK:STDOUT:   %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i32, (constants.%Copy.impl_witness.879) [concrete = constants.%Copy.facet]
// CHECK:STDOUT:   %.loc13_23: %Copy.type = converted %i32, %Copy.facet [concrete = constants.%Copy.facet]
// CHECK:STDOUT:   %Outer: type = class_type @Outer, @Outer(constants.%Copy.facet) [concrete = constants.%Outer.99f]
// CHECK:STDOUT:   %.loc13_24: %Inner.type.958 = specific_constant @Outer.%Inner.decl, @Outer(constants.%Copy.facet) [concrete = constants.%Inner.generic.bab]
// CHECK:STDOUT:   %Inner.ref: %Inner.type.958 = name_ref Inner, %.loc13_24 [concrete = constants.%Inner.generic.bab]
// CHECK:STDOUT:   %int_42: Core.IntLiteral = int_value 42 [concrete = constants.%int_42.20e]
// CHECK:STDOUT:   %impl.elem0: %.bdd = impl_witness_access constants.%ImplicitAs.impl_witness.485, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b]
// CHECK:STDOUT:   %bound_method.loc13_33.1: <bound method> = bound_method constants.%int_42.20e, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_33.2: <bound method> = bound_method constants.%int_42.20e, %specific_fn [concrete = constants.%bound_method.17b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc13_33.2(constants.%int_42.20e) [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc13_33.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc13_33.2: %i32 = converted constants.%int_42.20e, %.loc13_33.1 [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %Inner: type = class_type @Inner, @Inner(constants.%Copy.facet, constants.%int_42.db5) [concrete = constants.%Inner.ebb]
// CHECK:STDOUT:   %.loc13_34: %Inner.Get.type.1cb = specific_constant @Inner.%Inner.Get.decl, @Inner(constants.%Copy.facet, constants.%int_42.db5) [concrete = constants.%Inner.Get.eaa]
// CHECK:STDOUT:   %Get.ref: %Inner.Get.type.1cb = name_ref Get, %.loc13_34 [concrete = constants.%Inner.Get.eaa]
// CHECK:STDOUT:   %Inner.Get.specific_fn: <specific function> = specific_function %Get.ref, @Inner.Get(constants.%Copy.facet, constants.%int_42.db5) [concrete = constants.%Inner.Get.specific_fn]
// CHECK:STDOUT:   %Inner.Get.call: init %i32 = call %Inner.Get.specific_fn()
// CHECK:STDOUT:   assign file.%n.var, %Inner.Get.call
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Outer(constants.%T.dd2) {
// CHECK:STDOUT:   %T.patt.loc4_14.2 => constants.%T.patt.b0b
// CHECK:STDOUT:   %T.loc4_14.1 => constants.%T.dd2
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Inner.type => constants.%Inner.type.244
// CHECK:STDOUT:   %Inner.generic => constants.%Inner.generic.c90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Inner(constants.%T.dd2, constants.%U.2d0) {
// CHECK:STDOUT:   %T => constants.%T.dd2
// CHECK:STDOUT:   %T.as_type.loc5_18.1 => constants.%T.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.4af751.2
// CHECK:STDOUT:   %U.patt.loc5_16.2 => constants.%U.patt.49f
// CHECK:STDOUT:   %U.loc5_16.1 => constants.%U.2d0
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Inner.Get.type => constants.%Inner.Get.type.547
// CHECK:STDOUT:   %Inner.Get => constants.%Inner.Get.bf2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Inner.Get(constants.%T.dd2, constants.%U.2d0) {
// CHECK:STDOUT:   %T => constants.%T.dd2
// CHECK:STDOUT:   %T.as_type.loc7_17.1 => constants.%T.as_type
// CHECK:STDOUT:   %.loc7_17.2 => constants.%.762d30.2
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.4af751.2
// CHECK:STDOUT:   %return.param_patt.loc7_17.2 => constants.%return.param_patt.70fc53.2
// CHECK:STDOUT:   %return.patt.loc7_14.2 => constants.%return.patt.fa7
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Outer(constants.%Copy.facet) {
// CHECK:STDOUT:   %T.patt.loc4_14.2 => constants.%T.patt.b0b
// CHECK:STDOUT:   %T.loc4_14.1 => constants.%Copy.facet
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Inner.type => constants.%Inner.type.958
// CHECK:STDOUT:   %Inner.generic => constants.%Inner.generic.bab
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Inner(constants.%Copy.facet, constants.%int_42.db5) {
// CHECK:STDOUT:   %T => constants.%Copy.facet
// CHECK:STDOUT:   %T.as_type.loc5_18.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %U.patt.loc5_16.2 => constants.%U.patt.b85
// CHECK:STDOUT:   %U.loc5_16.1 => constants.%int_42.db5
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Inner.Get.type => constants.%Inner.Get.type.1cb
// CHECK:STDOUT:   %Inner.Get => constants.%Inner.Get.eaa
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Inner.Get(constants.%Copy.facet, constants.%int_42.db5) {
// CHECK:STDOUT:   %T => constants.%Copy.facet
// CHECK:STDOUT:   %T.as_type.loc7_17.1 => constants.%i32
// CHECK:STDOUT:   %.loc7_17.2 => constants.%.0b3
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %return.param_patt.loc7_17.2 => constants.%return.param_patt.299
// CHECK:STDOUT:   %return.patt.loc7_14.2 => constants.%return.patt.6fa
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.f8a
// CHECK:STDOUT:   %U => constants.%int_42.db5
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.be4
// CHECK:STDOUT:   %.loc7_28.2 => constants.%.661
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.impl_witness.879
// CHECK:STDOUT:   %impl.elem0.loc7_28.2 => constants.%Int.as.Copy.impl.Op.556
// CHECK:STDOUT:   %bound_method.loc7_28.3 => constants.%Int.as.Copy.impl.Op.bound
// CHECK:STDOUT:   %specific_impl_fn.loc7_28.2 => constants.%Int.as.Copy.impl.Op.specific_fn
// CHECK:STDOUT:   %bound_method.loc7_28.4 => constants.%bound_method.9a7
// CHECK:STDOUT: }
// CHECK:STDOUT:
