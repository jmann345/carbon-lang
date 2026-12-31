// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/method/virtual_aggregate_params.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/method/virtual_aggregate_params.carbon

// --- override.carbon

library "[[@TEST_NAME]]";

// Not copyable.
class Object { var n: i32; }

base class Base {
  virtual fn F(self, {.a = a: i32, .b = (var b: Object, c: i32)},
               var (d: Object, e: i32));
  virtual fn Converted(self, {.a = a: i32});
}

// The thunk forwards the storage of each `var` parameter, without a copy.
//@dump-sem-ir-begin
class Derived {
  extend base: Base;
  override fn F(unused self,
                {.a = unused a: i32, .b = (var unused b: Object,
                                           unused c: i32)},
                var (unused d: Object, unused e: i32)) {}
}
//@dump-sem-ir-end

class Converts {
  extend base: Base;
  override fn Converted(unused self, {.a = unused a: i64}) {}
}

// --- fail_mismatch.carbon

library "[[@TEST_NAME]]";

base class Base {
  // CHECK:STDERR:        ╭─┤ fail_mismatch.carbon:[[@LINE+15]]:22
  // CHECK:STDERR: ->     │   virtual fn F(self, {.a = a: i32});
  // CHECK:STDERR:        ·   ─────────────────┬─┳━━━━━━━━━━━━──
  // CHECK:STDERR:        ·                    │ ┗━━┫ error: struct `{.b: i32}` has no field named `a`
  // CHECK:STDERR:        ·                    │    ┃        [StructInitUnexpectedFieldInLiteral]
  // CHECK:STDERR:        ·                    ╰──────┤ while building thunk to match the signature of this
  // CHECK:STDERR:        ·                           │ function
  // CHECK:STDERR:        ·                           │ [ThunkSignature]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   override fn F(unused self, {.b = unused a: i32}) {}
  // CHECK:STDERR:        ·                              ──────────┬─────────
  // CHECK:STDERR:        ·                                        ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                           │ [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn F(self, {.a = a: i32});
}

class Derived {
  extend base: Base;
  override fn F(unused self, {.b = unused a: i32}) {}
}

// CHECK:STDOUT: --- override.carbon = $override
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Object: type = class_type @Object [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %a.param_patt.076: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.96f: %pattern_type.d94 = wrapper_binding_pattern a, %a.param_patt.076 [concrete]
// CHECK:STDOUT:   %pattern_type.bf5: type = pattern_type %Object [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.bf5 = ref_binding_pattern b [concrete]
// CHECK:STDOUT:   %b.param_patt: %pattern_type.bf5 = var_param_pattern %b.patt [concrete]
// CHECK:STDOUT:   %c.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.d94 = wrapper_binding_pattern c, %c.param_patt [concrete]
// CHECK:STDOUT:   %tuple.type.d5c: type = tuple_type (%Object, %i32) [concrete]
// CHECK:STDOUT:   %pattern_type.951: type = pattern_type %tuple.type.d5c [concrete]
// CHECK:STDOUT:   %.f1f: %pattern_type.951 = tuple_pattern (%b.param_patt, %c.patt) [concrete]
// CHECK:STDOUT:   %struct_type.a.b: type = struct_type {.a: %i32, .b: %tuple.type.d5c} [concrete]
// CHECK:STDOUT:   %pattern_type.10a: type = pattern_type %struct_type.a.b [concrete]
// CHECK:STDOUT:   %.a5a: %pattern_type.10a = struct_pattern (%a.patt.96f, %.f1f), false [concrete]
// CHECK:STDOUT:   %d.patt: %pattern_type.bf5 = ref_binding_pattern d [concrete]
// CHECK:STDOUT:   %e.patt: %pattern_type.d94 = ref_binding_pattern e [concrete]
// CHECK:STDOUT:   %.af2: %pattern_type.951 = tuple_pattern (%d.patt, %e.patt) [concrete]
// CHECK:STDOUT:   %.param_patt: %pattern_type.951 = var_param_pattern %.af2 [concrete]
// CHECK:STDOUT:   %Base.F.type: type = fn_type @Base.F [concrete]
// CHECK:STDOUT:   %Base.F: %Base.F.type = struct_value () [concrete]
// CHECK:STDOUT:   %Base.Converted.type: type = fn_type @Base.Converted [concrete]
// CHECK:STDOUT:   %Base.Converted: %Base.Converted.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %Derived.elem: type = unbound_element_type %Derived, %Base [concrete]
// CHECK:STDOUT:   %pattern_type.746: type = pattern_type %Derived [concrete]
// CHECK:STDOUT:   %self.param_patt.138: %pattern_type.746 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.ba9: %pattern_type.746 = wrapper_binding_pattern self, %self.param_patt.138 [concrete]
// CHECK:STDOUT:   %Derived.F.type.6a9531.1: type = fn_type @Derived.F.loc20_56.1 [concrete]
// CHECK:STDOUT:   %Derived.F.8ee639.1: %Derived.F.type.6a9531.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Derived.F.type.6a9531.2: type = fn_type @Derived.F.loc20_56.2 [concrete]
// CHECK:STDOUT:   %Derived.F.8ee639.2: %Derived.F.type.6a9531.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Derived.vtable_decl: ref %ptr.454 = vtable_decl @Derived.vtable [concrete]
// CHECK:STDOUT:   %struct_type.base.cae: type = struct_type {.base: %Base} [concrete]
// CHECK:STDOUT:   %complete_type.c02: <witness> = complete_type_witness %struct_type.base.cae [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Derived.decl: type = class_decl @Derived [concrete = constants.%Derived] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Derived {
// CHECK:STDOUT:   %Base.ref: type = name_ref Base, file.%Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:   %.loc16: %Derived.elem = base_decl %Base.ref, element0 [concrete]
// CHECK:STDOUT:   %Derived.F.decl.loc20_56.1: %Derived.F.type.6a9531.1 = fn_decl @Derived.F.loc20_56.1 [concrete = constants.%Derived.F.8ee639.1] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.746 = value_param_pattern [concrete = constants.%self.param_patt.138]
// CHECK:STDOUT:     %self.patt: %pattern_type.746 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.ba9]
// CHECK:STDOUT:     %a.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%a.param_patt.076]
// CHECK:STDOUT:     %a.patt: %pattern_type.d94 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.96f]
// CHECK:STDOUT:     %b.patt: %pattern_type.bf5 = ref_binding_pattern b [concrete = constants.%b.patt]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.bf5 = var_param_pattern %b.patt [concrete = constants.%b.param_patt]
// CHECK:STDOUT:     %c.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%c.param_patt]
// CHECK:STDOUT:     %c.patt: %pattern_type.d94 = wrapper_binding_pattern c, %c.param_patt [concrete = constants.%c.patt]
// CHECK:STDOUT:     %.loc19_57: %pattern_type.951 = tuple_pattern (%b.param_patt, %c.patt) [concrete = constants.%.f1f]
// CHECK:STDOUT:     %.loc19_58: %pattern_type.10a = struct_pattern (%a.patt, %.loc19_57), false [concrete = constants.%.a5a]
// CHECK:STDOUT:     %d.patt: %pattern_type.bf5 = ref_binding_pattern d [concrete = constants.%d.patt]
// CHECK:STDOUT:     %e.patt: %pattern_type.d94 = ref_binding_pattern e [concrete = constants.%e.patt]
// CHECK:STDOUT:     %.loc20: %pattern_type.951 = tuple_pattern (%d.patt, %e.patt) [concrete = constants.%.af2]
// CHECK:STDOUT:     %.param_patt: %pattern_type.951 = var_param_pattern %.loc20 [concrete = constants.%.param_patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: %Derived = value_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, constants.%Derived [concrete = constants.%Derived]
// CHECK:STDOUT:     %self: %Derived = wrapper_binding self, %self.param
// CHECK:STDOUT:     %a.param: %i32 = value_param call_param1
// CHECK:STDOUT:     %i32.loc18: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %a: %i32 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: ref %Object = ref_param call_param2
// CHECK:STDOUT:     %Object.ref.loc18: type = name_ref Object, file.%Object.decl [concrete = constants.%Object]
// CHECK:STDOUT:     %b: ref %Object = wrapper_binding b, %b.param
// CHECK:STDOUT:     %c.param: %i32 = value_param call_param3
// CHECK:STDOUT:     %i32.loc19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %c: %i32 = wrapper_binding c, %c.param
// CHECK:STDOUT:     %.param: ref %tuple.type.d5c = ref_param call_param4
// CHECK:STDOUT:     %tuple.elem0: ref %Object = tuple_access %.param, element0
// CHECK:STDOUT:     %tuple.elem1: ref %i32 = tuple_access %.param, element1
// CHECK:STDOUT:     %Object.ref.loc20: type = name_ref Object, file.%Object.decl [concrete = constants.%Object]
// CHECK:STDOUT:     %d: ref %Object = wrapper_binding d, %tuple.elem0
// CHECK:STDOUT:     %i32.loc20: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %e: ref %i32 = wrapper_binding e, %tuple.elem1
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Derived.F.decl.loc20_56.2: %Derived.F.type.6a9531.2 = fn_decl @Derived.F.loc20_56.2 [concrete = constants.%Derived.F.8ee639.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %vtable_decl: ref %ptr.454 = vtable_decl @Derived.vtable [concrete = constants.%Derived.vtable_decl]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.base.cae [concrete = constants.%complete_type.c02]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:   vtable_decl = %vtable_decl
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Derived
// CHECK:STDOUT:   .Base = <poisoned>
// CHECK:STDOUT:   .base = %.loc16
// CHECK:STDOUT:   .Object = <poisoned>
// CHECK:STDOUT:   .F [hidden] = %Derived.F.decl.loc20_56.1
// CHECK:STDOUT:   extend %Base.ref
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Base.vtable {
// CHECK:STDOUT:   invalid
// CHECK:STDOUT:   @Base.%Base.F.decl
// CHECK:STDOUT:   invalid
// CHECK:STDOUT:   @Base.%Base.Converted.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Derived.vtable {
// CHECK:STDOUT:   invalid
// CHECK:STDOUT:   @Derived.%Derived.F.decl.loc20_56.2
// CHECK:STDOUT:   invalid
// CHECK:STDOUT:   constants.%Base.Converted
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Converts.vtable {
// CHECK:STDOUT:   invalid
// CHECK:STDOUT:   constants.%Base.F
// CHECK:STDOUT:   invalid
// CHECK:STDOUT:   @Converts.%Converts.Converted.decl.loc26_60.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: override fn @Derived.F.loc20_56.1(%self.param: %Derived, %a.param: %i32, %b.param: ref %Object, %c.param: %i32, %.param: ref %tuple.type.d5c) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: override fn @Derived.F.loc20_56.2(%self.param: %Base, %a.param: %i32, %b.param: ref %Object, %c.param: %i32, %.param: ref %tuple.type.d5c) [thunk @Derived.%Derived.F.decl.loc20_56.1 for @Base.%Base.F.decl] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %Derived.F.type.6a9531.1 = name_ref F, @Derived.%Derived.F.decl.loc20_56.1 [concrete = constants.%Derived.F.8ee639.1]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc20_56.1: ref %Base = value_as_ref %self.param
// CHECK:STDOUT:   %.loc20_56.2: ref %Derived = enclosing_class_access %.loc20_56.1, element0
// CHECK:STDOUT:   %.loc20_56.3: %Derived = acquire_value %.loc20_56.2
// CHECK:STDOUT:   %Derived.F.bound: <bound method> = bound_method %.loc20_56.3, %F.ref
// CHECK:STDOUT:   %Derived.F.call: init %empty_tuple.type = call %Derived.F.bound(%.loc20_56.3, %a.param, %b.param, %c.param, %.param)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
