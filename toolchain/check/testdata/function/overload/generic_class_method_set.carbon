// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/function/overload/generic_class_method_set.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/function/overload/generic_class_method_set.carbon

// An `overload fn` set declared inside a generic class (fork/overload/plan.md
// §1.B.5; D-OV-6 gate (ii) lifted at OV-2). The set's type records the class's
// self specific exactly as a member function's type does, and naming the set
// through `Box(i64)` substitutes that specific, so the bound set names the
// `Box(i64)` set value and each committed callee is a specific function of the
// selected member. The members are effectively non-generic within the
// specific: the enclosing specific supplies the class's bindings.
//
// Spelling per R3: the class parameter is `T: Core.Copy` (the plan's
// `T: type`) because `Make` copies its `t: T` parameter into the `tag` field,
// as toolchain/check/testdata/class/generic/member_type.carbon does.

// --- generic_class.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
class Box(T: Core.Copy) {
  var tag: T;
  var total: i32;
  fn Make(x: i32, t: T) -> Box(T) { return {.tag = t, .total = x}; }
  overload fn Add(ref self, n: i32) { self.total = self.total + n; }
  overload fn Add(ref self, b: bool) { if (b) { self.total = self.total + 100; } }
  fn Get(self) -> i32 { return self.total; }
}

fn Use() -> i32 {
  var b: Box(i64) = Box(i64).Make(1, 0 as i64);
  b.Add(1);
  b.Add(true);
  return b.Get();
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- generic_class.carbon = $generic_class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %pattern_type.e81: type = pattern_type %Copy.type [concrete]
// CHECK:STDOUT:   %T.patt.fe6: %pattern_type.e81 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.f84: %Copy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Box.type: type = parameterized_class_name_type @Box [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Box.generic: %Box.type = struct_value () [concrete]
// CHECK:STDOUT:   %Box.4f2: type = class_type @Box, @Box(%T.f84) [symbolic]
// CHECK:STDOUT:   %T.as_type.c1c: type = facet_access_type %T.f84 [symbolic]
// CHECK:STDOUT:   %require_complete.d83: <witness> = require_complete_type %T.as_type.c1c [symbolic]
// CHECK:STDOUT:   %pattern_type.2c66b4.2: type = pattern_type %T.as_type.c1c [symbolic]
// CHECK:STDOUT:   %Box.elem.2e7: type = unbound_element_type %Box.4f2, %T.as_type.c1c [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %Box.elem.72c: type = unbound_element_type %Box.4f2, %i32 [symbolic]
// CHECK:STDOUT:   %x.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt [concrete]
// CHECK:STDOUT:   %t.param_patt.adf: %pattern_type.2c66b4.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt.035: %pattern_type.2c66b4.2 = wrapper_binding_pattern t, %t.param_patt.adf [symbolic]
// CHECK:STDOUT:   %.95c: Core.Form = init_form %Box.4f2 [symbolic]
// CHECK:STDOUT:   %pattern_type.830: type = pattern_type %Box.4f2 [symbolic]
// CHECK:STDOUT:   %return.param_patt.b69: %pattern_type.830 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.8db: %pattern_type.830 = return_slot_pattern %return.param_patt.b69, %Box.4f2 [symbolic]
// CHECK:STDOUT:   %Box.Make.type.398: type = fn_type @Box.Make, @Box(%T.f84) [symbolic]
// CHECK:STDOUT:   %Box.Make.38e: %Box.Make.type.398 = struct_value () [symbolic]
// CHECK:STDOUT:   %self.param_patt.729: %pattern_type.830 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.a77be: %pattern_type.830 = wrapper_binding_pattern self, %self.param_patt.729 [symbolic]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %Box.Add.type.d87870.1: type = fn_type @Box.Add.loc9, @Box(%T.f84) [symbolic]
// CHECK:STDOUT:   %Box.Add.b94c3b.1: %Box.Add.type.d87870.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Box.Add.overload_set.type.f42: type = overload_set_type @Box.Add.overload_set, @Box(%T.f84) [symbolic]
// CHECK:STDOUT:   %Box.Add.overload_set.value.42b: %Box.Add.overload_set.type.f42 = overload_set_value @Box.Add.overload_set [symbolic]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %b.param_patt: %pattern_type.831 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.d80: %pattern_type.831 = wrapper_binding_pattern b, %b.param_patt [concrete]
// CHECK:STDOUT:   %Box.Add.type.d87870.2: type = fn_type @Box.Add.loc10, @Box(%T.f84) [symbolic]
// CHECK:STDOUT:   %Box.Add.b94c3b.2: %Box.Add.type.d87870.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %self.param_patt.885: %pattern_type.830 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.1cf: %pattern_type.830 = wrapper_binding_pattern self, %self.param_patt.885 [symbolic]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Box.Get.type.cb6: type = fn_type @Box.Get, @Box(%T.f84) [symbolic]
// CHECK:STDOUT:   %Box.Get.cc8: %Box.Get.type.cb6 = struct_value () [symbolic]
// CHECK:STDOUT:   %struct_type.tag.total.787: type = struct_type {.tag: %T.as_type.c1c, .total: %i32} [symbolic]
// CHECK:STDOUT:   %complete_type.434: <witness> = complete_type_witness %struct_type.tag.total.787 [symbolic]
// CHECK:STDOUT:   %require_complete.171: <witness> = require_complete_type %Box.4f2 [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.d9c: <witness> = lookup_impl_witness %T.f84, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.d2f9c3.2: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%T.f84) [symbolic]
// CHECK:STDOUT:   %.8bf: type = fn_type_with_self_type %Copy.WithSelf.Op.type.d2f9c3.2, %T.f84 [symbolic]
// CHECK:STDOUT:   %impl.elem0.bb5: %.8bf = impl_witness_access %Copy.lookup_impl_witness.d9c, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.2ac: <specific function> = specific_impl_function %impl.elem0.bb5, @Copy.WithSelf.Op(%T.f84) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn.f84: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.type.2ef: type = generic_interface_type @AddWith [concrete]
// CHECK:STDOUT:   %AddWith.generic: %AddWith.type.2ef = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.ff2: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.543: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.9b8: %Int.as.AddWith.impl.Op.type.543 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.81c7d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %U.f16: %ImplicitAs.type.81c7d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.ba6b2a.1: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.f3c(%N, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.c699ec.1: %Int.as.AddWith.impl.Op.type.ba6b2a.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.ba6b2a.2: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.f3c(%N, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.c699ec.2: %Int.as.AddWith.impl.Op.type.ba6b2a.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.type.195: type = facet_type <@AddWith, @AddWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.d3a: <witness> = impl_witness imports.%AddWith.impl_witness_table.174, @Int.as.AddWith.impl.d0c(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.06d: %AddWith.type.ff2 = facet_value %i32, (%AddWith.impl_witness.d3a) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.590: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.06d) [concrete]
// CHECK:STDOUT:   %.abe: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.590, %AddWith.facet.06d [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.e40: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.f9e: %Int.as.AddWith.impl.Op.type.e40 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.3df: <specific function> = specific_function %Int.as.AddWith.impl.Op.f9e, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.type.90a: type = generic_interface_type @AssignWith [concrete]
// CHECK:STDOUT:   %AssignWith.generic: %AssignWith.type.90a = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.type.3ba: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.ff6: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.2d9(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.4b3: %Int.as.AssignWith.impl.Op.type.ff6 = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.422: <witness> = impl_witness imports.%AssignWith.impl_witness_table.802, @Int.as.AssignWith.impl.2d9(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.17c: %AssignWith.type.3ba = facet_value %i32, (%AssignWith.impl_witness.422) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.d8c: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.17c) [concrete]
// CHECK:STDOUT:   %.529: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.d8c, %AssignWith.facet.17c [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.bc6: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.2d9(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.573: %Int.as.AssignWith.impl.Op.type.bc6 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.c40: <specific function> = specific_function %Int.as.AssignWith.impl.Op.573, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %int_100.44f: Core.IntLiteral = int_value 100 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.84c: <witness> = impl_witness imports.%AddWith.impl_witness_table.b4f, @Int.as.AddWith.impl.f3c(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %AddWith.facet.b3b: %AddWith.type.195 = facet_value %i32, (%AddWith.impl_witness.84c) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.98c: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(Core.IntLiteral, %AddWith.facet.b3b) [concrete]
// CHECK:STDOUT:   %.e3c: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.98c, %AddWith.facet.b3b [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.b5eb5d.1: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.f3c(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.6ce685.1: %Int.as.AddWith.impl.Op.type.b5eb5d.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.b5eb5d.2: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.f3c(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.6ce685.2: %Int.as.AddWith.impl.Op.type.b5eb5d.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.187e55.1: <specific function> = specific_function %Int.as.AddWith.impl.Op.6ce685.2, @Int.as.AddWith.impl.Op.2(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.187e55.2: <specific function> = specific_function %Int.as.AddWith.impl.Op.6ce685.1, @Int.as.AddWith.impl.Op.3(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.15d: <bound method> = bound_method %int_100.44f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.f85: <bound method> = bound_method %int_100.44f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_100.979: %i32 = int_value 100 [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.ecc: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.facet.85f: %Copy.type = facet_value %i64, (%Copy.impl_witness.ecc) [concrete]
// CHECK:STDOUT:   %Box.4de: type = class_type @Box, @Box(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %complete_type.4a1: <witness> = complete_type_witness %i64.builtin [concrete]
// CHECK:STDOUT:   %Box.elem.a94: type = unbound_element_type %Box.4de, %i64 [concrete]
// CHECK:STDOUT:   %Box.elem.26a: type = unbound_element_type %Box.4de, %i32 [concrete]
// CHECK:STDOUT:   %Box.Make.type.b45: type = fn_type @Box.Make, @Box(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %Box.Make.372: %Box.Make.type.b45 = struct_value () [concrete]
// CHECK:STDOUT:   %Box.Add.type.dd5da6.1: type = fn_type @Box.Add.loc9, @Box(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %Box.Add.cf0d6c.1: %Box.Add.type.dd5da6.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Box.Add.overload_set.type.723: type = overload_set_type @Box.Add.overload_set, @Box(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %Box.Add.overload_set.value.379: %Box.Add.overload_set.type.723 = overload_set_value @Box.Add.overload_set [concrete]
// CHECK:STDOUT:   %Box.Add.type.dd5da6.2: type = fn_type @Box.Add.loc10, @Box(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %Box.Add.cf0d6c.2: %Box.Add.type.dd5da6.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Box.Get.type.610: type = fn_type @Box.Get, @Box(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %Box.Get.be2: %Box.Get.type.610 = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.tag.total.f41: type = struct_type {.tag: %i64, .total: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.670: <witness> = complete_type_witness %struct_type.tag.total.f41 [concrete]
// CHECK:STDOUT:   %pattern_type.c37: type = pattern_type %Box.4de [concrete]
// CHECK:STDOUT:   %b.patt.0e1: %pattern_type.c37 = ref_binding_pattern b [concrete]
// CHECK:STDOUT:   %b.var_patt: %pattern_type.c37 = var_pattern %b.patt.0e1 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %As.type.116: type = generic_interface_type @As [concrete]
// CHECK:STDOUT:   %As.generic: %As.type.116 = struct_value () [concrete]
// CHECK:STDOUT:   %As.type.074: type = facet_type <@As, @As(%i64)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.396: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.753(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.84a: %Core.IntLiteral.as.As.impl.Convert.type.396 = struct_value () [symbolic]
// CHECK:STDOUT:   %As.impl_witness.c26: <witness> = impl_witness imports.%As.impl_witness_table.1c2, @Core.IntLiteral.as.As.impl.753(%int_64) [concrete]
// CHECK:STDOUT:   %As.facet: %As.type.074 = facet_value Core.IntLiteral, (%As.impl_witness.c26) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.851: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%i64, %As.facet) [concrete]
// CHECK:STDOUT:   %.0d9: type = fn_type_with_self_type %As.WithSelf.Convert.type.851, %As.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.3e7: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.753(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.4dc: %Core.IntLiteral.as.As.impl.Convert.type.3e7 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.As.impl.Convert.4dc [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.As.impl.Convert.4dc, @Core.IntLiteral.as.As.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method.0df: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %t.param_patt.31d: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.6ff: %pattern_type.c0e = wrapper_binding_pattern t, %t.param_patt.31d [concrete]
// CHECK:STDOUT:   %.842: Core.Form = init_form %Box.4de [concrete]
// CHECK:STDOUT:   %return.param_patt.2c4: %pattern_type.c37 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.046: %pattern_type.c37 = return_slot_pattern %return.param_patt.2c4, %Box.4de [concrete]
// CHECK:STDOUT:   %Box.Make.specific_fn: <specific function> = specific_function %Box.Make.372, @Box.Make(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.3bd: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %self.param_patt.10d: %pattern_type.c37 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.23d: %pattern_type.c37 = wrapper_binding_pattern self, %self.param_patt.10d [concrete]
// CHECK:STDOUT:   %Box.Add.specific_fn.838f55.1: <specific function> = specific_function %Box.Add.cf0d6c.1, @Box.Add.loc9(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %Box.Add.specific_fn.838f55.2: <specific function> = specific_function %Box.Add.cf0d6c.2, @Box.Add.loc10(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %self.param_patt.5ad: %pattern_type.c37 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.054: %pattern_type.c37 = wrapper_binding_pattern self, %self.param_patt.5ad [concrete]
// CHECK:STDOUT:   %Box.Get.specific_fn: <specific function> = specific_function %Box.Get.be2, @Box.Get(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_3.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_3.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.0fb: %SubobjectDestroy.type = facet_value %i64, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.92e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.0fb) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7f9: %Destroy.type = facet_value %i64, (%DestroyImpl.impl_witness.92e, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_3.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.590: %SubobjectDestroy.type = facet_value %Box.4de, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.659: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.590) [concrete]
// CHECK:STDOUT:   %Destroy.facet.2e6: %Destroy.type = facet_value %Box.4de, (%DestroyImpl.impl_witness.659, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.bb9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %.828: type = fn_type_with_self_type %Copy.WithSelf.Op.type.bb9, %Copy.facet.85f [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.92c: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.f9d: %Int.as.Copy.impl.Op.type.92c = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn.0e5: <specific function> = specific_function %Int.as.Copy.impl.Op.f9d, @Int.as.Copy.impl.Op(%int_64) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     .AddWith = %Core.AddWith
// CHECK:STDOUT:     .AssignWith = %Core.AssignWith
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .As = %Core.As
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.AddWith: %AddWith.type.2ef = import_ref Core//prelude/operators/arithmetic, AddWith, loaded [concrete = constants.%AddWith.generic]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.7d7: @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.543) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.9b8)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.174 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.7d7), @Int.as.AddWith.impl.d0c [concrete]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.b13: @Int.as.AddWith.impl.f3c.%Int.as.AddWith.impl.Op.type.2 (%Int.as.AddWith.impl.Op.type.ba6b2a.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.f3c.%Int.as.AddWith.impl.Op.2 (constants.%Int.as.AddWith.impl.Op.c699ec.1)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.b4f = impl_witness_table (%Core.import_ref.dcfa65.2, %Core.import_ref.b13), @Int.as.AddWith.impl.f3c [concrete]
// CHECK:STDOUT:   %Core.Op.a06: @Int.as.AddWith.impl.f3c.%Int.as.AddWith.impl.Op.type.1 (%Int.as.AddWith.impl.Op.type.ba6b2a.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddWith.impl.f3c.%Int.as.AddWith.impl.Op.1 (constants.%Int.as.AddWith.impl.Op.c699ec.2)]
// CHECK:STDOUT:   %Core.AssignWith: %AssignWith.type.90a = import_ref Core//prelude/operators/assign, AssignWith, loaded [concrete = constants.%AssignWith.generic]
// CHECK:STDOUT:   %Core.import_ref.3b9: @Int.as.AssignWith.impl.2d9.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.ff6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.2d9.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.4b3)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.802 = impl_witness_table (%Core.import_ref.3b9), @Int.as.AssignWith.impl.2d9 [concrete]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.As: %As.type.116 = import_ref Core//prelude/operators/as, As, loaded [concrete = constants.%As.generic]
// CHECK:STDOUT:   %Core.import_ref.9e0: @Core.IntLiteral.as.As.impl.753.%Core.IntLiteral.as.As.impl.Convert.type (%Core.IntLiteral.as.As.impl.Convert.type.396) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.As.impl.753.%Core.IntLiteral.as.As.impl.Convert (constants.%Core.IntLiteral.as.As.impl.Convert.84a)]
// CHECK:STDOUT:   %As.impl_witness_table.1c2 = impl_witness_table (%Core.import_ref.9e0), @Core.IntLiteral.as.As.impl.753 [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Box.decl: %Box.type = class_decl @Box [concrete = constants.%Box.generic] {
// CHECK:STDOUT:     %T.patt.loc5_12.1: %pattern_type.e81 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_12.2 (constants.%T.patt.fe6)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc5: type = splice_block %Copy.ref [concrete = constants.%Copy.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc5_12.2: %Copy.type = symbolic_binding T, 0 [symbolic = %T.loc5_12.1 (constants.%T.f84)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Use.decl: %Use.type = fn_decl @Use [concrete = constants.%Use] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc14: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @Box(%T.loc5_12.2: %Copy.type) {
// CHECK:STDOUT:   %T.patt.loc5_12.2: %pattern_type.e81 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_12.2 (constants.%T.patt.fe6)]
// CHECK:STDOUT:   %T.loc5_12.1: %Copy.type = symbolic_binding T, 0 [symbolic = %T.loc5_12.1 (constants.%T.f84)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.loc6_12.2: type = facet_access_type %T.loc5_12.1 [symbolic = %T.as_type.loc6_12.2 (constants.%T.as_type.c1c)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.as_type.loc6_12.2 [symbolic = %require_complete (constants.%require_complete.d83)]
// CHECK:STDOUT:   %Box: type = class_type @Box, @Box(%T.loc5_12.1) [symbolic = %Box (constants.%Box.4f2)]
// CHECK:STDOUT:   %Box.elem.loc6: type = unbound_element_type %Box, %T.as_type.loc6_12.2 [symbolic = %Box.elem.loc6 (constants.%Box.elem.2e7)]
// CHECK:STDOUT:   %Box.elem.loc7: type = unbound_element_type %Box, constants.%i32 [symbolic = %Box.elem.loc7 (constants.%Box.elem.72c)]
// CHECK:STDOUT:   %Box.Make.type: type = fn_type @Box.Make, @Box(%T.loc5_12.1) [symbolic = %Box.Make.type (constants.%Box.Make.type.398)]
// CHECK:STDOUT:   %Box.Make: @Box.%Box.Make.type (%Box.Make.type.398) = struct_value () [symbolic = %Box.Make (constants.%Box.Make.38e)]
// CHECK:STDOUT:   %Box.Add.type.loc9: type = fn_type @Box.Add.loc9, @Box(%T.loc5_12.1) [symbolic = %Box.Add.type.loc9 (constants.%Box.Add.type.d87870.1)]
// CHECK:STDOUT:   %Box.Add.loc9: @Box.%Box.Add.type.loc9 (%Box.Add.type.d87870.1) = struct_value () [symbolic = %Box.Add.loc9 (constants.%Box.Add.b94c3b.1)]
// CHECK:STDOUT:   %Box.Add.overload_set.type: type = overload_set_type @Box.Add.overload_set, @Box(%T.loc5_12.1) [symbolic = %Box.Add.overload_set.type (constants.%Box.Add.overload_set.type.f42)]
// CHECK:STDOUT:   %Box.Add.overload_set.value.loc9_37.2: @Box.%Box.Add.overload_set.type (%Box.Add.overload_set.type.f42) = overload_set_value @Box.Add.overload_set [symbolic = %Box.Add.overload_set.value.loc9_37.2 (constants.%Box.Add.overload_set.value.42b)]
// CHECK:STDOUT:   %Box.Add.type.loc10: type = fn_type @Box.Add.loc10, @Box(%T.loc5_12.1) [symbolic = %Box.Add.type.loc10 (constants.%Box.Add.type.d87870.2)]
// CHECK:STDOUT:   %Box.Add.loc10: @Box.%Box.Add.type.loc10 (%Box.Add.type.d87870.2) = struct_value () [symbolic = %Box.Add.loc10 (constants.%Box.Add.b94c3b.2)]
// CHECK:STDOUT:   %Box.Get.type: type = fn_type @Box.Get, @Box(%T.loc5_12.1) [symbolic = %Box.Get.type (constants.%Box.Get.type.cb6)]
// CHECK:STDOUT:   %Box.Get: @Box.%Box.Get.type (%Box.Get.type.cb6) = struct_value () [symbolic = %Box.Get (constants.%Box.Get.cc8)]
// CHECK:STDOUT:   %struct_type.tag.total: type = struct_type {.tag: @Box.%T.as_type.loc6_12.2 (%T.as_type.c1c), .total: %i32} [symbolic = %struct_type.tag.total (constants.%struct_type.tag.total.787)]
// CHECK:STDOUT:   %complete_type.loc12_1.2: <witness> = complete_type_witness %struct_type.tag.total [symbolic = %complete_type.loc12_1.2 (constants.%complete_type.434)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %field_decl.loc6: @Box.%Box.elem.loc6 (%Box.elem.2e7) = field_decl tag, element0, %.loc6 in [concrete] {
// CHECK:STDOUT:       %T.ref: %Copy.type = name_ref T, %T.loc5_12.2 [symbolic = %T.loc5_12.1 (constants.%T.f84)]
// CHECK:STDOUT:       %T.as_type.loc6_12.1: type = facet_access_type %T.ref [symbolic = %T.as_type.loc6_12.2 (constants.%T.as_type.c1c)]
// CHECK:STDOUT:       %.loc6: type = converted %T.ref, %T.as_type.loc6_12.1 [symbolic = %T.as_type.loc6_12.2 (constants.%T.as_type.c1c)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %field_decl.loc7: @Box.%Box.elem.loc7 (%Box.elem.72c) = field_decl total, element1, %i32 in [concrete] {
// CHECK:STDOUT:       %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Box.Make.decl: @Box.%Box.Make.type (%Box.Make.type.398) = fn_decl @Box.Make [symbolic = @Box.%Box.Make (constants.%Box.Make.38e)] {
// CHECK:STDOUT:       %x.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%x.param_patt]
// CHECK:STDOUT:       %x.patt: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt [concrete = constants.%x.patt.0f7]
// CHECK:STDOUT:       %t.param_patt.loc8_20.1: @Box.Make.%pattern_type.loc8_20 (%pattern_type.2c66b4.2) = value_param_pattern [symbolic = %t.param_patt.loc8_20.2 (constants.%t.param_patt.adf)]
// CHECK:STDOUT:       %t.patt.loc8_20.1: @Box.Make.%pattern_type.loc8_20 (%pattern_type.2c66b4.2) = wrapper_binding_pattern t, %t.param_patt.loc8_20.1 [symbolic = %t.patt.loc8_20.2 (constants.%t.patt.035)]
// CHECK:STDOUT:       %return.param_patt.loc8_33.1: @Box.Make.%pattern_type.loc8_33 (%pattern_type.830) = out_param_pattern [symbolic = %return.param_patt.loc8_33.2 (constants.%return.param_patt.b69)]
// CHECK:STDOUT:       %return.patt.loc8_25.1: @Box.Make.%pattern_type.loc8_33 (%pattern_type.830) = return_slot_pattern %return.param_patt.loc8_33.1, %Box.loc8_33.2 [symbolic = %return.patt.loc8_25.2 (constants.%return.patt.8db)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %Box.ref: %Box.type = name_ref Box, file.%Box.decl [concrete = constants.%Box.generic]
// CHECK:STDOUT:       %.loc8_32: %Copy.type = specific_constant @Box.%T.loc5_12.2, @Box(constants.%T.f84) [symbolic = %T (constants.%T.f84)]
// CHECK:STDOUT:       %T.ref.loc8_32: %Copy.type = name_ref T, %.loc8_32 [symbolic = %T (constants.%T.f84)]
// CHECK:STDOUT:       %Box.loc8_33.2: type = class_type @Box, @Box(constants.%T.f84) [symbolic = %Box.loc8_33.1 (constants.%Box.4f2)]
// CHECK:STDOUT:       %.loc8_33.2: Core.Form = init_form %Box.loc8_33.2 [symbolic = %.loc8_33.1 (constants.%.95c)]
// CHECK:STDOUT:       %x.param: %i32 = value_param call_param0
// CHECK:STDOUT:       %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %x: %i32 = wrapper_binding x, %x.param
// CHECK:STDOUT:       %t.param: @Box.Make.%T.as_type.loc8_22.1 (%T.as_type.c1c) = value_param call_param1
// CHECK:STDOUT:       %.loc8_22.1: type = splice_block %.loc8_22.3 [symbolic = %T.as_type.loc8_22.1 (constants.%T.as_type.c1c)] {
// CHECK:STDOUT:         %.loc8_22.2: %Copy.type = specific_constant @Box.%T.loc5_12.2, @Box(constants.%T.f84) [symbolic = %T (constants.%T.f84)]
// CHECK:STDOUT:         %T.ref.loc8_22: %Copy.type = name_ref T, %.loc8_22.2 [symbolic = %T (constants.%T.f84)]
// CHECK:STDOUT:         %T.as_type.loc8_22.2: type = facet_access_type %T.ref.loc8_22 [symbolic = %T.as_type.loc8_22.1 (constants.%T.as_type.c1c)]
// CHECK:STDOUT:         %.loc8_22.3: type = converted %T.ref.loc8_22, %T.as_type.loc8_22.2 [symbolic = %T.as_type.loc8_22.1 (constants.%T.as_type.c1c)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %t: @Box.Make.%T.as_type.loc8_22.1 (%T.as_type.c1c) = wrapper_binding t, %t.param
// CHECK:STDOUT:       %return.param: ref @Box.Make.%Box.loc8_33.1 (%Box.4f2) = out_param call_param2
// CHECK:STDOUT:       %return: ref @Box.Make.%Box.loc8_33.1 (%Box.4f2) = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Box.Add.decl.loc9: @Box.%Box.Add.type.loc9 (%Box.Add.type.d87870.1) = fn_decl @Box.Add.loc9 [symbolic = @Box.%Box.Add.loc9 (constants.%Box.Add.b94c3b.1)] {
// CHECK:STDOUT:       %self.param_patt.loc9_23.1: @Box.Add.loc9.%pattern_type (%pattern_type.830) = ref_param_pattern [symbolic = %self.param_patt.loc9_23.2 (constants.%self.param_patt.729)]
// CHECK:STDOUT:       %self.patt.loc9_23.1: @Box.Add.loc9.%pattern_type (%pattern_type.830) = wrapper_binding_pattern self, %self.param_patt.loc9_23.1 [symbolic = %self.patt.loc9_23.2 (constants.%self.patt.a77be)]
// CHECK:STDOUT:       %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:       %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %self.param: ref @Box.Add.loc9.%Box (%Box.4f2) = ref_param call_param0
// CHECK:STDOUT:       %.loc9_23.1: type = splice_block %Self.ref [symbolic = %Box (constants.%Box.4f2)] {
// CHECK:STDOUT:         %.loc9_23.2: type = specific_constant constants.%Box.4f2, @Box(constants.%T.f84) [symbolic = %Box (constants.%Box.4f2)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc9_23.2 [symbolic = %Box (constants.%Box.4f2)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: ref @Box.Add.loc9.%Box (%Box.4f2) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %n.param: %i32 = value_param call_param1
// CHECK:STDOUT:       %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Box.Add.overload_set.value.loc9_37.1: @Box.%Box.Add.overload_set.type (%Box.Add.overload_set.type.f42) = overload_set_value @Box.Add.overload_set [symbolic = %Box.Add.overload_set.value.loc9_37.2 (constants.%Box.Add.overload_set.value.42b)]
// CHECK:STDOUT:     %Box.Add.decl.loc10: @Box.%Box.Add.type.loc10 (%Box.Add.type.d87870.2) = fn_decl @Box.Add.loc10 [symbolic = @Box.%Box.Add.loc10 (constants.%Box.Add.b94c3b.2)] {
// CHECK:STDOUT:       %self.param_patt.loc10_23.1: @Box.Add.loc10.%pattern_type (%pattern_type.830) = ref_param_pattern [symbolic = %self.param_patt.loc10_23.2 (constants.%self.param_patt.729)]
// CHECK:STDOUT:       %self.patt.loc10_23.1: @Box.Add.loc10.%pattern_type (%pattern_type.830) = wrapper_binding_pattern self, %self.param_patt.loc10_23.1 [symbolic = %self.patt.loc10_23.2 (constants.%self.patt.a77be)]
// CHECK:STDOUT:       %b.param_patt: %pattern_type.831 = value_param_pattern [concrete = constants.%b.param_patt]
// CHECK:STDOUT:       %b.patt: %pattern_type.831 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.d80]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %self.param: ref @Box.Add.loc10.%Box (%Box.4f2) = ref_param call_param0
// CHECK:STDOUT:       %.loc10_23.1: type = splice_block %Self.ref [symbolic = %Box (constants.%Box.4f2)] {
// CHECK:STDOUT:         %.loc10_23.2: type = specific_constant constants.%Box.4f2, @Box(constants.%T.f84) [symbolic = %Box (constants.%Box.4f2)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc10_23.2 [symbolic = %Box (constants.%Box.4f2)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: ref @Box.Add.loc10.%Box (%Box.4f2) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %b.param: bool = value_param call_param1
// CHECK:STDOUT:       %.loc10_32: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:       %b: bool = wrapper_binding b, %b.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Box.Get.decl: @Box.%Box.Get.type (%Box.Get.type.cb6) = fn_decl @Box.Get [symbolic = @Box.%Box.Get (constants.%Box.Get.cc8)] {
// CHECK:STDOUT:       %self.param_patt.loc11_10.1: @Box.Get.%pattern_type (%pattern_type.830) = value_param_pattern [symbolic = %self.param_patt.loc11_10.2 (constants.%self.param_patt.885)]
// CHECK:STDOUT:       %self.patt.loc11_10.1: @Box.Get.%pattern_type (%pattern_type.830) = wrapper_binding_pattern self, %self.param_patt.loc11_10.1 [symbolic = %self.patt.loc11_10.2 (constants.%self.patt.1cf)]
// CHECK:STDOUT:       %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:       %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %.loc11_19: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:       %self.param: @Box.Get.%Box (%Box.4f2) = value_param call_param0
// CHECK:STDOUT:       %.loc11_10.1: type = splice_block %Self.ref [symbolic = %Box (constants.%Box.4f2)] {
// CHECK:STDOUT:         %.loc11_10.2: type = specific_constant constants.%Box.4f2, @Box(constants.%T.f84) [symbolic = %Box (constants.%Box.4f2)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc11_10.2 [symbolic = %Box (constants.%Box.4f2)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @Box.Get.%Box (%Box.4f2) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:       %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %complete_type.loc12_1.1: <witness> = complete_type_witness constants.%struct_type.tag.total.787 [symbolic = %complete_type.loc12_1.2 (constants.%complete_type.434)]
// CHECK:STDOUT:     complete_type_witness = %complete_type.loc12_1.1
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%Box.4f2
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .tag = %field_decl.loc6
// CHECK:STDOUT:     .total = %field_decl.loc7
// CHECK:STDOUT:     .Box = <poisoned>
// CHECK:STDOUT:     .Make = %Box.Make.decl
// CHECK:STDOUT:     .Add = %Box.Add.overload_set.value.loc9_37.1
// CHECK:STDOUT:     .Get = %Box.Get.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Box.Make(@Box.%T.loc5_12.2: %Copy.type) {
// CHECK:STDOUT:   %T: %Copy.type = symbolic_binding T, 0 [symbolic = %T (constants.%T.f84)]
// CHECK:STDOUT:   %T.as_type.loc8_22.1: type = facet_access_type %T [symbolic = %T.as_type.loc8_22.1 (constants.%T.as_type.c1c)]
// CHECK:STDOUT:   %pattern_type.loc8_20: type = pattern_type %T.as_type.loc8_22.1 [symbolic = %pattern_type.loc8_20 (constants.%pattern_type.2c66b4.2)]
// CHECK:STDOUT:   %t.param_patt.loc8_20.2: @Box.Make.%pattern_type.loc8_20 (%pattern_type.2c66b4.2) = value_param_pattern [symbolic = %t.param_patt.loc8_20.2 (constants.%t.param_patt.adf)]
// CHECK:STDOUT:   %t.patt.loc8_20.2: @Box.Make.%pattern_type.loc8_20 (%pattern_type.2c66b4.2) = wrapper_binding_pattern t, %t.param_patt.loc8_20.2 [symbolic = %t.patt.loc8_20.2 (constants.%t.patt.035)]
// CHECK:STDOUT:   %Box.loc8_33.1: type = class_type @Box, @Box(%T) [symbolic = %Box.loc8_33.1 (constants.%Box.4f2)]
// CHECK:STDOUT:   %.loc8_33.1: Core.Form = init_form %Box.loc8_33.1 [symbolic = %.loc8_33.1 (constants.%.95c)]
// CHECK:STDOUT:   %pattern_type.loc8_33: type = pattern_type %Box.loc8_33.1 [symbolic = %pattern_type.loc8_33 (constants.%pattern_type.830)]
// CHECK:STDOUT:   %return.param_patt.loc8_33.2: @Box.Make.%pattern_type.loc8_33 (%pattern_type.830) = out_param_pattern [symbolic = %return.param_patt.loc8_33.2 (constants.%return.param_patt.b69)]
// CHECK:STDOUT:   %return.patt.loc8_25.2: @Box.Make.%pattern_type.loc8_33 (%pattern_type.830) = return_slot_pattern %return.param_patt.loc8_33.2, %Box.loc8_33.1 [symbolic = %return.patt.loc8_25.2 (constants.%return.patt.8db)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc8_20: <witness> = require_complete_type %T.as_type.loc8_22.1 [symbolic = %require_complete.loc8_20 (constants.%require_complete.d83)]
// CHECK:STDOUT:   %require_complete.loc8_25: <witness> = require_complete_type %Box.loc8_33.1 [symbolic = %require_complete.loc8_25 (constants.%require_complete.171)]
// CHECK:STDOUT:   %struct_type.tag.total: type = struct_type {.tag: @Box.Make.%T.as_type.loc8_22.1 (%T.as_type.c1c), .total: %i32} [symbolic = %struct_type.tag.total (constants.%struct_type.tag.total.787)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%T) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.d2f9c3.2)]
// CHECK:STDOUT:   %.loc8_52.3: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %T [symbolic = %.loc8_52.3 (constants.%.8bf)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %T, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.d9c)]
// CHECK:STDOUT:   %impl.elem0.loc8_52.2: @Box.Make.%.loc8_52.3 (%.8bf) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc8_52.2 (constants.%impl.elem0.bb5)]
// CHECK:STDOUT:   %specific_impl_fn.loc8_52.2: <specific function> = specific_impl_function %impl.elem0.loc8_52.2, @Copy.WithSelf.Op(%T) [symbolic = %specific_impl_fn.loc8_52.2 (constants.%specific_impl_fn.2ac)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: %i32, %t.param: @Box.Make.%T.as_type.loc8_22.1 (%T.as_type.c1c)) -> out %return.param: @Box.Make.%Box.loc8_33.1 (%Box.4f2) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %t.ref: @Box.Make.%T.as_type.loc8_22.1 (%T.as_type.c1c) = name_ref t, %t
// CHECK:STDOUT:     %x.ref: %i32 = name_ref x, %x
// CHECK:STDOUT:     %.loc8_65.1: @Box.Make.%struct_type.tag.total (%struct_type.tag.total.787) = struct_literal (%t.ref, %x.ref)
// CHECK:STDOUT:     %impl.elem0.loc8_52.1: @Box.Make.%.loc8_52.3 (%.8bf) = impl_witness_access constants.%Copy.lookup_impl_witness.d9c, element0 [symbolic = %impl.elem0.loc8_52.2 (constants.%impl.elem0.bb5)]
// CHECK:STDOUT:     %bound_method.loc8_52.1: <bound method> = bound_method %t.ref, %impl.elem0.loc8_52.1
// CHECK:STDOUT:     %.loc8_52.1: %Copy.type = converted constants.%T.as_type.c1c, constants.%T.f84 [symbolic = %T (constants.%T.f84)]
// CHECK:STDOUT:     %.loc8_52.2: %Copy.type = converted constants.%T.as_type.c1c, constants.%T.f84 [symbolic = %T (constants.%T.f84)]
// CHECK:STDOUT:     %specific_impl_fn.loc8_52.1: <specific function> = specific_impl_function %impl.elem0.loc8_52.1, @Copy.WithSelf.Op(constants.%T.f84) [symbolic = %specific_impl_fn.loc8_52.2 (constants.%specific_impl_fn.2ac)]
// CHECK:STDOUT:     %bound_method.loc8_52.2: <bound method> = bound_method %t.ref, %specific_impl_fn.loc8_52.1
// CHECK:STDOUT:     %.loc8_65.2: ref @Box.Make.%T.as_type.loc8_22.1 (%T.as_type.c1c) = class_element_access %return.param, element0
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @Box.Make.%T.as_type.loc8_22.1 (%T.as_type.c1c) to %.loc8_65.2 = call %bound_method.loc8_52.2(%t.ref)
// CHECK:STDOUT:     %.loc8_65.3: init @Box.Make.%T.as_type.loc8_22.1 (%T.as_type.c1c) to %.loc8_65.2 = in_place_init %Copy.WithSelf.Op.call
// CHECK:STDOUT:     %impl.elem0.loc8_64: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:     %bound_method.loc8_64.1: <bound method> = bound_method %x.ref, %impl.elem0.loc8_64
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0.loc8_64, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.f84]
// CHECK:STDOUT:     %bound_method.loc8_64.2: <bound method> = bound_method %x.ref, %specific_fn
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc8_64.2(%x.ref)
// CHECK:STDOUT:     %.loc8_65.4: ref %i32 = class_element_access %return.param, element1
// CHECK:STDOUT:     %.loc8_65.5: init %i32 to %.loc8_65.4 = in_place_init %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:     %.loc8_65.6: init @Box.Make.%Box.loc8_33.1 (%Box.4f2) to %return.param = class_init (%.loc8_65.3, %.loc8_65.5)
// CHECK:STDOUT:     %.loc8_66: init @Box.Make.%Box.loc8_33.1 (%Box.4f2) = converted %.loc8_65.1, %.loc8_65.6
// CHECK:STDOUT:     return %.loc8_66 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Box.Add.loc9(@Box.%T.loc5_12.2: %Copy.type) {
// CHECK:STDOUT:   %T: %Copy.type = symbolic_binding T, 0 [symbolic = %T (constants.%T.f84)]
// CHECK:STDOUT:   %Box: type = class_type @Box, @Box(%T) [symbolic = %Box (constants.%Box.4f2)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Box [symbolic = %pattern_type (constants.%pattern_type.830)]
// CHECK:STDOUT:   %self.param_patt.loc9_23.2: @Box.Add.loc9.%pattern_type (%pattern_type.830) = ref_param_pattern [symbolic = %self.param_patt.loc9_23.2 (constants.%self.param_patt.729)]
// CHECK:STDOUT:   %self.patt.loc9_23.2: @Box.Add.loc9.%pattern_type (%pattern_type.830) = wrapper_binding_pattern self, %self.param_patt.loc9_23.2 [symbolic = %self.patt.loc9_23.2 (constants.%self.patt.a77be)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Box [symbolic = %require_complete (constants.%require_complete.171)]
// CHECK:STDOUT:   %Box.elem: type = unbound_element_type %Box, constants.%i32 [symbolic = %Box.elem (constants.%Box.elem.72c)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: ref @Box.Add.loc9.%Box (%Box.4f2), %n.param: %i32) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %self.ref.loc9_39: ref @Box.Add.loc9.%Box (%Box.4f2) = name_ref self, %self
// CHECK:STDOUT:     %total.ref.loc9_43: @Box.Add.loc9.%Box.elem (%Box.elem.72c) = name_ref total, @Box.%field_decl.loc7 [concrete = @Box.%field_decl.loc7]
// CHECK:STDOUT:     %.loc9_43: ref %i32 = class_element_access %self.ref.loc9_39, element1
// CHECK:STDOUT:     %self.ref.loc9_52: ref @Box.Add.loc9.%Box (%Box.4f2) = name_ref self, %self
// CHECK:STDOUT:     %total.ref.loc9_56: @Box.Add.loc9.%Box.elem (%Box.elem.72c) = name_ref total, @Box.%field_decl.loc7 [concrete = @Box.%field_decl.loc7]
// CHECK:STDOUT:     %.loc9_56.1: ref %i32 = class_element_access %self.ref.loc9_52, element1
// CHECK:STDOUT:     %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:     %impl.elem1: %.abe = impl_witness_access constants.%AddWith.impl_witness.d3a, element1 [concrete = constants.%Int.as.AddWith.impl.Op.f9e]
// CHECK:STDOUT:     %bound_method.loc9_63.1: <bound method> = bound_method %.loc9_56.1, %impl.elem1
// CHECK:STDOUT:     %specific_fn.loc9_63: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.3df]
// CHECK:STDOUT:     %bound_method.loc9_63.2: <bound method> = bound_method %.loc9_56.1, %specific_fn.loc9_63
// CHECK:STDOUT:     %.loc9_56.2: %i32 = acquire_value %.loc9_56.1
// CHECK:STDOUT:     %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc9_63.2(%.loc9_56.2, %n.ref)
// CHECK:STDOUT:     %impl.elem0: %.529 = impl_witness_access constants.%AssignWith.impl_witness.422, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.573]
// CHECK:STDOUT:     %bound_method.loc9_50.1: <bound method> = bound_method %.loc9_43, %impl.elem0
// CHECK:STDOUT:     %specific_fn.loc9_50: <specific function> = specific_function %impl.elem0, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.c40]
// CHECK:STDOUT:     %bound_method.loc9_50.2: <bound method> = bound_method %.loc9_43, %specific_fn.loc9_50
// CHECK:STDOUT:     %.loc9_63.1: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:     %.loc9_63.2: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc9_63.1
// CHECK:STDOUT:     %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc9_50.2(%.loc9_43, %.loc9_63.2)
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Box.Add.loc10(@Box.%T.loc5_12.2: %Copy.type) {
// CHECK:STDOUT:   %T: %Copy.type = symbolic_binding T, 0 [symbolic = %T (constants.%T.f84)]
// CHECK:STDOUT:   %Box: type = class_type @Box, @Box(%T) [symbolic = %Box (constants.%Box.4f2)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Box [symbolic = %pattern_type (constants.%pattern_type.830)]
// CHECK:STDOUT:   %self.param_patt.loc10_23.2: @Box.Add.loc10.%pattern_type (%pattern_type.830) = ref_param_pattern [symbolic = %self.param_patt.loc10_23.2 (constants.%self.param_patt.729)]
// CHECK:STDOUT:   %self.patt.loc10_23.2: @Box.Add.loc10.%pattern_type (%pattern_type.830) = wrapper_binding_pattern self, %self.param_patt.loc10_23.2 [symbolic = %self.patt.loc10_23.2 (constants.%self.patt.a77be)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Box [symbolic = %require_complete (constants.%require_complete.171)]
// CHECK:STDOUT:   %Box.elem: type = unbound_element_type %Box, constants.%i32 [symbolic = %Box.elem (constants.%Box.elem.72c)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: ref @Box.Add.loc10.%Box (%Box.4f2), %b.param: bool) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %b.ref: bool = name_ref b, %b
// CHECK:STDOUT:     if %b.ref br !if.then else br !if.else
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.then:
// CHECK:STDOUT:     %self.ref.loc10_49: ref @Box.Add.loc10.%Box (%Box.4f2) = name_ref self, %self
// CHECK:STDOUT:     %total.ref.loc10_53: @Box.Add.loc10.%Box.elem (%Box.elem.72c) = name_ref total, @Box.%field_decl.loc7 [concrete = @Box.%field_decl.loc7]
// CHECK:STDOUT:     %.loc10_53: ref %i32 = class_element_access %self.ref.loc10_49, element1
// CHECK:STDOUT:     %self.ref.loc10_62: ref @Box.Add.loc10.%Box (%Box.4f2) = name_ref self, %self
// CHECK:STDOUT:     %total.ref.loc10_66: @Box.Add.loc10.%Box.elem (%Box.elem.72c) = name_ref total, @Box.%field_decl.loc7 [concrete = @Box.%field_decl.loc7]
// CHECK:STDOUT:     %.loc10_66.1: ref %i32 = class_element_access %self.ref.loc10_62, element1
// CHECK:STDOUT:     %int_100: Core.IntLiteral = int_value 100 [concrete = constants.%int_100.44f]
// CHECK:STDOUT:     %impl.elem1: %.e3c = impl_witness_access constants.%AddWith.impl_witness.84c, element1 [concrete = constants.%Int.as.AddWith.impl.Op.6ce685.2]
// CHECK:STDOUT:     %bound_method.loc10_73.1: <bound method> = bound_method %.loc10_66.1, %impl.elem1
// CHECK:STDOUT:     %specific_fn.loc10_73: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.187e55.1]
// CHECK:STDOUT:     %bound_method.loc10_73.2: <bound method> = bound_method %.loc10_66.1, %specific_fn.loc10_73
// CHECK:STDOUT:     %.loc10_66.2: %i32 = acquire_value %.loc10_66.1
// CHECK:STDOUT:     %.loc10_73.1: %Int.as.AddWith.impl.Op.type.b5eb5d.1 = specific_constant imports.%Core.Op.a06, @Int.as.AddWith.impl.f3c(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.AddWith.impl.Op.6ce685.1]
// CHECK:STDOUT:     %Op.ref: %Int.as.AddWith.impl.Op.type.b5eb5d.1 = name_ref Op, %.loc10_73.1 [concrete = constants.%Int.as.AddWith.impl.Op.6ce685.1]
// CHECK:STDOUT:     %Int.as.AddWith.impl.Op.bound: <bound method> = bound_method %.loc10_66.2, %Op.ref
// CHECK:STDOUT:     %Int.as.AddWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.187e55.2]
// CHECK:STDOUT:     %bound_method.loc10_73.3: <bound method> = bound_method %.loc10_66.2, %Int.as.AddWith.impl.Op.specific_fn
// CHECK:STDOUT:     %impl.elem0.loc10_75: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:     %bound_method.loc10_75.1: <bound method> = bound_method %int_100, %impl.elem0.loc10_75 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.15d]
// CHECK:STDOUT:     %specific_fn.loc10_75: <specific function> = specific_function %impl.elem0.loc10_75, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc10_75.2: <bound method> = bound_method %int_100, %specific_fn.loc10_75 [concrete = constants.%bound_method.f85]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc10_75.2(%int_100) [concrete = constants.%int_100.979]
// CHECK:STDOUT:     %.loc10_75.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_100.979]
// CHECK:STDOUT:     %.loc10_75.2: %i32 = converted %int_100, %.loc10_75.1 [concrete = constants.%int_100.979]
// CHECK:STDOUT:     %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc10_73.3(%.loc10_66.2, %.loc10_75.2)
// CHECK:STDOUT:     %impl.elem0.loc10_60: %.529 = impl_witness_access constants.%AssignWith.impl_witness.422, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.573]
// CHECK:STDOUT:     %bound_method.loc10_60.1: <bound method> = bound_method %.loc10_53, %impl.elem0.loc10_60
// CHECK:STDOUT:     %specific_fn.loc10_60: <specific function> = specific_function %impl.elem0.loc10_60, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.c40]
// CHECK:STDOUT:     %bound_method.loc10_60.2: <bound method> = bound_method %.loc10_53, %specific_fn.loc10_60
// CHECK:STDOUT:     %.loc10_73.2: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:     %.loc10_73.3: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc10_73.2
// CHECK:STDOUT:     %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc10_60.2(%.loc10_53, %.loc10_73.3)
// CHECK:STDOUT:     br !if.else
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.else:
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Box.Get(@Box.%T.loc5_12.2: %Copy.type) {
// CHECK:STDOUT:   %T: %Copy.type = symbolic_binding T, 0 [symbolic = %T (constants.%T.f84)]
// CHECK:STDOUT:   %Box: type = class_type @Box, @Box(%T) [symbolic = %Box (constants.%Box.4f2)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Box [symbolic = %pattern_type (constants.%pattern_type.830)]
// CHECK:STDOUT:   %self.param_patt.loc11_10.2: @Box.Get.%pattern_type (%pattern_type.830) = value_param_pattern [symbolic = %self.param_patt.loc11_10.2 (constants.%self.param_patt.885)]
// CHECK:STDOUT:   %self.patt.loc11_10.2: @Box.Get.%pattern_type (%pattern_type.830) = wrapper_binding_pattern self, %self.param_patt.loc11_10.2 [symbolic = %self.patt.loc11_10.2 (constants.%self.patt.1cf)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Box [symbolic = %require_complete (constants.%require_complete.171)]
// CHECK:STDOUT:   %Box.elem: type = unbound_element_type %Box, constants.%i32 [symbolic = %Box.elem (constants.%Box.elem.72c)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @Box.Get.%Box (%Box.4f2)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %self.ref: @Box.Get.%Box (%Box.4f2) = name_ref self, %self
// CHECK:STDOUT:     %total.ref: @Box.Get.%Box.elem (%Box.elem.72c) = name_ref total, @Box.%field_decl.loc7 [concrete = @Box.%field_decl.loc7]
// CHECK:STDOUT:     %.loc11_36.1: ref %i32 = class_element_access %self.ref, element1
// CHECK:STDOUT:     %.loc11_36.2: %i32 = acquire_value %.loc11_36.1
// CHECK:STDOUT:     %impl.elem0: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:     %bound_method.loc11_36.1: <bound method> = bound_method %.loc11_36.2, %impl.elem0
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.f84]
// CHECK:STDOUT:     %bound_method.loc11_36.2: <bound method> = bound_method %.loc11_36.2, %specific_fn
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc11_36.2(%.loc11_36.2)
// CHECK:STDOUT:     return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.var: ref %Box.4de = var_storage %b.var_patt
// CHECK:STDOUT:   %Box.ref.loc15_21: %Box.type = name_ref Box, file.%Box.decl [concrete = constants.%Box.generic]
// CHECK:STDOUT:   %i64.loc15_25: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %Copy.facet.loc15_28: %Copy.type = facet_value %i64.loc15_25, (constants.%Copy.impl_witness.ecc) [concrete = constants.%Copy.facet.85f]
// CHECK:STDOUT:   %.loc15_28: %Copy.type = converted %i64.loc15_25, %Copy.facet.loc15_28 [concrete = constants.%Copy.facet.85f]
// CHECK:STDOUT:   %Box.loc15_28: type = class_type @Box, @Box(constants.%Copy.facet.85f) [concrete = constants.%Box.4de]
// CHECK:STDOUT:   %.loc15_29: %Box.Make.type.b45 = specific_constant @Box.%Box.Make.decl, @Box(constants.%Copy.facet.85f) [concrete = constants.%Box.Make.372]
// CHECK:STDOUT:   %Make.ref: %Box.Make.type.b45 = name_ref Make, %.loc15_29 [concrete = constants.%Box.Make.372]
// CHECK:STDOUT:   %int_1.loc15: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %i64.loc15_43: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %impl.elem0.loc15_40: %.0d9 = impl_witness_access constants.%As.impl_witness.c26, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.4dc]
// CHECK:STDOUT:   %bound_method.loc15_40.1: <bound method> = bound_method %int_0, %impl.elem0.loc15_40 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc15_40: <specific function> = specific_function %impl.elem0.loc15_40, @Core.IntLiteral.as.As.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_40.2: <bound method> = bound_method %int_0, %specific_fn.loc15_40 [concrete = constants.%bound_method.0df]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call: init %i64 = call %bound_method.loc15_40.2(%int_0) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc15_40.1: %i64 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc15_40.2: %i64 = converted %int_0, %.loc15_40.1 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %Copy.facet.loc15_46.1: %Copy.type = facet_value constants.%i64, (constants.%Copy.impl_witness.ecc) [concrete = constants.%Copy.facet.85f]
// CHECK:STDOUT:   %.loc15_46.1: %Copy.type = converted constants.%i64, %Copy.facet.loc15_46.1 [concrete = constants.%Copy.facet.85f]
// CHECK:STDOUT:   %Copy.facet.loc15_46.2: %Copy.type = facet_value constants.%i64, (constants.%Copy.impl_witness.ecc) [concrete = constants.%Copy.facet.85f]
// CHECK:STDOUT:   %.loc15_46.2: %Copy.type = converted constants.%i64, %Copy.facet.loc15_46.2 [concrete = constants.%Copy.facet.85f]
// CHECK:STDOUT:   %Box.Make.specific_fn: <specific function> = specific_function %Make.ref, @Box.Make(constants.%Copy.facet.85f) [concrete = constants.%Box.Make.specific_fn]
// CHECK:STDOUT:   %.loc15_3.1: ref %Box.4de = splice_block %b.var {}
// CHECK:STDOUT:   %impl.elem0.loc15_35: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc15_35.1: <bound method> = bound_method %int_1.loc15, %impl.elem0.loc15_35 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:   %specific_fn.loc15_35: <specific function> = specific_function %impl.elem0.loc15_35, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_35.2: <bound method> = bound_method %int_1.loc15, %specific_fn.loc15_35 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15: init %i32 = call %bound_method.loc15_35.2(%int_1.loc15) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc15_35.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc15_35.2: %i32 = converted %int_1.loc15, %.loc15_35.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Box.Make.call: init %Box.4de to %.loc15_3.1 = call %Box.Make.specific_fn(%.loc15_35.2, %.loc15_40.2)
// CHECK:STDOUT:   assign %b.var, %Box.Make.call
// CHECK:STDOUT:   %.loc15_17.1: type = splice_block %Box.loc15_17 [concrete = constants.%Box.4de] {
// CHECK:STDOUT:     %Box.ref.loc15_10: %Box.type = name_ref Box, file.%Box.decl [concrete = constants.%Box.generic]
// CHECK:STDOUT:     %i64.loc15_14: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %Copy.facet.loc15_17: %Copy.type = facet_value %i64.loc15_14, (constants.%Copy.impl_witness.ecc) [concrete = constants.%Copy.facet.85f]
// CHECK:STDOUT:     %.loc15_17.2: %Copy.type = converted %i64.loc15_14, %Copy.facet.loc15_17 [concrete = constants.%Copy.facet.85f]
// CHECK:STDOUT:     %Box.loc15_17: type = class_type @Box, @Box(constants.%Copy.facet.85f) [concrete = constants.%Box.4de]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b: ref %Box.4de = wrapper_binding b, %b.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.c37 = ref_binding_pattern b [concrete = constants.%b.patt.0e1]
// CHECK:STDOUT:     %b.var_patt: %pattern_type.c37 = var_pattern %b.patt [concrete = constants.%b.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b.ref.loc16: ref %Box.4de = name_ref b, %b
// CHECK:STDOUT:   %.loc16_4: %Box.Add.overload_set.type.723 = specific_constant @Box.%Box.Add.overload_set.value.loc9_37.1, @Box(constants.%Copy.facet.85f) [concrete = constants.%Box.Add.overload_set.value.379]
// CHECK:STDOUT:   %Add.ref.loc16_4: %Box.Add.overload_set.type.723 = name_ref Add, %.loc16_4 [concrete = constants.%Box.Add.overload_set.value.379]
// CHECK:STDOUT:   %bound_method.loc16_4: <bound method> = bound_method %b.ref.loc16, %Add.ref.loc16_4
// CHECK:STDOUT:   %int_1.loc16: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc16_10: %Box.Add.type.dd5da6.1 = specific_constant @Box.%Box.Add.decl.loc9, @Box(constants.%Copy.facet.85f) [concrete = constants.%Box.Add.cf0d6c.1]
// CHECK:STDOUT:   %Add.ref.loc16_10: %Box.Add.type.dd5da6.1 = name_ref Add, %.loc16_10 [concrete = constants.%Box.Add.cf0d6c.1]
// CHECK:STDOUT:   %Box.Add.bound.loc16: <bound method> = bound_method %b.ref.loc16, %Add.ref.loc16_10
// CHECK:STDOUT:   %Box.Add.specific_fn.loc16: <specific function> = specific_function %Add.ref.loc16_10, @Box.Add.loc9(constants.%Copy.facet.85f) [concrete = constants.%Box.Add.specific_fn.838f55.1]
// CHECK:STDOUT:   %bound_method.loc16_10: <bound method> = bound_method %b.ref.loc16, %Box.Add.specific_fn.loc16
// CHECK:STDOUT:   %impl.elem0.loc16: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc16_9.1: <bound method> = bound_method %int_1.loc16, %impl.elem0.loc16 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:   %specific_fn.loc16: <specific function> = specific_function %impl.elem0.loc16, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc16_9.2: <bound method> = bound_method %int_1.loc16, %specific_fn.loc16 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16: init %i32 = call %bound_method.loc16_9.2(%int_1.loc16) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc16_9.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc16_9.2: %i32 = converted %int_1.loc16, %.loc16_9.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Box.Add.call.loc16: init %empty_tuple.type = call %bound_method.loc16_10(%b.ref.loc16, %.loc16_9.2)
// CHECK:STDOUT:   %b.ref.loc17: ref %Box.4de = name_ref b, %b
// CHECK:STDOUT:   %.loc17_4: %Box.Add.overload_set.type.723 = specific_constant @Box.%Box.Add.overload_set.value.loc9_37.1, @Box(constants.%Copy.facet.85f) [concrete = constants.%Box.Add.overload_set.value.379]
// CHECK:STDOUT:   %Add.ref.loc17_4: %Box.Add.overload_set.type.723 = name_ref Add, %.loc17_4 [concrete = constants.%Box.Add.overload_set.value.379]
// CHECK:STDOUT:   %bound_method.loc17_4: <bound method> = bound_method %b.ref.loc17, %Add.ref.loc17_4
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %.loc17_13: %Box.Add.type.dd5da6.2 = specific_constant @Box.%Box.Add.decl.loc10, @Box(constants.%Copy.facet.85f) [concrete = constants.%Box.Add.cf0d6c.2]
// CHECK:STDOUT:   %Add.ref.loc17_13: %Box.Add.type.dd5da6.2 = name_ref Add, %.loc17_13 [concrete = constants.%Box.Add.cf0d6c.2]
// CHECK:STDOUT:   %Box.Add.bound.loc17: <bound method> = bound_method %b.ref.loc17, %Add.ref.loc17_13
// CHECK:STDOUT:   %Box.Add.specific_fn.loc17: <specific function> = specific_function %Add.ref.loc17_13, @Box.Add.loc10(constants.%Copy.facet.85f) [concrete = constants.%Box.Add.specific_fn.838f55.2]
// CHECK:STDOUT:   %bound_method.loc17_13: <bound method> = bound_method %b.ref.loc17, %Box.Add.specific_fn.loc17
// CHECK:STDOUT:   %Box.Add.call.loc17: init %empty_tuple.type = call %bound_method.loc17_13(%b.ref.loc17, %true)
// CHECK:STDOUT:   %b.ref.loc18: ref %Box.4de = name_ref b, %b
// CHECK:STDOUT:   %.loc18_11: %Box.Get.type.610 = specific_constant @Box.%Box.Get.decl, @Box(constants.%Copy.facet.85f) [concrete = constants.%Box.Get.be2]
// CHECK:STDOUT:   %Get.ref: %Box.Get.type.610 = name_ref Get, %.loc18_11 [concrete = constants.%Box.Get.be2]
// CHECK:STDOUT:   %Box.Get.bound: <bound method> = bound_method %b.ref.loc18, %Get.ref
// CHECK:STDOUT:   %Box.Get.specific_fn: <specific function> = specific_function %Get.ref, @Box.Get(constants.%Copy.facet.85f) [concrete = constants.%Box.Get.specific_fn]
// CHECK:STDOUT:   %bound_method.loc18: <bound method> = bound_method %b.ref.loc18, %Box.Get.specific_fn
// CHECK:STDOUT:   %.loc18_10: %Box.4de = acquire_value %b.ref.loc18
// CHECK:STDOUT:   %Box.Get.call: init %i32 = call %bound_method.loc18(%.loc18_10)
// CHECK:STDOUT:   %Destroy.facet.loc15_3.1: %Destroy.type = facet_value constants.%Box.4de, (constants.%DestroyImpl.impl_witness.659, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.2e6]
// CHECK:STDOUT:   %.loc15_3.2: %Destroy.type = converted constants.%Box.4de, %Destroy.facet.loc15_3.1 [concrete = constants.%Destroy.facet.2e6]
// CHECK:STDOUT:   %Destroy.facet.loc15_3.2: %Destroy.type = facet_value constants.%Box.4de, (constants.%DestroyImpl.impl_witness.659, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.2e6]
// CHECK:STDOUT:   %.loc15_3.3: %Destroy.type = converted constants.%Box.4de, %Destroy.facet.loc15_3.2 [concrete = constants.%Destroy.facet.2e6]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%b.var)
// CHECK:STDOUT:   return %Box.Get.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_3.1(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_3.3(%self.param: ref %struct_type.tag.total.f41) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc15_3.1: ref %i32 = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc15_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc15_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc15_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc15_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc15_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc15_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc15_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc15_3.1)
// CHECK:STDOUT:   %.loc15_3.4: ref %i64 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc15_3.3: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc15_3.5: %Destroy.type = converted constants.%i64, %Destroy.facet.loc15_3.3 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %Destroy.facet.loc15_3.4: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc15_3.6: %Destroy.type = converted constants.%i64, %Destroy.facet.loc15_3.4 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc15_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc15_3.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_3.4(%self.param: ref %Box.4de) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %total.ref: %Box.elem.26a = name_ref total, @Box.%field_decl.loc7 [concrete = @Box.%field_decl.loc7]
// CHECK:STDOUT:   %.loc15_3.1: ref %i32 = class_element_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc15_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc15_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc15_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc15_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc15_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc15_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc15_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc15_3.1)
// CHECK:STDOUT:   %tag.ref: %Box.elem.a94 = name_ref tag, @Box.%field_decl.loc6 [concrete = @Box.%field_decl.loc6]
// CHECK:STDOUT:   %.loc15_3.4: ref %i64 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc15_3.3: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc15_3.5: %Destroy.type = converted constants.%i64, %Destroy.facet.loc15_3.3 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %Destroy.facet.loc15_3.4: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc15_3.6: %Destroy.type = converted constants.%i64, %Destroy.facet.loc15_3.4 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc15_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc15_3.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Box(constants.%T.f84) {
// CHECK:STDOUT:   %T.patt.loc5_12.2 => constants.%T.patt.fe6
// CHECK:STDOUT:   %T.loc5_12.1 => constants.%T.f84
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.loc6_12.2 => constants.%T.as_type.c1c
// CHECK:STDOUT:   %require_complete => constants.%require_complete.d83
// CHECK:STDOUT:   %Box => constants.%Box.4f2
// CHECK:STDOUT:   %Box.elem.loc6 => constants.%Box.elem.2e7
// CHECK:STDOUT:   %Box.elem.loc7 => constants.%Box.elem.72c
// CHECK:STDOUT:   %Box.Make.type => constants.%Box.Make.type.398
// CHECK:STDOUT:   %Box.Make => constants.%Box.Make.38e
// CHECK:STDOUT:   %Box.Add.type.loc9 => constants.%Box.Add.type.d87870.1
// CHECK:STDOUT:   %Box.Add.loc9 => constants.%Box.Add.b94c3b.1
// CHECK:STDOUT:   %Box.Add.overload_set.type => constants.%Box.Add.overload_set.type.f42
// CHECK:STDOUT:   %Box.Add.overload_set.value.loc9_37.2 => constants.%Box.Add.overload_set.value.42b
// CHECK:STDOUT:   %Box.Add.type.loc10 => constants.%Box.Add.type.d87870.2
// CHECK:STDOUT:   %Box.Add.loc10 => constants.%Box.Add.b94c3b.2
// CHECK:STDOUT:   %Box.Get.type => constants.%Box.Get.type.cb6
// CHECK:STDOUT:   %Box.Get => constants.%Box.Get.cc8
// CHECK:STDOUT:   %struct_type.tag.total => constants.%struct_type.tag.total.787
// CHECK:STDOUT:   %complete_type.loc12_1.2 => constants.%complete_type.434
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Box.Make(constants.%T.f84) {
// CHECK:STDOUT:   %T => constants.%T.f84
// CHECK:STDOUT:   %T.as_type.loc8_22.1 => constants.%T.as_type.c1c
// CHECK:STDOUT:   %pattern_type.loc8_20 => constants.%pattern_type.2c66b4.2
// CHECK:STDOUT:   %t.param_patt.loc8_20.2 => constants.%t.param_patt.adf
// CHECK:STDOUT:   %t.patt.loc8_20.2 => constants.%t.patt.035
// CHECK:STDOUT:   %Box.loc8_33.1 => constants.%Box.4f2
// CHECK:STDOUT:   %.loc8_33.1 => constants.%.95c
// CHECK:STDOUT:   %pattern_type.loc8_33 => constants.%pattern_type.830
// CHECK:STDOUT:   %return.param_patt.loc8_33.2 => constants.%return.param_patt.b69
// CHECK:STDOUT:   %return.patt.loc8_25.2 => constants.%return.patt.8db
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Box.Add.loc9(constants.%T.f84) {
// CHECK:STDOUT:   %T => constants.%T.f84
// CHECK:STDOUT:   %Box => constants.%Box.4f2
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.830
// CHECK:STDOUT:   %self.param_patt.loc9_23.2 => constants.%self.param_patt.729
// CHECK:STDOUT:   %self.patt.loc9_23.2 => constants.%self.patt.a77be
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Box.Add.loc10(constants.%T.f84) {
// CHECK:STDOUT:   %T => constants.%T.f84
// CHECK:STDOUT:   %Box => constants.%Box.4f2
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.830
// CHECK:STDOUT:   %self.param_patt.loc10_23.2 => constants.%self.param_patt.729
// CHECK:STDOUT:   %self.patt.loc10_23.2 => constants.%self.patt.a77be
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Box.Get(constants.%T.f84) {
// CHECK:STDOUT:   %T => constants.%T.f84
// CHECK:STDOUT:   %Box => constants.%Box.4f2
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.830
// CHECK:STDOUT:   %self.param_patt.loc11_10.2 => constants.%self.param_patt.885
// CHECK:STDOUT:   %self.patt.loc11_10.2 => constants.%self.patt.1cf
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Box(constants.%Copy.facet.85f) {
// CHECK:STDOUT:   %T.patt.loc5_12.2 => constants.%T.patt.fe6
// CHECK:STDOUT:   %T.loc5_12.1 => constants.%Copy.facet.85f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.loc6_12.2 => constants.%i64
// CHECK:STDOUT:   %require_complete => constants.%complete_type.4a1
// CHECK:STDOUT:   %Box => constants.%Box.4de
// CHECK:STDOUT:   %Box.elem.loc6 => constants.%Box.elem.a94
// CHECK:STDOUT:   %Box.elem.loc7 => constants.%Box.elem.26a
// CHECK:STDOUT:   %Box.Make.type => constants.%Box.Make.type.b45
// CHECK:STDOUT:   %Box.Make => constants.%Box.Make.372
// CHECK:STDOUT:   %Box.Add.type.loc9 => constants.%Box.Add.type.dd5da6.1
// CHECK:STDOUT:   %Box.Add.loc9 => constants.%Box.Add.cf0d6c.1
// CHECK:STDOUT:   %Box.Add.overload_set.type => constants.%Box.Add.overload_set.type.723
// CHECK:STDOUT:   %Box.Add.overload_set.value.loc9_37.2 => constants.%Box.Add.overload_set.value.379
// CHECK:STDOUT:   %Box.Add.type.loc10 => constants.%Box.Add.type.dd5da6.2
// CHECK:STDOUT:   %Box.Add.loc10 => constants.%Box.Add.cf0d6c.2
// CHECK:STDOUT:   %Box.Get.type => constants.%Box.Get.type.610
// CHECK:STDOUT:   %Box.Get => constants.%Box.Get.be2
// CHECK:STDOUT:   %struct_type.tag.total => constants.%struct_type.tag.total.f41
// CHECK:STDOUT:   %complete_type.loc12_1.2 => constants.%complete_type.670
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Box.Make(constants.%Copy.facet.85f) {
// CHECK:STDOUT:   %T => constants.%Copy.facet.85f
// CHECK:STDOUT:   %T.as_type.loc8_22.1 => constants.%i64
// CHECK:STDOUT:   %pattern_type.loc8_20 => constants.%pattern_type.c0e
// CHECK:STDOUT:   %t.param_patt.loc8_20.2 => constants.%t.param_patt.31d
// CHECK:STDOUT:   %t.patt.loc8_20.2 => constants.%t.patt.6ff
// CHECK:STDOUT:   %Box.loc8_33.1 => constants.%Box.4de
// CHECK:STDOUT:   %.loc8_33.1 => constants.%.842
// CHECK:STDOUT:   %pattern_type.loc8_33 => constants.%pattern_type.c37
// CHECK:STDOUT:   %return.param_patt.loc8_33.2 => constants.%return.param_patt.2c4
// CHECK:STDOUT:   %return.patt.loc8_25.2 => constants.%return.patt.046
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc8_20 => constants.%complete_type.4a1
// CHECK:STDOUT:   %require_complete.loc8_25 => constants.%complete_type.670
// CHECK:STDOUT:   %struct_type.tag.total => constants.%struct_type.tag.total.f41
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.bb9
// CHECK:STDOUT:   %.loc8_52.3 => constants.%.828
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.impl_witness.ecc
// CHECK:STDOUT:   %impl.elem0.loc8_52.2 => constants.%Int.as.Copy.impl.Op.f9d
// CHECK:STDOUT:   %specific_impl_fn.loc8_52.2 => constants.%Int.as.Copy.impl.Op.specific_fn.0e5
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Box.Add.loc9(constants.%Copy.facet.85f) {
// CHECK:STDOUT:   %T => constants.%Copy.facet.85f
// CHECK:STDOUT:   %Box => constants.%Box.4de
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.c37
// CHECK:STDOUT:   %self.param_patt.loc9_23.2 => constants.%self.param_patt.10d
// CHECK:STDOUT:   %self.patt.loc9_23.2 => constants.%self.patt.23d
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.670
// CHECK:STDOUT:   %Box.elem => constants.%Box.elem.26a
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Box.Add.loc10(constants.%Copy.facet.85f) {
// CHECK:STDOUT:   %T => constants.%Copy.facet.85f
// CHECK:STDOUT:   %Box => constants.%Box.4de
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.c37
// CHECK:STDOUT:   %self.param_patt.loc10_23.2 => constants.%self.param_patt.10d
// CHECK:STDOUT:   %self.patt.loc10_23.2 => constants.%self.patt.23d
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.670
// CHECK:STDOUT:   %Box.elem => constants.%Box.elem.26a
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Box.Get(constants.%Copy.facet.85f) {
// CHECK:STDOUT:   %T => constants.%Copy.facet.85f
// CHECK:STDOUT:   %Box => constants.%Box.4de
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.c37
// CHECK:STDOUT:   %self.param_patt.loc11_10.2 => constants.%self.param_patt.5ad
// CHECK:STDOUT:   %self.patt.loc11_10.2 => constants.%self.patt.054
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.670
// CHECK:STDOUT:   %Box.elem => constants.%Box.elem.26a
// CHECK:STDOUT: }
// CHECK:STDOUT:
