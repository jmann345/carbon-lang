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

// CHECK:STDOUT: --- generic_impl.carbon = $generic_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Doubler.type: type = facet_type <@Doubler> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.a4c: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Wrap.type: type = parameterized_class_name_type @Wrap [concrete]
// CHECK:STDOUT:   %Wrap.generic: %Wrap.type = struct_value () [concrete]
// CHECK:STDOUT:   %Wrap.eda: type = class_type @Wrap, @Wrap(%T.67d) [symbolic]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %.39f: <witness> = impl_self_witness %Wrap.eda, @Doubler [symbolic]
// CHECK:STDOUT:   %Doubler.impl_witness.b22: <witness> = impl_witness @Wrap.as.Doubler.impl.%Doubler.impl_witness_table, @Wrap.as.Doubler.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %pattern_type.bba: type = pattern_type %Wrap.eda [symbolic]
// CHECK:STDOUT:   %self.param_patt.252: %pattern_type.bba = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.c57: %pattern_type.bba = wrapper_binding_pattern self, %self.param_patt.252 [symbolic]
// CHECK:STDOUT:   %.f39: Core.Form = init_form %Wrap.eda [symbolic]
// CHECK:STDOUT:   %return.param_patt.00c: %pattern_type.bba = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.6ad: %pattern_type.bba = return_slot_pattern %return.param_patt.00c, %Wrap.eda [symbolic]
// CHECK:STDOUT:   %Wrap.as.Doubler.impl.Double.type.f52: type = fn_type @Wrap.as.Doubler.impl.Double, @Wrap.as.Doubler.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %Wrap.as.Doubler.impl.Double.767: %Wrap.as.Doubler.impl.Double.type.f52 = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.cf2: <witness> = require_complete_type %Wrap.eda [symbolic]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %Wrap.val.e46: %Wrap.eda = struct_value () [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Wrap.cab: type = class_type @Wrap, @Wrap(%i32) [concrete]
// CHECK:STDOUT:   %pattern_type.85a: type = pattern_type %Wrap.cab [concrete]
// CHECK:STDOUT:   %.2e9: Core.Form = init_form %Wrap.cab [concrete]
// CHECK:STDOUT:   %return.param_patt.eaa: %pattern_type.85a = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.29f: %pattern_type.85a = return_slot_pattern %return.param_patt.eaa, %Wrap.cab [concrete]
// CHECK:STDOUT:   %.91b: <witness> = impl_self_witness %Wrap.cab, @Doubler [symbolic_self]
// CHECK:STDOUT:   %Doubler.impl_witness.08e: <witness> = impl_witness @Wrap.as.Doubler.impl.%Doubler.impl_witness_table, @Wrap.as.Doubler.impl(%i32) [concrete]
// CHECK:STDOUT:   %Wrap.as.Doubler.impl.Double.type.fac: type = fn_type @Wrap.as.Doubler.impl.Double, @Wrap.as.Doubler.impl(%i32) [concrete]
// CHECK:STDOUT:   %Wrap.as.Doubler.impl.Double.a9e: %Wrap.as.Doubler.impl.Double.type.fac = struct_value () [concrete]
// CHECK:STDOUT:   %self.param_patt.cf5: %pattern_type.85a = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.032: %pattern_type.85a = wrapper_binding_pattern self, %self.param_patt.cf5 [concrete]
// CHECK:STDOUT:   %Wrap.val.b50: %Wrap.cab = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @Wrap.as.Doubler.impl [concrete] {
// CHECK:STDOUT:     %T.patt.loc11_15.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc11_15.2 (constants.%T.patt.a4c)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Wrap.ref: %Wrap.type = name_ref Wrap, file.%Wrap.decl [concrete = constants.%Wrap.generic]
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc11_15.2 [symbolic = %T.loc11_15.1 (constants.%T.67d)]
// CHECK:STDOUT:     %Wrap.loc11_29.2: type = class_type @Wrap, @Wrap(constants.%T.67d) [symbolic = %Wrap.loc11_29.1 (constants.%Wrap.eda)]
// CHECK:STDOUT:     %Doubler.ref: type = name_ref Doubler, file.%Doubler.decl [concrete = constants.%Doubler.type]
// CHECK:STDOUT:     %.loc11_17.1: type = splice_block %.loc11_17.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc11_17.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc11_15.2: type = symbolic_binding T, 0 [symbolic = %T.loc11_15.1 (constants.%T.67d)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc11: <witness> = impl_self_witness @Wrap.as.Doubler.impl.%Wrap.loc11_29.2, @Doubler [symbolic = @Wrap.as.Doubler.impl.%.loc11_42 (constants.%.39f)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic impl @Wrap.as.Doubler.impl(%T.loc11_15.2: type) {
// CHECK:STDOUT:   %T.patt.loc11_15.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc11_15.2 (constants.%T.patt.a4c)]
// CHECK:STDOUT:   %T.loc11_15.1: type = symbolic_binding T, 0 [symbolic = %T.loc11_15.1 (constants.%T.67d)]
// CHECK:STDOUT:   %Wrap.loc11_29.1: type = class_type @Wrap, @Wrap(%T.loc11_15.1) [symbolic = %Wrap.loc11_29.1 (constants.%Wrap.eda)]
// CHECK:STDOUT:   %.loc11_42: <witness> = impl_self_witness %Wrap.loc11_29.1, @Doubler [symbolic = %.loc11_42 (constants.%.39f)]
// CHECK:STDOUT:   %Doubler.impl_witness.loc11_42.2: <witness> = impl_witness %Doubler.impl_witness_table, @Wrap.as.Doubler.impl(%T.loc11_15.1) [symbolic = %Doubler.impl_witness.loc11_42.2 (constants.%Doubler.impl_witness.b22)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Wrap.as.Doubler.impl.Double.type: type = fn_type @Wrap.as.Doubler.impl.Double, @Wrap.as.Doubler.impl(%T.loc11_15.1) [symbolic = %Wrap.as.Doubler.impl.Double.type (constants.%Wrap.as.Doubler.impl.Double.type.f52)]
// CHECK:STDOUT:   %Wrap.as.Doubler.impl.Double: @Wrap.as.Doubler.impl.%Wrap.as.Doubler.impl.Double.type (%Wrap.as.Doubler.impl.Double.type.f52) = struct_value () [symbolic = %Wrap.as.Doubler.impl.Double (constants.%Wrap.as.Doubler.impl.Double.767)]
// CHECK:STDOUT:
// CHECK:STDOUT:   impl: %Wrap.loc11_29.2 as %Doubler.ref {
// CHECK:STDOUT:     %impl_witness_assoc_constant: type = impl_witness_assoc_constant constants.%Wrap.eda [symbolic = %Wrap.loc11_29.1 (constants.%Wrap.eda)]
// CHECK:STDOUT:     %Wrap.as.Doubler.impl.Double.decl: @Wrap.as.Doubler.impl.%Wrap.as.Doubler.impl.Double.type (%Wrap.as.Doubler.impl.Double.type.f52) = fn_decl @Wrap.as.Doubler.impl.Double [symbolic = @Wrap.as.Doubler.impl.%Wrap.as.Doubler.impl.Double (constants.%Wrap.as.Doubler.impl.Double.767)] {
// CHECK:STDOUT:       %self.param_patt.loc12_20.1: @Wrap.as.Doubler.impl.Double.%pattern_type (%pattern_type.bba) = value_param_pattern [symbolic = %self.param_patt.loc12_20.2 (constants.%self.param_patt.252)]
// CHECK:STDOUT:       %self.patt.loc12_20.1: @Wrap.as.Doubler.impl.Double.%pattern_type (%pattern_type.bba) = wrapper_binding_pattern self, %self.param_patt.loc12_20.1 [symbolic = %self.patt.loc12_20.2 (constants.%self.patt.c57)]
// CHECK:STDOUT:       %return.param_patt.loc12_35.1: @Wrap.as.Doubler.impl.Double.%pattern_type (%pattern_type.bba) = out_param_pattern [symbolic = %return.param_patt.loc12_35.2 (constants.%return.param_patt.00c)]
// CHECK:STDOUT:       %return.patt.loc12_26.1: @Wrap.as.Doubler.impl.Double.%pattern_type (%pattern_type.bba) = return_slot_pattern %return.param_patt.loc12_35.1, %Wrap.loc12_35 [symbolic = %return.patt.loc12_26.2 (constants.%return.patt.6ad)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %Wrap.ref: %Wrap.type = name_ref Wrap, file.%Wrap.decl [concrete = constants.%Wrap.generic]
// CHECK:STDOUT:       %.loc12_34: type = specific_constant @Wrap.as.Doubler.impl.%T.loc11_15.2, @Wrap.as.Doubler.impl(constants.%T.67d) [symbolic = %T (constants.%T.67d)]
// CHECK:STDOUT:       %T.ref: type = name_ref T, %.loc12_34 [symbolic = %T (constants.%T.67d)]
// CHECK:STDOUT:       %Wrap.loc12_35: type = class_type @Wrap, @Wrap(constants.%T.67d) [symbolic = %Wrap.loc12_20 (constants.%Wrap.eda)]
// CHECK:STDOUT:       %.loc12_35.2: Core.Form = init_form %Wrap.loc12_35 [symbolic = %.loc12_35.1 (constants.%.f39)]
// CHECK:STDOUT:       %self.param: @Wrap.as.Doubler.impl.Double.%Wrap.loc12_20 (%Wrap.eda) = value_param call_param0
// CHECK:STDOUT:       %.loc12_20.1: type = splice_block %Self.ref [symbolic = %Wrap.loc12_20 (constants.%Wrap.eda)] {
// CHECK:STDOUT:         %.loc12_20.2: type = specific_constant @Wrap.as.Doubler.impl.%Wrap.loc11_29.2, @Wrap.as.Doubler.impl(constants.%T.67d) [symbolic = %Wrap.loc12_20 (constants.%Wrap.eda)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc12_20.2 [symbolic = %Wrap.loc12_20 (constants.%Wrap.eda)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @Wrap.as.Doubler.impl.Double.%Wrap.loc12_20 (%Wrap.eda) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %return.param: ref @Wrap.as.Doubler.impl.Double.%Wrap.loc12_20 (%Wrap.eda) = out_param call_param1
// CHECK:STDOUT:       %return: ref @Wrap.as.Doubler.impl.Double.%Wrap.loc12_20 (%Wrap.eda) = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Doubler.impl_witness_table = impl_witness_table (%impl_witness_assoc_constant, %Wrap.as.Doubler.impl.Double.decl), @Wrap.as.Doubler.impl [concrete]
// CHECK:STDOUT:     %Doubler.impl_witness.loc11_42.1: <witness> = impl_witness %Doubler.impl_witness_table, @Wrap.as.Doubler.impl(constants.%T.67d) [symbolic = %Doubler.impl_witness.loc11_42.2 (constants.%Doubler.impl_witness.b22)]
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
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic = %T (constants.%T.67d)]
// CHECK:STDOUT:   %Wrap.loc12_20: type = class_type @Wrap, @Wrap(%T) [symbolic = %Wrap.loc12_20 (constants.%Wrap.eda)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Wrap.loc12_20 [symbolic = %pattern_type (constants.%pattern_type.bba)]
// CHECK:STDOUT:   %self.param_patt.loc12_20.2: @Wrap.as.Doubler.impl.Double.%pattern_type (%pattern_type.bba) = value_param_pattern [symbolic = %self.param_patt.loc12_20.2 (constants.%self.param_patt.252)]
// CHECK:STDOUT:   %self.patt.loc12_20.2: @Wrap.as.Doubler.impl.Double.%pattern_type (%pattern_type.bba) = wrapper_binding_pattern self, %self.param_patt.loc12_20.2 [symbolic = %self.patt.loc12_20.2 (constants.%self.patt.c57)]
// CHECK:STDOUT:   %.loc12_35.1: Core.Form = init_form %Wrap.loc12_20 [symbolic = %.loc12_35.1 (constants.%.f39)]
// CHECK:STDOUT:   %return.param_patt.loc12_35.2: @Wrap.as.Doubler.impl.Double.%pattern_type (%pattern_type.bba) = out_param_pattern [symbolic = %return.param_patt.loc12_35.2 (constants.%return.param_patt.00c)]
// CHECK:STDOUT:   %return.patt.loc12_26.2: @Wrap.as.Doubler.impl.Double.%pattern_type (%pattern_type.bba) = return_slot_pattern %return.param_patt.loc12_35.2, %Wrap.loc12_20 [symbolic = %return.patt.loc12_26.2 (constants.%return.patt.6ad)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Wrap.loc12_20 [symbolic = %require_complete (constants.%require_complete.cf2)]
// CHECK:STDOUT:   %Wrap.val: @Wrap.as.Doubler.impl.Double.%Wrap.loc12_20 (%Wrap.eda) = struct_value () [symbolic = %Wrap.val (constants.%Wrap.val.e46)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @Wrap.as.Doubler.impl.Double.%Wrap.loc12_20 (%Wrap.eda)) -> out %return.param: @Wrap.as.Doubler.impl.Double.%Wrap.loc12_20 (%Wrap.eda) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc12_47.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %.loc12_47.2: init @Wrap.as.Doubler.impl.Double.%Wrap.loc12_20 (%Wrap.eda) to %return.param = class_init () [symbolic = %Wrap.val (constants.%Wrap.val.e46)]
// CHECK:STDOUT:     %.loc12_48: init @Wrap.as.Doubler.impl.Double.%Wrap.loc12_20 (%Wrap.eda) = converted %.loc12_47.1, %.loc12_47.2 [symbolic = %Wrap.val (constants.%Wrap.val.e46)]
// CHECK:STDOUT:     return %.loc12_48 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Wrap.as.Doubler.impl(constants.%T.67d) {
// CHECK:STDOUT:   %T.patt.loc11_15.2 => constants.%T.patt.a4c
// CHECK:STDOUT:   %T.loc11_15.1 => constants.%T.67d
// CHECK:STDOUT:   %Wrap.loc11_29.1 => constants.%Wrap.eda
// CHECK:STDOUT:   %.loc11_42 => constants.%.39f
// CHECK:STDOUT:   %Doubler.impl_witness.loc11_42.2 => constants.%Doubler.impl_witness.b22
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Wrap.as.Doubler.impl.Double.type => constants.%Wrap.as.Doubler.impl.Double.type.f52
// CHECK:STDOUT:   %Wrap.as.Doubler.impl.Double => constants.%Wrap.as.Doubler.impl.Double.767
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Wrap.as.Doubler.impl.Double(constants.%T.67d) {
// CHECK:STDOUT:   %T => constants.%T.67d
// CHECK:STDOUT:   %Wrap.loc12_20 => constants.%Wrap.eda
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bba
// CHECK:STDOUT:   %self.param_patt.loc12_20.2 => constants.%self.param_patt.252
// CHECK:STDOUT:   %self.patt.loc12_20.2 => constants.%self.patt.c57
// CHECK:STDOUT:   %.loc12_35.1 => constants.%.f39
// CHECK:STDOUT:   %return.param_patt.loc12_35.2 => constants.%return.param_patt.00c
// CHECK:STDOUT:   %return.patt.loc12_26.2 => constants.%return.patt.6ad
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Wrap.as.Doubler.impl(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc11_15.2 => constants.%T.patt.a4c
// CHECK:STDOUT:   %T.loc11_15.1 => constants.%i32
// CHECK:STDOUT:   %Wrap.loc11_29.1 => constants.%Wrap.cab
// CHECK:STDOUT:   %.loc11_42 => constants.%.91b
// CHECK:STDOUT:   %Doubler.impl_witness.loc11_42.2 => constants.%Doubler.impl_witness.08e
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Wrap.as.Doubler.impl.Double.type => constants.%Wrap.as.Doubler.impl.Double.type.fac
// CHECK:STDOUT:   %Wrap.as.Doubler.impl.Double => constants.%Wrap.as.Doubler.impl.Double.a9e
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
