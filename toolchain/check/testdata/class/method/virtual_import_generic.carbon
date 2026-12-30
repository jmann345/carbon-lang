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
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Base.G.type.7c2: type = fn_type @Base.G, @Base(%T.d9f) [symbolic]
// CHECK:STDOUT:   %Base.G.43c: %Base.G.type.7c2 = struct_value () [symbolic]
// CHECK:STDOUT:   %Base.G.specific_fn.efd: <specific function> = specific_function %Base.G.43c, @Base.G(%T.d9f) [symbolic]
// CHECK:STDOUT:   %Base.F.type.ff8: type = fn_type @Base.F, @Base(%T.d9f) [symbolic]
// CHECK:STDOUT:   %Base.F.536: %Base.F.type.ff8 = struct_value () [symbolic]
// CHECK:STDOUT:   %Base.F.specific_fn.0d5: <specific function> = specific_function %Base.F.536, @Base.F(%T.d9f) [symbolic]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %Base.ec9: type = class_type @Base, @Base(%empty_struct_type) [concrete]
// CHECK:STDOUT:   %Base.G.type.5bc: type = fn_type @Base.G, @Base(%empty_struct_type) [concrete]
// CHECK:STDOUT:   %Base.G.391: %Base.G.type.5bc = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.a96: type = pattern_type %empty_struct_type [concrete]
// CHECK:STDOUT:   %t.param_patt.640: %pattern_type.a96 = value_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.209: %pattern_type.a96 = wrapper_binding_pattern t, %t.param_patt.640 [concrete]
// CHECK:STDOUT:   %Base.G.specific_fn.31c: <specific function> = specific_function %Base.G.391, @Base.G(%empty_struct_type) [concrete]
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
// CHECK:STDOUT:   %Base.F.decl: @Base.%Base.F.type (%Base.F.type.ff8) = fn_decl @Base.F [symbolic = @Base.%Base.F (constants.%Base.F.536)] {} {}
// CHECK:STDOUT:   %Main.import_ref.7f2: <specific function> = import_ref Main//base, loc7_1, loaded [symbolic = @Base.%Base.F.specific_fn (constants.%Base.F.specific_fn.0d5)]
// CHECK:STDOUT:   %Main.import_ref.61d: <specific function> = import_ref Main//base, loc7_1, loaded [symbolic = @Base.%Base.G.specific_fn (constants.%Base.G.specific_fn.efd)]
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
// CHECK:STDOUT:   imports.%Main.import_ref.7f2
// CHECK:STDOUT:   imports.%Main.import_ref.61d
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Derived.vtable {
// CHECK:STDOUT:   @Derived.%Derived.F.decl.loc11_44.2
// CHECK:STDOUT:   constants.%Base.G.specific_fn.31c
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
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- override_in_generic.carbon = $override_in_generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %U.patt.f66: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U.d9f: type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %Derived.type: type = parameterized_class_name_type @Derived [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Derived.generic: %Derived.type = struct_value () [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived, @Derived(%U.d9f) [symbolic]
// CHECK:STDOUT:   %Base.type: type = parameterized_class_name_type @Base [concrete]
// CHECK:STDOUT:   %Base.generic: %Base.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Base.G.type.7c2: type = fn_type @Base.G, @Base(%T.d9f) [symbolic]
// CHECK:STDOUT:   %Base.G.43c: %Base.G.type.7c2 = struct_value () [symbolic]
// CHECK:STDOUT:   %Base.G.specific_fn.efd: <specific function> = specific_function %Base.G.43c, @Base.G(%T.d9f) [symbolic]
// CHECK:STDOUT:   %Base.F.type.ff8: type = fn_type @Base.F, @Base(%T.d9f) [symbolic]
// CHECK:STDOUT:   %Base.F.536: %Base.F.type.ff8 = struct_value () [symbolic]
// CHECK:STDOUT:   %Base.F.specific_fn.0d5: <specific function> = specific_function %Base.F.536, @Base.F(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.4f0b5c.2: type = ptr_type %U.d9f [symbolic]
// CHECK:STDOUT:   %Base.c5f: type = class_type @Base, @Base(%ptr.4f0b5c.2) [symbolic]
// CHECK:STDOUT:   %Base.F.type.cbc: type = fn_type @Base.F, @Base(%ptr.4f0b5c.2) [symbolic]
// CHECK:STDOUT:   %Base.F.bec: %Base.F.type.cbc = struct_value () [symbolic]
// CHECK:STDOUT:   %Base.G.type.00c: type = fn_type @Base.G, @Base(%ptr.4f0b5c.2) [symbolic]
// CHECK:STDOUT:   %Base.G.ed4: %Base.G.type.00c = struct_value () [symbolic]
// CHECK:STDOUT:   %pattern_type.40c: type = pattern_type %Base.c5f [symbolic]
// CHECK:STDOUT:   %self.param_patt.cc6: %pattern_type.40c = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.122: %pattern_type.40c = wrapper_binding_pattern self, %self.param_patt.cc6 [symbolic]
// CHECK:STDOUT:   %pattern_type.a603a0.2: type = pattern_type %ptr.4f0b5c.2 [symbolic]
// CHECK:STDOUT:   %t.param_patt.dac500.2: %pattern_type.a603a0.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt.346a6b.2: %pattern_type.a603a0.2 = wrapper_binding_pattern t, %t.param_patt.dac500.2 [symbolic]
// CHECK:STDOUT:   %Base.F.specific_fn.3f0: <specific function> = specific_function %Base.F.bec, @Base.F(%ptr.4f0b5c.2) [symbolic]
// CHECK:STDOUT:   %Base.G.specific_fn.1f4: <specific function> = specific_function %Base.G.ed4, @Base.G(%ptr.4f0b5c.2) [symbolic]
// CHECK:STDOUT:   %require_complete.2b8: <witness> = require_complete_type %Base.c5f [symbolic]
// CHECK:STDOUT:   %Derived.elem: type = unbound_element_type %Derived, %Base.c5f [symbolic]
// CHECK:STDOUT:   %pattern_type.848: type = pattern_type %Derived [symbolic]
// CHECK:STDOUT:   %self.param_patt.d2f: %pattern_type.848 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.df9: %pattern_type.848 = wrapper_binding_pattern self, %self.param_patt.d2f [symbolic]
// CHECK:STDOUT:   %Derived.F.type.aba64c.1: type = fn_type @Derived.F.loc9_44.1, @Derived(%U.d9f) [symbolic]
// CHECK:STDOUT:   %Derived.F.36f414.1: %Derived.F.type.aba64c.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Derived.F.type.aba64c.2: type = fn_type @Derived.F.loc9_44.2, @Derived(%U.d9f) [symbolic]
// CHECK:STDOUT:   %Derived.F.36f414.2: %Derived.F.type.aba64c.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %Derived.F.specific_fn.398f79.1: <specific function> = specific_function %Derived.F.36f414.2, @Derived.F.loc9_44.2(%U.d9f) [symbolic]
// CHECK:STDOUT:   %Derived.vtable_decl: ref %ptr.454 = vtable_decl @Derived.vtable [concrete]
// CHECK:STDOUT:   %struct_type.base.5c0: type = struct_type {.base: %Base.c5f} [symbolic]
// CHECK:STDOUT:   %complete_type.6f0: <witness> = complete_type_witness %struct_type.base.5c0 [symbolic]
// CHECK:STDOUT:   %require_complete.15a: <witness> = require_complete_type %Derived [symbolic]
// CHECK:STDOUT:   %require_complete.482d3f.2: <witness> = require_complete_type %ptr.4f0b5c.2 [symbolic]
// CHECK:STDOUT:   %Derived.F.specific_fn.398f79.2: <specific function> = specific_function %Derived.F.36f414.1, @Derived.F.loc9_44.1(%U.d9f) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Base: %Base.type = import_ref Main//base, Base, loaded [concrete = constants.%Base.generic]
// CHECK:STDOUT:   %Base.F.decl: @Base.%Base.F.type (%Base.F.type.ff8) = fn_decl @Base.F [symbolic = @Base.%Base.F (constants.%Base.F.536)] {} {}
// CHECK:STDOUT:   %Main.import_ref.7f2: <specific function> = import_ref Main//base, loc7_1, loaded [symbolic = @Base.%Base.F.specific_fn (constants.%Base.F.specific_fn.0d5)]
// CHECK:STDOUT:   %Main.import_ref.61d: <specific function> = import_ref Main//base, loc7_1, loaded [symbolic = @Base.%Base.G.specific_fn (constants.%Base.G.specific_fn.efd)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Derived.decl: %Derived.type = class_decl @Derived [concrete = constants.%Derived.generic] {
// CHECK:STDOUT:     %U.patt.loc7_16.1: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc7_16.2 (constants.%U.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc7_18.1: type = splice_block %.loc7_18.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc7_18.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc7_16.2: type = symbolic_binding U, 0 [symbolic = %U.loc7_16.1 (constants.%U.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @Derived(%U.loc7_16.2: type) {
// CHECK:STDOUT:   %U.patt.loc7_16.2: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc7_16.2 (constants.%U.patt.f66)]
// CHECK:STDOUT:   %U.loc7_16.1: type = symbolic_binding U, 0 [symbolic = %U.loc7_16.1 (constants.%U.d9f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %ptr.loc8_22.2: type = ptr_type %U.loc7_16.1 [symbolic = %ptr.loc8_22.2 (constants.%ptr.4f0b5c.2)]
// CHECK:STDOUT:   %Base.loc8_23.2: type = class_type @Base, @Base(%ptr.loc8_22.2) [symbolic = %Base.loc8_23.2 (constants.%Base.c5f)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Base.loc8_23.2 [symbolic = %require_complete (constants.%require_complete.2b8)]
// CHECK:STDOUT:   %Derived: type = class_type @Derived, @Derived(%U.loc7_16.1) [symbolic = %Derived (constants.%Derived)]
// CHECK:STDOUT:   %Derived.elem: type = unbound_element_type %Derived, %Base.loc8_23.2 [symbolic = %Derived.elem (constants.%Derived.elem)]
// CHECK:STDOUT:   %Derived.F.type.loc9_44.1: type = fn_type @Derived.F.loc9_44.1, @Derived(%U.loc7_16.1) [symbolic = %Derived.F.type.loc9_44.1 (constants.%Derived.F.type.aba64c.1)]
// CHECK:STDOUT:   %Derived.F.loc9_44.1: @Derived.%Derived.F.type.loc9_44.1 (%Derived.F.type.aba64c.1) = struct_value () [symbolic = %Derived.F.loc9_44.1 (constants.%Derived.F.36f414.1)]
// CHECK:STDOUT:   %Base.F.type: type = fn_type @Base.F, @Base(%ptr.loc8_22.2) [symbolic = %Base.F.type (constants.%Base.F.type.cbc)]
// CHECK:STDOUT:   %Base.F: @Derived.%Base.F.type (%Base.F.type.cbc) = struct_value () [symbolic = %Base.F (constants.%Base.F.bec)]
// CHECK:STDOUT:   %Base.F.specific_fn.loc10_1.2: <specific function> = specific_function %Base.F, @Base.F(%ptr.loc8_22.2) [symbolic = %Base.F.specific_fn.loc10_1.2 (constants.%Base.F.specific_fn.3f0)]
// CHECK:STDOUT:   %Derived.F.type.loc9_44.2: type = fn_type @Derived.F.loc9_44.2, @Derived(%U.loc7_16.1) [symbolic = %Derived.F.type.loc9_44.2 (constants.%Derived.F.type.aba64c.2)]
// CHECK:STDOUT:   %Derived.F.loc9_44.2: @Derived.%Derived.F.type.loc9_44.2 (%Derived.F.type.aba64c.2) = struct_value () [symbolic = %Derived.F.loc9_44.2 (constants.%Derived.F.36f414.2)]
// CHECK:STDOUT:   %Derived.F.specific_fn.loc10_1.2: <specific function> = specific_function %Derived.F.loc9_44.2, @Derived.F.loc9_44.2(%U.loc7_16.1) [symbolic = %Derived.F.specific_fn.loc10_1.2 (constants.%Derived.F.specific_fn.398f79.1)]
// CHECK:STDOUT:   %Base.G.type: type = fn_type @Base.G, @Base(%ptr.loc8_22.2) [symbolic = %Base.G.type (constants.%Base.G.type.00c)]
// CHECK:STDOUT:   %Base.G: @Derived.%Base.G.type (%Base.G.type.00c) = struct_value () [symbolic = %Base.G (constants.%Base.G.ed4)]
// CHECK:STDOUT:   %Base.G.specific_fn.loc10_1.2: <specific function> = specific_function %Base.G, @Base.G(%ptr.loc8_22.2) [symbolic = %Base.G.specific_fn.loc10_1.2 (constants.%Base.G.specific_fn.1f4)]
// CHECK:STDOUT:   %struct_type.base: type = struct_type {.base: @Derived.%Base.loc8_23.2 (%Base.c5f)} [symbolic = %struct_type.base (constants.%struct_type.base.5c0)]
// CHECK:STDOUT:   %complete_type.loc10_1.2: <witness> = complete_type_witness %struct_type.base [symbolic = %complete_type.loc10_1.2 (constants.%complete_type.6f0)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %Base.ref: %Base.type = name_ref Base, imports.%Main.Base [concrete = constants.%Base.generic]
// CHECK:STDOUT:     %U.ref: type = name_ref U, %U.loc7_16.2 [symbolic = %U.loc7_16.1 (constants.%U.d9f)]
// CHECK:STDOUT:     %ptr.loc8_22.1: type = ptr_type %U.ref [symbolic = %ptr.loc8_22.2 (constants.%ptr.4f0b5c.2)]
// CHECK:STDOUT:     %Base.loc8_23.1: type = class_type @Base, @Base(constants.%ptr.4f0b5c.2) [symbolic = %Base.loc8_23.2 (constants.%Base.c5f)]
// CHECK:STDOUT:     %.loc8: @Derived.%Derived.elem (%Derived.elem) = base_decl %Base.loc8_23.1, element0 [concrete]
// CHECK:STDOUT:     %Derived.F.decl.loc9_44.1: @Derived.%Derived.F.type.loc9_44.1 (%Derived.F.type.aba64c.1) = fn_decl @Derived.F.loc9_44.1 [symbolic = @Derived.%Derived.F.loc9_44.1 (constants.%Derived.F.36f414.1)] {
// CHECK:STDOUT:       %self.param_patt.loc9_24.1: @Derived.F.loc9_44.1.%pattern_type.loc9_24 (%pattern_type.848) = value_param_pattern [symbolic = %self.param_patt.loc9_24.2 (constants.%self.param_patt.d2f)]
// CHECK:STDOUT:       %self.patt.loc9_24.1: @Derived.F.loc9_44.1.%pattern_type.loc9_24 (%pattern_type.848) = wrapper_binding_pattern self, %self.param_patt.loc9_24.1 [symbolic = %self.patt.loc9_24.2 (constants.%self.patt.df9)]
// CHECK:STDOUT:       %t.param_patt.loc9_38.1: @Derived.F.loc9_44.1.%pattern_type.loc9_38 (%pattern_type.a603a0.2) = value_param_pattern [symbolic = %t.param_patt.loc9_38.2 (constants.%t.param_patt.dac500.2)]
// CHECK:STDOUT:       %t.patt.loc9_38.1: @Derived.F.loc9_44.1.%pattern_type.loc9_38 (%pattern_type.a603a0.2) = wrapper_binding_pattern t, %t.param_patt.loc9_38.1 [symbolic = %t.patt.loc9_38.2 (constants.%t.patt.346a6b.2)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %self.param: @Derived.F.loc9_44.1.%Derived (%Derived) = value_param call_param0
// CHECK:STDOUT:       %.loc9_24.1: type = splice_block %Self.ref [symbolic = %Derived (constants.%Derived)] {
// CHECK:STDOUT:         %.loc9_24.2: type = specific_constant constants.%Derived, @Derived(constants.%U.d9f) [symbolic = %Derived (constants.%Derived)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc9_24.2 [symbolic = %Derived (constants.%Derived)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @Derived.F.loc9_44.1.%Derived (%Derived) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %t.param: @Derived.F.loc9_44.1.%ptr.loc9_41.1 (%ptr.4f0b5c.2) = value_param call_param1
// CHECK:STDOUT:       %.loc9_41: type = splice_block %ptr.loc9_41.2 [symbolic = %ptr.loc9_41.1 (constants.%ptr.4f0b5c.2)] {
// CHECK:STDOUT:         %.loc9_40: type = specific_constant @Derived.%U.loc7_16.2, @Derived(constants.%U.d9f) [symbolic = %U (constants.%U.d9f)]
// CHECK:STDOUT:         %U.ref: type = name_ref U, %.loc9_40 [symbolic = %U (constants.%U.d9f)]
// CHECK:STDOUT:         %ptr.loc9_41.2: type = ptr_type %U.ref [symbolic = %ptr.loc9_41.1 (constants.%ptr.4f0b5c.2)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %t: @Derived.F.loc9_44.1.%ptr.loc9_41.1 (%ptr.4f0b5c.2) = wrapper_binding t, %t.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Base.F.specific_fn.loc10_1.1: <specific function> = specific_function constants.%Base.F.bec, @Base.F(constants.%ptr.4f0b5c.2) [symbolic = %Base.F.specific_fn.loc10_1.2 (constants.%Base.F.specific_fn.3f0)]
// CHECK:STDOUT:     %Derived.F.decl.loc9_44.2: @Derived.%Derived.F.type.loc9_44.2 (%Derived.F.type.aba64c.2) = fn_decl @Derived.F.loc9_44.2 [symbolic = @Derived.%Derived.F.loc9_44.2 (constants.%Derived.F.36f414.2)] {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Derived.F.specific_fn.loc10_1.1: <specific function> = specific_function %Derived.F.decl.loc9_44.2, @Derived.F.loc9_44.2(constants.%U.d9f) [symbolic = %Derived.F.specific_fn.loc10_1.2 (constants.%Derived.F.specific_fn.398f79.1)]
// CHECK:STDOUT:     %Base.G.specific_fn.loc10_1.1: <specific function> = specific_function constants.%Base.G.ed4, @Base.G(constants.%ptr.4f0b5c.2) [symbolic = %Base.G.specific_fn.loc10_1.2 (constants.%Base.G.specific_fn.1f4)]
// CHECK:STDOUT:     %vtable_decl: ref %ptr.454 = vtable_decl @Derived.vtable [concrete = constants.%Derived.vtable_decl]
// CHECK:STDOUT:     %complete_type.loc10_1.1: <witness> = complete_type_witness constants.%struct_type.base.5c0 [symbolic = %complete_type.loc10_1.2 (constants.%complete_type.6f0)]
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
// CHECK:STDOUT:   imports.%Main.import_ref.7f2
// CHECK:STDOUT:   imports.%Main.import_ref.61d
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Derived.vtable {
// CHECK:STDOUT:   @Derived.%Derived.F.specific_fn.loc10_1.1
// CHECK:STDOUT:   @Derived.%Base.G.specific_fn.loc10_1.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic override fn @Derived.F.loc9_44.1(@Derived.%U.loc7_16.2: type) {
// CHECK:STDOUT:   %U: type = symbolic_binding U, 0 [symbolic = %U (constants.%U.d9f)]
// CHECK:STDOUT:   %Derived: type = class_type @Derived, @Derived(%U) [symbolic = %Derived (constants.%Derived)]
// CHECK:STDOUT:   %pattern_type.loc9_24: type = pattern_type %Derived [symbolic = %pattern_type.loc9_24 (constants.%pattern_type.848)]
// CHECK:STDOUT:   %self.param_patt.loc9_24.2: @Derived.F.loc9_44.1.%pattern_type.loc9_24 (%pattern_type.848) = value_param_pattern [symbolic = %self.param_patt.loc9_24.2 (constants.%self.param_patt.d2f)]
// CHECK:STDOUT:   %self.patt.loc9_24.2: @Derived.F.loc9_44.1.%pattern_type.loc9_24 (%pattern_type.848) = wrapper_binding_pattern self, %self.param_patt.loc9_24.2 [symbolic = %self.patt.loc9_24.2 (constants.%self.patt.df9)]
// CHECK:STDOUT:   %ptr.loc9_41.1: type = ptr_type %U [symbolic = %ptr.loc9_41.1 (constants.%ptr.4f0b5c.2)]
// CHECK:STDOUT:   %pattern_type.loc9_38: type = pattern_type %ptr.loc9_41.1 [symbolic = %pattern_type.loc9_38 (constants.%pattern_type.a603a0.2)]
// CHECK:STDOUT:   %t.param_patt.loc9_38.2: @Derived.F.loc9_44.1.%pattern_type.loc9_38 (%pattern_type.a603a0.2) = value_param_pattern [symbolic = %t.param_patt.loc9_38.2 (constants.%t.param_patt.dac500.2)]
// CHECK:STDOUT:   %t.patt.loc9_38.2: @Derived.F.loc9_44.1.%pattern_type.loc9_38 (%pattern_type.a603a0.2) = wrapper_binding_pattern t, %t.param_patt.loc9_38.2 [symbolic = %t.patt.loc9_38.2 (constants.%t.patt.346a6b.2)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc9_24: <witness> = require_complete_type %Derived [symbolic = %require_complete.loc9_24 (constants.%require_complete.15a)]
// CHECK:STDOUT:   %require_complete.loc9_38: <witness> = require_complete_type %ptr.loc9_41.1 [symbolic = %require_complete.loc9_38 (constants.%require_complete.482d3f.2)]
// CHECK:STDOUT:
// CHECK:STDOUT:   override fn(%self.param: @Derived.F.loc9_44.1.%Derived (%Derived), %t.param: @Derived.F.loc9_44.1.%ptr.loc9_41.1 (%ptr.4f0b5c.2)) {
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
// CHECK:STDOUT:   %Derived.F.type: type = fn_type @Derived.F.loc9_44.1, @Derived(%U) [symbolic = %Derived.F.type (constants.%Derived.F.type.aba64c.1)]
// CHECK:STDOUT:   %Derived.F: @Derived.F.loc9_44.2.%Derived.F.type (%Derived.F.type.aba64c.1) = struct_value () [symbolic = %Derived.F (constants.%Derived.F.36f414.1)]
// CHECK:STDOUT:   %Derived: type = class_type @Derived, @Derived(%U) [symbolic = %Derived (constants.%Derived)]
// CHECK:STDOUT:   %Derived.F.specific_fn.loc9_44.2: <specific function> = specific_function %Derived.F, @Derived.F.loc9_44.1(%U) [symbolic = %Derived.F.specific_fn.loc9_44.2 (constants.%Derived.F.specific_fn.398f79.2)]
// CHECK:STDOUT:
// CHECK:STDOUT:   override fn(%self.param: @Derived.F.loc9_44.2.%Base (%Base.c5f), %t.param: @Derived.F.loc9_44.2.%ptr (%ptr.4f0b5c.2)) [thunk @Derived.%Derived.F.decl.loc9_44.1 for imports.%Base.F.decl, @Base.F(constants.%ptr.4f0b5c.2)] {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc9_44.1: @Derived.F.loc9_44.2.%Derived.F.type (%Derived.F.type.aba64c.1) = specific_constant @Derived.%Derived.F.decl.loc9_44.1, @Derived(constants.%U.d9f) [symbolic = %Derived.F (constants.%Derived.F.36f414.1)]
// CHECK:STDOUT:     %F.ref: @Derived.F.loc9_44.2.%Derived.F.type (%Derived.F.type.aba64c.1) = name_ref F, %.loc9_44.1 [symbolic = %Derived.F (constants.%Derived.F.36f414.1)]
// CHECK:STDOUT:     %.loc9_44.2: ref @Derived.F.loc9_44.2.%Base (%Base.c5f) = value_as_ref %self.param
// CHECK:STDOUT:     %.loc9_44.3: ref @Derived.F.loc9_44.2.%Derived (%Derived) = enclosing_class_access %.loc9_44.2, element0
// CHECK:STDOUT:     %.loc9_44.4: @Derived.F.loc9_44.2.%Derived (%Derived) = acquire_value %.loc9_44.3
// CHECK:STDOUT:     %Derived.F.bound: <bound method> = bound_method %.loc9_44.4, %F.ref
// CHECK:STDOUT:     %Derived.F.specific_fn.loc9_44.1: <specific function> = specific_function %F.ref, @Derived.F.loc9_44.1(constants.%U.d9f) [symbolic = %Derived.F.specific_fn.loc9_44.2 (constants.%Derived.F.specific_fn.398f79.2)]
// CHECK:STDOUT:     %bound_method: <bound method> = bound_method %.loc9_44.4, %Derived.F.specific_fn.loc9_44.1
// CHECK:STDOUT:     %Derived.F.call: init %empty_tuple.type = call %bound_method(%.loc9_44.4, %t.param)
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Derived(constants.%U.d9f) {
// CHECK:STDOUT:   %U.patt.loc7_16.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc7_16.1 => constants.%U.d9f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %ptr.loc8_22.2 => constants.%ptr.4f0b5c.2
// CHECK:STDOUT:   %Base.loc8_23.2 => constants.%Base.c5f
// CHECK:STDOUT:   %require_complete => constants.%require_complete.2b8
// CHECK:STDOUT:   %Derived => constants.%Derived
// CHECK:STDOUT:   %Derived.elem => constants.%Derived.elem
// CHECK:STDOUT:   %Derived.F.type.loc9_44.1 => constants.%Derived.F.type.aba64c.1
// CHECK:STDOUT:   %Derived.F.loc9_44.1 => constants.%Derived.F.36f414.1
// CHECK:STDOUT:   %Base.F.type => constants.%Base.F.type.cbc
// CHECK:STDOUT:   %Base.F => constants.%Base.F.bec
// CHECK:STDOUT:   %Base.F.specific_fn.loc10_1.2 => constants.%Base.F.specific_fn.3f0
// CHECK:STDOUT:   %Derived.F.type.loc9_44.2 => constants.%Derived.F.type.aba64c.2
// CHECK:STDOUT:   %Derived.F.loc9_44.2 => constants.%Derived.F.36f414.2
// CHECK:STDOUT:   %Derived.F.specific_fn.loc10_1.2 => constants.%Derived.F.specific_fn.398f79.1
// CHECK:STDOUT:   %Base.G.type => constants.%Base.G.type.00c
// CHECK:STDOUT:   %Base.G => constants.%Base.G.ed4
// CHECK:STDOUT:   %Base.G.specific_fn.loc10_1.2 => constants.%Base.G.specific_fn.1f4
// CHECK:STDOUT:   %struct_type.base => constants.%struct_type.base.5c0
// CHECK:STDOUT:   %complete_type.loc10_1.2 => constants.%complete_type.6f0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Derived.F.loc9_44.1(constants.%U.d9f) {
// CHECK:STDOUT:   %U => constants.%U.d9f
// CHECK:STDOUT:   %Derived => constants.%Derived
// CHECK:STDOUT:   %pattern_type.loc9_24 => constants.%pattern_type.848
// CHECK:STDOUT:   %self.param_patt.loc9_24.2 => constants.%self.param_patt.d2f
// CHECK:STDOUT:   %self.patt.loc9_24.2 => constants.%self.patt.df9
// CHECK:STDOUT:   %ptr.loc9_41.1 => constants.%ptr.4f0b5c.2
// CHECK:STDOUT:   %pattern_type.loc9_38 => constants.%pattern_type.a603a0.2
// CHECK:STDOUT:   %t.param_patt.loc9_38.2 => constants.%t.param_patt.dac500.2
// CHECK:STDOUT:   %t.patt.loc9_38.2 => constants.%t.patt.346a6b.2
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc9_24 => constants.%require_complete.15a
// CHECK:STDOUT:   %require_complete.loc9_38 => constants.%require_complete.482d3f.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Derived.F.loc9_44.2(constants.%U.d9f) {
// CHECK:STDOUT:   %U => constants.%U.d9f
// CHECK:STDOUT:   %ptr => constants.%ptr.4f0b5c.2
// CHECK:STDOUT:   %Base => constants.%Base.c5f
// CHECK:STDOUT:   %pattern_type.1 => constants.%pattern_type.40c
// CHECK:STDOUT:   %self.param_patt => constants.%self.param_patt.cc6
// CHECK:STDOUT:   %self.patt.2 => constants.%self.patt.122
// CHECK:STDOUT:   %pattern_type.2 => constants.%pattern_type.a603a0.2
// CHECK:STDOUT:   %t.param_patt => constants.%t.param_patt.dac500.2
// CHECK:STDOUT:   %t.patt.2 => constants.%t.patt.346a6b.2
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.1 => constants.%require_complete.2b8
// CHECK:STDOUT:   %require_complete.2 => constants.%require_complete.482d3f.2
// CHECK:STDOUT:   %Derived.F.type => constants.%Derived.F.type.aba64c.1
// CHECK:STDOUT:   %Derived.F => constants.%Derived.F.36f414.1
// CHECK:STDOUT:   %Derived => constants.%Derived
// CHECK:STDOUT:   %Derived.F.specific_fn.loc9_44.2 => constants.%Derived.F.specific_fn.398f79.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
