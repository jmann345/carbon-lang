// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/method/virtual_redecl.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/method/virtual_redecl.carbon

// --- outside_class.carbon

library "[[@TEST_NAME]]";

base class Base {
  virtual fn F(self) -> i32;
}
virtual fn Base.F(unused self) -> i32 { return 1; }

class Derived {
  extend base: Base;
  override fn F(self) -> i32;
}
override fn Derived.F(unused self) -> i32 { return 2; }

base class Generic(T: type) {
  virtual fn F(self) -> i32;
}
// CHECK:STDERR:        ╭─┤ outside_class.carbon:[[@LINE+6]]:20
// CHECK:STDERR: ->     │ virtual fn Generic(T: type).F(unused self) -> i32 { return 3; }
// CHECK:STDERR:        ·                    ━━━┳━━━
// CHECK:STDERR:        ·                       ┗━━┫ warning: binding `T` unused [UnusedBinding]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
virtual fn Generic(T: type).F(unused self) -> i32 { return 3; }

// The definition of a member of another class is not a member of the class that
// it is written in.
class Outer {
  base class Inner {
    virtual fn F(self) -> i32;
  }
  virtual fn Inner.F(unused self) -> i32 { return 4; }
  var n: i32;
}
let outer: Outer = {.n = 1};

// --- inside_class.carbon

library "[[@TEST_NAME]]";

// The function has one entry in the vtable.
//@dump-sem-ir-begin
base class Base {
  virtual fn F(self);
  virtual fn F(unused self) {}
}
//@dump-sem-ir-end

// --- api.carbon

library "api";

base class Base {
  virtual fn F(self) -> i32;
  virtual fn G(self) -> i32;
}

// --- fail_api.impl.carbon

impl library "api";

virtual fn Base.F(unused self) -> i32 { return 1; }
// CHECK:STDERR:        ╭─┤ fail_api.impl.carbon:[[@LINE+13]]:1
// CHECK:STDERR: ->     │ fn Base.G(unused self) -> i32 { return 1; }
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because new function is not `virtual`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclVirtualModifierDiffers]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ api.carbon
// CHECK:STDERR:        │   virtual fn G(self) -> i32;
// CHECK:STDERR:        ·   ─────────────┬────────────
// CHECK:STDERR:        ·                ╰──┤ previously declared as `virtual`
// CHECK:STDERR:        ·                   │ [FunctionRedeclVirtualModifierPrevious]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Base.G(unused self) -> i32 { return 1; }

// --- fail_modifier_differs.carbon

library "[[@TEST_NAME]]";

base class Base {
  virtual fn Missing(self) -> i32;
  fn Added(self) -> i32;
  virtual fn Changed(self) -> i32;
  virtual fn InClass(self) -> i32;
  // CHECK:STDERR:        ╭─┤ fail_modifier_differs.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │   virtual fn InClass(self) -> i32;
  // CHECK:STDERR:        ·   ────────────────┬───────────────
  // CHECK:STDERR:        ·                   ╰──┤ previously declared as `virtual`
  // CHECK:STDERR:        ·                      │ [FunctionRedeclVirtualModifierPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn InClass(unused self) -> i32 { return 1; }
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: function redeclaration differs because new function is not
  // CHECK:STDERR:        ·      ┃        `virtual`
  // CHECK:STDERR:        ·      ┃        [FunctionRedeclVirtualModifierDiffers]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn InClass(unused self) -> i32 { return 1; }
}
// CHECK:STDERR:        ╭─┤ fail_modifier_differs.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │   virtual fn Missing(self) -> i32;
// CHECK:STDERR:        ·   ────────────────┬───────────────
// CHECK:STDERR:        ·                   ╰──┤ previously declared as `virtual`
// CHECK:STDERR:        ·                      │ [FunctionRedeclVirtualModifierPrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Base.Missing(unused self) -> i32 { return 1; }
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because new function is not `virtual`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclVirtualModifierDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Base.Missing(unused self) -> i32 { return 1; }

// CHECK:STDERR:        ╭─┤ fail_modifier_differs.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │   fn Added(self) -> i32;
// CHECK:STDERR:        ·   ───────────┬──────────
// CHECK:STDERR:        ·              ╰──┤ previously not declared as `virtual`
// CHECK:STDERR:        ·                 │ [FunctionRedeclVirtualModifierPrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ virtual fn Base.Added(unused self) -> i32 { return 1; }
// CHECK:STDERR:        · ━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·     ┗━━┫ error: function redeclaration differs because new function is `virtual`
// CHECK:STDERR:        ·        ┃        [FunctionRedeclVirtualModifierDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
virtual fn Base.Added(unused self) -> i32 { return 1; }

// CHECK:STDERR:        ╭─┤ fail_modifier_differs.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │   virtual fn Changed(self) -> i32;
// CHECK:STDERR:        ·   ────────────────┬───────────────
// CHECK:STDERR:        ·                   ╰──┤ previously declared as `virtual`
// CHECK:STDERR:        ·                      │ [FunctionRedeclVirtualModifierPrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ override fn Base.Changed(unused self) -> i32 { return 1; }
// CHECK:STDERR:        · ━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·    ┗━━┫ error: function redeclaration differs because new function is `override`
// CHECK:STDERR:        ·       ┃        [FunctionRedeclVirtualModifierDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
override fn Base.Changed(unused self) -> i32 { return 1; }

base class Derived {
  extend base: Base;
  override fn Missing(self) -> i32;
  override fn Changed(self) -> i32;
}
// CHECK:STDERR:        ╭─┤ fail_modifier_differs.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │   override fn Missing(self) -> i32;
// CHECK:STDERR:        ·   ────────────────┬────────────────
// CHECK:STDERR:        ·                   ╰──┤ previously declared as `override`
// CHECK:STDERR:        ·                      │ [FunctionRedeclVirtualModifierPrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Derived.Missing(unused self) -> i32 { return 1; }
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because new function is not
// CHECK:STDERR:        ·    ┃        `override`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclVirtualModifierDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Derived.Missing(unused self) -> i32 { return 1; }

// CHECK:STDERR:        ╭─┤ fail_modifier_differs.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │   override fn Changed(self) -> i32;
// CHECK:STDERR:        ·   ────────────────┬────────────────
// CHECK:STDERR:        ·                   ╰──┤ previously declared as `override`
// CHECK:STDERR:        ·                      │ [FunctionRedeclVirtualModifierPrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ virtual fn Derived.Changed(unused self) -> i32 { return 1; }
// CHECK:STDERR:        · ━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·     ┗━━┫ error: function redeclaration differs because new function is `virtual`
// CHECK:STDERR:        ·        ┃        [FunctionRedeclVirtualModifierDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
virtual fn Derived.Changed(unused self) -> i32 { return 1; }

// --- fail_other_errors.carbon

library "[[@TEST_NAME]]";

abstract class Abstract {
  abstract fn F(self) -> i32;
  abstract fn G(self) -> i32;
}
// The definition is an error with and without the modifier.
// CHECK:STDERR:        ╭─┤ fail_other_errors.carbon:[[@LINE+8]]:44
// CHECK:STDERR: ->     │ abstract fn Abstract.F(unused self) -> i32 { return 1; }
// CHECK:STDERR:        ·                                            ┳
// CHECK:STDERR:        ·                                            ┗━━┫ error: definition of `abstract`
// CHECK:STDERR:        ·                                               ┃        function
// CHECK:STDERR:        ·                                               ┃        [DefinedAbstractFunction]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
abstract fn Abstract.F(unused self) -> i32 { return 1; }

// CHECK:STDERR:        ╭─┤ fail_other_errors.carbon:[[@LINE+7]]:35
// CHECK:STDERR: ->     │ fn Abstract.G(unused self) -> i32 { return 1; }
// CHECK:STDERR:        ·                                   ┳
// CHECK:STDERR:        ·                                   ┗━━┫ error: definition of `abstract` function
// CHECK:STDERR:        ·                                      ┃        [DefinedAbstractFunction]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Abstract.G(unused self) -> i32 { return 1; }

base class Base {
  virtual fn F(self) -> i32;
}
// These don't redeclare a member.
// CHECK:STDERR:        ╭─┤ fail_other_errors.carbon:[[@LINE+18]]:1
// CHECK:STDERR:        │   virtual fn F(self) -> i32;
// CHECK:STDERR:        ·   ─────────────┬────────────
// CHECK:STDERR:        ·                ╰──┤ previously declared with parameter count of 1
// CHECK:STDERR:        ·                   │ [RedeclParamCountPrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ virtual fn Base.F(self, x: i32) -> i32 { return x; }
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                ┗━━┫ error: redeclaration differs because of parameter count of 2
// CHECK:STDERR:        ·                   ┃        [RedeclParamCountDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_other_errors.carbon:[[@LINE+6]]:19
// CHECK:STDERR: ->     │ virtual fn Base.F(self, x: i32) -> i32 { return x; }
// CHECK:STDERR:        ·                   ━━┳━
// CHECK:STDERR:        ·                     ┗━━┫ warning: binding `self` unused [UnusedBinding]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
virtual fn Base.F(self, x: i32) -> i32 { return x; }

// CHECK:STDERR:        ╭─┤ fail_other_errors.carbon:[[@LINE+8]]:17
// CHECK:STDERR: ->     │ virtual fn Base.G(unused self) -> i32 { return 1; }
// CHECK:STDERR:        ·                 ┳
// CHECK:STDERR:        ·                 ┗━━┫ error: out-of-line declaration requires a declaration in
// CHECK:STDERR:        ·                    ┃        scoped entity
// CHECK:STDERR:        ·                    ┃        [QualifiedDeclOutsideScopeEntity]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
virtual fn Base.G(unused self) -> i32 { return 1; }

class Final {
  extend base: Base;
  override fn F(self) -> i32;
}
// `virtual` is not allowed, so it is not compared.
// CHECK:STDERR:        ╭─┤ fail_other_errors.carbon:[[@LINE+11]]:1
// CHECK:STDERR:        │ class Final {
// CHECK:STDERR:        · ──────┬──────
// CHECK:STDERR:        ·       ╰──┤ containing definition here [ModifierNotInContext]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ virtual fn Final.F(unused self) -> i32 { return 1; }
// CHECK:STDERR:        · ━━━┳━━━
// CHECK:STDERR:        ·    ┗━━┫ error: `virtual` not allowed; requires `abstract` or `base` class scope
// CHECK:STDERR:        ·       ┃        [ModifierVirtualNotAllowed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
virtual fn Final.F(unused self) -> i32 { return 1; }

// CHECK:STDOUT: --- inside_class.carbon = $inside_class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Base [concrete]
// CHECK:STDOUT:   %self.param_patt: %pattern_type = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt: %pattern_type = wrapper_binding_pattern self, %self.param_patt [concrete]
// CHECK:STDOUT:   %Base.F.type: type = fn_type @Base.F [concrete]
// CHECK:STDOUT:   %Base.F: %Base.F.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %Base.vtable_decl: ref %ptr.454 = vtable_decl @Base.vtable [concrete]
// CHECK:STDOUT:   %struct_type.vptr: type = struct_type {.<vptr>: %ptr.454} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %struct_type.vptr [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Base.decl: type = class_decl @Base [concrete = constants.%Base] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Base {
// CHECK:STDOUT:   %Base.F.decl.loc7: %Base.F.type = fn_decl @Base.F [concrete = constants.%Base.F] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type = value_param_pattern [concrete = constants.%self.param_patt]
// CHECK:STDOUT:     %self.patt: %pattern_type = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param.loc7: %Base = value_param call_param0
// CHECK:STDOUT:     %Self.ref.loc7: type = name_ref Self, constants.%Base [concrete = constants.%Base]
// CHECK:STDOUT:     %self.loc7: %Base = wrapper_binding self, %self.param.loc7
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Base.F.decl.loc8: %Base.F.type = fn_decl @Base.F [concrete = constants.%Base.F] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type = value_param_pattern [concrete = constants.%self.param_patt]
// CHECK:STDOUT:     %self.patt: %pattern_type = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param.loc8: %Base = value_param call_param0
// CHECK:STDOUT:     %Self.ref.loc8: type = name_ref Self, constants.%Base [concrete = constants.%Base]
// CHECK:STDOUT:     %self.loc8: %Base = wrapper_binding self, %self.param.loc8
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %vtable_decl: ref %ptr.454 = vtable_decl @Base.vtable [concrete = constants.%Base.vtable_decl]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.vptr [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:   vtable_decl = %vtable_decl
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Base
// CHECK:STDOUT:   .F = %Base.F.decl.loc7
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Base.vtable {
// CHECK:STDOUT:   @Base.%Base.F.decl.loc7
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: virtual fn @Base.F(%self.param.loc8: %Base) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
