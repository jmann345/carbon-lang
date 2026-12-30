// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/generic/member_access.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/generic/member_access.carbon

// --- member_access.carbon

library "[[@TEST_NAME]]";

class Class(T: Core.Copy) {
  var x: T;

  fn Get(self) -> T {
    //@dump-sem-ir-begin
    return self.x;
    //@dump-sem-ir-end
  }

  fn GetAddr(ref self) -> T* {
    //@dump-sem-ir-begin
    return &self.x;
    //@dump-sem-ir-end
  }
}

fn DirectFieldAccess(x: Class(i32)) -> i32 {
  //@dump-sem-ir-begin
  return x.x;
  //@dump-sem-ir-end
}

fn MethodCall(x: Class(i32)) -> i32 {
  //@dump-sem-ir-begin
  return x.Get();
  //@dump-sem-ir-end
}

fn AddrMethodCall(p: Class(i32)*) -> i32 {
  //@dump-sem-ir-begin
  return *p->GetAddr();
  //@dump-sem-ir-end
}

// --- static_member_fn_call.carbon

library "[[@TEST_NAME]]";

class Class(T: type) {
  fn Make() -> Class(T) { return {}; }
}

fn StaticMemberFunctionCall(generic T: type) -> Class(T) {
  //@dump-sem-ir-begin
  return Class(T).Make();
  //@dump-sem-ir-end
}

// --- access_private_method_after_specific_eval.carbon

library "[[@TEST_NAME]]";

interface I(T: type) {
  fn F(self, t: T);
}

class A {}
class B {}

impl A as I(B) {
  fn F(unused self, unused b: B) {}
}

class C {
  private fn G(ref self) {
    let a: A = {};
    a.(I(B).F)({});
    self.G();
  }
}

// CHECK:STDOUT: --- member_access.carbon = $member_access
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %pattern_type.966: type = pattern_type %Copy.type [concrete]
// CHECK:STDOUT:   %T.patt.d0f: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.ceb: %Copy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Class.f30: type = class_type @Class, @Class(%T.ceb) [symbolic]
// CHECK:STDOUT:   %T.as_type.501: type = facet_access_type %T.ceb [symbolic]
// CHECK:STDOUT:   %require_complete.19d: <witness> = require_complete_type %T.as_type.501 [symbolic]
// CHECK:STDOUT:   %pattern_type.e86ed7.2: type = pattern_type %T.as_type.501 [symbolic]
// CHECK:STDOUT:   %Class.elem.576: type = unbound_element_type %Class.f30, %T.as_type.501 [symbolic]
// CHECK:STDOUT:   %pattern_type.5a4: type = pattern_type %Class.f30 [symbolic]
// CHECK:STDOUT:   %self.param_patt.69f: %pattern_type.5a4 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.9f1: %pattern_type.5a4 = wrapper_binding_pattern self, %self.param_patt.69f [symbolic]
// CHECK:STDOUT:   %.a4cf31.2: Core.Form = init_form %T.as_type.501 [symbolic]
// CHECK:STDOUT:   %return.param_patt.ae471b.2: %pattern_type.e86ed7.2 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.3af: %pattern_type.e86ed7.2 = return_slot_pattern %return.param_patt.ae471b.2, %T.as_type.501 [symbolic]
// CHECK:STDOUT:   %Class.Get.type.cf9: type = fn_type @Class.Get, @Class(%T.ceb) [symbolic]
// CHECK:STDOUT:   %Class.Get.062: %Class.Get.type.cf9 = struct_value () [symbolic]
// CHECK:STDOUT:   %self.param_patt.e46: %pattern_type.5a4 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.953: %pattern_type.5a4 = wrapper_binding_pattern self, %self.param_patt.e46 [symbolic]
// CHECK:STDOUT:   %ptr.1dc: type = ptr_type %T.as_type.501 [symbolic]
// CHECK:STDOUT:   %.c10: Core.Form = init_form %ptr.1dc [symbolic]
// CHECK:STDOUT:   %pattern_type.2d2: type = pattern_type %ptr.1dc [symbolic]
// CHECK:STDOUT:   %return.param_patt.302: %pattern_type.2d2 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.005: %pattern_type.2d2 = return_slot_pattern %return.param_patt.302, %ptr.1dc [symbolic]
// CHECK:STDOUT:   %Class.GetAddr.type.7b9: type = fn_type @Class.GetAddr, @Class(%T.ceb) [symbolic]
// CHECK:STDOUT:   %Class.GetAddr.717: %Class.GetAddr.type.7b9 = struct_value () [symbolic]
// CHECK:STDOUT:   %struct_type.x.4b1: type = struct_type {.x: %T.as_type.501} [symbolic]
// CHECK:STDOUT:   %complete_type.731: <witness> = complete_type_witness %struct_type.x.4b1 [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.765: <witness> = lookup_impl_witness %T.ceb, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.19c6e5.2: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%T.ceb) [symbolic]
// CHECK:STDOUT:   %.544: type = fn_type_with_self_type %Copy.WithSelf.Op.type.19c6e5.2, %T.ceb [symbolic]
// CHECK:STDOUT:   %impl.elem0.cfd: %.544 = impl_witness_access %Copy.lookup_impl_witness.765, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.a4e: <specific function> = specific_impl_function %impl.elem0.cfd, @Copy.WithSelf.Op(%T.ceb) [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.656: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.d16: %ptr.as.Copy.impl.Op.type.656 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.159: <witness> = lookup_impl_witness %ptr.1dc, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.495: %Copy.type = facet_value %ptr.1dc, (%Copy.lookup_impl_witness.159) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.d13: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.495) [symbolic]
// CHECK:STDOUT:   %.0a0: type = fn_type_with_self_type %Copy.WithSelf.Op.type.d13, %Copy.facet.495 [symbolic]
// CHECK:STDOUT:   %impl.elem0.a51: %.0a0 = impl_witness_access %Copy.lookup_impl_witness.159, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.4b5: <specific function> = specific_impl_function %impl.elem0.a51, @Copy.WithSelf.Op(%Copy.facet.495) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Class.d93: type = class_type @Class, @Class(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %pattern_type.b41: type = pattern_type %Class.d93 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %Class.elem.658: type = unbound_element_type %Class.d93, %i32 [concrete]
// CHECK:STDOUT:   %Class.Get.type.708: type = fn_type @Class.Get, @Class(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %Class.Get.4cf: %Class.Get.type.708 = struct_value () [concrete]
// CHECK:STDOUT:   %Class.GetAddr.type.2c1: type = fn_type @Class.GetAddr, @Class(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %Class.GetAddr.503: %Class.GetAddr.type.2c1 = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.x.991: type = struct_type {.x: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.c49: <witness> = complete_type_witness %struct_type.x.991 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %self.param_patt.8ef: %pattern_type.b41 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.8d5: %pattern_type.b41 = wrapper_binding_pattern self, %self.param_patt.8ef [concrete]
// CHECK:STDOUT:   %Class.Get.specific_fn: <specific function> = specific_function %Class.Get.4cf, @Class.Get(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %ptr.ddd: type = ptr_type %Class.d93 [concrete]
// CHECK:STDOUT:   %self.param_patt.cfa: %pattern_type.b41 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.8d1: %pattern_type.b41 = wrapper_binding_pattern self, %self.param_patt.cfa [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %.43c: Core.Form = init_form %ptr.a17 [concrete]
// CHECK:STDOUT:   %pattern_type.7dc: type = pattern_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %return.param_patt.6e5: %pattern_type.7dc = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.1b4: %pattern_type.7dc = return_slot_pattern %return.param_patt.6e5, %ptr.a17 [concrete]
// CHECK:STDOUT:   %Class.GetAddr.specific_fn: <specific function> = specific_function %Class.GetAddr.503, @Class.GetAddr(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %complete_type.1b1: <witness> = complete_type_witness %ptr.a17 [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.3b2: <witness> = impl_witness imports.%Copy.impl_witness_table.661, @ptr.as.Copy.impl(%i32) [concrete]
// CHECK:STDOUT:   %Copy.facet.45d: %Copy.type = facet_value %ptr.a17, (%Copy.impl_witness.3b2) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.dcb: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.45d) [concrete]
// CHECK:STDOUT:   %.892: type = fn_type_with_self_type %Copy.WithSelf.Op.type.dcb, %Copy.facet.45d [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.590: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%i32) [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.6b2: %ptr.as.Copy.impl.Op.type.590 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %ptr.as.Copy.impl.Op.6b2, @ptr.as.Copy.impl.Op(%i32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e21: @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op.type (%ptr.as.Copy.impl.Op.type.656) = import_ref Core//prelude/parts/copy, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op (constants.%ptr.as.Copy.impl.Op.d16)]
// CHECK:STDOUT:   %Copy.impl_witness_table.661 = impl_witness_table (%Core.import_ref.e21), @ptr.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @Class(%T.loc4_14.2: %Copy.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     complete_type_witness = %complete_type.loc18_1.1
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%Class.f30
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .x = %field_decl
// CHECK:STDOUT:     .Get = %Class.Get.decl
// CHECK:STDOUT:     .GetAddr = %Class.GetAddr.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Class.Get(@Class.%T.loc4_14.2: %Copy.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Class.elem: type = unbound_element_type %Class, %T.as_type.loc7_19.1 [symbolic = %Class.elem (constants.%Class.elem.576)]
// CHECK:STDOUT:   %require_complete.loc9: <witness> = require_complete_type %T.as_type.loc7_19.1 [symbolic = %require_complete.loc9 (constants.%require_complete.19d)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%T) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.19c6e5.2)]
// CHECK:STDOUT:   %.loc9_16.3: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %T [symbolic = %.loc9_16.3 (constants.%.544)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %T, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.765)]
// CHECK:STDOUT:   %impl.elem0.loc9_16.2: @Class.Get.%.loc9_16.3 (%.544) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc9_16.2 (constants.%impl.elem0.cfd)]
// CHECK:STDOUT:   %specific_impl_fn.loc9_16.2: <specific function> = specific_impl_function %impl.elem0.loc9_16.2, @Copy.WithSelf.Op(%T) [symbolic = %specific_impl_fn.loc9_16.2 (constants.%specific_impl_fn.a4e)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @Class.Get.%Class (%Class.f30)) -> out %return.param: @Class.Get.%T.as_type.loc7_19.1 (%T.as_type.501) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %self.ref: @Class.Get.%Class (%Class.f30) = name_ref self, %self
// CHECK:STDOUT:     %x.ref: @Class.Get.%Class.elem (%Class.elem.576) = name_ref x, @Class.%field_decl [concrete = @Class.%field_decl]
// CHECK:STDOUT:     %.loc9_16.1: ref @Class.Get.%T.as_type.loc7_19.1 (%T.as_type.501) = class_element_access %self.ref, element0
// CHECK:STDOUT:     %.loc9_16.2: @Class.Get.%T.as_type.loc7_19.1 (%T.as_type.501) = acquire_value %.loc9_16.1
// CHECK:STDOUT:     %impl.elem0.loc9_16.1: @Class.Get.%.loc9_16.3 (%.544) = impl_witness_access constants.%Copy.lookup_impl_witness.765, element0 [symbolic = %impl.elem0.loc9_16.2 (constants.%impl.elem0.cfd)]
// CHECK:STDOUT:     %bound_method.loc9_16.1: <bound method> = bound_method %.loc9_16.2, %impl.elem0.loc9_16.1
// CHECK:STDOUT:     %specific_impl_fn.loc9_16.1: <specific function> = specific_impl_function %impl.elem0.loc9_16.1, @Copy.WithSelf.Op(constants.%T.ceb) [symbolic = %specific_impl_fn.loc9_16.2 (constants.%specific_impl_fn.a4e)]
// CHECK:STDOUT:     %bound_method.loc9_16.2: <bound method> = bound_method %.loc9_16.2, %specific_impl_fn.loc9_16.1
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @Class.Get.%T.as_type.loc7_19.1 (%T.as_type.501) to %.loc7_19.1 = call %bound_method.loc9_16.2(%.loc9_16.2)
// CHECK:STDOUT:     return %Copy.WithSelf.Op.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Class.GetAddr(@Class.%T.loc4_14.2: %Copy.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Class.elem: type = unbound_element_type %Class, %T.as_type.loc13_28.1 [symbolic = %Class.elem (constants.%Class.elem.576)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %ptr.loc13_28.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.159)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %ptr.loc13_28.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet.495)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.d13)]
// CHECK:STDOUT:   %.loc15_12: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc15_12 (constants.%.0a0)]
// CHECK:STDOUT:   %impl.elem0.loc15_12.2: @Class.GetAddr.%.loc15_12 (%.0a0) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc15_12.2 (constants.%impl.elem0.a51)]
// CHECK:STDOUT:   %specific_impl_fn.loc15_12.2: <specific function> = specific_impl_function %impl.elem0.loc15_12.2, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc15_12.2 (constants.%specific_impl_fn.4b5)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: ref @Class.GetAddr.%Class (%Class.f30)) -> out %return.param: @Class.GetAddr.%ptr.loc13_28.1 (%ptr.1dc) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %self.ref: ref @Class.GetAddr.%Class (%Class.f30) = name_ref self, %self
// CHECK:STDOUT:     %x.ref: @Class.GetAddr.%Class.elem (%Class.elem.576) = name_ref x, @Class.%field_decl [concrete = @Class.%field_decl]
// CHECK:STDOUT:     %.loc15_17: ref @Class.GetAddr.%T.as_type.loc13_28.1 (%T.as_type.501) = class_element_access %self.ref, element0
// CHECK:STDOUT:     %addr: @Class.GetAddr.%ptr.loc13_28.1 (%ptr.1dc) = addr_of %.loc15_17
// CHECK:STDOUT:     %impl.elem0.loc15_12.1: @Class.GetAddr.%.loc15_12 (%.0a0) = impl_witness_access constants.%Copy.lookup_impl_witness.159, element0 [symbolic = %impl.elem0.loc15_12.2 (constants.%impl.elem0.a51)]
// CHECK:STDOUT:     %bound_method.loc15_12.1: <bound method> = bound_method %addr, %impl.elem0.loc15_12.1
// CHECK:STDOUT:     %specific_impl_fn.loc15_12.1: <specific function> = specific_impl_function %impl.elem0.loc15_12.1, @Copy.WithSelf.Op(constants.%Copy.facet.495) [symbolic = %specific_impl_fn.loc15_12.2 (constants.%specific_impl_fn.4b5)]
// CHECK:STDOUT:     %bound_method.loc15_12.2: <bound method> = bound_method %addr, %specific_impl_fn.loc15_12.1
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @Class.GetAddr.%ptr.loc13_28.1 (%ptr.1dc) = call %bound_method.loc15_12.2(%addr)
// CHECK:STDOUT:     return %Copy.WithSelf.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DirectFieldAccess(%x.param: %Class.d93) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref.loc22_10: %Class.d93 = name_ref x, %x
// CHECK:STDOUT:   %x.ref.loc22_11: %Class.elem.658 = name_ref x, @Class.%field_decl [concrete = @Class.%field_decl]
// CHECK:STDOUT:   %.loc22_11.1: ref %i32 = class_element_access %x.ref.loc22_10, element0
// CHECK:STDOUT:   %.loc22_11.2: %i32 = acquire_value %.loc22_11.1
// CHECK:STDOUT:   %impl.elem0: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc22_11.1: <bound method> = bound_method %.loc22_11.2, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc22_11.2: <bound method> = bound_method %.loc22_11.2, %specific_fn
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc22_11.2(%.loc22_11.2)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @MethodCall(%x.param: %Class.d93) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref: %Class.d93 = name_ref x, %x
// CHECK:STDOUT:   %.loc28: %Class.Get.type.708 = specific_constant @Class.%Class.Get.decl, @Class(constants.%Copy.facet.35a) [concrete = constants.%Class.Get.4cf]
// CHECK:STDOUT:   %Get.ref: %Class.Get.type.708 = name_ref Get, %.loc28 [concrete = constants.%Class.Get.4cf]
// CHECK:STDOUT:   %Class.Get.bound: <bound method> = bound_method %x.ref, %Get.ref
// CHECK:STDOUT:   %Class.Get.specific_fn: <specific function> = specific_function %Get.ref, @Class.Get(constants.%Copy.facet.35a) [concrete = constants.%Class.Get.specific_fn]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %x.ref, %Class.Get.specific_fn
// CHECK:STDOUT:   %Class.Get.call: init %i32 = call %bound_method(%x.ref)
// CHECK:STDOUT:   return %Class.Get.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @AddrMethodCall(%p.param: %ptr.ddd) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %ptr.ddd = name_ref p, %p
// CHECK:STDOUT:   %.loc34_12.1: ref %Class.d93 = deref %p.ref
// CHECK:STDOUT:   %.loc34_12.2: %Class.GetAddr.type.2c1 = specific_constant @Class.%Class.GetAddr.decl, @Class(constants.%Copy.facet.35a) [concrete = constants.%Class.GetAddr.503]
// CHECK:STDOUT:   %GetAddr.ref: %Class.GetAddr.type.2c1 = name_ref GetAddr, %.loc34_12.2 [concrete = constants.%Class.GetAddr.503]
// CHECK:STDOUT:   %Class.GetAddr.bound: <bound method> = bound_method %.loc34_12.1, %GetAddr.ref
// CHECK:STDOUT:   %Class.GetAddr.specific_fn: <specific function> = specific_function %GetAddr.ref, @Class.GetAddr(constants.%Copy.facet.35a) [concrete = constants.%Class.GetAddr.specific_fn]
// CHECK:STDOUT:   %bound_method.loc34_22: <bound method> = bound_method %.loc34_12.1, %Class.GetAddr.specific_fn
// CHECK:STDOUT:   %Class.GetAddr.call: init %ptr.a17 = call %bound_method.loc34_22(%.loc34_12.1)
// CHECK:STDOUT:   %.loc34_22.1: %ptr.a17 = value_of_initializer %Class.GetAddr.call
// CHECK:STDOUT:   %.loc34_22.2: %ptr.a17 = converted %Class.GetAddr.call, %.loc34_22.1
// CHECK:STDOUT:   %.loc34_10.1: ref %i32 = deref %.loc34_22.2
// CHECK:STDOUT:   %.loc34_10.2: %i32 = acquire_value %.loc34_10.1
// CHECK:STDOUT:   %impl.elem0: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc34_10.1: <bound method> = bound_method %.loc34_10.2, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc34_10.2: <bound method> = bound_method %.loc34_10.2, %specific_fn
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc34_10.2(%.loc34_10.2)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34(%self.param: ref %ptr.a17) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Class(constants.%T.ceb) {
// CHECK:STDOUT:   %T.patt.loc4_14.2 => constants.%T.patt.d0f
// CHECK:STDOUT:   %T.loc4_14.1 => constants.%T.ceb
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.loc5_10.2 => constants.%T.as_type.501
// CHECK:STDOUT:   %require_complete => constants.%require_complete.19d
// CHECK:STDOUT:   %Class => constants.%Class.f30
// CHECK:STDOUT:   %Class.elem => constants.%Class.elem.576
// CHECK:STDOUT:   %Class.Get.type => constants.%Class.Get.type.cf9
// CHECK:STDOUT:   %Class.Get => constants.%Class.Get.062
// CHECK:STDOUT:   %Class.GetAddr.type => constants.%Class.GetAddr.type.7b9
// CHECK:STDOUT:   %Class.GetAddr => constants.%Class.GetAddr.717
// CHECK:STDOUT:   %struct_type.x => constants.%struct_type.x.4b1
// CHECK:STDOUT:   %complete_type.loc18_1.2 => constants.%complete_type.731
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Class.Get(constants.%T.ceb) {
// CHECK:STDOUT:   %T => constants.%T.ceb
// CHECK:STDOUT:   %Class => constants.%Class.f30
// CHECK:STDOUT:   %pattern_type.loc7_10 => constants.%pattern_type.5a4
// CHECK:STDOUT:   %self.param_patt.loc7_10.2 => constants.%self.param_patt.69f
// CHECK:STDOUT:   %self.patt.loc7_10.2 => constants.%self.patt.9f1
// CHECK:STDOUT:   %T.as_type.loc7_19.1 => constants.%T.as_type.501
// CHECK:STDOUT:   %.loc7_19.2 => constants.%.a4cf31.2
// CHECK:STDOUT:   %pattern_type.loc7_19 => constants.%pattern_type.e86ed7.2
// CHECK:STDOUT:   %return.param_patt.loc7_19.2 => constants.%return.param_patt.ae471b.2
// CHECK:STDOUT:   %return.patt.loc7_16.2 => constants.%return.patt.3af
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Class.GetAddr(constants.%T.ceb) {
// CHECK:STDOUT:   %T => constants.%T.ceb
// CHECK:STDOUT:   %Class => constants.%Class.f30
// CHECK:STDOUT:   %pattern_type.loc13_18 => constants.%pattern_type.5a4
// CHECK:STDOUT:   %self.param_patt.loc13_18.2 => constants.%self.param_patt.e46
// CHECK:STDOUT:   %self.patt.loc13_18.2 => constants.%self.patt.953
// CHECK:STDOUT:   %T.as_type.loc13_28.1 => constants.%T.as_type.501
// CHECK:STDOUT:   %ptr.loc13_28.1 => constants.%ptr.1dc
// CHECK:STDOUT:   %.loc13_28.1 => constants.%.c10
// CHECK:STDOUT:   %pattern_type.loc13_28 => constants.%pattern_type.2d2
// CHECK:STDOUT:   %return.param_patt.loc13_28.2 => constants.%return.param_patt.302
// CHECK:STDOUT:   %return.patt.loc13_24.2 => constants.%return.patt.005
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Class(constants.%Copy.facet.35a) {
// CHECK:STDOUT:   %T.patt.loc4_14.2 => constants.%T.patt.d0f
// CHECK:STDOUT:   %T.loc4_14.1 => constants.%Copy.facet.35a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.loc5_10.2 => constants.%i32
// CHECK:STDOUT:   %require_complete => constants.%complete_type.f8a
// CHECK:STDOUT:   %Class => constants.%Class.d93
// CHECK:STDOUT:   %Class.elem => constants.%Class.elem.658
// CHECK:STDOUT:   %Class.Get.type => constants.%Class.Get.type.708
// CHECK:STDOUT:   %Class.Get => constants.%Class.Get.4cf
// CHECK:STDOUT:   %Class.GetAddr.type => constants.%Class.GetAddr.type.2c1
// CHECK:STDOUT:   %Class.GetAddr => constants.%Class.GetAddr.503
// CHECK:STDOUT:   %struct_type.x => constants.%struct_type.x.991
// CHECK:STDOUT:   %complete_type.loc18_1.2 => constants.%complete_type.c49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Class.Get(constants.%Copy.facet.35a) {
// CHECK:STDOUT:   %T => constants.%Copy.facet.35a
// CHECK:STDOUT:   %Class => constants.%Class.d93
// CHECK:STDOUT:   %pattern_type.loc7_10 => constants.%pattern_type.b41
// CHECK:STDOUT:   %self.param_patt.loc7_10.2 => constants.%self.param_patt.8ef
// CHECK:STDOUT:   %self.patt.loc7_10.2 => constants.%self.patt.8d5
// CHECK:STDOUT:   %T.as_type.loc7_19.1 => constants.%i32
// CHECK:STDOUT:   %.loc7_19.2 => constants.%.0b3
// CHECK:STDOUT:   %pattern_type.loc7_19 => constants.%pattern_type.d94
// CHECK:STDOUT:   %return.param_patt.loc7_19.2 => constants.%return.param_patt.299
// CHECK:STDOUT:   %return.patt.loc7_16.2 => constants.%return.patt.6fa
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc7 => constants.%complete_type.c49
// CHECK:STDOUT:   %Class.elem => constants.%Class.elem.658
// CHECK:STDOUT:   %require_complete.loc9 => constants.%complete_type.f8a
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.0a9
// CHECK:STDOUT:   %.loc9_16.3 => constants.%.14c
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.impl_witness.2b9
// CHECK:STDOUT:   %impl.elem0.loc9_16.2 => constants.%Int.as.Copy.impl.Op.429
// CHECK:STDOUT:   %specific_impl_fn.loc9_16.2 => constants.%Int.as.Copy.impl.Op.specific_fn
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Class.GetAddr(constants.%Copy.facet.35a) {
// CHECK:STDOUT:   %T => constants.%Copy.facet.35a
// CHECK:STDOUT:   %Class => constants.%Class.d93
// CHECK:STDOUT:   %pattern_type.loc13_18 => constants.%pattern_type.b41
// CHECK:STDOUT:   %self.param_patt.loc13_18.2 => constants.%self.param_patt.cfa
// CHECK:STDOUT:   %self.patt.loc13_18.2 => constants.%self.patt.8d1
// CHECK:STDOUT:   %T.as_type.loc13_28.1 => constants.%i32
// CHECK:STDOUT:   %ptr.loc13_28.1 => constants.%ptr.a17
// CHECK:STDOUT:   %.loc13_28.1 => constants.%.43c
// CHECK:STDOUT:   %pattern_type.loc13_28 => constants.%pattern_type.7dc
// CHECK:STDOUT:   %return.param_patt.loc13_28.2 => constants.%return.param_patt.6e5
// CHECK:STDOUT:   %return.patt.loc13_24.2 => constants.%return.patt.1b4
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc13_18 => constants.%complete_type.c49
// CHECK:STDOUT:   %require_complete.loc13_24 => constants.%complete_type.1b1
// CHECK:STDOUT:   %Class.elem => constants.%Class.elem.658
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.impl_witness.3b2
// CHECK:STDOUT:   %Copy.facet => constants.%Copy.facet.45d
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.dcb
// CHECK:STDOUT:   %.loc15_12 => constants.%.892
// CHECK:STDOUT:   %impl.elem0.loc15_12.2 => constants.%ptr.as.Copy.impl.Op.6b2
// CHECK:STDOUT:   %specific_impl_fn.loc15_12.2 => constants.%ptr.as.Copy.impl.Op.specific_fn
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- static_member_fn_call.carbon = $static_member_fn_call
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Class.type: type = parameterized_class_name_type @Class [concrete]
// CHECK:STDOUT:   %Class.generic: %Class.type = struct_value () [concrete]
// CHECK:STDOUT:   %Class: type = class_type @Class, @Class(%T) [symbolic]
// CHECK:STDOUT:   %.919: Core.Form = init_form %Class [symbolic]
// CHECK:STDOUT:   %pattern_type.3c2: type = pattern_type %Class [symbolic]
// CHECK:STDOUT:   %return.param_patt: %pattern_type.3c2 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt: %pattern_type.3c2 = return_slot_pattern %return.param_patt, %Class [symbolic]
// CHECK:STDOUT:   %Class.Make.type: type = fn_type @Class.Make, @Class(%T) [symbolic]
// CHECK:STDOUT:   %Class.Make: %Class.Make.type = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Class [symbolic]
// CHECK:STDOUT:   %Class.Make.specific_fn: <specific function> = specific_function %Class.Make, @Class.Make(%T) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @StaticMemberFunctionCall(%T.loc8_38.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Class.loc8_56.1 [symbolic = %require_complete (constants.%require_complete)]
// CHECK:STDOUT:   %Class.Make.type: type = fn_type @Class.Make, @Class(%T.loc8_38.1) [symbolic = %Class.Make.type (constants.%Class.Make.type)]
// CHECK:STDOUT:   %Class.Make: @StaticMemberFunctionCall.%Class.Make.type (%Class.Make.type) = struct_value () [symbolic = %Class.Make (constants.%Class.Make)]
// CHECK:STDOUT:   %Class.Make.specific_fn.loc10_18.2: <specific function> = specific_function %Class.Make, @Class.Make(%T.loc8_38.1) [symbolic = %Class.Make.specific_fn.loc10_18.2 (constants.%Class.Make.specific_fn)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() -> out %return.param: @StaticMemberFunctionCall.%Class.loc8_56.1 (%Class) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Class.ref.loc10: %Class.type = name_ref Class, file.%Class.decl [concrete = constants.%Class.generic]
// CHECK:STDOUT:     %T.ref.loc10: type = name_ref T, %T.loc8_38.2 [symbolic = %T.loc8_38.1 (constants.%T)]
// CHECK:STDOUT:     %Class.loc10: type = class_type @Class, @Class(constants.%T) [symbolic = %Class.loc8_56.1 (constants.%Class)]
// CHECK:STDOUT:     %.loc10: @StaticMemberFunctionCall.%Class.Make.type (%Class.Make.type) = specific_constant @Class.%Class.Make.decl, @Class(constants.%T) [symbolic = %Class.Make (constants.%Class.Make)]
// CHECK:STDOUT:     %Make.ref: @StaticMemberFunctionCall.%Class.Make.type (%Class.Make.type) = name_ref Make, %.loc10 [symbolic = %Class.Make (constants.%Class.Make)]
// CHECK:STDOUT:     %Class.Make.specific_fn.loc10_18.1: <specific function> = specific_function %Make.ref, @Class.Make(constants.%T) [symbolic = %Class.Make.specific_fn.loc10_18.2 (constants.%Class.Make.specific_fn)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %Class.Make.call: init @StaticMemberFunctionCall.%Class.loc8_56.1 (%Class) to %.loc8_56.1 = call %Class.Make.specific_fn.loc10_18.1()
// CHECK:STDOUT:     return %Class.Make.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @StaticMemberFunctionCall(constants.%T) {
// CHECK:STDOUT:   %T.patt.loc8_38.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc8_38.1 => constants.%T
// CHECK:STDOUT:   %Class.loc8_56.1 => constants.%Class
// CHECK:STDOUT:   %.loc8_56.2 => constants.%.919
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.3c2
// CHECK:STDOUT:   %return.param_patt.loc8_56.2 => constants.%return.param_patt
// CHECK:STDOUT:   %return.patt.loc8_46.2 => constants.%return.patt
// CHECK:STDOUT: }
// CHECK:STDOUT:
