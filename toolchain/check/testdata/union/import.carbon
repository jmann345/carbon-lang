// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/union/import.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/union/import.carbon

// An imported union keeps `is_union` and its `custom_layout_type`
// representation, so designated initialization, field access and copy work
// across the import.

// --- lib.carbon
library "[[@TEST_NAME]]";

union IntOrBytes {
  var word: i32;
  var bytes: array(i8, 4);
}

fn Read(u: IntOrBytes) -> i32 { return u.word; }

// --- use.carbon
library "[[@TEST_NAME]]";

import library "lib";

//@dump-sem-ir-begin
fn Use() -> i32 {
  var v: IntOrBytes = {.word = 5};
  var w: IntOrBytes = v;
  w.bytes[0] = 1;
  return Read(w) + w.word;
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- use.carbon = $use
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N.fe9) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %IntOrBytes: type = class_type @IntOrBytes [concrete]
// CHECK:STDOUT:   %int_4: Core.IntLiteral = int_value 4 [concrete]
// CHECK:STDOUT:   %int_8: Core.IntLiteral = int_value 8 [concrete]
// CHECK:STDOUT:   %i8: type = class_type @Int, @Int(%int_8) [concrete]
// CHECK:STDOUT:   %Array.8d9: type = class_type @Array, @Array(%i8, %int_4) [concrete]
// CHECK:STDOUT:   %.f8f: type = custom_layout_type {size=4, align=4, .word@0: %i32, .bytes@0: %Array.8d9} [concrete]
// CHECK:STDOUT:   %pattern_type.970: type = pattern_type %IntOrBytes [concrete]
// CHECK:STDOUT:   %v.patt: %pattern_type.970 = ref_binding_pattern v [concrete]
// CHECK:STDOUT:   %v.var_patt: %pattern_type.970 = var_pattern %v.patt [concrete]
// CHECK:STDOUT:   %int_5.64b: Core.IntLiteral = int_value 5 [concrete]
// CHECK:STDOUT:   %struct_type.word: type = struct_type {.word: Core.IntLiteral} [concrete]
// CHECK:STDOUT:   %struct: %struct_type.word = struct_value (%int_5.64b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f65: <bound method> = bound_method %int_5.64b, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.ab2: <bound method> = bound_method %int_5.64b, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_5.708: %i32 = int_value 5 [concrete]
// CHECK:STDOUT:   %w.patt: %pattern_type.970 = ref_binding_pattern w [concrete]
// CHECK:STDOUT:   %w.var_patt: %pattern_type.970 = var_pattern %w.patt [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.b97: %Copy.type = facet_value %IntOrBytes, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.be6: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.b97) [concrete]
// CHECK:STDOUT:   %.eca: type = fn_type_with_self_type %Copy.WithSelf.Op.type.be6, %Copy.facet.b97 [concrete]
// CHECK:STDOUT:   %IntOrBytes.elem.5fa: type = unbound_element_type %IntOrBytes, %Array.8d9 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.036: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %AssignWith.type.93f: type = facet_type <@AssignWith, @AssignWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.81c7d0.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %U.f16: %ImplicitAs.type.81c7d0.2 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.fc5cf0.1: type = fn_type @Int.as.AssignWith.impl.Op.2, @Int.as.AssignWith.impl.43c(%N.fe9, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.00da66.1: %Int.as.AssignWith.impl.Op.type.fc5cf0.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.fc5cf0.2: type = fn_type @Int.as.AssignWith.impl.Op.3, @Int.as.AssignWith.impl.43c(%N.fe9, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.00da66.2: %Int.as.AssignWith.impl.Op.type.fc5cf0.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.38b: type = facet_type <@ImplicitAs, @ImplicitAs(%i8)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.549: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.da5: %ImplicitAs.type.38b = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.549) [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.4d7: <witness> = impl_witness imports.%AssignWith.impl_witness_table.f64, @Int.as.AssignWith.impl.43c(%int_8, %ImplicitAs.facet.da5) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.da0: %AssignWith.type.93f = facet_value %i8, (%AssignWith.impl_witness.4d7) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.b1b: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(Core.IntLiteral, %AssignWith.facet.da0) [concrete]
// CHECK:STDOUT:   %.2f6: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.b1b, %AssignWith.facet.da0 [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.b8600b.1: type = fn_type @Int.as.AssignWith.impl.Op.3, @Int.as.AssignWith.impl.43c(%int_8, %ImplicitAs.facet.da5) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.8fb5fe.1: %Int.as.AssignWith.impl.Op.type.b8600b.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.b8600b.2: type = fn_type @Int.as.AssignWith.impl.Op.2, @Int.as.AssignWith.impl.43c(%int_8, %ImplicitAs.facet.da5) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.8fb5fe.2: %Int.as.AssignWith.impl.Op.type.b8600b.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.51a0ba.1: <specific function> = specific_function %Int.as.AssignWith.impl.Op.8fb5fe.2, @Int.as.AssignWith.impl.Op.2(%int_8, %ImplicitAs.facet.da5) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.51a0ba.2: <specific function> = specific_function %Int.as.AssignWith.impl.Op.8fb5fe.1, @Int.as.AssignWith.impl.Op.3(%int_8, %ImplicitAs.facet.da5) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3d7: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i8, %ImplicitAs.facet.da5) [concrete]
// CHECK:STDOUT:   %.4c5: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3d7, %ImplicitAs.facet.da5 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.173: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.fae: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.173 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.20f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.fae [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.aec: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.fae, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_8) [concrete]
// CHECK:STDOUT:   %bound_method.e78: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.aec [concrete]
// CHECK:STDOUT:   %int_1.2eb: %i8 = int_value 1 [concrete]
// CHECK:STDOUT:   %Read.type: type = fn_type @Read [concrete]
// CHECK:STDOUT:   %Read: %Read.type = struct_value () [concrete]
// CHECK:STDOUT:   %IntOrBytes.elem.589: type = unbound_element_type %IntOrBytes, %i32 [concrete]
// CHECK:STDOUT:   %AddWith.type.ff2: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.543: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.9b8: %Int.as.AddWith.impl.Op.type.543 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.d3a: <witness> = impl_witness imports.%AddWith.impl_witness_table.174, @Int.as.AddWith.impl.d0c(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.06d: %AddWith.type.ff2 = facet_value %i32, (%AddWith.impl_witness.d3a) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.590: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.06d) [concrete]
// CHECK:STDOUT:   %.abe: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.590, %AddWith.facet.06d [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.e40: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.f9e: %Int.as.AddWith.impl.Op.type.e40 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.3df: <specific function> = specific_function %Int.as.AddWith.impl.Op.f9e, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc8_3.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc8_3.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc8_3.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.df9: %SubobjectDestroy.type = facet_value %i8, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d3c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.df9) [concrete]
// CHECK:STDOUT:   %Destroy.facet.444: %Destroy.type = facet_value %i8, (%DestroyImpl.impl_witness.d3c, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc8_3.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.5: %SubobjectDestroy.WithSelf.Op.type.6870fd.5 = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a08: %SubobjectDestroy.type = facet_value %Array.8d9, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.024: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a08) [concrete]
// CHECK:STDOUT:   %Destroy.facet.8c9: %Destroy.type = facet_value %Array.8d9, (%DestroyImpl.impl_witness.024, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.365: %SubobjectDestroy.type = facet_value %IntOrBytes, (%custom_witness.b80ef6.5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1f9: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.365) [concrete]
// CHECK:STDOUT:   %Destroy.facet.9a9: %Destroy.type = facet_value %IntOrBytes, (%DestroyImpl.impl_witness.1f9, %custom_witness.b80ef6.5) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.IntOrBytes: type = import_ref Main//lib, IntOrBytes, loaded [concrete = constants.%IntOrBytes]
// CHECK:STDOUT:   %Main.Read: %Read.type = import_ref Main//lib, Read, loaded [concrete = constants.%Read]
// CHECK:STDOUT:   %Main.import_ref.c92: %IntOrBytes.elem.589 = import_ref Main//lib, loc4_11, loaded [concrete = %field_decl.5f3]
// CHECK:STDOUT:   %Main.import_ref.b637: %IntOrBytes.elem.5fa = import_ref Main//lib, loc5_12, loaded [concrete = %field_decl.3b5]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Main.import_ref.497 = import_ref Main//lib, loc5_25, unloaded
// CHECK:STDOUT:   %field_decl.3b5: %IntOrBytes.elem.5fa = field_decl bytes, element1, %Main.import_ref.497 in [concrete] {}
// CHECK:STDOUT:   %Core.import_ref.b28: @Int.as.AssignWith.impl.43c.%Int.as.AssignWith.impl.Op.type.2 (%Int.as.AssignWith.impl.Op.type.fc5cf0.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.43c.%Int.as.AssignWith.impl.Op.2 (constants.%Int.as.AssignWith.impl.Op.00da66.1)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.f64 = impl_witness_table (%Core.import_ref.b28), @Int.as.AssignWith.impl.43c [concrete]
// CHECK:STDOUT:   %Core.Op.e1d: @Int.as.AssignWith.impl.43c.%Int.as.AssignWith.impl.Op.type.1 (%Int.as.AssignWith.impl.Op.type.fc5cf0.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AssignWith.impl.43c.%Int.as.AssignWith.impl.Op.1 (constants.%Int.as.AssignWith.impl.Op.00da66.2)]
// CHECK:STDOUT:   %Main.import_ref.736 = import_ref Main//lib, loc4_13, unloaded
// CHECK:STDOUT:   %field_decl.5f3: %IntOrBytes.elem.589 = field_decl word, element0, %Main.import_ref.736 in [concrete] {}
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.7d7: @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.543) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.9b8)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.174 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.7d7), @Int.as.AddWith.impl.d0c [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Use.decl: %Use.type = fn_decl @Use [concrete = constants.%Use] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc6: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %v.var: ref %IntOrBytes = var_storage %v.var_patt
// CHECK:STDOUT:   %int_5: Core.IntLiteral = int_value 5 [concrete = constants.%int_5.64b]
// CHECK:STDOUT:   %.loc7_33.1: %struct_type.word = struct_literal (%int_5) [concrete = constants.%struct]
// CHECK:STDOUT:   %impl.elem0.loc7: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc7_33.1: <bound method> = bound_method %int_5, %impl.elem0.loc7 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f65]
// CHECK:STDOUT:   %specific_fn.loc7: <specific function> = specific_function %impl.elem0.loc7, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc7_33.2: <bound method> = bound_method %int_5, %specific_fn.loc7 [concrete = constants.%bound_method.ab2]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc7: init %i32 = call %bound_method.loc7_33.2(%int_5) [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc7_33.2: init %i32 = converted %int_5, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc7 [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc7_33.3: ref %i32 = class_element_access %v.var, element0
// CHECK:STDOUT:   %.loc7_33.4: init %i32 to %.loc7_33.3 = in_place_init %.loc7_33.2 [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc7_33.5: init %IntOrBytes to %v.var = class_init (%.loc7_33.4)
// CHECK:STDOUT:   %.loc7_3.1: init %IntOrBytes = converted %.loc7_33.1, %.loc7_33.5
// CHECK:STDOUT:   assign %v.var, %.loc7_3.1
// CHECK:STDOUT:   %IntOrBytes.ref.loc7: type = name_ref IntOrBytes, imports.%Main.IntOrBytes [concrete = constants.%IntOrBytes]
// CHECK:STDOUT:   %v: ref %IntOrBytes = wrapper_binding v, %v.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.970 = ref_binding_pattern v [concrete = constants.%v.patt]
// CHECK:STDOUT:     %v.var_patt: %pattern_type.970 = var_pattern %v.patt [concrete = constants.%v.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %w.var: ref %IntOrBytes = var_storage %w.var_patt
// CHECK:STDOUT:   %v.ref: ref %IntOrBytes = name_ref v, %v
// CHECK:STDOUT:   %.loc8_23: %IntOrBytes = acquire_value %v.ref
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0.loc8: %.eca = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method.loc8: <bound method> = bound_method %.loc8_23, %impl.elem0.loc8
// CHECK:STDOUT:   %.loc8_3.1: ref %IntOrBytes = splice_block %w.var {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %IntOrBytes to %.loc8_3.1 = call %bound_method.loc8(%.loc8_23)
// CHECK:STDOUT:   assign %w.var, %Copy.WithSelf.Op.call
// CHECK:STDOUT:   %IntOrBytes.ref.loc8: type = name_ref IntOrBytes, imports.%Main.IntOrBytes [concrete = constants.%IntOrBytes]
// CHECK:STDOUT:   %w: ref %IntOrBytes = wrapper_binding w, %w.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %w.patt: %pattern_type.970 = ref_binding_pattern w [concrete = constants.%w.patt]
// CHECK:STDOUT:     %w.var_patt: %pattern_type.970 = var_pattern %w.patt [concrete = constants.%w.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %w.ref.loc9: ref %IntOrBytes = name_ref w, %w
// CHECK:STDOUT:   %bytes.ref: %IntOrBytes.elem.5fa = name_ref bytes, imports.%Main.import_ref.b637 [concrete = imports.%field_decl.3b5]
// CHECK:STDOUT:   %.loc9_4: ref %Array.8d9 = class_element_access %w.ref.loc9, element1
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc9_11: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc9_11.1: <bound method> = bound_method %int_0, %impl.elem0.loc9_11 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc9_11: <specific function> = specific_function %impl.elem0.loc9_11, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc9_11.2: <bound method> = bound_method %int_0, %specific_fn.loc9_11 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_11: init %i32 = call %bound_method.loc9_11.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc9_11.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_11 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc9_11.2: %i32 = converted %int_0, %.loc9_11.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc9_12: ref %i8 = array_index %.loc9_4, %.loc9_11.2
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc9_14: %.2f6 = impl_witness_access constants.%AssignWith.impl_witness.4d7, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.8fb5fe.2]
// CHECK:STDOUT:   %bound_method.loc9_14.1: <bound method> = bound_method %.loc9_12, %impl.elem0.loc9_14
// CHECK:STDOUT:   %specific_fn.loc9_14: <specific function> = specific_function %impl.elem0.loc9_14, @Int.as.AssignWith.impl.Op.2(constants.%int_8, constants.%ImplicitAs.facet.da5) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.51a0ba.1]
// CHECK:STDOUT:   %bound_method.loc9_14.2: <bound method> = bound_method %.loc9_12, %specific_fn.loc9_14
// CHECK:STDOUT:   %.loc9_14: %Int.as.AssignWith.impl.Op.type.b8600b.1 = specific_constant imports.%Core.Op.e1d, @Int.as.AssignWith.impl.43c(constants.%int_8, constants.%ImplicitAs.facet.da5) [concrete = constants.%Int.as.AssignWith.impl.Op.8fb5fe.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.AssignWith.impl.Op.type.b8600b.1 = name_ref Op, %.loc9_14 [concrete = constants.%Int.as.AssignWith.impl.Op.8fb5fe.1]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.bound: <bound method> = bound_method %.loc9_12, %Op.ref
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AssignWith.impl.Op.3(constants.%int_8, constants.%ImplicitAs.facet.da5) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.51a0ba.2]
// CHECK:STDOUT:   %bound_method.loc9_14.3: <bound method> = bound_method %.loc9_12, %Int.as.AssignWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc9_16: %.4c5 = impl_witness_access constants.%ImplicitAs.impl_witness.549, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.fae]
// CHECK:STDOUT:   %bound_method.loc9_16.1: <bound method> = bound_method %int_1, %impl.elem0.loc9_16 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.20f]
// CHECK:STDOUT:   %specific_fn.loc9_16: <specific function> = specific_function %impl.elem0.loc9_16, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.aec]
// CHECK:STDOUT:   %bound_method.loc9_16.2: <bound method> = bound_method %int_1, %specific_fn.loc9_16 [concrete = constants.%bound_method.e78]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_16: init %i8 = call %bound_method.loc9_16.2(%int_1) [concrete = constants.%int_1.2eb]
// CHECK:STDOUT:   %.loc9_16.1: %i8 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_16 [concrete = constants.%int_1.2eb]
// CHECK:STDOUT:   %.loc9_16.2: %i8 = converted %int_1, %.loc9_16.1 [concrete = constants.%int_1.2eb]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc9_14.3(%.loc9_12, %.loc9_16.2)
// CHECK:STDOUT:   %Read.ref: %Read.type = name_ref Read, imports.%Main.Read [concrete = constants.%Read]
// CHECK:STDOUT:   %w.ref.loc10_15: ref %IntOrBytes = name_ref w, %w
// CHECK:STDOUT:   %.loc10_15: %IntOrBytes = acquire_value %w.ref.loc10_15
// CHECK:STDOUT:   %Read.call: init %i32 = call %Read.ref(%.loc10_15)
// CHECK:STDOUT:   %w.ref.loc10_20: ref %IntOrBytes = name_ref w, %w
// CHECK:STDOUT:   %word.ref: %IntOrBytes.elem.589 = name_ref word, imports.%Main.import_ref.c92 [concrete = imports.%field_decl.5f3]
// CHECK:STDOUT:   %.loc10_21.1: ref %i32 = class_element_access %w.ref.loc10_20, element0
// CHECK:STDOUT:   %impl.elem1: %.abe = impl_witness_access constants.%AddWith.impl_witness.d3a, element1 [concrete = constants.%Int.as.AddWith.impl.Op.f9e]
// CHECK:STDOUT:   %bound_method.loc10_18.1: <bound method> = bound_method %Read.call, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc10: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.3df]
// CHECK:STDOUT:   %bound_method.loc10_18.2: <bound method> = bound_method %Read.call, %specific_fn.loc10
// CHECK:STDOUT:   %.loc10_16.1: %i32 = value_of_initializer %Read.call
// CHECK:STDOUT:   %.loc10_16.2: %i32 = converted %Read.call, %.loc10_16.1
// CHECK:STDOUT:   %.loc10_21.2: %i32 = acquire_value %.loc10_21.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc10_18.2(%.loc10_16.2, %.loc10_21.2)
// CHECK:STDOUT:   %Destroy.facet.loc8_3.1: %Destroy.type = facet_value constants.%IntOrBytes, (constants.%DestroyImpl.impl_witness.1f9, constants.%custom_witness.b80ef6.5) [concrete = constants.%Destroy.facet.9a9]
// CHECK:STDOUT:   %.loc8_3.2: %Destroy.type = converted constants.%IntOrBytes, %Destroy.facet.loc8_3.1 [concrete = constants.%Destroy.facet.9a9]
// CHECK:STDOUT:   %Destroy.facet.loc8_3.2: %Destroy.type = facet_value constants.%IntOrBytes, (constants.%DestroyImpl.impl_witness.1f9, constants.%custom_witness.b80ef6.5) [concrete = constants.%Destroy.facet.9a9]
// CHECK:STDOUT:   %.loc8_3.3: %Destroy.type = converted constants.%IntOrBytes, %Destroy.facet.loc8_3.2 [concrete = constants.%Destroy.facet.9a9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc8: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%w.var)
// CHECK:STDOUT:   %Destroy.facet.loc7_3.1: %Destroy.type = facet_value constants.%IntOrBytes, (constants.%DestroyImpl.impl_witness.1f9, constants.%custom_witness.b80ef6.5) [concrete = constants.%Destroy.facet.9a9]
// CHECK:STDOUT:   %.loc7_3.2: %Destroy.type = converted constants.%IntOrBytes, %Destroy.facet.loc7_3.1 [concrete = constants.%Destroy.facet.9a9]
// CHECK:STDOUT:   %Destroy.facet.loc7_3.2: %Destroy.type = facet_value constants.%IntOrBytes, (constants.%DestroyImpl.impl_witness.1f9, constants.%custom_witness.b80ef6.5) [concrete = constants.%Destroy.facet.9a9]
// CHECK:STDOUT:   %.loc7_3.3: %Destroy.type = converted constants.%IntOrBytes, %Destroy.facet.loc7_3.2 [concrete = constants.%Destroy.facet.9a9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc7: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%v.var)
// CHECK:STDOUT:   return %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.2(%self.param: ref %i8) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.3(%self.param: ref %Array.8d9) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3]
// CHECK:STDOUT:   %.loc8_3.1: ref %i8 = array_index %self.param, %int_3
// CHECK:STDOUT:   %Destroy.facet.loc8_3.1: %Destroy.type = facet_value constants.%i8, (constants.%DestroyImpl.impl_witness.d3c, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.444]
// CHECK:STDOUT:   %.loc8_3.2: %Destroy.type = converted constants.%i8, %Destroy.facet.loc8_3.1 [concrete = constants.%Destroy.facet.444]
// CHECK:STDOUT:   %Destroy.facet.loc8_3.2: %Destroy.type = facet_value constants.%i8, (constants.%DestroyImpl.impl_witness.d3c, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.444]
// CHECK:STDOUT:   %.loc8_3.3: %Destroy.type = converted constants.%i8, %Destroy.facet.loc8_3.2 [concrete = constants.%Destroy.facet.444]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc8_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc8_3.1)
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc8_3.4: ref %i8 = array_index %self.param, %int_2
// CHECK:STDOUT:   %Destroy.facet.loc8_3.3: %Destroy.type = facet_value constants.%i8, (constants.%DestroyImpl.impl_witness.d3c, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.444]
// CHECK:STDOUT:   %.loc8_3.5: %Destroy.type = converted constants.%i8, %Destroy.facet.loc8_3.3 [concrete = constants.%Destroy.facet.444]
// CHECK:STDOUT:   %Destroy.facet.loc8_3.4: %Destroy.type = facet_value constants.%i8, (constants.%DestroyImpl.impl_witness.d3c, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.444]
// CHECK:STDOUT:   %.loc8_3.6: %Destroy.type = converted constants.%i8, %Destroy.facet.loc8_3.4 [concrete = constants.%Destroy.facet.444]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc8_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc8_3.4)
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc8_3.7: ref %i8 = array_index %self.param, %int_1
// CHECK:STDOUT:   %Destroy.facet.loc8_3.5: %Destroy.type = facet_value constants.%i8, (constants.%DestroyImpl.impl_witness.d3c, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.444]
// CHECK:STDOUT:   %.loc8_3.8: %Destroy.type = converted constants.%i8, %Destroy.facet.loc8_3.5 [concrete = constants.%Destroy.facet.444]
// CHECK:STDOUT:   %Destroy.facet.loc8_3.6: %Destroy.type = facet_value constants.%i8, (constants.%DestroyImpl.impl_witness.d3c, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.444]
// CHECK:STDOUT:   %.loc8_3.9: %Destroy.type = converted constants.%i8, %Destroy.facet.loc8_3.6 [concrete = constants.%Destroy.facet.444]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc8_3.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc8_3.7)
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %.loc8_3.10: ref %i8 = array_index %self.param, %int_0
// CHECK:STDOUT:   %Destroy.facet.loc8_3.7: %Destroy.type = facet_value constants.%i8, (constants.%DestroyImpl.impl_witness.d3c, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.444]
// CHECK:STDOUT:   %.loc8_3.11: %Destroy.type = converted constants.%i8, %Destroy.facet.loc8_3.7 [concrete = constants.%Destroy.facet.444]
// CHECK:STDOUT:   %Destroy.facet.loc8_3.8: %Destroy.type = facet_value constants.%i8, (constants.%DestroyImpl.impl_witness.d3c, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.444]
// CHECK:STDOUT:   %.loc8_3.12: %Destroy.type = converted constants.%i8, %Destroy.facet.loc8_3.8 [concrete = constants.%Destroy.facet.444]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc8_3.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc8_3.10)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.4(%self.param: ref %.f8f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.5(%self.param: ref %IntOrBytes) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %bytes.ref: %IntOrBytes.elem.5fa = name_ref bytes, imports.%Main.import_ref.b637 [concrete = imports.%field_decl.3b5]
// CHECK:STDOUT:   %.loc8_3.1: ref %Array.8d9 = class_element_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc8_3.1: %Destroy.type = facet_value constants.%Array.8d9, (constants.%DestroyImpl.impl_witness.024, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.8c9]
// CHECK:STDOUT:   %.loc8_3.2: %Destroy.type = converted constants.%Array.8d9, %Destroy.facet.loc8_3.1 [concrete = constants.%Destroy.facet.8c9]
// CHECK:STDOUT:   %Destroy.facet.loc8_3.2: %Destroy.type = facet_value constants.%Array.8d9, (constants.%DestroyImpl.impl_witness.024, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.8c9]
// CHECK:STDOUT:   %.loc8_3.3: %Destroy.type = converted constants.%Array.8d9, %Destroy.facet.loc8_3.2 [concrete = constants.%Destroy.facet.8c9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc8_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc8_3.1)
// CHECK:STDOUT:   %word.ref: %IntOrBytes.elem.589 = name_ref word, imports.%Main.import_ref.c92 [concrete = imports.%field_decl.5f3]
// CHECK:STDOUT:   %.loc8_3.4: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc8_3.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc8_3.5: %Destroy.type = converted constants.%i32, %Destroy.facet.loc8_3.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc8_3.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc8_3.6: %Destroy.type = converted constants.%i32, %Destroy.facet.loc8_3.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc8_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc8_3.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
