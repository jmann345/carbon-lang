// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/parts/form.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/method/virtual_var_argument.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/method/virtual_var_argument.carbon

// --- base.carbon

library "[[@TEST_NAME]]";

class Token { var n: i32; }

base class Base(T: type) {
  virtual fn Take(unused self, var unused x: T) {}
}

// --- override.carbon

library "[[@TEST_NAME]]";

import library "base";

// The thunk must forward the original parameter to the override.
//@dump-sem-ir-begin
class Derived {
  extend base: Base(Token);
  override fn Take(unused self, var unused arg: Token) {}
}
//@dump-sem-ir-end

// --- symbolic_form.carbon

library "[[@TEST_NAME]]";

import Core library "prelude/parts/form";

base class Base {
  virtual fn Take(unused self, var unused x: i32) {}
}

// The override's parameter pattern is still symbolic while building the
// thunk. Leave it to the usual deferred pattern match.
class Derived(Fm: Core.Form) {
  extend base: Base;
  override fn Take(unused self, unused x:? Fm) {}
}

// --- fail_call_with_lvalue.carbon

library "[[@TEST_NAME]]";

import library "base";
import library "override";

// The caller still has to initialize the parameter. Token cannot be copied.
fn Call(d: Derived*, ref x: Token) {
  // CHECK:STDERR:        ╭─┤ fail_call_with_lvalue.carbon:[[@LINE+13]]:11
  // CHECK:STDERR: ->     │   d->Take(x);
  // CHECK:STDERR:        ·           ┳
  // CHECK:STDERR:        ·           ┗━━┫ error: cannot copy value of type `Token` [CopyOfUncopyableType]
  // CHECK:STDERR:        ·           ╰────┤ argument passed here [InCallArgForVarParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ base.carbon
  // CHECK:STDERR:        │   virtual fn Take(unused self, var unused x: T) {}
  // CHECK:STDERR:        ·                                ───────┬───────
  // CHECK:STDERR:        ·                                       ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                          │ [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  d->Take(x);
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
// CHECK:STDOUT:   %Base.Take.type.796: type = fn_type @Base.Take, @Base(%T.d9f) [symbolic]
// CHECK:STDOUT:   %Base.Take.747: %Base.Take.type.796 = struct_value () [symbolic]
// CHECK:STDOUT:   %Base.Take.specific_fn.719: <specific function> = specific_function %Base.Take.747, @Base.Take(%T.d9f) [symbolic]
// CHECK:STDOUT:   %Token: type = class_type @Token [concrete]
// CHECK:STDOUT:   %Base.13b: type = class_type @Base, @Base(%Token) [concrete]
// CHECK:STDOUT:   %pattern_type.240: type = pattern_type %Token [concrete]
// CHECK:STDOUT:   %Derived.elem: type = unbound_element_type %Derived, %Base.13b [concrete]
// CHECK:STDOUT:   %pattern_type.746: type = pattern_type %Derived [concrete]
// CHECK:STDOUT:   %self.param_patt.138: %pattern_type.746 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.ba9: %pattern_type.746 = wrapper_binding_pattern self, %self.param_patt.138 [concrete]
// CHECK:STDOUT:   %arg.patt: %pattern_type.240 = ref_binding_pattern arg [concrete]
// CHECK:STDOUT:   %arg.param_patt: %pattern_type.240 = var_param_pattern %arg.patt [concrete]
// CHECK:STDOUT:   %Derived.Take.type.6eb3d2.1: type = fn_type @Derived.Take.loc10_56.1 [concrete]
// CHECK:STDOUT:   %Derived.Take.2a8607.1: %Derived.Take.type.6eb3d2.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Derived.Take.type.6eb3d2.2: type = fn_type @Derived.Take.loc10_56.2 [concrete]
// CHECK:STDOUT:   %Derived.Take.2a8607.2: %Derived.Take.type.6eb3d2.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Derived.vtable_decl: ref %ptr.454 = vtable_decl @Derived.vtable [concrete]
// CHECK:STDOUT:   %struct_type.base.9ad: type = struct_type {.base: %Base.13b} [concrete]
// CHECK:STDOUT:   %complete_type.9cb: <witness> = complete_type_witness %struct_type.base.9ad [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Token: type = import_ref Main//base, Token, loaded [concrete = constants.%Token]
// CHECK:STDOUT:   %Main.Base: %Base.type = import_ref Main//base, Base, loaded [concrete = constants.%Base.generic]
// CHECK:STDOUT:   %Base.Take.decl: @Base.%Base.Take.type (%Base.Take.type.796) = fn_decl @Base.Take [symbolic = @Base.%Base.Take (constants.%Base.Take.747)] {} {}
// CHECK:STDOUT:   %Main.import_ref.192: <specific function> = import_ref Main//base, loc8_1, loaded [symbolic = @Base.%Base.Take.specific_fn (constants.%Base.Take.specific_fn.719)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Derived.decl: type = class_decl @Derived [concrete = constants.%Derived] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Derived {
// CHECK:STDOUT:   %Base.ref: %Base.type = name_ref Base, imports.%Main.Base [concrete = constants.%Base.generic]
// CHECK:STDOUT:   %Token.ref: type = name_ref Token, imports.%Main.Token [concrete = constants.%Token]
// CHECK:STDOUT:   %Base: type = class_type @Base, @Base(constants.%Token) [concrete = constants.%Base.13b]
// CHECK:STDOUT:   %.loc9: %Derived.elem = base_decl %Base, element0 [concrete]
// CHECK:STDOUT:   %Derived.Take.decl.loc10_56.1: %Derived.Take.type.6eb3d2.1 = fn_decl @Derived.Take.loc10_56.1 [concrete = constants.%Derived.Take.2a8607.1] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.746 = value_param_pattern [concrete = constants.%self.param_patt.138]
// CHECK:STDOUT:     %self.patt: %pattern_type.746 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.ba9]
// CHECK:STDOUT:     %arg.patt: %pattern_type.240 = ref_binding_pattern arg [concrete = constants.%arg.patt]
// CHECK:STDOUT:     %arg.param_patt: %pattern_type.240 = var_param_pattern %arg.patt [concrete = constants.%arg.param_patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: %Derived = value_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, constants.%Derived [concrete = constants.%Derived]
// CHECK:STDOUT:     %self: %Derived = wrapper_binding self, %self.param
// CHECK:STDOUT:     %arg.param: ref %Token = ref_param call_param1
// CHECK:STDOUT:     %Token.ref: type = name_ref Token, imports.%Main.Token [concrete = constants.%Token]
// CHECK:STDOUT:     %arg: ref %Token = wrapper_binding arg, %arg.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Derived.Take.decl.loc10_56.2: %Derived.Take.type.6eb3d2.2 = fn_decl @Derived.Take.loc10_56.2 [concrete = constants.%Derived.Take.2a8607.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %vtable_decl: ref %ptr.454 = vtable_decl @Derived.vtable [concrete = constants.%Derived.vtable_decl]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.base.9ad [concrete = constants.%complete_type.9cb]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:   vtable_decl = %vtable_decl
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Derived
// CHECK:STDOUT:   .Base = <poisoned>
// CHECK:STDOUT:   .Token = <poisoned>
// CHECK:STDOUT:   .base = %.loc9
// CHECK:STDOUT:   .Take [hidden] = %Derived.Take.decl.loc10_56.1
// CHECK:STDOUT:   extend %Base
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Base.vtable {
// CHECK:STDOUT:   imports.%Main.import_ref.192
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Derived.vtable {
// CHECK:STDOUT:   @Derived.%Derived.Take.decl.loc10_56.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: override fn @Derived.Take.loc10_56.1(%self.param: %Derived, %arg.param: ref %Token) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: override fn @Derived.Take.loc10_56.2(%self.param: %Base.13b, %x.param: ref %Token) [thunk @Derived.%Derived.Take.decl.loc10_56.1 for imports.%Base.Take.decl, @Base.Take(constants.%Token)] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Take.ref: %Derived.Take.type.6eb3d2.1 = name_ref Take, @Derived.%Derived.Take.decl.loc10_56.1 [concrete = constants.%Derived.Take.2a8607.1]
// CHECK:STDOUT:   %.loc10_56.1: ref %Base.13b = value_as_ref %self.param
// CHECK:STDOUT:   %.loc10_56.2: ref %Derived = enclosing_class_access %.loc10_56.1, element0
// CHECK:STDOUT:   %.loc10_56.3: %Derived = acquire_value %.loc10_56.2
// CHECK:STDOUT:   %Derived.Take.bound: <bound method> = bound_method %.loc10_56.3, %Take.ref
// CHECK:STDOUT:   %Derived.Take.call: init %empty_tuple.type = call %Derived.Take.bound(%.loc10_56.3, %x.param)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
