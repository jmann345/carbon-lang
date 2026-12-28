// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/method/virtual_import_generic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/method/virtual_import_generic.carbon

// --- base.carbon

library "[[@TEST_NAME]]";

base class Base(T: type) {
  virtual fn F(unused self, unused t: T) {}
  virtual fn G(unused self, t: T*) -> T* { return t; }
}

// --- override.carbon

library "[[@TEST_NAME]]";

import library "base";

// The entries of the vtable are functions of `Base({})`, not of `Base(T)`.

//@dump-sem-ir-begin
class Derived {
  extend base: Base({});
  override fn F(unused self, unused t: {}) {}
}
//@dump-sem-ir-end

// --- override_in_generic.carbon

library "[[@TEST_NAME]]";

import library "base";

//@dump-sem-ir-begin
class Derived(U: type) {
  extend base: Base(U*);
  override fn F(unused self, unused t: U*) {}
}
//@dump-sem-ir-end

// --- fail_override_mismatch.carbon

library "[[@TEST_NAME]]";

import library "base";

class Derived {
  extend base: Base({});
  // CHECK:STDERR:        ╭─┤ fail_override_mismatch.carbon:[[@LINE+16]]:3
  // CHECK:STDERR: ->     │   override fn F(unused self, unused t: {}*) {}
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━┯━━━━━━━━
  // CHECK:STDERR:        ·                        ┗━━━━━━━━━━━━━━━┫ error: cannot implicitly convert
  // CHECK:STDERR:        ·                                     │  ┃        expression of type `{}` to `{}*`
  // CHECK:STDERR:        ·                                     │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·                                     ╰────┤ initializing function parameter
  // CHECK:STDERR:        ·                                          │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ base.carbon
  // CHECK:STDERR:        │   virtual fn F(unused self, unused t: T) {}
  // CHECK:STDERR:        ·   ─────────────┬──────────────────────────
  // CHECK:STDERR:        ·                ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·                   │ [ThunkSignature]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn F(unused self, unused t: {}*) {}
}

// CHECK:STDOUT: --- override.carbon = $override
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %Base.type: type = parameterized_class_name_type @Base [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Base.generic: %Base.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Base.G.type.0c2: type = fn_type @Base.G, @Base(%T.67d) [symbolic]
// CHECK:STDOUT:   %Base.G.4fd: %Base.G.type.0c2 = struct_value () [symbolic]
// CHECK:STDOUT:   %Base.G.specific_fn.0b5: <specific function> = specific_function %Base.G.4fd, @Base.G(%T.67d) [symbolic]
// CHECK:STDOUT:   %Base.F.type.8d7: type = fn_type @Base.F, @Base(%T.67d) [symbolic]
// CHECK:STDOUT:   %Base.F.886: %Base.F.type.8d7 = struct_value () [symbolic]
// CHECK:STDOUT:   %Base.F.specific_fn.075: <specific function> = specific_function %Base.F.886, @Base.F(%T.67d) [symbolic]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %Base.ec9: type = class_type @Base, @Base(%empty_struct_type) [concrete]
// CHECK:STDOUT:   %Base.G.type.5bc: type = fn_type @Base.G, @Base(%empty_struct_type) [concrete]
// CHECK:STDOUT:   %Base.G.391: %Base.G.type.5bc = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.a96: type = pattern_type %empty_struct_type [concrete]
// CHECK:STDOUT:   %t.param_patt.640: %pattern_type.a96 = value_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.209: %pattern_type.a96 = wrapper_binding_pattern t, %t.param_patt.640 [concrete]
// CHECK:STDOUT:   %Base.G.specific_fn.5e6: <specific function> = specific_function %Base.G.391, @Base.G(%empty_struct_type) [concrete]
// CHECK:STDOUT:   %Derived.elem: type = unbound_element_type %Derived, %Base.ec9 [concrete]
// CHECK:STDOUT:   %pattern_type.746: type = pattern_type %Derived [concrete]
// CHECK:STDOUT:   %self.param_patt.138: %pattern_type.746 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.ba9: %pattern_type.746 = wrapper_binding_pattern self, %self.param_patt.138 [concrete]
// CHECK:STDOUT:   %Derived.F.type.6a9531.1: type = fn_type @Derived.F.loc11_44.1 [concrete]
// CHECK:STDOUT:   %Derived.F.8ee639.1: %Derived.F.type.6a9531.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Derived.F.type.6a9531.2: type = fn_type @Derived.F.loc11_44.2 [concrete]
// CHECK:STDOUT:   %Derived.F.8ee639.2: %Derived.F.type.6a9531.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Derived.vtable_decl: ref %ptr.454 = vtable_decl @Derived.vtable [concrete]
// CHECK:STDOUT:   %struct_type.base.c26: type = struct_type {.base: %Base.ec9} [concrete]
// CHECK:STDOUT:   %complete_type.b12: <witness> = complete_type_witness %struct_type.base.c26 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Base: %Base.type = import_ref Main//base, Base, loaded [concrete = constants.%Base.generic]
// CHECK:STDOUT:   %Base.F.decl: @Base.%Base.F.type (%Base.F.type.8d7) = fn_decl @Base.F [symbolic = @Base.%Base.F (constants.%Base.F.886)] {} {}
// CHECK:STDOUT:   %Main.import_ref.105: <specific function> = import_ref Main//base, loc7_1, loaded [symbolic = @Base.%Base.F.specific_fn (constants.%Base.F.specific_fn.075)]
// CHECK:STDOUT:   %Main.import_ref.178: <specific function> = import_ref Main//base, loc7_1, loaded [symbolic = @Base.%Base.G.specific_fn (constants.%Base.G.specific_fn.0b5)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Derived.decl: type = class_decl @Derived [concrete = constants.%Derived] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Derived {
// CHECK:STDOUT:   %Base.ref: %Base.type = name_ref Base, imports.%Main.Base [concrete = constants.%Base.generic]
// CHECK:STDOUT:   %.loc10_22: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc10_23: type = converted %.loc10_22, constants.%empty_struct_type [concrete = constants.%empty_struct_type]
// CHECK:STDOUT:   %Base: type = class_type @Base, @Base(constants.%empty_struct_type) [concrete = constants.%Base.ec9]
// CHECK:STDOUT:   %.loc10_24: %Derived.elem = base_decl %Base, element0 [concrete]
// CHECK:STDOUT:   %Derived.F.decl.loc11_44.1: %Derived.F.type.6a9531.1 = fn_decl @Derived.F.loc11_44.1 [concrete = constants.%Derived.F.8ee639.1] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.746 = value_param_pattern [concrete = constants.%self.param_patt.138]
// CHECK:STDOUT:     %self.patt: %pattern_type.746 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.ba9]
// CHECK:STDOUT:     %t.param_patt: %pattern_type.a96 = value_param_pattern [concrete = constants.%t.param_patt.640]
// CHECK:STDOUT:     %t.patt: %pattern_type.a96 = wrapper_binding_pattern t, %t.param_patt [concrete = constants.%t.patt.209]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: %Derived = value_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, constants.%Derived [concrete = constants.%Derived]
// CHECK:STDOUT:     %self: %Derived = wrapper_binding self, %self.param
// CHECK:STDOUT:     %t.param: %empty_struct_type = value_param call_param1
// CHECK:STDOUT:     %.loc11_41.1: type = splice_block %.loc11_41.3 [concrete = constants.%empty_struct_type] {
// CHECK:STDOUT:       %.loc11_41.2: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:       %.loc11_41.3: type = converted %.loc11_41.2, constants.%empty_struct_type [concrete = constants.%empty_struct_type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %t: %empty_struct_type = wrapper_binding t, %t.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Derived.F.decl.loc11_44.2: %Derived.F.type.6a9531.2 = fn_decl @Derived.F.loc11_44.2 [concrete = constants.%Derived.F.8ee639.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %vtable_decl: ref %ptr.454 = vtable_decl @Derived.vtable [concrete = constants.%Derived.vtable_decl]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.base.c26 [concrete = constants.%complete_type.b12]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:   vtable_decl = %vtable_decl
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Derived
// CHECK:STDOUT:   .Base = <poisoned>
// CHECK:STDOUT:   .base = %.loc10_24
// CHECK:STDOUT:   .F [hidden] = %Derived.F.decl.loc11_44.1
// CHECK:STDOUT:   extend %Base
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Base.vtable {
// CHECK:STDOUT:   imports.%Main.import_ref.105
// CHECK:STDOUT:   imports.%Main.import_ref.178
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Derived.vtable {
// CHECK:STDOUT:   @Derived.%Derived.F.decl.loc11_44.2
// CHECK:STDOUT:   constants.%Base.G.specific_fn.5e6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: override fn @Derived.F.loc11_44.1(%self.param: %Derived, %t.param: %empty_struct_type) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: override fn @Derived.F.loc11_44.2(%self.param: %Base.ec9, %t.param: %empty_struct_type) [thunk @Derived.%Derived.F.decl.loc11_44.1 for imports.%Base.F.decl, @Base.F(constants.%empty_struct_type)] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %Derived.F.type.6a9531.1 = name_ref F, @Derived.%Derived.F.decl.loc11_44.1 [concrete = constants.%Derived.F.8ee639.1]
// CHECK:STDOUT:   %.loc11_44.1: ref %Base.ec9 = value_as_ref %self.param
// CHECK:STDOUT:   %.loc11_44.2: ref %Derived = enclosing_class_access %.loc11_44.1, element0
// CHECK:STDOUT:   %.loc11_44.3: %Derived = acquire_value %.loc11_44.2
// CHECK:STDOUT:   %Derived.F.bound: <bound method> = bound_method %.loc11_44.3, %F.ref
// CHECK:STDOUT:   %Derived.F.call: init %empty_tuple.type = call %Derived.F.bound(%.loc11_44.3, %t.param)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- override_in_generic.carbon = $override_in_generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %U.patt.a4c: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U.67d: type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %Derived.type: type = parameterized_class_name_type @Derived [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Derived.generic: %Derived.type = struct_value () [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived, @Derived(%U.67d) [symbolic]
// CHECK:STDOUT:   %Base.type: type = parameterized_class_name_type @Base [concrete]
// CHECK:STDOUT:   %Base.generic: %Base.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Base.G.type.0c2: type = fn_type @Base.G, @Base(%T.67d) [symbolic]
// CHECK:STDOUT:   %Base.G.4fd: %Base.G.type.0c2 = struct_value () [symbolic]
// CHECK:STDOUT:   %Base.G.specific_fn.0b5: <specific function> = specific_function %Base.G.4fd, @Base.G(%T.67d) [symbolic]
// CHECK:STDOUT:   %Base.F.type.8d7: type = fn_type @Base.F, @Base(%T.67d) [symbolic]
// CHECK:STDOUT:   %Base.F.886: %Base.F.type.8d7 = struct_value () [symbolic]
// CHECK:STDOUT:   %Base.F.specific_fn.075: <specific function> = specific_function %Base.F.886, @Base.F(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.e8f8f9.2: type = ptr_type %U.67d [symbolic]
// CHECK:STDOUT:   %Base.c50: type = class_type @Base, @Base(%ptr.e8f8f9.2) [symbolic]
// CHECK:STDOUT:   %Base.F.type.ce1: type = fn_type @Base.F, @Base(%ptr.e8f8f9.2) [symbolic]
// CHECK:STDOUT:   %Base.F.16f: %Base.F.type.ce1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Base.G.type.479: type = fn_type @Base.G, @Base(%ptr.e8f8f9.2) [symbolic]
// CHECK:STDOUT:   %Base.G.599: %Base.G.type.479 = struct_value () [symbolic]
// CHECK:STDOUT:   %pattern_type.b8f: type = pattern_type %Base.c50 [symbolic]
// CHECK:STDOUT:   %self.param_patt.03e: %pattern_type.b8f = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.418: %pattern_type.b8f = wrapper_binding_pattern self, %self.param_patt.03e [symbolic]
// CHECK:STDOUT:   %pattern_type.4f4b84.2: type = pattern_type %ptr.e8f8f9.2 [symbolic]
// CHECK:STDOUT:   %t.param_patt.47b2c8.2: %pattern_type.4f4b84.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt.4bb685.2: %pattern_type.4f4b84.2 = wrapper_binding_pattern t, %t.param_patt.47b2c8.2 [symbolic]
// CHECK:STDOUT:   %Base.F.specific_fn.416: <specific function> = specific_function %Base.F.16f, @Base.F(%ptr.e8f8f9.2) [symbolic]
// CHECK:STDOUT:   %Base.G.specific_fn.38c: <specific function> = specific_function %Base.G.599, @Base.G(%ptr.e8f8f9.2) [symbolic]
// CHECK:STDOUT:   %require_complete.d39: <witness> = require_complete_type %Base.c50 [symbolic]
// CHECK:STDOUT:   %Derived.elem: type = unbound_element_type %Derived, %Base.c50 [symbolic]
// CHECK:STDOUT:   %pattern_type.8e7: type = pattern_type %Derived [symbolic]
// CHECK:STDOUT:   %self.param_patt.17f: %pattern_type.8e7 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.126: %pattern_type.8e7 = wrapper_binding_pattern self, %self.param_patt.17f [symbolic]
// CHECK:STDOUT:   %Derived.F.type.a03fba.1: type = fn_type @Derived.F.loc9_44.1, @Derived(%U.67d) [symbolic]
// CHECK:STDOUT:   %Derived.F.bf3c38.1: %Derived.F.type.a03fba.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Derived.F.type.a03fba.2: type = fn_type @Derived.F.loc9_44.2, @Derived(%U.67d) [symbolic]
// CHECK:STDOUT:   %Derived.F.bf3c38.2: %Derived.F.type.a03fba.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %Derived.F.specific_fn.2453ea.1: <specific function> = specific_function %Derived.F.bf3c38.2, @Derived.F.loc9_44.2(%U.67d) [symbolic]
// CHECK:STDOUT:   %Derived.vtable_decl: ref %ptr.454 = vtable_decl @Derived.vtable [concrete]
// CHECK:STDOUT:   %struct_type.base.d4c: type = struct_type {.base: %Base.c50} [symbolic]
// CHECK:STDOUT:   %complete_type.248: <witness> = complete_type_witness %struct_type.base.d4c [symbolic]
// CHECK:STDOUT:   %require_complete.f2a: <witness> = require_complete_type %Derived [symbolic]
// CHECK:STDOUT:   %require_complete.ef162c.2: <witness> = require_complete_type %ptr.e8f8f9.2 [symbolic]
// CHECK:STDOUT:   %Derived.F.specific_fn.2453ea.2: <specific function> = specific_function %Derived.F.bf3c38.1, @Derived.F.loc9_44.1(%U.67d) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Base: %Base.type = import_ref Main//base, Base, loaded [concrete = constants.%Base.generic]
// CHECK:STDOUT:   %Base.F.decl: @Base.%Base.F.type (%Base.F.type.8d7) = fn_decl @Base.F [symbolic = @Base.%Base.F (constants.%Base.F.886)] {} {}
// CHECK:STDOUT:   %Main.import_ref.105: <specific function> = import_ref Main//base, loc7_1, loaded [symbolic = @Base.%Base.F.specific_fn (constants.%Base.F.specific_fn.075)]
// CHECK:STDOUT:   %Main.import_ref.178: <specific function> = import_ref Main//base, loc7_1, loaded [symbolic = @Base.%Base.G.specific_fn (constants.%Base.G.specific_fn.0b5)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Derived.decl: %Derived.type = class_decl @Derived [concrete = constants.%Derived.generic] {
// CHECK:STDOUT:     %U.patt.loc7_16.1: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc7_16.2 (constants.%U.patt.a4c)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc7_18.1: type = splice_block %.loc7_18.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc7_18.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc7_16.2: type = symbolic_binding U, 0 [symbolic = %U.loc7_16.1 (constants.%U.67d)]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @Derived(%U.loc7_16.2: type) {
// CHECK:STDOUT:   %U.patt.loc7_16.2: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc7_16.2 (constants.%U.patt.a4c)]
// CHECK:STDOUT:   %U.loc7_16.1: type = symbolic_binding U, 0 [symbolic = %U.loc7_16.1 (constants.%U.67d)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %ptr.loc8_22.2: type = ptr_type %U.loc7_16.1 [symbolic = %ptr.loc8_22.2 (constants.%ptr.e8f8f9.2)]
// CHECK:STDOUT:   %Base.loc8_23.2: type = class_type @Base, @Base(%ptr.loc8_22.2) [symbolic = %Base.loc8_23.2 (constants.%Base.c50)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Base.loc8_23.2 [symbolic = %require_complete (constants.%require_complete.d39)]
// CHECK:STDOUT:   %Derived: type = class_type @Derived, @Derived(%U.loc7_16.1) [symbolic = %Derived (constants.%Derived)]
// CHECK:STDOUT:   %Derived.elem: type = unbound_element_type %Derived, %Base.loc8_23.2 [symbolic = %Derived.elem (constants.%Derived.elem)]
// CHECK:STDOUT:   %Derived.F.type.loc9_44.1: type = fn_type @Derived.F.loc9_44.1, @Derived(%U.loc7_16.1) [symbolic = %Derived.F.type.loc9_44.1 (constants.%Derived.F.type.a03fba.1)]
// CHECK:STDOUT:   %Derived.F.loc9_44.1: @Derived.%Derived.F.type.loc9_44.1 (%Derived.F.type.a03fba.1) = struct_value () [symbolic = %Derived.F.loc9_44.1 (constants.%Derived.F.bf3c38.1)]
// CHECK:STDOUT:   %Base.F.type: type = fn_type @Base.F, @Base(%ptr.loc8_22.2) [symbolic = %Base.F.type (constants.%Base.F.type.ce1)]
// CHECK:STDOUT:   %Base.F: @Derived.%Base.F.type (%Base.F.type.ce1) = struct_value () [symbolic = %Base.F (constants.%Base.F.16f)]
// CHECK:STDOUT:   %Base.F.specific_fn.loc10_1.2: <specific function> = specific_function %Base.F, @Base.F(%ptr.loc8_22.2) [symbolic = %Base.F.specific_fn.loc10_1.2 (constants.%Base.F.specific_fn.416)]
// CHECK:STDOUT:   %Derived.F.type.loc9_44.2: type = fn_type @Derived.F.loc9_44.2, @Derived(%U.loc7_16.1) [symbolic = %Derived.F.type.loc9_44.2 (constants.%Derived.F.type.a03fba.2)]
// CHECK:STDOUT:   %Derived.F.loc9_44.2: @Derived.%Derived.F.type.loc9_44.2 (%Derived.F.type.a03fba.2) = struct_value () [symbolic = %Derived.F.loc9_44.2 (constants.%Derived.F.bf3c38.2)]
// CHECK:STDOUT:   %Derived.F.specific_fn.loc10_1.2: <specific function> = specific_function %Derived.F.loc9_44.2, @Derived.F.loc9_44.2(%U.loc7_16.1) [symbolic = %Derived.F.specific_fn.loc10_1.2 (constants.%Derived.F.specific_fn.2453ea.1)]
// CHECK:STDOUT:   %Base.G.type: type = fn_type @Base.G, @Base(%ptr.loc8_22.2) [symbolic = %Base.G.type (constants.%Base.G.type.479)]
// CHECK:STDOUT:   %Base.G: @Derived.%Base.G.type (%Base.G.type.479) = struct_value () [symbolic = %Base.G (constants.%Base.G.599)]
// CHECK:STDOUT:   %Base.G.specific_fn.loc10_1.2: <specific function> = specific_function %Base.G, @Base.G(%ptr.loc8_22.2) [symbolic = %Base.G.specific_fn.loc10_1.2 (constants.%Base.G.specific_fn.38c)]
// CHECK:STDOUT:   %struct_type.base: type = struct_type {.base: @Derived.%Base.loc8_23.2 (%Base.c50)} [symbolic = %struct_type.base (constants.%struct_type.base.d4c)]
// CHECK:STDOUT:   %complete_type.loc10_1.2: <witness> = complete_type_witness %struct_type.base [symbolic = %complete_type.loc10_1.2 (constants.%complete_type.248)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %Base.ref: %Base.type = name_ref Base, imports.%Main.Base [concrete = constants.%Base.generic]
// CHECK:STDOUT:     %U.ref: type = name_ref U, %U.loc7_16.2 [symbolic = %U.loc7_16.1 (constants.%U.67d)]
// CHECK:STDOUT:     %ptr.loc8_22.1: type = ptr_type %U.ref [symbolic = %ptr.loc8_22.2 (constants.%ptr.e8f8f9.2)]
// CHECK:STDOUT:     %Base.loc8_23.1: type = class_type @Base, @Base(constants.%ptr.e8f8f9.2) [symbolic = %Base.loc8_23.2 (constants.%Base.c50)]
// CHECK:STDOUT:     %.loc8: @Derived.%Derived.elem (%Derived.elem) = base_decl %Base.loc8_23.1, element0 [concrete]
// CHECK:STDOUT:     %Derived.F.decl.loc9_44.1: @Derived.%Derived.F.type.loc9_44.1 (%Derived.F.type.a03fba.1) = fn_decl @Derived.F.loc9_44.1 [symbolic = @Derived.%Derived.F.loc9_44.1 (constants.%Derived.F.bf3c38.1)] {
// CHECK:STDOUT:       %self.param_patt.loc9_24.1: @Derived.F.loc9_44.1.%pattern_type.loc9_24 (%pattern_type.8e7) = value_param_pattern [symbolic = %self.param_patt.loc9_24.2 (constants.%self.param_patt.17f)]
// CHECK:STDOUT:       %self.patt.loc9_24.1: @Derived.F.loc9_44.1.%pattern_type.loc9_24 (%pattern_type.8e7) = wrapper_binding_pattern self, %self.param_patt.loc9_24.1 [symbolic = %self.patt.loc9_24.2 (constants.%self.patt.126)]
// CHECK:STDOUT:       %t.param_patt.loc9_38.1: @Derived.F.loc9_44.1.%pattern_type.loc9_38 (%pattern_type.4f4b84.2) = value_param_pattern [symbolic = %t.param_patt.loc9_38.2 (constants.%t.param_patt.47b2c8.2)]
// CHECK:STDOUT:       %t.patt.loc9_38.1: @Derived.F.loc9_44.1.%pattern_type.loc9_38 (%pattern_type.4f4b84.2) = wrapper_binding_pattern t, %t.param_patt.loc9_38.1 [symbolic = %t.patt.loc9_38.2 (constants.%t.patt.4bb685.2)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %self.param: @Derived.F.loc9_44.1.%Derived (%Derived) = value_param call_param0
// CHECK:STDOUT:       %.loc9_24.1: type = splice_block %Self.ref [symbolic = %Derived (constants.%Derived)] {
// CHECK:STDOUT:         %.loc9_24.2: type = specific_constant constants.%Derived, @Derived(constants.%U.67d) [symbolic = %Derived (constants.%Derived)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc9_24.2 [symbolic = %Derived (constants.%Derived)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @Derived.F.loc9_44.1.%Derived (%Derived) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %t.param: @Derived.F.loc9_44.1.%ptr.loc9_41.1 (%ptr.e8f8f9.2) = value_param call_param1
// CHECK:STDOUT:       %.loc9_41: type = splice_block %ptr.loc9_41.2 [symbolic = %ptr.loc9_41.1 (constants.%ptr.e8f8f9.2)] {
// CHECK:STDOUT:         %.loc9_40: type = specific_constant @Derived.%U.loc7_16.2, @Derived(constants.%U.67d) [symbolic = %U (constants.%U.67d)]
// CHECK:STDOUT:         %U.ref: type = name_ref U, %.loc9_40 [symbolic = %U (constants.%U.67d)]
// CHECK:STDOUT:         %ptr.loc9_41.2: type = ptr_type %U.ref [symbolic = %ptr.loc9_41.1 (constants.%ptr.e8f8f9.2)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %t: @Derived.F.loc9_44.1.%ptr.loc9_41.1 (%ptr.e8f8f9.2) = wrapper_binding t, %t.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Base.F.specific_fn.loc10_1.1: <specific function> = specific_function constants.%Base.F.16f, @Base.F(constants.%ptr.e8f8f9.2) [symbolic = %Base.F.specific_fn.loc10_1.2 (constants.%Base.F.specific_fn.416)]
// CHECK:STDOUT:     %Derived.F.decl.loc9_44.2: @Derived.%Derived.F.type.loc9_44.2 (%Derived.F.type.a03fba.2) = fn_decl @Derived.F.loc9_44.2 [symbolic = @Derived.%Derived.F.loc9_44.2 (constants.%Derived.F.bf3c38.2)] {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Derived.F.specific_fn.loc10_1.1: <specific function> = specific_function %Derived.F.decl.loc9_44.2, @Derived.F.loc9_44.2(constants.%U.67d) [symbolic = %Derived.F.specific_fn.loc10_1.2 (constants.%Derived.F.specific_fn.2453ea.1)]
// CHECK:STDOUT:     %Base.G.specific_fn.loc10_1.1: <specific function> = specific_function constants.%Base.G.599, @Base.G(constants.%ptr.e8f8f9.2) [symbolic = %Base.G.specific_fn.loc10_1.2 (constants.%Base.G.specific_fn.38c)]
// CHECK:STDOUT:     %vtable_decl: ref %ptr.454 = vtable_decl @Derived.vtable [concrete = constants.%Derived.vtable_decl]
// CHECK:STDOUT:     %complete_type.loc10_1.1: <witness> = complete_type_witness constants.%struct_type.base.d4c [symbolic = %complete_type.loc10_1.2 (constants.%complete_type.248)]
// CHECK:STDOUT:     complete_type_witness = %complete_type.loc10_1.1
// CHECK:STDOUT:     vtable_decl = %vtable_decl
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%Derived
// CHECK:STDOUT:     .Base = <poisoned>
// CHECK:STDOUT:     .U = <poisoned>
// CHECK:STDOUT:     .base = %.loc8
// CHECK:STDOUT:     .F [hidden] = %Derived.F.decl.loc9_44.1
// CHECK:STDOUT:     extend %Base.loc8_23.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Base.vtable {
// CHECK:STDOUT:   imports.%Main.import_ref.105
// CHECK:STDOUT:   imports.%Main.import_ref.178
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Derived.vtable {
// CHECK:STDOUT:   @Derived.%Derived.F.specific_fn.loc10_1.1
// CHECK:STDOUT:   @Derived.%Base.G.specific_fn.loc10_1.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic override fn @Derived.F.loc9_44.1(@Derived.%U.loc7_16.2: type) {
// CHECK:STDOUT:   %U: type = symbolic_binding U, 0 [symbolic = %U (constants.%U.67d)]
// CHECK:STDOUT:   %Derived: type = class_type @Derived, @Derived(%U) [symbolic = %Derived (constants.%Derived)]
// CHECK:STDOUT:   %pattern_type.loc9_24: type = pattern_type %Derived [symbolic = %pattern_type.loc9_24 (constants.%pattern_type.8e7)]
// CHECK:STDOUT:   %self.param_patt.loc9_24.2: @Derived.F.loc9_44.1.%pattern_type.loc9_24 (%pattern_type.8e7) = value_param_pattern [symbolic = %self.param_patt.loc9_24.2 (constants.%self.param_patt.17f)]
// CHECK:STDOUT:   %self.patt.loc9_24.2: @Derived.F.loc9_44.1.%pattern_type.loc9_24 (%pattern_type.8e7) = wrapper_binding_pattern self, %self.param_patt.loc9_24.2 [symbolic = %self.patt.loc9_24.2 (constants.%self.patt.126)]
// CHECK:STDOUT:   %ptr.loc9_41.1: type = ptr_type %U [symbolic = %ptr.loc9_41.1 (constants.%ptr.e8f8f9.2)]
// CHECK:STDOUT:   %pattern_type.loc9_38: type = pattern_type %ptr.loc9_41.1 [symbolic = %pattern_type.loc9_38 (constants.%pattern_type.4f4b84.2)]
// CHECK:STDOUT:   %t.param_patt.loc9_38.2: @Derived.F.loc9_44.1.%pattern_type.loc9_38 (%pattern_type.4f4b84.2) = value_param_pattern [symbolic = %t.param_patt.loc9_38.2 (constants.%t.param_patt.47b2c8.2)]
// CHECK:STDOUT:   %t.patt.loc9_38.2: @Derived.F.loc9_44.1.%pattern_type.loc9_38 (%pattern_type.4f4b84.2) = wrapper_binding_pattern t, %t.param_patt.loc9_38.2 [symbolic = %t.patt.loc9_38.2 (constants.%t.patt.4bb685.2)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc9_24: <witness> = require_complete_type %Derived [symbolic = %require_complete.loc9_24 (constants.%require_complete.f2a)]
// CHECK:STDOUT:   %require_complete.loc9_38: <witness> = require_complete_type %ptr.loc9_41.1 [symbolic = %require_complete.loc9_38 (constants.%require_complete.ef162c.2)]
// CHECK:STDOUT:
// CHECK:STDOUT:   override fn(%self.param: @Derived.F.loc9_44.1.%Derived (%Derived), %t.param: @Derived.F.loc9_44.1.%ptr.loc9_41.1 (%ptr.e8f8f9.2)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic override fn @Derived.F.loc9_44.2(@Derived.%U.loc7_16.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Derived.F.type: type = fn_type @Derived.F.loc9_44.1, @Derived(%U) [symbolic = %Derived.F.type (constants.%Derived.F.type.a03fba.1)]
// CHECK:STDOUT:   %Derived.F: @Derived.F.loc9_44.2.%Derived.F.type (%Derived.F.type.a03fba.1) = struct_value () [symbolic = %Derived.F (constants.%Derived.F.bf3c38.1)]
// CHECK:STDOUT:   %Derived: type = class_type @Derived, @Derived(%U) [symbolic = %Derived (constants.%Derived)]
// CHECK:STDOUT:   %Derived.F.specific_fn.loc9_44.2: <specific function> = specific_function %Derived.F, @Derived.F.loc9_44.1(%U) [symbolic = %Derived.F.specific_fn.loc9_44.2 (constants.%Derived.F.specific_fn.2453ea.2)]
// CHECK:STDOUT:
// CHECK:STDOUT:   override fn(%self.param: @Derived.F.loc9_44.2.%Base (%Base.c50), %t.param: @Derived.F.loc9_44.2.%ptr (%ptr.e8f8f9.2)) [thunk @Derived.%Derived.F.decl.loc9_44.1 for imports.%Base.F.decl, @Base.F(constants.%ptr.e8f8f9.2)] {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc9_44.1: @Derived.F.loc9_44.2.%Derived.F.type (%Derived.F.type.a03fba.1) = specific_constant @Derived.%Derived.F.decl.loc9_44.1, @Derived(constants.%U.67d) [symbolic = %Derived.F (constants.%Derived.F.bf3c38.1)]
// CHECK:STDOUT:     %F.ref: @Derived.F.loc9_44.2.%Derived.F.type (%Derived.F.type.a03fba.1) = name_ref F, %.loc9_44.1 [symbolic = %Derived.F (constants.%Derived.F.bf3c38.1)]
// CHECK:STDOUT:     %.loc9_44.2: ref @Derived.F.loc9_44.2.%Base (%Base.c50) = value_as_ref %self.param
// CHECK:STDOUT:     %.loc9_44.3: ref @Derived.F.loc9_44.2.%Derived (%Derived) = enclosing_class_access %.loc9_44.2, element0
// CHECK:STDOUT:     %.loc9_44.4: @Derived.F.loc9_44.2.%Derived (%Derived) = acquire_value %.loc9_44.3
// CHECK:STDOUT:     %Derived.F.bound: <bound method> = bound_method %.loc9_44.4, %F.ref
// CHECK:STDOUT:     %Derived.F.specific_fn.loc9_44.1: <specific function> = specific_function %F.ref, @Derived.F.loc9_44.1(constants.%U.67d) [symbolic = %Derived.F.specific_fn.loc9_44.2 (constants.%Derived.F.specific_fn.2453ea.2)]
// CHECK:STDOUT:     %bound_method: <bound method> = bound_method %.loc9_44.4, %Derived.F.specific_fn.loc9_44.1
// CHECK:STDOUT:     %Derived.F.call: init %empty_tuple.type = call %bound_method(%.loc9_44.4, %t.param)
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Derived(constants.%U.67d) {
// CHECK:STDOUT:   %U.patt.loc7_16.2 => constants.%U.patt.a4c
// CHECK:STDOUT:   %U.loc7_16.1 => constants.%U.67d
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %ptr.loc8_22.2 => constants.%ptr.e8f8f9.2
// CHECK:STDOUT:   %Base.loc8_23.2 => constants.%Base.c50
// CHECK:STDOUT:   %require_complete => constants.%require_complete.d39
// CHECK:STDOUT:   %Derived => constants.%Derived
// CHECK:STDOUT:   %Derived.elem => constants.%Derived.elem
// CHECK:STDOUT:   %Derived.F.type.loc9_44.1 => constants.%Derived.F.type.a03fba.1
// CHECK:STDOUT:   %Derived.F.loc9_44.1 => constants.%Derived.F.bf3c38.1
// CHECK:STDOUT:   %Base.F.type => constants.%Base.F.type.ce1
// CHECK:STDOUT:   %Base.F => constants.%Base.F.16f
// CHECK:STDOUT:   %Base.F.specific_fn.loc10_1.2 => constants.%Base.F.specific_fn.416
// CHECK:STDOUT:   %Derived.F.type.loc9_44.2 => constants.%Derived.F.type.a03fba.2
// CHECK:STDOUT:   %Derived.F.loc9_44.2 => constants.%Derived.F.bf3c38.2
// CHECK:STDOUT:   %Derived.F.specific_fn.loc10_1.2 => constants.%Derived.F.specific_fn.2453ea.1
// CHECK:STDOUT:   %Base.G.type => constants.%Base.G.type.479
// CHECK:STDOUT:   %Base.G => constants.%Base.G.599
// CHECK:STDOUT:   %Base.G.specific_fn.loc10_1.2 => constants.%Base.G.specific_fn.38c
// CHECK:STDOUT:   %struct_type.base => constants.%struct_type.base.d4c
// CHECK:STDOUT:   %complete_type.loc10_1.2 => constants.%complete_type.248
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Derived.F.loc9_44.1(constants.%U.67d) {
// CHECK:STDOUT:   %U => constants.%U.67d
// CHECK:STDOUT:   %Derived => constants.%Derived
// CHECK:STDOUT:   %pattern_type.loc9_24 => constants.%pattern_type.8e7
// CHECK:STDOUT:   %self.param_patt.loc9_24.2 => constants.%self.param_patt.17f
// CHECK:STDOUT:   %self.patt.loc9_24.2 => constants.%self.patt.126
// CHECK:STDOUT:   %ptr.loc9_41.1 => constants.%ptr.e8f8f9.2
// CHECK:STDOUT:   %pattern_type.loc9_38 => constants.%pattern_type.4f4b84.2
// CHECK:STDOUT:   %t.param_patt.loc9_38.2 => constants.%t.param_patt.47b2c8.2
// CHECK:STDOUT:   %t.patt.loc9_38.2 => constants.%t.patt.4bb685.2
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc9_24 => constants.%require_complete.f2a
// CHECK:STDOUT:   %require_complete.loc9_38 => constants.%require_complete.ef162c.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Derived.F.loc9_44.2(constants.%U.67d) {
// CHECK:STDOUT:   %U => constants.%U.67d
// CHECK:STDOUT:   %ptr => constants.%ptr.e8f8f9.2
// CHECK:STDOUT:   %Base => constants.%Base.c50
// CHECK:STDOUT:   %pattern_type.1 => constants.%pattern_type.b8f
// CHECK:STDOUT:   %self.param_patt => constants.%self.param_patt.03e
// CHECK:STDOUT:   %self.patt.2 => constants.%self.patt.418
// CHECK:STDOUT:   %pattern_type.2 => constants.%pattern_type.4f4b84.2
// CHECK:STDOUT:   %t.param_patt => constants.%t.param_patt.47b2c8.2
// CHECK:STDOUT:   %t.patt.2 => constants.%t.patt.4bb685.2
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.1 => constants.%require_complete.d39
// CHECK:STDOUT:   %require_complete.2 => constants.%require_complete.ef162c.2
// CHECK:STDOUT:   %Derived.F.type => constants.%Derived.F.type.a03fba.1
// CHECK:STDOUT:   %Derived.F => constants.%Derived.F.bf3c38.1
// CHECK:STDOUT:   %Derived => constants.%Derived
// CHECK:STDOUT:   %Derived.F.specific_fn.loc9_44.2 => constants.%Derived.F.specific_fn.2453ea.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
