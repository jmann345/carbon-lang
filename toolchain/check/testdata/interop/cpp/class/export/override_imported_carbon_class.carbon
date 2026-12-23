// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --share-cpp-ast --dump-sem-ir-ranges=ignore
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/override_imported_carbon_class.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/override_imported_carbon_class.carbon

// --- hierarchy.h
#ifndef HIERARCHY_H
#define HIERARCHY_H
struct X {
  virtual void f() {}
  void CallF() { f(); }
};
#endif

// --- base.carbon
library "base";
import Cpp library "hierarchy.h";

base class Z {
  extend base: Cpp.X;
  override fn f(unused self) {}
}

// --- override_again.carbon
library "override_again";
import Cpp library "hierarchy.h";
import library "base";

// This file holds one `Z.f.cpp_thunk`, from the C++ export of `f` in `Z`.
class D {
  extend base: Z;
  override fn f(unused self) {}
}

fn Call(d: D*) {
  d->CallF();
}

// CHECK:STDOUT: --- base.carbon = $base
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Z: type = class_type @Z [concrete]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %.ab5: type = custom_layout_type {size=8, align=8, .<vptr>@0: %ptr.454} [concrete]
// CHECK:STDOUT:   %complete_type.6c2: <witness> = complete_type_witness %.ab5 [concrete]
// CHECK:STDOUT:   %pattern_type.fa7: type = pattern_type %X [concrete]
// CHECK:STDOUT:   %self.param_patt.a14: %pattern_type.fa7 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.3ab: %pattern_type.fa7 = wrapper_binding_pattern self, %self.param_patt.a14 [concrete]
// CHECK:STDOUT:   %X.f.type: type = fn_type @X.f [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %X.f: %X.f.type = struct_value () [concrete]
// CHECK:STDOUT:   %X.vtable_decl: ref %ptr.454 = vtable_decl @X.vtable [concrete]
// CHECK:STDOUT:   %Z.elem: type = unbound_element_type %Z, %X [concrete]
// CHECK:STDOUT:   %pattern_type.34e: type = pattern_type %Z [concrete]
// CHECK:STDOUT:   %self.param_patt.a08: %pattern_type.34e = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.f68: %pattern_type.34e = wrapper_binding_pattern self, %self.param_patt.a08 [concrete]
// CHECK:STDOUT:   %Z.f.type.290309.1: type = fn_type @Z.f.loc6_30.1 [concrete]
// CHECK:STDOUT:   %Z.f.72c00c.1: %Z.f.type.290309.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Z.f.type.290309.2: type = fn_type @Z.f.loc6_30.2 [concrete]
// CHECK:STDOUT:   %Z.f.72c00c.2: %Z.f.type.290309.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Z.vtable_decl: ref %ptr.454 = vtable_decl @Z.vtable [concrete]
// CHECK:STDOUT:   %struct_type.base.de7: type = struct_type {.base: %X} [concrete]
// CHECK:STDOUT:   %complete_type.f5d: <witness> = complete_type_witness %struct_type.base.de7 [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %.4b1: type = partial_type %X [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc4_14.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.014: %SubobjectDestroy.type = facet_value %Z, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.a64: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.014) [concrete]
// CHECK:STDOUT:   %DestroyImpl.facet.ba0: %DestroyImpl.type = facet_value %Z, (%DestroyImpl.impl_witness.a64) [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.06b: type = fn_type @DestroyImpl.WithSelf.Op, @DestroyImpl.WithSelf(%DestroyImpl.facet.ba0) [concrete]
// CHECK:STDOUT:   %.596: type = fn_type_with_self_type %DestroyImpl.WithSelf.Op.type.06b, %DestroyImpl.facet.ba0 [concrete]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.e1b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.014) [concrete]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.b88: %T.as_type.as.DestroyImpl.impl.Op.type.e1b = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.specific_fn: <specific function> = specific_function %T.as_type.as.DestroyImpl.impl.Op.b88, @T.as_type.as.DestroyImpl.impl.Op(%SubobjectDestroy.facet.014) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .X = %X.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %X.decl: type = class_decl @X [concrete = constants.%X] {} {}
// CHECK:STDOUT:   %X.f.decl: %X.f.type = fn_decl @X.f [concrete = constants.%X.f] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.fa7 = ref_param_pattern [concrete = constants.%self.param_patt.a14]
// CHECK:STDOUT:     %self.patt: %pattern_type.fa7 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.3ab]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %X = ref_param call_param0
// CHECK:STDOUT:     %self: ref %X = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Cpp = imports.%Cpp
// CHECK:STDOUT:     .Z = %Z.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Cpp.import_cpp = import_cpp {
// CHECK:STDOUT:     import Cpp "hierarchy.h"
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Z.decl: type = class_decl @Z [concrete = constants.%Z] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Z {
// CHECK:STDOUT:   %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %X.ref: type = name_ref X, imports.%X.decl [concrete = constants.%X]
// CHECK:STDOUT:   %.loc5: %Z.elem = base_decl %X.ref, element0 [concrete]
// CHECK:STDOUT:   %Z.f.decl.loc6_30.1: %Z.f.type.290309.1 = fn_decl @Z.f.loc6_30.1 [concrete = constants.%Z.f.72c00c.1] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.34e = value_param_pattern [concrete = constants.%self.param_patt.a08]
// CHECK:STDOUT:     %self.patt: %pattern_type.34e = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.f68]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: %Z = value_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, constants.%Z [concrete = constants.%Z]
// CHECK:STDOUT:     %self: %Z = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Z.f.decl.loc6_30.2: %Z.f.type.290309.2 = fn_decl @Z.f.loc6_30.2 [concrete = constants.%Z.f.72c00c.2] {
// CHECK:STDOUT:     %.1: %pattern_type.fa7 = specific_constant constants.%self.param_patt.a14 [concrete = constants.%self.param_patt.a14]
// CHECK:STDOUT:     %self.patt: %pattern_type.fa7 = wrapper_binding_pattern self, %.1 [concrete = constants.%self.patt.3ab]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %X = ref_param call_param0
// CHECK:STDOUT:     %self: ref %X = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %vtable_decl: ref %ptr.454 = vtable_decl @Z.vtable [concrete = constants.%Z.vtable_decl]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.base.de7 [concrete = constants.%complete_type.f5d]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:   vtable_decl = %vtable_decl
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Z
// CHECK:STDOUT:   .base = %.loc5
// CHECK:STDOUT:   .f [hidden] = %Z.f.decl.loc6_30.1
// CHECK:STDOUT:   extend %X.ref
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @X {
// CHECK:STDOUT:   %.1: type = custom_layout_type {size=8, align=8, .<vptr>@0: %ptr.454} [concrete = constants.%.ab5]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %.1 [concrete = constants.%complete_type.6c2]
// CHECK:STDOUT:   %vtable_decl: ref %ptr.454 = vtable_decl @X.vtable [concrete = constants.%X.vtable_decl]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:   vtable_decl = %vtable_decl
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   import Cpp//...
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @X.vtable {
// CHECK:STDOUT:   imports.%X.f.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Z.vtable {
// CHECK:STDOUT:   @Z.%Z.f.decl.loc6_30.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: virtual fn @X.f(%self.param: ref %X);
// CHECK:STDOUT:
// CHECK:STDOUT: fn @f__carbon_thunk(%this.param: %X) [cpp_thunk imports.%X.f.decl];
// CHECK:STDOUT:
// CHECK:STDOUT: override fn @Z.f.loc6_30.1(%self.param: %Z) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: override fn @Z.f.loc6_30.2(%self.param: ref %X) [thunk @Z.%Z.f.decl.loc6_30.1 for imports.%X.f.decl] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %f.ref: %Z.f.type.290309.1 = name_ref f, @Z.%Z.f.decl.loc6_30.1 [concrete = constants.%Z.f.72c00c.1]
// CHECK:STDOUT:   %.loc6_30.1: ref %Z = enclosing_class_access %self.param, element0
// CHECK:STDOUT:   %Z.f.bound: <bound method> = bound_method %.loc6_30.1, %f.ref
// CHECK:STDOUT:   %.loc6_30.2: %Z = acquire_value %.loc6_30.1
// CHECK:STDOUT:   %Z.f.call: init %empty_tuple.type = call %Z.f.bound(%.loc6_30.2)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Z.__destroy_thunk(%self.param: ref %Z) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %impl.elem0: %.596 = impl_witness_access constants.%DestroyImpl.impl_witness.a64, element0 [concrete = constants.%T.as_type.as.DestroyImpl.impl.Op.b88]
// CHECK:STDOUT:   %bound_method.loc4_14.1: <bound method> = bound_method %self.param, %impl.elem0
// CHECK:STDOUT:   %SubobjectDestroy.facet.loc4_14.1: %SubobjectDestroy.type = facet_value constants.%Z, (constants.%custom_witness.b80ef6.2) [concrete = constants.%SubobjectDestroy.facet.014]
// CHECK:STDOUT:   %.loc4_14.1: %SubobjectDestroy.type = converted constants.%Z, %SubobjectDestroy.facet.loc4_14.1 [concrete = constants.%SubobjectDestroy.facet.014]
// CHECK:STDOUT:   %SubobjectDestroy.facet.loc4_14.2: %SubobjectDestroy.type = facet_value constants.%Z, (constants.%custom_witness.b80ef6.2) [concrete = constants.%SubobjectDestroy.facet.014]
// CHECK:STDOUT:   %.loc4_14.2: %SubobjectDestroy.type = converted constants.%Z, %SubobjectDestroy.facet.loc4_14.2 [concrete = constants.%SubobjectDestroy.facet.014]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @T.as_type.as.DestroyImpl.impl.Op(constants.%SubobjectDestroy.facet.014) [concrete = constants.%T.as_type.as.DestroyImpl.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc4_14.2: <bound method> = bound_method %self.param, %specific_fn
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.call: init %empty_tuple.type = call %bound_method.loc4_14.2(%self.param)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @X.cpp_destructor(%self.param: ref %X) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc4_14.1(%self.param: ref %.4b1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc4_14.2(%self.param: ref %Z) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Z.f.cpp_thunk(%self.param: ref %X) [cpp_thunk @Z.%Z.f.decl.loc6_30.2] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %f.ref.loc6_30.1: %Z.f.type.290309.2 = name_ref f, @Z.%Z.f.decl.loc6_30.2 [concrete = constants.%Z.f.72c00c.2]
// CHECK:STDOUT:   %Z.f.bound.loc6_30.1: <bound method> = bound_method %self.param, %f.ref.loc6_30.1
// CHECK:STDOUT:   %f.ref.loc6_30.2: %Z.f.type.290309.1 = name_ref f, @Z.%Z.f.decl.loc6_30.1 [concrete = constants.%Z.f.72c00c.1]
// CHECK:STDOUT:   %.loc6_30.1: ref %Z = enclosing_class_access %self.param, element0
// CHECK:STDOUT:   %Z.f.bound.loc6_30.2: <bound method> = bound_method %.loc6_30.1, %f.ref.loc6_30.2
// CHECK:STDOUT:   %.loc6_30.2: %Z = acquire_value %.loc6_30.1
// CHECK:STDOUT:   %Z.f.call: init %empty_tuple.type = call %Z.f.bound.loc6_30.2(%.loc6_30.2)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- override_again.carbon = $override_again
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %Z: type = class_type @Z [concrete]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT:   %Z.elem: type = unbound_element_type %Z, %X [concrete]
// CHECK:STDOUT:   %struct_type.base.de7: type = struct_type {.base: %X} [concrete]
// CHECK:STDOUT:   %complete_type.f5d: <witness> = complete_type_witness %struct_type.base.de7 [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %.ab5: type = custom_layout_type {size=8, align=8, .<vptr>@0: %ptr.454} [concrete]
// CHECK:STDOUT:   %complete_type.6c2: <witness> = complete_type_witness %.ab5 [concrete]
// CHECK:STDOUT:   %pattern_type.fa7: type = pattern_type %X [concrete]
// CHECK:STDOUT:   %self.param_patt.a14: %pattern_type.fa7 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.3ab: %pattern_type.fa7 = wrapper_binding_pattern self, %self.param_patt.a14 [concrete]
// CHECK:STDOUT:   %X.f.type: type = fn_type @X.f [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %X.f: %X.f.type = struct_value () [concrete]
// CHECK:STDOUT:   %this.param_patt: %pattern_type.fa7 = value_param_pattern [concrete]
// CHECK:STDOUT:   %this.patt: %pattern_type.fa7 = wrapper_binding_pattern this, %this.param_patt [concrete]
// CHECK:STDOUT:   %X.vtable_decl: ref %ptr.454 = vtable_decl @X.vtable [concrete]
// CHECK:STDOUT:   %D.elem: type = unbound_element_type %D, %Z [concrete]
// CHECK:STDOUT:   %pattern_type.d8d: type = pattern_type %D [concrete]
// CHECK:STDOUT:   %self.param_patt.f16: %pattern_type.d8d = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.752: %pattern_type.d8d = wrapper_binding_pattern self, %self.param_patt.f16 [concrete]
// CHECK:STDOUT:   %D.f.type.290309.1: type = fn_type @D.f.loc8_30.1 [concrete]
// CHECK:STDOUT:   %D.f.72c00c.1: %D.f.type.290309.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Z.f.type.290309.1: type = fn_type @Z.f.1 [concrete]
// CHECK:STDOUT:   %Z.f.72c00c.1: %Z.f.type.290309.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Z.vtable_decl: ref %ptr.454 = vtable_decl @Z.vtable [concrete]
// CHECK:STDOUT:   %D.f.type.290309.2: type = fn_type @D.f.loc8_30.2 [concrete]
// CHECK:STDOUT:   %D.f.72c00c.2: %D.f.type.290309.2 = struct_value () [concrete]
// CHECK:STDOUT:   %D.vtable_decl: ref %ptr.454 = vtable_decl @D.vtable [concrete]
// CHECK:STDOUT:   %struct_type.base.c92: type = struct_type {.base: %Z} [concrete]
// CHECK:STDOUT:   %complete_type.a50: <witness> = complete_type_witness %struct_type.base.c92 [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Self.c5d: %DestroyImpl.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.c3b85a.1: type = fn_type @DestroyImpl.WithSelf.Op, @DestroyImpl.WithSelf(%Self.c5d) [symbolic]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.19c13e.1: %DestroyImpl.WithSelf.Op.type.c3b85a.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.assoc_type: type = assoc_entity_type @DestroyImpl [concrete]
// CHECK:STDOUT:   %assoc0.653: %DestroyImpl.assoc_type = assoc_entity element0, imports.%Core.Op [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %.4b1: type = partial_type %X [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.014: %SubobjectDestroy.type = facet_value %Z, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.a64: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.014) [concrete]
// CHECK:STDOUT:   %DestroyImpl.facet.ba0: %DestroyImpl.type = facet_value %Z, (%DestroyImpl.impl_witness.a64) [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.06b: type = fn_type @DestroyImpl.WithSelf.Op, @DestroyImpl.WithSelf(%DestroyImpl.facet.ba0) [concrete]
// CHECK:STDOUT:   %.596: type = fn_type_with_self_type %DestroyImpl.WithSelf.Op.type.06b, %DestroyImpl.facet.ba0 [concrete]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.e1b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.014) [concrete]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.b88: %T.as_type.as.DestroyImpl.impl.Op.type.e1b = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.specific_fn.335: <specific function> = specific_function %T.as_type.as.DestroyImpl.impl.Op.b88, @T.as_type.as.DestroyImpl.impl.Op(%SubobjectDestroy.facet.014) [concrete]
// CHECK:STDOUT:   %Z.f.type.290309.2: type = fn_type @Z.f.2 [concrete]
// CHECK:STDOUT:   %Z.f.72c00c.2: %Z.f.type.290309.2 = struct_value () [concrete]
// CHECK:STDOUT:   %.870: type = partial_type %Z [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc6_9.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.293: %SubobjectDestroy.type = facet_value %D, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.532: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.293) [concrete]
// CHECK:STDOUT:   %DestroyImpl.facet.097: %DestroyImpl.type = facet_value %D, (%DestroyImpl.impl_witness.532) [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.34d: type = fn_type @DestroyImpl.WithSelf.Op, @DestroyImpl.WithSelf(%DestroyImpl.facet.097) [concrete]
// CHECK:STDOUT:   %.878: type = fn_type_with_self_type %DestroyImpl.WithSelf.Op.type.34d, %DestroyImpl.facet.097 [concrete]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.5b9: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.293) [concrete]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.cff: %T.as_type.as.DestroyImpl.impl.Op.type.5b9 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.specific_fn.fee: <specific function> = specific_function %T.as_type.as.DestroyImpl.impl.Op.cff, @T.as_type.as.DestroyImpl.impl.Op(%SubobjectDestroy.facet.293) [concrete]
// CHECK:STDOUT:   %ptr.d57: type = ptr_type %D [concrete]
// CHECK:STDOUT:   %pattern_type.02f: type = pattern_type %ptr.d57 [concrete]
// CHECK:STDOUT:   %d.param_patt: %pattern_type.02f = value_param_pattern [concrete]
// CHECK:STDOUT:   %d.patt: %pattern_type.02f = wrapper_binding_pattern d, %d.param_patt [concrete]
// CHECK:STDOUT:   %Call.type: type = fn_type @Call [concrete]
// CHECK:STDOUT:   %Call: %Call.type = struct_value () [concrete]
// CHECK:STDOUT:   %X.CallF.cpp_overload_set.type: type = cpp_overload_set_type @X.CallF.cpp_overload_set [concrete]
// CHECK:STDOUT:   %X.CallF.cpp_overload_set.value: %X.CallF.cpp_overload_set.type = cpp_overload_set_value @X.CallF.cpp_overload_set [concrete]
// CHECK:STDOUT:   %X.CallF.type: type = fn_type @X.CallF [concrete]
// CHECK:STDOUT:   %X.CallF: %X.CallF.type = struct_value () [concrete]
// CHECK:STDOUT:   %CallF__carbon_thunk.type: type = fn_type @CallF__carbon_thunk [concrete]
// CHECK:STDOUT:   %CallF__carbon_thunk: %CallF__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Z: type = import_ref Main//base, Z, loaded [concrete = constants.%Z]
// CHECK:STDOUT:   %Core.048aa3.1: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Main.import_ref.740: ref %ptr.454 = import_ref Main//base, loc7_1, loaded [concrete = constants.%Z.vtable_decl]
// CHECK:STDOUT:   %Main.import_ref.f20c3c.1: type = import_ref Main//base, loc5_19, loaded [concrete = constants.%X]
// CHECK:STDOUT:   %.ba2: %Z.elem = base_decl %Main.import_ref.f20c3c.1, element0 [concrete]
// CHECK:STDOUT:   %Main.import_ref.2a3: <witness> = import_ref Main//base, loc7_1, loaded [concrete = constants.%complete_type.f5d]
// CHECK:STDOUT:   %Main.import_ref.e02 = import_ref Main//base, inst{{[0-9A-F]+}} [no loc], unloaded
// CHECK:STDOUT:   %Main.import_ref.d51: %Z.elem = import_ref Main//base, loc5_21, loaded [concrete = %.ba2]
// CHECK:STDOUT:   %Main.import_ref.b71: %Z.f.type.290309.2 = import_ref Main//base, loc6_30, loaded [concrete = constants.%Z.f.72c00c.2]
// CHECK:STDOUT:   %Main.import_ref.f20c3c.2: type = import_ref Main//base, loc5_19, loaded [concrete = constants.%X]
// CHECK:STDOUT:   %X.f.decl: %X.f.type = fn_decl @X.f [concrete = constants.%X.f] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.fa7 = ref_param_pattern [concrete = constants.%self.param_patt.a14]
// CHECK:STDOUT:     %self.patt: %pattern_type.fa7 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.3ab]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %X = ref_param call_param0
// CHECK:STDOUT:     %self: ref %X = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Z.f.decl.4069f0.1: %Z.f.type.290309.1 = fn_decl @Z.f.1 [concrete = constants.%Z.f.72c00c.1] {} {}
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.d90: %DestroyImpl.assoc_type = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc0.653]
// CHECK:STDOUT:   %Core.Op: @DestroyImpl.WithSelf.%DestroyImpl.WithSelf.Op.type (%DestroyImpl.WithSelf.Op.type.c3b85a.1) = import_ref Core//prelude/parts/destroy, Op, loaded [symbolic = @DestroyImpl.WithSelf.%DestroyImpl.WithSelf.Op (constants.%DestroyImpl.WithSelf.Op.19c13e.1)]
// CHECK:STDOUT:   %Main.import_ref.6ef: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Main//base, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Main.import_ref.6ef), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %X.CallF.cpp_overload_set.value: %X.CallF.cpp_overload_set.type = cpp_overload_set_value @X.CallF.cpp_overload_set [concrete = constants.%X.CallF.cpp_overload_set.value]
// CHECK:STDOUT:   %X.CallF.decl: %X.CallF.type = fn_decl @X.CallF [concrete = constants.%X.CallF] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.fa7 = ref_param_pattern [concrete = constants.%self.param_patt.a14]
// CHECK:STDOUT:     %self.patt: %pattern_type.fa7 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.3ab]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %X = ref_param call_param0
// CHECK:STDOUT:     %self: ref %X = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %CallF__carbon_thunk.decl: %CallF__carbon_thunk.type = fn_decl @CallF__carbon_thunk [concrete = constants.%CallF__carbon_thunk] {
// CHECK:STDOUT:     %this.param_patt: %pattern_type.fa7 = value_param_pattern [concrete = constants.%this.param_patt]
// CHECK:STDOUT:     %this.patt: %pattern_type.fa7 = wrapper_binding_pattern this, %this.param_patt [concrete = constants.%this.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %this.param: %X = value_param call_param0
// CHECK:STDOUT:     %this: %X = wrapper_binding this, %this.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Z = imports.%Main.Z
// CHECK:STDOUT:     .Core = imports.%Core.048aa3.1
// CHECK:STDOUT:     .Cpp = imports.%Cpp
// CHECK:STDOUT:     .D = %D.decl
// CHECK:STDOUT:     .Call = %Call.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %default.import = import <none>
// CHECK:STDOUT:   %Cpp.import_cpp = import_cpp {
// CHECK:STDOUT:     import Cpp "hierarchy.h"
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %D.decl: type = class_decl @D [concrete = constants.%D] {} {}
// CHECK:STDOUT:   %Call.decl: %Call.type = fn_decl @Call [concrete = constants.%Call] {
// CHECK:STDOUT:     %d.param_patt: %pattern_type.02f = value_param_pattern [concrete = constants.%d.param_patt]
// CHECK:STDOUT:     %d.patt: %pattern_type.02f = wrapper_binding_pattern d, %d.param_patt [concrete = constants.%d.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %d.param: %ptr.d57 = value_param call_param0
// CHECK:STDOUT:     %.loc11: type = splice_block %ptr [concrete = constants.%ptr.d57] {
// CHECK:STDOUT:       %D.ref: type = name_ref D, file.%D.decl [concrete = constants.%D]
// CHECK:STDOUT:       %ptr: type = ptr_type %D.ref [concrete = constants.%ptr.d57]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %d: %ptr.d57 = wrapper_binding d, %d.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @D {
// CHECK:STDOUT:   %Z.ref: type = name_ref Z, imports.%Main.Z [concrete = constants.%Z]
// CHECK:STDOUT:   %.loc7: %D.elem = base_decl %Z.ref, element0 [concrete]
// CHECK:STDOUT:   %D.f.decl.loc8_30.1: %D.f.type.290309.1 = fn_decl @D.f.loc8_30.1 [concrete = constants.%D.f.72c00c.1] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.d8d = value_param_pattern [concrete = constants.%self.param_patt.f16]
// CHECK:STDOUT:     %self.patt: %pattern_type.d8d = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.752]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: %D = value_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, constants.%D [concrete = constants.%D]
// CHECK:STDOUT:     %self: %D = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %D.f.decl.loc8_30.2: %D.f.type.290309.2 = fn_decl @D.f.loc8_30.2 [concrete = constants.%D.f.72c00c.2] {
// CHECK:STDOUT:     %.1: %pattern_type.fa7 = specific_constant constants.%self.param_patt.a14 [concrete = constants.%self.param_patt.a14]
// CHECK:STDOUT:     %self.patt: %pattern_type.fa7 = wrapper_binding_pattern self, %.1 [concrete = constants.%self.patt.3ab]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %X = ref_param call_param0
// CHECK:STDOUT:     %self: ref %X = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %vtable_decl: ref %ptr.454 = vtable_decl @D.vtable [concrete = constants.%D.vtable_decl]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.base.c92 [concrete = constants.%complete_type.a50]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:   vtable_decl = %vtable_decl
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%D
// CHECK:STDOUT:   .Z = <poisoned>
// CHECK:STDOUT:   .base = %.loc7
// CHECK:STDOUT:   .f [hidden] = %D.f.decl.loc8_30.1
// CHECK:STDOUT:   .CallF = <poisoned>
// CHECK:STDOUT:   extend %Z.ref
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Z [from "base.carbon"] {
// CHECK:STDOUT:   complete_type_witness = imports.%Main.import_ref.2a3
// CHECK:STDOUT:   vtable_decl = imports.%Main.import_ref.740
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = imports.%Main.import_ref.e02
// CHECK:STDOUT:   .base = imports.%Main.import_ref.d51
// CHECK:STDOUT:   .f [hidden] = imports.%Main.import_ref.b71
// CHECK:STDOUT:   .CallF = <poisoned>
// CHECK:STDOUT:   extend imports.%Main.import_ref.f20c3c.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @X {
// CHECK:STDOUT:   %.1: type = custom_layout_type {size=8, align=8, .<vptr>@0: %ptr.454} [concrete = constants.%.ab5]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %.1 [concrete = constants.%complete_type.6c2]
// CHECK:STDOUT:   %vtable_decl: ref %ptr.454 = vtable_decl @X.vtable [concrete = constants.%X.vtable_decl]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:   vtable_decl = %vtable_decl
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .CallF = imports.%X.CallF.cpp_overload_set.value
// CHECK:STDOUT:   import Cpp//...
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @X.vtable {
// CHECK:STDOUT:   imports.%X.f.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Z.vtable {
// CHECK:STDOUT:   constants.%Z.f.72c00c.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @D.vtable {
// CHECK:STDOUT:   @D.%D.f.decl.loc8_30.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: virtual fn @X.f(%self.param: ref %X);
// CHECK:STDOUT:
// CHECK:STDOUT: fn @f__carbon_thunk(%this.param: %X) [cpp_thunk imports.%X.f.decl];
// CHECK:STDOUT:
// CHECK:STDOUT: override fn @D.f.loc8_30.1(%self.param: %D) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: override fn @Z.f.1 [thunk imports.%Main.import_ref.b71 for imports.%X.f.decl] [from "base.carbon"];
// CHECK:STDOUT:
// CHECK:STDOUT: override fn @D.f.loc8_30.2(%self.param: ref %X) [thunk @D.%D.f.decl.loc8_30.1 for imports.%Z.f.decl.4069f0.1] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %f.ref: %D.f.type.290309.1 = name_ref f, @D.%D.f.decl.loc8_30.1 [concrete = constants.%D.f.72c00c.1]
// CHECK:STDOUT:   %.loc8_30.1: ref %Z = enclosing_class_access %self.param, element0
// CHECK:STDOUT:   %.loc8_30.2: ref %D = enclosing_class_access %.loc8_30.1, element0
// CHECK:STDOUT:   %D.f.bound: <bound method> = bound_method %.loc8_30.2, %f.ref
// CHECK:STDOUT:   %.loc8_30.3: %D = acquire_value %.loc8_30.2
// CHECK:STDOUT:   %D.f.call: init %empty_tuple.type = call %D.f.bound(%.loc8_30.3)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Z.__destroy_thunk(%self.param: ref %Z) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Op.ref: %DestroyImpl.assoc_type = name_ref Op, imports.%Core.import_ref.d90 [concrete = constants.%assoc0.653]
// CHECK:STDOUT:   %impl.elem0: %.596 = impl_witness_access constants.%DestroyImpl.impl_witness.a64, element0 [concrete = constants.%T.as_type.as.DestroyImpl.impl.Op.b88]
// CHECK:STDOUT:   %bound_method.1: <bound method> = bound_method %self.param, %impl.elem0
// CHECK:STDOUT:   %SubobjectDestroy.facet.1: %SubobjectDestroy.type = facet_value constants.%Z, (constants.%custom_witness.b80ef6.2) [concrete = constants.%SubobjectDestroy.facet.014]
// CHECK:STDOUT:   %.1: %SubobjectDestroy.type = converted constants.%Z, %SubobjectDestroy.facet.1 [concrete = constants.%SubobjectDestroy.facet.014]
// CHECK:STDOUT:   %SubobjectDestroy.facet.2: %SubobjectDestroy.type = facet_value constants.%Z, (constants.%custom_witness.b80ef6.2) [concrete = constants.%SubobjectDestroy.facet.014]
// CHECK:STDOUT:   %.2: %SubobjectDestroy.type = converted constants.%Z, %SubobjectDestroy.facet.2 [concrete = constants.%SubobjectDestroy.facet.014]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @T.as_type.as.DestroyImpl.impl.Op(constants.%SubobjectDestroy.facet.014) [concrete = constants.%T.as_type.as.DestroyImpl.impl.Op.specific_fn.335]
// CHECK:STDOUT:   %bound_method.2: <bound method> = bound_method %self.param, %specific_fn
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.call: init %empty_tuple.type = call %bound_method.2(%self.param)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @X.cpp_destructor(%self.param: ref %X) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.2(%self.param: ref %.4b1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.3(%self.param: ref %Z) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Z.f.cpp_thunk(%self.param: ref %X) [cpp_thunk imports.%Z.f.decl.4069f0.1] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %f.ref.1: %Z.f.type.290309.1 = name_ref f, imports.%Z.f.decl.4069f0.1 [concrete = constants.%Z.f.72c00c.1]
// CHECK:STDOUT:   %Z.f.bound.1: <bound method> = bound_method %self.param, %f.ref.1
// CHECK:STDOUT:   %f.ref.2: %Z.f.type.290309.2 = name_ref f, imports.%Main.import_ref.b71 [concrete = constants.%Z.f.72c00c.2]
// CHECK:STDOUT:   %.1: ref %Z = enclosing_class_access %self.param, element0
// CHECK:STDOUT:   %Z.f.bound.2: <bound method> = bound_method %.1, %f.ref.2
// CHECK:STDOUT:   %.2: %Z = acquire_value %.1
// CHECK:STDOUT:   %Z.f.call: init %empty_tuple.type = call %Z.f.bound.2(%.2)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: override fn @Z.f.2 [from "base.carbon"];
// CHECK:STDOUT:
// CHECK:STDOUT: fn @D.__destroy_thunk(%self.param: ref %D) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %impl.elem0: %.878 = impl_witness_access constants.%DestroyImpl.impl_witness.532, element0 [concrete = constants.%T.as_type.as.DestroyImpl.impl.Op.cff]
// CHECK:STDOUT:   %bound_method.loc6_9.1: <bound method> = bound_method %self.param, %impl.elem0
// CHECK:STDOUT:   %SubobjectDestroy.facet.loc6_9.1: %SubobjectDestroy.type = facet_value constants.%D, (constants.%custom_witness.b80ef6.4) [concrete = constants.%SubobjectDestroy.facet.293]
// CHECK:STDOUT:   %.loc6_9.1: %SubobjectDestroy.type = converted constants.%D, %SubobjectDestroy.facet.loc6_9.1 [concrete = constants.%SubobjectDestroy.facet.293]
// CHECK:STDOUT:   %SubobjectDestroy.facet.loc6_9.2: %SubobjectDestroy.type = facet_value constants.%D, (constants.%custom_witness.b80ef6.4) [concrete = constants.%SubobjectDestroy.facet.293]
// CHECK:STDOUT:   %.loc6_9.2: %SubobjectDestroy.type = converted constants.%D, %SubobjectDestroy.facet.loc6_9.2 [concrete = constants.%SubobjectDestroy.facet.293]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @T.as_type.as.DestroyImpl.impl.Op(constants.%SubobjectDestroy.facet.293) [concrete = constants.%T.as_type.as.DestroyImpl.impl.Op.specific_fn.fee]
// CHECK:STDOUT:   %bound_method.loc6_9.2: <bound method> = bound_method %self.param, %specific_fn
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.call: init %empty_tuple.type = call %bound_method.loc6_9.2(%self.param)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_9.1(%self.param: ref %.870) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_9.2(%self.param: ref %D) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @D.f.cpp_thunk(%self.param: ref %X) [cpp_thunk @D.%D.f.decl.loc8_30.2] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %f.ref.loc8_30.1: %D.f.type.290309.2 = name_ref f, @D.%D.f.decl.loc8_30.2 [concrete = constants.%D.f.72c00c.2]
// CHECK:STDOUT:   %D.f.bound.loc8_30.1: <bound method> = bound_method %self.param, %f.ref.loc8_30.1
// CHECK:STDOUT:   %f.ref.loc8_30.2: %D.f.type.290309.1 = name_ref f, @D.%D.f.decl.loc8_30.1 [concrete = constants.%D.f.72c00c.1]
// CHECK:STDOUT:   %.loc8_30.1: ref %Z = enclosing_class_access %self.param, element0
// CHECK:STDOUT:   %.loc8_30.2: ref %D = enclosing_class_access %.loc8_30.1, element0
// CHECK:STDOUT:   %D.f.bound.loc8_30.2: <bound method> = bound_method %.loc8_30.2, %f.ref.loc8_30.2
// CHECK:STDOUT:   %.loc8_30.3: %D = acquire_value %.loc8_30.2
// CHECK:STDOUT:   %D.f.call: init %empty_tuple.type = call %D.f.bound.loc8_30.2(%.loc8_30.3)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%d.param: %ptr.d57) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %d.ref: %ptr.d57 = name_ref d, %d
// CHECK:STDOUT:   %.loc12_4.1: ref %D = deref %d.ref
// CHECK:STDOUT:   %CallF.ref: %X.CallF.cpp_overload_set.type = name_ref CallF, imports.%X.CallF.cpp_overload_set.value [concrete = constants.%X.CallF.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc12_4.1, %CallF.ref
// CHECK:STDOUT:   %.loc12_4.2: ref %Z = class_element_access %.loc12_4.1, element0
// CHECK:STDOUT:   %.loc12_4.3: ref %X = class_element_access %.loc12_4.2, element0
// CHECK:STDOUT:   %.loc12_4.4: ref %X = converted %.loc12_4.1, %.loc12_4.3
// CHECK:STDOUT:   %CallF__carbon_thunk.call: init %empty_tuple.type = call imports.%CallF__carbon_thunk.decl(%.loc12_4.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @X.CallF(%self.param: ref %X);
// CHECK:STDOUT:
// CHECK:STDOUT: fn @CallF__carbon_thunk(%this.param: %X) [cpp_thunk imports.%X.CallF.decl];
// CHECK:STDOUT:
