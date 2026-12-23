// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=ignore
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/override_two_dynamic_bases.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/override_two_dynamic_bases.carbon

// --- two_bases.h
struct B1 {
  virtual auto f() -> int { return 1; }
};

struct B2 {
  virtual auto g() -> int { return 2; }
};

struct C : B1, B2 {};

// --- override_primary.carbon
library "[[@TEST_NAME]]";

import Cpp library "two_bases.h";

class D {
  extend base: Cpp.C;
  override fn f(unused ref self) -> i32 { return 3; }
}

// --- fail_override_secondary.carbon
library "[[@TEST_NAME]]";

import Cpp library "two_bases.h";

class E {
  extend base: Cpp.C;
  // A function that only a non-primary C++ base declares has no slot in the
  // class's primary vtable, so there is nothing to override there.
  // CHECK:STDERR:        ╭─┤ fail_override_secondary.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   override fn g(unused ref self) -> i32 { return 4; }
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                    ┗━━┫ error: override without compatible virtual in base class
  // CHECK:STDERR:        ·                       ┃        [OverrideWithoutVirtualInBase]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn g(unused ref self) -> i32 { return 4; }
}

// CHECK:STDOUT: --- override_primary.carbon = $override_primary
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %B1: type = class_type @B1 [concrete]
// CHECK:STDOUT:   %C.elem.180: type = unbound_element_type %C, %B1 [concrete]
// CHECK:STDOUT:   %B2: type = class_type @B2 [concrete]
// CHECK:STDOUT:   %C.elem.2fb: type = unbound_element_type %C, %B2 [concrete]
// CHECK:STDOUT:   %.638: type = custom_layout_type {size=16, align=8, .base@0: %B1, .base@8: %B2} [concrete]
// CHECK:STDOUT:   %complete_type.e2f: <witness> = complete_type_witness %.638 [concrete]
// CHECK:STDOUT:   %pattern_type.5b2: type = pattern_type %B1 [concrete]
// CHECK:STDOUT:   %self.param_patt.323: %pattern_type.5b2 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.59c: %pattern_type.5b2 = wrapper_binding_pattern self, %self.param_patt.323 [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %B1.f.type: type = fn_type @B1.f [concrete]
// CHECK:STDOUT:   %B1.f: %B1.f.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %C.vtable_decl: ref %ptr.454 = vtable_decl @C.vtable [concrete]
// CHECK:STDOUT:   %.ab56a3.1: type = custom_layout_type {size=8, align=8, .<vptr>@0: %ptr.454} [concrete]
// CHECK:STDOUT:   %complete_type.6c2b92.1: <witness> = complete_type_witness %.ab56a3.1 [concrete]
// CHECK:STDOUT:   %pattern_type.d1e: type = pattern_type %B2 [concrete]
// CHECK:STDOUT:   %self.param_patt.963: %pattern_type.d1e = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.5e3: %pattern_type.d1e = wrapper_binding_pattern self, %self.param_patt.963 [concrete]
// CHECK:STDOUT:   %B2.g.type: type = fn_type @B2.g [concrete]
// CHECK:STDOUT:   %B2.g: %B2.g.type = struct_value () [concrete]
// CHECK:STDOUT:   %B2.vtable_decl: ref %ptr.454 = vtable_decl @B2.vtable [concrete]
// CHECK:STDOUT:   %.ab56a3.2: type = custom_layout_type {size=8, align=8, .<vptr>@0: %ptr.454} [concrete]
// CHECK:STDOUT:   %complete_type.6c2b92.2: <witness> = complete_type_witness %.ab56a3.2 [concrete]
// CHECK:STDOUT:   %B1.vtable_decl: ref %ptr.454 = vtable_decl @B1.vtable [concrete]
// CHECK:STDOUT:   %D.elem: type = unbound_element_type %D, %C [concrete]
// CHECK:STDOUT:   %pattern_type.d8d: type = pattern_type %D [concrete]
// CHECK:STDOUT:   %self.param_patt.b8e: %pattern_type.d8d = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.86b: %pattern_type.d8d = wrapper_binding_pattern self, %self.param_patt.b8e [concrete]
// CHECK:STDOUT:   %D.f.type.290309.1: type = fn_type @D.f.loc7_41.1 [concrete]
// CHECK:STDOUT:   %D.f.72c00c.1: %D.f.type.290309.1 = struct_value () [concrete]
// CHECK:STDOUT:   %D.f.type.290309.2: type = fn_type @D.f.loc7_41.2 [concrete]
// CHECK:STDOUT:   %D.f.72c00c.2: %D.f.type.290309.2 = struct_value () [concrete]
// CHECK:STDOUT:   %D.vtable_decl: ref %ptr.454 = vtable_decl @D.vtable [concrete]
// CHECK:STDOUT:   %struct_type.base.8d9: type = struct_type {.base: %C} [concrete]
// CHECK:STDOUT:   %complete_type.a71: <witness> = complete_type_witness %struct_type.base.8d9 [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %.292: type = partial_type %C [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc5_9.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.293: %SubobjectDestroy.type = facet_value %D, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.532: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.293) [concrete]
// CHECK:STDOUT:   %DestroyImpl.facet.097: %DestroyImpl.type = facet_value %D, (%DestroyImpl.impl_witness.532) [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.34d: type = fn_type @DestroyImpl.WithSelf.Op, @DestroyImpl.WithSelf(%DestroyImpl.facet.097) [concrete]
// CHECK:STDOUT:   %.878: type = fn_type_with_self_type %DestroyImpl.WithSelf.Op.type.34d, %DestroyImpl.facet.097 [concrete]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.5b9: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.293) [concrete]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.cff: %T.as_type.as.DestroyImpl.impl.Op.type.5b9 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.specific_fn: <specific function> = specific_function %T.as_type.as.DestroyImpl.impl.Op.cff, @T.as_type.as.DestroyImpl.impl.Op(%SubobjectDestroy.facet.293) [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .C = %C.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.decl: type = class_decl @C [concrete = constants.%C] {} {}
// CHECK:STDOUT:   %B1.decl: type = class_decl @B1 [concrete = constants.%B1] {} {}
// CHECK:STDOUT:   %B2.decl: type = class_decl @B2 [concrete = constants.%B2] {} {}
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/parts/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %B1.f.decl: %B1.f.type = fn_decl @B1.f [concrete = constants.%B1.f] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.5b2 = ref_param_pattern [concrete = constants.%self.param_patt.323]
// CHECK:STDOUT:     %self.patt: %pattern_type.5b2 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.59c]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.2 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %int_32: Core.IntLiteral = int_value 32 [concrete = constants.%int_32]
// CHECK:STDOUT:     %i32.1: type = class_type @Int, @Int(constants.%int_32) [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.2: type = type_literal %i32.1 [concrete = constants.%i32]
// CHECK:STDOUT:     %self.param: ref %B1 = ref_param call_param0
// CHECK:STDOUT:     %self: ref %B1 = wrapper_binding self, %self.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %B2.g.decl: %B2.g.type = fn_decl @B2.g [concrete = constants.%B2.g] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.d1e = ref_param_pattern [concrete = constants.%self.param_patt.963]
// CHECK:STDOUT:     %self.patt: %pattern_type.d1e = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.5e3]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.2 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %int_32: Core.IntLiteral = int_value 32 [concrete = constants.%int_32]
// CHECK:STDOUT:     %i32.1: type = class_type @Int, @Int(constants.%int_32) [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.2: type = type_literal %i32.1 [concrete = constants.%i32]
// CHECK:STDOUT:     %self.param: ref %B2 = ref_param call_param0
// CHECK:STDOUT:     %self: ref %B2 = wrapper_binding self, %self.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/parts/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Cpp = imports.%Cpp
// CHECK:STDOUT:     .D = %D.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Cpp.import_cpp = import_cpp {
// CHECK:STDOUT:     import Cpp "two_bases.h"
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %D.decl: type = class_decl @D [concrete = constants.%D] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @D {
// CHECK:STDOUT:   %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %C.ref: type = name_ref C, imports.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:   %.loc6: %D.elem = base_decl %C.ref, element0 [concrete]
// CHECK:STDOUT:   %D.f.decl.loc7_41.1: %D.f.type.290309.1 = fn_decl @D.f.loc7_41.1 [concrete = constants.%D.f.72c00c.1] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.d8d = ref_param_pattern [concrete = constants.%self.param_patt.b8e]
// CHECK:STDOUT:     %self.patt: %pattern_type.d8d = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.86b]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc7_37: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %self.param: ref %D = ref_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, constants.%D [concrete = constants.%D]
// CHECK:STDOUT:     %self: ref %D = wrapper_binding self, %self.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.1: type = specific_constant @B1.f.%i32.2 [concrete = constants.%i32]
// CHECK:STDOUT:   %.2: Core.Form = specific_constant constants.%.0b3 [concrete = constants.%.0b3]
// CHECK:STDOUT:   %D.f.decl.loc7_41.2: %D.f.type.290309.2 = fn_decl @D.f.loc7_41.2 [concrete = constants.%D.f.72c00c.2] {
// CHECK:STDOUT:     %.1: %pattern_type.5b2 = specific_constant constants.%self.param_patt.323 [concrete = constants.%self.param_patt.323]
// CHECK:STDOUT:     %self.patt: %pattern_type.5b2 = wrapper_binding_pattern self, %.1 [concrete = constants.%self.patt.59c]
// CHECK:STDOUT:     %.2: %pattern_type.d94 = specific_constant constants.%return.patt.6fa [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %B1 = ref_param call_param0
// CHECK:STDOUT:     %self: ref %B1 = wrapper_binding self, %self.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %vtable_decl: ref %ptr.454 = vtable_decl @D.vtable [concrete = constants.%D.vtable_decl]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.base.8d9 [concrete = constants.%complete_type.a71]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:   vtable_decl = %vtable_decl
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%D
// CHECK:STDOUT:   .base = %.loc6
// CHECK:STDOUT:   .f [hidden] = %D.f.decl.loc7_41.1
// CHECK:STDOUT:   extend %C.ref
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @C {
// CHECK:STDOUT:   %.1: %C.elem.180 = base_decl imports.%B1.decl, element0 [concrete]
// CHECK:STDOUT:   %.2: %C.elem.2fb = base_decl imports.%B2.decl, element1 [concrete]
// CHECK:STDOUT:   %.3: type = custom_layout_type {size=16, align=8, .base@0: %B1, .base@8: %B2} [concrete = constants.%.638]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %.3 [concrete = constants.%complete_type.e2f]
// CHECK:STDOUT:   %vtable_decl: ref %ptr.454 = vtable_decl @C.vtable [concrete = constants.%C.vtable_decl]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:   vtable_decl = %vtable_decl
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   import Cpp//...
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @B1 {
// CHECK:STDOUT:   %.1: type = custom_layout_type {size=8, align=8, .<vptr>@0: %ptr.454} [concrete = constants.%.ab56a3.2]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %.1 [concrete = constants.%complete_type.6c2b92.2]
// CHECK:STDOUT:   %vtable_decl: ref %ptr.454 = vtable_decl @B1.vtable [concrete = constants.%B1.vtable_decl]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:   vtable_decl = %vtable_decl
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   import Cpp//...
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @B2 {
// CHECK:STDOUT:   %.1: type = custom_layout_type {size=8, align=8, .<vptr>@0: %ptr.454} [concrete = constants.%.ab56a3.1]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %.1 [concrete = constants.%complete_type.6c2b92.1]
// CHECK:STDOUT:   %vtable_decl: ref %ptr.454 = vtable_decl @B2.vtable [concrete = constants.%B2.vtable_decl]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:   vtable_decl = %vtable_decl
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   import Cpp//...
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @C.vtable {
// CHECK:STDOUT:   imports.%B1.f.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @B2.vtable {
// CHECK:STDOUT:   imports.%B2.g.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @B1.vtable {
// CHECK:STDOUT:   imports.%B1.f.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @D.vtable {
// CHECK:STDOUT:   @D.%D.f.decl.loc7_41.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: virtual fn @B1.f(%self.param: ref %B1) -> out %return.param: %i32;
// CHECK:STDOUT:
// CHECK:STDOUT: fn @f__carbon_thunk(%this.param: %B1) -> out %return.param: %i32 [cpp_thunk imports.%B1.f.decl];
// CHECK:STDOUT:
// CHECK:STDOUT: virtual fn @B2.g(%self.param: ref %B2) -> out %return.param: %i32;
// CHECK:STDOUT:
// CHECK:STDOUT: fn @g__carbon_thunk(%this.param: %B2) -> out %return.param: %i32 [cpp_thunk imports.%B2.g.decl];
// CHECK:STDOUT:
// CHECK:STDOUT: override fn @D.f.loc7_41.1(%self.param: ref %D) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %impl.elem0: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc7_51.1: <bound method> = bound_method %int_3, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_51.2: <bound method> = bound_method %int_3, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc7_51.2(%int_3) [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc7_51: init %i32 = converted %int_3, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   return %.loc7_51
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: override fn @D.f.loc7_41.2(%self.param: ref %B1) -> out %return.param: %i32 [thunk @D.%D.f.decl.loc7_41.1 for imports.%B1.f.decl] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %f.ref: %D.f.type.290309.1 = name_ref f, @D.%D.f.decl.loc7_41.1 [concrete = constants.%D.f.72c00c.1]
// CHECK:STDOUT:   %.loc7_41.1: ref %C = enclosing_class_access %self.param, element0
// CHECK:STDOUT:   %.loc7_41.2: ref %D = enclosing_class_access %.loc7_41.1, element0
// CHECK:STDOUT:   %D.f.bound: <bound method> = bound_method %.loc7_41.2, %f.ref
// CHECK:STDOUT:   %D.f.call: init %i32 = call %D.f.bound(%.loc7_41.2)
// CHECK:STDOUT:   return %D.f.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @D.__destroy_thunk(%self.param: ref %D) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %impl.elem0: %.878 = impl_witness_access constants.%DestroyImpl.impl_witness.532, element0 [concrete = constants.%T.as_type.as.DestroyImpl.impl.Op.cff]
// CHECK:STDOUT:   %bound_method.loc5_9.1: <bound method> = bound_method %self.param, %impl.elem0
// CHECK:STDOUT:   %SubobjectDestroy.facet.loc5_9.1: %SubobjectDestroy.type = facet_value constants.%D, (constants.%custom_witness.b80ef6.2) [concrete = constants.%SubobjectDestroy.facet.293]
// CHECK:STDOUT:   %.loc5_9.1: %SubobjectDestroy.type = converted constants.%D, %SubobjectDestroy.facet.loc5_9.1 [concrete = constants.%SubobjectDestroy.facet.293]
// CHECK:STDOUT:   %SubobjectDestroy.facet.loc5_9.2: %SubobjectDestroy.type = facet_value constants.%D, (constants.%custom_witness.b80ef6.2) [concrete = constants.%SubobjectDestroy.facet.293]
// CHECK:STDOUT:   %.loc5_9.2: %SubobjectDestroy.type = converted constants.%D, %SubobjectDestroy.facet.loc5_9.2 [concrete = constants.%SubobjectDestroy.facet.293]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @T.as_type.as.DestroyImpl.impl.Op(constants.%SubobjectDestroy.facet.293) [concrete = constants.%T.as_type.as.DestroyImpl.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_9.2: <bound method> = bound_method %self.param, %specific_fn
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.call: init %empty_tuple.type = call %bound_method.loc5_9.2(%self.param)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @C.cpp_destructor(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_9.1(%self.param: ref %.292) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_9.2(%self.param: ref %D) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @D.f.cpp_thunk(%self.param: ref %B1, %_.param: ref %i32) [cpp_thunk @D.%D.f.decl.loc7_41.2] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %f.ref.loc7_41.1: %D.f.type.290309.2 = name_ref f, @D.%D.f.decl.loc7_41.2 [concrete = constants.%D.f.72c00c.2]
// CHECK:STDOUT:   %D.f.bound.loc7_41.1: <bound method> = bound_method %self.param, %f.ref.loc7_41.1
// CHECK:STDOUT:   %f.ref.loc7_41.2: %D.f.type.290309.1 = name_ref f, @D.%D.f.decl.loc7_41.1 [concrete = constants.%D.f.72c00c.1]
// CHECK:STDOUT:   %.loc7_41.1: ref %C = enclosing_class_access %self.param, element0
// CHECK:STDOUT:   %.loc7_41.2: ref %D = enclosing_class_access %.loc7_41.1, element0
// CHECK:STDOUT:   %D.f.bound.loc7_41.2: <bound method> = bound_method %.loc7_41.2, %f.ref.loc7_41.2
// CHECK:STDOUT:   %D.f.call: init %i32 = call %D.f.bound.loc7_41.2(%.loc7_41.2)
// CHECK:STDOUT:   assign %_.param, %D.f.call
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_override_secondary.carbon = $fail_override_secondary
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %E: type = class_type @E [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %B1: type = class_type @B1 [concrete]
// CHECK:STDOUT:   %C.elem.180: type = unbound_element_type %C, %B1 [concrete]
// CHECK:STDOUT:   %B2: type = class_type @B2 [concrete]
// CHECK:STDOUT:   %C.elem.2fb: type = unbound_element_type %C, %B2 [concrete]
// CHECK:STDOUT:   %.638: type = custom_layout_type {size=16, align=8, .base@0: %B1, .base@8: %B2} [concrete]
// CHECK:STDOUT:   %complete_type.e2f: <witness> = complete_type_witness %.638 [concrete]
// CHECK:STDOUT:   %pattern_type.5b2: type = pattern_type %B1 [concrete]
// CHECK:STDOUT:   %self.param_patt.323: %pattern_type.5b2 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.59c: %pattern_type.5b2 = wrapper_binding_pattern self, %self.param_patt.323 [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %B1.f.type: type = fn_type @B1.f [concrete]
// CHECK:STDOUT:   %B1.f: %B1.f.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %C.vtable_decl: ref %ptr.454 = vtable_decl @C.vtable [concrete]
// CHECK:STDOUT:   %.ab56a3.1: type = custom_layout_type {size=8, align=8, .<vptr>@0: %ptr.454} [concrete]
// CHECK:STDOUT:   %complete_type.6c2b92.1: <witness> = complete_type_witness %.ab56a3.1 [concrete]
// CHECK:STDOUT:   %pattern_type.d1e: type = pattern_type %B2 [concrete]
// CHECK:STDOUT:   %self.param_patt.963: %pattern_type.d1e = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.5e3: %pattern_type.d1e = wrapper_binding_pattern self, %self.param_patt.963 [concrete]
// CHECK:STDOUT:   %B2.g.type: type = fn_type @B2.g [concrete]
// CHECK:STDOUT:   %B2.g: %B2.g.type = struct_value () [concrete]
// CHECK:STDOUT:   %B2.vtable_decl: ref %ptr.454 = vtable_decl @B2.vtable [concrete]
// CHECK:STDOUT:   %.ab56a3.2: type = custom_layout_type {size=8, align=8, .<vptr>@0: %ptr.454} [concrete]
// CHECK:STDOUT:   %complete_type.6c2b92.2: <witness> = complete_type_witness %.ab56a3.2 [concrete]
// CHECK:STDOUT:   %B1.vtable_decl: ref %ptr.454 = vtable_decl @B1.vtable [concrete]
// CHECK:STDOUT:   %E.elem: type = unbound_element_type %E, %C [concrete]
// CHECK:STDOUT:   %pattern_type.849: type = pattern_type %E [concrete]
// CHECK:STDOUT:   %self.param_patt.0d2: %pattern_type.849 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.d80: %pattern_type.849 = wrapper_binding_pattern self, %self.param_patt.0d2 [concrete]
// CHECK:STDOUT:   %E.g.type: type = fn_type @E.g [concrete]
// CHECK:STDOUT:   %E.g: %E.g.type = struct_value () [concrete]
// CHECK:STDOUT:   %E.vtable_decl: ref %ptr.454 = vtable_decl @E.vtable [concrete]
// CHECK:STDOUT:   %struct_type.base.8d9: type = struct_type {.base: %C} [concrete]
// CHECK:STDOUT:   %complete_type.a71: <witness> = complete_type_witness %struct_type.base.8d9 [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %.292: type = partial_type %C [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc5_9.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.540: %SubobjectDestroy.type = facet_value %E, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.c29: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.540) [concrete]
// CHECK:STDOUT:   %DestroyImpl.facet.b98: %DestroyImpl.type = facet_value %E, (%DestroyImpl.impl_witness.c29) [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.fc0: type = fn_type @DestroyImpl.WithSelf.Op, @DestroyImpl.WithSelf(%DestroyImpl.facet.b98) [concrete]
// CHECK:STDOUT:   %.6a6: type = fn_type_with_self_type %DestroyImpl.WithSelf.Op.type.fc0, %DestroyImpl.facet.b98 [concrete]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6a: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.540) [concrete]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.5c9: %T.as_type.as.DestroyImpl.impl.Op.type.a6a = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.specific_fn: <specific function> = specific_function %T.as_type.as.DestroyImpl.impl.Op.5c9, @T.as_type.as.DestroyImpl.impl.Op(%SubobjectDestroy.facet.540) [concrete]
// CHECK:STDOUT:   %int_4.0c1: Core.IntLiteral = int_value 4 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_4.6bf: %i32 = int_value 4 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .C = %C.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.decl: type = class_decl @C [concrete = constants.%C] {} {}
// CHECK:STDOUT:   %B1.decl: type = class_decl @B1 [concrete = constants.%B1] {} {}
// CHECK:STDOUT:   %B2.decl: type = class_decl @B2 [concrete = constants.%B2] {} {}
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/parts/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %B1.f.decl: %B1.f.type = fn_decl @B1.f [concrete = constants.%B1.f] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.5b2 = ref_param_pattern [concrete = constants.%self.param_patt.323]
// CHECK:STDOUT:     %self.patt: %pattern_type.5b2 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.59c]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.2 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %int_32: Core.IntLiteral = int_value 32 [concrete = constants.%int_32]
// CHECK:STDOUT:     %i32.1: type = class_type @Int, @Int(constants.%int_32) [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.2: type = type_literal %i32.1 [concrete = constants.%i32]
// CHECK:STDOUT:     %self.param: ref %B1 = ref_param call_param0
// CHECK:STDOUT:     %self: ref %B1 = wrapper_binding self, %self.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %B2.g.decl: %B2.g.type = fn_decl @B2.g [concrete = constants.%B2.g] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.d1e = ref_param_pattern [concrete = constants.%self.param_patt.963]
// CHECK:STDOUT:     %self.patt: %pattern_type.d1e = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.5e3]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.2 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %int_32: Core.IntLiteral = int_value 32 [concrete = constants.%int_32]
// CHECK:STDOUT:     %i32.1: type = class_type @Int, @Int(constants.%int_32) [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.2: type = type_literal %i32.1 [concrete = constants.%i32]
// CHECK:STDOUT:     %self.param: ref %B2 = ref_param call_param0
// CHECK:STDOUT:     %self: ref %B2 = wrapper_binding self, %self.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/parts/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Cpp = imports.%Cpp
// CHECK:STDOUT:     .E = %E.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Cpp.import_cpp = import_cpp {
// CHECK:STDOUT:     import Cpp "two_bases.h"
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %E.decl: type = class_decl @E [concrete = constants.%E] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @E {
// CHECK:STDOUT:   %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %C.ref: type = name_ref C, imports.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:   %.loc6: %E.elem = base_decl %C.ref, element0 [concrete]
// CHECK:STDOUT:   %E.g.decl: %E.g.type = fn_decl @E.g [concrete = constants.%E.g] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.849 = ref_param_pattern [concrete = constants.%self.param_patt.0d2]
// CHECK:STDOUT:     %self.patt: %pattern_type.849 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.d80]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc16_37: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %self.param: ref %E = ref_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, constants.%E [concrete = constants.%E]
// CHECK:STDOUT:     %self: ref %E = wrapper_binding self, %self.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %vtable_decl: ref %ptr.454 = vtable_decl @E.vtable [concrete = constants.%E.vtable_decl]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.base.8d9 [concrete = constants.%complete_type.a71]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:   vtable_decl = %vtable_decl
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%E
// CHECK:STDOUT:   .base = %.loc6
// CHECK:STDOUT:   .g [hidden] = %E.g.decl
// CHECK:STDOUT:   extend %C.ref
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @C {
// CHECK:STDOUT:   %.1: %C.elem.180 = base_decl imports.%B1.decl, element0 [concrete]
// CHECK:STDOUT:   %.2: %C.elem.2fb = base_decl imports.%B2.decl, element1 [concrete]
// CHECK:STDOUT:   %.3: type = custom_layout_type {size=16, align=8, .base@0: %B1, .base@8: %B2} [concrete = constants.%.638]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %.3 [concrete = constants.%complete_type.e2f]
// CHECK:STDOUT:   %vtable_decl: ref %ptr.454 = vtable_decl @C.vtable [concrete = constants.%C.vtable_decl]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:   vtable_decl = %vtable_decl
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   import Cpp//...
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @B1 {
// CHECK:STDOUT:   %.1: type = custom_layout_type {size=8, align=8, .<vptr>@0: %ptr.454} [concrete = constants.%.ab56a3.2]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %.1 [concrete = constants.%complete_type.6c2b92.2]
// CHECK:STDOUT:   %vtable_decl: ref %ptr.454 = vtable_decl @B1.vtable [concrete = constants.%B1.vtable_decl]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:   vtable_decl = %vtable_decl
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   import Cpp//...
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @B2 {
// CHECK:STDOUT:   %.1: type = custom_layout_type {size=8, align=8, .<vptr>@0: %ptr.454} [concrete = constants.%.ab56a3.1]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %.1 [concrete = constants.%complete_type.6c2b92.1]
// CHECK:STDOUT:   %vtable_decl: ref %ptr.454 = vtable_decl @B2.vtable [concrete = constants.%B2.vtable_decl]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:   vtable_decl = %vtable_decl
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   import Cpp//...
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @C.vtable {
// CHECK:STDOUT:   imports.%B1.f.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @B2.vtable {
// CHECK:STDOUT:   imports.%B2.g.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @B1.vtable {
// CHECK:STDOUT:   imports.%B1.f.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @E.vtable {
// CHECK:STDOUT:   constants.%B1.f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: virtual fn @B1.f(%self.param: ref %B1) -> out %return.param: %i32;
// CHECK:STDOUT:
// CHECK:STDOUT: fn @f__carbon_thunk(%this.param: %B1) -> out %return.param: %i32 [cpp_thunk imports.%B1.f.decl];
// CHECK:STDOUT:
// CHECK:STDOUT: virtual fn @B2.g(%self.param: ref %B2) -> out %return.param: %i32;
// CHECK:STDOUT:
// CHECK:STDOUT: fn @g__carbon_thunk(%this.param: %B2) -> out %return.param: %i32 [cpp_thunk imports.%B2.g.decl];
// CHECK:STDOUT:
// CHECK:STDOUT: override fn @E.g(%self.param: ref %E) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_4: Core.IntLiteral = int_value 4 [concrete = constants.%int_4.0c1]
// CHECK:STDOUT:   %impl.elem0: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc16_51.1: <bound method> = bound_method %int_4, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc16_51.2: <bound method> = bound_method %int_4, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc16_51.2(%int_4) [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc16_51: init %i32 = converted %int_4, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   return %.loc16_51
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @E.__destroy_thunk(%self.param: ref %E) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %impl.elem0: %.6a6 = impl_witness_access constants.%DestroyImpl.impl_witness.c29, element0 [concrete = constants.%T.as_type.as.DestroyImpl.impl.Op.5c9]
// CHECK:STDOUT:   %bound_method.loc5_9.1: <bound method> = bound_method %self.param, %impl.elem0
// CHECK:STDOUT:   %SubobjectDestroy.facet.loc5_9.1: %SubobjectDestroy.type = facet_value constants.%E, (constants.%custom_witness.b80ef6.2) [concrete = constants.%SubobjectDestroy.facet.540]
// CHECK:STDOUT:   %.loc5_9.1: %SubobjectDestroy.type = converted constants.%E, %SubobjectDestroy.facet.loc5_9.1 [concrete = constants.%SubobjectDestroy.facet.540]
// CHECK:STDOUT:   %SubobjectDestroy.facet.loc5_9.2: %SubobjectDestroy.type = facet_value constants.%E, (constants.%custom_witness.b80ef6.2) [concrete = constants.%SubobjectDestroy.facet.540]
// CHECK:STDOUT:   %.loc5_9.2: %SubobjectDestroy.type = converted constants.%E, %SubobjectDestroy.facet.loc5_9.2 [concrete = constants.%SubobjectDestroy.facet.540]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @T.as_type.as.DestroyImpl.impl.Op(constants.%SubobjectDestroy.facet.540) [concrete = constants.%T.as_type.as.DestroyImpl.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_9.2: <bound method> = bound_method %self.param, %specific_fn
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.call: init %empty_tuple.type = call %bound_method.loc5_9.2(%self.param)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @C.cpp_destructor(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_9.1(%self.param: ref %.292) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_9.2(%self.param: ref %E) = "no_op";
// CHECK:STDOUT:
