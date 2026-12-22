// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/for_range.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/for_range.carbon

// --- range_param.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Sum[template T: type](a: T) -> i32 {
  var s: i32 = 0;
  for (x: i32 in a) {
    s += x;
  }
  return s;
}
//@dump-sem-ir-end

// --- range_param_called_array.carbon
library "[[@TEST_NAME]]";

fn Sum[template T: type](a: T) -> i32 {
  var s: i32 = 0;
  for (x: i32 in a) {
    s += x;
  }
  return s;
}

fn Use(a: array(i32, 3)) -> i32 {
  return Sum(a);
}

// --- range_member_array.carbon
library "[[@TEST_NAME]]";

class W {
  var a: array(i32, 3);
}

fn F[template T: type](w: T) -> i32 {
  var s: i32 = 0;
  for (e: i32 in w.a) {
    s += e;
  }
  return s;
}

fn Use(w: W) -> i32 {
  return F(w);
}

// --- range_core_range.carbon
library "[[@TEST_NAME]]";

class W {
  var n: i32;
}

fn Count[template T: type](w: T) -> i32 {
  var s: i32 = 0;
  for (x: i32 in Core.Range(w.n)) {
    s += x;
  }
  return s;
}

fn Use(w: W) -> i32 {
  return Count(w);
}

// --- range_dependent_bound.carbon
library "[[@TEST_NAME]]";

fn Sum(template N: i32, a: array(i32, N)) -> i32 {
  var s: i32 = 0;
  for (x: i32 in a) {
    s += x;
  }
  return s;
}

fn Use(a: array(i32, 3)) -> i32 {
  return Sum(3, a);
}

// CHECK:STDOUT: --- range_param.carbon = $range_param
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.9a587c.1: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %a.param_patt: %pattern_type.51d1c4.1 = value_param_pattern [template]
// CHECK:STDOUT:   %a.patt: %pattern_type.51d1c4.1 = wrapper_binding_pattern a, %a.param_patt [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Sum.type: type = fn_type @Sum [concrete]
// CHECK:STDOUT:   %Sum: %Sum.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.944: <witness> = require_complete_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.d94 = ref_binding_pattern s [concrete]
// CHECK:STDOUT:   %s.var_patt: %pattern_type.d94 = var_pattern %s.patt [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.2: type = class_type @Int, @Int(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.08a: type = facet_type <@IntFitsIn, @IntFitsIn(%Int.d4bbe0.2) & @AnyInt> [symbolic]
// CHECK:STDOUT:   %From.170: %facet_type.08a = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.386: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%To, %From.170) [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.85a: %From.as_type.as.ImplicitAs.impl.Convert.type.386 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.type.0ee: type = fn_type @Int.as.AnyInt.impl.AsInt, @Int.as.AnyInt.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.497: %Int.as.AnyInt.impl.AsInt.type.0ee = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %x.patt.16f: %pattern_type.d94 = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Iterate.assoc_type: type = assoc_entity_type @Iterate [concrete]
// CHECK:STDOUT:   %assoc2: %Iterate.assoc_type = assoc_entity element2, imports.%Core.import_ref.8d1 [concrete]
// CHECK:STDOUT:   %.8cb5e6.1: type = type_of_inst @Sum.%.loc6_19.28 [template]
// CHECK:STDOUT:   %.c234ea.1: %.8cb5e6.1 = splice_inst @Sum.%.loc6_19.28 [template]
// CHECK:STDOUT:   %.57c: type = type_of_inst @Sum.%.loc6_19.31 [template]
// CHECK:STDOUT:   %.e63: %.57c = splice_inst @Sum.%.loc6_19.31 [template]
// CHECK:STDOUT:   %require_complete.a7a: <witness> = require_complete_type %.57c [template]
// CHECK:STDOUT:   %tuple.type.f7a: type = tuple_type (<instruction>) [concrete]
// CHECK:STDOUT:   %.13d: %.57c = splice_inst @Sum.%tuple.elem0 [template]
// CHECK:STDOUT:   %assoc3: %Iterate.assoc_type = assoc_entity element3, imports.%Core.import_ref.fcf [concrete]
// CHECK:STDOUT:   %.8cb5e6.2: type = type_of_inst @Sum.%.loc6_19.36 [template]
// CHECK:STDOUT:   %.c234ea.2: %.8cb5e6.2 = splice_inst @Sum.%.loc6_19.36 [template]
// CHECK:STDOUT:   %.8e7: type = type_of_inst @Sum.%.loc6_19.39 [template]
// CHECK:STDOUT:   %.c2e: %.8e7 = splice_inst @Sum.%.loc6_19.39 [template]
// CHECK:STDOUT:   %require_complete.80c: <witness> = require_complete_type %.8e7 [template]
// CHECK:STDOUT:   %.1ff: %.8e7 = splice_inst @Sum.%.loc6_19.42 [template]
// CHECK:STDOUT:   %.c99: type = type_of_inst @Sum.%.loc6_19.44 [template]
// CHECK:STDOUT:   %.f7f: %.c99 = splice_inst @Sum.%.loc6_19.44 [template]
// CHECK:STDOUT:   %.5ee: type = type_of_inst @Sum.%.loc6_19.47 [template]
// CHECK:STDOUT:   %.711: %.5ee = splice_inst @Sum.%.loc6_19.47 [template]
// CHECK:STDOUT:   %.498: bool = splice_inst @Sum.%.loc6_19.50 [template]
// CHECK:STDOUT:   %.776: %empty_tuple.type = splice_inst @Sum.%.loc6_19.52 [template]
// CHECK:STDOUT:   %.1c3: type = type_of_inst @Sum.%.loc6_19.54 [template]
// CHECK:STDOUT:   %.3a7: %.1c3 = splice_inst @Sum.%.loc6_19.54 [template]
// CHECK:STDOUT:   %.c54: type = type_of_inst @Sum.%.loc6_19.57 [template]
// CHECK:STDOUT:   %.424: %.c54 = splice_inst @Sum.%.loc6_19.57 [template]
// CHECK:STDOUT:   %.232: %i32 = splice_inst @Sum.%.loc6_19.60 [template]
// CHECK:STDOUT:   %AddAssignWith.type.1ad: type = facet_type <@AddAssignWith, @AddAssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.81c7d0.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %U.f16: %ImplicitAs.type.81c7d0.2 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.93140c.1: type = fn_type @Int.as.AddAssignWith.impl.Op.1, @Int.as.AddAssignWith.impl(%N, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.75e08e.1: %Int.as.AddAssignWith.impl.Op.type.93140c.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.93140c.2: type = fn_type @Int.as.AddAssignWith.impl.Op.2, @Int.as.AddAssignWith.impl(%N, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.75e08e.2: %Int.as.AddAssignWith.impl.Op.type.93140c.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.0f0: type = facet_type <@IntFitsIn, @IntFitsIn(%i32) & @AnyInt> [concrete]
// CHECK:STDOUT:   %custom_witness.633: <witness> = custom_witness (), @IntFitsIn, @IntFitsIn(%i32) [concrete]
// CHECK:STDOUT:   %AnyInt.impl_witness.83b: <witness> = impl_witness imports.%AnyInt.impl_witness_table, @Int.as.AnyInt.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.0f0 = facet_value %i32, (%custom_witness.633, %AnyInt.impl_witness.83b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.943: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.8f1, @From.as_type.as.ImplicitAs.impl(%int_32, %facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.c18: %ImplicitAs.type.6b0 = facet_value %i32, (%ImplicitAs.impl_witness.943) [concrete]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.95a: <witness> = impl_witness imports.%AddAssignWith.impl_witness_table, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.c18) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.d53: %AddAssignWith.type.1ad = facet_value %i32, (%AddAssignWith.impl_witness.95a) [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.313: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%i32, %AddAssignWith.facet.d53) [concrete]
// CHECK:STDOUT:   %.316: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.313, %AddAssignWith.facet.d53 [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.47f4e6.1: type = fn_type @Int.as.AddAssignWith.impl.Op.2, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.c18) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.bff4f9.1: %Int.as.AddAssignWith.impl.Op.type.47f4e6.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.47f4e6.2: type = fn_type @Int.as.AddAssignWith.impl.Op.1, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.c18) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.bff4f9.2: %Int.as.AddAssignWith.impl.Op.type.47f4e6.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.ec28e6.1: <specific function> = specific_function %Int.as.AddAssignWith.impl.Op.bff4f9.2, @Int.as.AddAssignWith.impl.Op.1(%int_32, %ImplicitAs.facet.c18) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.ec28e6.2: <specific function> = specific_function %Int.as.AddAssignWith.impl.Op.bff4f9.1, @Int.as.AddAssignWith.impl.Op.2(%int_32, %ImplicitAs.facet.c18) [concrete]
// CHECK:STDOUT:   %.6d7: %empty_tuple.type = splice_inst @Sum.%.loc6_19.62 [template]
// CHECK:STDOUT:   %.f43: %empty_tuple.type = splice_inst @Sum.%.loc6_19.64 [template]
// CHECK:STDOUT:   %.dd0: %empty_tuple.type = splice_inst @Sum.%.loc6_19.66 [template]
// CHECK:STDOUT:   %.3c8: type = type_of_inst @Sum.%.loc6_19.68 [template]
// CHECK:STDOUT:   %.209: %.3c8 = splice_inst @Sum.%.loc6_19.68 [template]
// CHECK:STDOUT:   %.70e: %empty_tuple.type = splice_inst @Sum.%.loc6_19.71 [template]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc5_3.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.046: %Destroy.type = facet_value %i32, (%custom_witness.b80ef6.2, %DestroyImpl.impl_witness.077) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.import_ref.39b: @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert.type (%From.as_type.as.ImplicitAs.impl.Convert.type.386) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert (constants.%From.as_type.as.ImplicitAs.impl.Convert.85a)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.8f1 = impl_witness_table (%Core.import_ref.39b), @From.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.47b: Core.IntLiteral = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%N (constants.%N)]
// CHECK:STDOUT:   %Core.import_ref.323: @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt.type (%Int.as.AnyInt.impl.AsInt.type.0ee) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt (constants.%Int.as.AnyInt.impl.AsInt.497)]
// CHECK:STDOUT:   %AnyInt.impl_witness_table = impl_witness_table (%Core.import_ref.47b, %Core.import_ref.323), @Int.as.AnyInt.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.8d1 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.fcf = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.b25: @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.type.2 (%Int.as.AddAssignWith.impl.Op.type.93140c.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.2 (constants.%Int.as.AddAssignWith.impl.Op.75e08e.1)]
// CHECK:STDOUT:   %AddAssignWith.impl_witness_table = impl_witness_table (%Core.import_ref.b25), @Int.as.AddAssignWith.impl [concrete]
// CHECK:STDOUT:   %Core.Op.da0: @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.type.1 (%Int.as.AddAssignWith.impl.Op.type.93140c.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.1 (constants.%Int.as.AddAssignWith.impl.Op.75e08e.2)]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Sum.decl: %Sum.type = fn_decl @Sum [concrete = constants.%Sum] {
// CHECK:STDOUT:     %T.patt.loc4_18.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc4_18.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:     %a.param_patt.loc4_27.1: @Sum.%pattern_type (%pattern_type.51d1c4.1) = value_param_pattern [template = %a.param_patt.loc4_27.2 (constants.%a.param_patt)]
// CHECK:STDOUT:     %a.patt.loc4_27.1: @Sum.%pattern_type (%pattern_type.51d1c4.1) = wrapper_binding_pattern a, %a.param_patt.loc4_27.1 [template = %a.patt.loc4_27.2 (constants.%a.patt)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc4 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc4: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc4_35: Core.Form = init_form %i32.loc4 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %.loc4_20.1: type = splice_block %.loc4_20.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc4_20.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc4_18.2: type = symbolic_binding T, 0, template [template = %T.loc4_18.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %a.param: @Sum.%T.loc4_18.1 (%T.67db0b.1) = value_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc4_18.2 [template = %T.loc4_18.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %a: @Sum.%T.loc4_18.1 (%T.67db0b.1) = wrapper_binding a, %a.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Sum(%T.loc4_18.2: type) {
// CHECK:STDOUT:   %T.patt.loc4_18.2: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc4_18.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:   %T.loc4_18.1: type = symbolic_binding T, 0, template [template = %T.loc4_18.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc4_18.1 [template = %pattern_type (constants.%pattern_type.51d1c4.1)]
// CHECK:STDOUT:   %a.param_patt.loc4_27.2: @Sum.%pattern_type (%pattern_type.51d1c4.1) = value_param_pattern [template = %a.param_patt.loc4_27.2 (constants.%a.param_patt)]
// CHECK:STDOUT:   %a.patt.loc4_27.2: @Sum.%pattern_type (%pattern_type.51d1c4.1) = wrapper_binding_pattern a, %a.param_patt.loc4_27.2 [template = %a.patt.loc4_27.2 (constants.%a.patt)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc4: <witness> = require_complete_type %T.loc4_18.1 [template = %require_complete.loc4 (constants.%require_complete.944)]
// CHECK:STDOUT:   %.loc6_19.28: <instruction> = compound_member_access_action %a.ref, constants.%assoc2 [template]
// CHECK:STDOUT:   %.loc6_19.29: type = type_of_inst %.loc6_19.28 [template = %.loc6_19.29 (constants.%.8cb5e6.1)]
// CHECK:STDOUT:   %.loc6_19.30: @Sum.%.loc6_19.29 (%.8cb5e6.1) = splice_inst %.loc6_19.28 [template = %.loc6_19.30 (constants.%.c234ea.1)]
// CHECK:STDOUT:   %.loc6_19.31: <instruction> = call_action (%.loc6_19.2), true [template]
// CHECK:STDOUT:   %.loc6_19.32: type = type_of_inst %.loc6_19.31 [template = %.loc6_19.32 (constants.%.57c)]
// CHECK:STDOUT:   %.loc6_19.33: @Sum.%.loc6_19.32 (%.57c) = splice_inst %.loc6_19.31 [template = %.loc6_19.33 (constants.%.e63)]
// CHECK:STDOUT:   %require_complete.loc6_19.1: <witness> = require_complete_type %.loc6_19.32 [template = %require_complete.loc6_19.1 (constants.%require_complete.a7a)]
// CHECK:STDOUT:   %.loc6_19.34: %tuple.type.f7a = initialize_action %.loc6_19.4, %.loc6_19.32, %var, none, false [template]
// CHECK:STDOUT:   %tuple.elem0: <instruction> = tuple_access %.loc6_19.34, element0 [template]
// CHECK:STDOUT:   %.loc6_19.35: @Sum.%.loc6_19.32 (%.57c) = splice_inst %tuple.elem0 [template = %.loc6_19.35 (constants.%.13d)]
// CHECK:STDOUT:   %.loc6_19.36: <instruction> = compound_member_access_action %a.ref, constants.%assoc3 [template]
// CHECK:STDOUT:   %.loc6_19.37: type = type_of_inst %.loc6_19.36 [template = %.loc6_19.37 (constants.%.8cb5e6.2)]
// CHECK:STDOUT:   %.loc6_19.38: @Sum.%.loc6_19.37 (%.8cb5e6.2) = splice_inst %.loc6_19.36 [template = %.loc6_19.38 (constants.%.c234ea.2)]
// CHECK:STDOUT:   %.loc6_19.39: <instruction> = call_action (%.loc6_19.7, %var), true [template]
// CHECK:STDOUT:   %.loc6_19.40: type = type_of_inst %.loc6_19.39 [template = %.loc6_19.40 (constants.%.8e7)]
// CHECK:STDOUT:   %.loc6_19.41: @Sum.%.loc6_19.40 (%.8e7) = splice_inst %.loc6_19.39 [template = %.loc6_19.41 (constants.%.c2e)]
// CHECK:STDOUT:   %require_complete.loc6_19.2: <witness> = require_complete_type %.loc6_19.40 [template = %require_complete.loc6_19.2 (constants.%require_complete.80c)]
// CHECK:STDOUT:   %.loc6_19.42: <instruction> = convert_to_category_action %.loc6_19.9, element2 [template]
// CHECK:STDOUT:   %.loc6_19.43: @Sum.%.loc6_19.40 (%.8e7) = splice_inst %.loc6_19.42 [template = %.loc6_19.43 (constants.%.1ff)]
// CHECK:STDOUT:   %.loc6_19.44: <instruction> = access_member_action %.loc6_19.10, HasValue [template]
// CHECK:STDOUT:   %.loc6_19.45: type = type_of_inst %.loc6_19.44 [template = %.loc6_19.45 (constants.%.c99)]
// CHECK:STDOUT:   %.loc6_19.46: @Sum.%.loc6_19.45 (%.c99) = splice_inst %.loc6_19.44 [template = %.loc6_19.46 (constants.%.f7f)]
// CHECK:STDOUT:   %.loc6_19.47: <instruction> = call_action (%.loc6_19.12), false [template]
// CHECK:STDOUT:   %.loc6_19.48: type = type_of_inst %.loc6_19.47 [template = %.loc6_19.48 (constants.%.5ee)]
// CHECK:STDOUT:   %.loc6_19.49: @Sum.%.loc6_19.48 (%.5ee) = splice_inst %.loc6_19.47 [template = %.loc6_19.49 (constants.%.711)]
// CHECK:STDOUT:   %.loc6_19.50: <instruction> = convert_to_value_action %.loc6_19.14, bool [template]
// CHECK:STDOUT:   %.loc6_19.51: bool = splice_inst %.loc6_19.50 [template = %.loc6_19.51 (constants.%.498)]
// CHECK:STDOUT:   %.loc6_19.52: <instruction> = destroy_temporaries_action (%.loc6_19.50, %.loc6_19.47, %.loc6_19.44), invalid [template]
// CHECK:STDOUT:   %.loc6_19.53: %empty_tuple.type = splice_inst %.loc6_19.52 [template = %.loc6_19.53 (constants.%.776)]
// CHECK:STDOUT:   %.loc6_19.54: <instruction> = access_member_action %.loc6_19.10, Get [template]
// CHECK:STDOUT:   %.loc6_19.55: type = type_of_inst %.loc6_19.54 [template = %.loc6_19.55 (constants.%.1c3)]
// CHECK:STDOUT:   %.loc6_19.56: @Sum.%.loc6_19.55 (%.1c3) = splice_inst %.loc6_19.54 [template = %.loc6_19.56 (constants.%.3a7)]
// CHECK:STDOUT:   %.loc6_19.57: <instruction> = call_action (%.loc6_19.18), false [template]
// CHECK:STDOUT:   %.loc6_19.58: type = type_of_inst %.loc6_19.57 [template = %.loc6_19.58 (constants.%.c54)]
// CHECK:STDOUT:   %.loc6_19.59: @Sum.%.loc6_19.58 (%.c54) = splice_inst %.loc6_19.57 [template = %.loc6_19.59 (constants.%.424)]
// CHECK:STDOUT:   %.loc6_19.60: <instruction> = convert_to_value_action %.loc6_19.20, constants.%i32 [template]
// CHECK:STDOUT:   %.loc6_19.61: %i32 = splice_inst %.loc6_19.60 [template = %.loc6_19.61 (constants.%.232)]
// CHECK:STDOUT:   %.loc6_19.62: <instruction> = destroy_temporaries_action (%.loc6_19.60, %.loc6_19.57, %.loc6_19.54), invalid [template]
// CHECK:STDOUT:   %.loc6_19.63: %empty_tuple.type = splice_inst %.loc6_19.62 [template = %.loc6_19.63 (constants.%.6d7)]
// CHECK:STDOUT:   %.loc6_19.64: <instruction> = destroy_temporaries_action (%.loc6_19.42, %.loc6_19.39, %.loc6_19.36), invalid [template]
// CHECK:STDOUT:   %.loc6_19.65: %empty_tuple.type = splice_inst %.loc6_19.64 [template = %.loc6_19.65 (constants.%.f43)]
// CHECK:STDOUT:   %.loc6_19.66: <instruction> = destroy_temporaries_action (%.loc6_19.42, %.loc6_19.39, %.loc6_19.36, %.loc6_19.34), invalid [template]
// CHECK:STDOUT:   %.loc6_19.67: %empty_tuple.type = splice_inst %.loc6_19.66 [template = %.loc6_19.67 (constants.%.dd0)]
// CHECK:STDOUT:   %.loc6_19.68: <instruction> = call_action (constants.%SelfDestruct, %var), true [template]
// CHECK:STDOUT:   %.loc6_19.69: type = type_of_inst %.loc6_19.68 [template = %.loc6_19.69 (constants.%.3c8)]
// CHECK:STDOUT:   %.loc6_19.70: @Sum.%.loc6_19.69 (%.3c8) = splice_inst %.loc6_19.68 [template = %.loc6_19.70 (constants.%.209)]
// CHECK:STDOUT:   %.loc6_19.71: <instruction> = destroy_temporaries_action (%.loc6_19.31, %.loc6_19.28), invalid [template]
// CHECK:STDOUT:   %.loc6_19.72: %empty_tuple.type = splice_inst %.loc6_19.71 [template = %.loc6_19.72 (constants.%.70e)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @Sum.%T.loc4_18.1 (%T.67db0b.1)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %s.var: ref %i32 = var_storage %s.var_patt
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc5: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:     %bound_method.loc5_3.1: <bound method> = bound_method %int_0, %impl.elem0.loc5 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:     %specific_fn.loc5: <specific function> = specific_function %impl.elem0.loc5, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc5_3.2: <bound method> = bound_method %int_0, %specific_fn.loc5 [concrete = constants.%bound_method]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc5_3.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %.loc5_3.1: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.753]
// CHECK:STDOUT:     assign %s.var, %.loc5_3.1
// CHECK:STDOUT:     %i32.loc5: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %s: ref %i32 = wrapper_binding s, %s.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %s.patt: %pattern_type.d94 = ref_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:       %s.var_patt: %pattern_type.d94 = var_pattern %s.patt [concrete = constants.%s.var_patt]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %x.patt: %pattern_type.d94 = value_binding_pattern x [concrete = constants.%x.patt.16f]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a.ref: @Sum.%T.loc4_18.1 (%T.67db0b.1) = name_ref a, %a
// CHECK:STDOUT:     %.loc6_19.1: type = type_of_inst %.loc6_19.28 [template = %.loc6_19.29 (constants.%.8cb5e6.1)]
// CHECK:STDOUT:     %.loc6_19.2: @Sum.%.loc6_19.29 (%.8cb5e6.1) = splice_inst %.loc6_19.28 [template = %.loc6_19.30 (constants.%.c234ea.1)]
// CHECK:STDOUT:     %.loc6_19.3: type = type_of_inst %.loc6_19.31 [template = %.loc6_19.32 (constants.%.57c)]
// CHECK:STDOUT:     %.loc6_19.4: @Sum.%.loc6_19.32 (%.57c) = splice_inst %.loc6_19.31 [template = %.loc6_19.33 (constants.%.e63)]
// CHECK:STDOUT:     %var: ref @Sum.%.loc6_19.32 (%.57c) = var_storage invalid
// CHECK:STDOUT:     %.loc6_19.5: @Sum.%.loc6_19.32 (%.57c) = splice_inst %tuple.elem0 [template = %.loc6_19.35 (constants.%.13d)]
// CHECK:STDOUT:     assign %var, %.loc6_19.5
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %.loc6_19.6: type = type_of_inst %.loc6_19.36 [template = %.loc6_19.37 (constants.%.8cb5e6.2)]
// CHECK:STDOUT:     %.loc6_19.7: @Sum.%.loc6_19.37 (%.8cb5e6.2) = splice_inst %.loc6_19.36 [template = %.loc6_19.38 (constants.%.c234ea.2)]
// CHECK:STDOUT:     %.loc6_19.8: type = type_of_inst %.loc6_19.39 [template = %.loc6_19.40 (constants.%.8e7)]
// CHECK:STDOUT:     %.loc6_19.9: @Sum.%.loc6_19.40 (%.8e7) = splice_inst %.loc6_19.39 [template = %.loc6_19.41 (constants.%.c2e)]
// CHECK:STDOUT:     %.loc6_19.10: @Sum.%.loc6_19.40 (%.8e7) = splice_inst %.loc6_19.42 [template = %.loc6_19.43 (constants.%.1ff)]
// CHECK:STDOUT:     %.loc6_19.11: type = type_of_inst %.loc6_19.44 [template = %.loc6_19.45 (constants.%.c99)]
// CHECK:STDOUT:     %.loc6_19.12: @Sum.%.loc6_19.45 (%.c99) = splice_inst %.loc6_19.44 [template = %.loc6_19.46 (constants.%.f7f)]
// CHECK:STDOUT:     %.loc6_19.13: type = type_of_inst %.loc6_19.47 [template = %.loc6_19.48 (constants.%.5ee)]
// CHECK:STDOUT:     %.loc6_19.14: @Sum.%.loc6_19.48 (%.5ee) = splice_inst %.loc6_19.47 [template = %.loc6_19.49 (constants.%.711)]
// CHECK:STDOUT:     %.loc6_19.15: bool = splice_inst %.loc6_19.50 [template = %.loc6_19.51 (constants.%.498)]
// CHECK:STDOUT:     %.loc6_19.16: %empty_tuple.type = splice_inst %.loc6_19.52 [template = %.loc6_19.53 (constants.%.776)]
// CHECK:STDOUT:     if %.loc6_19.15 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc6_19.17: type = type_of_inst %.loc6_19.54 [template = %.loc6_19.55 (constants.%.1c3)]
// CHECK:STDOUT:     %.loc6_19.18: @Sum.%.loc6_19.55 (%.1c3) = splice_inst %.loc6_19.54 [template = %.loc6_19.56 (constants.%.3a7)]
// CHECK:STDOUT:     %.loc6_19.19: type = type_of_inst %.loc6_19.57 [template = %.loc6_19.58 (constants.%.c54)]
// CHECK:STDOUT:     %.loc6_19.20: @Sum.%.loc6_19.58 (%.c54) = splice_inst %.loc6_19.57 [template = %.loc6_19.59 (constants.%.424)]
// CHECK:STDOUT:     %.loc6_19.21: %i32 = splice_inst %.loc6_19.60 [template = %.loc6_19.61 (constants.%.232)]
// CHECK:STDOUT:     %i32.loc6: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %x: %i32 = wrapper_binding x, %.loc6_19.21
// CHECK:STDOUT:     %s.ref.loc7: ref %i32 = name_ref s, %s
// CHECK:STDOUT:     %x.ref: %i32 = name_ref x, %x
// CHECK:STDOUT:     %impl.elem0.loc7: %.316 = impl_witness_access constants.%AddAssignWith.impl_witness.95a, element0 [concrete = constants.%Int.as.AddAssignWith.impl.Op.bff4f9.2]
// CHECK:STDOUT:     %bound_method.loc7_7.1: <bound method> = bound_method %s.ref.loc7, %impl.elem0.loc7
// CHECK:STDOUT:     %specific_fn.loc7: <specific function> = specific_function %impl.elem0.loc7, @Int.as.AddAssignWith.impl.Op.1(constants.%int_32, constants.%ImplicitAs.facet.c18) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.ec28e6.1]
// CHECK:STDOUT:     %bound_method.loc7_7.2: <bound method> = bound_method %s.ref.loc7, %specific_fn.loc7
// CHECK:STDOUT:     %.loc7: %Int.as.AddAssignWith.impl.Op.type.47f4e6.1 = specific_constant imports.%Core.Op.da0, @Int.as.AddAssignWith.impl(constants.%int_32, constants.%ImplicitAs.facet.c18) [concrete = constants.%Int.as.AddAssignWith.impl.Op.bff4f9.1]
// CHECK:STDOUT:     %Op.ref: %Int.as.AddAssignWith.impl.Op.type.47f4e6.1 = name_ref Op, %.loc7 [concrete = constants.%Int.as.AddAssignWith.impl.Op.bff4f9.1]
// CHECK:STDOUT:     %Int.as.AddAssignWith.impl.Op.bound: <bound method> = bound_method %s.ref.loc7, %Op.ref
// CHECK:STDOUT:     %Int.as.AddAssignWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddAssignWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.c18) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.ec28e6.2]
// CHECK:STDOUT:     %bound_method.loc7_7.3: <bound method> = bound_method %s.ref.loc7, %Int.as.AddAssignWith.impl.Op.specific_fn
// CHECK:STDOUT:     %Int.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc7_7.3(%s.ref.loc7, %x.ref)
// CHECK:STDOUT:     %.loc6_19.22: %empty_tuple.type = splice_inst %.loc6_19.62 [template = %.loc6_19.63 (constants.%.6d7)]
// CHECK:STDOUT:     %.loc6_19.23: %empty_tuple.type = splice_inst %.loc6_19.64 [template = %.loc6_19.65 (constants.%.f43)]
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %.loc6_19.24: %empty_tuple.type = splice_inst %.loc6_19.66 [template = %.loc6_19.67 (constants.%.dd0)]
// CHECK:STDOUT:     %.loc6_19.25: type = type_of_inst %.loc6_19.68 [template = %.loc6_19.69 (constants.%.3c8)]
// CHECK:STDOUT:     %.loc6_19.26: @Sum.%.loc6_19.69 (%.3c8) = splice_inst %.loc6_19.68 [template = %.loc6_19.70 (constants.%.209)]
// CHECK:STDOUT:     %.loc6_19.27: %empty_tuple.type = splice_inst %.loc6_19.71 [template = %.loc6_19.72 (constants.%.70e)]
// CHECK:STDOUT:     %s.ref.loc9: ref %i32 = name_ref s, %s
// CHECK:STDOUT:     %.loc9: %i32 = acquire_value %s.ref.loc9
// CHECK:STDOUT:     %impl.elem0.loc9: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:     %bound_method.loc9_10.1: <bound method> = bound_method %.loc9, %impl.elem0.loc9
// CHECK:STDOUT:     %specific_fn.loc9: <specific function> = specific_function %impl.elem0.loc9, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc9_10.2: <bound method> = bound_method %.loc9, %specific_fn.loc9
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc9_10.2(%.loc9)
// CHECK:STDOUT:     %Destroy.facet.loc5_3.1: %Destroy.type = facet_value constants.%i32, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.077) [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:     %.loc5_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc5_3.1 [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:     %Destroy.facet.loc5_3.2: %Destroy.type = facet_value constants.%i32, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.077) [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:     %.loc5_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc5_3.2 [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%s.var)
// CHECK:STDOUT:     return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Sum(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc4_18.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc4_18.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %a.param_patt.loc4_27.2 => constants.%a.param_patt
// CHECK:STDOUT:   %a.patt.loc4_27.2 => constants.%a.patt
// CHECK:STDOUT: }
// CHECK:STDOUT:
