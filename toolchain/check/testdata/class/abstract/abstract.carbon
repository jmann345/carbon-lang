// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// TODO: Add ranges and switch to "--dump-sem-ir-ranges=only".
// EXTRA-ARGS: --dump-sem-ir-ranges=if-present
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/abstract/abstract.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/abstract/abstract.carbon

// --- fail_abstract_field.carbon
library "[[@TEST_NAME]]";

abstract class Abstract {
}

class Contains {
  // CHECK:STDERR:        ╭─┤ fail_abstract_field.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │ abstract class Abstract {
  // CHECK:STDERR:        · ────────────┬────────────
  // CHECK:STDERR:        ·             ╰──┤ class was declared abstract here [ClassAbstractHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var a: Abstract;
  // CHECK:STDERR:        ·          ┳━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: binding pattern has abstract type `Abstract` in `var`
  // CHECK:STDERR:        ·             ┃        pattern
  // CHECK:STDERR:        ·             ┃        [AbstractTypeInVarPattern]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var a: Abstract;
}

// --- fail_abstract_var.carbon
library "[[@TEST_NAME]]";

abstract class Abstract {
}

fn Var() {
  // CHECK:STDERR:        ╭─┤ fail_abstract_var.carbon:[[@LINE+12]]:17
  // CHECK:STDERR:        │ abstract class Abstract {
  // CHECK:STDERR:        · ────────────┬────────────
  // CHECK:STDERR:        ·             ╰──┤ class was declared abstract here [ClassAbstractHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var unused v: Abstract;
  // CHECK:STDERR:        ·                 ┳━━━━━━━
  // CHECK:STDERR:        ·                 ┗━━┫ error: binding pattern has abstract type `Abstract` in
  // CHECK:STDERR:        ·                    ┃        `var` pattern
  // CHECK:STDERR:        ·                    ┃        [AbstractTypeInVarPattern]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused v: Abstract;
}

// --- fail_abstract_var_function_param.carbon
library "[[@TEST_NAME]]";

abstract class Abstract {
}

// CHECK:STDERR:        ╭─┤ fail_abstract_var_function_param.carbon:[[@LINE+12]]:13
// CHECK:STDERR:        │ abstract class Abstract {
// CHECK:STDERR:        · ────────────┬────────────
// CHECK:STDERR:        ·             ╰──┤ class was declared abstract here [ClassAbstractHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn F(var _: Abstract) {
// CHECK:STDERR:        ·             ┳━━━━━━━
// CHECK:STDERR:        ·             ┗━━┫ error: binding pattern has abstract type `Abstract` in `var`
// CHECK:STDERR:        ·                ┃        pattern
// CHECK:STDERR:        ·                ┃        [AbstractTypeInVarPattern]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(var _: Abstract) {
}

// --- fail_abstract_var_form_param.carbon
library "[[@TEST_NAME]]";

abstract class Abstract {
  // `self:? form(var Self)` is `var self`.
  // CHECK:STDERR:        ╭─┤ fail_abstract_var_form_param.carbon:[[@LINE+12]]:20
  // CHECK:STDERR:        │ abstract class Abstract {
  // CHECK:STDERR:        · ────────────┬────────────
  // CHECK:STDERR:        ·             ╰──┤ class was declared abstract here [ClassAbstractHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn G(self:? form(var Self));
  // CHECK:STDERR:        ·                    ┳━━━━━━━
  // CHECK:STDERR:        ·                    ┗━━┫ error: binding pattern has abstract type `Abstract` in
  // CHECK:STDERR:        ·                       ┃        `var` pattern
  // CHECK:STDERR:        ·                       ┃        [AbstractTypeInVarPattern]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn G(self:? form(var Self));
}

// `x:? form(var Abstract)` is `var x: Abstract`.
// CHECK:STDERR:        ╭─┤ fail_abstract_var_form_param.carbon:[[@LINE+12]]:15
// CHECK:STDERR:        │ abstract class Abstract {
// CHECK:STDERR:        · ────────────┬────────────
// CHECK:STDERR:        ·             ╰──┤ class was declared abstract here [ClassAbstractHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn F(_:? form(var Abstract)) {
// CHECK:STDERR:        ·               ┳━━━━━━━━━━━
// CHECK:STDERR:        ·               ┗━━┫ error: binding pattern has abstract type `Abstract` in `var`
// CHECK:STDERR:        ·                  ┃        pattern
// CHECK:STDERR:        ·                  ┃        [AbstractTypeInVarPattern]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(_:? form(var Abstract)) {
}

// --- fail_abstract_var_form_recovery.carbon
library "[[@TEST_NAME]]";

// As with `var self`, the binding stays, so the impl and the call get no
// further errors.
interface I { fn G(self:? form(var Self)); }
abstract class A {}
// CHECK:STDERR:        ╭─┤ fail_abstract_var_form_recovery.carbon:[[@LINE+12]]:39
// CHECK:STDERR:        │ abstract class A {}
// CHECK:STDERR:        · ─────────┬────────
// CHECK:STDERR:        ·          ╰──┤ class was declared abstract here [ClassAbstractHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ impl A as I { fn G(unused self:? form(var Self)) {} }
// CHECK:STDERR:        ·                                       ┳━━━━━━━
// CHECK:STDERR:        ·                                       ┗━━┫ error: binding pattern has abstract
// CHECK:STDERR:        ·                                          ┃        type `A` in `var` pattern
// CHECK:STDERR:        ·                                          ┃        [AbstractTypeInVarPattern]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl A as I { fn G(unused self:? form(var Self)) {} }

// CHECK:STDERR:        ╭─┤ fail_abstract_var_form_recovery.carbon:[[@LINE+10]]:37
// CHECK:STDERR: ->     │ abstract class D { fn G(self:? form(var Self)); }
// CHECK:STDERR:        · ─────────┬────────                  ┳━━━━━━━
// CHECK:STDERR:        ·          │                          ┗━━┫ error: binding pattern has abstract
// CHECK:STDERR:        ·          │                             ┃        type `D` in `var` pattern
// CHECK:STDERR:        ·          │                             ┃        [AbstractTypeInVarPattern]
// CHECK:STDERR:        ·          ╰───────────────────────────────┤ class was declared abstract here
// CHECK:STDERR:        ·                                          │ [ClassAbstractHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
abstract class D { fn G(self:? form(var Self)); }
fn H(d: D*) { d->G(); }

// --- fail_abstract_generic_form.carbon
library "[[@TEST_NAME]]";

import Core library "prelude/types/form";

abstract class A {}

// A form that is only known for a specific isn't checked, as `var x: T` isn't.
fn F(generic Fm: Core.Form, unused x:? Fm) {}
// CHECK:STDERR:        ╭─┤ fail_abstract_generic_form.carbon:[[@LINE+27]]:30
// CHECK:STDERR:        │ fn F(generic Fm: Core.Form, unused x:? Fm) {}
// CHECK:STDERR:        ·                                    ───┬──
// CHECK:STDERR:        ·                                       ╰──┤ initializing function parameter
// CHECK:STDERR:        ·                                          │ [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn G(p: A*) { F(form(var A), *p); }
// CHECK:STDERR:        ·                              ━┳
// CHECK:STDERR:        ·                               ┗━━┫ error: cannot copy value of type `A`
// CHECK:STDERR:        ·                               │  ┃        [CopyOfUncopyableType]
// CHECK:STDERR:        ·                               ╰────┤ argument passed here [InCallArgForVarParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_abstract_generic_form.carbon
// CHECK:STDERR:        · ╰──┤ initializing function parameter [InCallToFunctionParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR: ->     ╭─┤ fail_abstract_generic_form.carbon
// CHECK:STDERR:        · ┗━━┫ error: cannot convert type `A` into type implementing `Core.Destroy`
// CHECK:STDERR:        ·    ┃        [ConversionFailureTypeToFacet]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
// CHECK:STDERR:        │ fn SelfDestruct[T: Destroy](ref t: T) {
// CHECK:STDERR:        ·    ──────┬─────
// CHECK:STDERR:        ·          ╰──┤ while deducing parameters of generic declared here
// CHECK:STDERR:        ·             │ [DeductionGenericHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn G(p: A*) { F(form(var A), *p); }

// --- abstract_ref_and_val_form_param.carbon
library "[[@TEST_NAME]]";

abstract class Abstract {
  fn G(self:? form(ref Self));
}

fn F(unused x:? form(val Abstract), unused y:? form(ref Abstract)) {}

// --- abstract_let.carbon
library "[[@TEST_NAME]]";

abstract class Abstract {
}

fn F(a: Abstract) {
  let unused l: Abstract = a;
}

// --- fail_abstract_adapter.carbon
library "[[@TEST_NAME]]";

abstract class Abstract {
}

class Adapter {
  // TODO(#4387): This should probably be valid
  // CHECK:STDERR:        ╭─┤ fail_abstract_adapter.carbon:[[@LINE+11]]:9
  // CHECK:STDERR:        │ abstract class Abstract {
  // CHECK:STDERR:        · ────────────┬────────────
  // CHECK:STDERR:        ·             ╰──┤ class was declared abstract here [ClassAbstractHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   adapt Abstract;
  // CHECK:STDERR:        ·         ━━━━┳━━━
  // CHECK:STDERR:        ·             ┗━━┫ error: adapted type `Abstract` is an abstract type
  // CHECK:STDERR:        ·                ┃        [AbstractTypeInAdaptDecl]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  adapt Abstract;
}

// --- define_and_call_abstract_param.carbon
library "[[@TEST_NAME]]";

abstract class Abstract {
}

fn Param(a: Abstract);

fn Call(p: Abstract) {
  Param(p);
}

// --- return_nonabstract_derived.carbon
library "[[@TEST_NAME]]";

abstract class Abstract {
}

class Derived {
  extend base: Abstract;

  var d: {};
}

fn Make() -> Derived {
  return {.base = {}, .d = {}};
}

// --- fail_return_abstract.carbon
library "[[@TEST_NAME]]";

abstract class Abstract {
}

class Derived {
  extend base: Abstract;

  var d: {};
}

// CHECK:STDERR:        ╭─┤ fail_return_abstract.carbon:[[@LINE+11]]:24
// CHECK:STDERR:        │ abstract class Abstract {
// CHECK:STDERR:        · ────────────┬────────────
// CHECK:STDERR:        ·             ╰──┤ class was declared abstract here [ClassAbstractHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Return(a: Abstract) -> Abstract {
// CHECK:STDERR:        ·                        ━━━━┳━━━━━━
// CHECK:STDERR:        ·                            ┗━━┫ error: function returns abstract type `Abstract`
// CHECK:STDERR:        ·                               ┃        [AbstractTypeInFunctionReturnType]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Return(a: Abstract) -> Abstract {
  return a;
}

// --- access_abstract_subobject.carbon
library "[[@TEST_NAME]]";

abstract class Abstract {
  var a: {};
}

class Derived {
  extend base: Abstract;

  var d: {};
}

fn AccessViaBase(d: Derived) -> {} {
  return d.base.a;
}

fn Access(d: Derived) -> {} {
  return d.a;
}

// --- fail_abstract_let_temporary_struct_literal.carbon
library "[[@TEST_NAME]]";

abstract class Abstract {
}

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_abstract_let_temporary_struct_literal.carbon:[[@LINE+22]]:28
  // CHECK:STDERR: ->     │   let unused l: Abstract = {};
  // CHECK:STDERR:        ·                            ┳━
  // CHECK:STDERR:        ·                            ┗━━┫ error: initialization of abstract class
  // CHECK:STDERR:        ·                               ┃        `Abstract`
  // CHECK:STDERR:        ·                               ┃        [AbstractTypeInInit]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_abstract_let_temporary_struct_literal.carbon:[[@LINE+14]]:28
  // CHECK:STDERR: ->     │   let unused l: Abstract = {};
  // CHECK:STDERR:        ·                            ┳━
  // CHECK:STDERR:        ·                            ┗━━┫ error: cannot convert type `Abstract` into type
  // CHECK:STDERR:        ·                               ┃        implementing `Core.Destroy`
  // CHECK:STDERR:        ·                               ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
  // CHECK:STDERR:        │ fn SelfDestruct[T: Destroy](ref t: T) {
  // CHECK:STDERR:        ·    ──────┬─────
  // CHECK:STDERR:        ·          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·             │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let unused l: Abstract = {};
}

// --- abstract_let_temporary.carbon
library "[[@TEST_NAME]]";

abstract class Abstract {
}

class Derived {
  extend base: Abstract;
}

fn F() {
  let unused l: Abstract = {.base = {}} as Derived;
}

// --- fail_abstract_not_destroyable.carbon
library "[[@TEST_NAME]]";

// An abstract class doesn't implement `Core.Destroy`, though a class that
// extends it does, and so does `partial` of it
// (docs/design/values.md, "Core.SubobjectDestroy").

abstract class Abstract {
  var a: {};
}

class Derived {
  extend base: Abstract;
}

fn Types() {
  Derived as Core.Destroy;
  partial Abstract as Core.Destroy;
  // CHECK:STDERR:        ╭─┤ fail_abstract_not_destroyable.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Abstract as Core.Destroy;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Abstract` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Destroy`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Abstract as Core.Destroy;
}

fn Kill(ref a: Abstract) {
  // CHECK:STDERR:        ╭─┤ fail_abstract_not_destroyable.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   Core.SelfDestruct(ref a);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Abstract` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Destroy`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
  // CHECK:STDERR:        │ fn SelfDestruct[T: Destroy](ref t: T) {
  // CHECK:STDERR:        ·    ──────┬─────
  // CHECK:STDERR:        ·          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·             │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Core.SelfDestruct(ref a);
}

// --- derived_beside_unrelated_destroy_impl.carbon
library "[[@TEST_NAME]]";

// A blanket `Core.DestroyImpl` for other types doesn't give an abstract class
// a `DestroyImpl`, so a class that extends it is destroyed without one.

class Tag {}

impl forall [T: type] (T, Tag) as Core.DestroyImpl {
  fn Op(unused ref self) {}
}

abstract class Shape {
  var v: {};
}

class Square {
  extend base: Shape;
}

fn Make() -> Square;

fn Use() {
  //@dump-sem-ir-begin
  Make();
  //@dump-sem-ir-end
}

// --- fail_destroy_impl_after_use.carbon
library "[[@TEST_NAME]]";

// Destroying a `Square` looks up `Shape as Core.DestroyImpl` and finds nothing.
// The `impl` declared afterwards would be found, so it is diagnosed
// (docs/design/generics/details.md, "Declaring implementations").

abstract class Shape {
  var v: {};
}

class Square {
  extend base: Shape;
}

fn Make() -> Square;

fn Use() {
  // CHECK:STDERR:        ╭─┤ fail_destroy_impl_after_use.carbon:[[@LINE+19]]:3
  // CHECK:STDERR: ->     │   Make();
  // CHECK:STDERR:        ·   ┳━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: found `impl` that would change the result of an earlier use of
  // CHECK:STDERR:        ·      ┃        `partial Shape as DestroyImpl`
  // CHECK:STDERR:        ·      ┃        [PoisonedImplLookupConcreteResult]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
  // CHECK:STDERR:        │ impl forall [T: SubobjectDestroy] T as DestroyImpl {
  // CHECK:STDERR:        · ──────────────────────────┬─────────────────────────
  // CHECK:STDERR:        ·                           ╰──┤ the use had selected the `impl` here
  // CHECK:STDERR:        ·                              │ [PoisonedImplLookupConcreteResultNotePreviousImpl]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   impl forall [T: DestroyImpl] partial T as DestroyImpl {
  // CHECK:STDERR:        ·   ────────────┬──────────────────────────────────────────
  // CHECK:STDERR:        ·               ╰──┤ the use would select the `impl` here but it was not found yet
  // CHECK:STDERR:        ·                  │ [PoisonedImplLookupConcreteResultNoteBadImpl]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Make();
}

impl Shape as Core.DestroyImpl {
  fn Op(unused ref self) {}
}

// --- todo_impl_partial_as_destroy_impl.carbon
library "[[@TEST_NAME]]";

// TODO: docs/design/values.md, "Core.Destroy", makes the impl of
// `partial T as Destroy` final, so this impl should be rejected. It is
// accepted, but destroying a `Derived` only runs `Base`'s own impl.

base class Base {
  var b: {};
}

impl Base as Core.DestroyImpl {
  fn Op(unused ref self) {}
}

impl partial Base as Core.DestroyImpl {
  fn Op(unused ref self) {}
}

abstract class Middle {
  extend base: Base;
}

class Derived {
  extend base: Middle;
}

fn Make() -> Derived;

fn Use() {
  Make();
}

// --- fail_call_abstract_return.carbon
library "[[@TEST_NAME]]";

abstract class Abstract {
}

fn ReturnAbstract() -> Abstract;

fn CallReturnAbstract() {
  // CHECK:STDERR:        ╭─┤ fail_call_abstract_return.carbon:[[@LINE+16]]:3
  // CHECK:STDERR:        │ abstract class Abstract {
  // CHECK:STDERR:        · ────────────┬────────────
  // CHECK:STDERR:        ·             ╰──┤ class was declared abstract here [ClassAbstractHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn ReturnAbstract() -> Abstract;
  // CHECK:STDERR:        ·                     ─────┬─────
  // CHECK:STDERR:        ·                          ╰──┤ return type declared here
  // CHECK:STDERR:        ·                             │ [IncompleteReturnTypeHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   ReturnAbstract();
  // CHECK:STDERR:        ·   ━━━━━━━━┳━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: function returns abstract type `Abstract`
  // CHECK:STDERR:        ·              ┃        [AbstractTypeInFunctionReturnType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ReturnAbstract();
}

// --- fail_assign_to_abstract_ref.carbon
library "[[@TEST_NAME]]";

abstract class Abstract {
}

fn Assign(ref a: Abstract) {
  // CHECK:STDERR:        ╭─┤ fail_assign_to_abstract_ref.carbon:[[@LINE+6]]:7
  // CHECK:STDERR: ->     │   a = a;
  // CHECK:STDERR:        ·       ┳
  // CHECK:STDERR:        ·       ┗━━┫ error: cannot copy value of type `Abstract` [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  a = a;
}

// CHECK:STDOUT: --- fail_abstract_field.carbon = $fail_abstract_field
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Abstract: type = class_type @Abstract [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %Contains: type = class_type @Contains [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Abstract = %Abstract.decl
// CHECK:STDOUT:     .Contains = %Contains.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Abstract.decl: type = class_decl @Abstract [concrete = constants.%Abstract] {} {}
// CHECK:STDOUT:   %Contains.decl: type = class_decl @Contains [concrete = constants.%Contains] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Abstract {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Abstract
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Contains {
// CHECK:STDOUT:   %field_decl: <error> = field_decl a, element0, %Abstract.ref [concrete] in {
// CHECK:STDOUT:     %Abstract.ref: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness <error> [concrete = <error>]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Contains
// CHECK:STDOUT:   .Abstract = <poisoned>
// CHECK:STDOUT:   .a = %field_decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_abstract_var.carbon = $fail_abstract_var
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Abstract: type = class_type @Abstract [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %Var.type: type = fn_type @Var [concrete]
// CHECK:STDOUT:   %Var: %Var.type = struct_value () [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Abstract = %Abstract.decl
// CHECK:STDOUT:     .Var = %Var.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Abstract.decl: type = class_decl @Abstract [concrete = constants.%Abstract] {} {}
// CHECK:STDOUT:   %Var.decl: %Var.type = fn_decl @Var [concrete = constants.%Var] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Abstract {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Abstract
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Var() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %v.var: ref <error> = var_storage %v.var_patt [concrete = <error>]
// CHECK:STDOUT:   assign %v.var, <error>
// CHECK:STDOUT:   %Abstract.ref: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:   %v: <error> = wrapper_binding v, <error> [concrete = <error>]
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: <error> = ref_binding_pattern v [concrete = <error>]
// CHECK:STDOUT:     %v.var_patt: <error> = var_pattern %v.patt [concrete = <error>]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_abstract_var_function_param.carbon = $fail_abstract_var_function_param
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Abstract: type = class_type @Abstract [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Abstract = %Abstract.decl
// CHECK:STDOUT:     .F = %F.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Abstract.decl: type = class_decl @Abstract [concrete = constants.%Abstract] {} {}
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %_.patt: <error> = ref_binding_pattern _ [concrete = <error>]
// CHECK:STDOUT:     %_.param_patt: <error> = var_param_pattern %_.patt [concrete = <error>]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %_.param: ref <error> = ref_param call_param0
// CHECK:STDOUT:     %Abstract.ref: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:     %_: <error> = wrapper_binding _, <error> [concrete = <error>]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Abstract {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Abstract
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%_.param: ref <error>) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_abstract_var_form_param.carbon = $fail_abstract_var_form_param
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Abstract: type = class_type @Abstract [concrete]
// CHECK:STDOUT:   %.749: Core.Form = init_form %Abstract [concrete]
// CHECK:STDOUT:   %Abstract.G.type: type = fn_type @Abstract.G [concrete]
// CHECK:STDOUT:   %Abstract.G: %Abstract.G.type = struct_value () [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Abstract = %Abstract.decl
// CHECK:STDOUT:     .F = %F.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Abstract.decl: type = class_decl @Abstract [concrete = constants.%Abstract] {} {}
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %_.param_patt: <error> = ref_param_pattern [concrete = <error>]
// CHECK:STDOUT:     %_.var_patt: <error> = var_pattern %_.param_patt [concrete = <error>]
// CHECK:STDOUT:     %_.patt: <error> = wrapper_binding_pattern _, %_.var_patt [concrete = <error>]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %_.param: ref <error> = ref_param call_param0
// CHECK:STDOUT:     %.loc33_15.1: Core.Form = splice_block %.loc33_15.2 [concrete = constants.%.749] {
// CHECK:STDOUT:       %Abstract.ref: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:       %.loc33_15.2: Core.Form = init_form %Abstract.ref [concrete = constants.%.749]
// CHECK:STDOUT:       %.loc33_15.3: type = type_component_of %.loc33_15.2 [concrete = constants.%Abstract]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %_: <error> = wrapper_binding _, <error> [concrete = <error>]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Abstract {
// CHECK:STDOUT:   %Abstract.G.decl: %Abstract.G.type = fn_decl @Abstract.G [concrete = constants.%Abstract.G] {
// CHECK:STDOUT:     %self.param_patt: <error> = ref_param_pattern [concrete = <error>]
// CHECK:STDOUT:     %self.var_patt: <error> = var_pattern %self.param_patt [concrete = <error>]
// CHECK:STDOUT:     %self.patt: <error> = wrapper_binding_pattern self, %self.var_patt [concrete = <error>]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref <error> = ref_param call_param0
// CHECK:STDOUT:     %.loc17_20.1: Core.Form = splice_block %.loc17_20.2 [concrete = constants.%.749] {
// CHECK:STDOUT:       %Self.ref: type = name_ref Self, constants.%Abstract [concrete = constants.%Abstract]
// CHECK:STDOUT:       %.loc17_20.2: Core.Form = init_form %Self.ref [concrete = constants.%.749]
// CHECK:STDOUT:       %.loc17_20.3: type = type_component_of %.loc17_20.2 [concrete = constants.%Abstract]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %self: <error> = wrapper_binding self, <error> [concrete = <error>]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Abstract
// CHECK:STDOUT:   .G = %Abstract.G.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Abstract.G(%self.param: ref <error>);
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%_.param: ref <error>) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_abstract_var_form_recovery.carbon = $fail_abstract_var_form_recovery
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %I.type: type = facet_type <@I> [concrete]
// CHECK:STDOUT:   %Self.185: %I.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %Self.as_type.501: type = facet_access_type %Self.185 [symbolic]
// CHECK:STDOUT:   %.b12: Core.Form = init_form %Self.as_type.501 [symbolic]
// CHECK:STDOUT:   %pattern_type.2a6: type = pattern_type %Self.as_type.501 [symbolic]
// CHECK:STDOUT:   %self.param_patt.684: %pattern_type.2a6 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %self.var_patt.27d: %pattern_type.2a6 = var_pattern %self.param_patt.684 [symbolic]
// CHECK:STDOUT:   %self.patt.7e5: %pattern_type.2a6 = wrapper_binding_pattern self, %self.var_patt.27d [symbolic]
// CHECK:STDOUT:   %I.WithSelf.G.type.ac0: type = fn_type @I.WithSelf.G, @I.WithSelf(%Self.185) [symbolic]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %I.WithSelf.G.19b: %I.WithSelf.G.type.ac0 = struct_value () [symbolic]
// CHECK:STDOUT:   %I.assoc_type: type = assoc_entity_type @I [concrete]
// CHECK:STDOUT:   %assoc0: %I.assoc_type = assoc_entity element0, @I.WithSelf.%I.WithSelf.G.decl [concrete]
// CHECK:STDOUT:   %A: type = class_type @A [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %.b03: <witness> = impl_self_witness %A, @I [symbolic_self]
// CHECK:STDOUT:   %I.impl_witness: <witness> = impl_witness @A.as.I.impl.%I.impl_witness_table [concrete]
// CHECK:STDOUT:   %.cbf: Core.Form = init_form %A [concrete]
// CHECK:STDOUT:   %A.as.I.impl.G.type.12f54c.1: type = fn_type @A.as.I.impl.G.loc19_50.1 [concrete]
// CHECK:STDOUT:   %A.as.I.impl.G.f93c2b.1: %A.as.I.impl.G.type.12f54c.1 = struct_value () [concrete]
// CHECK:STDOUT:   %I.facet: %I.type = facet_value %A, (%I.impl_witness) [concrete]
// CHECK:STDOUT:   %I.WithSelf.G.type.37c: type = fn_type @I.WithSelf.G, @I.WithSelf(%I.facet) [concrete]
// CHECK:STDOUT:   %I.WithSelf.G.d14: %I.WithSelf.G.type.37c = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.9ef: type = pattern_type %A [concrete]
// CHECK:STDOUT:   %self.param_patt.8fb: %pattern_type.9ef = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.var_patt.01a: %pattern_type.9ef = var_pattern %self.param_patt.8fb [concrete]
// CHECK:STDOUT:   %self.patt.07561a.1: %pattern_type.9ef = wrapper_binding_pattern self, %self.var_patt.01a [concrete]
// CHECK:STDOUT:   %self.patt.07561a.2: %pattern_type.9ef = wrapper_binding_pattern self, %self.var_patt.01a [concrete]
// CHECK:STDOUT:   %A.as.I.impl.G.type.12f54c.2: type = fn_type @A.as.I.impl.G.loc19_50.2 [concrete]
// CHECK:STDOUT:   %A.as.I.impl.G.f93c2b.2: %A.as.I.impl.G.type.12f54c.2 = struct_value () [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %.592: Core.Form = init_form %D [concrete]
// CHECK:STDOUT:   %D.G.type: type = fn_type @D.G [concrete]
// CHECK:STDOUT:   %D.G: %D.G.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.d57: type = ptr_type %D [concrete]
// CHECK:STDOUT:   %pattern_type.02f: type = pattern_type %ptr.d57 [concrete]
// CHECK:STDOUT:   %d.param_patt: %pattern_type.02f = value_param_pattern [concrete]
// CHECK:STDOUT:   %d.patt: %pattern_type.02f = wrapper_binding_pattern d, %d.param_patt [concrete]
// CHECK:STDOUT:   %H.type: type = fn_type @H [concrete]
// CHECK:STDOUT:   %H: %H.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .I = %I.decl
// CHECK:STDOUT:     .A = %A.decl
// CHECK:STDOUT:     .D = %D.decl
// CHECK:STDOUT:     .H = %H.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %I.decl: type = interface_decl @I [concrete = constants.%I.type] {} {}
// CHECK:STDOUT:   %A.decl: type = class_decl @A [concrete = constants.%A] {} {}
// CHECK:STDOUT:   impl_decl @A.as.I.impl [concrete] {} {
// CHECK:STDOUT:     %A.ref: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:     %I.ref: type = name_ref I, file.%I.decl [concrete = constants.%I.type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc19: <witness> = impl_self_witness @A.as.I.impl.%A.ref, @I [symbolic_self = constants.%.b03]
// CHECK:STDOUT:   %D.decl: type = class_decl @D [concrete = constants.%D] {} {}
// CHECK:STDOUT:   %H.decl: %H.type = fn_decl @H [concrete = constants.%H] {
// CHECK:STDOUT:     %d.param_patt: %pattern_type.02f = value_param_pattern [concrete = constants.%d.param_patt]
// CHECK:STDOUT:     %d.patt: %pattern_type.02f = wrapper_binding_pattern d, %d.param_patt [concrete = constants.%d.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %d.param: %ptr.d57 = value_param call_param0
// CHECK:STDOUT:     %.loc32_10: type = splice_block %ptr [concrete = constants.%ptr.d57] {
// CHECK:STDOUT:       %D.ref: type = name_ref D, file.%D.decl [concrete = constants.%D]
// CHECK:STDOUT:       %ptr: type = ptr_type %D.ref [concrete = constants.%ptr.d57]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %d: %ptr.d57 = wrapper_binding d, %d.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: interface @I {
// CHECK:STDOUT:   %Self: %I.type = symbolic_binding Self, 0 [symbolic = constants.%Self.185]
// CHECK:STDOUT:   %I.WithSelf.decl = interface_with_self_decl @I [concrete]
// CHECK:STDOUT:
// CHECK:STDOUT: !with Self:
// CHECK:STDOUT:   %I.WithSelf.G.decl: @I.WithSelf.%I.WithSelf.G.type (%I.WithSelf.G.type.ac0) = fn_decl @I.WithSelf.G [symbolic = @I.WithSelf.%I.WithSelf.G (constants.%I.WithSelf.G.19b)] {
// CHECK:STDOUT:     %self.param_patt.loc5_24.1: @I.WithSelf.G.%pattern_type (%pattern_type.2a6) = ref_param_pattern [symbolic = %self.param_patt.loc5_24.2 (constants.%self.param_patt.684)]
// CHECK:STDOUT:     %self.var_patt.loc5_24.1: @I.WithSelf.G.%pattern_type (%pattern_type.2a6) = var_pattern %self.param_patt.loc5_24.1 [symbolic = %self.var_patt.loc5_24.2 (constants.%self.var_patt.27d)]
// CHECK:STDOUT:     %self.patt.loc5_24.1: @I.WithSelf.G.%pattern_type (%pattern_type.2a6) = wrapper_binding_pattern self, %self.var_patt.loc5_24.1 [symbolic = %self.patt.loc5_24.2 (constants.%self.patt.7e5)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref @I.WithSelf.G.%Self.as_type.loc5_36.1 (%Self.as_type.501) = ref_param call_param0
// CHECK:STDOUT:     %.loc5_32.2: Core.Form = splice_block %.loc5_32.3 [symbolic = %.loc5_32.1 (constants.%.b12)] {
// CHECK:STDOUT:       %Self.ref: %I.type = name_ref Self, @I.%Self [symbolic = %Self (constants.%Self.185)]
// CHECK:STDOUT:       %Self.as_type.loc5_36.2: type = facet_access_type %Self.ref [symbolic = %Self.as_type.loc5_36.1 (constants.%Self.as_type.501)]
// CHECK:STDOUT:       %.loc5_36: type = converted %Self.ref, %Self.as_type.loc5_36.2 [symbolic = %Self.as_type.loc5_36.1 (constants.%Self.as_type.501)]
// CHECK:STDOUT:       %.loc5_32.3: Core.Form = init_form %.loc5_36 [symbolic = %.loc5_32.1 (constants.%.b12)]
// CHECK:STDOUT:       %.loc5_32.4: type = type_component_of %.loc5_32.3 [symbolic = %Self.as_type.loc5_36.1 (constants.%Self.as_type.501)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %self: ref @I.WithSelf.G.%Self.as_type.loc5_36.1 (%Self.as_type.501) = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %assoc0: %I.assoc_type = assoc_entity element0, %I.WithSelf.G.decl [concrete = constants.%assoc0]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = %Self
// CHECK:STDOUT:   .G = @I.WithSelf.%assoc0
// CHECK:STDOUT:   witness = (@I.WithSelf.%I.WithSelf.G.decl)
// CHECK:STDOUT:
// CHECK:STDOUT: !requires:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @A.as.I.impl: %A.ref as %I.ref {
// CHECK:STDOUT:   %A.as.I.impl.G.decl.loc19_50.1: %A.as.I.impl.G.type.12f54c.1 = fn_decl @A.as.I.impl.G.loc19_50.1 [concrete = constants.%A.as.I.impl.G.f93c2b.1] {
// CHECK:STDOUT:     %self.param_patt: <error> = ref_param_pattern [concrete = <error>]
// CHECK:STDOUT:     %self.var_patt: <error> = var_pattern %self.param_patt [concrete = <error>]
// CHECK:STDOUT:     %self.patt: <error> = wrapper_binding_pattern self, %self.var_patt [concrete = <error>]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref <error> = ref_param call_param0
// CHECK:STDOUT:     %.loc19_39.1: Core.Form = splice_block %.loc19_39.2 [concrete = constants.%.cbf] {
// CHECK:STDOUT:       %Self.ref: type = name_ref Self, @A.as.I.impl.%A.ref [concrete = constants.%A]
// CHECK:STDOUT:       %.loc19_39.2: Core.Form = init_form %Self.ref [concrete = constants.%.cbf]
// CHECK:STDOUT:       %.loc19_39.3: type = type_component_of %.loc19_39.2 [concrete = constants.%A]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %self: <error> = wrapper_binding self, <error> [concrete = <error>]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %A.as.I.impl.G.decl.loc19_50.2: %A.as.I.impl.G.type.12f54c.2 = fn_decl @A.as.I.impl.G.loc19_50.2 [concrete = constants.%A.as.I.impl.G.f93c2b.2] {
// CHECK:STDOUT:     %.1: %pattern_type.9ef = specific_constant constants.%self.var_patt.01a, @I.WithSelf.G(constants.%I.facet) [concrete = constants.%self.var_patt.01a]
// CHECK:STDOUT:     %self.patt: %pattern_type.9ef = wrapper_binding_pattern self, %.1 [concrete = constants.%self.patt.07561a.2]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %A = ref_param call_param0
// CHECK:STDOUT:     %self: ref %A = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %I.impl_witness_table = impl_witness_table (%A.as.I.impl.G.decl.loc19_50.2), @A.as.I.impl [concrete]
// CHECK:STDOUT:   %I.impl_witness: <witness> = impl_witness %I.impl_witness_table [concrete = constants.%I.impl_witness]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .G = %A.as.I.impl.G.decl.loc19_50.1
// CHECK:STDOUT:   extend %I.ref
// CHECK:STDOUT:   witness = %I.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @A {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%A
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @D {
// CHECK:STDOUT:   %D.G.decl: %D.G.type = fn_decl @D.G [concrete = constants.%D.G] {
// CHECK:STDOUT:     %self.param_patt: <error> = ref_param_pattern [concrete = <error>]
// CHECK:STDOUT:     %self.var_patt: <error> = var_pattern %self.param_patt [concrete = <error>]
// CHECK:STDOUT:     %self.patt: <error> = wrapper_binding_pattern self, %self.var_patt [concrete = <error>]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref <error> = ref_param call_param0
// CHECK:STDOUT:     %.loc31_37.1: Core.Form = splice_block %.loc31_37.2 [concrete = constants.%.592] {
// CHECK:STDOUT:       %Self.ref: type = name_ref Self, constants.%D [concrete = constants.%D]
// CHECK:STDOUT:       %.loc31_37.2: Core.Form = init_form %Self.ref [concrete = constants.%.592]
// CHECK:STDOUT:       %.loc31_37.3: type = type_component_of %.loc31_37.2 [concrete = constants.%D]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %self: <error> = wrapper_binding self, <error> [concrete = <error>]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%D
// CHECK:STDOUT:   .G = %D.G.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @I.WithSelf.G(@I.%Self: %I.type) {
// CHECK:STDOUT:   %Self: %I.type = symbolic_binding Self, 0 [symbolic = %Self (constants.%Self.185)]
// CHECK:STDOUT:   %Self.as_type.loc5_36.1: type = facet_access_type %Self [symbolic = %Self.as_type.loc5_36.1 (constants.%Self.as_type.501)]
// CHECK:STDOUT:   %.loc5_32.1: Core.Form = init_form %Self.as_type.loc5_36.1 [symbolic = %.loc5_32.1 (constants.%.b12)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Self.as_type.loc5_36.1 [symbolic = %pattern_type (constants.%pattern_type.2a6)]
// CHECK:STDOUT:   %self.param_patt.loc5_24.2: @I.WithSelf.G.%pattern_type (%pattern_type.2a6) = ref_param_pattern [symbolic = %self.param_patt.loc5_24.2 (constants.%self.param_patt.684)]
// CHECK:STDOUT:   %self.var_patt.loc5_24.2: @I.WithSelf.G.%pattern_type (%pattern_type.2a6) = var_pattern %self.param_patt.loc5_24.2 [symbolic = %self.var_patt.loc5_24.2 (constants.%self.var_patt.27d)]
// CHECK:STDOUT:   %self.patt.loc5_24.2: @I.WithSelf.G.%pattern_type (%pattern_type.2a6) = wrapper_binding_pattern self, %self.var_patt.loc5_24.2 [symbolic = %self.patt.loc5_24.2 (constants.%self.patt.7e5)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: ref @I.WithSelf.G.%Self.as_type.loc5_36.1 (%Self.as_type.501));
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @A.as.I.impl.G.loc19_50.1(%self.param: ref <error>) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @A.as.I.impl.G.loc19_50.2(%self.param: ref %A) [thunk @A.as.I.impl.%A.as.I.impl.G.decl.loc19_50.1 for @I.WithSelf.%I.WithSelf.G.decl, @I.WithSelf.G(constants.%I.facet)] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %G.ref: %A.as.I.impl.G.type.12f54c.1 = name_ref G, @A.as.I.impl.%A.as.I.impl.G.decl.loc19_50.1 [concrete = constants.%A.as.I.impl.G.f93c2b.1]
// CHECK:STDOUT:   %A.as.I.impl.G.bound: <bound method> = bound_method %self.param, %G.ref
// CHECK:STDOUT:   %self.var: ref <error> = var_storage @A.as.I.impl.G.loc19_50.1.%self.var_patt [concrete = <error>]
// CHECK:STDOUT:   assign <error>, <error>
// CHECK:STDOUT:   %A.as.I.impl.G.call: init %empty_tuple.type = call %A.as.I.impl.G.bound(<error>)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @D.G(%self.param: ref <error>);
// CHECK:STDOUT:
// CHECK:STDOUT: fn @H(%d.param: %ptr.d57) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %d.ref: %ptr.d57 = name_ref d, %d
// CHECK:STDOUT:   %.loc32_16: ref %D = deref %d.ref
// CHECK:STDOUT:   %G.ref: %D.G.type = name_ref G, @D.%D.G.decl [concrete = constants.%D.G]
// CHECK:STDOUT:   %D.G.bound: <bound method> = bound_method %.loc32_16, %G.ref
// CHECK:STDOUT:   %self.var: ref <error> = var_storage @D.G.%self.var_patt [concrete = <error>]
// CHECK:STDOUT:   assign <error>, <error>
// CHECK:STDOUT:   %D.G.call: init %empty_tuple.type = call %D.G.bound(<error>)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%Self.185) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Self => constants.%Self.185
// CHECK:STDOUT:   %I.WithSelf.G.type => constants.%I.WithSelf.G.type.ac0
// CHECK:STDOUT:   %I.WithSelf.G => constants.%I.WithSelf.G.19b
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf.G(constants.%Self.185) {
// CHECK:STDOUT:   %Self => constants.%Self.185
// CHECK:STDOUT:   %Self.as_type.loc5_36.1 => constants.%Self.as_type.501
// CHECK:STDOUT:   %.loc5_32.1 => constants.%.b12
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.2a6
// CHECK:STDOUT:   %self.param_patt.loc5_24.2 => constants.%self.param_patt.684
// CHECK:STDOUT:   %self.var_patt.loc5_24.2 => constants.%self.var_patt.27d
// CHECK:STDOUT:   %self.patt.loc5_24.2 => constants.%self.patt.7e5
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%I.facet) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Self => constants.%I.facet
// CHECK:STDOUT:   %I.WithSelf.G.type => constants.%I.WithSelf.G.type.37c
// CHECK:STDOUT:   %I.WithSelf.G => constants.%I.WithSelf.G.d14
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf.G(constants.%I.facet) {
// CHECK:STDOUT:   %Self => constants.%I.facet
// CHECK:STDOUT:   %Self.as_type.loc5_36.1 => constants.%A
// CHECK:STDOUT:   %.loc5_32.1 => constants.%.cbf
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.9ef
// CHECK:STDOUT:   %self.param_patt.loc5_24.2 => constants.%self.param_patt.8fb
// CHECK:STDOUT:   %self.var_patt.loc5_24.2 => constants.%self.var_patt.01a
// CHECK:STDOUT:   %self.patt.loc5_24.2 => constants.%self.patt.07561a.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_abstract_generic_form.carbon = $fail_abstract_generic_form
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %A: type = class_type @A [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.13f: type = pattern_type Core.Form [concrete]
// CHECK:STDOUT:   %Fm.patt: %pattern_type.13f = symbolic_binding_pattern Fm, 0 [symbolic]
// CHECK:STDOUT:   %Fm: Core.Form = symbolic_binding Fm, 0 [symbolic]
// CHECK:STDOUT:   %.1ec: type = type_component_of %Fm [symbolic]
// CHECK:STDOUT:   %pattern_type.a11: type = pattern_type %.1ec [symbolic]
// CHECK:STDOUT:   %.4fcc0c.1: %pattern_type.a11 = splice_inst @F.%.loc8_37.3 [template]
// CHECK:STDOUT:   %x.patt.a6f305.1: %pattern_type.a11 = wrapper_binding_pattern x, %.4fcc0c.1 [template]
// CHECK:STDOUT:   %.621b4d.1: %.1ec = splice_inst @F.%.loc8_37.5 [template]
// CHECK:STDOUT:   %.922: <instruction> = form_param_pattern_action %Fm, x [template]
// CHECK:STDOUT:   %.4fcc0c.2: %pattern_type.a11 = splice_inst %.922 [template]
// CHECK:STDOUT:   %x.patt.a6f305.2: %pattern_type.a11 = wrapper_binding_pattern x, %.4fcc0c.2 [template]
// CHECK:STDOUT:   %.0c9: <instruction> = callee_pattern_match_action %.4fcc0c.2, call_param0 [template]
// CHECK:STDOUT:   %.621b4d.2: %.1ec = splice_inst %.0c9 [template]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.399: <witness> = require_complete_type %.1ec [symbolic]
// CHECK:STDOUT:   %ptr.d43: type = ptr_type %A [concrete]
// CHECK:STDOUT:   %pattern_type.8a5: type = pattern_type %ptr.d43 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.8a5 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.8a5 = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %.cbf: Core.Form = init_form %A [concrete]
// CHECK:STDOUT:   %pattern_type.9ef: type = pattern_type %A [concrete]
// CHECK:STDOUT:   %x.param_patt.7d082e.1: %pattern_type.9ef = ref_param_pattern [concrete]
// CHECK:STDOUT:   %x.var_patt.f1eaaa.1: %pattern_type.9ef = var_pattern %x.param_patt.7d082e.1 [concrete]
// CHECK:STDOUT:   %inst.splice_block: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.7f8: %pattern_type.9ef = splice_block %x.var_patt.f1eaaa.2 [concrete = %x.var_patt.f1eaaa.1] {
// CHECK:STDOUT:       %x.param_patt.7d082e.2: %pattern_type.9ef = ref_param_pattern [concrete = %x.param_patt.7d082e.1]
// CHECK:STDOUT:       %x.var_patt.f1eaaa.2: %pattern_type.9ef = var_pattern %x.param_patt.7d082e.2 [concrete = %x.var_patt.f1eaaa.1]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %x.patt.db3: %pattern_type.9ef = wrapper_binding_pattern x, %x.var_patt.f1eaaa.1 [concrete]
// CHECK:STDOUT:   %inst.ref_param: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %x.param: ref %A = ref_param call_param0
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %F.specific_fn: <specific function> = specific_function %F, @F(%.cbf) [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Form = %Core.Form
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Form: type = import_ref Core//prelude/types/form, Form, loaded [concrete = Core.Form]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .A = %A.decl
// CHECK:STDOUT:     .F = %F.decl
// CHECK:STDOUT:     .G = %G.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %A.decl: type = class_decl @A [concrete = constants.%A] {} {}
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %Fm.patt.loc8_16.1: %pattern_type.13f = symbolic_binding_pattern Fm, 0 [symbolic = %Fm.patt.loc8_16.2 (constants.%Fm.patt)]
// CHECK:STDOUT:     %.loc8_37.2: @F.%pattern_type (%pattern_type.a11) = splice_inst %.loc8_37.3 [template = %.loc8_37.4 (constants.%.4fcc0c.1)]
// CHECK:STDOUT:     %x.patt.loc8_37.1: @F.%pattern_type (%pattern_type.a11) = wrapper_binding_pattern x, %.loc8_37.2 [template = %x.patt.loc8_37.2 (constants.%x.patt.a6f305.1)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc8_22: type = splice_block %Form.ref [concrete = Core.Form] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Form.ref: type = name_ref Form, imports.%Core.Form [concrete = Core.Form]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Fm.loc8_16.2: Core.Form = symbolic_binding Fm, 0 [symbolic = %Fm.loc8_16.1 (constants.%Fm)]
// CHECK:STDOUT:     %.loc8_37.1: @F.%.loc8_40.1 (%.1ec) = splice_inst %.loc8_37.5 [template = %.loc8_37.6 (constants.%.621b4d.1)]
// CHECK:STDOUT:     %.loc8_40.2: Core.Form = splice_block %Fm.ref [symbolic = %Fm.loc8_16.1 (constants.%Fm)] {
// CHECK:STDOUT:       %Fm.ref: Core.Form = name_ref Fm, %Fm.loc8_16.2 [symbolic = %Fm.loc8_16.1 (constants.%Fm)]
// CHECK:STDOUT:       %.loc8_40.3: type = type_component_of %Fm.ref [symbolic = %.loc8_40.1 (constants.%.1ec)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @F.%.loc8_40.1 (%.1ec) = wrapper_binding x, %.loc8_37.1
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.8a5 = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.8a5 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %p.param: %ptr.d43 = value_param call_param0
// CHECK:STDOUT:     %.loc36_10: type = splice_block %ptr [concrete = constants.%ptr.d43] {
// CHECK:STDOUT:       %A.ref.loc36_9: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:       %ptr: type = ptr_type %A.ref.loc36_9 [concrete = constants.%ptr.d43]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.d43 = wrapper_binding p, %p.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @A {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%A
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%Fm.loc8_16.2: Core.Form) {
// CHECK:STDOUT:   %Fm.patt.loc8_16.2: %pattern_type.13f = symbolic_binding_pattern Fm, 0 [symbolic = %Fm.patt.loc8_16.2 (constants.%Fm.patt)]
// CHECK:STDOUT:   %Fm.loc8_16.1: Core.Form = symbolic_binding Fm, 0 [symbolic = %Fm.loc8_16.1 (constants.%Fm)]
// CHECK:STDOUT:   %.loc8_40.1: type = type_component_of %Fm.loc8_16.1 [symbolic = %.loc8_40.1 (constants.%.1ec)]
// CHECK:STDOUT:   %.loc8_37.3: <instruction> = form_param_pattern_action %Fm.ref, x [template]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %.loc8_40.1 [symbolic = %pattern_type (constants.%pattern_type.a11)]
// CHECK:STDOUT:   %.loc8_37.4: @F.%pattern_type (%pattern_type.a11) = splice_inst %.loc8_37.3 [template = %.loc8_37.4 (constants.%.4fcc0c.1)]
// CHECK:STDOUT:   %x.patt.loc8_37.2: @F.%pattern_type (%pattern_type.a11) = wrapper_binding_pattern x, %.loc8_37.4 [template = %x.patt.loc8_37.2 (constants.%x.patt.a6f305.1)]
// CHECK:STDOUT:   %.loc8_37.5: <instruction> = callee_pattern_match_action %.loc8_37.4, call_param0 [template]
// CHECK:STDOUT:   %.loc8_37.6: @F.%.loc8_40.1 (%.1ec) = splice_inst %.loc8_37.5 [template = %.loc8_37.6 (constants.%.621b4d.1)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %.loc8_40.1 [symbolic = %require_complete (constants.%require_complete.399)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%.loc8_37.1: @F.%.loc8_40.1 (%.1ec)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G(%p.param: %ptr.d43) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %F.type = name_ref F, file.%F.decl [concrete = constants.%F]
// CHECK:STDOUT:   %A.ref.loc36_26: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:   %.loc36_22: Core.Form = init_form %A.ref.loc36_26 [concrete = constants.%.cbf]
// CHECK:STDOUT:   %p.ref: %ptr.d43 = name_ref p, %p
// CHECK:STDOUT:   %.loc36_30.1: ref %A = deref %p.ref
// CHECK:STDOUT:   %F.specific_fn: <specific function> = specific_function %F.ref, @F(constants.%.cbf) [concrete = constants.%F.specific_fn]
// CHECK:STDOUT:   %.loc36_30.2: %A = acquire_value %.loc36_30.1
// CHECK:STDOUT:   %x.var: ref %A = var_storage constants.%x.var_patt.f1eaaa.1
// CHECK:STDOUT:   assign <error>, <error>
// CHECK:STDOUT:   %F.call: init %empty_tuple.type = call %F.specific_fn(<error>)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%Fm) {
// CHECK:STDOUT:   %Fm.patt.loc8_16.2 => constants.%Fm.patt
// CHECK:STDOUT:   %Fm.loc8_16.1 => constants.%Fm
// CHECK:STDOUT:   %.loc8_40.1 => constants.%.1ec
// CHECK:STDOUT:   %.loc8_37.3 => constants.%.922
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.a11
// CHECK:STDOUT:   %.loc8_37.4 => constants.%.4fcc0c.2
// CHECK:STDOUT:   %x.patt.loc8_37.2 => constants.%x.patt.a6f305.2
// CHECK:STDOUT:   %.loc8_37.5 => constants.%.0c9
// CHECK:STDOUT:   %.loc8_37.6 => constants.%.621b4d.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%.cbf) {
// CHECK:STDOUT:   %Fm.patt.loc8_16.2 => constants.%Fm.patt
// CHECK:STDOUT:   %Fm.loc8_16.1 => constants.%.cbf
// CHECK:STDOUT:   %.loc8_40.1 => constants.%A
// CHECK:STDOUT:   %.loc8_37.3 => constants.%inst.splice_block
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.9ef
// CHECK:STDOUT:   %.loc8_37.4 => constants.%x.var_patt.f1eaaa.1
// CHECK:STDOUT:   %x.patt.loc8_37.2 => constants.%x.patt.db3
// CHECK:STDOUT:   %.loc8_37.5 => constants.%inst.ref_param
// CHECK:STDOUT:   %.loc8_37.6 => <not constant>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- abstract_ref_and_val_form_param.carbon = $abstract_ref_and_val_form_param
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Abstract: type = class_type @Abstract [concrete]
// CHECK:STDOUT:   %.d00: Core.Form = ref_form %Abstract [concrete]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Abstract [concrete]
// CHECK:STDOUT:   %self.param_patt: %pattern_type = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt: %pattern_type = wrapper_binding_pattern self, %self.param_patt [concrete]
// CHECK:STDOUT:   %Abstract.G.type: type = fn_type @Abstract.G [concrete]
// CHECK:STDOUT:   %Abstract.G: %Abstract.G.type = struct_value () [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %.283: Core.Form = value_form %Abstract [concrete]
// CHECK:STDOUT:   %x.param_patt: %pattern_type = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt: %pattern_type = wrapper_binding_pattern x, %x.param_patt [concrete]
// CHECK:STDOUT:   %y.param_patt: %pattern_type = ref_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt: %pattern_type = wrapper_binding_pattern y, %y.param_patt [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Abstract = %Abstract.decl
// CHECK:STDOUT:     .F = %F.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Abstract.decl: type = class_decl @Abstract [concrete = constants.%Abstract] {} {}
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %x.param_patt: %pattern_type = value_param_pattern [concrete = constants.%x.param_patt]
// CHECK:STDOUT:     %x.patt: %pattern_type = wrapper_binding_pattern x, %x.param_patt [concrete = constants.%x.patt]
// CHECK:STDOUT:     %y.param_patt: %pattern_type = ref_param_pattern [concrete = constants.%y.param_patt]
// CHECK:STDOUT:     %y.patt: %pattern_type = wrapper_binding_pattern y, %y.param_patt [concrete = constants.%y.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %x.param: %Abstract = value_param call_param0
// CHECK:STDOUT:     %.loc7_22.1: Core.Form = splice_block %.loc7_22.2 [concrete = constants.%.283] {
// CHECK:STDOUT:       %Abstract.ref.loc7_26: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:       %.loc7_22.2: Core.Form = value_form %Abstract.ref.loc7_26 [concrete = constants.%.283]
// CHECK:STDOUT:       %.loc7_22.3: type = type_component_of %.loc7_22.2 [concrete = constants.%Abstract]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: %Abstract = wrapper_binding x, %x.param
// CHECK:STDOUT:     %y.param: ref %Abstract = ref_param call_param1
// CHECK:STDOUT:     %.loc7_53.1: Core.Form = splice_block %.loc7_53.2 [concrete = constants.%.d00] {
// CHECK:STDOUT:       %Abstract.ref.loc7_57: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:       %.loc7_53.2: Core.Form = ref_form %Abstract.ref.loc7_57 [concrete = constants.%.d00]
// CHECK:STDOUT:       %.loc7_53.3: type = type_component_of %.loc7_53.2 [concrete = constants.%Abstract]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %y: ref %Abstract = wrapper_binding y, %y.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Abstract {
// CHECK:STDOUT:   %Abstract.G.decl: %Abstract.G.type = fn_decl @Abstract.G [concrete = constants.%Abstract.G] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type = ref_param_pattern [concrete = constants.%self.param_patt]
// CHECK:STDOUT:     %self.patt: %pattern_type = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %Abstract = ref_param call_param0
// CHECK:STDOUT:     %.loc4_20.1: Core.Form = splice_block %.loc4_20.2 [concrete = constants.%.d00] {
// CHECK:STDOUT:       %Self.ref: type = name_ref Self, constants.%Abstract [concrete = constants.%Abstract]
// CHECK:STDOUT:       %.loc4_20.2: Core.Form = ref_form %Self.ref [concrete = constants.%.d00]
// CHECK:STDOUT:       %.loc4_20.3: type = type_component_of %.loc4_20.2 [concrete = constants.%Abstract]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %self: ref %Abstract = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Abstract
// CHECK:STDOUT:   .G = %Abstract.G.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Abstract.G(%self.param: ref %Abstract);
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%x.param: %Abstract, %y.param: ref %Abstract) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- abstract_let.carbon = $abstract_let
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Abstract: type = class_type @Abstract [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Abstract [concrete]
// CHECK:STDOUT:   %a.param_patt: %pattern_type = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type = wrapper_binding_pattern a, %a.param_patt [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %l.patt: %pattern_type = value_binding_pattern l [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Abstract = %Abstract.decl
// CHECK:STDOUT:     .F = %F.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Abstract.decl: type = class_decl @Abstract [concrete = constants.%Abstract] {} {}
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type = value_param_pattern [concrete = constants.%a.param_patt]
// CHECK:STDOUT:     %a.patt: %pattern_type = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %a.param: %Abstract = value_param call_param0
// CHECK:STDOUT:     %Abstract.ref.loc6: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:     %a: %Abstract = wrapper_binding a, %a.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Abstract {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Abstract
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: %Abstract) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Abstract = name_ref a, %a
// CHECK:STDOUT:   %Abstract.ref.loc7: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:   %l: %Abstract = wrapper_binding l, %a.ref
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %l.patt: %pattern_type = value_binding_pattern l [concrete = constants.%l.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_abstract_adapter.carbon = $fail_abstract_adapter
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Abstract: type = class_type @Abstract [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %Adapter: type = class_type @Adapter [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Abstract = %Abstract.decl
// CHECK:STDOUT:     .Adapter = %Adapter.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Abstract.decl: type = class_decl @Abstract [concrete = constants.%Abstract] {} {}
// CHECK:STDOUT:   %Adapter.decl: type = class_decl @Adapter [concrete = constants.%Adapter] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Abstract {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Abstract
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Adapter {
// CHECK:STDOUT:   %Abstract.ref: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:   adapt_decl <error>, false [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness <error> [concrete = <error>]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Adapter
// CHECK:STDOUT:   .Abstract = <poisoned>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- define_and_call_abstract_param.carbon = $define_and_call_abstract_param
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Abstract: type = class_type @Abstract [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Abstract [concrete]
// CHECK:STDOUT:   %a.param_patt: %pattern_type = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type = wrapper_binding_pattern a, %a.param_patt [concrete]
// CHECK:STDOUT:   %Param.type: type = fn_type @Param [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Param: %Param.type = struct_value () [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %Call.type: type = fn_type @Call [concrete]
// CHECK:STDOUT:   %Call: %Call.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Abstract = %Abstract.decl
// CHECK:STDOUT:     .Param = %Param.decl
// CHECK:STDOUT:     .Call = %Call.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Abstract.decl: type = class_decl @Abstract [concrete = constants.%Abstract] {} {}
// CHECK:STDOUT:   %Param.decl: %Param.type = fn_decl @Param [concrete = constants.%Param] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type = value_param_pattern [concrete = constants.%a.param_patt]
// CHECK:STDOUT:     %a.patt: %pattern_type = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %a.param: %Abstract = value_param call_param0
// CHECK:STDOUT:     %Abstract.ref: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:     %a: %Abstract = wrapper_binding a, %a.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Call.decl: %Call.type = fn_decl @Call [concrete = constants.%Call] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %p.param: %Abstract = value_param call_param0
// CHECK:STDOUT:     %Abstract.ref: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:     %p: %Abstract = wrapper_binding p, %p.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Abstract {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Abstract
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Param(%a.param: %Abstract);
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%p.param: %Abstract) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Param.ref: %Param.type = name_ref Param, file.%Param.decl [concrete = constants.%Param]
// CHECK:STDOUT:   %p.ref: %Abstract = name_ref p, %p
// CHECK:STDOUT:   %Param.call: init %empty_tuple.type = call %Param.ref(%p.ref)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- return_nonabstract_derived.carbon = $return_nonabstract_derived
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Abstract: type = class_type @Abstract [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %Derived.elem.ce6: type = unbound_element_type %Derived, %Abstract [concrete]
// CHECK:STDOUT:   %empty_struct.a40: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %Derived.elem.1ef: type = unbound_element_type %Derived, %empty_struct_type [concrete]
// CHECK:STDOUT:   %struct_type.base.d.008: type = struct_type {.base: %Abstract, .d: %empty_struct_type} [concrete]
// CHECK:STDOUT:   %complete_type.3c7: <witness> = complete_type_witness %struct_type.base.d.008 [concrete]
// CHECK:STDOUT:   %.3c6: Core.Form = init_form %Derived [concrete]
// CHECK:STDOUT:   %pattern_type.746: type = pattern_type %Derived [concrete]
// CHECK:STDOUT:   %return.param_patt: %pattern_type.746 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt: %pattern_type.746 = return_slot_pattern %return.param_patt, %Derived [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.base.d.e0f: type = struct_type {.base: %empty_struct_type, .d: %empty_struct_type} [concrete]
// CHECK:STDOUT:   %struct: %struct_type.base.d.e0f = struct_value (%empty_struct.a40, %empty_struct.a40) [concrete]
// CHECK:STDOUT:   %.79f: type = partial_type %Abstract [concrete]
// CHECK:STDOUT:   %empty_struct.5e0: %.79f = struct_value () [concrete]
// CHECK:STDOUT:   %Abstract.val: %Abstract = struct_value () [concrete]
// CHECK:STDOUT:   %Derived.val: %Derived = struct_value (%Abstract.val, %empty_struct.a40) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Abstract = %Abstract.decl
// CHECK:STDOUT:     .Derived = %Derived.decl
// CHECK:STDOUT:     .Make = %Make.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Abstract.decl: type = class_decl @Abstract [concrete = constants.%Abstract] {} {}
// CHECK:STDOUT:   %Derived.decl: type = class_decl @Derived [concrete = constants.%Derived] {} {}
// CHECK:STDOUT:   %Make.decl: %Make.type = fn_decl @Make [concrete = constants.%Make] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.746 = out_param_pattern [concrete = constants.%return.param_patt]
// CHECK:STDOUT:     %return.patt: %pattern_type.746 = return_slot_pattern %return.param_patt, %Derived.ref [concrete = constants.%return.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Derived.ref: type = name_ref Derived, file.%Derived.decl [concrete = constants.%Derived]
// CHECK:STDOUT:     %.loc12: Core.Form = init_form %Derived.ref [concrete = constants.%.3c6]
// CHECK:STDOUT:     %return.param: ref %Derived = out_param call_param0
// CHECK:STDOUT:     %return: ref %Derived = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Abstract {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Abstract
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Derived {
// CHECK:STDOUT:   %Abstract.ref: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:   %.loc7: %Derived.elem.ce6 = base_decl %Abstract.ref, element0 [concrete]
// CHECK:STDOUT:   %field_decl: %Derived.elem.1ef = field_decl d, element1, %.loc9_11.2 [concrete] in {
// CHECK:STDOUT:     %.loc9_11.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct.a40]
// CHECK:STDOUT:     %.loc9_11.2: type = converted %.loc9_11.1, constants.%empty_struct_type [concrete = constants.%empty_struct_type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.base.d.008 [concrete = constants.%complete_type.3c7]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Derived
// CHECK:STDOUT:   .Abstract = <poisoned>
// CHECK:STDOUT:   .base = %.loc7
// CHECK:STDOUT:   .d = %field_decl
// CHECK:STDOUT:   extend %Abstract.ref
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Make() -> out %return.param: %Derived {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc13_20.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct.a40]
// CHECK:STDOUT:   %.loc13_29.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct.a40]
// CHECK:STDOUT:   %.loc13_30.1: %struct_type.base.d.e0f = struct_literal (%.loc13_20.1, %.loc13_29.1) [concrete = constants.%struct]
// CHECK:STDOUT:   %.loc13_30.2: ref %.79f = class_element_access %return.param, element0
// CHECK:STDOUT:   %.loc13_20.2: init %.79f to %.loc13_30.2 = class_init () [concrete = constants.%empty_struct.5e0]
// CHECK:STDOUT:   %.loc13_30.3: init %.79f = converted %.loc13_20.1, %.loc13_20.2 [concrete = constants.%empty_struct.5e0]
// CHECK:STDOUT:   %.loc13_30.4: init %Abstract = as_compatible %.loc13_30.3 [concrete = constants.%Abstract.val]
// CHECK:STDOUT:   %.loc13_30.5: ref %empty_struct_type = class_element_access %return.param, element1
// CHECK:STDOUT:   %.loc13_29.2: init %empty_struct_type to %.loc13_30.5 = struct_init () [concrete = constants.%empty_struct.a40]
// CHECK:STDOUT:   %.loc13_30.6: init %empty_struct_type = converted %.loc13_29.1, %.loc13_29.2 [concrete = constants.%empty_struct.a40]
// CHECK:STDOUT:   %.loc13_30.7: init %empty_struct_type to %.loc13_30.5 = in_place_init %.loc13_30.6 [concrete = constants.%empty_struct.a40]
// CHECK:STDOUT:   %.loc13_30.8: init %Derived to %return.param = class_init (%.loc13_30.4, %.loc13_30.7) [concrete = constants.%Derived.val]
// CHECK:STDOUT:   %.loc13_31: init %Derived = converted %.loc13_30.1, %.loc13_30.8 [concrete = constants.%Derived.val]
// CHECK:STDOUT:   return %.loc13_31 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_return_abstract.carbon = $fail_return_abstract
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Abstract: type = class_type @Abstract [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %Derived.elem.ce6: type = unbound_element_type %Derived, %Abstract [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %Derived.elem.1ef: type = unbound_element_type %Derived, %empty_struct_type [concrete]
// CHECK:STDOUT:   %struct_type.base.d: type = struct_type {.base: %Abstract, .d: %empty_struct_type} [concrete]
// CHECK:STDOUT:   %complete_type.3c7: <witness> = complete_type_witness %struct_type.base.d [concrete]
// CHECK:STDOUT:   %pattern_type.169: type = pattern_type %Abstract [concrete]
// CHECK:STDOUT:   %a.param_patt: %pattern_type.169 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type.169 = wrapper_binding_pattern a, %a.param_patt [concrete]
// CHECK:STDOUT:   %.749: Core.Form = init_form %Abstract [concrete]
// CHECK:STDOUT:   %return.param_patt: %pattern_type.169 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt: %pattern_type.169 = return_slot_pattern %return.param_patt, %Abstract [concrete]
// CHECK:STDOUT:   %Return.type: type = fn_type @Return [concrete]
// CHECK:STDOUT:   %Return: %Return.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Abstract = %Abstract.decl
// CHECK:STDOUT:     .Derived = %Derived.decl
// CHECK:STDOUT:     .Return = %Return.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Abstract.decl: type = class_decl @Abstract [concrete = constants.%Abstract] {} {}
// CHECK:STDOUT:   %Derived.decl: type = class_decl @Derived [concrete = constants.%Derived] {} {}
// CHECK:STDOUT:   %Return.decl: %Return.type = fn_decl @Return [concrete = constants.%Return] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.169 = value_param_pattern [concrete = constants.%a.param_patt]
// CHECK:STDOUT:     %a.patt: %pattern_type.169 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.169 = out_param_pattern [concrete = constants.%return.param_patt]
// CHECK:STDOUT:     %return.patt: %pattern_type.169 = return_slot_pattern %return.param_patt, %Abstract.ref.loc23_27 [concrete = constants.%return.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Abstract.ref.loc23_27: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:     %.loc23: Core.Form = init_form %Abstract.ref.loc23_27 [concrete = constants.%.749]
// CHECK:STDOUT:     %a.param: %Abstract = value_param call_param0
// CHECK:STDOUT:     %Abstract.ref.loc23_14: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:     %a: %Abstract = wrapper_binding a, %a.param
// CHECK:STDOUT:     %return.param: ref %Abstract = out_param call_param1
// CHECK:STDOUT:     %return: ref %Abstract = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Abstract {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Abstract
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Derived {
// CHECK:STDOUT:   %Abstract.ref: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:   %.loc7: %Derived.elem.ce6 = base_decl %Abstract.ref, element0 [concrete]
// CHECK:STDOUT:   %field_decl: %Derived.elem.1ef = field_decl d, element1, %.loc9_11.2 [concrete] in {
// CHECK:STDOUT:     %.loc9_11.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %.loc9_11.2: type = converted %.loc9_11.1, constants.%empty_struct_type [concrete = constants.%empty_struct_type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.base.d [concrete = constants.%complete_type.3c7]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Derived
// CHECK:STDOUT:   .Abstract = <poisoned>
// CHECK:STDOUT:   .base = %.loc7
// CHECK:STDOUT:   .d = %field_decl
// CHECK:STDOUT:   extend %Abstract.ref
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Return(%a.param: %Abstract) -> out %return.param: %Abstract {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Abstract = name_ref a, %a
// CHECK:STDOUT:   return <error>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- access_abstract_subobject.carbon = $access_abstract_subobject
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Abstract: type = class_type @Abstract [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.a96: type = pattern_type %empty_struct_type [concrete]
// CHECK:STDOUT:   %Abstract.elem: type = unbound_element_type %Abstract, %empty_struct_type [concrete]
// CHECK:STDOUT:   %struct_type.a.225: type = struct_type {.a: %empty_struct_type} [concrete]
// CHECK:STDOUT:   %complete_type.8c6: <witness> = complete_type_witness %struct_type.a.225 [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %Derived.elem.ce6: type = unbound_element_type %Derived, %Abstract [concrete]
// CHECK:STDOUT:   %Derived.elem.1ef: type = unbound_element_type %Derived, %empty_struct_type [concrete]
// CHECK:STDOUT:   %struct_type.base.d.008: type = struct_type {.base: %Abstract, .d: %empty_struct_type} [concrete]
// CHECK:STDOUT:   %complete_type.3c7: <witness> = complete_type_witness %struct_type.base.d.008 [concrete]
// CHECK:STDOUT:   %pattern_type.746: type = pattern_type %Derived [concrete]
// CHECK:STDOUT:   %d.param_patt: %pattern_type.746 = value_param_pattern [concrete]
// CHECK:STDOUT:   %d.patt: %pattern_type.746 = wrapper_binding_pattern d, %d.param_patt [concrete]
// CHECK:STDOUT:   %.469: Core.Form = init_form %empty_struct_type [concrete]
// CHECK:STDOUT:   %return.param_patt: %pattern_type.a96 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt: %pattern_type.a96 = return_slot_pattern %return.param_patt, %empty_struct_type [concrete]
// CHECK:STDOUT:   %AccessViaBase.type: type = fn_type @AccessViaBase [concrete]
// CHECK:STDOUT:   %AccessViaBase: %AccessViaBase.type = struct_value () [concrete]
// CHECK:STDOUT:   %Access.type: type = fn_type @Access [concrete]
// CHECK:STDOUT:   %Access: %Access.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Abstract = %Abstract.decl
// CHECK:STDOUT:     .Derived = %Derived.decl
// CHECK:STDOUT:     .AccessViaBase = %AccessViaBase.decl
// CHECK:STDOUT:     .Access = %Access.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Abstract.decl: type = class_decl @Abstract [concrete = constants.%Abstract] {} {}
// CHECK:STDOUT:   %Derived.decl: type = class_decl @Derived [concrete = constants.%Derived] {} {}
// CHECK:STDOUT:   %AccessViaBase.decl: %AccessViaBase.type = fn_decl @AccessViaBase [concrete = constants.%AccessViaBase] {
// CHECK:STDOUT:     %d.param_patt: %pattern_type.746 = value_param_pattern [concrete = constants.%d.param_patt]
// CHECK:STDOUT:     %d.patt: %pattern_type.746 = wrapper_binding_pattern d, %d.param_patt [concrete = constants.%d.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.a96 = out_param_pattern [concrete = constants.%return.param_patt]
// CHECK:STDOUT:     %return.patt: %pattern_type.a96 = return_slot_pattern %return.param_patt, %.loc13_34.2 [concrete = constants.%return.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc13_34.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %.loc13_34.2: type = converted %.loc13_34.1, constants.%empty_struct_type [concrete = constants.%empty_struct_type]
// CHECK:STDOUT:     %.loc13_34.3: Core.Form = init_form %.loc13_34.2 [concrete = constants.%.469]
// CHECK:STDOUT:     %d.param: %Derived = value_param call_param0
// CHECK:STDOUT:     %Derived.ref: type = name_ref Derived, file.%Derived.decl [concrete = constants.%Derived]
// CHECK:STDOUT:     %d: %Derived = wrapper_binding d, %d.param
// CHECK:STDOUT:     %return.param: ref %empty_struct_type = out_param call_param1
// CHECK:STDOUT:     %return: ref %empty_struct_type = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Access.decl: %Access.type = fn_decl @Access [concrete = constants.%Access] {
// CHECK:STDOUT:     %d.param_patt: %pattern_type.746 = value_param_pattern [concrete = constants.%d.param_patt]
// CHECK:STDOUT:     %d.patt: %pattern_type.746 = wrapper_binding_pattern d, %d.param_patt [concrete = constants.%d.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.a96 = out_param_pattern [concrete = constants.%return.param_patt]
// CHECK:STDOUT:     %return.patt: %pattern_type.a96 = return_slot_pattern %return.param_patt, %.loc17_27.2 [concrete = constants.%return.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc17_27.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %.loc17_27.2: type = converted %.loc17_27.1, constants.%empty_struct_type [concrete = constants.%empty_struct_type]
// CHECK:STDOUT:     %.loc17_27.3: Core.Form = init_form %.loc17_27.2 [concrete = constants.%.469]
// CHECK:STDOUT:     %d.param: %Derived = value_param call_param0
// CHECK:STDOUT:     %Derived.ref: type = name_ref Derived, file.%Derived.decl [concrete = constants.%Derived]
// CHECK:STDOUT:     %d: %Derived = wrapper_binding d, %d.param
// CHECK:STDOUT:     %return.param: ref %empty_struct_type = out_param call_param1
// CHECK:STDOUT:     %return: ref %empty_struct_type = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Abstract {
// CHECK:STDOUT:   %field_decl: %Abstract.elem = field_decl a, element0, %.loc4_11.2 [concrete] in {
// CHECK:STDOUT:     %.loc4_11.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %.loc4_11.2: type = converted %.loc4_11.1, constants.%empty_struct_type [concrete = constants.%empty_struct_type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.a.225 [concrete = constants.%complete_type.8c6]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Abstract
// CHECK:STDOUT:   .a = %field_decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Derived {
// CHECK:STDOUT:   %Abstract.ref: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:   %.loc8: %Derived.elem.ce6 = base_decl %Abstract.ref, element0 [concrete]
// CHECK:STDOUT:   %field_decl: %Derived.elem.1ef = field_decl d, element1, %.loc10_11.2 [concrete] in {
// CHECK:STDOUT:     %.loc10_11.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %.loc10_11.2: type = converted %.loc10_11.1, constants.%empty_struct_type [concrete = constants.%empty_struct_type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.base.d.008 [concrete = constants.%complete_type.3c7]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Derived
// CHECK:STDOUT:   .Abstract = <poisoned>
// CHECK:STDOUT:   .base = %.loc8
// CHECK:STDOUT:   .d = %field_decl
// CHECK:STDOUT:   .a = <poisoned>
// CHECK:STDOUT:   extend %Abstract.ref
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @AccessViaBase(%d.param: %Derived) -> out %return.param: %empty_struct_type {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %d.ref: %Derived = name_ref d, %d
// CHECK:STDOUT:   %base.ref: %Derived.elem.ce6 = name_ref base, @Derived.%.loc8 [concrete = @Derived.%.loc8]
// CHECK:STDOUT:   %.loc14_11.1: ref %Abstract = class_element_access %d.ref, element0
// CHECK:STDOUT:   %.loc14_11.2: %Abstract = acquire_value %.loc14_11.1
// CHECK:STDOUT:   %a.ref: %Abstract.elem = name_ref a, @Abstract.%field_decl [concrete = @Abstract.%field_decl]
// CHECK:STDOUT:   %.loc14_16.1: ref %empty_struct_type = class_element_access %.loc14_11.2, element0
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc14_16.2: %empty_struct_type = converted %.loc14_16.1, %empty_struct [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc14_16.3: init %empty_struct_type = struct_init () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc14_18: init %empty_struct_type = converted %.loc14_16.2, %.loc14_16.3 [concrete = constants.%empty_struct]
// CHECK:STDOUT:   return %.loc14_18
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Access(%d.param: %Derived) -> out %return.param: %empty_struct_type {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %d.ref: %Derived = name_ref d, %d
// CHECK:STDOUT:   %a.ref: %Abstract.elem = name_ref a, @Abstract.%field_decl [concrete = @Abstract.%field_decl]
// CHECK:STDOUT:   %.loc18_11.1: ref %Abstract = class_element_access %d.ref, element0
// CHECK:STDOUT:   %.loc18_11.2: ref %Abstract = converted %d.ref, %.loc18_11.1
// CHECK:STDOUT:   %.loc18_11.3: ref %empty_struct_type = class_element_access %.loc18_11.2, element0
// CHECK:STDOUT:   %.loc18_11.4: init %empty_struct_type = struct_init () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc18_13: init %empty_struct_type = converted %.loc18_11.3, %.loc18_11.4 [concrete = constants.%empty_struct]
// CHECK:STDOUT:   return %.loc18_13
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_abstract_let_temporary_struct_literal.carbon = $fail_abstract_let_temporary_struct_literal
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Abstract: type = class_type @Abstract [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.169: type = pattern_type %Abstract [concrete]
// CHECK:STDOUT:   %l.patt: %pattern_type.169 = value_binding_pattern l [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %Abstract.val: %Abstract = struct_value () [concrete]
// CHECK:STDOUT:   %.69a: ref %Abstract = temporary invalid, %Abstract.val [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Abstract = %Abstract.decl
// CHECK:STDOUT:     .F = %F.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Abstract.decl: type = class_decl @Abstract [concrete = constants.%Abstract] {} {}
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Abstract {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Abstract
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc29_29.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc29_29.2: ref %Abstract = temporary_storage
// CHECK:STDOUT:   %.loc29_29.3: init %Abstract to %.loc29_29.2 = class_init () [concrete = constants.%Abstract.val]
// CHECK:STDOUT:   %.loc29_29.4: init %Abstract = converted %.loc29_29.1, %.loc29_29.3 [concrete = constants.%Abstract.val]
// CHECK:STDOUT:   %.loc29_29.5: ref %Abstract = temporary %.loc29_29.2, %.loc29_29.4 [concrete = constants.%.69a]
// CHECK:STDOUT:   %.loc29_29.6: %Abstract = acquire_value %.loc29_29.5 [concrete = constants.%Abstract.val]
// CHECK:STDOUT:   %Abstract.ref: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:   %l: %Abstract = wrapper_binding l, %.loc29_29.6
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %l.patt: %pattern_type.169 = value_binding_pattern l [concrete = constants.%l.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- abstract_let_temporary.carbon = $abstract_let_temporary
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Abstract: type = class_type @Abstract [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %Derived.elem: type = unbound_element_type %Derived, %Abstract [concrete]
// CHECK:STDOUT:   %struct_type.base.285: type = struct_type {.base: %Abstract} [concrete]
// CHECK:STDOUT:   %complete_type.7ce: <witness> = complete_type_witness %struct_type.base.285 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.169: type = pattern_type %Abstract [concrete]
// CHECK:STDOUT:   %l.patt: %pattern_type.169 = value_binding_pattern l [concrete]
// CHECK:STDOUT:   %empty_struct.a40: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.base.f5e: type = struct_type {.base: %empty_struct_type} [concrete]
// CHECK:STDOUT:   %struct: %struct_type.base.f5e = struct_value (%empty_struct.a40) [concrete]
// CHECK:STDOUT:   %.79f: type = partial_type %Abstract [concrete]
// CHECK:STDOUT:   %empty_struct.5e0: %.79f = struct_value () [concrete]
// CHECK:STDOUT:   %Abstract.val: %Abstract = struct_value () [concrete]
// CHECK:STDOUT:   %Derived.val: %Derived = struct_value (%Abstract.val) [concrete]
// CHECK:STDOUT:   %.521: ref %Derived = temporary invalid, %Derived.val [concrete]
// CHECK:STDOUT:   %.5d3: ref %Abstract = class_element_access %.521, element0 [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Abstract = %Abstract.decl
// CHECK:STDOUT:     .Derived = %Derived.decl
// CHECK:STDOUT:     .F = %F.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Abstract.decl: type = class_decl @Abstract [concrete = constants.%Abstract] {} {}
// CHECK:STDOUT:   %Derived.decl: type = class_decl @Derived [concrete = constants.%Derived] {} {}
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Abstract {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Abstract
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Derived {
// CHECK:STDOUT:   %Abstract.ref: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:   %.loc7: %Derived.elem = base_decl %Abstract.ref, element0 [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.base.285 [concrete = constants.%complete_type.7ce]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Derived
// CHECK:STDOUT:   .Abstract = <poisoned>
// CHECK:STDOUT:   .base = %.loc7
// CHECK:STDOUT:   extend %Abstract.ref
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc11_38.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct.a40]
// CHECK:STDOUT:   %.loc11_39.1: %struct_type.base.f5e = struct_literal (%.loc11_38.1) [concrete = constants.%struct]
// CHECK:STDOUT:   %Derived.ref: type = name_ref Derived, file.%Derived.decl [concrete = constants.%Derived]
// CHECK:STDOUT:   %.loc11_39.2: ref %Derived = temporary_storage
// CHECK:STDOUT:   %.loc11_39.3: ref %.79f = class_element_access %.loc11_39.2, element0
// CHECK:STDOUT:   %.loc11_38.2: init %.79f to %.loc11_39.3 = class_init () [concrete = constants.%empty_struct.5e0]
// CHECK:STDOUT:   %.loc11_39.4: init %.79f = converted %.loc11_38.1, %.loc11_38.2 [concrete = constants.%empty_struct.5e0]
// CHECK:STDOUT:   %.loc11_39.5: init %Abstract = as_compatible %.loc11_39.4 [concrete = constants.%Abstract.val]
// CHECK:STDOUT:   %.loc11_39.6: init %Derived to %.loc11_39.2 = class_init (%.loc11_39.5) [concrete = constants.%Derived.val]
// CHECK:STDOUT:   %.loc11_41.1: init %Derived = converted %.loc11_39.1, %.loc11_39.6 [concrete = constants.%Derived.val]
// CHECK:STDOUT:   %.loc11_41.2: ref %Derived = temporary %.loc11_39.2, %.loc11_41.1 [concrete = constants.%.521]
// CHECK:STDOUT:   %.loc11_41.3: ref %Abstract = class_element_access %.loc11_41.2, element0 [concrete = constants.%.5d3]
// CHECK:STDOUT:   %.loc11_41.4: ref %Abstract = converted %.loc11_41.1, %.loc11_41.3 [concrete = constants.%.5d3]
// CHECK:STDOUT:   %.loc11_41.5: %Abstract = acquire_value %.loc11_41.4 [concrete = constants.%Abstract.val]
// CHECK:STDOUT:   %Abstract.ref: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:   %l: %Abstract = wrapper_binding l, %.loc11_41.5
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %l.patt: %pattern_type.169 = value_binding_pattern l [concrete = constants.%l.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_41.1(%self.param: ref %.79f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_41.2(%self.param: ref %Derived) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_abstract_not_destroyable.carbon = $fail_abstract_not_destroyable
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Abstract: type = class_type @Abstract [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %Abstract.elem: type = unbound_element_type %Abstract, %empty_struct_type [concrete]
// CHECK:STDOUT:   %struct_type.a.225: type = struct_type {.a: %empty_struct_type} [concrete]
// CHECK:STDOUT:   %complete_type.8c6: <witness> = complete_type_witness %struct_type.a.225 [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %Derived.elem: type = unbound_element_type %Derived, %Abstract [concrete]
// CHECK:STDOUT:   %struct_type.base.285: type = struct_type {.base: %Abstract} [concrete]
// CHECK:STDOUT:   %complete_type.7ce: <witness> = complete_type_witness %struct_type.base.285 [concrete]
// CHECK:STDOUT:   %Types.type: type = fn_type @Types [concrete]
// CHECK:STDOUT:   %Types: %Types.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %.79f: type = partial_type %Abstract [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_11.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.471: %SubobjectDestroy.type = facet_value %.79f, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.fd2: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.471) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_11.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d9e: %SubobjectDestroy.type = facet_value %Derived, (%custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b5c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d9e) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e9f: %Destroy.type = facet_value %Derived, (%DestroyImpl.impl_witness.b5c, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c31: %Destroy.type = facet_value %.79f, (%DestroyImpl.impl_witness.fd2, %custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %pattern_type.169: type = pattern_type %Abstract [concrete]
// CHECK:STDOUT:   %a.param_patt: %pattern_type.169 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type.169 = wrapper_binding_pattern a, %a.param_patt [concrete]
// CHECK:STDOUT:   %Kill.type: type = fn_type @Kill [concrete]
// CHECK:STDOUT:   %Kill: %Kill.type = struct_value () [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Abstract = %Abstract.decl
// CHECK:STDOUT:     .Derived = %Derived.decl
// CHECK:STDOUT:     .Types = %Types.decl
// CHECK:STDOUT:     .Kill = %Kill.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Abstract.decl: type = class_decl @Abstract [concrete = constants.%Abstract] {} {}
// CHECK:STDOUT:   %Derived.decl: type = class_decl @Derived [concrete = constants.%Derived] {} {}
// CHECK:STDOUT:   %Types.decl: %Types.type = fn_decl @Types [concrete = constants.%Types] {} {}
// CHECK:STDOUT:   %Kill.decl: %Kill.type = fn_decl @Kill [concrete = constants.%Kill] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.169 = ref_param_pattern [concrete = constants.%a.param_patt]
// CHECK:STDOUT:     %a.patt: %pattern_type.169 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %a.param: ref %Abstract = ref_param call_param0
// CHECK:STDOUT:     %Abstract.ref: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:     %a: ref %Abstract = wrapper_binding a, %a.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Abstract {
// CHECK:STDOUT:   %field_decl: %Abstract.elem = field_decl a, element0, %.loc8_11.2 [concrete] in {
// CHECK:STDOUT:     %.loc8_11.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %.loc8_11.2: type = converted %.loc8_11.1, constants.%empty_struct_type [concrete = constants.%empty_struct_type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.a.225 [concrete = constants.%complete_type.8c6]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Abstract
// CHECK:STDOUT:   .a = %field_decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Derived {
// CHECK:STDOUT:   %Abstract.ref: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:   %.loc12: %Derived.elem = base_decl %Abstract.ref, element0 [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.base.285 [concrete = constants.%complete_type.7ce]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Derived
// CHECK:STDOUT:   .Abstract = <poisoned>
// CHECK:STDOUT:   .base = %.loc12
// CHECK:STDOUT:   extend %Abstract.ref
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Types() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Derived.ref: type = name_ref Derived, file.%Derived.decl [concrete = constants.%Derived]
// CHECK:STDOUT:   %Core.ref.loc16: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Destroy.ref.loc16: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Destroy.facet.loc16: %Destroy.type = facet_value %Derived.ref, (constants.%DestroyImpl.impl_witness.b5c, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet.e9f]
// CHECK:STDOUT:   %.loc16: %Destroy.type = converted %Derived.ref, %Destroy.facet.loc16 [concrete = constants.%Destroy.facet.e9f]
// CHECK:STDOUT:   %Abstract.ref.loc17: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:   %.loc17_3: type = partial_type %Abstract.ref.loc17 [concrete = constants.%.79f]
// CHECK:STDOUT:   %Core.ref.loc17: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Destroy.ref.loc17: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Destroy.facet.loc17: %Destroy.type = facet_value %.loc17_3, (constants.%DestroyImpl.impl_witness.fd2, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet.c31]
// CHECK:STDOUT:   %.loc17_20: %Destroy.type = converted %.loc17_3, %Destroy.facet.loc17 [concrete = constants.%Destroy.facet.c31]
// CHECK:STDOUT:   %Abstract.ref.loc26: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:   %Core.ref.loc26: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Destroy.ref.loc26: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_11.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_11.2(%self.param: ref %.79f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_11.3(%self.param: ref %Derived) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Kill(%a.param: ref %Abstract) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SelfDestruct.ref: %SelfDestruct.type = name_ref SelfDestruct, imports.%Core.SelfDestruct [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %a.ref: ref %Abstract = name_ref a, %a
// CHECK:STDOUT:   %.loc44: %Abstract = ref_tag %a.ref
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- derived_beside_unrelated_destroy_impl.carbon = $derived_beside_unrelated_destroy_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %Shape: type = class_type @Shape [concrete]
// CHECK:STDOUT:   %Square: type = class_type @Square [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %.53f: type = partial_type %Shape [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %.loc24_8.1: ref %Square = temporary_storage
// CHECK:STDOUT:   %Make.call: init %Square to %.loc24_8.1 = call %Make.ref()
// CHECK:STDOUT:   %.loc24_8.2: ref %Square = temporary %.loc24_8.1, %Make.call
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_8.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_8.2(%self.param: ref %.53f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_8.3(%self.param: ref %Square) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_destroy_impl_after_use.carbon = $fail_destroy_impl_after_use
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Shape: type = class_type @Shape [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %Shape.elem: type = unbound_element_type %Shape, %empty_struct_type [concrete]
// CHECK:STDOUT:   %struct_type.v.d7e: type = struct_type {.v: %empty_struct_type} [concrete]
// CHECK:STDOUT:   %complete_type.9de: <witness> = complete_type_witness %struct_type.v.d7e [concrete]
// CHECK:STDOUT:   %Square: type = class_type @Square [concrete]
// CHECK:STDOUT:   %Square.elem: type = unbound_element_type %Square, %Shape [concrete]
// CHECK:STDOUT:   %struct_type.base.175: type = struct_type {.base: %Shape} [concrete]
// CHECK:STDOUT:   %complete_type.1e3: <witness> = complete_type_witness %struct_type.base.175 [concrete]
// CHECK:STDOUT:   %.ccf: Core.Form = init_form %Square [concrete]
// CHECK:STDOUT:   %pattern_type.1f6: type = pattern_type %Square [concrete]
// CHECK:STDOUT:   %return.param_patt: %pattern_type.1f6 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt: %pattern_type.1f6 = return_slot_pattern %return.param_patt, %Square [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %.53f: type = partial_type %Shape [concrete]
// CHECK:STDOUT:   %.39e: <witness> = impl_self_witness %Shape, @DestroyImpl [symbolic_self]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.87e: <witness> = impl_witness @Shape.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.6e5: type = pattern_type %Shape [concrete]
// CHECK:STDOUT:   %self.param_patt.d7a: %pattern_type.6e5 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.756: %pattern_type.6e5 = wrapper_binding_pattern self, %self.param_patt.d7a [concrete]
// CHECK:STDOUT:   %Shape.as.DestroyImpl.impl.Op.type: type = fn_type @Shape.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %Shape.as.DestroyImpl.impl.Op: %Shape.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Shape = %Shape.decl
// CHECK:STDOUT:     .Square = %Square.decl
// CHECK:STDOUT:     .Make = %Make.decl
// CHECK:STDOUT:     .Use = %Use.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Shape.decl: type = class_decl @Shape [concrete = constants.%Shape] {} {}
// CHECK:STDOUT:   %Square.decl: type = class_decl @Square [concrete = constants.%Square] {} {}
// CHECK:STDOUT:   %Make.decl: %Make.type = fn_decl @Make [concrete = constants.%Make] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.1f6 = out_param_pattern [concrete = constants.%return.param_patt]
// CHECK:STDOUT:     %return.patt: %pattern_type.1f6 = return_slot_pattern %return.param_patt, %Square.ref [concrete = constants.%return.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Square.ref: type = name_ref Square, file.%Square.decl [concrete = constants.%Square]
// CHECK:STDOUT:     %.loc15: Core.Form = init_form %Square.ref [concrete = constants.%.ccf]
// CHECK:STDOUT:     %return.param: ref %Square = out_param call_param0
// CHECK:STDOUT:     %return: ref %Square = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Use.decl: %Use.type = fn_decl @Use [concrete = constants.%Use] {} {}
// CHECK:STDOUT:   impl_decl @Shape.as.DestroyImpl.impl [concrete] {} {
// CHECK:STDOUT:     %Shape.ref: type = name_ref Shape, file.%Shape.decl [concrete = constants.%Shape]
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %DestroyImpl.ref: type = name_ref DestroyImpl, imports.%Core.DestroyImpl [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc40: <witness> = impl_self_witness @Shape.as.DestroyImpl.impl.%Shape.ref, @DestroyImpl [symbolic_self = constants.%.39e]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @Shape.as.DestroyImpl.impl: %Shape.ref as %DestroyImpl.ref {
// CHECK:STDOUT:   %Shape.as.DestroyImpl.impl.Op.decl: %Shape.as.DestroyImpl.impl.Op.type = fn_decl @Shape.as.DestroyImpl.impl.Op [concrete = constants.%Shape.as.DestroyImpl.impl.Op] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.6e5 = ref_param_pattern [concrete = constants.%self.param_patt.d7a]
// CHECK:STDOUT:     %self.patt: %pattern_type.6e5 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.756]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %Shape = ref_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, @Shape.as.DestroyImpl.impl.%Shape.ref [concrete = constants.%Shape]
// CHECK:STDOUT:     %self: ref %Shape = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Shape.as.DestroyImpl.impl.Op.decl), @Shape.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness: <witness> = impl_witness %DestroyImpl.impl_witness_table [concrete = constants.%DestroyImpl.impl_witness.87e]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Op = %Shape.as.DestroyImpl.impl.Op.decl
// CHECK:STDOUT:   extend %DestroyImpl.ref
// CHECK:STDOUT:   witness = %DestroyImpl.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Shape {
// CHECK:STDOUT:   %field_decl: %Shape.elem = field_decl v, element0, %.loc8_11.2 [concrete] in {
// CHECK:STDOUT:     %.loc8_11.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %.loc8_11.2: type = converted %.loc8_11.1, constants.%empty_struct_type [concrete = constants.%empty_struct_type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.v.d7e [concrete = constants.%complete_type.9de]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Shape
// CHECK:STDOUT:   .v = %field_decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Square {
// CHECK:STDOUT:   %Shape.ref: type = name_ref Shape, file.%Shape.decl [concrete = constants.%Shape]
// CHECK:STDOUT:   %.loc12: %Square.elem = base_decl %Shape.ref, element0 [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.base.175 [concrete = constants.%complete_type.1e3]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Square
// CHECK:STDOUT:   .Shape = <poisoned>
// CHECK:STDOUT:   .base = %.loc12
// CHECK:STDOUT:   extend %Shape.ref
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Make() -> out %return.param: %Square;
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %.loc37_8.1: ref %Square = temporary_storage
// CHECK:STDOUT:   %Make.call: init %Square to %.loc37_8.1 = call %Make.ref()
// CHECK:STDOUT:   %.loc37_8.2: ref %Square = temporary %.loc37_8.1, %Make.call
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc37_8.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc37_8.2(%self.param: ref %.53f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc37_8.3(%self.param: ref %Square) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Shape.as.DestroyImpl.impl.Op(%self.param: ref %Shape) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- todo_impl_partial_as_destroy_impl.carbon = $todo_impl_partial_as_destroy_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Base.elem: type = unbound_element_type %Base, %empty_struct_type [concrete]
// CHECK:STDOUT:   %struct_type.b.347: type = struct_type {.b: %empty_struct_type} [concrete]
// CHECK:STDOUT:   %complete_type.66e: <witness> = complete_type_witness %struct_type.b.347 [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %.169: <witness> = impl_self_witness %Base, @DestroyImpl [symbolic_self]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.a58: <witness> = impl_witness @Base.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.912: type = pattern_type %Base [concrete]
// CHECK:STDOUT:   %self.param_patt.21c: %pattern_type.912 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.26b: %pattern_type.912 = wrapper_binding_pattern self, %self.param_patt.21c [concrete]
// CHECK:STDOUT:   %Base.as.DestroyImpl.impl.Op.type: type = fn_type @Base.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %Base.as.DestroyImpl.impl.Op: %Base.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %.edf: type = partial_type %Base [concrete]
// CHECK:STDOUT:   %.d26: <witness> = impl_self_witness %.edf, @DestroyImpl [symbolic_self]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.4bc: <witness> = impl_witness @.as.DestroyImpl.impl.3be.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.234: type = pattern_type %.edf [concrete]
// CHECK:STDOUT:   %self.param_patt.fb9: %pattern_type.234 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.6ac: %pattern_type.234 = wrapper_binding_pattern self, %self.param_patt.fb9 [concrete]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.type.97e: type = fn_type @.as.DestroyImpl.impl.Op.loc16 [concrete]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.921: %.as.DestroyImpl.impl.Op.type.97e = struct_value () [concrete]
// CHECK:STDOUT:   %Middle: type = class_type @Middle [concrete]
// CHECK:STDOUT:   %Middle.elem: type = unbound_element_type %Middle, %Base [concrete]
// CHECK:STDOUT:   %struct_type.base.cae: type = struct_type {.base: %Base} [concrete]
// CHECK:STDOUT:   %complete_type.c02: <witness> = complete_type_witness %struct_type.base.cae [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %Derived.elem: type = unbound_element_type %Derived, %Middle [concrete]
// CHECK:STDOUT:   %struct_type.base.669: type = struct_type {.base: %Middle} [concrete]
// CHECK:STDOUT:   %complete_type.f8b: <witness> = complete_type_witness %struct_type.base.669 [concrete]
// CHECK:STDOUT:   %.3c6: Core.Form = init_form %Derived [concrete]
// CHECK:STDOUT:   %pattern_type.746: type = pattern_type %Derived [concrete]
// CHECK:STDOUT:   %return.param_patt: %pattern_type.746 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt: %pattern_type.746 = return_slot_pattern %return.param_patt, %Derived [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %.547: type = partial_type %Middle [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc30_8.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc30_8.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.985: %Destroy.type = facet_value %Base, (%DestroyImpl.impl_witness.a58, %custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.43b: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.985) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.3e4: %SubobjectDestroy.type = facet_value %.547, (%custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc30_8.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.529: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.3e4) [concrete]
// CHECK:STDOUT:   %Destroy.facet.17b: %Destroy.type = facet_value %.547, (%DestroyImpl.impl_witness.529, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.5b7: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.17b) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d9e: %SubobjectDestroy.type = facet_value %Derived, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b5c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d9e) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e9f: %Destroy.type = facet_value %Derived, (%DestroyImpl.impl_witness.b5c, %custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.8b1: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.e9f) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Base = %Base.decl
// CHECK:STDOUT:     .Middle = %Middle.decl
// CHECK:STDOUT:     .Derived = %Derived.decl
// CHECK:STDOUT:     .Make = %Make.decl
// CHECK:STDOUT:     .Use = %Use.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Base.decl: type = class_decl @Base [concrete = constants.%Base] {} {}
// CHECK:STDOUT:   impl_decl @Base.as.DestroyImpl.impl [concrete] {} {
// CHECK:STDOUT:     %Base.ref: type = name_ref Base, file.%Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %DestroyImpl.ref: type = name_ref DestroyImpl, imports.%Core.DestroyImpl [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc11: <witness> = impl_self_witness @Base.as.DestroyImpl.impl.%Base.ref, @DestroyImpl [symbolic_self = constants.%.169]
// CHECK:STDOUT:   impl_decl @.as.DestroyImpl.impl.3be [concrete] {} {
// CHECK:STDOUT:     %Base.ref: type = name_ref Base, file.%Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:     %.loc15: type = partial_type %Base.ref [concrete = constants.%.edf]
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %DestroyImpl.ref: type = name_ref DestroyImpl, imports.%Core.DestroyImpl [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc15: <witness> = impl_self_witness @.as.DestroyImpl.impl.3be.%.loc15, @DestroyImpl [symbolic_self = constants.%.d26]
// CHECK:STDOUT:   %Middle.decl: type = class_decl @Middle [concrete = constants.%Middle] {} {}
// CHECK:STDOUT:   %Derived.decl: type = class_decl @Derived [concrete = constants.%Derived] {} {}
// CHECK:STDOUT:   %Make.decl: %Make.type = fn_decl @Make [concrete = constants.%Make] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.746 = out_param_pattern [concrete = constants.%return.param_patt]
// CHECK:STDOUT:     %return.patt: %pattern_type.746 = return_slot_pattern %return.param_patt, %Derived.ref [concrete = constants.%return.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Derived.ref: type = name_ref Derived, file.%Derived.decl [concrete = constants.%Derived]
// CHECK:STDOUT:     %.loc27: Core.Form = init_form %Derived.ref [concrete = constants.%.3c6]
// CHECK:STDOUT:     %return.param: ref %Derived = out_param call_param0
// CHECK:STDOUT:     %return: ref %Derived = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Use.decl: %Use.type = fn_decl @Use [concrete = constants.%Use] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @Base.as.DestroyImpl.impl: %Base.ref as %DestroyImpl.ref {
// CHECK:STDOUT:   %Base.as.DestroyImpl.impl.Op.decl: %Base.as.DestroyImpl.impl.Op.type = fn_decl @Base.as.DestroyImpl.impl.Op [concrete = constants.%Base.as.DestroyImpl.impl.Op] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.912 = ref_param_pattern [concrete = constants.%self.param_patt.21c]
// CHECK:STDOUT:     %self.patt: %pattern_type.912 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.26b]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %Base = ref_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, @Base.as.DestroyImpl.impl.%Base.ref [concrete = constants.%Base]
// CHECK:STDOUT:     %self: ref %Base = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Base.as.DestroyImpl.impl.Op.decl), @Base.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness: <witness> = impl_witness %DestroyImpl.impl_witness_table [concrete = constants.%DestroyImpl.impl_witness.a58]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Op = %Base.as.DestroyImpl.impl.Op.decl
// CHECK:STDOUT:   extend %DestroyImpl.ref
// CHECK:STDOUT:   witness = %DestroyImpl.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @.as.DestroyImpl.impl.3be: %.loc15 as %DestroyImpl.ref {
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.decl: %.as.DestroyImpl.impl.Op.type.97e = fn_decl @.as.DestroyImpl.impl.Op.loc16 [concrete = constants.%.as.DestroyImpl.impl.Op.921] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.234 = ref_param_pattern [concrete = constants.%self.param_patt.fb9]
// CHECK:STDOUT:     %self.patt: %pattern_type.234 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.6ac]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %.edf = ref_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, @.as.DestroyImpl.impl.3be.%.loc15 [concrete = constants.%.edf]
// CHECK:STDOUT:     %self: ref %.edf = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%.as.DestroyImpl.impl.Op.decl), @.as.DestroyImpl.impl.3be [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness: <witness> = impl_witness %DestroyImpl.impl_witness_table [concrete = constants.%DestroyImpl.impl_witness.4bc]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Op = %.as.DestroyImpl.impl.Op.decl
// CHECK:STDOUT:   extend %DestroyImpl.ref
// CHECK:STDOUT:   witness = %DestroyImpl.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Base {
// CHECK:STDOUT:   %field_decl: %Base.elem = field_decl b, element0, %.loc8_11.2 [concrete] in {
// CHECK:STDOUT:     %.loc8_11.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %.loc8_11.2: type = converted %.loc8_11.1, constants.%empty_struct_type [concrete = constants.%empty_struct_type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.b.347 [concrete = constants.%complete_type.66e]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Base
// CHECK:STDOUT:   .b = %field_decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Middle {
// CHECK:STDOUT:   %Base.ref: type = name_ref Base, file.%Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:   %.loc20: %Middle.elem = base_decl %Base.ref, element0 [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.base.cae [concrete = constants.%complete_type.c02]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Middle
// CHECK:STDOUT:   .Base = <poisoned>
// CHECK:STDOUT:   .base = %.loc20
// CHECK:STDOUT:   extend %Base.ref
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Derived {
// CHECK:STDOUT:   %Middle.ref: type = name_ref Middle, file.%Middle.decl [concrete = constants.%Middle]
// CHECK:STDOUT:   %.loc24: %Derived.elem = base_decl %Middle.ref, element0 [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.base.669 [concrete = constants.%complete_type.f8b]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Derived
// CHECK:STDOUT:   .Middle = <poisoned>
// CHECK:STDOUT:   .base = %.loc24
// CHECK:STDOUT:   extend %Middle.ref
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Base.as.DestroyImpl.impl.Op(%self.param: ref %Base) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @.as.DestroyImpl.impl.Op.loc16(%self.param: ref %.edf) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Make() -> out %return.param: %Derived;
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %.loc30_8.1: ref %Derived = temporary_storage
// CHECK:STDOUT:   %Make.call: init %Derived to %.loc30_8.1 = call %Make.ref()
// CHECK:STDOUT:   %.loc30_8.2: ref %Derived = temporary %.loc30_8.1, %Make.call
// CHECK:STDOUT:   %Destroy.facet.loc30_8.1: %Destroy.type = facet_value constants.%Derived, (constants.%DestroyImpl.impl_witness.b5c, constants.%custom_witness.d60edf.4) [concrete = constants.%Destroy.facet.e9f]
// CHECK:STDOUT:   %.loc30_8.3: %Destroy.type = converted constants.%Derived, %Destroy.facet.loc30_8.1 [concrete = constants.%Destroy.facet.e9f]
// CHECK:STDOUT:   %Destroy.facet.loc30_8.2: %Destroy.type = facet_value constants.%Derived, (constants.%DestroyImpl.impl_witness.b5c, constants.%custom_witness.d60edf.4) [concrete = constants.%Destroy.facet.e9f]
// CHECK:STDOUT:   %.loc30_8.4: %Destroy.type = converted constants.%Derived, %Destroy.facet.loc30_8.2 [concrete = constants.%Destroy.facet.e9f]
// CHECK:STDOUT:   %SelfDestruct.specific_fn: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.e9f) [concrete = constants.%SelfDestruct.specific_fn.8b1]
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc30_8.2)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc30_8.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc30_8.2(%self.param: ref %Base) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc30_8.3(%self.param: ref %.547) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc30_8.1: ref %Middle = as_compatible %self.param
// CHECK:STDOUT:   %base.ref: %Middle.elem = name_ref base, @Middle.%.loc20 [concrete = @Middle.%.loc20]
// CHECK:STDOUT:   %.loc30_8.2: ref %Base = class_element_access %.loc30_8.1, element0
// CHECK:STDOUT:   %Destroy.facet.loc30_8.1: %Destroy.type = facet_value constants.%Base, (constants.%DestroyImpl.impl_witness.a58, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet.985]
// CHECK:STDOUT:   %.loc30_8.3: %Destroy.type = converted constants.%Base, %Destroy.facet.loc30_8.1 [concrete = constants.%Destroy.facet.985]
// CHECK:STDOUT:   %Destroy.facet.loc30_8.2: %Destroy.type = facet_value constants.%Base, (constants.%DestroyImpl.impl_witness.a58, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet.985]
// CHECK:STDOUT:   %.loc30_8.4: %Destroy.type = converted constants.%Base, %Destroy.facet.loc30_8.2 [concrete = constants.%Destroy.facet.985]
// CHECK:STDOUT:   %SelfDestruct.specific_fn: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.985) [concrete = constants.%SelfDestruct.specific_fn.43b]
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc30_8.2)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc30_8.4(%self.param: ref %Derived) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %base.ref: %Derived.elem = name_ref base, @Derived.%.loc24 [concrete = @Derived.%.loc24]
// CHECK:STDOUT:   %.loc30_8.1: ref %Middle = class_element_access %self.param, element0
// CHECK:STDOUT:   %.loc30_8.2: ref %.547 = as_compatible %.loc30_8.1
// CHECK:STDOUT:   %Destroy.facet.loc30_8.1: %Destroy.type = facet_value constants.%.547, (constants.%DestroyImpl.impl_witness.529, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet.17b]
// CHECK:STDOUT:   %.loc30_8.3: %Destroy.type = converted constants.%.547, %Destroy.facet.loc30_8.1 [concrete = constants.%Destroy.facet.17b]
// CHECK:STDOUT:   %Destroy.facet.loc30_8.2: %Destroy.type = facet_value constants.%.547, (constants.%DestroyImpl.impl_witness.529, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet.17b]
// CHECK:STDOUT:   %.loc30_8.4: %Destroy.type = converted constants.%.547, %Destroy.facet.loc30_8.2 [concrete = constants.%Destroy.facet.17b]
// CHECK:STDOUT:   %SelfDestruct.specific_fn: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.17b) [concrete = constants.%SelfDestruct.specific_fn.5b7]
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc30_8.2)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_call_abstract_return.carbon = $fail_call_abstract_return
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Abstract: type = class_type @Abstract [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %.749: Core.Form = init_form %Abstract [concrete]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Abstract [concrete]
// CHECK:STDOUT:   %return.param_patt: %pattern_type = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt: %pattern_type = return_slot_pattern %return.param_patt, %Abstract [concrete]
// CHECK:STDOUT:   %ReturnAbstract.type: type = fn_type @ReturnAbstract [concrete]
// CHECK:STDOUT:   %ReturnAbstract: %ReturnAbstract.type = struct_value () [concrete]
// CHECK:STDOUT:   %CallReturnAbstract.type: type = fn_type @CallReturnAbstract [concrete]
// CHECK:STDOUT:   %CallReturnAbstract: %CallReturnAbstract.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Abstract = %Abstract.decl
// CHECK:STDOUT:     .ReturnAbstract = %ReturnAbstract.decl
// CHECK:STDOUT:     .CallReturnAbstract = %CallReturnAbstract.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Abstract.decl: type = class_decl @Abstract [concrete = constants.%Abstract] {} {}
// CHECK:STDOUT:   %ReturnAbstract.decl: %ReturnAbstract.type = fn_decl @ReturnAbstract [concrete = constants.%ReturnAbstract] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type = out_param_pattern [concrete = constants.%return.param_patt]
// CHECK:STDOUT:     %return.patt: %pattern_type = return_slot_pattern %return.param_patt, %Abstract.ref [concrete = constants.%return.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Abstract.ref: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:     %.loc6: Core.Form = init_form %Abstract.ref [concrete = constants.%.749]
// CHECK:STDOUT:     %return.param: ref %Abstract = out_param call_param0
// CHECK:STDOUT:     %return: ref %Abstract = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %CallReturnAbstract.decl: %CallReturnAbstract.type = fn_decl @CallReturnAbstract [concrete = constants.%CallReturnAbstract] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Abstract {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Abstract
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @ReturnAbstract() -> out %return.param: %Abstract;
// CHECK:STDOUT:
// CHECK:STDOUT: fn @CallReturnAbstract() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %ReturnAbstract.ref: %ReturnAbstract.type = name_ref ReturnAbstract, file.%ReturnAbstract.decl [concrete = constants.%ReturnAbstract]
// CHECK:STDOUT:   %ReturnAbstract.call: init <error> = call %ReturnAbstract.ref()
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_assign_to_abstract_ref.carbon = $fail_assign_to_abstract_ref
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Abstract: type = class_type @Abstract [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %pattern_type.169: type = pattern_type %Abstract [concrete]
// CHECK:STDOUT:   %a.param_patt: %pattern_type.169 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type.169 = wrapper_binding_pattern a, %a.param_patt [concrete]
// CHECK:STDOUT:   %Assign.type: type = fn_type @Assign [concrete]
// CHECK:STDOUT:   %Assign: %Assign.type = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.type.90a: type = generic_interface_type @AssignWith [concrete]
// CHECK:STDOUT:   %AssignWith.generic: %AssignWith.type.90a = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .AssignWith = %Core.AssignWith
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.AssignWith: %AssignWith.type.90a = import_ref Core//prelude/operators/assign, AssignWith, loaded [concrete = constants.%AssignWith.generic]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Abstract = %Abstract.decl
// CHECK:STDOUT:     .Assign = %Assign.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Abstract.decl: type = class_decl @Abstract [concrete = constants.%Abstract] {} {}
// CHECK:STDOUT:   %Assign.decl: %Assign.type = fn_decl @Assign [concrete = constants.%Assign] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.169 = ref_param_pattern [concrete = constants.%a.param_patt]
// CHECK:STDOUT:     %a.patt: %pattern_type.169 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %a.param: ref %Abstract = ref_param call_param0
// CHECK:STDOUT:     %Abstract.ref: type = name_ref Abstract, file.%Abstract.decl [concrete = constants.%Abstract]
// CHECK:STDOUT:     %a: ref %Abstract = wrapper_binding a, %a.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Abstract {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Abstract
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Assign(%a.param: ref %Abstract) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref.loc13_3: ref %Abstract = name_ref a, %a
// CHECK:STDOUT:   %a.ref.loc13_7: ref %Abstract = name_ref a, %a
// CHECK:STDOUT:   %.loc13: %Abstract = acquire_value %a.ref.loc13_7
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
