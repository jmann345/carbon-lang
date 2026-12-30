// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/exhaustive_return.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/exhaustive_return.carbon

// The example from docs/design/pattern_matching.md.
//@dump-sem-ir-begin
fn IsTrue(b: bool) -> bool {
  match (b) {
    case false => { return false; }
    case true => { return true; }
  }
}
//@dump-sem-ir-end

choice Maybe {
  Value(n: i32),
  Empty
}

// The same reachability proof applies inside the diverging else block.
fn Get(m: Maybe, fallback: bool) -> i32 {
  let .Value(n: i32) = m else {
    match (fallback) {
      case false => { return 0; }
      case true => { return 1; }
    }
  }
  return n;
}

// CHECK:STDOUT: --- exhaustive_return.carbon = $exhaustive_return
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %b.param_patt: %pattern_type.831 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.d80: %pattern_type.831 = wrapper_binding_pattern b, %b.param_patt [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %IsTrue.type: type = fn_type @IsTrue [concrete]
// CHECK:STDOUT:   %IsTrue: %IsTrue.type = struct_value () [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %EqWith.type.289: type = facet_type <@EqWith, @EqWith(bool)> [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.da9: <witness> = impl_witness imports.%EqWith.impl_witness_table.4f9 [concrete]
// CHECK:STDOUT:   %EqWith.facet.2d8: %EqWith.type.289 = facet_value bool, (%EqWith.impl_witness.da9) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.316: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(bool, %EqWith.facet.2d8) [concrete]
// CHECK:STDOUT:   %.bd3: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.316, %EqWith.facet.2d8 [concrete]
// CHECK:STDOUT:   %bool.as.EqWith.impl.Equal.type: type = fn_type @bool.as.EqWith.impl.Equal [concrete]
// CHECK:STDOUT:   %bool.as.EqWith.impl.Equal: %bool.as.EqWith.impl.Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %bool.as.EqWith.impl.Equal.bound.1d9: <bound method> = bound_method %false, %bool.as.EqWith.impl.Equal [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.d17: <witness> = impl_witness imports.%Copy.impl_witness_table.99c [concrete]
// CHECK:STDOUT:   %Copy.facet.ed3: %Copy.type = facet_value bool, (%Copy.impl_witness.d17) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.8ad: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.ed3) [concrete]
// CHECK:STDOUT:   %.690: type = fn_type_with_self_type %Copy.WithSelf.Op.type.8ad, %Copy.facet.ed3 [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.bound.69d: <bound method> = bound_method %false, %bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %bool.as.EqWith.impl.Equal.bound.97c: <bound method> = bound_method %true, %bool.as.EqWith.impl.Equal [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.bound.139: <bound method> = bound_method %true, %bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.a4d: %bool.as.EqWith.impl.Equal.type = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.EqWith.impl.Equal]
// CHECK:STDOUT:   %Core.import_ref.a82a = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.4f9 = impl_witness_table (%Core.import_ref.a4d, %Core.import_ref.a82a), @bool.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.613: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.99c = impl_witness_table (%Core.import_ref.613), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %IsTrue.decl: %IsTrue.type = fn_decl @IsTrue [concrete = constants.%IsTrue] {
// CHECK:STDOUT:     %b.param_patt: %pattern_type.831 = value_param_pattern [concrete = constants.%b.param_patt]
// CHECK:STDOUT:     %b.patt: %pattern_type.831 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.d80]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc15_23.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc15_23.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc15_23.2: Core.Form = init_form %.loc15_23.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %b.param: bool = value_param call_param0
// CHECK:STDOUT:     %.loc15_14: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %b: bool = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param1
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsTrue(%b.param: bool) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.ref: bool = name_ref b, %b
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt.loc17: %pattern_type.831 = expr_pattern %false.loc17_10 [concrete] in {
// CHECK:STDOUT:       %false.loc17_10: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %false.loc17_10: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   %impl.elem0.loc17_16: %.bd3 = impl_witness_access constants.%EqWith.impl_witness.da9, element0 [concrete = constants.%bool.as.EqWith.impl.Equal]
// CHECK:STDOUT:   %bound_method.loc17_16: <bound method> = bound_method %false.loc17_10, %impl.elem0.loc17_16 [concrete = constants.%bool.as.EqWith.impl.Equal.bound.1d9]
// CHECK:STDOUT:   %bool.as.EqWith.impl.Equal.call.loc17: init bool = call %bound_method.loc17_16(%false.loc17_10, %b.ref)
// CHECK:STDOUT:   %.loc17_16.1: bool = value_of_initializer %bool.as.EqWith.impl.Equal.call.loc17
// CHECK:STDOUT:   %.loc17_16.2: bool = converted %bool.as.EqWith.impl.Equal.call.loc17, %.loc17_16.1
// CHECK:STDOUT:   if %.loc17_16.2 br !match.case.then.loc17 else br !match.case.else.loc17
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc17:
// CHECK:STDOUT:   %false.loc17_28: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   %impl.elem0.loc17_28: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc17_28: <bound method> = bound_method %false.loc17_28, %impl.elem0.loc17_28 [concrete = constants.%bool.as.Copy.impl.Op.bound.69d]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call.loc17: init bool = call %bound_method.loc17_28(%false.loc17_28) [concrete = constants.%false]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call.loc17
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc17:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt.loc18: %pattern_type.831 = expr_pattern %true.loc18_10 [concrete] in {
// CHECK:STDOUT:       %true.loc18_10: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %true.loc18_10: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %impl.elem0.loc18_15: %.bd3 = impl_witness_access constants.%EqWith.impl_witness.da9, element0 [concrete = constants.%bool.as.EqWith.impl.Equal]
// CHECK:STDOUT:   %bound_method.loc18_15: <bound method> = bound_method %true.loc18_10, %impl.elem0.loc18_15 [concrete = constants.%bool.as.EqWith.impl.Equal.bound.97c]
// CHECK:STDOUT:   %bool.as.EqWith.impl.Equal.call.loc18: init bool = call %bound_method.loc18_15(%true.loc18_10, %b.ref)
// CHECK:STDOUT:   %.loc18_15.1: bool = value_of_initializer %bool.as.EqWith.impl.Equal.call.loc18
// CHECK:STDOUT:   %.loc18_15.2: bool = converted %bool.as.EqWith.impl.Equal.call.loc18, %.loc18_15.1
// CHECK:STDOUT:   if %.loc18_15.2 br !match.case.then.loc18 else br !match.case.else.loc18
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc18:
// CHECK:STDOUT:   %true.loc18_27: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %impl.elem0.loc18_27: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc18_27: <bound method> = bound_method %true.loc18_27, %impl.elem0.loc18_27 [concrete = constants.%bool.as.Copy.impl.Op.bound.139]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call.loc18: init bool = call %bound_method.loc18_27(%true.loc18_27) [concrete = constants.%true]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call.loc18
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc18:
// CHECK:STDOUT:   br !match.case.then.loc18
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
