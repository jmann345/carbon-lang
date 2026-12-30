// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/variadics/hetero_pack.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/variadics/hetero_pack.carbon

// --- call.carbon
library "[[@TEST_NAME]]";

interface Code {
  fn Get(self) -> i64;
}

class A {}
impl A as Code {
  fn Get(unused self) -> i64 { return 1; }
}

class B {}
impl B as Code {
  fn Get(unused self) -> i64 { return 2; }
}

fn Consume(x: i64);

//@dump-sem-ir-begin
fn ForEach[... each T: Code](... each x: each T) {
  ... Consume(each x.Get());
}
//@dump-sem-ir-end

fn Call(a: A, b: B) {
  //@dump-sem-ir-begin
  ForEach(a, b, a);
  ForEach();
  //@dump-sem-ir-end
}

// --- type_pack.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Count[... each T: type](... unused each x: each T) {}
//@dump-sem-ir-end

fn Call() {
  //@dump-sem-ir-begin
  Count(1 as i64, true);
  Count();
  //@dump-sem-ir-end
}

// --- forward.carbon
library "[[@TEST_NAME]]";

interface Code {
  fn Get(self) -> i64;
}

fn ForEach[... each T: Code](... unused each x: each T) {}

//@dump-sem-ir-begin
fn Forward[... each U: Code](... each y: each U) {
  ForEach(... each y);
}
//@dump-sem-ir-end

// --- method.carbon
library "[[@TEST_NAME]]";

interface Code {
  fn Get(self) -> i64;
}

class A {}
impl A as Code {
  fn Get(unused self) -> i64 { return 1; }
}

class C {
  fn F[... each T: Code](unused self, ... unused each x: each T) {}
}

fn Call(c: C, a: A) {
  //@dump-sem-ir-begin
  c.F(a, a);
  //@dump-sem-ir-end
}

// --- qualified_member.carbon
library "[[@TEST_NAME]]";

interface Code {
  fn Get(self) -> i64;
}

fn Consume(x: i64);

//@dump-sem-ir-begin
fn ForEach[... each T: Code](... each x: each T) {
  ... Consume(each x.(Code.Get)());
}
//@dump-sem-ir-end

// --- template_outer.carbon
library "[[@TEST_NAME]]";

interface HasV {
  fn V(self) -> i64;
}

class G {
  var n: i64;
}

impl i64 as HasV {
  fn V(self) -> i64 { return self; }
}

impl bool as HasV {
  fn V(unused self) -> i64 { return 10; }
}

fn Consume(n: i64, v: i64);

//@dump-sem-ir-begin
fn F[template U: type, ... each T: HasV](u: U, ... each x: each T) {
  ... Consume(u.n, each x.V());
}
//@dump-sem-ir-end

fn Call(g: G) {
  F(g, 1 as i64, true);
}

// --- traits.h

template<typename T> struct Traits {
  static constexpr int size = sizeof(T);
};

// --- cpp_template_outer.carbon
library "[[@TEST_NAME]]";

import Cpp library "traits.h";

fn One[V: type](unused v: V) -> i32 { return 1; }

fn Consume(n: i32, m: i32);

//@dump-sem-ir-begin
fn F[U: type, ... each T: type](unused u: U, ... each x: each T) {
  ... Consume(Cpp.Traits(U).size, One(each x));
}
//@dump-sem-ir-end

fn Call() {
  F(1 as i32, true, 2 as i64);
}

// --- generic_caller.carbon
library "[[@TEST_NAME]]";

interface Code {
  fn Get(self) -> i64;
}

fn Consume(x: i64);

fn ForEach[... each T: Code](... each x: each T) {
  ... Consume(each x.Get());
}

//@dump-sem-ir-begin
fn Caller[T: Code, U: Code](x: T, y: U) {
  ForEach(x, y, x);
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- call.carbon = $call
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Code.type: type = facet_type <@Code> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Code.assoc_type: type = assoc_entity_type @Code [concrete]
// CHECK:STDOUT:   %assoc0.37d: %Code.assoc_type = assoc_entity element0, @Code.WithSelf.%Code.WithSelf.Get.decl [concrete]
// CHECK:STDOUT:   %A: type = class_type @A [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %Code.impl_witness.a79: <witness> = impl_witness @A.as.Code.impl.%Code.impl_witness_table [concrete]
// CHECK:STDOUT:   %Code.facet.127: %Code.type = facet_value %A, (%Code.impl_witness.a79) [concrete]
// CHECK:STDOUT:   %ptr.c28: type = ptr_type %empty_struct_type [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %B: type = class_type @B [concrete]
// CHECK:STDOUT:   %Code.impl_witness.da9: <witness> = impl_witness @B.as.Code.impl.%Code.impl_witness_table [concrete]
// CHECK:STDOUT:   %Code.facet.3cd: %Code.type = facet_value %B, (%Code.impl_witness.da9) [concrete]
// CHECK:STDOUT:   %Consume.type: type = fn_type @Consume [concrete]
// CHECK:STDOUT:   %Consume: %Consume.type = struct_value () [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.86a: type = pack_type %Code.type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.493: type = pattern_type %pack_type.86a [symbolic]
// CHECK:STDOUT:   %T.patt.a6b: %pattern_type.493 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.202: %pack_type.86a = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.75c: %pattern_type.493 = pack_expansion_pattern %T.patt.a6b, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.b9c: %Code.type = pack_element %T.202, %.4ee [symbolic]
// CHECK:STDOUT:   %as_type.648: type = facet_access_type %.b9c [symbolic]
// CHECK:STDOUT:   %pack_type.d03: type = pack_type %T.202, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.804: type = pattern_type %pack_type.d03 [symbolic]
// CHECK:STDOUT:   %x.param_patt.0c6: %pattern_type.804 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.e63: %pattern_type.804 = wrapper_binding_pattern x, %x.param_patt.0c6 [symbolic]
// CHECK:STDOUT:   %.38d5: %pattern_type.804 = pack_expansion_pattern %x.patt.e63, invalid [symbolic]
// CHECK:STDOUT:   %ForEach.type: type = fn_type @ForEach [concrete]
// CHECK:STDOUT:   %ForEach: %ForEach.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.115: <witness> = require_complete_type %pack_type.d03 [symbolic]
// CHECK:STDOUT:   %require_complete.2d8: <witness> = require_complete_type %as_type.648 [symbolic]
// CHECK:STDOUT:   %Code.WithSelf.Get.type.cf2: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%.b9c) [symbolic]
// CHECK:STDOUT:   %Code.lookup_impl_witness.cea: <witness> = lookup_impl_witness %.b9c, @Code [symbolic]
// CHECK:STDOUT:   %.073: type = fn_type_with_self_type %Code.WithSelf.Get.type.cf2, %.b9c [symbolic]
// CHECK:STDOUT:   %impl.elem0.326: %.073 = impl_witness_access %Code.lookup_impl_witness.cea, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.188: <specific function> = specific_impl_function %impl.elem0.326, @Code.WithSelf.Get(%.b9c) [symbolic]
// CHECK:STDOUT:   %tuple.type.05e: type = tuple_type (%A, %B, %A) [concrete]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %pack_type.dba: type = pack_type type, %int_3 [concrete]
// CHECK:STDOUT:   %.f17: %pack_type.dba = pack_value (%A, %B, %A) [concrete]
// CHECK:STDOUT:   %pack_type.65a: type = pack_type %Code.type, %int_3 [concrete]
// CHECK:STDOUT:   %.d8c: %pack_type.65a = pack_value (%Code.facet.127, %Code.facet.3cd, %Code.facet.127) [concrete]
// CHECK:STDOUT:   %pattern_type.097: type = pattern_type %pack_type.65a [concrete]
// CHECK:STDOUT:   %T.patt.7b9: %pattern_type.097 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.47b: %pattern_type.097 = pack_expansion_pattern %T.patt.7b9, %arity.patt [symbolic]
// CHECK:STDOUT:   %.02f: %Code.type = pack_element %.d8c, %.4ee [symbolic]
// CHECK:STDOUT:   %as_type.a6a: type = facet_access_type %.02f [symbolic]
// CHECK:STDOUT:   %pack_type.8d4: type = pack_type %.d8c, %int_3 [concrete]
// CHECK:STDOUT:   %pattern_type.5b1: type = pattern_type %pack_type.8d4 [concrete]
// CHECK:STDOUT:   %x.param_patt.196: %pattern_type.5b1 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.2eb: %pattern_type.5b1 = wrapper_binding_pattern x, %x.param_patt.196 [concrete]
// CHECK:STDOUT:   %.af1: %pattern_type.5b1 = pack_expansion_pattern %x.patt.2eb, invalid [concrete]
// CHECK:STDOUT:   %ForEach.specific_fn.a14: <specific function> = specific_function %ForEach, @ForEach(%int_3, %.d8c) [concrete]
// CHECK:STDOUT:   %.b22: %pack_type.dba = pack_value (%ptr.c28, %ptr.c28, %ptr.c28) [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %pack_type.258: type = pack_type type, %int_0 [concrete]
// CHECK:STDOUT:   %.942: %pack_type.258 = pack_value () [concrete]
// CHECK:STDOUT:   %pack_type.e9d: type = pack_type %Code.type, %int_0 [concrete]
// CHECK:STDOUT:   %.ada: %pack_type.e9d = pack_value () [concrete]
// CHECK:STDOUT:   %pattern_type.7fe: type = pattern_type %pack_type.e9d [concrete]
// CHECK:STDOUT:   %T.patt.c31: %pattern_type.7fe = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.e59: %pattern_type.7fe = pack_expansion_pattern %T.patt.c31, %arity.patt [symbolic]
// CHECK:STDOUT:   %.b8f: %Code.type = pack_element %.ada, %.4ee [symbolic]
// CHECK:STDOUT:   %as_type.3b0: type = facet_access_type %.b8f [symbolic]
// CHECK:STDOUT:   %pack_type.9ee: type = pack_type %.ada, %int_0 [concrete]
// CHECK:STDOUT:   %pattern_type.cfa: type = pattern_type %pack_type.9ee [concrete]
// CHECK:STDOUT:   %x.param_patt.f9e: %pattern_type.cfa = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.870: %pattern_type.cfa = wrapper_binding_pattern x, %x.param_patt.f9e [concrete]
// CHECK:STDOUT:   %.8c8: %pattern_type.cfa = pack_expansion_pattern %x.patt.870, invalid [concrete]
// CHECK:STDOUT:   %ForEach.specific_fn.53f: <specific function> = specific_function %ForEach, @ForEach(%int_0, %.ada) [concrete]
// CHECK:STDOUT:   %.0e2: %pack_type.9ee = pack_value () [concrete]
// CHECK:STDOUT:   %complete_type.271: <witness> = complete_type_witness %pack_type.8d4 [concrete]
// CHECK:STDOUT:   %require_complete.2cf: <witness> = require_complete_type %as_type.a6a [symbolic]
// CHECK:STDOUT:   %Code.WithSelf.Get.type.5d8: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%.02f) [symbolic]
// CHECK:STDOUT:   %.828: type = fn_type_with_self_type %Code.WithSelf.Get.type.5d8, %.02f [symbolic]
// CHECK:STDOUT:   %Code.lookup_impl_witness.7eb: <witness> = lookup_impl_witness %.02f, @Code [symbolic]
// CHECK:STDOUT:   %impl.elem0.cf4: %.828 = impl_witness_access %Code.lookup_impl_witness.7eb, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.0c2: <specific function> = specific_impl_function %impl.elem0.cf4, @Code.WithSelf.Get(%.02f) [symbolic]
// CHECK:STDOUT:   %complete_type.03a: <witness> = complete_type_witness %pack_type.9ee [concrete]
// CHECK:STDOUT:   %require_complete.940: <witness> = require_complete_type %as_type.3b0 [symbolic]
// CHECK:STDOUT:   %Code.WithSelf.Get.type.727: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%.b8f) [symbolic]
// CHECK:STDOUT:   %.38d2: type = fn_type_with_self_type %Code.WithSelf.Get.type.727, %.b8f [symbolic]
// CHECK:STDOUT:   %Code.lookup_impl_witness.838: <witness> = lookup_impl_witness %.b8f, @Code [symbolic]
// CHECK:STDOUT:   %impl.elem0.020: %.38d2 = impl_witness_access %Code.lookup_impl_witness.838, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.f95: <specific function> = specific_impl_function %impl.elem0.020, @Code.WithSelf.Get(%.b8f) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %ForEach.decl: %ForEach.type = fn_decl @ForEach [concrete = constants.%ForEach] {
// CHECK:STDOUT:     %arity.patt.loc20_12.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc20_12.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc20_22.1: @ForEach.%pattern_type.loc20_22 (%pattern_type.493) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc20_22.2 (constants.%T.patt.a6b)]
// CHECK:STDOUT:     %.loc20_12.1: @ForEach.%pattern_type.loc20_22 (%pattern_type.493) = pack_expansion_pattern %T.patt.loc20_22.1, %arity.patt.loc20_12.1 [symbolic = %.loc20_12.2 (constants.%.75c)]
// CHECK:STDOUT:     %x.param_patt.loc20_40.1: @ForEach.%pattern_type.loc20_40 (%pattern_type.804) = value_param_pattern [symbolic = %x.param_patt.loc20_40.2 (constants.%x.param_patt.0c6)]
// CHECK:STDOUT:     %x.patt.loc20_40.1: @ForEach.%pattern_type.loc20_40 (%pattern_type.804) = wrapper_binding_pattern x, %x.param_patt.loc20_40.1 [symbolic = %x.patt.loc20_40.2 (constants.%x.patt.e63)]
// CHECK:STDOUT:     %.loc20_30.1: @ForEach.%pattern_type.loc20_40 (%pattern_type.804) = pack_expansion_pattern %x.patt.loc20_40.1, invalid [symbolic = %.loc20_30.2 (constants.%.38d5)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %arity.loc20_12.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc20_12.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc20_24: type = splice_block %Code.ref [concrete = constants.%Code.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Code.ref: type = name_ref Code, file.%Code.decl [concrete = constants.%Code.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc20_22.2: @ForEach.%pack_type.loc20_22 (%pack_type.86a) = symbolic_binding T, 1 [symbolic = %T.loc20_22.1 (constants.%T.202)]
// CHECK:STDOUT:     %x.param: @ForEach.%pack_type.loc20_40 (%pack_type.d03) = value_param call_param0
// CHECK:STDOUT:     %.loc20_42.3: type = splice_block %.loc20_42.6 [symbolic = %as_type.loc20_42.1 (constants.%as_type.648)] {
// CHECK:STDOUT:       %T.ref: @ForEach.%pack_type.loc20_22 (%pack_type.86a) = name_ref T, %T.loc20_22.2 [symbolic = %T.loc20_22.1 (constants.%T.202)]
// CHECK:STDOUT:       %.loc20_42.4: Core.IntLiteral = pack_index [symbolic = %.loc20_42.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc20_42.5: %Code.type = pack_element %T.ref, %.loc20_42.4 [symbolic = %.loc20_42.2 (constants.%.b9c)]
// CHECK:STDOUT:       %as_type.loc20_42.2: type = facet_access_type %.loc20_42.5 [symbolic = %as_type.loc20_42.1 (constants.%as_type.648)]
// CHECK:STDOUT:       %.loc20_42.6: type = converted %.loc20_42.5, %as_type.loc20_42.2 [symbolic = %as_type.loc20_42.1 (constants.%as_type.648)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @ForEach.%pack_type.loc20_40 (%pack_type.d03) = wrapper_binding x, %x.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @ForEach(%arity.loc20_12.2: Core.IntLiteral, %T.loc20_22.2: @ForEach.%pack_type.loc20_22 (%pack_type.86a)) {
// CHECK:STDOUT:   %arity.patt.loc20_12.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc20_12.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc20_12.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc20_12.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc20_22: type = pack_type constants.%Code.type, %arity.loc20_12.1 [symbolic = %pack_type.loc20_22 (constants.%pack_type.86a)]
// CHECK:STDOUT:   %pattern_type.loc20_22: type = pattern_type %pack_type.loc20_22 [symbolic = %pattern_type.loc20_22 (constants.%pattern_type.493)]
// CHECK:STDOUT:   %T.patt.loc20_22.2: @ForEach.%pattern_type.loc20_22 (%pattern_type.493) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc20_22.2 (constants.%T.patt.a6b)]
// CHECK:STDOUT:   %T.loc20_22.1: @ForEach.%pack_type.loc20_22 (%pack_type.86a) = symbolic_binding T, 1 [symbolic = %T.loc20_22.1 (constants.%T.202)]
// CHECK:STDOUT:   %.loc20_12.2: @ForEach.%pattern_type.loc20_22 (%pattern_type.493) = pack_expansion_pattern %T.patt.loc20_22.2, %arity.patt.loc20_12.2 [symbolic = %.loc20_12.2 (constants.%.75c)]
// CHECK:STDOUT:   %.loc20_42.1: Core.IntLiteral = pack_index [symbolic = %.loc20_42.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc20_42.2: %Code.type = pack_element %T.loc20_22.1, %.loc20_42.1 [symbolic = %.loc20_42.2 (constants.%.b9c)]
// CHECK:STDOUT:   %as_type.loc20_42.1: type = facet_access_type %.loc20_42.2 [symbolic = %as_type.loc20_42.1 (constants.%as_type.648)]
// CHECK:STDOUT:   %pack_type.loc20_40: type = pack_type %T.loc20_22.1, %arity.loc20_12.1 [symbolic = %pack_type.loc20_40 (constants.%pack_type.d03)]
// CHECK:STDOUT:   %pattern_type.loc20_40: type = pattern_type %pack_type.loc20_40 [symbolic = %pattern_type.loc20_40 (constants.%pattern_type.804)]
// CHECK:STDOUT:   %x.param_patt.loc20_40.2: @ForEach.%pattern_type.loc20_40 (%pattern_type.804) = value_param_pattern [symbolic = %x.param_patt.loc20_40.2 (constants.%x.param_patt.0c6)]
// CHECK:STDOUT:   %x.patt.loc20_40.2: @ForEach.%pattern_type.loc20_40 (%pattern_type.804) = wrapper_binding_pattern x, %x.param_patt.loc20_40.2 [symbolic = %x.patt.loc20_40.2 (constants.%x.patt.e63)]
// CHECK:STDOUT:   %.loc20_30.2: @ForEach.%pattern_type.loc20_40 (%pattern_type.804) = pack_expansion_pattern %x.patt.loc20_40.2, invalid [symbolic = %.loc20_30.2 (constants.%.38d5)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc20: <witness> = require_complete_type %pack_type.loc20_40 [symbolic = %require_complete.loc20 (constants.%require_complete.115)]
// CHECK:STDOUT:   %require_complete.loc21: <witness> = require_complete_type %as_type.loc20_42.1 [symbolic = %require_complete.loc21 (constants.%require_complete.2d8)]
// CHECK:STDOUT:   %Code.WithSelf.Get.type: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%.loc20_42.2) [symbolic = %Code.WithSelf.Get.type (constants.%Code.WithSelf.Get.type.cf2)]
// CHECK:STDOUT:   %.loc21_21: type = fn_type_with_self_type %Code.WithSelf.Get.type, %.loc20_42.2 [symbolic = %.loc21_21 (constants.%.073)]
// CHECK:STDOUT:   %Code.lookup_impl_witness: <witness> = lookup_impl_witness %.loc20_42.2, @Code [symbolic = %Code.lookup_impl_witness (constants.%Code.lookup_impl_witness.cea)]
// CHECK:STDOUT:   %impl.elem0.loc21_21.2: @ForEach.%.loc21_21 (%.073) = impl_witness_access %Code.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc21_21.2 (constants.%impl.elem0.326)]
// CHECK:STDOUT:   %specific_impl_fn.loc21_21.2: <specific function> = specific_impl_function %impl.elem0.loc21_21.2, @Code.WithSelf.Get(%.loc20_42.2) [symbolic = %specific_impl_fn.loc21_21.2 (constants.%specific_impl_fn.188)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @ForEach.%pack_type.loc20_40 (%pack_type.d03)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     pack_expansion_statement %arity.loc20_12.2 {
// CHECK:STDOUT:       %Consume.ref: %Consume.type = name_ref Consume, file.%Consume.decl [concrete = constants.%Consume]
// CHECK:STDOUT:       %x.ref: @ForEach.%pack_type.loc20_40 (%pack_type.d03) = name_ref x, %x
// CHECK:STDOUT:       %.loc21_15.1: Core.IntLiteral = pack_index [symbolic = %.loc20_42.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc21_15.2: Core.IntLiteral = pack_index [symbolic = %.loc20_42.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc21_15.3: %Code.type = pack_element constants.%T.202, %.loc21_15.2 [symbolic = %.loc20_42.2 (constants.%.b9c)]
// CHECK:STDOUT:       %as_type.loc21: type = facet_access_type %.loc21_15.3 [symbolic = %as_type.loc20_42.1 (constants.%as_type.648)]
// CHECK:STDOUT:       %.loc21_15.4: type = converted %.loc21_15.3, %as_type.loc21 [symbolic = %as_type.loc20_42.1 (constants.%as_type.648)]
// CHECK:STDOUT:       %.loc21_15.5: @ForEach.%as_type.loc20_42.1 (%as_type.648) = pack_element %x.ref, %.loc21_15.1
// CHECK:STDOUT:       %Get.ref: %Code.assoc_type = name_ref Get, @Code.WithSelf.%assoc0 [concrete = constants.%assoc0.37d]
// CHECK:STDOUT:       %impl.elem0.loc21_21.1: @ForEach.%.loc21_21 (%.073) = impl_witness_access constants.%Code.lookup_impl_witness.cea, element0 [symbolic = %impl.elem0.loc21_21.2 (constants.%impl.elem0.326)]
// CHECK:STDOUT:       %bound_method.loc21_21: <bound method> = bound_method %.loc21_15.5, %impl.elem0.loc21_21.1
// CHECK:STDOUT:       %specific_impl_fn.loc21_21.1: <specific function> = specific_impl_function %impl.elem0.loc21_21.1, @Code.WithSelf.Get(constants.%.b9c) [symbolic = %specific_impl_fn.loc21_21.2 (constants.%specific_impl_fn.188)]
// CHECK:STDOUT:       %bound_method.loc21_26: <bound method> = bound_method %.loc21_15.5, %specific_impl_fn.loc21_21.1
// CHECK:STDOUT:       %Code.WithSelf.Get.call: init %i64 = call %bound_method.loc21_26(%.loc21_15.5)
// CHECK:STDOUT:       %.loc21_26.1: %i64 = value_of_initializer %Code.WithSelf.Get.call
// CHECK:STDOUT:       %.loc21_26.2: %i64 = converted %Code.WithSelf.Get.call, %.loc21_26.1
// CHECK:STDOUT:       %Consume.call: init %empty_tuple.type = call %Consume.ref(%.loc21_26.2)
// CHECK:STDOUT:     }
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_26.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_26.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_27(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%a.param: %A, %b.param: %B) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %ForEach.ref.loc27: %ForEach.type = name_ref ForEach, file.%ForEach.decl [concrete = constants.%ForEach]
// CHECK:STDOUT:   %a.ref.loc27_11: %A = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %B = name_ref b, %b
// CHECK:STDOUT:   %a.ref.loc27_17: %A = name_ref a, %a
// CHECK:STDOUT:   %.loc27_11.1: %tuple.type.05e = pack_literal (%a.ref.loc27_11, %b.ref, %a.ref.loc27_17)
// CHECK:STDOUT:   %int_3.loc27_18.1: Core.IntLiteral = int_value 3 [concrete = constants.%int_3]
// CHECK:STDOUT:   %.loc27_18.1: %pack_type.dba = pack_value (constants.%A, constants.%B, constants.%A) [concrete = constants.%.f17]
// CHECK:STDOUT:   %int_3.loc27_18.2: Core.IntLiteral = int_value 3 [concrete = constants.%int_3]
// CHECK:STDOUT:   %.loc27_18.2: %pack_type.dba = pack_value (constants.%A, constants.%B, constants.%A) [concrete = constants.%.f17]
// CHECK:STDOUT:   %Code.facet.loc27_18.1: %Code.type = facet_value constants.%A, (constants.%Code.impl_witness.a79) [concrete = constants.%Code.facet.127]
// CHECK:STDOUT:   %.loc27_18.3: %Code.type = converted constants.%A, %Code.facet.loc27_18.1 [concrete = constants.%Code.facet.127]
// CHECK:STDOUT:   %Code.facet.loc27_18.2: %Code.type = facet_value constants.%B, (constants.%Code.impl_witness.da9) [concrete = constants.%Code.facet.3cd]
// CHECK:STDOUT:   %.loc27_18.4: %Code.type = converted constants.%B, %Code.facet.loc27_18.2 [concrete = constants.%Code.facet.3cd]
// CHECK:STDOUT:   %Code.facet.loc27_18.3: %Code.type = facet_value constants.%A, (constants.%Code.impl_witness.a79) [concrete = constants.%Code.facet.127]
// CHECK:STDOUT:   %.loc27_18.5: %Code.type = converted constants.%A, %Code.facet.loc27_18.3 [concrete = constants.%Code.facet.127]
// CHECK:STDOUT:   %.loc27_18.6: %pack_type.65a = pack_value (%.loc27_18.3, %.loc27_18.4, %.loc27_18.5) [concrete = constants.%.d8c]
// CHECK:STDOUT:   %.loc27_18.7: %pack_type.65a = converted constants.%.f17, %.loc27_18.6 [concrete = constants.%.d8c]
// CHECK:STDOUT:   %ForEach.specific_fn.loc27: <specific function> = specific_function %ForEach.ref.loc27, @ForEach(constants.%int_3, constants.%.d8c) [concrete = constants.%ForEach.specific_fn.a14]
// CHECK:STDOUT:   %.loc27_11.2: %pack_type.dba = pack_value (constants.%ptr.c28, constants.%ptr.c28, constants.%ptr.c28) [concrete = constants.%.b22]
// CHECK:STDOUT:   %.loc27_11.3: %pack_type.8d4 = pack_value (%a.ref.loc27_11, %b.ref, %a.ref.loc27_17)
// CHECK:STDOUT:   %.loc27_11.4: %pack_type.8d4 = converted %.loc27_11.1, %.loc27_11.3
// CHECK:STDOUT:   %ForEach.call.loc27: init %empty_tuple.type = call %ForEach.specific_fn.loc27(%.loc27_11.4)
// CHECK:STDOUT:   %ForEach.ref.loc28: %ForEach.type = name_ref ForEach, file.%ForEach.decl [concrete = constants.%ForEach]
// CHECK:STDOUT:   %.loc28_11.1: %empty_tuple.type = pack_literal ()
// CHECK:STDOUT:   %int_0.loc28_11.1: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc28_11.2: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %int_0.loc28_11.2: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc28_11.3: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %.loc28_11.4: %pack_type.e9d = pack_value () [concrete = constants.%.ada]
// CHECK:STDOUT:   %.loc28_11.5: %pack_type.e9d = converted constants.%.942, %.loc28_11.4 [concrete = constants.%.ada]
// CHECK:STDOUT:   %ForEach.specific_fn.loc28: <specific function> = specific_function %ForEach.ref.loc28, @ForEach(constants.%int_0, constants.%.ada) [concrete = constants.%ForEach.specific_fn.53f]
// CHECK:STDOUT:   %.loc28_11.6: %pack_type.9ee = pack_value () [concrete = constants.%.0e2]
// CHECK:STDOUT:   %.loc28_11.7: %pack_type.9ee = converted %.loc28_11.1, %.loc28_11.6 [concrete = constants.%.0e2]
// CHECK:STDOUT:   %ForEach.call.loc28: init %empty_tuple.type = call %ForEach.specific_fn.loc28(%.loc28_11.7)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ForEach(constants.%arity, constants.%T.202) {
// CHECK:STDOUT:   %arity.patt.loc20_12.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc20_12.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc20_22 => constants.%pack_type.86a
// CHECK:STDOUT:   %pattern_type.loc20_22 => constants.%pattern_type.493
// CHECK:STDOUT:   %T.patt.loc20_22.2 => constants.%T.patt.a6b
// CHECK:STDOUT:   %T.loc20_22.1 => constants.%T.202
// CHECK:STDOUT:   %.loc20_12.2 => constants.%.75c
// CHECK:STDOUT:   %.loc20_42.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc20_42.2 => constants.%.b9c
// CHECK:STDOUT:   %as_type.loc20_42.1 => constants.%as_type.648
// CHECK:STDOUT:   %pack_type.loc20_40 => constants.%pack_type.d03
// CHECK:STDOUT:   %pattern_type.loc20_40 => constants.%pattern_type.804
// CHECK:STDOUT:   %x.param_patt.loc20_40.2 => constants.%x.param_patt.0c6
// CHECK:STDOUT:   %x.patt.loc20_40.2 => constants.%x.patt.e63
// CHECK:STDOUT:   %.loc20_30.2 => constants.%.38d5
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ForEach(constants.%int_3, constants.%.d8c) {
// CHECK:STDOUT:   %arity.patt.loc20_12.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc20_12.1 => constants.%int_3
// CHECK:STDOUT:   %pack_type.loc20_22 => constants.%pack_type.65a
// CHECK:STDOUT:   %pattern_type.loc20_22 => constants.%pattern_type.097
// CHECK:STDOUT:   %T.patt.loc20_22.2 => constants.%T.patt.7b9
// CHECK:STDOUT:   %T.loc20_22.1 => constants.%.d8c
// CHECK:STDOUT:   %.loc20_12.2 => constants.%.47b
// CHECK:STDOUT:   %.loc20_42.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc20_42.2 => constants.%.02f
// CHECK:STDOUT:   %as_type.loc20_42.1 => constants.%as_type.a6a
// CHECK:STDOUT:   %pack_type.loc20_40 => constants.%pack_type.8d4
// CHECK:STDOUT:   %pattern_type.loc20_40 => constants.%pattern_type.5b1
// CHECK:STDOUT:   %x.param_patt.loc20_40.2 => constants.%x.param_patt.196
// CHECK:STDOUT:   %x.patt.loc20_40.2 => constants.%x.patt.2eb
// CHECK:STDOUT:   %.loc20_30.2 => constants.%.af1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc20 => constants.%complete_type.271
// CHECK:STDOUT:   %require_complete.loc21 => constants.%require_complete.2cf
// CHECK:STDOUT:   %Code.WithSelf.Get.type => constants.%Code.WithSelf.Get.type.5d8
// CHECK:STDOUT:   %.loc21_21 => constants.%.828
// CHECK:STDOUT:   %Code.lookup_impl_witness => constants.%Code.lookup_impl_witness.7eb
// CHECK:STDOUT:   %impl.elem0.loc21_21.2 => constants.%impl.elem0.cf4
// CHECK:STDOUT:   %specific_impl_fn.loc21_21.2 => constants.%specific_impl_fn.0c2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ForEach(constants.%int_0, constants.%.ada) {
// CHECK:STDOUT:   %arity.patt.loc20_12.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc20_12.1 => constants.%int_0
// CHECK:STDOUT:   %pack_type.loc20_22 => constants.%pack_type.e9d
// CHECK:STDOUT:   %pattern_type.loc20_22 => constants.%pattern_type.7fe
// CHECK:STDOUT:   %T.patt.loc20_22.2 => constants.%T.patt.c31
// CHECK:STDOUT:   %T.loc20_22.1 => constants.%.ada
// CHECK:STDOUT:   %.loc20_12.2 => constants.%.e59
// CHECK:STDOUT:   %.loc20_42.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc20_42.2 => constants.%.b8f
// CHECK:STDOUT:   %as_type.loc20_42.1 => constants.%as_type.3b0
// CHECK:STDOUT:   %pack_type.loc20_40 => constants.%pack_type.9ee
// CHECK:STDOUT:   %pattern_type.loc20_40 => constants.%pattern_type.cfa
// CHECK:STDOUT:   %x.param_patt.loc20_40.2 => constants.%x.param_patt.f9e
// CHECK:STDOUT:   %x.patt.loc20_40.2 => constants.%x.patt.870
// CHECK:STDOUT:   %.loc20_30.2 => constants.%.8c8
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc20 => constants.%complete_type.03a
// CHECK:STDOUT:   %require_complete.loc21 => constants.%require_complete.940
// CHECK:STDOUT:   %Code.WithSelf.Get.type => constants.%Code.WithSelf.Get.type.727
// CHECK:STDOUT:   %.loc21_21 => constants.%.38d2
// CHECK:STDOUT:   %Code.lookup_impl_witness => constants.%Code.lookup_impl_witness.838
// CHECK:STDOUT:   %impl.elem0.loc21_21.2 => constants.%impl.elem0.020
// CHECK:STDOUT:   %specific_impl_fn.loc21_21.2 => constants.%specific_impl_fn.f95
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- type_pack.carbon = $type_pack
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.601: type = pack_type type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.8bd: type = pattern_type %pack_type.601 [symbolic]
// CHECK:STDOUT:   %T.patt.ad8: %pattern_type.8bd = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.730: %pack_type.601 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.994: %pattern_type.8bd = pack_expansion_pattern %T.patt.ad8, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.3fb: type = pack_element %T.730, %.4ee [symbolic]
// CHECK:STDOUT:   %pack_type.fb2: type = pack_type %T.730, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.e72: type = pattern_type %pack_type.fb2 [symbolic]
// CHECK:STDOUT:   %x.param_patt.ae9: %pattern_type.e72 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.77c: %pattern_type.e72 = wrapper_binding_pattern x, %x.param_patt.ae9 [symbolic]
// CHECK:STDOUT:   %.410: %pattern_type.e72 = pack_expansion_pattern %x.patt.77c, invalid [symbolic]
// CHECK:STDOUT:   %Count.type: type = fn_type @Count [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Count: %Count.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.646: <witness> = require_complete_type %pack_type.fb2 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %As.type.19e: type = facet_type <@As, @As(%i64)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.465: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.34c: %Core.IntLiteral.as.As.impl.Convert.type.465 = struct_value () [symbolic]
// CHECK:STDOUT:   %As.impl_witness.332: <witness> = impl_witness imports.%As.impl_witness_table.8db, @Core.IntLiteral.as.As.impl(%int_64) [concrete]
// CHECK:STDOUT:   %As.facet: %As.type.19e = facet_value Core.IntLiteral, (%As.impl_witness.332) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.3f5: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%i64, %As.facet) [concrete]
// CHECK:STDOUT:   %.d0c: type = fn_type_with_self_type %As.WithSelf.Convert.type.3f5, %As.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.d9d: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.861: %Core.IntLiteral.as.As.impl.Convert.type.d9d = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.As.impl.Convert.861 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.As.impl.Convert.861, @Core.IntLiteral.as.As.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.836: %i64 = int_value 1 [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%i64, bool) [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.b7f: type = pack_type type, %int_2 [concrete]
// CHECK:STDOUT:   %.7aa: %pack_type.b7f = pack_value (%i64, bool) [concrete]
// CHECK:STDOUT:   %pattern_type.ce9: type = pattern_type %pack_type.b7f [concrete]
// CHECK:STDOUT:   %T.patt.d4f: %pattern_type.ce9 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.572: %pattern_type.ce9 = pack_expansion_pattern %T.patt.d4f, %arity.patt [symbolic]
// CHECK:STDOUT:   %.e37: type = pack_element %.7aa, %.4ee [symbolic]
// CHECK:STDOUT:   %pack_type.aa2: type = pack_type %.7aa, %int_2 [concrete]
// CHECK:STDOUT:   %pattern_type.2a9: type = pattern_type %pack_type.aa2 [concrete]
// CHECK:STDOUT:   %x.param_patt.a8f: %pattern_type.2a9 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.d22: %pattern_type.2a9 = wrapper_binding_pattern x, %x.param_patt.a8f [concrete]
// CHECK:STDOUT:   %.ede: %pattern_type.2a9 = pack_expansion_pattern %x.patt.d22, invalid [concrete]
// CHECK:STDOUT:   %Count.specific_fn.7e0: <specific function> = specific_function %Count, @Count(%int_2, %.7aa) [concrete]
// CHECK:STDOUT:   %.ae3: %pack_type.aa2 = pack_value (%int_1.836, %true) [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %pack_type.258: type = pack_type type, %int_0 [concrete]
// CHECK:STDOUT:   %.942: %pack_type.258 = pack_value () [concrete]
// CHECK:STDOUT:   %pattern_type.118: type = pattern_type %pack_type.258 [concrete]
// CHECK:STDOUT:   %T.patt.453: %pattern_type.118 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.c40: %pattern_type.118 = pack_expansion_pattern %T.patt.453, %arity.patt [symbolic]
// CHECK:STDOUT:   %.985: type = pack_element %.942, %.4ee [symbolic]
// CHECK:STDOUT:   %pack_type.487: type = pack_type %.942, %int_0 [concrete]
// CHECK:STDOUT:   %pattern_type.0bd: type = pattern_type %pack_type.487 [concrete]
// CHECK:STDOUT:   %x.param_patt.f70: %pattern_type.0bd = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.abd: %pattern_type.0bd = wrapper_binding_pattern x, %x.param_patt.f70 [concrete]
// CHECK:STDOUT:   %.c47: %pattern_type.0bd = pack_expansion_pattern %x.patt.abd, invalid [concrete]
// CHECK:STDOUT:   %Count.specific_fn.faa: <specific function> = specific_function %Count, @Count(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %.5f4: %pack_type.487 = pack_value () [concrete]
// CHECK:STDOUT:   %complete_type.324: <witness> = complete_type_witness %pack_type.aa2 [concrete]
// CHECK:STDOUT:   %complete_type.f30: <witness> = complete_type_witness %pack_type.487 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.b99: @Core.IntLiteral.as.As.impl.%Core.IntLiteral.as.As.impl.Convert.type (%Core.IntLiteral.as.As.impl.Convert.type.465) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.As.impl.%Core.IntLiteral.as.As.impl.Convert (constants.%Core.IntLiteral.as.As.impl.Convert.34c)]
// CHECK:STDOUT:   %As.impl_witness_table.8db = impl_witness_table (%Core.import_ref.b99), @Core.IntLiteral.as.As.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Count.decl: %Count.type = fn_decl @Count [concrete = constants.%Count] {
// CHECK:STDOUT:     %arity.patt.loc4_10.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc4_10.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc4_20.1: @Count.%pattern_type.loc4_20 (%pattern_type.8bd) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc4_20.2 (constants.%T.patt.ad8)]
// CHECK:STDOUT:     %.loc4_10.1: @Count.%pattern_type.loc4_20 (%pattern_type.8bd) = pack_expansion_pattern %T.patt.loc4_20.1, %arity.patt.loc4_10.1 [symbolic = %.loc4_10.2 (constants.%.994)]
// CHECK:STDOUT:     %x.param_patt.loc4_45.1: @Count.%pattern_type.loc4_45 (%pattern_type.e72) = value_param_pattern [symbolic = %x.param_patt.loc4_45.2 (constants.%x.param_patt.ae9)]
// CHECK:STDOUT:     %x.patt.loc4_45.1: @Count.%pattern_type.loc4_45 (%pattern_type.e72) = wrapper_binding_pattern x, %x.param_patt.loc4_45.1 [symbolic = %x.patt.loc4_45.2 (constants.%x.patt.77c)]
// CHECK:STDOUT:     %.loc4_28.1: @Count.%pattern_type.loc4_45 (%pattern_type.e72) = pack_expansion_pattern %x.patt.loc4_45.1, invalid [symbolic = %.loc4_28.2 (constants.%.410)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %arity.loc4_10.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc4_10.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc4_22.1: type = splice_block %.loc4_22.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc4_22.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc4_20.2: @Count.%pack_type.loc4_20 (%pack_type.601) = symbolic_binding T, 1 [symbolic = %T.loc4_20.1 (constants.%T.730)]
// CHECK:STDOUT:     %x.param: @Count.%pack_type.loc4_45 (%pack_type.fb2) = value_param call_param0
// CHECK:STDOUT:     %.loc4_47.3: type = splice_block %.loc4_47.5 [symbolic = %.loc4_47.2 (constants.%.3fb)] {
// CHECK:STDOUT:       %T.ref: @Count.%pack_type.loc4_20 (%pack_type.601) = name_ref T, %T.loc4_20.2 [symbolic = %T.loc4_20.1 (constants.%T.730)]
// CHECK:STDOUT:       %.loc4_47.4: Core.IntLiteral = pack_index [symbolic = %.loc4_47.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc4_47.5: type = pack_element %T.ref, %.loc4_47.4 [symbolic = %.loc4_47.2 (constants.%.3fb)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @Count.%pack_type.loc4_45 (%pack_type.fb2) = wrapper_binding x, %x.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Count(%arity.loc4_10.2: Core.IntLiteral, %T.loc4_20.2: @Count.%pack_type.loc4_20 (%pack_type.601)) {
// CHECK:STDOUT:   %arity.patt.loc4_10.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc4_10.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc4_10.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc4_10.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc4_20: type = pack_type type, %arity.loc4_10.1 [symbolic = %pack_type.loc4_20 (constants.%pack_type.601)]
// CHECK:STDOUT:   %pattern_type.loc4_20: type = pattern_type %pack_type.loc4_20 [symbolic = %pattern_type.loc4_20 (constants.%pattern_type.8bd)]
// CHECK:STDOUT:   %T.patt.loc4_20.2: @Count.%pattern_type.loc4_20 (%pattern_type.8bd) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc4_20.2 (constants.%T.patt.ad8)]
// CHECK:STDOUT:   %T.loc4_20.1: @Count.%pack_type.loc4_20 (%pack_type.601) = symbolic_binding T, 1 [symbolic = %T.loc4_20.1 (constants.%T.730)]
// CHECK:STDOUT:   %.loc4_10.2: @Count.%pattern_type.loc4_20 (%pattern_type.8bd) = pack_expansion_pattern %T.patt.loc4_20.2, %arity.patt.loc4_10.2 [symbolic = %.loc4_10.2 (constants.%.994)]
// CHECK:STDOUT:   %.loc4_47.1: Core.IntLiteral = pack_index [symbolic = %.loc4_47.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc4_47.2: type = pack_element %T.loc4_20.1, %.loc4_47.1 [symbolic = %.loc4_47.2 (constants.%.3fb)]
// CHECK:STDOUT:   %pack_type.loc4_45: type = pack_type %T.loc4_20.1, %arity.loc4_10.1 [symbolic = %pack_type.loc4_45 (constants.%pack_type.fb2)]
// CHECK:STDOUT:   %pattern_type.loc4_45: type = pattern_type %pack_type.loc4_45 [symbolic = %pattern_type.loc4_45 (constants.%pattern_type.e72)]
// CHECK:STDOUT:   %x.param_patt.loc4_45.2: @Count.%pattern_type.loc4_45 (%pattern_type.e72) = value_param_pattern [symbolic = %x.param_patt.loc4_45.2 (constants.%x.param_patt.ae9)]
// CHECK:STDOUT:   %x.patt.loc4_45.2: @Count.%pattern_type.loc4_45 (%pattern_type.e72) = wrapper_binding_pattern x, %x.param_patt.loc4_45.2 [symbolic = %x.patt.loc4_45.2 (constants.%x.patt.77c)]
// CHECK:STDOUT:   %.loc4_28.2: @Count.%pattern_type.loc4_45 (%pattern_type.e72) = pack_expansion_pattern %x.patt.loc4_45.2, invalid [symbolic = %.loc4_28.2 (constants.%.410)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %pack_type.loc4_45 [symbolic = %require_complete (constants.%require_complete.646)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @Count.%pack_type.loc4_45 (%pack_type.fb2)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Count.ref.loc9: %Count.type = name_ref Count, file.%Count.decl [concrete = constants.%Count]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %impl.elem0: %.d0c = impl_witness_access constants.%As.impl_witness.332, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.861]
// CHECK:STDOUT:   %bound_method.loc9_11.1: <bound method> = bound_method %int_1, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.As.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_11.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call: init %i64 = call %bound_method.loc9_11.2(%int_1) [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc9_11.1: %i64 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc9_11.2: %i64 = converted %int_1, %.loc9_11.1 [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %.loc9_11.3: %tuple.type = pack_literal (%.loc9_11.2, %true)
// CHECK:STDOUT:   %int_2.loc9_23.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc9_23.1: %pack_type.b7f = pack_value (constants.%i64, bool) [concrete = constants.%.7aa]
// CHECK:STDOUT:   %int_2.loc9_23.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc9_23.2: %pack_type.b7f = pack_value (constants.%i64, bool) [concrete = constants.%.7aa]
// CHECK:STDOUT:   %Count.specific_fn.loc9: <specific function> = specific_function %Count.ref.loc9, @Count(constants.%int_2, constants.%.7aa) [concrete = constants.%Count.specific_fn.7e0]
// CHECK:STDOUT:   %.loc9_11.4: %pack_type.aa2 = pack_value (%.loc9_11.2, %true) [concrete = constants.%.ae3]
// CHECK:STDOUT:   %.loc9_11.5: %pack_type.aa2 = converted %.loc9_11.3, %.loc9_11.4 [concrete = constants.%.ae3]
// CHECK:STDOUT:   %Count.call.loc9: init %empty_tuple.type = call %Count.specific_fn.loc9(%.loc9_11.5)
// CHECK:STDOUT:   %Count.ref.loc10: %Count.type = name_ref Count, file.%Count.decl [concrete = constants.%Count]
// CHECK:STDOUT:   %.loc10_9.1: %empty_tuple.type = pack_literal ()
// CHECK:STDOUT:   %int_0.loc10_9.1: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc10_9.2: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %int_0.loc10_9.2: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc10_9.3: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %Count.specific_fn.loc10: <specific function> = specific_function %Count.ref.loc10, @Count(constants.%int_0, constants.%.942) [concrete = constants.%Count.specific_fn.faa]
// CHECK:STDOUT:   %.loc10_9.4: %pack_type.487 = pack_value () [concrete = constants.%.5f4]
// CHECK:STDOUT:   %.loc10_9.5: %pack_type.487 = converted %.loc10_9.1, %.loc10_9.4 [concrete = constants.%.5f4]
// CHECK:STDOUT:   %Count.call.loc10: init %empty_tuple.type = call %Count.specific_fn.loc10(%.loc10_9.5)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_11.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_11.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_23(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Count(constants.%arity, constants.%T.730) {
// CHECK:STDOUT:   %arity.patt.loc4_10.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc4_10.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc4_20 => constants.%pack_type.601
// CHECK:STDOUT:   %pattern_type.loc4_20 => constants.%pattern_type.8bd
// CHECK:STDOUT:   %T.patt.loc4_20.2 => constants.%T.patt.ad8
// CHECK:STDOUT:   %T.loc4_20.1 => constants.%T.730
// CHECK:STDOUT:   %.loc4_10.2 => constants.%.994
// CHECK:STDOUT:   %.loc4_47.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc4_47.2 => constants.%.3fb
// CHECK:STDOUT:   %pack_type.loc4_45 => constants.%pack_type.fb2
// CHECK:STDOUT:   %pattern_type.loc4_45 => constants.%pattern_type.e72
// CHECK:STDOUT:   %x.param_patt.loc4_45.2 => constants.%x.param_patt.ae9
// CHECK:STDOUT:   %x.patt.loc4_45.2 => constants.%x.patt.77c
// CHECK:STDOUT:   %.loc4_28.2 => constants.%.410
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Count(constants.%int_2, constants.%.7aa) {
// CHECK:STDOUT:   %arity.patt.loc4_10.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc4_10.1 => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc4_20 => constants.%pack_type.b7f
// CHECK:STDOUT:   %pattern_type.loc4_20 => constants.%pattern_type.ce9
// CHECK:STDOUT:   %T.patt.loc4_20.2 => constants.%T.patt.d4f
// CHECK:STDOUT:   %T.loc4_20.1 => constants.%.7aa
// CHECK:STDOUT:   %.loc4_10.2 => constants.%.572
// CHECK:STDOUT:   %.loc4_47.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc4_47.2 => constants.%.e37
// CHECK:STDOUT:   %pack_type.loc4_45 => constants.%pack_type.aa2
// CHECK:STDOUT:   %pattern_type.loc4_45 => constants.%pattern_type.2a9
// CHECK:STDOUT:   %x.param_patt.loc4_45.2 => constants.%x.param_patt.a8f
// CHECK:STDOUT:   %x.patt.loc4_45.2 => constants.%x.patt.d22
// CHECK:STDOUT:   %.loc4_28.2 => constants.%.ede
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.324
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Count(constants.%int_0, constants.%.942) {
// CHECK:STDOUT:   %arity.patt.loc4_10.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc4_10.1 => constants.%int_0
// CHECK:STDOUT:   %pack_type.loc4_20 => constants.%pack_type.258
// CHECK:STDOUT:   %pattern_type.loc4_20 => constants.%pattern_type.118
// CHECK:STDOUT:   %T.patt.loc4_20.2 => constants.%T.patt.453
// CHECK:STDOUT:   %T.loc4_20.1 => constants.%.942
// CHECK:STDOUT:   %.loc4_10.2 => constants.%.c40
// CHECK:STDOUT:   %.loc4_47.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc4_47.2 => constants.%.985
// CHECK:STDOUT:   %pack_type.loc4_45 => constants.%pack_type.487
// CHECK:STDOUT:   %pattern_type.loc4_45 => constants.%pattern_type.0bd
// CHECK:STDOUT:   %x.param_patt.loc4_45.2 => constants.%x.param_patt.f70
// CHECK:STDOUT:   %x.patt.loc4_45.2 => constants.%x.patt.abd
// CHECK:STDOUT:   %.loc4_28.2 => constants.%.c47
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.f30
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- forward.carbon = $forward
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Code.type: type = facet_type <@Code> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.86a: type = pack_type %Code.type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.493: type = pattern_type %pack_type.86a [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %ForEach.type: type = fn_type @ForEach [concrete]
// CHECK:STDOUT:   %ForEach: %ForEach.type = struct_value () [concrete]
// CHECK:STDOUT:   %U.patt: %pattern_type.493 = symbolic_binding_pattern U, 1 [symbolic]
// CHECK:STDOUT:   %U: %pack_type.86a = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %.75ce92.2: %pattern_type.493 = pack_expansion_pattern %U.patt, %arity.patt [symbolic]
// CHECK:STDOUT:   %.b9cdd7.2: %Code.type = pack_element %U, %.4ee [symbolic]
// CHECK:STDOUT:   %as_type.64854a.2: type = facet_access_type %.b9cdd7.2 [symbolic]
// CHECK:STDOUT:   %pack_type.d03cd9.2: type = pack_type %U, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.804098.2: type = pattern_type %pack_type.d03cd9.2 [symbolic]
// CHECK:STDOUT:   %y.param_patt: %pattern_type.804098.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %y.patt: %pattern_type.804098.2 = wrapper_binding_pattern y, %y.param_patt [symbolic]
// CHECK:STDOUT:   %.4de: %pattern_type.804098.2 = pack_expansion_pattern %y.patt, invalid [symbolic]
// CHECK:STDOUT:   %Forward.type: type = fn_type @Forward [concrete]
// CHECK:STDOUT:   %Forward: %Forward.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.115d66.2: <witness> = require_complete_type %pack_type.d03cd9.2 [symbolic]
// CHECK:STDOUT:   %ForEach.specific_fn: <specific function> = specific_function %ForEach, @ForEach(%arity, %U) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Forward.decl: %Forward.type = fn_decl @Forward [concrete = constants.%Forward] {
// CHECK:STDOUT:     %arity.patt.loc10_12.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc10_12.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %U.patt.loc10_22.1: @Forward.%pattern_type.loc10_22 (%pattern_type.493) = symbolic_binding_pattern U, 1 [symbolic = %U.patt.loc10_22.2 (constants.%U.patt)]
// CHECK:STDOUT:     %.loc10_12.1: @Forward.%pattern_type.loc10_22 (%pattern_type.493) = pack_expansion_pattern %U.patt.loc10_22.1, %arity.patt.loc10_12.1 [symbolic = %.loc10_12.2 (constants.%.75ce92.2)]
// CHECK:STDOUT:     %y.param_patt.loc10_40.1: @Forward.%pattern_type.loc10_40 (%pattern_type.804098.2) = value_param_pattern [symbolic = %y.param_patt.loc10_40.2 (constants.%y.param_patt)]
// CHECK:STDOUT:     %y.patt.loc10_40.1: @Forward.%pattern_type.loc10_40 (%pattern_type.804098.2) = wrapper_binding_pattern y, %y.param_patt.loc10_40.1 [symbolic = %y.patt.loc10_40.2 (constants.%y.patt)]
// CHECK:STDOUT:     %.loc10_30.1: @Forward.%pattern_type.loc10_40 (%pattern_type.804098.2) = pack_expansion_pattern %y.patt.loc10_40.1, invalid [symbolic = %.loc10_30.2 (constants.%.4de)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %arity.loc10_12.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc10_12.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc10_24: type = splice_block %Code.ref [concrete = constants.%Code.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Code.ref: type = name_ref Code, file.%Code.decl [concrete = constants.%Code.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc10_22.2: @Forward.%pack_type.loc10_22 (%pack_type.86a) = symbolic_binding U, 1 [symbolic = %U.loc10_22.1 (constants.%U)]
// CHECK:STDOUT:     %y.param: @Forward.%pack_type.loc10_40 (%pack_type.d03cd9.2) = value_param call_param0
// CHECK:STDOUT:     %.loc10_42.3: type = splice_block %.loc10_42.6 [symbolic = %as_type.loc10_42.1 (constants.%as_type.64854a.2)] {
// CHECK:STDOUT:       %U.ref: @Forward.%pack_type.loc10_22 (%pack_type.86a) = name_ref U, %U.loc10_22.2 [symbolic = %U.loc10_22.1 (constants.%U)]
// CHECK:STDOUT:       %.loc10_42.4: Core.IntLiteral = pack_index [symbolic = %.loc10_42.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc10_42.5: %Code.type = pack_element %U.ref, %.loc10_42.4 [symbolic = %.loc10_42.2 (constants.%.b9cdd7.2)]
// CHECK:STDOUT:       %as_type.loc10_42.2: type = facet_access_type %.loc10_42.5 [symbolic = %as_type.loc10_42.1 (constants.%as_type.64854a.2)]
// CHECK:STDOUT:       %.loc10_42.6: type = converted %.loc10_42.5, %as_type.loc10_42.2 [symbolic = %as_type.loc10_42.1 (constants.%as_type.64854a.2)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %y: @Forward.%pack_type.loc10_40 (%pack_type.d03cd9.2) = wrapper_binding y, %y.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Forward(%arity.loc10_12.2: Core.IntLiteral, %U.loc10_22.2: @Forward.%pack_type.loc10_22 (%pack_type.86a)) {
// CHECK:STDOUT:   %arity.patt.loc10_12.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc10_12.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc10_12.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc10_12.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc10_22: type = pack_type constants.%Code.type, %arity.loc10_12.1 [symbolic = %pack_type.loc10_22 (constants.%pack_type.86a)]
// CHECK:STDOUT:   %pattern_type.loc10_22: type = pattern_type %pack_type.loc10_22 [symbolic = %pattern_type.loc10_22 (constants.%pattern_type.493)]
// CHECK:STDOUT:   %U.patt.loc10_22.2: @Forward.%pattern_type.loc10_22 (%pattern_type.493) = symbolic_binding_pattern U, 1 [symbolic = %U.patt.loc10_22.2 (constants.%U.patt)]
// CHECK:STDOUT:   %U.loc10_22.1: @Forward.%pack_type.loc10_22 (%pack_type.86a) = symbolic_binding U, 1 [symbolic = %U.loc10_22.1 (constants.%U)]
// CHECK:STDOUT:   %.loc10_12.2: @Forward.%pattern_type.loc10_22 (%pattern_type.493) = pack_expansion_pattern %U.patt.loc10_22.2, %arity.patt.loc10_12.2 [symbolic = %.loc10_12.2 (constants.%.75ce92.2)]
// CHECK:STDOUT:   %.loc10_42.1: Core.IntLiteral = pack_index [symbolic = %.loc10_42.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc10_42.2: %Code.type = pack_element %U.loc10_22.1, %.loc10_42.1 [symbolic = %.loc10_42.2 (constants.%.b9cdd7.2)]
// CHECK:STDOUT:   %as_type.loc10_42.1: type = facet_access_type %.loc10_42.2 [symbolic = %as_type.loc10_42.1 (constants.%as_type.64854a.2)]
// CHECK:STDOUT:   %pack_type.loc10_40: type = pack_type %U.loc10_22.1, %arity.loc10_12.1 [symbolic = %pack_type.loc10_40 (constants.%pack_type.d03cd9.2)]
// CHECK:STDOUT:   %pattern_type.loc10_40: type = pattern_type %pack_type.loc10_40 [symbolic = %pattern_type.loc10_40 (constants.%pattern_type.804098.2)]
// CHECK:STDOUT:   %y.param_patt.loc10_40.2: @Forward.%pattern_type.loc10_40 (%pattern_type.804098.2) = value_param_pattern [symbolic = %y.param_patt.loc10_40.2 (constants.%y.param_patt)]
// CHECK:STDOUT:   %y.patt.loc10_40.2: @Forward.%pattern_type.loc10_40 (%pattern_type.804098.2) = wrapper_binding_pattern y, %y.param_patt.loc10_40.2 [symbolic = %y.patt.loc10_40.2 (constants.%y.patt)]
// CHECK:STDOUT:   %.loc10_30.2: @Forward.%pattern_type.loc10_40 (%pattern_type.804098.2) = pack_expansion_pattern %y.patt.loc10_40.2, invalid [symbolic = %.loc10_30.2 (constants.%.4de)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %pack_type.loc10_40 [symbolic = %require_complete (constants.%require_complete.115d66.2)]
// CHECK:STDOUT:   %ForEach.specific_fn.loc11_3.2: <specific function> = specific_function constants.%ForEach, @ForEach(%arity.loc10_12.1, %U.loc10_22.1) [symbolic = %ForEach.specific_fn.loc11_3.2 (constants.%ForEach.specific_fn)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%y.param: @Forward.%pack_type.loc10_40 (%pack_type.d03cd9.2)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %ForEach.ref: %ForEach.type = name_ref ForEach, file.%ForEach.decl [concrete = constants.%ForEach]
// CHECK:STDOUT:     %.loc11_11: @Forward.%pack_type.loc10_40 (%pack_type.d03cd9.2) = pack_expansion_expr %.loc11_15.5 {
// CHECK:STDOUT:       %y.ref: @Forward.%pack_type.loc10_40 (%pack_type.d03cd9.2) = name_ref y, %y
// CHECK:STDOUT:       %.loc11_15.1: Core.IntLiteral = pack_index [symbolic = %.loc10_42.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc11_15.2: Core.IntLiteral = pack_index [symbolic = %.loc10_42.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc11_15.3: %Code.type = pack_element constants.%U, %.loc11_15.2 [symbolic = %.loc10_42.2 (constants.%.b9cdd7.2)]
// CHECK:STDOUT:       %as_type.loc11: type = facet_access_type %.loc11_15.3 [symbolic = %as_type.loc10_42.1 (constants.%as_type.64854a.2)]
// CHECK:STDOUT:       %.loc11_15.4: type = converted %.loc11_15.3, %as_type.loc11 [symbolic = %as_type.loc10_42.1 (constants.%as_type.64854a.2)]
// CHECK:STDOUT:       %.loc11_15.5: @Forward.%as_type.loc10_42.1 (%as_type.64854a.2) = pack_element %y.ref, %.loc11_15.1
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %ForEach.specific_fn.loc11_3.1: <specific function> = specific_function %ForEach.ref, @ForEach(constants.%arity, constants.%U) [symbolic = %ForEach.specific_fn.loc11_3.2 (constants.%ForEach.specific_fn)]
// CHECK:STDOUT:     %ForEach.call: init %empty_tuple.type = call %ForEach.specific_fn.loc11_3.1(%.loc11_11)
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Forward(constants.%arity, constants.%U) {
// CHECK:STDOUT:   %arity.patt.loc10_12.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc10_12.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc10_22 => constants.%pack_type.86a
// CHECK:STDOUT:   %pattern_type.loc10_22 => constants.%pattern_type.493
// CHECK:STDOUT:   %U.patt.loc10_22.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc10_22.1 => constants.%U
// CHECK:STDOUT:   %.loc10_12.2 => constants.%.75ce92.2
// CHECK:STDOUT:   %.loc10_42.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc10_42.2 => constants.%.b9cdd7.2
// CHECK:STDOUT:   %as_type.loc10_42.1 => constants.%as_type.64854a.2
// CHECK:STDOUT:   %pack_type.loc10_40 => constants.%pack_type.d03cd9.2
// CHECK:STDOUT:   %pattern_type.loc10_40 => constants.%pattern_type.804098.2
// CHECK:STDOUT:   %y.param_patt.loc10_40.2 => constants.%y.param_patt
// CHECK:STDOUT:   %y.patt.loc10_40.2 => constants.%y.patt
// CHECK:STDOUT:   %.loc10_30.2 => constants.%.4de
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- method.carbon = $method
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Code.type: type = facet_type <@Code> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %A: type = class_type @A [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %Code.impl_witness: <witness> = impl_witness @A.as.Code.impl.%Code.impl_witness_table [concrete]
// CHECK:STDOUT:   %Code.facet: %Code.type = facet_value %A, (%Code.impl_witness) [concrete]
// CHECK:STDOUT:   %ptr.c28: type = ptr_type %empty_struct_type [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %C.F.type: type = fn_type @C.F [concrete]
// CHECK:STDOUT:   %C.F: %C.F.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.777: type = tuple_type (%A, %A) [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.b7f: type = pack_type type, %int_2 [concrete]
// CHECK:STDOUT:   %.682: %pack_type.b7f = pack_value (%A, %A) [concrete]
// CHECK:STDOUT:   %pack_type.ef8: type = pack_type %Code.type, %int_2 [concrete]
// CHECK:STDOUT:   %.99e: %pack_type.ef8 = pack_value (%Code.facet, %Code.facet) [concrete]
// CHECK:STDOUT:   %pack_type.ad9: type = pack_type %.99e, %int_2 [concrete]
// CHECK:STDOUT:   %C.F.specific_fn: <specific function> = specific_function %C.F, @C.F(%int_2, %.99e) [concrete]
// CHECK:STDOUT:   %.bf9: %pack_type.b7f = pack_value (%ptr.c28, %ptr.c28) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%c.param: %C, %a.param: %A) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: %C = name_ref c, %c
// CHECK:STDOUT:   %F.ref: %C.F.type = name_ref F, @C.%C.F.decl [concrete = constants.%C.F]
// CHECK:STDOUT:   %C.F.bound: <bound method> = bound_method %c.ref, %F.ref
// CHECK:STDOUT:   %a.ref.loc18_7: %A = name_ref a, %a
// CHECK:STDOUT:   %a.ref.loc18_10: %A = name_ref a, %a
// CHECK:STDOUT:   %.loc18_7.1: %tuple.type.777 = pack_literal (%a.ref.loc18_7, %a.ref.loc18_10)
// CHECK:STDOUT:   %int_2.loc18_11.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc18_11.1: %pack_type.b7f = pack_value (constants.%A, constants.%A) [concrete = constants.%.682]
// CHECK:STDOUT:   %int_2.loc18_11.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc18_11.2: %pack_type.b7f = pack_value (constants.%A, constants.%A) [concrete = constants.%.682]
// CHECK:STDOUT:   %Code.facet.loc18_11.1: %Code.type = facet_value constants.%A, (constants.%Code.impl_witness) [concrete = constants.%Code.facet]
// CHECK:STDOUT:   %.loc18_11.3: %Code.type = converted constants.%A, %Code.facet.loc18_11.1 [concrete = constants.%Code.facet]
// CHECK:STDOUT:   %Code.facet.loc18_11.2: %Code.type = facet_value constants.%A, (constants.%Code.impl_witness) [concrete = constants.%Code.facet]
// CHECK:STDOUT:   %.loc18_11.4: %Code.type = converted constants.%A, %Code.facet.loc18_11.2 [concrete = constants.%Code.facet]
// CHECK:STDOUT:   %.loc18_11.5: %pack_type.ef8 = pack_value (%.loc18_11.3, %.loc18_11.4) [concrete = constants.%.99e]
// CHECK:STDOUT:   %.loc18_11.6: %pack_type.ef8 = converted constants.%.682, %.loc18_11.5 [concrete = constants.%.99e]
// CHECK:STDOUT:   %C.F.specific_fn: <specific function> = specific_function %F.ref, @C.F(constants.%int_2, constants.%.99e) [concrete = constants.%C.F.specific_fn]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %c.ref, %C.F.specific_fn
// CHECK:STDOUT:   %.loc18_7.2: %pack_type.b7f = pack_value (constants.%ptr.c28, constants.%ptr.c28) [concrete = constants.%.bf9]
// CHECK:STDOUT:   %.loc18_7.3: %pack_type.ad9 = pack_value (%a.ref.loc18_7, %a.ref.loc18_10)
// CHECK:STDOUT:   %.loc18_7.4: %pack_type.ad9 = converted %.loc18_7.1, %.loc18_7.3
// CHECK:STDOUT:   %C.F.call: init %empty_tuple.type = call %bound_method(%c.ref, %.loc18_7.4)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- qualified_member.carbon = $qualified_member
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Code.type: type = facet_type <@Code> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Code.assoc_type: type = assoc_entity_type @Code [concrete]
// CHECK:STDOUT:   %assoc0.37d: %Code.assoc_type = assoc_entity element0, @Code.WithSelf.%Code.WithSelf.Get.decl [concrete]
// CHECK:STDOUT:   %Consume.type: type = fn_type @Consume [concrete]
// CHECK:STDOUT:   %Consume: %Consume.type = struct_value () [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.86a: type = pack_type %Code.type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.493: type = pattern_type %pack_type.86a [symbolic]
// CHECK:STDOUT:   %T.patt.a6b: %pattern_type.493 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.202: %pack_type.86a = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.75c: %pattern_type.493 = pack_expansion_pattern %T.patt.a6b, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.b9c: %Code.type = pack_element %T.202, %.4ee [symbolic]
// CHECK:STDOUT:   %as_type: type = facet_access_type %.b9c [symbolic]
// CHECK:STDOUT:   %pack_type.d03: type = pack_type %T.202, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.804: type = pattern_type %pack_type.d03 [symbolic]
// CHECK:STDOUT:   %x.param_patt.0c6: %pattern_type.804 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.e63: %pattern_type.804 = wrapper_binding_pattern x, %x.param_patt.0c6 [symbolic]
// CHECK:STDOUT:   %.38d: %pattern_type.804 = pack_expansion_pattern %x.patt.e63, invalid [symbolic]
// CHECK:STDOUT:   %ForEach.type: type = fn_type @ForEach [concrete]
// CHECK:STDOUT:   %ForEach: %ForEach.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.115: <witness> = require_complete_type %pack_type.d03 [symbolic]
// CHECK:STDOUT:   %Code.lookup_impl_witness: <witness> = lookup_impl_witness %.b9c, @Code [symbolic]
// CHECK:STDOUT:   %Code.WithSelf.Get.type.cf2: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%.b9c) [symbolic]
// CHECK:STDOUT:   %.073: type = fn_type_with_self_type %Code.WithSelf.Get.type.cf2, %.b9c [symbolic]
// CHECK:STDOUT:   %impl.elem0.326: %.073 = impl_witness_access %Code.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.188: <specific function> = specific_impl_function %impl.elem0.326, @Code.WithSelf.Get(%.b9c) [symbolic]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %ForEach.decl: %ForEach.type = fn_decl @ForEach [concrete = constants.%ForEach] {
// CHECK:STDOUT:     %arity.patt.loc10_12.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc10_12.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc10_22.1: @ForEach.%pattern_type.loc10_22 (%pattern_type.493) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc10_22.2 (constants.%T.patt.a6b)]
// CHECK:STDOUT:     %.loc10_12.1: @ForEach.%pattern_type.loc10_22 (%pattern_type.493) = pack_expansion_pattern %T.patt.loc10_22.1, %arity.patt.loc10_12.1 [symbolic = %.loc10_12.2 (constants.%.75c)]
// CHECK:STDOUT:     %x.param_patt.loc10_40.1: @ForEach.%pattern_type.loc10_40 (%pattern_type.804) = value_param_pattern [symbolic = %x.param_patt.loc10_40.2 (constants.%x.param_patt.0c6)]
// CHECK:STDOUT:     %x.patt.loc10_40.1: @ForEach.%pattern_type.loc10_40 (%pattern_type.804) = wrapper_binding_pattern x, %x.param_patt.loc10_40.1 [symbolic = %x.patt.loc10_40.2 (constants.%x.patt.e63)]
// CHECK:STDOUT:     %.loc10_30.1: @ForEach.%pattern_type.loc10_40 (%pattern_type.804) = pack_expansion_pattern %x.patt.loc10_40.1, invalid [symbolic = %.loc10_30.2 (constants.%.38d)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %arity.loc10_12.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc10_12.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc10_24: type = splice_block %Code.ref.loc10 [concrete = constants.%Code.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Code.ref.loc10: type = name_ref Code, file.%Code.decl [concrete = constants.%Code.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc10_22.2: @ForEach.%pack_type.loc10_22 (%pack_type.86a) = symbolic_binding T, 1 [symbolic = %T.loc10_22.1 (constants.%T.202)]
// CHECK:STDOUT:     %x.param: @ForEach.%pack_type.loc10_40 (%pack_type.d03) = value_param call_param0
// CHECK:STDOUT:     %.loc10_42.3: type = splice_block %.loc10_42.6 [symbolic = %as_type.loc10_42.1 (constants.%as_type)] {
// CHECK:STDOUT:       %T.ref: @ForEach.%pack_type.loc10_22 (%pack_type.86a) = name_ref T, %T.loc10_22.2 [symbolic = %T.loc10_22.1 (constants.%T.202)]
// CHECK:STDOUT:       %.loc10_42.4: Core.IntLiteral = pack_index [symbolic = %.loc10_42.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc10_42.5: %Code.type = pack_element %T.ref, %.loc10_42.4 [symbolic = %.loc10_42.2 (constants.%.b9c)]
// CHECK:STDOUT:       %as_type.loc10_42.2: type = facet_access_type %.loc10_42.5 [symbolic = %as_type.loc10_42.1 (constants.%as_type)]
// CHECK:STDOUT:       %.loc10_42.6: type = converted %.loc10_42.5, %as_type.loc10_42.2 [symbolic = %as_type.loc10_42.1 (constants.%as_type)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @ForEach.%pack_type.loc10_40 (%pack_type.d03) = wrapper_binding x, %x.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @ForEach(%arity.loc10_12.2: Core.IntLiteral, %T.loc10_22.2: @ForEach.%pack_type.loc10_22 (%pack_type.86a)) {
// CHECK:STDOUT:   %arity.patt.loc10_12.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc10_12.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc10_12.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc10_12.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc10_22: type = pack_type constants.%Code.type, %arity.loc10_12.1 [symbolic = %pack_type.loc10_22 (constants.%pack_type.86a)]
// CHECK:STDOUT:   %pattern_type.loc10_22: type = pattern_type %pack_type.loc10_22 [symbolic = %pattern_type.loc10_22 (constants.%pattern_type.493)]
// CHECK:STDOUT:   %T.patt.loc10_22.2: @ForEach.%pattern_type.loc10_22 (%pattern_type.493) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc10_22.2 (constants.%T.patt.a6b)]
// CHECK:STDOUT:   %T.loc10_22.1: @ForEach.%pack_type.loc10_22 (%pack_type.86a) = symbolic_binding T, 1 [symbolic = %T.loc10_22.1 (constants.%T.202)]
// CHECK:STDOUT:   %.loc10_12.2: @ForEach.%pattern_type.loc10_22 (%pattern_type.493) = pack_expansion_pattern %T.patt.loc10_22.2, %arity.patt.loc10_12.2 [symbolic = %.loc10_12.2 (constants.%.75c)]
// CHECK:STDOUT:   %.loc10_42.1: Core.IntLiteral = pack_index [symbolic = %.loc10_42.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc10_42.2: %Code.type = pack_element %T.loc10_22.1, %.loc10_42.1 [symbolic = %.loc10_42.2 (constants.%.b9c)]
// CHECK:STDOUT:   %as_type.loc10_42.1: type = facet_access_type %.loc10_42.2 [symbolic = %as_type.loc10_42.1 (constants.%as_type)]
// CHECK:STDOUT:   %pack_type.loc10_40: type = pack_type %T.loc10_22.1, %arity.loc10_12.1 [symbolic = %pack_type.loc10_40 (constants.%pack_type.d03)]
// CHECK:STDOUT:   %pattern_type.loc10_40: type = pattern_type %pack_type.loc10_40 [symbolic = %pattern_type.loc10_40 (constants.%pattern_type.804)]
// CHECK:STDOUT:   %x.param_patt.loc10_40.2: @ForEach.%pattern_type.loc10_40 (%pattern_type.804) = value_param_pattern [symbolic = %x.param_patt.loc10_40.2 (constants.%x.param_patt.0c6)]
// CHECK:STDOUT:   %x.patt.loc10_40.2: @ForEach.%pattern_type.loc10_40 (%pattern_type.804) = wrapper_binding_pattern x, %x.param_patt.loc10_40.2 [symbolic = %x.patt.loc10_40.2 (constants.%x.patt.e63)]
// CHECK:STDOUT:   %.loc10_30.2: @ForEach.%pattern_type.loc10_40 (%pattern_type.804) = pack_expansion_pattern %x.patt.loc10_40.2, invalid [symbolic = %.loc10_30.2 (constants.%.38d)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %pack_type.loc10_40 [symbolic = %require_complete (constants.%require_complete.115)]
// CHECK:STDOUT:   %Code.WithSelf.Get.type: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%.loc10_42.2) [symbolic = %Code.WithSelf.Get.type (constants.%Code.WithSelf.Get.type.cf2)]
// CHECK:STDOUT:   %.loc11_21: type = fn_type_with_self_type %Code.WithSelf.Get.type, %.loc10_42.2 [symbolic = %.loc11_21 (constants.%.073)]
// CHECK:STDOUT:   %Code.lookup_impl_witness: <witness> = lookup_impl_witness %.loc10_42.2, @Code [symbolic = %Code.lookup_impl_witness (constants.%Code.lookup_impl_witness)]
// CHECK:STDOUT:   %impl.elem0.loc11_21.2: @ForEach.%.loc11_21 (%.073) = impl_witness_access %Code.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc11_21.2 (constants.%impl.elem0.326)]
// CHECK:STDOUT:   %specific_impl_fn.loc11_21.2: <specific function> = specific_impl_function %impl.elem0.loc11_21.2, @Code.WithSelf.Get(%.loc10_42.2) [symbolic = %specific_impl_fn.loc11_21.2 (constants.%specific_impl_fn.188)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @ForEach.%pack_type.loc10_40 (%pack_type.d03)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     pack_expansion_statement %arity.loc10_12.2 {
// CHECK:STDOUT:       %Consume.ref: %Consume.type = name_ref Consume, file.%Consume.decl [concrete = constants.%Consume]
// CHECK:STDOUT:       %x.ref: @ForEach.%pack_type.loc10_40 (%pack_type.d03) = name_ref x, %x
// CHECK:STDOUT:       %.loc11_15.1: Core.IntLiteral = pack_index [symbolic = %.loc10_42.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc11_15.2: Core.IntLiteral = pack_index [symbolic = %.loc10_42.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc11_15.3: %Code.type = pack_element constants.%T.202, %.loc11_15.2 [symbolic = %.loc10_42.2 (constants.%.b9c)]
// CHECK:STDOUT:       %as_type.loc11: type = facet_access_type %.loc11_15.3 [symbolic = %as_type.loc10_42.1 (constants.%as_type)]
// CHECK:STDOUT:       %.loc11_15.4: type = converted %.loc11_15.3, %as_type.loc11 [symbolic = %as_type.loc10_42.1 (constants.%as_type)]
// CHECK:STDOUT:       %.loc11_15.5: @ForEach.%as_type.loc10_42.1 (%as_type) = pack_element %x.ref, %.loc11_15.1
// CHECK:STDOUT:       %Code.ref.loc11: type = name_ref Code, file.%Code.decl [concrete = constants.%Code.type]
// CHECK:STDOUT:       %Get.ref: %Code.assoc_type = name_ref Get, @Code.WithSelf.%assoc0 [concrete = constants.%assoc0.37d]
// CHECK:STDOUT:       %impl.elem0.loc11_21.1: @ForEach.%.loc11_21 (%.073) = impl_witness_access constants.%Code.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc11_21.2 (constants.%impl.elem0.326)]
// CHECK:STDOUT:       %bound_method.loc11_21: <bound method> = bound_method %.loc11_15.5, %impl.elem0.loc11_21.1
// CHECK:STDOUT:       %specific_impl_fn.loc11_21.1: <specific function> = specific_impl_function %impl.elem0.loc11_21.1, @Code.WithSelf.Get(constants.%.b9c) [symbolic = %specific_impl_fn.loc11_21.2 (constants.%specific_impl_fn.188)]
// CHECK:STDOUT:       %bound_method.loc11_33: <bound method> = bound_method %.loc11_15.5, %specific_impl_fn.loc11_21.1
// CHECK:STDOUT:       %Code.WithSelf.Get.call: init %i64 = call %bound_method.loc11_33(%.loc11_15.5)
// CHECK:STDOUT:       %.loc11_33.1: %i64 = value_of_initializer %Code.WithSelf.Get.call
// CHECK:STDOUT:       %.loc11_33.2: %i64 = converted %Code.WithSelf.Get.call, %.loc11_33.1
// CHECK:STDOUT:       %Consume.call: init %empty_tuple.type = call %Consume.ref(%.loc11_33.2)
// CHECK:STDOUT:     }
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_33.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_33.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_34(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ForEach(constants.%arity, constants.%T.202) {
// CHECK:STDOUT:   %arity.patt.loc10_12.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc10_12.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc10_22 => constants.%pack_type.86a
// CHECK:STDOUT:   %pattern_type.loc10_22 => constants.%pattern_type.493
// CHECK:STDOUT:   %T.patt.loc10_22.2 => constants.%T.patt.a6b
// CHECK:STDOUT:   %T.loc10_22.1 => constants.%T.202
// CHECK:STDOUT:   %.loc10_12.2 => constants.%.75c
// CHECK:STDOUT:   %.loc10_42.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc10_42.2 => constants.%.b9c
// CHECK:STDOUT:   %as_type.loc10_42.1 => constants.%as_type
// CHECK:STDOUT:   %pack_type.loc10_40 => constants.%pack_type.d03
// CHECK:STDOUT:   %pattern_type.loc10_40 => constants.%pattern_type.804
// CHECK:STDOUT:   %x.param_patt.loc10_40.2 => constants.%x.param_patt.0c6
// CHECK:STDOUT:   %x.patt.loc10_40.2 => constants.%x.patt.e63
// CHECK:STDOUT:   %.loc10_30.2 => constants.%.38d
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- template_outer.carbon = $template_outer
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasV.type: type = facet_type <@HasV> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %HasV.assoc_type: type = assoc_entity_type @HasV [concrete]
// CHECK:STDOUT:   %assoc0.26e: %HasV.assoc_type = assoc_entity element0, @HasV.WithSelf.%HasV.WithSelf.V.decl [concrete]
// CHECK:STDOUT:   %G: type = class_type @G [concrete]
// CHECK:STDOUT:   %G.elem: type = unbound_element_type %G, %i64 [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %i64} [concrete]
// CHECK:STDOUT:   %complete_type.125: <witness> = complete_type_witness %struct_type.n [concrete]
// CHECK:STDOUT:   %HasV.impl_witness.4a0: <witness> = impl_witness @i64.as.HasV.impl.%HasV.impl_witness_table [concrete]
// CHECK:STDOUT:   %HasV.facet.204: %HasV.type = facet_value %i64, (%HasV.impl_witness.4a0) [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %HasV.impl_witness.be1: <witness> = impl_witness @bool.as.HasV.impl.%HasV.impl_witness_table [concrete]
// CHECK:STDOUT:   %HasV.facet.360: %HasV.type = facet_value bool, (%HasV.impl_witness.be1) [concrete]
// CHECK:STDOUT:   %Consume.type: type = fn_type @Consume [concrete]
// CHECK:STDOUT:   %Consume: %Consume.type = struct_value () [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %U.patt.f66: %pattern_type.e48 = symbolic_binding_pattern U, 0, template [template]
// CHECK:STDOUT:   %U.d9f: type = symbolic_binding U, 0, template [template]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 1 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 1 [symbolic]
// CHECK:STDOUT:   %pack_type.b93: type = pack_type %HasV.type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.863: type = pattern_type %pack_type.b93 [symbolic]
// CHECK:STDOUT:   %T.patt.643: %pattern_type.863 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %T.b08: %pack_type.b93 = symbolic_binding T, 2 [symbolic]
// CHECK:STDOUT:   %.e00: %pattern_type.863 = pack_expansion_pattern %T.patt.643, %arity.patt [symbolic]
// CHECK:STDOUT:   %pattern_type.e6836e.2: type = pattern_type %U.d9f [template]
// CHECK:STDOUT:   %u.param_patt.355: %pattern_type.e6836e.2 = value_param_pattern [template]
// CHECK:STDOUT:   %u.patt.b7a: %pattern_type.e6836e.2 = wrapper_binding_pattern u, %u.param_patt.355 [template]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.a2f: %HasV.type = pack_element %T.b08, %.4ee [symbolic]
// CHECK:STDOUT:   %as_type.20c: type = facet_access_type %.a2f [symbolic]
// CHECK:STDOUT:   %pack_type.263: type = pack_type %T.b08, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.9a4: type = pattern_type %pack_type.263 [symbolic]
// CHECK:STDOUT:   %x.param_patt.52b: %pattern_type.9a4 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.fac: %pattern_type.9a4 = wrapper_binding_pattern x, %x.param_patt.52b [symbolic]
// CHECK:STDOUT:   %.dcf: %pattern_type.9a4 = pack_expansion_pattern %x.patt.fac, invalid [symbolic]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.4b7: <witness> = require_complete_type %U.d9f [template]
// CHECK:STDOUT:   %require_complete.426: <witness> = require_complete_type %pack_type.263 [symbolic]
// CHECK:STDOUT:   %.237: type = type_of_inst @F.%n [template]
// CHECK:STDOUT:   %.f96: %.237 = splice_inst @F.%n [template]
// CHECK:STDOUT:   %require_complete.181: <witness> = require_complete_type %as_type.20c [symbolic]
// CHECK:STDOUT:   %HasV.WithSelf.V.type.5c5: type = fn_type @HasV.WithSelf.V, @HasV.WithSelf(%.a2f) [symbolic]
// CHECK:STDOUT:   %HasV.lookup_impl_witness.d76: <witness> = lookup_impl_witness %.a2f, @HasV [symbolic]
// CHECK:STDOUT:   %.c84: type = fn_type_with_self_type %HasV.WithSelf.V.type.5c5, %.a2f [symbolic]
// CHECK:STDOUT:   %impl.elem0.199: %.c84 = impl_witness_access %HasV.lookup_impl_witness.d76, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.1ef: <specific function> = specific_impl_function %impl.elem0.199, @HasV.WithSelf.V(%.a2f) [symbolic]
// CHECK:STDOUT:   %.ba2: type = type_of_inst @F.%.loc23_30.5 [template]
// CHECK:STDOUT:   %.db5: %.ba2 = splice_inst @F.%.loc23_30.5 [template]
// CHECK:STDOUT:   %require_complete.508: <witness> = require_complete_type %.ba2 [template]
// CHECK:STDOUT:   %.3b5: %.ba2 = splice_inst @F.%.loc23_30.8 [template]
// CHECK:STDOUT:   %.491: %empty_tuple.type = splice_inst @F.%.loc23_30.10 [template]
// CHECK:STDOUT:   %pattern_type.721: type = pattern_type %G [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.ac9: type = pack_type %HasV.type, %int_2 [concrete]
// CHECK:STDOUT:   %.72a: %pack_type.ac9 = pack_value (%HasV.facet.204, %HasV.facet.360) [concrete]
// CHECK:STDOUT:   %pattern_type.c1e: type = pattern_type %pack_type.ac9 [concrete]
// CHECK:STDOUT:   %T.patt.4d5: %pattern_type.c1e = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %.acc: %pattern_type.c1e = pack_expansion_pattern %T.patt.4d5, %arity.patt [symbolic]
// CHECK:STDOUT:   %u.param_patt.837: %pattern_type.721 = value_param_pattern [concrete]
// CHECK:STDOUT:   %u.patt.d7a: %pattern_type.721 = wrapper_binding_pattern u, %u.param_patt.837 [concrete]
// CHECK:STDOUT:   %.a40: %HasV.type = pack_element %.72a, %.4ee [symbolic]
// CHECK:STDOUT:   %as_type.1de: type = facet_access_type %.a40 [symbolic]
// CHECK:STDOUT:   %pack_type.464: type = pack_type %.72a, %int_2 [concrete]
// CHECK:STDOUT:   %pattern_type.09b: type = pattern_type %pack_type.464 [concrete]
// CHECK:STDOUT:   %x.param_patt.68d: %pattern_type.09b = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.b6c: %pattern_type.09b = wrapper_binding_pattern x, %x.param_patt.68d [concrete]
// CHECK:STDOUT:   %.53a: %pattern_type.09b = pack_expansion_pattern %x.patt.b6c, invalid [concrete]
// CHECK:STDOUT:   %complete_type.782: <witness> = complete_type_witness %empty_tuple.type [concrete]
// CHECK:STDOUT:   %complete_type.41b: <witness> = complete_type_witness %pack_type.464 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.30668a.1: %i64 = splice_block %.435659.3 {
// CHECK:STDOUT:       %.b144e1.3: %G = specific_inst @F.%u.ref, @F(%G, %int_2, %.72a)
// CHECK:STDOUT:       %n.ref.955d16.3: %G.elem = name_ref n, @G.%field_decl [concrete = @G.%field_decl]
// CHECK:STDOUT:       %.d709bf.3: ref %i64 = class_element_access %.b144e1.3, element0
// CHECK:STDOUT:       %.435659.3: %i64 = acquire_value %.d709bf.3
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %require_complete.bbb: <witness> = require_complete_type %as_type.1de [symbolic]
// CHECK:STDOUT:   %HasV.WithSelf.V.type.d05: type = fn_type @HasV.WithSelf.V, @HasV.WithSelf(%.a40) [symbolic]
// CHECK:STDOUT:   %.bc1: type = fn_type_with_self_type %HasV.WithSelf.V.type.d05, %.a40 [symbolic]
// CHECK:STDOUT:   %HasV.lookup_impl_witness.284: <witness> = lookup_impl_witness %.a40, @HasV [symbolic]
// CHECK:STDOUT:   %impl.elem0.8eb: %.bc1 = impl_witness_access %HasV.lookup_impl_witness.284, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.20e: <specific function> = specific_impl_function %impl.elem0.8eb, @HasV.WithSelf.V(%.a40) [symbolic]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.15f16b.1: init %empty_tuple.type = splice_block %Consume.call.475c30.3 {
// CHECK:STDOUT:       %.9cec11.3: %i64 = value_of_initializer @F.%HasV.WithSelf.V.call
// CHECK:STDOUT:       %.0bb257.3: %i64 = converted @F.%HasV.WithSelf.V.call, %.9cec11.3
// CHECK:STDOUT:       %Consume.call.475c30.3: init %empty_tuple.type = call %Consume(%.30668a.1, %.0bb257.3)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.d704d7.1: init %empty_tuple.type = splice_block %.15f16b.1 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %U.patt.loc22_16.1: %pattern_type.e48 = symbolic_binding_pattern U, 0, template [template = %U.patt.loc22_16.2 (constants.%U.patt.f66)]
// CHECK:STDOUT:     %arity.patt.loc22_24.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 1 [symbolic = %arity.patt.loc22_24.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc22_34.1: @F.%pattern_type.loc22_34 (%pattern_type.863) = symbolic_binding_pattern T, 2 [symbolic = %T.patt.loc22_34.2 (constants.%T.patt.643)]
// CHECK:STDOUT:     %.loc22_24.1: @F.%pattern_type.loc22_34 (%pattern_type.863) = pack_expansion_pattern %T.patt.loc22_34.1, %arity.patt.loc22_24.1 [symbolic = %.loc22_24.2 (constants.%.e00)]
// CHECK:STDOUT:     %u.param_patt.loc22_43.1: @F.%pattern_type.loc22_43 (%pattern_type.e6836e.2) = value_param_pattern [template = %u.param_patt.loc22_43.2 (constants.%u.param_patt.355)]
// CHECK:STDOUT:     %u.patt.loc22_43.1: @F.%pattern_type.loc22_43 (%pattern_type.e6836e.2) = wrapper_binding_pattern u, %u.param_patt.loc22_43.1 [template = %u.patt.loc22_43.2 (constants.%u.patt.b7a)]
// CHECK:STDOUT:     %x.param_patt.loc22_58.1: @F.%pattern_type.loc22_58 (%pattern_type.9a4) = value_param_pattern [symbolic = %x.param_patt.loc22_58.2 (constants.%x.param_patt.52b)]
// CHECK:STDOUT:     %x.patt.loc22_58.1: @F.%pattern_type.loc22_58 (%pattern_type.9a4) = wrapper_binding_pattern x, %x.param_patt.loc22_58.1 [symbolic = %x.patt.loc22_58.2 (constants.%x.patt.fac)]
// CHECK:STDOUT:     %.loc22_48.1: @F.%pattern_type.loc22_58 (%pattern_type.9a4) = pack_expansion_pattern %x.patt.loc22_58.1, invalid [symbolic = %.loc22_48.2 (constants.%.dcf)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc22_18.1: type = splice_block %.loc22_18.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen.loc22_16: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc22_18.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc22_16.2: type = symbolic_binding U, 0, template [template = %U.loc22_16.1 (constants.%U.d9f)]
// CHECK:STDOUT:     %arity.loc22_24.2: Core.IntLiteral = symbolic_binding <pack arity>, 1 [symbolic = %arity.loc22_24.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc22_36: type = splice_block %HasV.ref [concrete = constants.%HasV.type] {
// CHECK:STDOUT:       %.Self.frozen.loc22_34: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %HasV.ref: type = name_ref HasV, file.%HasV.decl [concrete = constants.%HasV.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc22_34.2: @F.%pack_type.loc22_34 (%pack_type.b93) = symbolic_binding T, 2 [symbolic = %T.loc22_34.1 (constants.%T.b08)]
// CHECK:STDOUT:     %u.param: @F.%U.loc22_16.1 (%U.d9f) = value_param call_param0
// CHECK:STDOUT:     %U.ref: type = name_ref U, %U.loc22_16.2 [template = %U.loc22_16.1 (constants.%U.d9f)]
// CHECK:STDOUT:     %u: @F.%U.loc22_16.1 (%U.d9f) = wrapper_binding u, %u.param
// CHECK:STDOUT:     %x.param: @F.%pack_type.loc22_58 (%pack_type.263) = value_param call_param1
// CHECK:STDOUT:     %.loc22_60.3: type = splice_block %.loc22_60.6 [symbolic = %as_type.loc22_60.1 (constants.%as_type.20c)] {
// CHECK:STDOUT:       %T.ref: @F.%pack_type.loc22_34 (%pack_type.b93) = name_ref T, %T.loc22_34.2 [symbolic = %T.loc22_34.1 (constants.%T.b08)]
// CHECK:STDOUT:       %.loc22_60.4: Core.IntLiteral = pack_index [symbolic = %.loc22_60.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc22_60.5: %HasV.type = pack_element %T.ref, %.loc22_60.4 [symbolic = %.loc22_60.2 (constants.%.a2f)]
// CHECK:STDOUT:       %as_type.loc22_60.2: type = facet_access_type %.loc22_60.5 [symbolic = %as_type.loc22_60.1 (constants.%as_type.20c)]
// CHECK:STDOUT:       %.loc22_60.6: type = converted %.loc22_60.5, %as_type.loc22_60.2 [symbolic = %as_type.loc22_60.1 (constants.%as_type.20c)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @F.%pack_type.loc22_58 (%pack_type.263) = wrapper_binding x, %x.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%U.loc22_16.2: type, %arity.loc22_24.2: Core.IntLiteral, %T.loc22_34.2: @F.%pack_type.loc22_34 (%pack_type.b93)) {
// CHECK:STDOUT:   %U.patt.loc22_16.2: %pattern_type.e48 = symbolic_binding_pattern U, 0, template [template = %U.patt.loc22_16.2 (constants.%U.patt.f66)]
// CHECK:STDOUT:   %U.loc22_16.1: type = symbolic_binding U, 0, template [template = %U.loc22_16.1 (constants.%U.d9f)]
// CHECK:STDOUT:   %arity.patt.loc22_24.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 1 [symbolic = %arity.patt.loc22_24.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc22_24.1: Core.IntLiteral = symbolic_binding <pack arity>, 1 [symbolic = %arity.loc22_24.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc22_34: type = pack_type constants.%HasV.type, %arity.loc22_24.1 [symbolic = %pack_type.loc22_34 (constants.%pack_type.b93)]
// CHECK:STDOUT:   %pattern_type.loc22_34: type = pattern_type %pack_type.loc22_34 [symbolic = %pattern_type.loc22_34 (constants.%pattern_type.863)]
// CHECK:STDOUT:   %T.patt.loc22_34.2: @F.%pattern_type.loc22_34 (%pattern_type.863) = symbolic_binding_pattern T, 2 [symbolic = %T.patt.loc22_34.2 (constants.%T.patt.643)]
// CHECK:STDOUT:   %T.loc22_34.1: @F.%pack_type.loc22_34 (%pack_type.b93) = symbolic_binding T, 2 [symbolic = %T.loc22_34.1 (constants.%T.b08)]
// CHECK:STDOUT:   %.loc22_24.2: @F.%pattern_type.loc22_34 (%pattern_type.863) = pack_expansion_pattern %T.patt.loc22_34.2, %arity.patt.loc22_24.2 [symbolic = %.loc22_24.2 (constants.%.e00)]
// CHECK:STDOUT:   %pattern_type.loc22_43: type = pattern_type %U.loc22_16.1 [template = %pattern_type.loc22_43 (constants.%pattern_type.e6836e.2)]
// CHECK:STDOUT:   %u.param_patt.loc22_43.2: @F.%pattern_type.loc22_43 (%pattern_type.e6836e.2) = value_param_pattern [template = %u.param_patt.loc22_43.2 (constants.%u.param_patt.355)]
// CHECK:STDOUT:   %u.patt.loc22_43.2: @F.%pattern_type.loc22_43 (%pattern_type.e6836e.2) = wrapper_binding_pattern u, %u.param_patt.loc22_43.2 [template = %u.patt.loc22_43.2 (constants.%u.patt.b7a)]
// CHECK:STDOUT:   %.loc22_60.1: Core.IntLiteral = pack_index [symbolic = %.loc22_60.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc22_60.2: %HasV.type = pack_element %T.loc22_34.1, %.loc22_60.1 [symbolic = %.loc22_60.2 (constants.%.a2f)]
// CHECK:STDOUT:   %as_type.loc22_60.1: type = facet_access_type %.loc22_60.2 [symbolic = %as_type.loc22_60.1 (constants.%as_type.20c)]
// CHECK:STDOUT:   %pack_type.loc22_58: type = pack_type %T.loc22_34.1, %arity.loc22_24.1 [symbolic = %pack_type.loc22_58 (constants.%pack_type.263)]
// CHECK:STDOUT:   %pattern_type.loc22_58: type = pattern_type %pack_type.loc22_58 [symbolic = %pattern_type.loc22_58 (constants.%pattern_type.9a4)]
// CHECK:STDOUT:   %x.param_patt.loc22_58.2: @F.%pattern_type.loc22_58 (%pattern_type.9a4) = value_param_pattern [symbolic = %x.param_patt.loc22_58.2 (constants.%x.param_patt.52b)]
// CHECK:STDOUT:   %x.patt.loc22_58.2: @F.%pattern_type.loc22_58 (%pattern_type.9a4) = wrapper_binding_pattern x, %x.param_patt.loc22_58.2 [symbolic = %x.patt.loc22_58.2 (constants.%x.patt.fac)]
// CHECK:STDOUT:   %.loc22_48.2: @F.%pattern_type.loc22_58 (%pattern_type.9a4) = pack_expansion_pattern %x.patt.loc22_58.2, invalid [symbolic = %.loc22_48.2 (constants.%.dcf)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc22_43: <witness> = require_complete_type %U.loc22_16.1 [template = %require_complete.loc22_43 (constants.%require_complete.4b7)]
// CHECK:STDOUT:   %require_complete.loc22_58: <witness> = require_complete_type %pack_type.loc22_58 [symbolic = %require_complete.loc22_58 (constants.%require_complete.426)]
// CHECK:STDOUT:   %n: <instruction> = access_member_action %u.ref, n [template]
// CHECK:STDOUT:   %.loc23_16.3: type = type_of_inst %n [template = %.loc23_16.3 (constants.%.237)]
// CHECK:STDOUT:   %.loc23_16.4: @F.%.loc23_16.3 (%.237) = splice_inst %n [template = %.loc23_16.4 (constants.%.f96)]
// CHECK:STDOUT:   %require_complete.loc23_20: <witness> = require_complete_type %as_type.loc22_60.1 [symbolic = %require_complete.loc23_20 (constants.%require_complete.181)]
// CHECK:STDOUT:   %HasV.WithSelf.V.type: type = fn_type @HasV.WithSelf.V, @HasV.WithSelf(%.loc22_60.2) [symbolic = %HasV.WithSelf.V.type (constants.%HasV.WithSelf.V.type.5c5)]
// CHECK:STDOUT:   %.loc23_26: type = fn_type_with_self_type %HasV.WithSelf.V.type, %.loc22_60.2 [symbolic = %.loc23_26 (constants.%.c84)]
// CHECK:STDOUT:   %HasV.lookup_impl_witness: <witness> = lookup_impl_witness %.loc22_60.2, @HasV [symbolic = %HasV.lookup_impl_witness (constants.%HasV.lookup_impl_witness.d76)]
// CHECK:STDOUT:   %impl.elem0.loc23_26.2: @F.%.loc23_26 (%.c84) = impl_witness_access %HasV.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc23_26.2 (constants.%impl.elem0.199)]
// CHECK:STDOUT:   %specific_impl_fn.loc23_26.2: <specific function> = specific_impl_function %impl.elem0.loc23_26.2, @HasV.WithSelf.V(%.loc22_60.2) [symbolic = %specific_impl_fn.loc23_26.2 (constants.%specific_impl_fn.1ef)]
// CHECK:STDOUT:   %.loc23_30.5: <instruction> = call_action (%Consume.ref, %.loc23_16.2, %HasV.WithSelf.V.call), false [template]
// CHECK:STDOUT:   %.loc23_30.6: type = type_of_inst %.loc23_30.5 [template = %.loc23_30.6 (constants.%.ba2)]
// CHECK:STDOUT:   %.loc23_30.7: @F.%.loc23_30.6 (%.ba2) = splice_inst %.loc23_30.5 [template = %.loc23_30.7 (constants.%.db5)]
// CHECK:STDOUT:   %require_complete.loc23_30: <witness> = require_complete_type %.loc23_30.6 [template = %require_complete.loc23_30 (constants.%require_complete.508)]
// CHECK:STDOUT:   %.loc23_30.8: <instruction> = convert_to_category_action %.loc23_30.2, discarded [template]
// CHECK:STDOUT:   %.loc23_30.9: @F.%.loc23_30.6 (%.ba2) = splice_inst %.loc23_30.8 [template = %.loc23_30.9 (constants.%.3b5)]
// CHECK:STDOUT:   %.loc23_30.10: <instruction> = destroy_temporaries_action (%.loc23_30.8, %.loc23_30.5, %n), invalid [template]
// CHECK:STDOUT:   %.loc23_30.11: %empty_tuple.type = splice_inst %.loc23_30.10 [template = %.loc23_30.11 (constants.%.491)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%u.param: @F.%U.loc22_16.1 (%U.d9f), %x.param: @F.%pack_type.loc22_58 (%pack_type.263)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     pack_expansion_statement %arity.loc22_24.2 {
// CHECK:STDOUT:       %Consume.ref: %Consume.type = name_ref Consume, file.%Consume.decl [concrete = constants.%Consume]
// CHECK:STDOUT:       %u.ref: @F.%U.loc22_16.1 (%U.d9f) = name_ref u, %u
// CHECK:STDOUT:       %.loc23_16.1: type = type_of_inst %n [template = %.loc23_16.3 (constants.%.237)]
// CHECK:STDOUT:       %.loc23_16.2: @F.%.loc23_16.3 (%.237) = splice_inst %n [template = %.loc23_16.4 (constants.%.f96)]
// CHECK:STDOUT:       %x.ref: @F.%pack_type.loc22_58 (%pack_type.263) = name_ref x, %x
// CHECK:STDOUT:       %.loc23_20.1: Core.IntLiteral = pack_index [symbolic = %.loc22_60.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc23_20.2: Core.IntLiteral = pack_index [symbolic = %.loc22_60.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc23_20.3: %HasV.type = pack_element constants.%T.b08, %.loc23_20.2 [symbolic = %.loc22_60.2 (constants.%.a2f)]
// CHECK:STDOUT:       %as_type.loc23: type = facet_access_type %.loc23_20.3 [symbolic = %as_type.loc22_60.1 (constants.%as_type.20c)]
// CHECK:STDOUT:       %.loc23_20.4: type = converted %.loc23_20.3, %as_type.loc23 [symbolic = %as_type.loc22_60.1 (constants.%as_type.20c)]
// CHECK:STDOUT:       %.loc23_20.5: @F.%as_type.loc22_60.1 (%as_type.20c) = pack_element %x.ref, %.loc23_20.1
// CHECK:STDOUT:       %V.ref: %HasV.assoc_type = name_ref V, @HasV.WithSelf.%assoc0 [concrete = constants.%assoc0.26e]
// CHECK:STDOUT:       %impl.elem0.loc23_26.1: @F.%.loc23_26 (%.c84) = impl_witness_access constants.%HasV.lookup_impl_witness.d76, element0 [symbolic = %impl.elem0.loc23_26.2 (constants.%impl.elem0.199)]
// CHECK:STDOUT:       %bound_method.loc23_26: <bound method> = bound_method %.loc23_20.5, %impl.elem0.loc23_26.1
// CHECK:STDOUT:       %specific_impl_fn.loc23_26.1: <specific function> = specific_impl_function %impl.elem0.loc23_26.1, @HasV.WithSelf.V(constants.%.a2f) [symbolic = %specific_impl_fn.loc23_26.2 (constants.%specific_impl_fn.1ef)]
// CHECK:STDOUT:       %bound_method.loc23_29: <bound method> = bound_method %.loc23_20.5, %specific_impl_fn.loc23_26.1
// CHECK:STDOUT:       %HasV.WithSelf.V.call: init %i64 = call %bound_method.loc23_29(%.loc23_20.5)
// CHECK:STDOUT:       %.loc23_30.1: type = type_of_inst %.loc23_30.5 [template = %.loc23_30.6 (constants.%.ba2)]
// CHECK:STDOUT:       %.loc23_30.2: @F.%.loc23_30.6 (%.ba2) = splice_inst %.loc23_30.5 [template = %.loc23_30.7 (constants.%.db5)]
// CHECK:STDOUT:       %.loc23_30.3: @F.%.loc23_30.6 (%.ba2) = splice_inst %.loc23_30.8 [template = %.loc23_30.9 (constants.%.3b5)]
// CHECK:STDOUT:       %.loc23_30.4: %empty_tuple.type = splice_inst %.loc23_30.10 [template = %.loc23_30.11 (constants.%.491)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%U.d9f, constants.%arity, constants.%T.b08) {
// CHECK:STDOUT:   %U.patt.loc22_16.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc22_16.1 => constants.%U.d9f
// CHECK:STDOUT:   %arity.patt.loc22_24.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc22_24.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc22_34 => constants.%pack_type.b93
// CHECK:STDOUT:   %pattern_type.loc22_34 => constants.%pattern_type.863
// CHECK:STDOUT:   %T.patt.loc22_34.2 => constants.%T.patt.643
// CHECK:STDOUT:   %T.loc22_34.1 => constants.%T.b08
// CHECK:STDOUT:   %.loc22_24.2 => constants.%.e00
// CHECK:STDOUT:   %pattern_type.loc22_43 => constants.%pattern_type.e6836e.2
// CHECK:STDOUT:   %u.param_patt.loc22_43.2 => constants.%u.param_patt.355
// CHECK:STDOUT:   %u.patt.loc22_43.2 => constants.%u.patt.b7a
// CHECK:STDOUT:   %.loc22_60.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc22_60.2 => constants.%.a2f
// CHECK:STDOUT:   %as_type.loc22_60.1 => constants.%as_type.20c
// CHECK:STDOUT:   %pack_type.loc22_58 => constants.%pack_type.263
// CHECK:STDOUT:   %pattern_type.loc22_58 => constants.%pattern_type.9a4
// CHECK:STDOUT:   %x.param_patt.loc22_58.2 => constants.%x.param_patt.52b
// CHECK:STDOUT:   %x.patt.loc22_58.2 => constants.%x.patt.fac
// CHECK:STDOUT:   %.loc22_48.2 => constants.%.dcf
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%G, constants.%int_2, constants.%.72a) {
// CHECK:STDOUT:   %U.patt.loc22_16.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc22_16.1 => constants.%G
// CHECK:STDOUT:   %arity.patt.loc22_24.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc22_24.1 => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc22_34 => constants.%pack_type.ac9
// CHECK:STDOUT:   %pattern_type.loc22_34 => constants.%pattern_type.c1e
// CHECK:STDOUT:   %T.patt.loc22_34.2 => constants.%T.patt.4d5
// CHECK:STDOUT:   %T.loc22_34.1 => constants.%.72a
// CHECK:STDOUT:   %.loc22_24.2 => constants.%.acc
// CHECK:STDOUT:   %pattern_type.loc22_43 => constants.%pattern_type.721
// CHECK:STDOUT:   %u.param_patt.loc22_43.2 => constants.%u.param_patt.837
// CHECK:STDOUT:   %u.patt.loc22_43.2 => constants.%u.patt.d7a
// CHECK:STDOUT:   %.loc22_60.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc22_60.2 => constants.%.a40
// CHECK:STDOUT:   %as_type.loc22_60.1 => constants.%as_type.1de
// CHECK:STDOUT:   %pack_type.loc22_58 => constants.%pack_type.464
// CHECK:STDOUT:   %pattern_type.loc22_58 => constants.%pattern_type.09b
// CHECK:STDOUT:   %x.param_patt.loc22_58.2 => constants.%x.param_patt.68d
// CHECK:STDOUT:   %x.patt.loc22_58.2 => constants.%x.patt.b6c
// CHECK:STDOUT:   %.loc22_48.2 => constants.%.53a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc22_43 => constants.%complete_type.125
// CHECK:STDOUT:   %require_complete.loc22_58 => constants.%complete_type.41b
// CHECK:STDOUT:   %n => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc23_16.3 => constants.%i64
// CHECK:STDOUT:   %.loc23_16.4 => <not constant>
// CHECK:STDOUT:   %require_complete.loc23_20 => constants.%require_complete.bbb
// CHECK:STDOUT:   %HasV.WithSelf.V.type => constants.%HasV.WithSelf.V.type.d05
// CHECK:STDOUT:   %.loc23_26 => constants.%.bc1
// CHECK:STDOUT:   %HasV.lookup_impl_witness => constants.%HasV.lookup_impl_witness.284
// CHECK:STDOUT:   %impl.elem0.loc23_26.2 => constants.%impl.elem0.8eb
// CHECK:STDOUT:   %specific_impl_fn.loc23_26.2 => constants.%specific_impl_fn.20e
// CHECK:STDOUT:   %.loc23_30.5 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc23_30.6 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc23_30.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc23_30 => constants.%complete_type.782
// CHECK:STDOUT:   %.loc23_30.8 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc23_30.9 => <not constant>
// CHECK:STDOUT:   %.loc23_30.10 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc23_30.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- cpp_template_outer.carbon = $cpp_template_outer
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %int_32.be027e.1: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i32.72395b.1: type = class_type @Int, @Int(%int_32.be027e.1) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32.72395b.1 [concrete]
// CHECK:STDOUT:   %One.type: type = fn_type @One [concrete]
// CHECK:STDOUT:   %One: %One.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32.be027e.1 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %Consume.type: type = fn_type @Consume [concrete]
// CHECK:STDOUT:   %Consume: %Consume.type = struct_value () [concrete]
// CHECK:STDOUT:   %U.patt: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U: type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 1 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 1 [symbolic]
// CHECK:STDOUT:   %pack_type.2a0: type = pack_type type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.34e: type = pattern_type %pack_type.2a0 [symbolic]
// CHECK:STDOUT:   %T.patt.02b: %pattern_type.34e = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %T.ba9: %pack_type.2a0 = symbolic_binding T, 2 [symbolic]
// CHECK:STDOUT:   %.c0a: %pattern_type.34e = pack_expansion_pattern %T.patt.02b, %arity.patt [symbolic]
// CHECK:STDOUT:   %pattern_type.e6836e.3: type = pattern_type %U [symbolic]
// CHECK:STDOUT:   %u.param_patt.355: %pattern_type.e6836e.3 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %u.patt.b7a: %pattern_type.e6836e.3 = wrapper_binding_pattern u, %u.param_patt.355 [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.615: type = pack_element %T.ba9, %.4ee [symbolic]
// CHECK:STDOUT:   %pack_type.0e3: type = pack_type %T.ba9, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.140: type = pattern_type %pack_type.0e3 [symbolic]
// CHECK:STDOUT:   %x.param_patt.2fe: %pattern_type.140 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.b47: %pattern_type.140 = wrapper_binding_pattern x, %x.param_patt.2fe [symbolic]
// CHECK:STDOUT:   %.10713: %pattern_type.140 = pack_expansion_pattern %x.patt.b47, invalid [symbolic]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.4b70cb.2: <witness> = require_complete_type %U [symbolic]
// CHECK:STDOUT:   %require_complete.353: <witness> = require_complete_type %pack_type.0e3 [symbolic]
// CHECK:STDOUT:   %Traits.type: type = cpp_type_template_type Traits [concrete]
// CHECK:STDOUT:   %Traits.template: %Traits.type = struct_value () [concrete]
// CHECK:STDOUT:   %.a3c: type = template_inst %U [template]
// CHECK:STDOUT:   %.b37: type = type_of_inst @F.%.loc11_27.3 [template]
// CHECK:STDOUT:   %.1bf: %.b37 = splice_inst @F.%.loc11_27.3 [template]
// CHECK:STDOUT:   %.52a: type = type_of_inst @F.%size [template]
// CHECK:STDOUT:   %.62b: %.52a = splice_inst @F.%size [template]
// CHECK:STDOUT:   %One.specific_fn.a5d: <specific function> = specific_function %One, @One(%.615) [symbolic]
// CHECK:STDOUT:   %.92b: type = type_of_inst @F.%.loc11_46.5 [template]
// CHECK:STDOUT:   %.9a1: %.92b = splice_inst @F.%.loc11_46.5 [template]
// CHECK:STDOUT:   %require_complete.4dd: <witness> = require_complete_type %.92b [template]
// CHECK:STDOUT:   %.9f7: %.92b = splice_inst @F.%.loc11_46.8 [template]
// CHECK:STDOUT:   %.85a: %empty_tuple.type = splice_inst @F.%.loc11_46.10 [template]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %pack_type.b7f: type = pack_type type, %int_2.ecc [concrete]
// CHECK:STDOUT:   %.037: %pack_type.b7f = pack_value (bool, %i64) [concrete]
// CHECK:STDOUT:   %pattern_type.ce9: type = pattern_type %pack_type.b7f [concrete]
// CHECK:STDOUT:   %T.patt.7fb: %pattern_type.ce9 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %.d10: %pattern_type.ce9 = pack_expansion_pattern %T.patt.7fb, %arity.patt [symbolic]
// CHECK:STDOUT:   %u.param_patt.68b: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %u.patt.5ff: %pattern_type.d94 = wrapper_binding_pattern u, %u.param_patt.68b [concrete]
// CHECK:STDOUT:   %.388: type = pack_element %.037, %.4ee [symbolic]
// CHECK:STDOUT:   %pack_type.456: type = pack_type %.037, %int_2.ecc [concrete]
// CHECK:STDOUT:   %pattern_type.938: type = pattern_type %pack_type.456 [concrete]
// CHECK:STDOUT:   %x.param_patt.8a0: %pattern_type.938 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.6ae: %pattern_type.938 = wrapper_binding_pattern x, %x.param_patt.8a0 [concrete]
// CHECK:STDOUT:   %.79b: %pattern_type.938 = pack_expansion_pattern %x.patt.6ae, invalid [concrete]
// CHECK:STDOUT:   %complete_type.782: <witness> = complete_type_witness %empty_tuple.type [concrete]
// CHECK:STDOUT:   %complete_type.1d4: <witness> = complete_type_witness %pack_type.456 [concrete]
// CHECK:STDOUT:   %Traits: type = class_type @Traits [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.245782.1: type = splice_block imports.%Traits.decl [concrete = %Traits] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %const.003: type = const_type %i32.72395b.1 [concrete]
// CHECK:STDOUT:   %pattern_type.a76: type = pattern_type %const.003 [concrete]
// CHECK:STDOUT:   %size.patt: %pattern_type.a76 = ref_binding_pattern size [concrete]
// CHECK:STDOUT:   %size.var_patt: %pattern_type.a76 = var_pattern %size.patt [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.d8f: ref %const.003 = splice_block %size.ref.9e91f8.3 [concrete = imports.%size.var] {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %size.ref.9e91f8.3: ref %const.003 = name_ref size, imports.%size.var [concrete = imports.%size.var]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %One.specific_fn.558: <specific function> = specific_function %One, @One(%.388) [symbolic]
// CHECK:STDOUT:   %size.var: ref %i32.72395b.1 = var_storage imports.%size.var_patt [concrete]
// CHECK:STDOUT:   %int_4: %i32.72395b.1 = int_value 4 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ad6184.1: init %empty_tuple.type = splice_block %Consume.call.8d91ef.3 {
// CHECK:STDOUT:       %.12638f.3: ref %i32.72395b.1 = as_compatible imports.%size.var [concrete = %size.var]
// CHECK:STDOUT:       %.1053fd.3: ref %i32.72395b.1 = converted imports.%size.var, %.12638f.3 [concrete = %size.var]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %.066aac.3: %i32.72395b.1 = acquire_value %.1053fd.3 [concrete = %int_4]
// CHECK:STDOUT:       %.654326.3: %i32.72395b.1 = value_of_initializer @F.%One.call
// CHECK:STDOUT:       %.a054f4.3: %i32.72395b.1 = converted @F.%One.call, %.654326.3
// CHECK:STDOUT:       %Consume.call.8d91ef.3: init %empty_tuple.type = call %Consume(%.066aac.3, %.a054f4.3)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.20ccc9.1: init %empty_tuple.type = splice_block %.ad6184.1 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Traits = %Traits.template
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Traits.template: %Traits.type = struct_value () [concrete = constants.%Traits.template]
// CHECK:STDOUT:   %Traits.decl: type = class_decl @Traits [concrete = constants.%Traits] {} {}
// CHECK:STDOUT:   %size.patt: %pattern_type.a76 = ref_binding_pattern size [concrete = constants.%size.patt]
// CHECK:STDOUT:   %size.var_patt: %pattern_type.a76 = var_pattern %size.patt [concrete = constants.%size.var_patt]
// CHECK:STDOUT:   %size.var: ref %const.003 = var_storage %size.var_patt [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %U.patt.loc10_7.1: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc10_7.2 (constants.%U.patt)]
// CHECK:STDOUT:     %arity.patt.loc10_15.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 1 [symbolic = %arity.patt.loc10_15.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc10_25.1: @F.%pattern_type.loc10_25 (%pattern_type.34e) = symbolic_binding_pattern T, 2 [symbolic = %T.patt.loc10_25.2 (constants.%T.patt.02b)]
// CHECK:STDOUT:     %.loc10_15.1: @F.%pattern_type.loc10_25 (%pattern_type.34e) = pack_expansion_pattern %T.patt.loc10_25.1, %arity.patt.loc10_15.1 [symbolic = %.loc10_15.2 (constants.%.c0a)]
// CHECK:STDOUT:     %u.param_patt.loc10_41.1: @F.%pattern_type.loc10_41 (%pattern_type.e6836e.3) = value_param_pattern [symbolic = %u.param_patt.loc10_41.2 (constants.%u.param_patt.355)]
// CHECK:STDOUT:     %u.patt.loc10_41.1: @F.%pattern_type.loc10_41 (%pattern_type.e6836e.3) = wrapper_binding_pattern u, %u.param_patt.loc10_41.1 [symbolic = %u.patt.loc10_41.2 (constants.%u.patt.b7a)]
// CHECK:STDOUT:     %x.param_patt.loc10_56.1: @F.%pattern_type.loc10_56 (%pattern_type.140) = value_param_pattern [symbolic = %x.param_patt.loc10_56.2 (constants.%x.param_patt.2fe)]
// CHECK:STDOUT:     %x.patt.loc10_56.1: @F.%pattern_type.loc10_56 (%pattern_type.140) = wrapper_binding_pattern x, %x.param_patt.loc10_56.1 [symbolic = %x.patt.loc10_56.2 (constants.%x.patt.b47)]
// CHECK:STDOUT:     %.loc10_46.1: @F.%pattern_type.loc10_56 (%pattern_type.140) = pack_expansion_pattern %x.patt.loc10_56.1, invalid [symbolic = %.loc10_46.2 (constants.%.10713)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_9.1: type = splice_block %.loc10_9.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen.loc10_7: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc10_9.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc10_7.2: type = symbolic_binding U, 0 [symbolic = %U.loc10_7.1 (constants.%U)]
// CHECK:STDOUT:     %arity.loc10_15.2: Core.IntLiteral = symbolic_binding <pack arity>, 1 [symbolic = %arity.loc10_15.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc10_27.1: type = splice_block %.loc10_27.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen.loc10_25: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc10_27.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc10_25.2: @F.%pack_type.loc10_25 (%pack_type.2a0) = symbolic_binding T, 2 [symbolic = %T.loc10_25.1 (constants.%T.ba9)]
// CHECK:STDOUT:     %u.param: @F.%U.loc10_7.1 (%U) = value_param call_param0
// CHECK:STDOUT:     %U.ref.loc10: type = name_ref U, %U.loc10_7.2 [symbolic = %U.loc10_7.1 (constants.%U)]
// CHECK:STDOUT:     %u: @F.%U.loc10_7.1 (%U) = wrapper_binding u, %u.param
// CHECK:STDOUT:     %x.param: @F.%pack_type.loc10_56 (%pack_type.0e3) = value_param call_param1
// CHECK:STDOUT:     %.loc10_58.3: type = splice_block %.loc10_58.5 [symbolic = %.loc10_58.2 (constants.%.615)] {
// CHECK:STDOUT:       %T.ref: @F.%pack_type.loc10_25 (%pack_type.2a0) = name_ref T, %T.loc10_25.2 [symbolic = %T.loc10_25.1 (constants.%T.ba9)]
// CHECK:STDOUT:       %.loc10_58.4: Core.IntLiteral = pack_index [symbolic = %.loc10_58.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc10_58.5: type = pack_element %T.ref, %.loc10_58.4 [symbolic = %.loc10_58.2 (constants.%.615)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @F.%pack_type.loc10_56 (%pack_type.0e3) = wrapper_binding x, %x.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%U.loc10_7.2: type, %arity.loc10_15.2: Core.IntLiteral, %T.loc10_25.2: @F.%pack_type.loc10_25 (%pack_type.2a0)) {
// CHECK:STDOUT:   %U.patt.loc10_7.2: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc10_7.2 (constants.%U.patt)]
// CHECK:STDOUT:   %U.loc10_7.1: type = symbolic_binding U, 0 [symbolic = %U.loc10_7.1 (constants.%U)]
// CHECK:STDOUT:   %arity.patt.loc10_15.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 1 [symbolic = %arity.patt.loc10_15.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc10_15.1: Core.IntLiteral = symbolic_binding <pack arity>, 1 [symbolic = %arity.loc10_15.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc10_25: type = pack_type type, %arity.loc10_15.1 [symbolic = %pack_type.loc10_25 (constants.%pack_type.2a0)]
// CHECK:STDOUT:   %pattern_type.loc10_25: type = pattern_type %pack_type.loc10_25 [symbolic = %pattern_type.loc10_25 (constants.%pattern_type.34e)]
// CHECK:STDOUT:   %T.patt.loc10_25.2: @F.%pattern_type.loc10_25 (%pattern_type.34e) = symbolic_binding_pattern T, 2 [symbolic = %T.patt.loc10_25.2 (constants.%T.patt.02b)]
// CHECK:STDOUT:   %T.loc10_25.1: @F.%pack_type.loc10_25 (%pack_type.2a0) = symbolic_binding T, 2 [symbolic = %T.loc10_25.1 (constants.%T.ba9)]
// CHECK:STDOUT:   %.loc10_15.2: @F.%pattern_type.loc10_25 (%pattern_type.34e) = pack_expansion_pattern %T.patt.loc10_25.2, %arity.patt.loc10_15.2 [symbolic = %.loc10_15.2 (constants.%.c0a)]
// CHECK:STDOUT:   %pattern_type.loc10_41: type = pattern_type %U.loc10_7.1 [symbolic = %pattern_type.loc10_41 (constants.%pattern_type.e6836e.3)]
// CHECK:STDOUT:   %u.param_patt.loc10_41.2: @F.%pattern_type.loc10_41 (%pattern_type.e6836e.3) = value_param_pattern [symbolic = %u.param_patt.loc10_41.2 (constants.%u.param_patt.355)]
// CHECK:STDOUT:   %u.patt.loc10_41.2: @F.%pattern_type.loc10_41 (%pattern_type.e6836e.3) = wrapper_binding_pattern u, %u.param_patt.loc10_41.2 [symbolic = %u.patt.loc10_41.2 (constants.%u.patt.b7a)]
// CHECK:STDOUT:   %.loc10_58.1: Core.IntLiteral = pack_index [symbolic = %.loc10_58.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc10_58.2: type = pack_element %T.loc10_25.1, %.loc10_58.1 [symbolic = %.loc10_58.2 (constants.%.615)]
// CHECK:STDOUT:   %pack_type.loc10_56: type = pack_type %T.loc10_25.1, %arity.loc10_15.1 [symbolic = %pack_type.loc10_56 (constants.%pack_type.0e3)]
// CHECK:STDOUT:   %pattern_type.loc10_56: type = pattern_type %pack_type.loc10_56 [symbolic = %pattern_type.loc10_56 (constants.%pattern_type.140)]
// CHECK:STDOUT:   %x.param_patt.loc10_56.2: @F.%pattern_type.loc10_56 (%pattern_type.140) = value_param_pattern [symbolic = %x.param_patt.loc10_56.2 (constants.%x.param_patt.2fe)]
// CHECK:STDOUT:   %x.patt.loc10_56.2: @F.%pattern_type.loc10_56 (%pattern_type.140) = wrapper_binding_pattern x, %x.param_patt.loc10_56.2 [symbolic = %x.patt.loc10_56.2 (constants.%x.patt.b47)]
// CHECK:STDOUT:   %.loc10_46.2: @F.%pattern_type.loc10_56 (%pattern_type.140) = pack_expansion_pattern %x.patt.loc10_56.2, invalid [symbolic = %.loc10_46.2 (constants.%.10713)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc10_41: <witness> = require_complete_type %U.loc10_7.1 [symbolic = %require_complete.loc10_41 (constants.%require_complete.4b70cb.2)]
// CHECK:STDOUT:   %require_complete.loc10_56: <witness> = require_complete_type %pack_type.loc10_56 [symbolic = %require_complete.loc10_56 (constants.%require_complete.353)]
// CHECK:STDOUT:   %.loc11_26.2: type = template_inst %U.loc10_7.1 [template = %.loc11_26.2 (constants.%.a3c)]
// CHECK:STDOUT:   %.loc11_27.3: <instruction> = call_action (%Traits.ref, %.loc11_26.1), false [template]
// CHECK:STDOUT:   %.loc11_27.4: type = type_of_inst %.loc11_27.3 [template = %.loc11_27.4 (constants.%.b37)]
// CHECK:STDOUT:   %.loc11_27.5: @F.%.loc11_27.4 (%.b37) = splice_inst %.loc11_27.3 [template = %.loc11_27.5 (constants.%.1bf)]
// CHECK:STDOUT:   %size: <instruction> = access_member_action %.loc11_27.2, size [template]
// CHECK:STDOUT:   %.loc11_28.3: type = type_of_inst %size [template = %.loc11_28.3 (constants.%.52a)]
// CHECK:STDOUT:   %.loc11_28.4: @F.%.loc11_28.3 (%.52a) = splice_inst %size [template = %.loc11_28.4 (constants.%.62b)]
// CHECK:STDOUT:   %One.specific_fn.loc11_35.2: <specific function> = specific_function constants.%One, @One(%.loc10_58.2) [symbolic = %One.specific_fn.loc11_35.2 (constants.%One.specific_fn.a5d)]
// CHECK:STDOUT:   %.loc11_46.5: <instruction> = call_action (%Consume.ref, %.loc11_28.2, %One.call), false [template]
// CHECK:STDOUT:   %.loc11_46.6: type = type_of_inst %.loc11_46.5 [template = %.loc11_46.6 (constants.%.92b)]
// CHECK:STDOUT:   %.loc11_46.7: @F.%.loc11_46.6 (%.92b) = splice_inst %.loc11_46.5 [template = %.loc11_46.7 (constants.%.9a1)]
// CHECK:STDOUT:   %require_complete.loc11: <witness> = require_complete_type %.loc11_46.6 [template = %require_complete.loc11 (constants.%require_complete.4dd)]
// CHECK:STDOUT:   %.loc11_46.8: <instruction> = convert_to_category_action %.loc11_46.2, discarded [template]
// CHECK:STDOUT:   %.loc11_46.9: @F.%.loc11_46.6 (%.92b) = splice_inst %.loc11_46.8 [template = %.loc11_46.9 (constants.%.9f7)]
// CHECK:STDOUT:   %.loc11_46.10: <instruction> = destroy_temporaries_action (%.loc11_46.8, %.loc11_46.5, %size, %.loc11_27.3), invalid [template]
// CHECK:STDOUT:   %.loc11_46.11: %empty_tuple.type = splice_inst %.loc11_46.10 [template = %.loc11_46.11 (constants.%.85a)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%u.param: @F.%U.loc10_7.1 (%U), %x.param: @F.%pack_type.loc10_56 (%pack_type.0e3)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     pack_expansion_statement %arity.loc10_15.2 {
// CHECK:STDOUT:       %Consume.ref: %Consume.type = name_ref Consume, file.%Consume.decl [concrete = constants.%Consume]
// CHECK:STDOUT:       %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %Traits.ref: %Traits.type = name_ref Traits, imports.%Traits.template [concrete = constants.%Traits.template]
// CHECK:STDOUT:       %U.ref.loc11: type = name_ref U, %U.loc10_7.2 [symbolic = %U.loc10_7.1 (constants.%U)]
// CHECK:STDOUT:       %.loc11_26.1: type = template_inst %U.ref.loc11 [template = %.loc11_26.2 (constants.%.a3c)]
// CHECK:STDOUT:       %.loc11_27.1: type = type_of_inst %.loc11_27.3 [template = %.loc11_27.4 (constants.%.b37)]
// CHECK:STDOUT:       %.loc11_27.2: @F.%.loc11_27.4 (%.b37) = splice_inst %.loc11_27.3 [template = %.loc11_27.5 (constants.%.1bf)]
// CHECK:STDOUT:       %.loc11_28.1: type = type_of_inst %size [template = %.loc11_28.3 (constants.%.52a)]
// CHECK:STDOUT:       %.loc11_28.2: @F.%.loc11_28.3 (%.52a) = splice_inst %size [template = %.loc11_28.4 (constants.%.62b)]
// CHECK:STDOUT:       %One.ref: %One.type = name_ref One, file.%One.decl [concrete = constants.%One]
// CHECK:STDOUT:       %x.ref: @F.%pack_type.loc10_56 (%pack_type.0e3) = name_ref x, %x
// CHECK:STDOUT:       %.loc11_39.1: Core.IntLiteral = pack_index [symbolic = %.loc10_58.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc11_39.2: Core.IntLiteral = pack_index [symbolic = %.loc10_58.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc11_39.3: type = pack_element constants.%T.ba9, %.loc11_39.2 [symbolic = %.loc10_58.2 (constants.%.615)]
// CHECK:STDOUT:       %.loc11_39.4: @F.%.loc10_58.2 (%.615) = pack_element %x.ref, %.loc11_39.1
// CHECK:STDOUT:       %One.specific_fn.loc11_35.1: <specific function> = specific_function %One.ref, @One(constants.%.615) [symbolic = %One.specific_fn.loc11_35.2 (constants.%One.specific_fn.a5d)]
// CHECK:STDOUT:       %One.call: init %i32.72395b.1 = call %One.specific_fn.loc11_35.1(%.loc11_39.4)
// CHECK:STDOUT:       %.loc11_46.1: type = type_of_inst %.loc11_46.5 [template = %.loc11_46.6 (constants.%.92b)]
// CHECK:STDOUT:       %.loc11_46.2: @F.%.loc11_46.6 (%.92b) = splice_inst %.loc11_46.5 [template = %.loc11_46.7 (constants.%.9a1)]
// CHECK:STDOUT:       %.loc11_46.3: @F.%.loc11_46.6 (%.92b) = splice_inst %.loc11_46.8 [template = %.loc11_46.9 (constants.%.9f7)]
// CHECK:STDOUT:       %.loc11_46.4: %empty_tuple.type = splice_inst %.loc11_46.10 [template = %.loc11_46.11 (constants.%.85a)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%U, constants.%arity, constants.%T.ba9) {
// CHECK:STDOUT:   %U.patt.loc10_7.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc10_7.1 => constants.%U
// CHECK:STDOUT:   %arity.patt.loc10_15.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc10_15.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc10_25 => constants.%pack_type.2a0
// CHECK:STDOUT:   %pattern_type.loc10_25 => constants.%pattern_type.34e
// CHECK:STDOUT:   %T.patt.loc10_25.2 => constants.%T.patt.02b
// CHECK:STDOUT:   %T.loc10_25.1 => constants.%T.ba9
// CHECK:STDOUT:   %.loc10_15.2 => constants.%.c0a
// CHECK:STDOUT:   %pattern_type.loc10_41 => constants.%pattern_type.e6836e.3
// CHECK:STDOUT:   %u.param_patt.loc10_41.2 => constants.%u.param_patt.355
// CHECK:STDOUT:   %u.patt.loc10_41.2 => constants.%u.patt.b7a
// CHECK:STDOUT:   %.loc10_58.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc10_58.2 => constants.%.615
// CHECK:STDOUT:   %pack_type.loc10_56 => constants.%pack_type.0e3
// CHECK:STDOUT:   %pattern_type.loc10_56 => constants.%pattern_type.140
// CHECK:STDOUT:   %x.param_patt.loc10_56.2 => constants.%x.param_patt.2fe
// CHECK:STDOUT:   %x.patt.loc10_56.2 => constants.%x.patt.b47
// CHECK:STDOUT:   %.loc10_46.2 => constants.%.10713
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%i32.72395b.1, constants.%int_2.ecc, constants.%.037) {
// CHECK:STDOUT:   %U.patt.loc10_7.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc10_7.1 => constants.%i32.72395b.1
// CHECK:STDOUT:   %arity.patt.loc10_15.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc10_15.1 => constants.%int_2.ecc
// CHECK:STDOUT:   %pack_type.loc10_25 => constants.%pack_type.b7f
// CHECK:STDOUT:   %pattern_type.loc10_25 => constants.%pattern_type.ce9
// CHECK:STDOUT:   %T.patt.loc10_25.2 => constants.%T.patt.7fb
// CHECK:STDOUT:   %T.loc10_25.1 => constants.%.037
// CHECK:STDOUT:   %.loc10_15.2 => constants.%.d10
// CHECK:STDOUT:   %pattern_type.loc10_41 => constants.%pattern_type.d94
// CHECK:STDOUT:   %u.param_patt.loc10_41.2 => constants.%u.param_patt.68b
// CHECK:STDOUT:   %u.patt.loc10_41.2 => constants.%u.patt.5ff
// CHECK:STDOUT:   %.loc10_58.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc10_58.2 => constants.%.388
// CHECK:STDOUT:   %pack_type.loc10_56 => constants.%pack_type.456
// CHECK:STDOUT:   %pattern_type.loc10_56 => constants.%pattern_type.938
// CHECK:STDOUT:   %x.param_patt.loc10_56.2 => constants.%x.param_patt.8a0
// CHECK:STDOUT:   %x.patt.loc10_56.2 => constants.%x.patt.6ae
// CHECK:STDOUT:   %.loc10_46.2 => constants.%.79b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc10_41 => constants.%complete_type.f8a
// CHECK:STDOUT:   %require_complete.loc10_56 => constants.%complete_type.1d4
// CHECK:STDOUT:   %.loc11_26.2 => constants.%i32.72395b.1
// CHECK:STDOUT:   %.loc11_27.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc11_27.4 => type
// CHECK:STDOUT:   %.loc11_27.5 => constants.%Traits
// CHECK:STDOUT:   %size => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc11_28.3 => constants.%const.003
// CHECK:STDOUT:   %.loc11_28.4 => imports.%size.var
// CHECK:STDOUT:   %One.specific_fn.loc11_35.2 => constants.%One.specific_fn.558
// CHECK:STDOUT:   %.loc11_46.5 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc11_46.6 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc11_46.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc11 => constants.%complete_type.782
// CHECK:STDOUT:   %.loc11_46.8 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc11_46.9 => <not constant>
// CHECK:STDOUT:   %.loc11_46.10 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc11_46.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_caller.carbon = $generic_caller
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Code.type: type = facet_type <@Code> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %ForEach.type: type = fn_type @ForEach [concrete]
// CHECK:STDOUT:   %ForEach: %ForEach.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.95b: type = pattern_type %Code.type [concrete]
// CHECK:STDOUT:   %T.patt.dbf: %pattern_type.95b = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.6cf: %Code.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %U.patt: %pattern_type.95b = symbolic_binding_pattern U, 1 [symbolic]
// CHECK:STDOUT:   %U: %Code.type = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type.6d8: type = facet_access_type %T.6cf [symbolic]
// CHECK:STDOUT:   %pattern_type.d99f00.2: type = pattern_type %T.as_type.6d8 [symbolic]
// CHECK:STDOUT:   %x.param_patt.983: %pattern_type.d99f00.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.a1d: %pattern_type.d99f00.2 = wrapper_binding_pattern x, %x.param_patt.983 [symbolic]
// CHECK:STDOUT:   %U.as_type: type = facet_access_type %U [symbolic]
// CHECK:STDOUT:   %pattern_type.335: type = pattern_type %U.as_type [symbolic]
// CHECK:STDOUT:   %y.param_patt: %pattern_type.335 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %y.patt: %pattern_type.335 = wrapper_binding_pattern y, %y.param_patt [symbolic]
// CHECK:STDOUT:   %Caller.type: type = fn_type @Caller [concrete]
// CHECK:STDOUT:   %Caller: %Caller.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.f24: <witness> = require_complete_type %T.as_type.6d8 [symbolic]
// CHECK:STDOUT:   %require_complete.f57: <witness> = require_complete_type %U.as_type [symbolic]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.as_type.6d8, %U.as_type, %T.as_type.6d8) [symbolic]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %pack_type.dba: type = pack_type type, %int_3 [concrete]
// CHECK:STDOUT:   %.2c0: %pack_type.dba = pack_value (%T.as_type.6d8, %U.as_type, %T.as_type.6d8) [symbolic]
// CHECK:STDOUT:   %pack_type.65a: type = pack_type %Code.type, %int_3 [concrete]
// CHECK:STDOUT:   %.8b4: %pack_type.65a = pack_value (%T.6cf, %U, %T.6cf) [symbolic]
// CHECK:STDOUT:   %pack_type.144: type = pack_type %.8b4, %int_3 [symbolic]
// CHECK:STDOUT:   %ForEach.specific_fn: <specific function> = specific_function %ForEach, @ForEach(%int_3, %.8b4) [symbolic]
// CHECK:STDOUT:   %require_complete.a66: <witness> = require_complete_type %pack_type.144 [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Caller.decl: %Caller.type = fn_decl @Caller [concrete = constants.%Caller] {
// CHECK:STDOUT:     %T.patt.loc14_12.1: %pattern_type.95b = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc14_12.2 (constants.%T.patt.dbf)]
// CHECK:STDOUT:     %U.patt.loc14_21.1: %pattern_type.95b = symbolic_binding_pattern U, 1 [symbolic = %U.patt.loc14_21.2 (constants.%U.patt)]
// CHECK:STDOUT:     %x.param_patt.loc14_30.1: @Caller.%pattern_type.loc14_30 (%pattern_type.d99f00.2) = value_param_pattern [symbolic = %x.param_patt.loc14_30.2 (constants.%x.param_patt.983)]
// CHECK:STDOUT:     %x.patt.loc14_30.1: @Caller.%pattern_type.loc14_30 (%pattern_type.d99f00.2) = wrapper_binding_pattern x, %x.param_patt.loc14_30.1 [symbolic = %x.patt.loc14_30.2 (constants.%x.patt.a1d)]
// CHECK:STDOUT:     %y.param_patt.loc14_36.1: @Caller.%pattern_type.loc14_36 (%pattern_type.335) = value_param_pattern [symbolic = %y.param_patt.loc14_36.2 (constants.%y.param_patt)]
// CHECK:STDOUT:     %y.patt.loc14_36.1: @Caller.%pattern_type.loc14_36 (%pattern_type.335) = wrapper_binding_pattern y, %y.param_patt.loc14_36.1 [symbolic = %y.patt.loc14_36.2 (constants.%y.patt)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc14_14: type = splice_block %Code.ref.loc14_14 [concrete = constants.%Code.type] {
// CHECK:STDOUT:       %.Self.frozen.loc14_12: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Code.ref.loc14_14: type = name_ref Code, file.%Code.decl [concrete = constants.%Code.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc14_12.2: %Code.type = symbolic_binding T, 0 [symbolic = %T.loc14_12.1 (constants.%T.6cf)]
// CHECK:STDOUT:     %.loc14_23: type = splice_block %Code.ref.loc14_23 [concrete = constants.%Code.type] {
// CHECK:STDOUT:       %.Self.frozen.loc14_21: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Code.ref.loc14_23: type = name_ref Code, file.%Code.decl [concrete = constants.%Code.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc14_21.2: %Code.type = symbolic_binding U, 1 [symbolic = %U.loc14_21.1 (constants.%U)]
// CHECK:STDOUT:     %x.param: @Caller.%T.as_type.loc14_32.1 (%T.as_type.6d8) = value_param call_param0
// CHECK:STDOUT:     %.loc14_32.1: type = splice_block %.loc14_32.2 [symbolic = %T.as_type.loc14_32.1 (constants.%T.as_type.6d8)] {
// CHECK:STDOUT:       %T.ref: %Code.type = name_ref T, %T.loc14_12.2 [symbolic = %T.loc14_12.1 (constants.%T.6cf)]
// CHECK:STDOUT:       %T.as_type.loc14_32.2: type = facet_access_type %T.ref [symbolic = %T.as_type.loc14_32.1 (constants.%T.as_type.6d8)]
// CHECK:STDOUT:       %.loc14_32.2: type = converted %T.ref, %T.as_type.loc14_32.2 [symbolic = %T.as_type.loc14_32.1 (constants.%T.as_type.6d8)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @Caller.%T.as_type.loc14_32.1 (%T.as_type.6d8) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %y.param: @Caller.%U.as_type.loc14_38.1 (%U.as_type) = value_param call_param1
// CHECK:STDOUT:     %.loc14_38.1: type = splice_block %.loc14_38.2 [symbolic = %U.as_type.loc14_38.1 (constants.%U.as_type)] {
// CHECK:STDOUT:       %U.ref: %Code.type = name_ref U, %U.loc14_21.2 [symbolic = %U.loc14_21.1 (constants.%U)]
// CHECK:STDOUT:       %U.as_type.loc14_38.2: type = facet_access_type %U.ref [symbolic = %U.as_type.loc14_38.1 (constants.%U.as_type)]
// CHECK:STDOUT:       %.loc14_38.2: type = converted %U.ref, %U.as_type.loc14_38.2 [symbolic = %U.as_type.loc14_38.1 (constants.%U.as_type)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %y: @Caller.%U.as_type.loc14_38.1 (%U.as_type) = wrapper_binding y, %y.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Caller(%T.loc14_12.2: %Code.type, %U.loc14_21.2: %Code.type) {
// CHECK:STDOUT:   %T.patt.loc14_12.2: %pattern_type.95b = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc14_12.2 (constants.%T.patt.dbf)]
// CHECK:STDOUT:   %T.loc14_12.1: %Code.type = symbolic_binding T, 0 [symbolic = %T.loc14_12.1 (constants.%T.6cf)]
// CHECK:STDOUT:   %U.patt.loc14_21.2: %pattern_type.95b = symbolic_binding_pattern U, 1 [symbolic = %U.patt.loc14_21.2 (constants.%U.patt)]
// CHECK:STDOUT:   %U.loc14_21.1: %Code.type = symbolic_binding U, 1 [symbolic = %U.loc14_21.1 (constants.%U)]
// CHECK:STDOUT:   %T.as_type.loc14_32.1: type = facet_access_type %T.loc14_12.1 [symbolic = %T.as_type.loc14_32.1 (constants.%T.as_type.6d8)]
// CHECK:STDOUT:   %pattern_type.loc14_30: type = pattern_type %T.as_type.loc14_32.1 [symbolic = %pattern_type.loc14_30 (constants.%pattern_type.d99f00.2)]
// CHECK:STDOUT:   %x.param_patt.loc14_30.2: @Caller.%pattern_type.loc14_30 (%pattern_type.d99f00.2) = value_param_pattern [symbolic = %x.param_patt.loc14_30.2 (constants.%x.param_patt.983)]
// CHECK:STDOUT:   %x.patt.loc14_30.2: @Caller.%pattern_type.loc14_30 (%pattern_type.d99f00.2) = wrapper_binding_pattern x, %x.param_patt.loc14_30.2 [symbolic = %x.patt.loc14_30.2 (constants.%x.patt.a1d)]
// CHECK:STDOUT:   %U.as_type.loc14_38.1: type = facet_access_type %U.loc14_21.1 [symbolic = %U.as_type.loc14_38.1 (constants.%U.as_type)]
// CHECK:STDOUT:   %pattern_type.loc14_36: type = pattern_type %U.as_type.loc14_38.1 [symbolic = %pattern_type.loc14_36 (constants.%pattern_type.335)]
// CHECK:STDOUT:   %y.param_patt.loc14_36.2: @Caller.%pattern_type.loc14_36 (%pattern_type.335) = value_param_pattern [symbolic = %y.param_patt.loc14_36.2 (constants.%y.param_patt)]
// CHECK:STDOUT:   %y.patt.loc14_36.2: @Caller.%pattern_type.loc14_36 (%pattern_type.335) = wrapper_binding_pattern y, %y.param_patt.loc14_36.2 [symbolic = %y.patt.loc14_36.2 (constants.%y.patt)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc14_30: <witness> = require_complete_type %T.as_type.loc14_32.1 [symbolic = %require_complete.loc14_30 (constants.%require_complete.f24)]
// CHECK:STDOUT:   %require_complete.loc14_36: <witness> = require_complete_type %U.as_type.loc14_38.1 [symbolic = %require_complete.loc14_36 (constants.%require_complete.f57)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.as_type.loc14_32.1, %U.as_type.loc14_38.1, %T.as_type.loc14_32.1) [symbolic = %tuple.type (constants.%tuple.type)]
// CHECK:STDOUT:   %.loc15_18.8: %pack_type.dba = pack_value (%T.as_type.loc14_32.1, %U.as_type.loc14_38.1, %T.as_type.loc14_32.1) [symbolic = %.loc15_18.8 (constants.%.2c0)]
// CHECK:STDOUT:   %.loc15_18.9: %pack_type.65a = pack_value (%T.loc14_12.1, %U.loc14_21.1, %T.loc14_12.1) [symbolic = %.loc15_18.9 (constants.%.8b4)]
// CHECK:STDOUT:   %ForEach.specific_fn.loc15_3.2: <specific function> = specific_function constants.%ForEach, @ForEach(constants.%int_3, %.loc15_18.9) [symbolic = %ForEach.specific_fn.loc15_3.2 (constants.%ForEach.specific_fn)]
// CHECK:STDOUT:   %pack_type: type = pack_type %.loc15_18.9, constants.%int_3 [symbolic = %pack_type (constants.%pack_type.144)]
// CHECK:STDOUT:   %require_complete.loc15: <witness> = require_complete_type %pack_type [symbolic = %require_complete.loc15 (constants.%require_complete.a66)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @Caller.%T.as_type.loc14_32.1 (%T.as_type.6d8), %y.param: @Caller.%U.as_type.loc14_38.1 (%U.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %ForEach.ref: %ForEach.type = name_ref ForEach, file.%ForEach.decl [concrete = constants.%ForEach]
// CHECK:STDOUT:     %x.ref.loc15_11: @Caller.%T.as_type.loc14_32.1 (%T.as_type.6d8) = name_ref x, %x
// CHECK:STDOUT:     %y.ref: @Caller.%U.as_type.loc14_38.1 (%U.as_type) = name_ref y, %y
// CHECK:STDOUT:     %x.ref.loc15_17: @Caller.%T.as_type.loc14_32.1 (%T.as_type.6d8) = name_ref x, %x
// CHECK:STDOUT:     %.loc15_11.1: @Caller.%tuple.type (%tuple.type) = pack_literal (%x.ref.loc15_11, %y.ref, %x.ref.loc15_17)
// CHECK:STDOUT:     %int_3.loc15_18.1: Core.IntLiteral = int_value 3 [concrete = constants.%int_3]
// CHECK:STDOUT:     %.loc15_18.1: %pack_type.dba = pack_value (constants.%T.as_type.6d8, constants.%U.as_type, constants.%T.as_type.6d8) [symbolic = %.loc15_18.8 (constants.%.2c0)]
// CHECK:STDOUT:     %int_3.loc15_18.2: Core.IntLiteral = int_value 3 [concrete = constants.%int_3]
// CHECK:STDOUT:     %.loc15_18.2: %pack_type.dba = pack_value (constants.%T.as_type.6d8, constants.%U.as_type, constants.%T.as_type.6d8) [symbolic = %.loc15_18.8 (constants.%.2c0)]
// CHECK:STDOUT:     %.loc15_18.3: %Code.type = converted constants.%T.as_type.6d8, constants.%T.6cf [symbolic = %T.loc14_12.1 (constants.%T.6cf)]
// CHECK:STDOUT:     %.loc15_18.4: %Code.type = converted constants.%U.as_type, constants.%U [symbolic = %U.loc14_21.1 (constants.%U)]
// CHECK:STDOUT:     %.loc15_18.5: %Code.type = converted constants.%T.as_type.6d8, constants.%T.6cf [symbolic = %T.loc14_12.1 (constants.%T.6cf)]
// CHECK:STDOUT:     %.loc15_18.6: %pack_type.65a = pack_value (%.loc15_18.3, %.loc15_18.4, %.loc15_18.5) [symbolic = %.loc15_18.9 (constants.%.8b4)]
// CHECK:STDOUT:     %.loc15_18.7: %pack_type.65a = converted constants.%.2c0, %.loc15_18.6 [symbolic = %.loc15_18.9 (constants.%.8b4)]
// CHECK:STDOUT:     %ForEach.specific_fn.loc15_3.1: <specific function> = specific_function %ForEach.ref, @ForEach(constants.%int_3, constants.%.8b4) [symbolic = %ForEach.specific_fn.loc15_3.2 (constants.%ForEach.specific_fn)]
// CHECK:STDOUT:     %.loc15_11.2: %pack_type.dba = pack_value (constants.%T.as_type.6d8, constants.%U.as_type, constants.%T.as_type.6d8) [symbolic = %.loc15_18.8 (constants.%.2c0)]
// CHECK:STDOUT:     %.loc15_11.3: %pack_type.dba = pack_value (constants.%T.as_type.6d8, constants.%U.as_type, constants.%T.as_type.6d8) [symbolic = %.loc15_18.8 (constants.%.2c0)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %.loc15_11.4: @Caller.%pack_type (%pack_type.144) = pack_value (%x.ref.loc15_11, %y.ref, %x.ref.loc15_17)
// CHECK:STDOUT:     %.loc15_11.5: @Caller.%pack_type (%pack_type.144) = converted %.loc15_11.1, %.loc15_11.4
// CHECK:STDOUT:     %ForEach.call: init %empty_tuple.type = call %ForEach.specific_fn.loc15_3.1(%.loc15_11.5)
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Caller(constants.%T.6cf, constants.%U) {
// CHECK:STDOUT:   %T.patt.loc14_12.2 => constants.%T.patt.dbf
// CHECK:STDOUT:   %T.loc14_12.1 => constants.%T.6cf
// CHECK:STDOUT:   %U.patt.loc14_21.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc14_21.1 => constants.%U
// CHECK:STDOUT:   %T.as_type.loc14_32.1 => constants.%T.as_type.6d8
// CHECK:STDOUT:   %pattern_type.loc14_30 => constants.%pattern_type.d99f00.2
// CHECK:STDOUT:   %x.param_patt.loc14_30.2 => constants.%x.param_patt.983
// CHECK:STDOUT:   %x.patt.loc14_30.2 => constants.%x.patt.a1d
// CHECK:STDOUT:   %U.as_type.loc14_38.1 => constants.%U.as_type
// CHECK:STDOUT:   %pattern_type.loc14_36 => constants.%pattern_type.335
// CHECK:STDOUT:   %y.param_patt.loc14_36.2 => constants.%y.param_patt
// CHECK:STDOUT:   %y.patt.loc14_36.2 => constants.%y.patt
// CHECK:STDOUT: }
// CHECK:STDOUT:
