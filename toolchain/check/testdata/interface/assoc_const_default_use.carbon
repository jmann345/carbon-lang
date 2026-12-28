// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interface/assoc_const_default_use.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interface/assoc_const_default_use.carbon

// An impl that gives an associated constant no value uses the interface's
// `default let` (docs/design/generics/details.md, "Interface defaults").

// --- self_default.carbon
library "[[@TEST_NAME]]";

interface Doubler {
  default let Result: type = Self;
  fn Double(self) -> Result;
}

impl i32 as Doubler {
  fn Double(self) -> i32 { return self; }
}

fn F() -> i32.(Doubler.Result) { return (1 as i32).(Doubler.Double)(); }

// --- default_names_other_constants.carbon
library "[[@TEST_NAME]]";

interface Iter {
  let Element: type;
  default let Pointer: type = Element*;
  default let PointerPointer: type = Pointer*;
}

class A {}
impl A as Iter where .Element = i32 {}

fn F(p: A.(Iter.PointerPointer)) -> i32** { return p; }

// --- overridden.carbon
library "[[@TEST_NAME]]";

interface I {
  default let N: i32 = 42;
}

class A {}
impl A as I {}
class B {}
impl B as I where .N = 7 {}

fn F() -> (i32, i32) { return (A.(I.N), B.(I.N)); }

// --- interface_parameter.carbon
library "[[@TEST_NAME]]";

interface Add2(Right: type) {
  default let Result: type = Right;
  fn Op(self, r: Right) -> Result;
}

class A {}
impl A as Add2(i32) {
  fn Op(unused self, r: i32) -> i32 { return r; }
}

// --- generic_impl.carbon
library "[[@TEST_NAME]]";

interface Doubler {
  default let Result: type = Self;
  fn Double(self) -> Result;
}

class Wrap(T: type) {}

//@dump-sem-ir-begin
impl forall [T: type] Wrap(T) as Doubler {
  fn Double(unused self) -> Wrap(T) { return {}; }
}
//@dump-sem-ir-end

fn Twice[T: Doubler](x: T) -> T.Result { return x.Double(); }

fn F(w: Wrap(i32)) -> Wrap(i32) { return Twice(w); }

// --- fail_mismatch_with_default.carbon
library "[[@TEST_NAME]]";

interface Doubler {
  default let Result: type = Self;
  fn Double(self) -> Result;
}

class A {}
class B {}
impl A as Doubler {
  // CHECK:STDERR:        ╭─┤ fail_mismatch_with_default.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │   fn Double(self) -> Result;
  // CHECK:STDERR:        ·   ─────────────┬────────────
  // CHECK:STDERR:        ·                ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·                   │ [ThunkSignature]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn Double(unused self) -> B { return {}; }
  // CHECK:STDERR:        ·   ━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: cannot implicitly convert expression of type `B` to `A`
  // CHECK:STDERR:        ·                 ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Double(unused self) -> B { return {}; }
}

// --- fail_value_without_default_gives_no_default.carbon
library "[[@TEST_NAME]]";

interface I {
  // Only a `default let` gives impls a value.
  let T: type = i32;
}

class A {}
// CHECK:STDERR:        ╭─┤ fail_value_without_default_gives_no_default.carbon:[[@LINE+11]]:1
// CHECK:STDERR:        │   let T: type = i32;
// CHECK:STDERR:        ·       ───┬───
// CHECK:STDERR:        ·          ╰──┤ associated constant declared here [AssociatedConstantHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ impl A as I {}
// CHECK:STDERR:        · ━━━━━━┳━━━━━━━
// CHECK:STDERR:        ·       ┗━━┫ error: associated constant T not given a value in impl of interface I
// CHECK:STDERR:        ·          ┃        [ImplAssociatedConstantNeedsValue]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl A as I {}

// --- fail_default_without_value.carbon
library "[[@TEST_NAME]]";

interface I {
  // CHECK:STDERR:        ╭─┤ fail_default_without_value.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   default let T: type;
  // CHECK:STDERR:        ·   ━━━━━━━━━━┳━━━━━━━━━
  // CHECK:STDERR:        ·             ┗━━┫ error: `default` associated constant must have a value
  // CHECK:STDERR:        ·                ┃        [AssociatedConstantDefaultWithoutValue]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  default let T: type;
}

// --- fail_default_not_constant.carbon
library "[[@TEST_NAME]]";

fn G() -> type { return i32; }

interface I {
  // CHECK:STDERR:        ╭─┤ fail_default_not_constant.carbon:[[@LINE+8]]:25
  // CHECK:STDERR: ->     │   default let T: type = G();
  // CHECK:STDERR:        ·                         ┳━━
  // CHECK:STDERR:        ·                         ┗━━┫ error: default value of an associated constant is
  // CHECK:STDERR:        ·                            ┃        not constant
  // CHECK:STDERR:        ·                            ┃        [AssociatedConstantDefaultNotConstant]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  default let T: type = G();
}

// --- fail_todo_final.carbon
library "[[@TEST_NAME]]";

interface I {
  // CHECK:STDERR:        ╭─┤ fail_todo_final.carbon:[[@LINE+6]]:3
  // CHECK:STDERR: ->     │   final let T: type = i32;
  // CHECK:STDERR:        ·   ━━┳━━
  // CHECK:STDERR:        ·     ┗━━┫ error: semantics TODO: `interface modifier` [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  final let T: type = i32;
}

// --- fail_todo_use_before_impl_definition.carbon
library "[[@TEST_NAME]]";

interface I {
  default let T: type = Self;
}

class A {}
impl A as I;

// TODO: The first declaration of an impl fixes the values of its associated
// constants (docs/design/generics/details.md, "Declaring implementations"), so
// `A.(I.T)` should be `A` here. The defaults are only filled in when the impl
// is defined.
// CHECK:STDERR:        ╭─┤ fail_todo_use_before_impl_definition.carbon:[[@LINE+7]]:11
// CHECK:STDERR: ->     │ fn F() -> A.(I.T);
// CHECK:STDERR:        ·           ━━┳━━━━
// CHECK:STDERR:        ·             ┗━━┫ error: accessing member from impl before it has a defined value
// CHECK:STDERR:        ·                ┃        [ImplAccessMemberBeforeSet]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F() -> A.(I.T);

impl A as I {}


// --- where_names_default.carbon
library "[[@TEST_NAME]]";

// An impl's `where` clause can name an associated constant that the impl
// leaves to the interface's default.
interface I {
  default let T: type = i32;
  let U: type;
}

class A {}
impl A as I where .U = .T* {}

class C {}
class B {}
impl B as I where .T = C and .U = .T* {}

fn F(p: A.(I.U)) -> i32* { return p; }
fn G(p: B.(I.U)) -> C* { return p; }

// --- use_before_impl_definition_with_where.carbon
library "[[@TEST_NAME]]";

interface I {
  default let T: type = Self;
  let U: type;
}

class A {}
impl A as I where .U = .T*;

// The declaration's `where` clause fills the witness table, defaults
// included, so the values are known before the definition.
fn F(p: A.(I.T)*) -> A* { return p; }
fn G(p: A.(I.U)) -> A* { return p; }

impl A as I where .U = .T* {}

// --- fail_copy_of_defaulted_type.carbon
library "[[@TEST_NAME]]";

interface I {
  default let T: type = Self;
}

class A {}
impl A as I {}

// The diagnostic names the type as written, through the impl's witness.
// CHECK:STDERR:        ╭─┤ fail_copy_of_defaulted_type.carbon:[[@LINE+7]]:32
// CHECK:STDERR: ->     │ fn H(p: A.(I.T)) -> A { return p; }
// CHECK:STDERR:        ·                                ┳
// CHECK:STDERR:        ·                                ┗━━┫ error: cannot copy value of type `A.(I.T)`
// CHECK:STDERR:        ·                                   ┃        [CopyOfUncopyableType]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn H(p: A.(I.T)) -> A { return p; }

interface J(X: type) {
  default let T: type = Self;
}

class B {}
impl forall [X: type] X as J(X*) {}

// A generic impl's witness is named with its specific's arguments.
// CHECK:STDERR:        ╭─┤ fail_copy_of_defaulted_type.carbon:[[@LINE+8]]:37
// CHECK:STDERR: ->     │ fn H2(p: B.(J(B*).T)) -> B { return p; }
// CHECK:STDERR:        ·                                     ┳
// CHECK:STDERR:        ·                                     ┗━━┫ error: cannot copy value of type
// CHECK:STDERR:        ·                                        ┃        `B.(J(B*).T)`
// CHECK:STDERR:        ·                                        ┃        [CopyOfUncopyableType]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn H2(p: B.(J(B*).T)) -> B { return p; }

// --- generic_impl_where_names_default.carbon
library "[[@TEST_NAME]]";

interface I {
  default let T: type = Self;
  let U: type;
}

class A {}
class B {}
impl forall [X: type] X as I where .U = .T* {}

fn F(p: A.(I.U)) -> A* { return p; }
fn G(p: B.(I.T)*) -> B* { return p; }

// --- generic_interface_where_names_default.carbon
library "[[@TEST_NAME]]";

interface I(X: type) {
  default let T: type = X;
  let U: type;
}

class A {}
class C {}
impl forall [Y: type] A as I(Y) where .U = .T* {}

fn F(p: A.(I(C).U)) -> C* { return p; }

// --- default_reads_later_rewrite.carbon
library "[[@TEST_NAME]]";

// `.V` reads `U`, whose default reads `T`, which a later rewrite sets.
interface I {
  let T: type;
  default let U: type = T*;
  let V: type;
}

class A {}
class C {}
impl A as I where .V = .U* and .T = C {}

fn F(p: A.(I.V)) -> C** { return p; }

// --- rewrite_reads_entry_through_eval_fn.carbon
library "[[@TEST_NAME]]";

// A rewrite can read another entry of the table through an `eval fn`, whether
// that entry's rewrite is written before or after it.
interface I {
  let A: type;
  let B: type;
}

eval fn LookupB(template T: I) -> type { return T.(I.B); }

class C {}
impl C as I where .B = () and .A = LookupB(.Self) {}
class D {}
impl D as I where .A = LookupB(.Self) and .B = () {}

fn F(p: C.(I.A)) -> () { return p; }
fn G(p: D.(I.A)) -> () { return p; }

// --- fail_default_reads_itself_through_rewrite.carbon
library "[[@TEST_NAME]]";

interface I {
  let U: type;
  // CHECK:STDERR:        ╭─┤ fail_default_reads_itself_through_rewrite.carbon:[[@LINE+19]]:25
  // CHECK:STDERR: ->     │   default let T: type = U*;
  // CHECK:STDERR:        ·                         ┳
  // CHECK:STDERR:        ·                         ┗━━┫ error: accessing member from impl before it has a
  // CHECK:STDERR:        ·                            ┃        defined value
  // CHECK:STDERR:        ·                            ┃        [ImplAccessMemberBeforeSet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ eval fn LookupT(template X: I) -> type { return X.(I.T); }
  // CHECK:STDERR:        ·                                                 ┬──────
  // CHECK:STDERR:        ·                                                 ╰──┤ in monomorphization of `I`
  // CHECK:STDERR:        ·                                                    │ here
  // CHECK:STDERR:        ·                                                    │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ impl A as I where .U = LookupT(.Self) {}
  // CHECK:STDERR:        · ───────────────────┬───────────────────
  // CHECK:STDERR:        ·                    ╰──┤ in monomorphization of `LookupT(A as I)` here
  // CHECK:STDERR:        ·                       │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  default let T: type = U*;
}

eval fn LookupT(template X: I) -> type { return X.(I.T); }

class A {}
// CHECK:STDERR:        ╭─┤ fail_default_reads_itself_through_rewrite.carbon:[[@LINE+9]]:11
// CHECK:STDERR: ->     │ impl A as I where .U = LookupT(.Self) {}
// CHECK:STDERR:        · ──────────━━┳━━━━━━━━━━━━━━━━━━━━━━━━──
// CHECK:STDERR:        ·             ┗━━┫ error: accessing member from impl before it has a defined value
// CHECK:STDERR:        ·             │  ┃        [ImplAccessMemberBeforeSet]
// CHECK:STDERR:        ·             ╰────┤ in monomorphization of `LookupT(A as I)` here
// CHECK:STDERR:        ·                  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl A as I where .U = LookupT(.Self) {}

// CHECK:STDOUT: --- generic_impl.carbon = $generic_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Doubler.type: type = facet_type <@Doubler> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Wrap.type: type = parameterized_class_name_type @Wrap [concrete]
// CHECK:STDOUT:   %Wrap.generic: %Wrap.type = struct_value () [concrete]
// CHECK:STDOUT:   %Wrap.ff2: type = class_type @Wrap, @Wrap(%T.d9f) [symbolic]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %.7fd: <witness> = impl_self_witness %Wrap.ff2, @Doubler [symbolic]
// CHECK:STDOUT:   %Doubler.impl_witness.6b1: <witness> = impl_witness @Wrap.as.Doubler.impl.%Doubler.impl_witness_table, @Wrap.as.Doubler.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %pattern_type.d5c: type = pattern_type %Wrap.ff2 [symbolic]
// CHECK:STDOUT:   %self.param_patt.770: %pattern_type.d5c = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.3dd: %pattern_type.d5c = wrapper_binding_pattern self, %self.param_patt.770 [symbolic]
// CHECK:STDOUT:   %.132: Core.Form = init_form %Wrap.ff2 [symbolic]
// CHECK:STDOUT:   %return.param_patt.11c: %pattern_type.d5c = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.655: %pattern_type.d5c = return_slot_pattern %return.param_patt.11c, %Wrap.ff2 [symbolic]
// CHECK:STDOUT:   %Wrap.as.Doubler.impl.Double.type.3ed: type = fn_type @Wrap.as.Doubler.impl.Double, @Wrap.as.Doubler.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %Wrap.as.Doubler.impl.Double.5c1: %Wrap.as.Doubler.impl.Double.type.3ed = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.0d5: <witness> = require_complete_type %Wrap.ff2 [symbolic]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %Wrap.val.489: %Wrap.ff2 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Wrap.cab: type = class_type @Wrap, @Wrap(%i32) [concrete]
// CHECK:STDOUT:   %pattern_type.85a: type = pattern_type %Wrap.cab [concrete]
// CHECK:STDOUT:   %.2e9: Core.Form = init_form %Wrap.cab [concrete]
// CHECK:STDOUT:   %return.param_patt.eaa: %pattern_type.85a = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.29f: %pattern_type.85a = return_slot_pattern %return.param_patt.eaa, %Wrap.cab [concrete]
// CHECK:STDOUT:   %.91b: <witness> = impl_self_witness %Wrap.cab, @Doubler [symbolic_self]
// CHECK:STDOUT:   %Doubler.impl_witness.df0: <witness> = impl_witness @Wrap.as.Doubler.impl.%Doubler.impl_witness_table, @Wrap.as.Doubler.impl(%i32) [concrete]
// CHECK:STDOUT:   %Wrap.as.Doubler.impl.Double.type.30d: type = fn_type @Wrap.as.Doubler.impl.Double, @Wrap.as.Doubler.impl(%i32) [concrete]
// CHECK:STDOUT:   %Wrap.as.Doubler.impl.Double.02a: %Wrap.as.Doubler.impl.Double.type.30d = struct_value () [concrete]
// CHECK:STDOUT:   %self.param_patt.cf5: %pattern_type.85a = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.032: %pattern_type.85a = wrapper_binding_pattern self, %self.param_patt.cf5 [concrete]
// CHECK:STDOUT:   %Wrap.val.b50: %Wrap.cab = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @Wrap.as.Doubler.impl [concrete] {
// CHECK:STDOUT:     %T.patt.loc11_15.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc11_15.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Wrap.ref: %Wrap.type = name_ref Wrap, file.%Wrap.decl [concrete = constants.%Wrap.generic]
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc11_15.2 [symbolic = %T.loc11_15.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %Wrap.loc11_29.2: type = class_type @Wrap, @Wrap(constants.%T.d9f) [symbolic = %Wrap.loc11_29.1 (constants.%Wrap.ff2)]
// CHECK:STDOUT:     %Doubler.ref: type = name_ref Doubler, file.%Doubler.decl [concrete = constants.%Doubler.type]
// CHECK:STDOUT:     %.loc11_17.1: type = splice_block %.loc11_17.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc11_17.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc11_15.2: type = symbolic_binding T, 0 [symbolic = %T.loc11_15.1 (constants.%T.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc11: <witness> = impl_self_witness @Wrap.as.Doubler.impl.%Wrap.loc11_29.2, @Doubler [symbolic = @Wrap.as.Doubler.impl.%.loc11_42 (constants.%.7fd)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic impl @Wrap.as.Doubler.impl(%T.loc11_15.2: type) {
// CHECK:STDOUT:   %T.patt.loc11_15.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc11_15.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc11_15.1: type = symbolic_binding T, 0 [symbolic = %T.loc11_15.1 (constants.%T.d9f)]
// CHECK:STDOUT:   %Wrap.loc11_29.1: type = class_type @Wrap, @Wrap(%T.loc11_15.1) [symbolic = %Wrap.loc11_29.1 (constants.%Wrap.ff2)]
// CHECK:STDOUT:   %.loc11_42: <witness> = impl_self_witness %Wrap.loc11_29.1, @Doubler [symbolic = %.loc11_42 (constants.%.7fd)]
// CHECK:STDOUT:   %Doubler.impl_witness.loc11_42.2: <witness> = impl_witness %Doubler.impl_witness_table, @Wrap.as.Doubler.impl(%T.loc11_15.1) [symbolic = %Doubler.impl_witness.loc11_42.2 (constants.%Doubler.impl_witness.6b1)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Wrap.as.Doubler.impl.Double.type: type = fn_type @Wrap.as.Doubler.impl.Double, @Wrap.as.Doubler.impl(%T.loc11_15.1) [symbolic = %Wrap.as.Doubler.impl.Double.type (constants.%Wrap.as.Doubler.impl.Double.type.3ed)]
// CHECK:STDOUT:   %Wrap.as.Doubler.impl.Double: @Wrap.as.Doubler.impl.%Wrap.as.Doubler.impl.Double.type (%Wrap.as.Doubler.impl.Double.type.3ed) = struct_value () [symbolic = %Wrap.as.Doubler.impl.Double (constants.%Wrap.as.Doubler.impl.Double.5c1)]
// CHECK:STDOUT:
// CHECK:STDOUT:   impl: %Wrap.loc11_29.2 as %Doubler.ref {
// CHECK:STDOUT:     %impl_witness_assoc_constant: type = impl_witness_assoc_constant constants.%Wrap.ff2 [symbolic = %Wrap.loc11_29.1 (constants.%Wrap.ff2)]
// CHECK:STDOUT:     %Wrap.as.Doubler.impl.Double.decl: @Wrap.as.Doubler.impl.%Wrap.as.Doubler.impl.Double.type (%Wrap.as.Doubler.impl.Double.type.3ed) = fn_decl @Wrap.as.Doubler.impl.Double [symbolic = @Wrap.as.Doubler.impl.%Wrap.as.Doubler.impl.Double (constants.%Wrap.as.Doubler.impl.Double.5c1)] {
// CHECK:STDOUT:       %self.param_patt.loc12_20.1: @Wrap.as.Doubler.impl.Double.%pattern_type (%pattern_type.d5c) = value_param_pattern [symbolic = %self.param_patt.loc12_20.2 (constants.%self.param_patt.770)]
// CHECK:STDOUT:       %self.patt.loc12_20.1: @Wrap.as.Doubler.impl.Double.%pattern_type (%pattern_type.d5c) = wrapper_binding_pattern self, %self.param_patt.loc12_20.1 [symbolic = %self.patt.loc12_20.2 (constants.%self.patt.3dd)]
// CHECK:STDOUT:       %return.param_patt.loc12_35.1: @Wrap.as.Doubler.impl.Double.%pattern_type (%pattern_type.d5c) = out_param_pattern [symbolic = %return.param_patt.loc12_35.2 (constants.%return.param_patt.11c)]
// CHECK:STDOUT:       %return.patt.loc12_26.1: @Wrap.as.Doubler.impl.Double.%pattern_type (%pattern_type.d5c) = return_slot_pattern %return.param_patt.loc12_35.1, %Wrap.loc12_35 [symbolic = %return.patt.loc12_26.2 (constants.%return.patt.655)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %Wrap.ref: %Wrap.type = name_ref Wrap, file.%Wrap.decl [concrete = constants.%Wrap.generic]
// CHECK:STDOUT:       %.loc12_34: type = specific_constant @Wrap.as.Doubler.impl.%T.loc11_15.2, @Wrap.as.Doubler.impl(constants.%T.d9f) [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:       %T.ref: type = name_ref T, %.loc12_34 [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:       %Wrap.loc12_35: type = class_type @Wrap, @Wrap(constants.%T.d9f) [symbolic = %Wrap.loc12_20 (constants.%Wrap.ff2)]
// CHECK:STDOUT:       %.loc12_35.2: Core.Form = init_form %Wrap.loc12_35 [symbolic = %.loc12_35.1 (constants.%.132)]
// CHECK:STDOUT:       %self.param: @Wrap.as.Doubler.impl.Double.%Wrap.loc12_20 (%Wrap.ff2) = value_param call_param0
// CHECK:STDOUT:       %.loc12_20.1: type = splice_block %Self.ref [symbolic = %Wrap.loc12_20 (constants.%Wrap.ff2)] {
// CHECK:STDOUT:         %.loc12_20.2: type = specific_constant @Wrap.as.Doubler.impl.%Wrap.loc11_29.2, @Wrap.as.Doubler.impl(constants.%T.d9f) [symbolic = %Wrap.loc12_20 (constants.%Wrap.ff2)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc12_20.2 [symbolic = %Wrap.loc12_20 (constants.%Wrap.ff2)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @Wrap.as.Doubler.impl.Double.%Wrap.loc12_20 (%Wrap.ff2) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %return.param: ref @Wrap.as.Doubler.impl.Double.%Wrap.loc12_20 (%Wrap.ff2) = out_param call_param1
// CHECK:STDOUT:       %return: ref @Wrap.as.Doubler.impl.Double.%Wrap.loc12_20 (%Wrap.ff2) = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Doubler.impl_witness_table = impl_witness_table (%impl_witness_assoc_constant, %Wrap.as.Doubler.impl.Double.decl), @Wrap.as.Doubler.impl [concrete]
// CHECK:STDOUT:     %Doubler.impl_witness.loc11_42.1: <witness> = impl_witness %Doubler.impl_witness_table, @Wrap.as.Doubler.impl(constants.%T.d9f) [symbolic = %Doubler.impl_witness.loc11_42.2 (constants.%Doubler.impl_witness.6b1)]
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Wrap = <poisoned>
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .Double = %Wrap.as.Doubler.impl.Double.decl
// CHECK:STDOUT:     extend %Doubler.ref
// CHECK:STDOUT:     witness = %Doubler.impl_witness.loc11_42.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Wrap.as.Doubler.impl.Double(@Wrap.as.Doubler.impl.%T.loc11_15.2: type) {
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:   %Wrap.loc12_20: type = class_type @Wrap, @Wrap(%T) [symbolic = %Wrap.loc12_20 (constants.%Wrap.ff2)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Wrap.loc12_20 [symbolic = %pattern_type (constants.%pattern_type.d5c)]
// CHECK:STDOUT:   %self.param_patt.loc12_20.2: @Wrap.as.Doubler.impl.Double.%pattern_type (%pattern_type.d5c) = value_param_pattern [symbolic = %self.param_patt.loc12_20.2 (constants.%self.param_patt.770)]
// CHECK:STDOUT:   %self.patt.loc12_20.2: @Wrap.as.Doubler.impl.Double.%pattern_type (%pattern_type.d5c) = wrapper_binding_pattern self, %self.param_patt.loc12_20.2 [symbolic = %self.patt.loc12_20.2 (constants.%self.patt.3dd)]
// CHECK:STDOUT:   %.loc12_35.1: Core.Form = init_form %Wrap.loc12_20 [symbolic = %.loc12_35.1 (constants.%.132)]
// CHECK:STDOUT:   %return.param_patt.loc12_35.2: @Wrap.as.Doubler.impl.Double.%pattern_type (%pattern_type.d5c) = out_param_pattern [symbolic = %return.param_patt.loc12_35.2 (constants.%return.param_patt.11c)]
// CHECK:STDOUT:   %return.patt.loc12_26.2: @Wrap.as.Doubler.impl.Double.%pattern_type (%pattern_type.d5c) = return_slot_pattern %return.param_patt.loc12_35.2, %Wrap.loc12_20 [symbolic = %return.patt.loc12_26.2 (constants.%return.patt.655)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Wrap.loc12_20 [symbolic = %require_complete (constants.%require_complete.0d5)]
// CHECK:STDOUT:   %Wrap.val: @Wrap.as.Doubler.impl.Double.%Wrap.loc12_20 (%Wrap.ff2) = struct_value () [symbolic = %Wrap.val (constants.%Wrap.val.489)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @Wrap.as.Doubler.impl.Double.%Wrap.loc12_20 (%Wrap.ff2)) -> out %return.param: @Wrap.as.Doubler.impl.Double.%Wrap.loc12_20 (%Wrap.ff2) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc12_47.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %.loc12_47.2: init @Wrap.as.Doubler.impl.Double.%Wrap.loc12_20 (%Wrap.ff2) to %return.param = class_init () [symbolic = %Wrap.val (constants.%Wrap.val.489)]
// CHECK:STDOUT:     %.loc12_48: init @Wrap.as.Doubler.impl.Double.%Wrap.loc12_20 (%Wrap.ff2) = converted %.loc12_47.1, %.loc12_47.2 [symbolic = %Wrap.val (constants.%Wrap.val.489)]
// CHECK:STDOUT:     return %.loc12_48 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Wrap.as.Doubler.impl(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc11_15.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc11_15.1 => constants.%T.d9f
// CHECK:STDOUT:   %Wrap.loc11_29.1 => constants.%Wrap.ff2
// CHECK:STDOUT:   %.loc11_42 => constants.%.7fd
// CHECK:STDOUT:   %Doubler.impl_witness.loc11_42.2 => constants.%Doubler.impl_witness.6b1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Wrap.as.Doubler.impl.Double.type => constants.%Wrap.as.Doubler.impl.Double.type.3ed
// CHECK:STDOUT:   %Wrap.as.Doubler.impl.Double => constants.%Wrap.as.Doubler.impl.Double.5c1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Wrap.as.Doubler.impl.Double(constants.%T.d9f) {
// CHECK:STDOUT:   %T => constants.%T.d9f
// CHECK:STDOUT:   %Wrap.loc12_20 => constants.%Wrap.ff2
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d5c
// CHECK:STDOUT:   %self.param_patt.loc12_20.2 => constants.%self.param_patt.770
// CHECK:STDOUT:   %self.patt.loc12_20.2 => constants.%self.patt.3dd
// CHECK:STDOUT:   %.loc12_35.1 => constants.%.132
// CHECK:STDOUT:   %return.param_patt.loc12_35.2 => constants.%return.param_patt.11c
// CHECK:STDOUT:   %return.patt.loc12_26.2 => constants.%return.patt.655
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Wrap.as.Doubler.impl(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc11_15.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc11_15.1 => constants.%i32
// CHECK:STDOUT:   %Wrap.loc11_29.1 => constants.%Wrap.cab
// CHECK:STDOUT:   %.loc11_42 => constants.%.91b
// CHECK:STDOUT:   %Doubler.impl_witness.loc11_42.2 => constants.%Doubler.impl_witness.df0
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Wrap.as.Doubler.impl.Double.type => constants.%Wrap.as.Doubler.impl.Double.type.30d
// CHECK:STDOUT:   %Wrap.as.Doubler.impl.Double => constants.%Wrap.as.Doubler.impl.Double.02a
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Wrap.as.Doubler.impl.Double(constants.%i32) {
// CHECK:STDOUT:   %T => constants.%i32
// CHECK:STDOUT:   %Wrap.loc12_20 => constants.%Wrap.cab
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.85a
// CHECK:STDOUT:   %self.param_patt.loc12_20.2 => constants.%self.param_patt.cf5
// CHECK:STDOUT:   %self.patt.loc12_20.2 => constants.%self.patt.032
// CHECK:STDOUT:   %.loc12_35.1 => constants.%.2e9
// CHECK:STDOUT:   %return.param_patt.loc12_35.2 => constants.%return.param_patt.eaa
// CHECK:STDOUT:   %return.patt.loc12_26.2 => constants.%return.patt.29f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.357
// CHECK:STDOUT:   %Wrap.val => constants.%Wrap.val.b50
// CHECK:STDOUT: }
// CHECK:STDOUT:
