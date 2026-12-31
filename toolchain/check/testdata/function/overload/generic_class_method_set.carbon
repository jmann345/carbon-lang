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

// --- constrained_class_param.carbon

library "[[@TEST_NAME]]";

// The type of a parameter `x: T` is known from the class, so an argument of a
// type that doesn't implement `Z` matches if it converts to it, and a value that
// doesn't fit rejects the member.
interface Z {}
impl i8 as Z {}
impl f32 as Z {}

class C(T: Z) {
  overload fn F(unused x: T) -> bool { return true; }
  overload fn F(unused x: f64) {}
  overload fn G(unused x: (T, T)) -> bool { return true; }
  overload fn G(unused x: (i32, i32)) {}
}

fn Use() {
  let unused f: bool = C(f32).F(1.5);
  C(f32).F(1.0e300);
  let unused g: bool = C(i8).G((30, 1));
  C(i8).G((300, 1));
}

// CHECK:STDOUT: --- generic_class.carbon = $generic_class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %pattern_type.966: type = pattern_type %Copy.type [concrete]
// CHECK:STDOUT:   %T.patt.d0f: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.ceb: %Copy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Box.type: type = parameterized_class_name_type @Box [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Box.generic: %Box.type = struct_value () [concrete]
// CHECK:STDOUT:   %Box.84d: type = class_type @Box, @Box(%T.ceb) [symbolic]
// CHECK:STDOUT:   %T.as_type.501: type = facet_access_type %T.ceb [symbolic]
// CHECK:STDOUT:   %require_complete.19d: <witness> = require_complete_type %T.as_type.501 [symbolic]
// CHECK:STDOUT:   %pattern_type.e86ed7.2: type = pattern_type %T.as_type.501 [symbolic]
// CHECK:STDOUT:   %Box.elem.ad9: type = unbound_element_type %Box.84d, %T.as_type.501 [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %Box.elem.6c1: type = unbound_element_type %Box.84d, %i32 [symbolic]
// CHECK:STDOUT:   %x.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt [concrete]
// CHECK:STDOUT:   %t.param_patt.0b2: %pattern_type.e86ed7.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt.374: %pattern_type.e86ed7.2 = wrapper_binding_pattern t, %t.param_patt.0b2 [symbolic]
// CHECK:STDOUT:   %.d1a: Core.Form = init_form %Box.84d [symbolic]
// CHECK:STDOUT:   %pattern_type.8d8: type = pattern_type %Box.84d [symbolic]
// CHECK:STDOUT:   %return.param_patt.724: %pattern_type.8d8 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.7f6: %pattern_type.8d8 = return_slot_pattern %return.param_patt.724, %Box.84d [symbolic]
// CHECK:STDOUT:   %Box.Make.type.f75: type = fn_type @Box.Make, @Box(%T.ceb) [symbolic]
// CHECK:STDOUT:   %Box.Make.a40: %Box.Make.type.f75 = struct_value () [symbolic]
// CHECK:STDOUT:   %self.param_patt.ae7: %pattern_type.8d8 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.cb7: %pattern_type.8d8 = wrapper_binding_pattern self, %self.param_patt.ae7 [symbolic]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %Box.Add.type.6420b3.1: type = fn_type @Box.Add.loc9, @Box(%T.ceb) [symbolic]
// CHECK:STDOUT:   %Box.Add.4d6735.1: %Box.Add.type.6420b3.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Box.Add.overload_set.type.5b8: type = overload_set_type @Box.Add.overload_set, @Box(%T.ceb) [symbolic]
// CHECK:STDOUT:   %Box.Add.overload_set.value.12c: %Box.Add.overload_set.type.5b8 = overload_set_value @Box.Add.overload_set [symbolic]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %b.param_patt: %pattern_type.831 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.d80: %pattern_type.831 = wrapper_binding_pattern b, %b.param_patt [concrete]
// CHECK:STDOUT:   %Box.Add.type.6420b3.2: type = fn_type @Box.Add.loc10, @Box(%T.ceb) [symbolic]
// CHECK:STDOUT:   %Box.Add.4d6735.2: %Box.Add.type.6420b3.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %self.param_patt.9f3: %pattern_type.8d8 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.101: %pattern_type.8d8 = wrapper_binding_pattern self, %self.param_patt.9f3 [symbolic]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Box.Get.type.aac: type = fn_type @Box.Get, @Box(%T.ceb) [symbolic]
// CHECK:STDOUT:   %Box.Get.e4e: %Box.Get.type.aac = struct_value () [symbolic]
// CHECK:STDOUT:   %struct_type.tag.total.bf0: type = struct_type {.tag: %T.as_type.501, .total: %i32} [symbolic]
// CHECK:STDOUT:   %complete_type.5bf: <witness> = complete_type_witness %struct_type.tag.total.bf0 [symbolic]
// CHECK:STDOUT:   %require_complete.358: <witness> = require_complete_type %Box.84d [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.765: <witness> = lookup_impl_witness %T.ceb, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.19c6e5.2: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%T.ceb) [symbolic]
// CHECK:STDOUT:   %.544: type = fn_type_with_self_type %Copy.WithSelf.Op.type.19c6e5.2, %T.ceb [symbolic]
// CHECK:STDOUT:   %impl.elem0.cfd: %.544 = impl_witness_access %Copy.lookup_impl_witness.765, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.a4e: <specific function> = specific_impl_function %impl.elem0.cfd, @Copy.WithSelf.Op(%T.ceb) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn.e71: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.type.2ef: type = generic_interface_type @AddWith [concrete]
// CHECK:STDOUT:   %AddWith.generic: %AddWith.type.2ef = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.5d6: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.bd5: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.339: %Int.as.AddWith.impl.Op.type.bd5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.029bbd.1: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.3bc(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.c90407.1: %Int.as.AddWith.impl.Op.type.029bbd.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.029bbd.2: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.3bc(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.c90407.2: %Int.as.AddWith.impl.Op.type.029bbd.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.type.4f7: type = facet_type <@AddWith, @AddWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.abf: <witness> = impl_witness imports.%AddWith.impl_witness_table.f9e, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.c42: %AddWith.type.5d6 = facet_value %i32, (%AddWith.impl_witness.abf) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.471: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.c42) [concrete]
// CHECK:STDOUT:   %.1f1: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.471, %AddWith.facet.c42 [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.85f: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.e4c: %Int.as.AddWith.impl.Op.type.85f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.453: <specific function> = specific_function %Int.as.AddWith.impl.Op.e4c, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.type.90a: type = generic_interface_type @AssignWith [concrete]
// CHECK:STDOUT:   %AssignWith.generic: %AssignWith.type.90a = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.type.496: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.b9a: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.749(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.924: %Int.as.AssignWith.impl.Op.type.b9a = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.ffb: <witness> = impl_witness imports.%AssignWith.impl_witness_table.b72, @Int.as.AssignWith.impl.749(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.b5c: %AssignWith.type.496 = facet_value %i32, (%AssignWith.impl_witness.ffb) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.4f8: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.b5c) [concrete]
// CHECK:STDOUT:   %.f25: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.4f8, %AssignWith.facet.b5c [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.d69: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.749(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.bbf: %Int.as.AssignWith.impl.Op.type.d69 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.8e2: <specific function> = specific_function %Int.as.AssignWith.impl.Op.bbf, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %int_100.44f: Core.IntLiteral = int_value 100 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.de3: <witness> = impl_witness imports.%AddWith.impl_witness_table.add, @Int.as.AddWith.impl.3bc(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %AddWith.facet.9d2: %AddWith.type.4f7 = facet_value %i32, (%AddWith.impl_witness.de3) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.e0a: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(Core.IntLiteral, %AddWith.facet.9d2) [concrete]
// CHECK:STDOUT:   %.e2d: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.e0a, %AddWith.facet.9d2 [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.333992.1: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.3bc(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.cfeb39.1: %Int.as.AddWith.impl.Op.type.333992.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.333992.2: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.3bc(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.cfeb39.2: %Int.as.AddWith.impl.Op.type.333992.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.9c7ea8.1: <specific function> = specific_function %Int.as.AddWith.impl.Op.cfeb39.2, @Int.as.AddWith.impl.Op.2(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.9c7ea8.2: <specific function> = specific_function %Int.as.AddWith.impl.Op.cfeb39.1, @Int.as.AddWith.impl.Op.3(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.112: <bound method> = bound_method %int_100.44f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.2b6: <bound method> = bound_method %int_100.44f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_100.979: %i32 = int_value 100 [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.705: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.facet.46e: %Copy.type = facet_value %i64, (%Copy.impl_witness.705) [concrete]
// CHECK:STDOUT:   %Box.a7f: type = class_type @Box, @Box(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %complete_type.4a1: <witness> = complete_type_witness %i64.builtin [concrete]
// CHECK:STDOUT:   %Box.elem.61d: type = unbound_element_type %Box.a7f, %i64 [concrete]
// CHECK:STDOUT:   %Box.elem.ee6: type = unbound_element_type %Box.a7f, %i32 [concrete]
// CHECK:STDOUT:   %Box.Make.type.f63: type = fn_type @Box.Make, @Box(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %Box.Make.e76: %Box.Make.type.f63 = struct_value () [concrete]
// CHECK:STDOUT:   %Box.Add.type.780ce2.1: type = fn_type @Box.Add.loc9, @Box(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %Box.Add.4c613a.1: %Box.Add.type.780ce2.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Box.Add.overload_set.type.e49: type = overload_set_type @Box.Add.overload_set, @Box(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %Box.Add.overload_set.value.900: %Box.Add.overload_set.type.e49 = overload_set_value @Box.Add.overload_set [concrete]
// CHECK:STDOUT:   %Box.Add.type.780ce2.2: type = fn_type @Box.Add.loc10, @Box(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %Box.Add.4c613a.2: %Box.Add.type.780ce2.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Box.Get.type.1bc: type = fn_type @Box.Get, @Box(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %Box.Get.1ba: %Box.Get.type.1bc = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.tag.total.f41: type = struct_type {.tag: %i64, .total: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.670: <witness> = complete_type_witness %struct_type.tag.total.f41 [concrete]
// CHECK:STDOUT:   %pattern_type.a7f: type = pattern_type %Box.a7f [concrete]
// CHECK:STDOUT:   %b.patt.c65: %pattern_type.a7f = ref_binding_pattern b [concrete]
// CHECK:STDOUT:   %b.var_patt: %pattern_type.a7f = var_pattern %b.patt.c65 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %As.type.116: type = generic_interface_type @As [concrete]
// CHECK:STDOUT:   %As.generic: %As.type.116 = struct_value () [concrete]
// CHECK:STDOUT:   %As.type.19e: type = facet_type <@As, @As(%i64)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.465: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.22c(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.34c: %Core.IntLiteral.as.As.impl.Convert.type.465 = struct_value () [symbolic]
// CHECK:STDOUT:   %As.impl_witness.332: <witness> = impl_witness imports.%As.impl_witness_table.8db, @Core.IntLiteral.as.As.impl.22c(%int_64) [concrete]
// CHECK:STDOUT:   %As.facet: %As.type.19e = facet_value Core.IntLiteral, (%As.impl_witness.332) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.3f5: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%i64, %As.facet) [concrete]
// CHECK:STDOUT:   %.d0c: type = fn_type_with_self_type %As.WithSelf.Convert.type.3f5, %As.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.d9d: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.22c(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.861: %Core.IntLiteral.as.As.impl.Convert.type.d9d = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.As.impl.Convert.861 [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.As.impl.Convert.861, @Core.IntLiteral.as.As.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method.c05: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %t.param_patt.31d: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.6ff: %pattern_type.c0e = wrapper_binding_pattern t, %t.param_patt.31d [concrete]
// CHECK:STDOUT:   %.adf: Core.Form = init_form %Box.a7f [concrete]
// CHECK:STDOUT:   %return.param_patt.998: %pattern_type.a7f = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.ed0: %pattern_type.a7f = return_slot_pattern %return.param_patt.998, %Box.a7f [concrete]
// CHECK:STDOUT:   %Box.Make.specific_fn: <specific function> = specific_function %Box.Make.e76, @Box.Make(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %self.param_patt.cfd: %pattern_type.a7f = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.ce1: %pattern_type.a7f = wrapper_binding_pattern self, %self.param_patt.cfd [concrete]
// CHECK:STDOUT:   %Box.Add.specific_fn.ace344.1: <specific function> = specific_function %Box.Add.4c613a.1, @Box.Add.loc9(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %Box.Add.specific_fn.ace344.2: <specific function> = specific_function %Box.Add.4c613a.2, @Box.Add.loc10(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %self.param_patt.fd9: %pattern_type.a7f = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.ff5: %pattern_type.a7f = wrapper_binding_pattern self, %self.param_patt.fd9 [concrete]
// CHECK:STDOUT:   %Box.Get.specific_fn: <specific function> = specific_function %Box.Get.1ba, @Box.Get(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.751: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %.85d: type = fn_type_with_self_type %Copy.WithSelf.Op.type.751, %Copy.facet.46e [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.49e: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.7f0: %Int.as.Copy.impl.Op.type.49e = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn.a7e: <specific function> = specific_function %Int.as.Copy.impl.Op.7f0, @Int.as.Copy.impl.Op(%int_64) [concrete]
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
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.AddWith: %AddWith.type.2ef = import_ref Core//prelude/operators/arithmetic, AddWith, loaded [concrete = constants.%AddWith.generic]
// CHECK:STDOUT:   %Core.import_ref.770450.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.622: @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.bd5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.339)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.f9e = impl_witness_table (%Core.import_ref.770450.1, %Core.import_ref.622), @Int.as.AddWith.impl.05a [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.4ee: @Int.as.AddWith.impl.3bc.%Int.as.AddWith.impl.Op.type.2 (%Int.as.AddWith.impl.Op.type.029bbd.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.3bc.%Int.as.AddWith.impl.Op.2 (constants.%Int.as.AddWith.impl.Op.c90407.1)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.add = impl_witness_table (%Core.import_ref.770450.2, %Core.import_ref.4ee), @Int.as.AddWith.impl.3bc [concrete]
// CHECK:STDOUT:   %Core.Op.b91: @Int.as.AddWith.impl.3bc.%Int.as.AddWith.impl.Op.type.1 (%Int.as.AddWith.impl.Op.type.029bbd.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddWith.impl.3bc.%Int.as.AddWith.impl.Op.1 (constants.%Int.as.AddWith.impl.Op.c90407.2)]
// CHECK:STDOUT:   %Core.AssignWith: %AssignWith.type.90a = import_ref Core//prelude/operators/assign, AssignWith, loaded [concrete = constants.%AssignWith.generic]
// CHECK:STDOUT:   %Core.import_ref.f9c: @Int.as.AssignWith.impl.749.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.b9a) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.749.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.924)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.b72 = impl_witness_table (%Core.import_ref.f9c), @Int.as.AssignWith.impl.749 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.As: %As.type.116 = import_ref Core//prelude/operators/as, As, loaded [concrete = constants.%As.generic]
// CHECK:STDOUT:   %Core.import_ref.b99: @Core.IntLiteral.as.As.impl.22c.%Core.IntLiteral.as.As.impl.Convert.type (%Core.IntLiteral.as.As.impl.Convert.type.465) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.As.impl.22c.%Core.IntLiteral.as.As.impl.Convert (constants.%Core.IntLiteral.as.As.impl.Convert.34c)]
// CHECK:STDOUT:   %As.impl_witness_table.8db = impl_witness_table (%Core.import_ref.b99), @Core.IntLiteral.as.As.impl.22c [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Box.decl: %Box.type = class_decl @Box [concrete = constants.%Box.generic] {
// CHECK:STDOUT:     %T.patt.loc5_12.1: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_12.2 (constants.%T.patt.d0f)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc5: type = splice_block %Copy.ref [concrete = constants.%Copy.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc5_12.2: %Copy.type = symbolic_binding T, 0 [symbolic = %T.loc5_12.1 (constants.%T.ceb)]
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
// CHECK:STDOUT:   %T.patt.loc5_12.2: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_12.2 (constants.%T.patt.d0f)]
// CHECK:STDOUT:   %T.loc5_12.1: %Copy.type = symbolic_binding T, 0 [symbolic = %T.loc5_12.1 (constants.%T.ceb)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.loc6_12.2: type = facet_access_type %T.loc5_12.1 [symbolic = %T.as_type.loc6_12.2 (constants.%T.as_type.501)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.as_type.loc6_12.2 [symbolic = %require_complete (constants.%require_complete.19d)]
// CHECK:STDOUT:   %Box: type = class_type @Box, @Box(%T.loc5_12.1) [symbolic = %Box (constants.%Box.84d)]
// CHECK:STDOUT:   %Box.elem.loc6: type = unbound_element_type %Box, %T.as_type.loc6_12.2 [symbolic = %Box.elem.loc6 (constants.%Box.elem.ad9)]
// CHECK:STDOUT:   %Box.elem.loc7: type = unbound_element_type %Box, constants.%i32 [symbolic = %Box.elem.loc7 (constants.%Box.elem.6c1)]
// CHECK:STDOUT:   %Box.Make.type: type = fn_type @Box.Make, @Box(%T.loc5_12.1) [symbolic = %Box.Make.type (constants.%Box.Make.type.f75)]
// CHECK:STDOUT:   %Box.Make: @Box.%Box.Make.type (%Box.Make.type.f75) = struct_value () [symbolic = %Box.Make (constants.%Box.Make.a40)]
// CHECK:STDOUT:   %Box.Add.type.loc9: type = fn_type @Box.Add.loc9, @Box(%T.loc5_12.1) [symbolic = %Box.Add.type.loc9 (constants.%Box.Add.type.6420b3.1)]
// CHECK:STDOUT:   %Box.Add.loc9: @Box.%Box.Add.type.loc9 (%Box.Add.type.6420b3.1) = struct_value () [symbolic = %Box.Add.loc9 (constants.%Box.Add.4d6735.1)]
// CHECK:STDOUT:   %Box.Add.overload_set.type: type = overload_set_type @Box.Add.overload_set, @Box(%T.loc5_12.1) [symbolic = %Box.Add.overload_set.type (constants.%Box.Add.overload_set.type.5b8)]
// CHECK:STDOUT:   %Box.Add.overload_set.value.loc9_37.2: @Box.%Box.Add.overload_set.type (%Box.Add.overload_set.type.5b8) = overload_set_value @Box.Add.overload_set [symbolic = %Box.Add.overload_set.value.loc9_37.2 (constants.%Box.Add.overload_set.value.12c)]
// CHECK:STDOUT:   %Box.Add.type.loc10: type = fn_type @Box.Add.loc10, @Box(%T.loc5_12.1) [symbolic = %Box.Add.type.loc10 (constants.%Box.Add.type.6420b3.2)]
// CHECK:STDOUT:   %Box.Add.loc10: @Box.%Box.Add.type.loc10 (%Box.Add.type.6420b3.2) = struct_value () [symbolic = %Box.Add.loc10 (constants.%Box.Add.4d6735.2)]
// CHECK:STDOUT:   %Box.Get.type: type = fn_type @Box.Get, @Box(%T.loc5_12.1) [symbolic = %Box.Get.type (constants.%Box.Get.type.aac)]
// CHECK:STDOUT:   %Box.Get: @Box.%Box.Get.type (%Box.Get.type.aac) = struct_value () [symbolic = %Box.Get (constants.%Box.Get.e4e)]
// CHECK:STDOUT:   %struct_type.tag.total: type = struct_type {.tag: @Box.%T.as_type.loc6_12.2 (%T.as_type.501), .total: %i32} [symbolic = %struct_type.tag.total (constants.%struct_type.tag.total.bf0)]
// CHECK:STDOUT:   %complete_type.loc12_1.2: <witness> = complete_type_witness %struct_type.tag.total [symbolic = %complete_type.loc12_1.2 (constants.%complete_type.5bf)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %field_decl.loc6: @Box.%Box.elem.loc6 (%Box.elem.ad9) = field_decl tag, element0, %.loc6 [concrete] in {
// CHECK:STDOUT:       %T.ref: %Copy.type = name_ref T, %T.loc5_12.2 [symbolic = %T.loc5_12.1 (constants.%T.ceb)]
// CHECK:STDOUT:       %T.as_type.loc6_12.1: type = facet_access_type %T.ref [symbolic = %T.as_type.loc6_12.2 (constants.%T.as_type.501)]
// CHECK:STDOUT:       %.loc6: type = converted %T.ref, %T.as_type.loc6_12.1 [symbolic = %T.as_type.loc6_12.2 (constants.%T.as_type.501)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %field_decl.loc7: @Box.%Box.elem.loc7 (%Box.elem.6c1) = field_decl total, element1, %i32 [concrete] in {
// CHECK:STDOUT:       %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Box.Make.decl: @Box.%Box.Make.type (%Box.Make.type.f75) = fn_decl @Box.Make [symbolic = @Box.%Box.Make (constants.%Box.Make.a40)] {
// CHECK:STDOUT:       %x.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%x.param_patt]
// CHECK:STDOUT:       %x.patt: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt [concrete = constants.%x.patt.0f7]
// CHECK:STDOUT:       %t.param_patt.loc8_20.1: @Box.Make.%pattern_type.loc8_20 (%pattern_type.e86ed7.2) = value_param_pattern [symbolic = %t.param_patt.loc8_20.2 (constants.%t.param_patt.0b2)]
// CHECK:STDOUT:       %t.patt.loc8_20.1: @Box.Make.%pattern_type.loc8_20 (%pattern_type.e86ed7.2) = wrapper_binding_pattern t, %t.param_patt.loc8_20.1 [symbolic = %t.patt.loc8_20.2 (constants.%t.patt.374)]
// CHECK:STDOUT:       %return.param_patt.loc8_33.1: @Box.Make.%pattern_type.loc8_33 (%pattern_type.8d8) = out_param_pattern [symbolic = %return.param_patt.loc8_33.2 (constants.%return.param_patt.724)]
// CHECK:STDOUT:       %return.patt.loc8_25.1: @Box.Make.%pattern_type.loc8_33 (%pattern_type.8d8) = return_slot_pattern %return.param_patt.loc8_33.1, %Box.loc8_33.2 [symbolic = %return.patt.loc8_25.2 (constants.%return.patt.7f6)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %Box.ref: %Box.type = name_ref Box, file.%Box.decl [concrete = constants.%Box.generic]
// CHECK:STDOUT:       %.loc8_32: %Copy.type = specific_constant @Box.%T.loc5_12.2, @Box(constants.%T.ceb) [symbolic = %T (constants.%T.ceb)]
// CHECK:STDOUT:       %T.ref.loc8_32: %Copy.type = name_ref T, %.loc8_32 [symbolic = %T (constants.%T.ceb)]
// CHECK:STDOUT:       %Box.loc8_33.2: type = class_type @Box, @Box(constants.%T.ceb) [symbolic = %Box.loc8_33.1 (constants.%Box.84d)]
// CHECK:STDOUT:       %.loc8_33.2: Core.Form = init_form %Box.loc8_33.2 [symbolic = %.loc8_33.1 (constants.%.d1a)]
// CHECK:STDOUT:       %x.param: %i32 = value_param call_param0
// CHECK:STDOUT:       %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %x: %i32 = wrapper_binding x, %x.param
// CHECK:STDOUT:       %t.param: @Box.Make.%T.as_type.loc8_22.1 (%T.as_type.501) = value_param call_param1
// CHECK:STDOUT:       %.loc8_22.1: type = splice_block %.loc8_22.3 [symbolic = %T.as_type.loc8_22.1 (constants.%T.as_type.501)] {
// CHECK:STDOUT:         %.loc8_22.2: %Copy.type = specific_constant @Box.%T.loc5_12.2, @Box(constants.%T.ceb) [symbolic = %T (constants.%T.ceb)]
// CHECK:STDOUT:         %T.ref.loc8_22: %Copy.type = name_ref T, %.loc8_22.2 [symbolic = %T (constants.%T.ceb)]
// CHECK:STDOUT:         %T.as_type.loc8_22.2: type = facet_access_type %T.ref.loc8_22 [symbolic = %T.as_type.loc8_22.1 (constants.%T.as_type.501)]
// CHECK:STDOUT:         %.loc8_22.3: type = converted %T.ref.loc8_22, %T.as_type.loc8_22.2 [symbolic = %T.as_type.loc8_22.1 (constants.%T.as_type.501)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %t: @Box.Make.%T.as_type.loc8_22.1 (%T.as_type.501) = wrapper_binding t, %t.param
// CHECK:STDOUT:       %return.param: ref @Box.Make.%Box.loc8_33.1 (%Box.84d) = out_param call_param2
// CHECK:STDOUT:       %return: ref @Box.Make.%Box.loc8_33.1 (%Box.84d) = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Box.Add.decl.loc9: @Box.%Box.Add.type.loc9 (%Box.Add.type.6420b3.1) = fn_decl @Box.Add.loc9 [symbolic = @Box.%Box.Add.loc9 (constants.%Box.Add.4d6735.1)] {
// CHECK:STDOUT:       %self.param_patt.loc9_23.1: @Box.Add.loc9.%pattern_type (%pattern_type.8d8) = ref_param_pattern [symbolic = %self.param_patt.loc9_23.2 (constants.%self.param_patt.ae7)]
// CHECK:STDOUT:       %self.patt.loc9_23.1: @Box.Add.loc9.%pattern_type (%pattern_type.8d8) = wrapper_binding_pattern self, %self.param_patt.loc9_23.1 [symbolic = %self.patt.loc9_23.2 (constants.%self.patt.cb7)]
// CHECK:STDOUT:       %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:       %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %self.param: ref @Box.Add.loc9.%Box (%Box.84d) = ref_param call_param0
// CHECK:STDOUT:       %.loc9_23.1: type = splice_block %Self.ref [symbolic = %Box (constants.%Box.84d)] {
// CHECK:STDOUT:         %.loc9_23.2: type = specific_constant constants.%Box.84d, @Box(constants.%T.ceb) [symbolic = %Box (constants.%Box.84d)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc9_23.2 [symbolic = %Box (constants.%Box.84d)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: ref @Box.Add.loc9.%Box (%Box.84d) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %n.param: %i32 = value_param call_param1
// CHECK:STDOUT:       %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Box.Add.overload_set.value.loc9_37.1: @Box.%Box.Add.overload_set.type (%Box.Add.overload_set.type.5b8) = overload_set_value @Box.Add.overload_set [symbolic = %Box.Add.overload_set.value.loc9_37.2 (constants.%Box.Add.overload_set.value.12c)]
// CHECK:STDOUT:     %Box.Add.decl.loc10: @Box.%Box.Add.type.loc10 (%Box.Add.type.6420b3.2) = fn_decl @Box.Add.loc10 [symbolic = @Box.%Box.Add.loc10 (constants.%Box.Add.4d6735.2)] {
// CHECK:STDOUT:       %self.param_patt.loc10_23.1: @Box.Add.loc10.%pattern_type (%pattern_type.8d8) = ref_param_pattern [symbolic = %self.param_patt.loc10_23.2 (constants.%self.param_patt.ae7)]
// CHECK:STDOUT:       %self.patt.loc10_23.1: @Box.Add.loc10.%pattern_type (%pattern_type.8d8) = wrapper_binding_pattern self, %self.param_patt.loc10_23.1 [symbolic = %self.patt.loc10_23.2 (constants.%self.patt.cb7)]
// CHECK:STDOUT:       %b.param_patt: %pattern_type.831 = value_param_pattern [concrete = constants.%b.param_patt]
// CHECK:STDOUT:       %b.patt: %pattern_type.831 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.d80]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %self.param: ref @Box.Add.loc10.%Box (%Box.84d) = ref_param call_param0
// CHECK:STDOUT:       %.loc10_23.1: type = splice_block %Self.ref [symbolic = %Box (constants.%Box.84d)] {
// CHECK:STDOUT:         %.loc10_23.2: type = specific_constant constants.%Box.84d, @Box(constants.%T.ceb) [symbolic = %Box (constants.%Box.84d)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc10_23.2 [symbolic = %Box (constants.%Box.84d)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: ref @Box.Add.loc10.%Box (%Box.84d) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %b.param: bool = value_param call_param1
// CHECK:STDOUT:       %.loc10_32: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:       %b: bool = wrapper_binding b, %b.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Box.Get.decl: @Box.%Box.Get.type (%Box.Get.type.aac) = fn_decl @Box.Get [symbolic = @Box.%Box.Get (constants.%Box.Get.e4e)] {
// CHECK:STDOUT:       %self.param_patt.loc11_10.1: @Box.Get.%pattern_type (%pattern_type.8d8) = value_param_pattern [symbolic = %self.param_patt.loc11_10.2 (constants.%self.param_patt.9f3)]
// CHECK:STDOUT:       %self.patt.loc11_10.1: @Box.Get.%pattern_type (%pattern_type.8d8) = wrapper_binding_pattern self, %self.param_patt.loc11_10.1 [symbolic = %self.patt.loc11_10.2 (constants.%self.patt.101)]
// CHECK:STDOUT:       %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:       %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %.loc11_19: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:       %self.param: @Box.Get.%Box (%Box.84d) = value_param call_param0
// CHECK:STDOUT:       %.loc11_10.1: type = splice_block %Self.ref [symbolic = %Box (constants.%Box.84d)] {
// CHECK:STDOUT:         %.loc11_10.2: type = specific_constant constants.%Box.84d, @Box(constants.%T.ceb) [symbolic = %Box (constants.%Box.84d)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc11_10.2 [symbolic = %Box (constants.%Box.84d)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @Box.Get.%Box (%Box.84d) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:       %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %complete_type.loc12_1.1: <witness> = complete_type_witness constants.%struct_type.tag.total.bf0 [symbolic = %complete_type.loc12_1.2 (constants.%complete_type.5bf)]
// CHECK:STDOUT:     complete_type_witness = %complete_type.loc12_1.1
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%Box.84d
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
// CHECK:STDOUT:   %T: %Copy.type = symbolic_binding T, 0 [symbolic = %T (constants.%T.ceb)]
// CHECK:STDOUT:   %T.as_type.loc8_22.1: type = facet_access_type %T [symbolic = %T.as_type.loc8_22.1 (constants.%T.as_type.501)]
// CHECK:STDOUT:   %pattern_type.loc8_20: type = pattern_type %T.as_type.loc8_22.1 [symbolic = %pattern_type.loc8_20 (constants.%pattern_type.e86ed7.2)]
// CHECK:STDOUT:   %t.param_patt.loc8_20.2: @Box.Make.%pattern_type.loc8_20 (%pattern_type.e86ed7.2) = value_param_pattern [symbolic = %t.param_patt.loc8_20.2 (constants.%t.param_patt.0b2)]
// CHECK:STDOUT:   %t.patt.loc8_20.2: @Box.Make.%pattern_type.loc8_20 (%pattern_type.e86ed7.2) = wrapper_binding_pattern t, %t.param_patt.loc8_20.2 [symbolic = %t.patt.loc8_20.2 (constants.%t.patt.374)]
// CHECK:STDOUT:   %Box.loc8_33.1: type = class_type @Box, @Box(%T) [symbolic = %Box.loc8_33.1 (constants.%Box.84d)]
// CHECK:STDOUT:   %.loc8_33.1: Core.Form = init_form %Box.loc8_33.1 [symbolic = %.loc8_33.1 (constants.%.d1a)]
// CHECK:STDOUT:   %pattern_type.loc8_33: type = pattern_type %Box.loc8_33.1 [symbolic = %pattern_type.loc8_33 (constants.%pattern_type.8d8)]
// CHECK:STDOUT:   %return.param_patt.loc8_33.2: @Box.Make.%pattern_type.loc8_33 (%pattern_type.8d8) = out_param_pattern [symbolic = %return.param_patt.loc8_33.2 (constants.%return.param_patt.724)]
// CHECK:STDOUT:   %return.patt.loc8_25.2: @Box.Make.%pattern_type.loc8_33 (%pattern_type.8d8) = return_slot_pattern %return.param_patt.loc8_33.2, %Box.loc8_33.1 [symbolic = %return.patt.loc8_25.2 (constants.%return.patt.7f6)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc8_20: <witness> = require_complete_type %T.as_type.loc8_22.1 [symbolic = %require_complete.loc8_20 (constants.%require_complete.19d)]
// CHECK:STDOUT:   %require_complete.loc8_25: <witness> = require_complete_type %Box.loc8_33.1 [symbolic = %require_complete.loc8_25 (constants.%require_complete.358)]
// CHECK:STDOUT:   %struct_type.tag.total: type = struct_type {.tag: @Box.Make.%T.as_type.loc8_22.1 (%T.as_type.501), .total: %i32} [symbolic = %struct_type.tag.total (constants.%struct_type.tag.total.bf0)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%T) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.19c6e5.2)]
// CHECK:STDOUT:   %.loc8_52: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %T [symbolic = %.loc8_52 (constants.%.544)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %T, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.765)]
// CHECK:STDOUT:   %impl.elem0.loc8_52.2: @Box.Make.%.loc8_52 (%.544) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc8_52.2 (constants.%impl.elem0.cfd)]
// CHECK:STDOUT:   %specific_impl_fn.loc8_52.2: <specific function> = specific_impl_function %impl.elem0.loc8_52.2, @Copy.WithSelf.Op(%T) [symbolic = %specific_impl_fn.loc8_52.2 (constants.%specific_impl_fn.a4e)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: %i32, %t.param: @Box.Make.%T.as_type.loc8_22.1 (%T.as_type.501)) -> out %return.param: @Box.Make.%Box.loc8_33.1 (%Box.84d) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %t.ref: @Box.Make.%T.as_type.loc8_22.1 (%T.as_type.501) = name_ref t, %t
// CHECK:STDOUT:     %x.ref: %i32 = name_ref x, %x
// CHECK:STDOUT:     %.loc8_65.1: @Box.Make.%struct_type.tag.total (%struct_type.tag.total.bf0) = struct_literal (%t.ref, %x.ref)
// CHECK:STDOUT:     %impl.elem0.loc8_52.1: @Box.Make.%.loc8_52 (%.544) = impl_witness_access constants.%Copy.lookup_impl_witness.765, element0 [symbolic = %impl.elem0.loc8_52.2 (constants.%impl.elem0.cfd)]
// CHECK:STDOUT:     %bound_method.loc8_52.1: <bound method> = bound_method %t.ref, %impl.elem0.loc8_52.1
// CHECK:STDOUT:     %specific_impl_fn.loc8_52.1: <specific function> = specific_impl_function %impl.elem0.loc8_52.1, @Copy.WithSelf.Op(constants.%T.ceb) [symbolic = %specific_impl_fn.loc8_52.2 (constants.%specific_impl_fn.a4e)]
// CHECK:STDOUT:     %bound_method.loc8_52.2: <bound method> = bound_method %t.ref, %specific_impl_fn.loc8_52.1
// CHECK:STDOUT:     %.loc8_65.2: ref @Box.Make.%T.as_type.loc8_22.1 (%T.as_type.501) = class_element_access %return.param, element0
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @Box.Make.%T.as_type.loc8_22.1 (%T.as_type.501) to %.loc8_65.2 = call %bound_method.loc8_52.2(%t.ref)
// CHECK:STDOUT:     %.loc8_65.3: init @Box.Make.%T.as_type.loc8_22.1 (%T.as_type.501) to %.loc8_65.2 = in_place_init %Copy.WithSelf.Op.call
// CHECK:STDOUT:     %impl.elem0.loc8_64: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:     %bound_method.loc8_64.1: <bound method> = bound_method %x.ref, %impl.elem0.loc8_64
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0.loc8_64, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.e71]
// CHECK:STDOUT:     %bound_method.loc8_64.2: <bound method> = bound_method %x.ref, %specific_fn
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc8_64.2(%x.ref)
// CHECK:STDOUT:     %.loc8_65.4: ref %i32 = class_element_access %return.param, element1
// CHECK:STDOUT:     %.loc8_65.5: init %i32 to %.loc8_65.4 = in_place_init %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:     %.loc8_65.6: init @Box.Make.%Box.loc8_33.1 (%Box.84d) to %return.param = class_init (%.loc8_65.3, %.loc8_65.5)
// CHECK:STDOUT:     %.loc8_66: init @Box.Make.%Box.loc8_33.1 (%Box.84d) = converted %.loc8_65.1, %.loc8_65.6
// CHECK:STDOUT:     return %.loc8_66 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Box.Add.loc9(@Box.%T.loc5_12.2: %Copy.type) {
// CHECK:STDOUT:   %T: %Copy.type = symbolic_binding T, 0 [symbolic = %T (constants.%T.ceb)]
// CHECK:STDOUT:   %Box: type = class_type @Box, @Box(%T) [symbolic = %Box (constants.%Box.84d)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Box [symbolic = %pattern_type (constants.%pattern_type.8d8)]
// CHECK:STDOUT:   %self.param_patt.loc9_23.2: @Box.Add.loc9.%pattern_type (%pattern_type.8d8) = ref_param_pattern [symbolic = %self.param_patt.loc9_23.2 (constants.%self.param_patt.ae7)]
// CHECK:STDOUT:   %self.patt.loc9_23.2: @Box.Add.loc9.%pattern_type (%pattern_type.8d8) = wrapper_binding_pattern self, %self.param_patt.loc9_23.2 [symbolic = %self.patt.loc9_23.2 (constants.%self.patt.cb7)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Box [symbolic = %require_complete (constants.%require_complete.358)]
// CHECK:STDOUT:   %Box.elem: type = unbound_element_type %Box, constants.%i32 [symbolic = %Box.elem (constants.%Box.elem.6c1)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: ref @Box.Add.loc9.%Box (%Box.84d), %n.param: %i32) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %self.ref.loc9_39: ref @Box.Add.loc9.%Box (%Box.84d) = name_ref self, %self
// CHECK:STDOUT:     %total.ref.loc9_43: @Box.Add.loc9.%Box.elem (%Box.elem.6c1) = name_ref total, @Box.%field_decl.loc7 [concrete = @Box.%field_decl.loc7]
// CHECK:STDOUT:     %.loc9_43: ref %i32 = class_element_access %self.ref.loc9_39, element1
// CHECK:STDOUT:     %self.ref.loc9_52: ref @Box.Add.loc9.%Box (%Box.84d) = name_ref self, %self
// CHECK:STDOUT:     %total.ref.loc9_56: @Box.Add.loc9.%Box.elem (%Box.elem.6c1) = name_ref total, @Box.%field_decl.loc7 [concrete = @Box.%field_decl.loc7]
// CHECK:STDOUT:     %.loc9_56.1: ref %i32 = class_element_access %self.ref.loc9_52, element1
// CHECK:STDOUT:     %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:     %impl.elem1: %.1f1 = impl_witness_access constants.%AddWith.impl_witness.abf, element1 [concrete = constants.%Int.as.AddWith.impl.Op.e4c]
// CHECK:STDOUT:     %bound_method.loc9_63.1: <bound method> = bound_method %.loc9_56.1, %impl.elem1
// CHECK:STDOUT:     %specific_fn.loc9_63: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.453]
// CHECK:STDOUT:     %bound_method.loc9_63.2: <bound method> = bound_method %.loc9_56.1, %specific_fn.loc9_63
// CHECK:STDOUT:     %.loc9_56.2: %i32 = acquire_value %.loc9_56.1
// CHECK:STDOUT:     %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc9_63.2(%.loc9_56.2, %n.ref)
// CHECK:STDOUT:     %impl.elem0: %.f25 = impl_witness_access constants.%AssignWith.impl_witness.ffb, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.bbf]
// CHECK:STDOUT:     %bound_method.loc9_50.1: <bound method> = bound_method %.loc9_43, %impl.elem0
// CHECK:STDOUT:     %specific_fn.loc9_50: <specific function> = specific_function %impl.elem0, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.8e2]
// CHECK:STDOUT:     %bound_method.loc9_50.2: <bound method> = bound_method %.loc9_43, %specific_fn.loc9_50
// CHECK:STDOUT:     %.loc9_63.1: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:     %.loc9_63.2: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc9_63.1
// CHECK:STDOUT:     %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc9_50.2(%.loc9_43, %.loc9_63.2)
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Box.Add.loc10(@Box.%T.loc5_12.2: %Copy.type) {
// CHECK:STDOUT:   %T: %Copy.type = symbolic_binding T, 0 [symbolic = %T (constants.%T.ceb)]
// CHECK:STDOUT:   %Box: type = class_type @Box, @Box(%T) [symbolic = %Box (constants.%Box.84d)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Box [symbolic = %pattern_type (constants.%pattern_type.8d8)]
// CHECK:STDOUT:   %self.param_patt.loc10_23.2: @Box.Add.loc10.%pattern_type (%pattern_type.8d8) = ref_param_pattern [symbolic = %self.param_patt.loc10_23.2 (constants.%self.param_patt.ae7)]
// CHECK:STDOUT:   %self.patt.loc10_23.2: @Box.Add.loc10.%pattern_type (%pattern_type.8d8) = wrapper_binding_pattern self, %self.param_patt.loc10_23.2 [symbolic = %self.patt.loc10_23.2 (constants.%self.patt.cb7)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Box [symbolic = %require_complete (constants.%require_complete.358)]
// CHECK:STDOUT:   %Box.elem: type = unbound_element_type %Box, constants.%i32 [symbolic = %Box.elem (constants.%Box.elem.6c1)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: ref @Box.Add.loc10.%Box (%Box.84d), %b.param: bool) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %b.ref: bool = name_ref b, %b
// CHECK:STDOUT:     if %b.ref br !if.then else br !if.else
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.then:
// CHECK:STDOUT:     %self.ref.loc10_49: ref @Box.Add.loc10.%Box (%Box.84d) = name_ref self, %self
// CHECK:STDOUT:     %total.ref.loc10_53: @Box.Add.loc10.%Box.elem (%Box.elem.6c1) = name_ref total, @Box.%field_decl.loc7 [concrete = @Box.%field_decl.loc7]
// CHECK:STDOUT:     %.loc10_53: ref %i32 = class_element_access %self.ref.loc10_49, element1
// CHECK:STDOUT:     %self.ref.loc10_62: ref @Box.Add.loc10.%Box (%Box.84d) = name_ref self, %self
// CHECK:STDOUT:     %total.ref.loc10_66: @Box.Add.loc10.%Box.elem (%Box.elem.6c1) = name_ref total, @Box.%field_decl.loc7 [concrete = @Box.%field_decl.loc7]
// CHECK:STDOUT:     %.loc10_66.1: ref %i32 = class_element_access %self.ref.loc10_62, element1
// CHECK:STDOUT:     %int_100: Core.IntLiteral = int_value 100 [concrete = constants.%int_100.44f]
// CHECK:STDOUT:     %impl.elem1: %.e2d = impl_witness_access constants.%AddWith.impl_witness.de3, element1 [concrete = constants.%Int.as.AddWith.impl.Op.cfeb39.2]
// CHECK:STDOUT:     %bound_method.loc10_73.1: <bound method> = bound_method %.loc10_66.1, %impl.elem1
// CHECK:STDOUT:     %specific_fn.loc10_73: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.9c7ea8.1]
// CHECK:STDOUT:     %bound_method.loc10_73.2: <bound method> = bound_method %.loc10_66.1, %specific_fn.loc10_73
// CHECK:STDOUT:     %.loc10_66.2: %i32 = acquire_value %.loc10_66.1
// CHECK:STDOUT:     %.loc10_73.1: %Int.as.AddWith.impl.Op.type.333992.1 = specific_constant imports.%Core.Op.b91, @Int.as.AddWith.impl.3bc(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.AddWith.impl.Op.cfeb39.1]
// CHECK:STDOUT:     %Op.ref: %Int.as.AddWith.impl.Op.type.333992.1 = name_ref Op, %.loc10_73.1 [concrete = constants.%Int.as.AddWith.impl.Op.cfeb39.1]
// CHECK:STDOUT:     %Int.as.AddWith.impl.Op.bound: <bound method> = bound_method %.loc10_66.2, %Op.ref
// CHECK:STDOUT:     %Int.as.AddWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.9c7ea8.2]
// CHECK:STDOUT:     %bound_method.loc10_73.3: <bound method> = bound_method %.loc10_66.2, %Int.as.AddWith.impl.Op.specific_fn
// CHECK:STDOUT:     %impl.elem0.loc10_75: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:     %bound_method.loc10_75.1: <bound method> = bound_method %int_100, %impl.elem0.loc10_75 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.112]
// CHECK:STDOUT:     %specific_fn.loc10_75: <specific function> = specific_function %impl.elem0.loc10_75, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc10_75.2: <bound method> = bound_method %int_100, %specific_fn.loc10_75 [concrete = constants.%bound_method.2b6]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc10_75.2(%int_100) [concrete = constants.%int_100.979]
// CHECK:STDOUT:     %.loc10_75.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_100.979]
// CHECK:STDOUT:     %.loc10_75.2: %i32 = converted %int_100, %.loc10_75.1 [concrete = constants.%int_100.979]
// CHECK:STDOUT:     %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc10_73.3(%.loc10_66.2, %.loc10_75.2)
// CHECK:STDOUT:     %impl.elem0.loc10_60: %.f25 = impl_witness_access constants.%AssignWith.impl_witness.ffb, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.bbf]
// CHECK:STDOUT:     %bound_method.loc10_60.1: <bound method> = bound_method %.loc10_53, %impl.elem0.loc10_60
// CHECK:STDOUT:     %specific_fn.loc10_60: <specific function> = specific_function %impl.elem0.loc10_60, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.8e2]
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
// CHECK:STDOUT:   %T: %Copy.type = symbolic_binding T, 0 [symbolic = %T (constants.%T.ceb)]
// CHECK:STDOUT:   %Box: type = class_type @Box, @Box(%T) [symbolic = %Box (constants.%Box.84d)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Box [symbolic = %pattern_type (constants.%pattern_type.8d8)]
// CHECK:STDOUT:   %self.param_patt.loc11_10.2: @Box.Get.%pattern_type (%pattern_type.8d8) = value_param_pattern [symbolic = %self.param_patt.loc11_10.2 (constants.%self.param_patt.9f3)]
// CHECK:STDOUT:   %self.patt.loc11_10.2: @Box.Get.%pattern_type (%pattern_type.8d8) = wrapper_binding_pattern self, %self.param_patt.loc11_10.2 [symbolic = %self.patt.loc11_10.2 (constants.%self.patt.101)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Box [symbolic = %require_complete (constants.%require_complete.358)]
// CHECK:STDOUT:   %Box.elem: type = unbound_element_type %Box, constants.%i32 [symbolic = %Box.elem (constants.%Box.elem.6c1)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @Box.Get.%Box (%Box.84d)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %self.ref: @Box.Get.%Box (%Box.84d) = name_ref self, %self
// CHECK:STDOUT:     %total.ref: @Box.Get.%Box.elem (%Box.elem.6c1) = name_ref total, @Box.%field_decl.loc7 [concrete = @Box.%field_decl.loc7]
// CHECK:STDOUT:     %.loc11_36.1: ref %i32 = class_element_access %self.ref, element1
// CHECK:STDOUT:     %.loc11_36.2: %i32 = acquire_value %.loc11_36.1
// CHECK:STDOUT:     %impl.elem0: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:     %bound_method.loc11_36.1: <bound method> = bound_method %.loc11_36.2, %impl.elem0
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.e71]
// CHECK:STDOUT:     %bound_method.loc11_36.2: <bound method> = bound_method %.loc11_36.2, %specific_fn
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc11_36.2(%.loc11_36.2)
// CHECK:STDOUT:     return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.var: ref %Box.a7f = var_storage %b.var_patt
// CHECK:STDOUT:   %Box.ref.loc15_21: %Box.type = name_ref Box, file.%Box.decl [concrete = constants.%Box.generic]
// CHECK:STDOUT:   %i64.loc15_25: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %Copy.facet.loc15_28: %Copy.type = facet_value %i64.loc15_25, (constants.%Copy.impl_witness.705) [concrete = constants.%Copy.facet.46e]
// CHECK:STDOUT:   %.loc15_28: %Copy.type = converted %i64.loc15_25, %Copy.facet.loc15_28 [concrete = constants.%Copy.facet.46e]
// CHECK:STDOUT:   %Box.loc15_28: type = class_type @Box, @Box(constants.%Copy.facet.46e) [concrete = constants.%Box.a7f]
// CHECK:STDOUT:   %.loc15_29: %Box.Make.type.f63 = specific_constant @Box.%Box.Make.decl, @Box(constants.%Copy.facet.46e) [concrete = constants.%Box.Make.e76]
// CHECK:STDOUT:   %Make.ref: %Box.Make.type.f63 = name_ref Make, %.loc15_29 [concrete = constants.%Box.Make.e76]
// CHECK:STDOUT:   %int_1.loc15: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc15_35: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc15_35.1: <bound method> = bound_method %int_1.loc15, %impl.elem0.loc15_35 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc15_35: <specific function> = specific_function %impl.elem0.loc15_35, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_35.2: <bound method> = bound_method %int_1.loc15, %specific_fn.loc15_35 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15: init %i32 = call %bound_method.loc15_35.2(%int_1.loc15) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc15_35.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc15_35.2: %i32 = converted %int_1.loc15, %.loc15_35.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %i64.loc15_43: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %impl.elem0.loc15_40: %.d0c = impl_witness_access constants.%As.impl_witness.332, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.861]
// CHECK:STDOUT:   %bound_method.loc15_40.1: <bound method> = bound_method %int_0, %impl.elem0.loc15_40 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc15_40: <specific function> = specific_function %impl.elem0.loc15_40, @Core.IntLiteral.as.As.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_40.2: <bound method> = bound_method %int_0, %specific_fn.loc15_40 [concrete = constants.%bound_method.c05]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call: init %i64 = call %bound_method.loc15_40.2(%int_0) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc15_40.1: %i64 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc15_40.2: %i64 = converted %int_0, %.loc15_40.1 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %Box.Make.specific_fn: <specific function> = specific_function %Make.ref, @Box.Make(constants.%Copy.facet.46e) [concrete = constants.%Box.Make.specific_fn]
// CHECK:STDOUT:   %.loc15_3: ref %Box.a7f = splice_block %b.var {}
// CHECK:STDOUT:   %Box.Make.call: init %Box.a7f to %.loc15_3 = call %Box.Make.specific_fn(%.loc15_35.2, %.loc15_40.2)
// CHECK:STDOUT:   assign %b.var, %Box.Make.call
// CHECK:STDOUT:   %.loc15_17.1: type = splice_block %Box.loc15_17 [concrete = constants.%Box.a7f] {
// CHECK:STDOUT:     %Box.ref.loc15_10: %Box.type = name_ref Box, file.%Box.decl [concrete = constants.%Box.generic]
// CHECK:STDOUT:     %i64.loc15_14: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %Copy.facet.loc15_17: %Copy.type = facet_value %i64.loc15_14, (constants.%Copy.impl_witness.705) [concrete = constants.%Copy.facet.46e]
// CHECK:STDOUT:     %.loc15_17.2: %Copy.type = converted %i64.loc15_14, %Copy.facet.loc15_17 [concrete = constants.%Copy.facet.46e]
// CHECK:STDOUT:     %Box.loc15_17: type = class_type @Box, @Box(constants.%Copy.facet.46e) [concrete = constants.%Box.a7f]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b: ref %Box.a7f = wrapper_binding b, %b.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.a7f = ref_binding_pattern b [concrete = constants.%b.patt.c65]
// CHECK:STDOUT:     %b.var_patt: %pattern_type.a7f = var_pattern %b.patt [concrete = constants.%b.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b.ref.loc16: ref %Box.a7f = name_ref b, %b
// CHECK:STDOUT:   %.loc16_4: %Box.Add.overload_set.type.e49 = specific_constant @Box.%Box.Add.overload_set.value.loc9_37.1, @Box(constants.%Copy.facet.46e) [concrete = constants.%Box.Add.overload_set.value.900]
// CHECK:STDOUT:   %Add.ref.loc16_4: %Box.Add.overload_set.type.e49 = name_ref Add, %.loc16_4 [concrete = constants.%Box.Add.overload_set.value.900]
// CHECK:STDOUT:   %bound_method.loc16_4: <bound method> = bound_method %b.ref.loc16, %Add.ref.loc16_4
// CHECK:STDOUT:   %int_1.loc16: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc16_10: %Box.Add.type.780ce2.1 = specific_constant @Box.%Box.Add.decl.loc9, @Box(constants.%Copy.facet.46e) [concrete = constants.%Box.Add.4c613a.1]
// CHECK:STDOUT:   %Add.ref.loc16_10: %Box.Add.type.780ce2.1 = name_ref Add, %.loc16_10 [concrete = constants.%Box.Add.4c613a.1]
// CHECK:STDOUT:   %Box.Add.bound.loc16: <bound method> = bound_method %b.ref.loc16, %Add.ref.loc16_10
// CHECK:STDOUT:   %Box.Add.specific_fn.loc16: <specific function> = specific_function %Add.ref.loc16_10, @Box.Add.loc9(constants.%Copy.facet.46e) [concrete = constants.%Box.Add.specific_fn.ace344.1]
// CHECK:STDOUT:   %bound_method.loc16_10: <bound method> = bound_method %b.ref.loc16, %Box.Add.specific_fn.loc16
// CHECK:STDOUT:   %impl.elem0.loc16: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc16_9.1: <bound method> = bound_method %int_1.loc16, %impl.elem0.loc16 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc16: <specific function> = specific_function %impl.elem0.loc16, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc16_9.2: <bound method> = bound_method %int_1.loc16, %specific_fn.loc16 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16: init %i32 = call %bound_method.loc16_9.2(%int_1.loc16) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc16_9.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc16_9.2: %i32 = converted %int_1.loc16, %.loc16_9.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Box.Add.call.loc16: init %empty_tuple.type = call %bound_method.loc16_10(%b.ref.loc16, %.loc16_9.2)
// CHECK:STDOUT:   %b.ref.loc17: ref %Box.a7f = name_ref b, %b
// CHECK:STDOUT:   %.loc17_4: %Box.Add.overload_set.type.e49 = specific_constant @Box.%Box.Add.overload_set.value.loc9_37.1, @Box(constants.%Copy.facet.46e) [concrete = constants.%Box.Add.overload_set.value.900]
// CHECK:STDOUT:   %Add.ref.loc17_4: %Box.Add.overload_set.type.e49 = name_ref Add, %.loc17_4 [concrete = constants.%Box.Add.overload_set.value.900]
// CHECK:STDOUT:   %bound_method.loc17_4: <bound method> = bound_method %b.ref.loc17, %Add.ref.loc17_4
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %.loc17_13: %Box.Add.type.780ce2.2 = specific_constant @Box.%Box.Add.decl.loc10, @Box(constants.%Copy.facet.46e) [concrete = constants.%Box.Add.4c613a.2]
// CHECK:STDOUT:   %Add.ref.loc17_13: %Box.Add.type.780ce2.2 = name_ref Add, %.loc17_13 [concrete = constants.%Box.Add.4c613a.2]
// CHECK:STDOUT:   %Box.Add.bound.loc17: <bound method> = bound_method %b.ref.loc17, %Add.ref.loc17_13
// CHECK:STDOUT:   %Box.Add.specific_fn.loc17: <specific function> = specific_function %Add.ref.loc17_13, @Box.Add.loc10(constants.%Copy.facet.46e) [concrete = constants.%Box.Add.specific_fn.ace344.2]
// CHECK:STDOUT:   %bound_method.loc17_13: <bound method> = bound_method %b.ref.loc17, %Box.Add.specific_fn.loc17
// CHECK:STDOUT:   %Box.Add.call.loc17: init %empty_tuple.type = call %bound_method.loc17_13(%b.ref.loc17, %true)
// CHECK:STDOUT:   %b.ref.loc18: ref %Box.a7f = name_ref b, %b
// CHECK:STDOUT:   %.loc18_11: %Box.Get.type.1bc = specific_constant @Box.%Box.Get.decl, @Box(constants.%Copy.facet.46e) [concrete = constants.%Box.Get.1ba]
// CHECK:STDOUT:   %Get.ref: %Box.Get.type.1bc = name_ref Get, %.loc18_11 [concrete = constants.%Box.Get.1ba]
// CHECK:STDOUT:   %Box.Get.bound: <bound method> = bound_method %b.ref.loc18, %Get.ref
// CHECK:STDOUT:   %Box.Get.specific_fn: <specific function> = specific_function %Get.ref, @Box.Get(constants.%Copy.facet.46e) [concrete = constants.%Box.Get.specific_fn]
// CHECK:STDOUT:   %bound_method.loc18: <bound method> = bound_method %b.ref.loc18, %Box.Get.specific_fn
// CHECK:STDOUT:   %.loc18_10: %Box.a7f = acquire_value %b.ref.loc18
// CHECK:STDOUT:   %Box.Get.call: init %i32 = call %bound_method.loc18(%.loc18_10)
// CHECK:STDOUT:   return %Box.Get.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_3.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc15_3.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_3.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc15_3.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_3.3(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc15_3.3(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_3.4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc15_3.4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_3.5(%self.param: ref %Box.a7f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc15_3.5(%self.param: ref %Box.a7f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Box(constants.%T.ceb) {
// CHECK:STDOUT:   %T.patt.loc5_12.2 => constants.%T.patt.d0f
// CHECK:STDOUT:   %T.loc5_12.1 => constants.%T.ceb
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.loc6_12.2 => constants.%T.as_type.501
// CHECK:STDOUT:   %require_complete => constants.%require_complete.19d
// CHECK:STDOUT:   %Box => constants.%Box.84d
// CHECK:STDOUT:   %Box.elem.loc6 => constants.%Box.elem.ad9
// CHECK:STDOUT:   %Box.elem.loc7 => constants.%Box.elem.6c1
// CHECK:STDOUT:   %Box.Make.type => constants.%Box.Make.type.f75
// CHECK:STDOUT:   %Box.Make => constants.%Box.Make.a40
// CHECK:STDOUT:   %Box.Add.type.loc9 => constants.%Box.Add.type.6420b3.1
// CHECK:STDOUT:   %Box.Add.loc9 => constants.%Box.Add.4d6735.1
// CHECK:STDOUT:   %Box.Add.overload_set.type => constants.%Box.Add.overload_set.type.5b8
// CHECK:STDOUT:   %Box.Add.overload_set.value.loc9_37.2 => constants.%Box.Add.overload_set.value.12c
// CHECK:STDOUT:   %Box.Add.type.loc10 => constants.%Box.Add.type.6420b3.2
// CHECK:STDOUT:   %Box.Add.loc10 => constants.%Box.Add.4d6735.2
// CHECK:STDOUT:   %Box.Get.type => constants.%Box.Get.type.aac
// CHECK:STDOUT:   %Box.Get => constants.%Box.Get.e4e
// CHECK:STDOUT:   %struct_type.tag.total => constants.%struct_type.tag.total.bf0
// CHECK:STDOUT:   %complete_type.loc12_1.2 => constants.%complete_type.5bf
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Box.Make(constants.%T.ceb) {
// CHECK:STDOUT:   %T => constants.%T.ceb
// CHECK:STDOUT:   %T.as_type.loc8_22.1 => constants.%T.as_type.501
// CHECK:STDOUT:   %pattern_type.loc8_20 => constants.%pattern_type.e86ed7.2
// CHECK:STDOUT:   %t.param_patt.loc8_20.2 => constants.%t.param_patt.0b2
// CHECK:STDOUT:   %t.patt.loc8_20.2 => constants.%t.patt.374
// CHECK:STDOUT:   %Box.loc8_33.1 => constants.%Box.84d
// CHECK:STDOUT:   %.loc8_33.1 => constants.%.d1a
// CHECK:STDOUT:   %pattern_type.loc8_33 => constants.%pattern_type.8d8
// CHECK:STDOUT:   %return.param_patt.loc8_33.2 => constants.%return.param_patt.724
// CHECK:STDOUT:   %return.patt.loc8_25.2 => constants.%return.patt.7f6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Box.Add.loc9(constants.%T.ceb) {
// CHECK:STDOUT:   %T => constants.%T.ceb
// CHECK:STDOUT:   %Box => constants.%Box.84d
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.8d8
// CHECK:STDOUT:   %self.param_patt.loc9_23.2 => constants.%self.param_patt.ae7
// CHECK:STDOUT:   %self.patt.loc9_23.2 => constants.%self.patt.cb7
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Box.Add.loc10(constants.%T.ceb) {
// CHECK:STDOUT:   %T => constants.%T.ceb
// CHECK:STDOUT:   %Box => constants.%Box.84d
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.8d8
// CHECK:STDOUT:   %self.param_patt.loc10_23.2 => constants.%self.param_patt.ae7
// CHECK:STDOUT:   %self.patt.loc10_23.2 => constants.%self.patt.cb7
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Box.Get(constants.%T.ceb) {
// CHECK:STDOUT:   %T => constants.%T.ceb
// CHECK:STDOUT:   %Box => constants.%Box.84d
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.8d8
// CHECK:STDOUT:   %self.param_patt.loc11_10.2 => constants.%self.param_patt.9f3
// CHECK:STDOUT:   %self.patt.loc11_10.2 => constants.%self.patt.101
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Box(constants.%Copy.facet.46e) {
// CHECK:STDOUT:   %T.patt.loc5_12.2 => constants.%T.patt.d0f
// CHECK:STDOUT:   %T.loc5_12.1 => constants.%Copy.facet.46e
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.loc6_12.2 => constants.%i64
// CHECK:STDOUT:   %require_complete => constants.%complete_type.4a1
// CHECK:STDOUT:   %Box => constants.%Box.a7f
// CHECK:STDOUT:   %Box.elem.loc6 => constants.%Box.elem.61d
// CHECK:STDOUT:   %Box.elem.loc7 => constants.%Box.elem.ee6
// CHECK:STDOUT:   %Box.Make.type => constants.%Box.Make.type.f63
// CHECK:STDOUT:   %Box.Make => constants.%Box.Make.e76
// CHECK:STDOUT:   %Box.Add.type.loc9 => constants.%Box.Add.type.780ce2.1
// CHECK:STDOUT:   %Box.Add.loc9 => constants.%Box.Add.4c613a.1
// CHECK:STDOUT:   %Box.Add.overload_set.type => constants.%Box.Add.overload_set.type.e49
// CHECK:STDOUT:   %Box.Add.overload_set.value.loc9_37.2 => constants.%Box.Add.overload_set.value.900
// CHECK:STDOUT:   %Box.Add.type.loc10 => constants.%Box.Add.type.780ce2.2
// CHECK:STDOUT:   %Box.Add.loc10 => constants.%Box.Add.4c613a.2
// CHECK:STDOUT:   %Box.Get.type => constants.%Box.Get.type.1bc
// CHECK:STDOUT:   %Box.Get => constants.%Box.Get.1ba
// CHECK:STDOUT:   %struct_type.tag.total => constants.%struct_type.tag.total.f41
// CHECK:STDOUT:   %complete_type.loc12_1.2 => constants.%complete_type.670
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Box.Make(constants.%Copy.facet.46e) {
// CHECK:STDOUT:   %T => constants.%Copy.facet.46e
// CHECK:STDOUT:   %T.as_type.loc8_22.1 => constants.%i64
// CHECK:STDOUT:   %pattern_type.loc8_20 => constants.%pattern_type.c0e
// CHECK:STDOUT:   %t.param_patt.loc8_20.2 => constants.%t.param_patt.31d
// CHECK:STDOUT:   %t.patt.loc8_20.2 => constants.%t.patt.6ff
// CHECK:STDOUT:   %Box.loc8_33.1 => constants.%Box.a7f
// CHECK:STDOUT:   %.loc8_33.1 => constants.%.adf
// CHECK:STDOUT:   %pattern_type.loc8_33 => constants.%pattern_type.a7f
// CHECK:STDOUT:   %return.param_patt.loc8_33.2 => constants.%return.param_patt.998
// CHECK:STDOUT:   %return.patt.loc8_25.2 => constants.%return.patt.ed0
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc8_20 => constants.%complete_type.4a1
// CHECK:STDOUT:   %require_complete.loc8_25 => constants.%complete_type.670
// CHECK:STDOUT:   %struct_type.tag.total => constants.%struct_type.tag.total.f41
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.751
// CHECK:STDOUT:   %.loc8_52 => constants.%.85d
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.impl_witness.705
// CHECK:STDOUT:   %impl.elem0.loc8_52.2 => constants.%Int.as.Copy.impl.Op.7f0
// CHECK:STDOUT:   %specific_impl_fn.loc8_52.2 => constants.%Int.as.Copy.impl.Op.specific_fn.a7e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Box.Add.loc9(constants.%Copy.facet.46e) {
// CHECK:STDOUT:   %T => constants.%Copy.facet.46e
// CHECK:STDOUT:   %Box => constants.%Box.a7f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.a7f
// CHECK:STDOUT:   %self.param_patt.loc9_23.2 => constants.%self.param_patt.cfd
// CHECK:STDOUT:   %self.patt.loc9_23.2 => constants.%self.patt.ce1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.670
// CHECK:STDOUT:   %Box.elem => constants.%Box.elem.ee6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Box.Add.loc10(constants.%Copy.facet.46e) {
// CHECK:STDOUT:   %T => constants.%Copy.facet.46e
// CHECK:STDOUT:   %Box => constants.%Box.a7f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.a7f
// CHECK:STDOUT:   %self.param_patt.loc10_23.2 => constants.%self.param_patt.cfd
// CHECK:STDOUT:   %self.patt.loc10_23.2 => constants.%self.patt.ce1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.670
// CHECK:STDOUT:   %Box.elem => constants.%Box.elem.ee6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Box.Get(constants.%Copy.facet.46e) {
// CHECK:STDOUT:   %T => constants.%Copy.facet.46e
// CHECK:STDOUT:   %Box => constants.%Box.a7f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.a7f
// CHECK:STDOUT:   %self.param_patt.loc11_10.2 => constants.%self.param_patt.fd9
// CHECK:STDOUT:   %self.patt.loc11_10.2 => constants.%self.patt.ff5
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.670
// CHECK:STDOUT:   %Box.elem => constants.%Box.elem.ee6
// CHECK:STDOUT: }
// CHECK:STDOUT:
