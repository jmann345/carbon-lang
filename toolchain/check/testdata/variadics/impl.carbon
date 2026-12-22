// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/variadics/impl.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/variadics/impl.carbon

// --- select.carbon
library "[[@TEST_NAME]]";

interface Count {
  fn N(self) -> i64;
}

//@dump-sem-ir-begin
impl forall [... each T: type] (... each T) as Count {
  fn N(unused self) -> i64 { return 7; }
}
//@dump-sem-ir-end

fn Call(t: (i64, bool), e: ()) -> i64 {
  //@dump-sem-ir-begin
  t.(Count.N)();
  return e.(Count.N)();
  //@dump-sem-ir-end
}

// --- requirement.carbon
library "[[@TEST_NAME]]";

fn Add(a: i64, b: i64) -> i64 = "int.sadd";

interface Code {
  fn Get(self) -> i64;
}

impl i64 as Code {
  fn Get(self) -> i64 { return self; }
}

//@dump-sem-ir-begin
impl forall [... each T: Code] (... each T) as Code {
  fn Get(self) -> i64 {
    let (... each x: each T) = self;
    var total: i64 = 0;
    ... total = Add(total, each x.Get());
    return total;
  }
}
//@dump-sem-ir-end

fn Call(t: (i64, (i64, i64))) -> i64 {
  //@dump-sem-ir-begin
  return t.(Code.Get)();
  //@dump-sem-ir-end
}

// --- generic_use.carbon
library "[[@TEST_NAME]]";

interface Count {
  fn N(self) -> i64;
}

impl forall [... each T: type] (... each T) as Count {
  fn N(unused self) -> i64 { return 7; }
}

fn Use[V: Count](v: V) -> i64 { return v.N(); }

fn Call(t: (i64, bool)) -> i64 {
  //@dump-sem-ir-begin
  return Use(t);
  //@dump-sem-ir-end
}

// --- non_tuple_query.carbon
library "[[@TEST_NAME]]";

interface Count {
  fn N(self) -> i64;
}

impl forall [... each T: type] (... each T) as Count {
  fn N(unused self) -> i64 { return 7; }
}

impl i64 as Count {
  fn N(self) -> i64 { return self; }
}

fn Call(x: i64) -> i64 {
  //@dump-sem-ir-begin
  return x.(Count.N)();
  //@dump-sem-ir-end
}

// --- symbolic_query.carbon
library "[[@TEST_NAME]]";

interface Count {
  fn N(self) -> i64;
}

impl forall [... each T: type] (... each T) as Count {
  fn N(unused self) -> i64 { return 7; }
}

//@dump-sem-ir-begin
fn H[... each T: type](t: (... each T)) -> i64 {
  return t.(Count.N)();
}
//@dump-sem-ir-end

// --- self_query.carbon
library "[[@TEST_NAME]]";

interface Count {
  fn N(self) -> i64;
  fn Twice(self) -> i64;
}

//@dump-sem-ir-begin
impl forall [... each T: type] (... each T) as Count {
  fn N(unused self) -> i64 { return 7; }
  fn Twice(self) -> i64 { return self.(Count.N)(); }
}
//@dump-sem-ir-end

// --- lib.carbon
library "[[@TEST_NAME]]";

interface Count {
  fn N(self) -> i64;
}

impl forall [... each T: type] (... each T) as Count {
  fn N(unused self) -> i64 { return 7; }
}

// --- use.carbon
library "[[@TEST_NAME]]";

import library "lib";

fn Call(t: (i64, bool, i64)) -> i64 {
  //@dump-sem-ir-begin
  return t.(Count.N)();
  //@dump-sem-ir-end
}

// --- rank.carbon
library "[[@TEST_NAME]]";

fn Add(a: i64, b: i64) -> i64 = "int.sadd";

interface Count {
  fn N(self) -> i64;
}

impl forall [T: type] T as Count {
  fn N(unused self) -> i64 { return 1; }
}

impl forall [... each T: type] (... each T) as Count {
  fn N(unused self) -> i64 { return 2; }
}

impl forall [T: type, U: type] (T, U) as Count {
  fn N(unused self) -> i64 { return 3; }
}

fn Call(x: i64, p: (i64, bool), t: (i64, bool, i64), e: ()) -> i64 {
  //@dump-sem-ir-begin
  return Add(Add(Add(x.(Count.N)(), p.(Count.N)()), t.(Count.N)()),
             e.(Count.N)());
  //@dump-sem-ir-end
}

// --- rank_reversed.carbon
library "[[@TEST_NAME]]";

fn Add(a: i64, b: i64) -> i64 = "int.sadd";

interface Count {
  fn N(self) -> i64;
}

impl forall [T: type, U: type] (T, U) as Count {
  fn N(unused self) -> i64 { return 3; }
}

impl forall [... each T: type] (... each T) as Count {
  fn N(unused self) -> i64 { return 2; }
}

impl forall [T: type] T as Count {
  fn N(unused self) -> i64 { return 1; }
}

fn Call(x: i64, p: (i64, bool), t: (i64, bool, i64), e: ()) -> i64 {
  //@dump-sem-ir-begin
  return Add(Add(Add(x.(Count.N)(), p.(Count.N)()), t.(Count.N)()),
             e.(Count.N)());
  //@dump-sem-ir-end
}

// --- rank_elements_after.carbon
library "[[@TEST_NAME]]";

fn Add(a: i64, b: i64) -> i64 = "int.sadd";

interface Count {
  fn N(self) -> i64;
}

impl forall [... each T: type] (... each T, bool) as Count {
  fn N(unused self) -> i64 { return 1; }
}

impl forall [... each T: type] (... each T) as Count {
  fn N(unused self) -> i64 { return 2; }
}

fn Call(a: (i64, bool), b: (bool, i64), c: (bool,)) -> i64 {
  //@dump-sem-ir-begin
  return Add(Add(a.(Count.N)(), b.(Count.N)()), c.(Count.N)());
  //@dump-sem-ir-end
}

// --- rank_elements_after_reversed.carbon
library "[[@TEST_NAME]]";

fn Add(a: i64, b: i64) -> i64 = "int.sadd";

interface Count {
  fn N(self) -> i64;
}

impl forall [... each T: type] (... each T) as Count {
  fn N(unused self) -> i64 { return 2; }
}

impl forall [... each T: type] (... each T, bool) as Count {
  fn N(unused self) -> i64 { return 1; }
}

fn Call(a: (i64, bool), b: (bool, i64), c: (bool,)) -> i64 {
  //@dump-sem-ir-begin
  return Add(Add(a.(Count.N)(), b.(Count.N)()), c.(Count.N)());
  //@dump-sem-ir-end
}

// --- body_expansion.carbon
library "[[@TEST_NAME]]";

interface HasN {
  let N: i64;
}
impl i64 as HasN where .N = 3 {}
impl bool as HasN where .N = 40 {}

interface Sum {
  fn Get(self) -> i64;
}

fn Add(a: i64, b: i64) -> i64 = "int.sadd";

//@dump-sem-ir-begin
impl forall [... each T: HasN] (... each T) as Sum {
  fn Get(unused self) -> i64 {
    var s: i64 = 0;
    ... s = Add(s, (each T).N);
    return s;
  }
}
//@dump-sem-ir-end

fn Call(t: (i64, bool, i64)) -> i64 {
  return t.(Sum.Get)();
}

// CHECK:STDOUT: --- select.carbon = $select
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Count.type: type = facet_type <@Count> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %.baa: Core.Form = init_form %i64 [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %return.param_patt.e00: %pattern_type.c0e = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.e8c: %pattern_type.c0e = return_slot_pattern %return.param_patt.e00, %i64 [concrete]
// CHECK:STDOUT:   %Count.assoc_type: type = assoc_entity_type @Count [concrete]
// CHECK:STDOUT:   %assoc0.5ad: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.c59: type = pack_type type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.649: type = pattern_type %pack_type.c59 [symbolic]
// CHECK:STDOUT:   %T.patt.5df: %pattern_type.649 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T: %pack_type.c59 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.208: %pattern_type.649 = pack_expansion_pattern %T.patt.5df, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.501: type = pack_element %T, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.f4f: type = tuple_type (%pack_type.c59) [symbolic]
// CHECK:STDOUT:   %tuple.164: %tuple.type.f4f = tuple_value (%T) [symbolic]
// CHECK:STDOUT:   %pack_type.0ba: type = pack_type %T, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.56f: type = tuple_type (%pack_type.0ba) [symbolic]
// CHECK:STDOUT:   %.0f6: <witness> = impl_self_witness %tuple.type.56f, @Count [symbolic]
// CHECK:STDOUT:   %Count.impl_witness.292: <witness> = impl_witness @tuple.type.as.Count.impl.%Count.impl_witness_table, @tuple.type.as.Count.impl(%arity, %T) [symbolic]
// CHECK:STDOUT:   %pattern_type.931: type = pattern_type %tuple.type.56f [symbolic]
// CHECK:STDOUT:   %self.param_patt.582: %pattern_type.931 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.ef4: %pattern_type.931 = wrapper_binding_pattern self, %self.param_patt.582 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.0a9: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%arity, %T) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.c8a: %tuple.type.as.Count.impl.N.type.0a9 = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.c21: <witness> = require_complete_type %tuple.type.56f [symbolic]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.402: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.402) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.203: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.ba3: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.203, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.605: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.605 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.605, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_7.240: %i64 = int_value 7 [concrete]
// CHECK:STDOUT:   %tuple.type.315: type = tuple_type (type, type) [concrete]
// CHECK:STDOUT:   %tuple.ae9: %tuple.type.315 = tuple_value (%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.0ea: type = tuple_type (%i64, bool) [concrete]
// CHECK:STDOUT:   %pattern_type.52a: type = pattern_type %tuple.type.0ea [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %pattern_type.cb1: type = pattern_type %empty_tuple.type [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.b7f: type = pack_type type, %int_2 [concrete]
// CHECK:STDOUT:   %.7aa: %pack_type.b7f = pack_value (%i64, bool) [concrete]
// CHECK:STDOUT:   %pattern_type.ce9: type = pattern_type %pack_type.b7f [concrete]
// CHECK:STDOUT:   %T.patt.4f6: %pattern_type.ce9 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.5ae: %pattern_type.ce9 = pack_expansion_pattern %T.patt.4f6, %arity.patt [symbolic]
// CHECK:STDOUT:   %.e37: type = pack_element %.7aa, %.4ee [symbolic]
// CHECK:STDOUT:   %pack_type.aa2: type = pack_type %.7aa, %int_2 [concrete]
// CHECK:STDOUT:   %.2bb: <witness> = impl_self_witness %tuple.type.0ea, @Count [symbolic_self]
// CHECK:STDOUT:   %Count.impl_witness.b25: <witness> = impl_witness @tuple.type.as.Count.impl.%Count.impl_witness_table, @tuple.type.as.Count.impl(%int_2, %.7aa) [concrete]
// CHECK:STDOUT:   %Count.facet.1aa: %Count.type = facet_value %tuple.type.0ea, (%Count.impl_witness.b25) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.8b1: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.1aa) [concrete]
// CHECK:STDOUT:   %.ef8: type = fn_type_with_self_type %Count.WithSelf.N.type.8b1, %Count.facet.1aa [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.c47: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%int_2, %.7aa) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.665: %tuple.type.as.Count.impl.N.type.c47 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %self.param_patt.697: %pattern_type.52a = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.807: %pattern_type.52a = wrapper_binding_pattern self, %self.param_patt.697 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.671: <specific function> = specific_function %tuple.type.as.Count.impl.N.665, @tuple.type.as.Count.impl.N(%int_2, %.7aa) [concrete]
// CHECK:STDOUT:   %pack_type.258: type = pack_type type, %int_0 [concrete]
// CHECK:STDOUT:   %.942: %pack_type.258 = pack_value () [concrete]
// CHECK:STDOUT:   %pattern_type.118: type = pattern_type %pack_type.258 [concrete]
// CHECK:STDOUT:   %T.patt.c25: %pattern_type.118 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.a9b: %pattern_type.118 = pack_expansion_pattern %T.patt.c25, %arity.patt [symbolic]
// CHECK:STDOUT:   %.985: type = pack_element %.942, %.4ee [symbolic]
// CHECK:STDOUT:   %pack_type.487: type = pack_type %.942, %int_0 [concrete]
// CHECK:STDOUT:   %.406: <witness> = impl_self_witness %empty_tuple.type, @Count [symbolic_self]
// CHECK:STDOUT:   %Count.impl_witness.34b: <witness> = impl_witness @tuple.type.as.Count.impl.%Count.impl_witness_table, @tuple.type.as.Count.impl(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %Count.facet.5fd: %Count.type = facet_value %empty_tuple.type, (%Count.impl_witness.34b) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.b29: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.5fd) [concrete]
// CHECK:STDOUT:   %.25f: type = fn_type_with_self_type %Count.WithSelf.N.type.b29, %Count.facet.5fd [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.e4b: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.f63: %tuple.type.as.Count.impl.N.type.e4b = struct_value () [concrete]
// CHECK:STDOUT:   %self.param_patt.154: %pattern_type.cb1 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.462: %pattern_type.cb1 = wrapper_binding_pattern self, %self.param_patt.154 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.d99: <specific function> = specific_function %tuple.type.as.Count.impl.N.f63, @tuple.type.as.Count.impl.N(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %complete_type.970: <witness> = complete_type_witness %tuple.type.0ea [concrete]
// CHECK:STDOUT:   %complete_type.782: <witness> = complete_type_witness %empty_tuple.type [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @tuple.type.as.Count.impl [concrete] {
// CHECK:STDOUT:     %arity.patt.loc8_14.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc8_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc8_24.1: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.649) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc8_24.2 (constants.%T.patt.5df)]
// CHECK:STDOUT:     %.loc8_14.1: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.649) = pack_expansion_pattern %T.patt.loc8_24.1, %arity.patt.loc8_14.1 [symbolic = %.loc8_14.2 (constants.%.208)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc8_43.1: @tuple.type.as.Count.impl.%tuple.type.loc8_43.1 (%tuple.type.f4f) = tuple_literal (constants.%T) [symbolic = %tuple (constants.%tuple.164)]
// CHECK:STDOUT:     %.loc8_43.2: type = converted %.loc8_43.1, constants.%tuple.type.56f [symbolic = %tuple.type.loc8_43.2 (constants.%tuple.type.56f)]
// CHECK:STDOUT:     %Count.ref: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:     %arity.loc8_14.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc8_14.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc8_26.1: type = splice_block %.loc8_26.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc8_26.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc8_24.2: @tuple.type.as.Count.impl.%pack_type.loc8_24 (%pack_type.c59) = symbolic_binding T, 1 [symbolic = %T.loc8_24.1 (constants.%T)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc8: <witness> = impl_self_witness @tuple.type.as.Count.impl.%.loc8_43.2, @Count [symbolic = @tuple.type.as.Count.impl.%.loc8_54 (constants.%.0f6)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic impl @tuple.type.as.Count.impl(%arity.loc8_14.2: Core.IntLiteral, %T.loc8_24.2: @tuple.type.as.Count.impl.%pack_type.loc8_24 (%pack_type.c59)) {
// CHECK:STDOUT:   %arity.patt.loc8_14.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc8_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc8_14.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc8_14.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc8_24: type = pack_type type, %arity.loc8_14.1 [symbolic = %pack_type.loc8_24 (constants.%pack_type.c59)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %pack_type.loc8_24 [symbolic = %pattern_type (constants.%pattern_type.649)]
// CHECK:STDOUT:   %T.patt.loc8_24.2: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.649) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc8_24.2 (constants.%T.patt.5df)]
// CHECK:STDOUT:   %T.loc8_24.1: @tuple.type.as.Count.impl.%pack_type.loc8_24 (%pack_type.c59) = symbolic_binding T, 1 [symbolic = %T.loc8_24.1 (constants.%T)]
// CHECK:STDOUT:   %.loc8_14.2: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.649) = pack_expansion_pattern %T.patt.loc8_24.2, %arity.patt.loc8_14.2 [symbolic = %.loc8_14.2 (constants.%.208)]
// CHECK:STDOUT:   %.loc8_37.1: Core.IntLiteral = pack_index [symbolic = %.loc8_37.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc8_37.2: type = pack_element %T.loc8_24.1, %.loc8_37.1 [symbolic = %.loc8_37.2 (constants.%.501)]
// CHECK:STDOUT:   %tuple.type.loc8_43.1: type = tuple_type (%pack_type.loc8_24) [symbolic = %tuple.type.loc8_43.1 (constants.%tuple.type.f4f)]
// CHECK:STDOUT:   %tuple: @tuple.type.as.Count.impl.%tuple.type.loc8_43.1 (%tuple.type.f4f) = tuple_value (%T.loc8_24.1) [symbolic = %tuple (constants.%tuple.164)]
// CHECK:STDOUT:   %pack_type.loc8_43: type = pack_type %T.loc8_24.1, %arity.loc8_14.1 [symbolic = %pack_type.loc8_43 (constants.%pack_type.0ba)]
// CHECK:STDOUT:   %tuple.type.loc8_43.2: type = tuple_type (%pack_type.loc8_43) [symbolic = %tuple.type.loc8_43.2 (constants.%tuple.type.56f)]
// CHECK:STDOUT:   %.loc8_54: <witness> = impl_self_witness %tuple.type.loc8_43.2, @Count [symbolic = %.loc8_54 (constants.%.0f6)]
// CHECK:STDOUT:   %Count.impl_witness.loc8_54.2: <witness> = impl_witness %Count.impl_witness_table, @tuple.type.as.Count.impl(%arity.loc8_14.1, %T.loc8_24.1) [symbolic = %Count.impl_witness.loc8_54.2 (constants.%Count.impl_witness.292)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%arity.loc8_14.1, %T.loc8_24.1) [symbolic = %tuple.type.as.Count.impl.N.type (constants.%tuple.type.as.Count.impl.N.type.0a9)]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N: @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.N.type (%tuple.type.as.Count.impl.N.type.0a9) = struct_value () [symbolic = %tuple.type.as.Count.impl.N (constants.%tuple.type.as.Count.impl.N.c8a)]
// CHECK:STDOUT:
// CHECK:STDOUT:   impl: %.loc8_43.2 as %Count.ref {
// CHECK:STDOUT:     %tuple.type.as.Count.impl.N.decl: @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.N.type (%tuple.type.as.Count.impl.N.type.0a9) = fn_decl @tuple.type.as.Count.impl.N [symbolic = @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.N (constants.%tuple.type.as.Count.impl.N.c8a)] {
// CHECK:STDOUT:       %self.param_patt.loc9_15.1: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.931) = value_param_pattern [symbolic = %self.param_patt.loc9_15.2 (constants.%self.param_patt.582)]
// CHECK:STDOUT:       %self.patt.loc9_15.1: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.931) = wrapper_binding_pattern self, %self.param_patt.loc9_15.1 [symbolic = %self.patt.loc9_15.2 (constants.%self.patt.ef4)]
// CHECK:STDOUT:       %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:       %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %.loc9_24: Core.Form = init_form %i64 [concrete = constants.%.baa]
// CHECK:STDOUT:       %self.param: @tuple.type.as.Count.impl.N.%tuple.type (%tuple.type.56f) = value_param call_param0
// CHECK:STDOUT:       %.loc9_15.1: type = splice_block %Self.ref [symbolic = %tuple.type (constants.%tuple.type.56f)] {
// CHECK:STDOUT:         %.loc9_15.2: type = specific_constant @tuple.type.as.Count.impl.%.loc8_43.2, @tuple.type.as.Count.impl(constants.%arity, constants.%T) [symbolic = %tuple.type (constants.%tuple.type.56f)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc9_15.2 [symbolic = %tuple.type (constants.%tuple.type.56f)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @tuple.type.as.Count.impl.N.%tuple.type (%tuple.type.56f) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:       %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Count.impl_witness_table = impl_witness_table (%tuple.type.as.Count.impl.N.decl), @tuple.type.as.Count.impl [concrete]
// CHECK:STDOUT:     %Count.impl_witness.loc8_54.1: <witness> = impl_witness %Count.impl_witness_table, @tuple.type.as.Count.impl(constants.%arity, constants.%T) [symbolic = %Count.impl_witness.loc8_54.2 (constants.%Count.impl_witness.292)]
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .N = %tuple.type.as.Count.impl.N.decl
// CHECK:STDOUT:     extend %Count.ref
// CHECK:STDOUT:     witness = %Count.impl_witness.loc8_54.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @tuple.type.as.Count.impl.N(@tuple.type.as.Count.impl.%arity.loc8_14.2: Core.IntLiteral, @tuple.type.as.Count.impl.%T.loc8_24.2: @tuple.type.as.Count.impl.%pack_type.loc8_24 (%pack_type.c59)) {
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc9_15.1: type = pack_type type, %arity [symbolic = %pack_type.loc9_15.1 (constants.%pack_type.c59)]
// CHECK:STDOUT:   %T: @tuple.type.as.Count.impl.N.%pack_type.loc9_15.1 (%pack_type.c59) = symbolic_binding T, 1 [symbolic = %T (constants.%T)]
// CHECK:STDOUT:   %pack_type.loc9_15.2: type = pack_type %T, %arity [symbolic = %pack_type.loc9_15.2 (constants.%pack_type.0ba)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%pack_type.loc9_15.2) [symbolic = %tuple.type (constants.%tuple.type.56f)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %tuple.type [symbolic = %pattern_type (constants.%pattern_type.931)]
// CHECK:STDOUT:   %self.param_patt.loc9_15.2: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.931) = value_param_pattern [symbolic = %self.param_patt.loc9_15.2 (constants.%self.param_patt.582)]
// CHECK:STDOUT:   %self.patt.loc9_15.2: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.931) = wrapper_binding_pattern self, %self.param_patt.loc9_15.2 [symbolic = %self.patt.loc9_15.2 (constants.%self.patt.ef4)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type [symbolic = %require_complete (constants.%require_complete.c21)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @tuple.type.as.Count.impl.N.%tuple.type (%tuple.type.56f)) -> out %return.param: %i64 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:     %impl.elem0: %.ba3 = impl_witness_access constants.%ImplicitAs.impl_witness.402, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.605]
// CHECK:STDOUT:     %bound_method.loc9_38.1: <bound method> = bound_method %int_7, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc9_38.2: <bound method> = bound_method %int_7, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i64 = call %bound_method.loc9_38.2(%int_7) [concrete = constants.%int_7.240]
// CHECK:STDOUT:     %.loc9_38: init %i64 = converted %int_7, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_7.240]
// CHECK:STDOUT:     return %.loc9_38
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%t.param: %tuple.type.0ea, %e.param: %empty_tuple.type) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %t.ref: %tuple.type.0ea = name_ref t, %t
// CHECK:STDOUT:   %Count.ref.loc15: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc15: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.5ad]
// CHECK:STDOUT:   %impl.elem0.loc15: %.ef8 = impl_witness_access constants.%Count.impl_witness.b25, element0 [concrete = constants.%tuple.type.as.Count.impl.N.665]
// CHECK:STDOUT:   %bound_method.loc15_4: <bound method> = bound_method %t.ref, %impl.elem0.loc15
// CHECK:STDOUT:   %int_2.loc15_15.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc15_15.1: %pack_type.b7f = pack_value (constants.%i64, bool) [concrete = constants.%.7aa]
// CHECK:STDOUT:   %int_2.loc15_15.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc15_15.2: %pack_type.b7f = pack_value (constants.%i64, bool) [concrete = constants.%.7aa]
// CHECK:STDOUT:   %specific_fn.loc15: <specific function> = specific_function %impl.elem0.loc15, @tuple.type.as.Count.impl.N(constants.%int_2, constants.%.7aa) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.671]
// CHECK:STDOUT:   %bound_method.loc15_15: <bound method> = bound_method %t.ref, %specific_fn.loc15
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc15: init %i64 = call %bound_method.loc15_15(%t.ref)
// CHECK:STDOUT:   %e.ref: %empty_tuple.type = name_ref e, %e
// CHECK:STDOUT:   %Count.ref.loc16: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc16: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.5ad]
// CHECK:STDOUT:   %impl.elem0.loc16: %.25f = impl_witness_access constants.%Count.impl_witness.34b, element0 [concrete = constants.%tuple.type.as.Count.impl.N.f63]
// CHECK:STDOUT:   %bound_method.loc16_11: <bound method> = bound_method %e.ref, %impl.elem0.loc16
// CHECK:STDOUT:   %int_0.loc16_22.1: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc16_22.1: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %int_0.loc16_22.2: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc16_22.2: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %specific_fn.loc16: <specific function> = specific_function %impl.elem0.loc16, @tuple.type.as.Count.impl.N(constants.%int_0, constants.%.942) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.d99]
// CHECK:STDOUT:   %bound_method.loc16_22: <bound method> = bound_method %e.ref, %specific_fn.loc16
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc16: init %i64 = call %bound_method.loc16_22(%e.ref)
// CHECK:STDOUT:   return %tuple.type.as.Count.impl.N.call.loc16
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl(constants.%arity, constants.%T) {
// CHECK:STDOUT:   %arity.patt.loc8_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc8_14.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc8_24 => constants.%pack_type.c59
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.649
// CHECK:STDOUT:   %T.patt.loc8_24.2 => constants.%T.patt.5df
// CHECK:STDOUT:   %T.loc8_24.1 => constants.%T
// CHECK:STDOUT:   %.loc8_14.2 => constants.%.208
// CHECK:STDOUT:   %.loc8_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc8_37.2 => constants.%.501
// CHECK:STDOUT:   %tuple.type.loc8_43.1 => constants.%tuple.type.f4f
// CHECK:STDOUT:   %tuple => constants.%tuple.164
// CHECK:STDOUT:   %pack_type.loc8_43 => constants.%pack_type.0ba
// CHECK:STDOUT:   %tuple.type.loc8_43.2 => constants.%tuple.type.56f
// CHECK:STDOUT:   %.loc8_54 => constants.%.0f6
// CHECK:STDOUT:   %Count.impl_witness.loc8_54.2 => constants.%Count.impl_witness.292
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type => constants.%tuple.type.as.Count.impl.N.type.0a9
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N => constants.%tuple.type.as.Count.impl.N.c8a
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl.N(constants.%arity, constants.%T) {
// CHECK:STDOUT:   %arity => constants.%arity
// CHECK:STDOUT:   %pack_type.loc9_15.1 => constants.%pack_type.c59
// CHECK:STDOUT:   %T => constants.%T
// CHECK:STDOUT:   %pack_type.loc9_15.2 => constants.%pack_type.0ba
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.56f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.931
// CHECK:STDOUT:   %self.param_patt.loc9_15.2 => constants.%self.param_patt.582
// CHECK:STDOUT:   %self.patt.loc9_15.2 => constants.%self.patt.ef4
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl(constants.%int_2, constants.%.7aa) {
// CHECK:STDOUT:   %arity.patt.loc8_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc8_14.1 => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc8_24 => constants.%pack_type.b7f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.ce9
// CHECK:STDOUT:   %T.patt.loc8_24.2 => constants.%T.patt.4f6
// CHECK:STDOUT:   %T.loc8_24.1 => constants.%.7aa
// CHECK:STDOUT:   %.loc8_14.2 => constants.%.5ae
// CHECK:STDOUT:   %.loc8_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc8_37.2 => constants.%.e37
// CHECK:STDOUT:   %tuple.type.loc8_43.1 => constants.%tuple.type.315
// CHECK:STDOUT:   %tuple => constants.%tuple.ae9
// CHECK:STDOUT:   %pack_type.loc8_43 => constants.%pack_type.aa2
// CHECK:STDOUT:   %tuple.type.loc8_43.2 => constants.%tuple.type.0ea
// CHECK:STDOUT:   %.loc8_54 => constants.%.2bb
// CHECK:STDOUT:   %Count.impl_witness.loc8_54.2 => constants.%Count.impl_witness.b25
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type => constants.%tuple.type.as.Count.impl.N.type.c47
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N => constants.%tuple.type.as.Count.impl.N.665
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl.N(constants.%int_2, constants.%.7aa) {
// CHECK:STDOUT:   %arity => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc9_15.1 => constants.%pack_type.b7f
// CHECK:STDOUT:   %T => constants.%.7aa
// CHECK:STDOUT:   %pack_type.loc9_15.2 => constants.%pack_type.aa2
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.0ea
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.52a
// CHECK:STDOUT:   %self.param_patt.loc9_15.2 => constants.%self.param_patt.697
// CHECK:STDOUT:   %self.patt.loc9_15.2 => constants.%self.patt.807
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.970
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl(constants.%int_0, constants.%.942) {
// CHECK:STDOUT:   %arity.patt.loc8_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc8_14.1 => constants.%int_0
// CHECK:STDOUT:   %pack_type.loc8_24 => constants.%pack_type.258
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.118
// CHECK:STDOUT:   %T.patt.loc8_24.2 => constants.%T.patt.c25
// CHECK:STDOUT:   %T.loc8_24.1 => constants.%.942
// CHECK:STDOUT:   %.loc8_14.2 => constants.%.a9b
// CHECK:STDOUT:   %.loc8_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc8_37.2 => constants.%.985
// CHECK:STDOUT:   %tuple.type.loc8_43.1 => constants.%empty_tuple.type
// CHECK:STDOUT:   %tuple => constants.%empty_tuple
// CHECK:STDOUT:   %pack_type.loc8_43 => constants.%pack_type.487
// CHECK:STDOUT:   %tuple.type.loc8_43.2 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc8_54 => constants.%.406
// CHECK:STDOUT:   %Count.impl_witness.loc8_54.2 => constants.%Count.impl_witness.34b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type => constants.%tuple.type.as.Count.impl.N.type.e4b
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N => constants.%tuple.type.as.Count.impl.N.f63
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl.N(constants.%int_0, constants.%.942) {
// CHECK:STDOUT:   %arity => constants.%int_0
// CHECK:STDOUT:   %pack_type.loc9_15.1 => constants.%pack_type.258
// CHECK:STDOUT:   %T => constants.%.942
// CHECK:STDOUT:   %pack_type.loc9_15.2 => constants.%pack_type.487
// CHECK:STDOUT:   %tuple.type => constants.%empty_tuple.type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.cb1
// CHECK:STDOUT:   %self.param_patt.loc9_15.2 => constants.%self.param_patt.154
// CHECK:STDOUT:   %self.patt.loc9_15.2 => constants.%self.patt.462
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.782
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- requirement.carbon = $requirement
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %.baa: Core.Form = init_form %i64 [concrete]
// CHECK:STDOUT:   %return.param_patt.e00: %pattern_type.c0e = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.e8c: %pattern_type.c0e = return_slot_pattern %return.param_patt.e00, %i64 [concrete]
// CHECK:STDOUT:   %Add.type: type = fn_type @Add [concrete]
// CHECK:STDOUT:   %Add: %Add.type = struct_value () [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %Code.type: type = facet_type <@Code> [concrete]
// CHECK:STDOUT:   %Code.assoc_type: type = assoc_entity_type @Code [concrete]
// CHECK:STDOUT:   %assoc0.ce1: %Code.assoc_type = assoc_entity element0, @Code.WithSelf.%Code.WithSelf.Get.decl [concrete]
// CHECK:STDOUT:   %Code.impl_witness.01a: <witness> = impl_witness @i64.as.Code.impl.%Code.impl_witness_table [concrete]
// CHECK:STDOUT:   %Code.facet.900: %Code.type = facet_value %i64, (%Code.impl_witness.01a) [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.30c: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i64, (%Copy.impl_witness.30c) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.742: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.b04: type = fn_type_with_self_type %Copy.WithSelf.Op.type.742, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.991: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.51b: %Int.as.Copy.impl.Op.type.991 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.51b, @Int.as.Copy.impl.Op(%int_64) [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.32a: type = pack_type %Code.type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.a88: type = pattern_type %pack_type.32a [symbolic]
// CHECK:STDOUT:   %T.patt.17c: %pattern_type.a88 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.b1a: %pack_type.32a = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.58e: %pattern_type.a88 = pack_expansion_pattern %T.patt.17c, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.cf0: %Code.type = pack_element %T.b1a, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.be2: type = tuple_type (%pack_type.32a) [symbolic]
// CHECK:STDOUT:   %tuple.98e: %tuple.type.be2 = tuple_value (%T.b1a) [symbolic]
// CHECK:STDOUT:   %pack_type.52f: type = pack_type %T.b1a, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.ecc: type = tuple_type (%pack_type.52f) [symbolic]
// CHECK:STDOUT:   %.834: <witness> = impl_self_witness %tuple.type.ecc, @Code [symbolic]
// CHECK:STDOUT:   %Code.impl_witness.f85: <witness> = impl_witness @tuple.type.as.Code.impl.%Code.impl_witness_table, @tuple.type.as.Code.impl(%arity, %T.b1a) [symbolic]
// CHECK:STDOUT:   %pattern_type.fc6: type = pattern_type %tuple.type.ecc [symbolic]
// CHECK:STDOUT:   %self.param_patt.95a: %pattern_type.fc6 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.3c2: %pattern_type.fc6 = wrapper_binding_pattern self, %self.param_patt.95a [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type.e02: type = fn_type @tuple.type.as.Code.impl.Get, @tuple.type.as.Code.impl(%arity, %T.b1a) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.a78: %tuple.type.as.Code.impl.Get.type.e02 = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.03b: <witness> = require_complete_type %tuple.type.ecc [symbolic]
// CHECK:STDOUT:   %as_type.340: type = facet_access_type %.cf0 [symbolic]
// CHECK:STDOUT:   %require_complete.939: <witness> = require_complete_type %pack_type.52f [symbolic]
// CHECK:STDOUT:   %pattern_type.167: type = pattern_type %pack_type.52f [symbolic]
// CHECK:STDOUT:   %x.patt.94b: %pattern_type.167 = value_binding_pattern x [symbolic]
// CHECK:STDOUT:   %.27e: %pattern_type.167 = pack_expansion_pattern %x.patt.94b, invalid [symbolic]
// CHECK:STDOUT:   %.0e7: %pattern_type.fc6 = tuple_pattern (%.27e) [symbolic]
// CHECK:STDOUT:   %total.patt: %pattern_type.c0e = ref_binding_pattern total [concrete]
// CHECK:STDOUT:   %total.var_patt: %pattern_type.c0e = var_pattern %total.patt [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.402: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.402) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.203: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.ba3: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.203, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.605: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.605 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.605, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %require_complete.2ab: <witness> = require_complete_type %as_type.340 [symbolic]
// CHECK:STDOUT:   %Code.WithSelf.Get.type.51d: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%.cf0) [symbolic]
// CHECK:STDOUT:   %Code.lookup_impl_witness.83f: <witness> = lookup_impl_witness %.cf0, @Code [symbolic]
// CHECK:STDOUT:   %.612: type = fn_type_with_self_type %Code.WithSelf.Get.type.51d, %.cf0 [symbolic]
// CHECK:STDOUT:   %impl.elem0.214: %.612 = impl_witness_access %Code.lookup_impl_witness.83f, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.a7e: <specific function> = specific_impl_function %impl.elem0.214, @Code.WithSelf.Get(%.cf0) [symbolic]
// CHECK:STDOUT:   %tuple.type.fc1: type = tuple_type (%i64, %i64) [concrete]
// CHECK:STDOUT:   %tuple.type.828: type = tuple_type (%i64, %tuple.type.fc1) [concrete]
// CHECK:STDOUT:   %pattern_type.a58: type = pattern_type %tuple.type.828 [concrete]
// CHECK:STDOUT:   %ptr.c2c: type = ptr_type %tuple.type.fc1 [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.b7f: type = pack_type type, %int_2 [concrete]
// CHECK:STDOUT:   %.0e4: %pack_type.b7f = pack_value (%i64, %tuple.type.fc1) [concrete]
// CHECK:STDOUT:   %pack_type.ef8: type = pack_type %Code.type, %int_2 [concrete]
// CHECK:STDOUT:   %.2b2: %pack_type.ef8 = pack_value (%Code.facet.900, %Code.facet.900) [concrete]
// CHECK:STDOUT:   %pattern_type.607: type = pattern_type %pack_type.ef8 [concrete]
// CHECK:STDOUT:   %T.patt.b8d: %pattern_type.607 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.63c: %pattern_type.607 = pack_expansion_pattern %T.patt.b8d, %arity.patt [symbolic]
// CHECK:STDOUT:   %.1db: %Code.type = pack_element %.2b2, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.76e: type = tuple_type (%Code.type, %Code.type) [concrete]
// CHECK:STDOUT:   %tuple.8f4: %tuple.type.76e = tuple_value (%Code.facet.900, %Code.facet.900) [concrete]
// CHECK:STDOUT:   %pack_type.146: type = pack_type %.2b2, %int_2 [concrete]
// CHECK:STDOUT:   %.6ba: <witness> = impl_self_witness %tuple.type.fc1, @Code [symbolic_self]
// CHECK:STDOUT:   %Code.impl_witness.4fd: <witness> = impl_witness @tuple.type.as.Code.impl.%Code.impl_witness_table, @tuple.type.as.Code.impl(%int_2, %.2b2) [concrete]
// CHECK:STDOUT:   %Code.facet.375: %Code.type = facet_value %tuple.type.fc1, (%Code.impl_witness.4fd) [concrete]
// CHECK:STDOUT:   %.722: %pack_type.ef8 = pack_value (%Code.facet.900, %Code.facet.375) [concrete]
// CHECK:STDOUT:   %.a62: %Code.type = pack_element %.722, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.8cf: %tuple.type.76e = tuple_value (%Code.facet.900, %Code.facet.375) [concrete]
// CHECK:STDOUT:   %pack_type.81b: type = pack_type %.722, %int_2 [concrete]
// CHECK:STDOUT:   %.fb6: <witness> = impl_self_witness %tuple.type.828, @Code [symbolic_self]
// CHECK:STDOUT:   %Code.impl_witness.115: <witness> = impl_witness @tuple.type.as.Code.impl.%Code.impl_witness_table, @tuple.type.as.Code.impl(%int_2, %.722) [concrete]
// CHECK:STDOUT:   %Code.facet.aa4: %Code.type = facet_value %tuple.type.828, (%Code.impl_witness.115) [concrete]
// CHECK:STDOUT:   %Code.WithSelf.Get.type.53e: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%Code.facet.aa4) [concrete]
// CHECK:STDOUT:   %.dde: type = fn_type_with_self_type %Code.WithSelf.Get.type.53e, %Code.facet.aa4 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type.f7d: type = fn_type @tuple.type.as.Code.impl.Get, @tuple.type.as.Code.impl(%int_2, %.722) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.178: %tuple.type.as.Code.impl.Get.type.f7d = struct_value () [concrete]
// CHECK:STDOUT:   %self.param_patt.318: %pattern_type.a58 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.80f: %pattern_type.a58 = wrapper_binding_pattern self, %self.param_patt.318 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.specific_fn.0c8: <specific function> = specific_function %tuple.type.as.Code.impl.Get.178, @tuple.type.as.Code.impl.Get(%int_2, %.722) [concrete]
// CHECK:STDOUT:   %complete_type.dcb: <witness> = complete_type_witness %tuple.type.828 [concrete]
// CHECK:STDOUT:   %as_type.3d4: type = facet_access_type %.a62 [symbolic]
// CHECK:STDOUT:   %.e55: %pack_type.b7f = pack_value (%i64.builtin, %ptr.c2c) [concrete]
// CHECK:STDOUT:   %complete_type.b64: <witness> = complete_type_witness %pack_type.81b [concrete]
// CHECK:STDOUT:   %pattern_type.e130: type = pattern_type %pack_type.81b [concrete]
// CHECK:STDOUT:   %x.patt.f4a: %pattern_type.e130 = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %.8ac: %pattern_type.e130 = pack_expansion_pattern %x.patt.f4a, invalid [concrete]
// CHECK:STDOUT:   %.4b6: %pattern_type.a58 = tuple_pattern (%.8ac) [concrete]
// CHECK:STDOUT:   %require_complete.346: <witness> = require_complete_type %as_type.3d4 [symbolic]
// CHECK:STDOUT:   %Code.WithSelf.Get.type.476: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%.a62) [symbolic]
// CHECK:STDOUT:   %.c84: type = fn_type_with_self_type %Code.WithSelf.Get.type.476, %.a62 [symbolic]
// CHECK:STDOUT:   %Code.lookup_impl_witness.1cd: <witness> = lookup_impl_witness %.a62, @Code [symbolic]
// CHECK:STDOUT:   %impl.elem0.c26: %.c84 = impl_witness_access %Code.lookup_impl_witness.1cd, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.6a5: <specific function> = specific_impl_function %impl.elem0.c26, @Code.WithSelf.Get(%.a62) [symbolic]
// CHECK:STDOUT:   %complete_type.062: <witness> = complete_type_witness %tuple.type.fc1 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type.cb7: type = fn_type @tuple.type.as.Code.impl.Get, @tuple.type.as.Code.impl(%int_2, %.2b2) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.c80: %tuple.type.as.Code.impl.Get.type.cb7 = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.652: type = pattern_type %tuple.type.fc1 [concrete]
// CHECK:STDOUT:   %self.param_patt.32b: %pattern_type.652 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.67d: %pattern_type.652 = wrapper_binding_pattern self, %self.param_patt.32b [concrete]
// CHECK:STDOUT:   %as_type.624: type = facet_access_type %.1db [symbolic]
// CHECK:STDOUT:   %complete_type.32c: <witness> = complete_type_witness %pack_type.146 [concrete]
// CHECK:STDOUT:   %pattern_type.c02: type = pattern_type %pack_type.146 [concrete]
// CHECK:STDOUT:   %x.patt.691: %pattern_type.c02 = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %.cb0: %pattern_type.c02 = pack_expansion_pattern %x.patt.691, invalid [concrete]
// CHECK:STDOUT:   %.99e: %pattern_type.652 = tuple_pattern (%.cb0) [concrete]
// CHECK:STDOUT:   %require_complete.352: <witness> = require_complete_type %as_type.624 [symbolic]
// CHECK:STDOUT:   %Code.WithSelf.Get.type.e33: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%.1db) [symbolic]
// CHECK:STDOUT:   %.963: type = fn_type_with_self_type %Code.WithSelf.Get.type.e33, %.1db [symbolic]
// CHECK:STDOUT:   %Code.lookup_impl_witness.792: <witness> = lookup_impl_witness %.1db, @Code [symbolic]
// CHECK:STDOUT:   %impl.elem0.870: %.963 = impl_witness_access %Code.lookup_impl_witness.792, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.478: <specific function> = specific_impl_function %impl.elem0.870, @Code.WithSelf.Get(%.1db) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @tuple.type.as.Code.impl [concrete] {
// CHECK:STDOUT:     %arity.patt.loc14_14.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc14_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc14_24.1: @tuple.type.as.Code.impl.%pattern_type (%pattern_type.a88) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc14_24.2 (constants.%T.patt.17c)]
// CHECK:STDOUT:     %.loc14_14.1: @tuple.type.as.Code.impl.%pattern_type (%pattern_type.a88) = pack_expansion_pattern %T.patt.loc14_24.1, %arity.patt.loc14_14.1 [symbolic = %.loc14_14.2 (constants.%.58e)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc14_43.1: @tuple.type.as.Code.impl.%tuple.type.loc14_43.1 (%tuple.type.be2) = tuple_literal (constants.%T.b1a) [symbolic = %tuple (constants.%tuple.98e)]
// CHECK:STDOUT:     %.loc14_43.2: type = converted %.loc14_43.1, constants.%tuple.type.ecc [symbolic = %tuple.type.loc14_43.2 (constants.%tuple.type.ecc)]
// CHECK:STDOUT:     %Code.ref.loc14_48: type = name_ref Code, file.%Code.decl [concrete = constants.%Code.type]
// CHECK:STDOUT:     %arity.loc14_14.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc14_14.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc14_26: type = splice_block %Code.ref.loc14_26 [concrete = constants.%Code.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Code.ref.loc14_26: type = name_ref Code, file.%Code.decl [concrete = constants.%Code.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc14_24.2: @tuple.type.as.Code.impl.%pack_type.loc14_24 (%pack_type.32a) = symbolic_binding T, 1 [symbolic = %T.loc14_24.1 (constants.%T.b1a)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc14: <witness> = impl_self_witness @tuple.type.as.Code.impl.%.loc14_43.2, @Code [symbolic = @tuple.type.as.Code.impl.%.loc14_53 (constants.%.834)]
// CHECK:STDOUT:   %.loc16: %pack_type.b7f = pack_value (constants.%i64.builtin, constants.%ptr.c2c) [concrete = constants.%.e55]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic impl @tuple.type.as.Code.impl(%arity.loc14_14.2: Core.IntLiteral, %T.loc14_24.2: @tuple.type.as.Code.impl.%pack_type.loc14_24 (%pack_type.32a)) {
// CHECK:STDOUT:   %arity.patt.loc14_14.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc14_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc14_14.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc14_14.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc14_24: type = pack_type constants.%Code.type, %arity.loc14_14.1 [symbolic = %pack_type.loc14_24 (constants.%pack_type.32a)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %pack_type.loc14_24 [symbolic = %pattern_type (constants.%pattern_type.a88)]
// CHECK:STDOUT:   %T.patt.loc14_24.2: @tuple.type.as.Code.impl.%pattern_type (%pattern_type.a88) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc14_24.2 (constants.%T.patt.17c)]
// CHECK:STDOUT:   %T.loc14_24.1: @tuple.type.as.Code.impl.%pack_type.loc14_24 (%pack_type.32a) = symbolic_binding T, 1 [symbolic = %T.loc14_24.1 (constants.%T.b1a)]
// CHECK:STDOUT:   %.loc14_14.2: @tuple.type.as.Code.impl.%pattern_type (%pattern_type.a88) = pack_expansion_pattern %T.patt.loc14_24.2, %arity.patt.loc14_14.2 [symbolic = %.loc14_14.2 (constants.%.58e)]
// CHECK:STDOUT:   %.loc14_37.1: Core.IntLiteral = pack_index [symbolic = %.loc14_37.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc14_37.2: %Code.type = pack_element %T.loc14_24.1, %.loc14_37.1 [symbolic = %.loc14_37.2 (constants.%.cf0)]
// CHECK:STDOUT:   %tuple.type.loc14_43.1: type = tuple_type (%pack_type.loc14_24) [symbolic = %tuple.type.loc14_43.1 (constants.%tuple.type.be2)]
// CHECK:STDOUT:   %tuple: @tuple.type.as.Code.impl.%tuple.type.loc14_43.1 (%tuple.type.be2) = tuple_value (%T.loc14_24.1) [symbolic = %tuple (constants.%tuple.98e)]
// CHECK:STDOUT:   %pack_type.loc14_43: type = pack_type %T.loc14_24.1, %arity.loc14_14.1 [symbolic = %pack_type.loc14_43 (constants.%pack_type.52f)]
// CHECK:STDOUT:   %tuple.type.loc14_43.2: type = tuple_type (%pack_type.loc14_43) [symbolic = %tuple.type.loc14_43.2 (constants.%tuple.type.ecc)]
// CHECK:STDOUT:   %.loc14_53: <witness> = impl_self_witness %tuple.type.loc14_43.2, @Code [symbolic = %.loc14_53 (constants.%.834)]
// CHECK:STDOUT:   %Code.impl_witness.loc14_53.2: <witness> = impl_witness %Code.impl_witness_table, @tuple.type.as.Code.impl(%arity.loc14_14.1, %T.loc14_24.1) [symbolic = %Code.impl_witness.loc14_53.2 (constants.%Code.impl_witness.f85)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type: type = fn_type @tuple.type.as.Code.impl.Get, @tuple.type.as.Code.impl(%arity.loc14_14.1, %T.loc14_24.1) [symbolic = %tuple.type.as.Code.impl.Get.type (constants.%tuple.type.as.Code.impl.Get.type.e02)]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get: @tuple.type.as.Code.impl.%tuple.type.as.Code.impl.Get.type (%tuple.type.as.Code.impl.Get.type.e02) = struct_value () [symbolic = %tuple.type.as.Code.impl.Get (constants.%tuple.type.as.Code.impl.Get.a78)]
// CHECK:STDOUT:
// CHECK:STDOUT:   impl: %.loc14_43.2 as %Code.ref.loc14_48 {
// CHECK:STDOUT:     %tuple.type.as.Code.impl.Get.decl: @tuple.type.as.Code.impl.%tuple.type.as.Code.impl.Get.type (%tuple.type.as.Code.impl.Get.type.e02) = fn_decl @tuple.type.as.Code.impl.Get [symbolic = @tuple.type.as.Code.impl.%tuple.type.as.Code.impl.Get (constants.%tuple.type.as.Code.impl.Get.a78)] {
// CHECK:STDOUT:       %self.param_patt.loc15_10.1: @tuple.type.as.Code.impl.Get.%pattern_type.loc15 (%pattern_type.fc6) = value_param_pattern [symbolic = %self.param_patt.loc15_10.2 (constants.%self.param_patt.95a)]
// CHECK:STDOUT:       %self.patt.loc15_10.1: @tuple.type.as.Code.impl.Get.%pattern_type.loc15 (%pattern_type.fc6) = wrapper_binding_pattern self, %self.param_patt.loc15_10.1 [symbolic = %self.patt.loc15_10.2 (constants.%self.patt.3c2)]
// CHECK:STDOUT:       %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:       %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64.loc15 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %i64.loc15: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %.loc15_19: Core.Form = init_form %i64.loc15 [concrete = constants.%.baa]
// CHECK:STDOUT:       %self.param: @tuple.type.as.Code.impl.Get.%tuple.type (%tuple.type.ecc) = value_param call_param0
// CHECK:STDOUT:       %.loc15_10.1: type = splice_block %Self.ref [symbolic = %tuple.type (constants.%tuple.type.ecc)] {
// CHECK:STDOUT:         %.loc15_10.2: type = specific_constant @tuple.type.as.Code.impl.%.loc14_43.2, @tuple.type.as.Code.impl(constants.%arity, constants.%T.b1a) [symbolic = %tuple.type (constants.%tuple.type.ecc)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc15_10.2 [symbolic = %tuple.type (constants.%tuple.type.ecc)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @tuple.type.as.Code.impl.Get.%tuple.type (%tuple.type.ecc) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:       %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Code.impl_witness_table = impl_witness_table (%tuple.type.as.Code.impl.Get.decl), @tuple.type.as.Code.impl [concrete]
// CHECK:STDOUT:     %Code.impl_witness.loc14_53.1: <witness> = impl_witness %Code.impl_witness_table, @tuple.type.as.Code.impl(constants.%arity, constants.%T.b1a) [symbolic = %Code.impl_witness.loc14_53.2 (constants.%Code.impl_witness.f85)]
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Get = %tuple.type.as.Code.impl.Get.decl
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .Add = <poisoned>
// CHECK:STDOUT:     extend %Code.ref.loc14_48
// CHECK:STDOUT:     witness = %Code.impl_witness.loc14_53.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @tuple.type.as.Code.impl.Get(@tuple.type.as.Code.impl.%arity.loc14_14.2: Core.IntLiteral, @tuple.type.as.Code.impl.%T.loc14_24.2: @tuple.type.as.Code.impl.%pack_type.loc14_24 (%pack_type.32a)) {
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc15_10.1: type = pack_type constants.%Code.type, %arity [symbolic = %pack_type.loc15_10.1 (constants.%pack_type.32a)]
// CHECK:STDOUT:   %T: @tuple.type.as.Code.impl.Get.%pack_type.loc15_10.1 (%pack_type.32a) = symbolic_binding T, 1 [symbolic = %T (constants.%T.b1a)]
// CHECK:STDOUT:   %pack_type.loc15_10.2: type = pack_type %T, %arity [symbolic = %pack_type.loc15_10.2 (constants.%pack_type.52f)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%pack_type.loc15_10.2) [symbolic = %tuple.type (constants.%tuple.type.ecc)]
// CHECK:STDOUT:   %pattern_type.loc15: type = pattern_type %tuple.type [symbolic = %pattern_type.loc15 (constants.%pattern_type.fc6)]
// CHECK:STDOUT:   %self.param_patt.loc15_10.2: @tuple.type.as.Code.impl.Get.%pattern_type.loc15 (%pattern_type.fc6) = value_param_pattern [symbolic = %self.param_patt.loc15_10.2 (constants.%self.param_patt.95a)]
// CHECK:STDOUT:   %self.patt.loc15_10.2: @tuple.type.as.Code.impl.Get.%pattern_type.loc15 (%pattern_type.fc6) = wrapper_binding_pattern self, %self.param_patt.loc15_10.2 [symbolic = %self.patt.loc15_10.2 (constants.%self.patt.3c2)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc15: <witness> = require_complete_type %tuple.type [symbolic = %require_complete.loc15 (constants.%require_complete.03b)]
// CHECK:STDOUT:   %.loc16_22.6: Core.IntLiteral = pack_index [symbolic = %.loc16_22.6 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc16_22.7: %Code.type = pack_element %T, %.loc16_22.6 [symbolic = %.loc16_22.7 (constants.%.cf0)]
// CHECK:STDOUT:   %as_type.loc16_22.2: type = facet_access_type %.loc16_22.7 [symbolic = %as_type.loc16_22.2 (constants.%as_type.340)]
// CHECK:STDOUT:   %require_complete.loc16: <witness> = require_complete_type %pack_type.loc15_10.2 [symbolic = %require_complete.loc16 (constants.%require_complete.939)]
// CHECK:STDOUT:   %pattern_type.loc16: type = pattern_type %pack_type.loc15_10.2 [symbolic = %pattern_type.loc16 (constants.%pattern_type.167)]
// CHECK:STDOUT:   %x.patt.loc16_20.2: @tuple.type.as.Code.impl.Get.%pattern_type.loc16 (%pattern_type.167) = value_binding_pattern x [symbolic = %x.patt.loc16_20.2 (constants.%x.patt.94b)]
// CHECK:STDOUT:   %.loc16_10.9: @tuple.type.as.Code.impl.Get.%pattern_type.loc16 (%pattern_type.167) = pack_expansion_pattern %x.patt.loc16_20.2, invalid [symbolic = %.loc16_10.9 (constants.%.27e)]
// CHECK:STDOUT:   %.loc16_10.10: @tuple.type.as.Code.impl.Get.%pattern_type.loc15 (%pattern_type.fc6) = tuple_pattern (%.loc16_10.9) [symbolic = %.loc16_10.10 (constants.%.0e7)]
// CHECK:STDOUT:   %require_complete.loc18: <witness> = require_complete_type %as_type.loc16_22.2 [symbolic = %require_complete.loc18 (constants.%require_complete.2ab)]
// CHECK:STDOUT:   %Code.WithSelf.Get.type: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%.loc16_22.7) [symbolic = %Code.WithSelf.Get.type (constants.%Code.WithSelf.Get.type.51d)]
// CHECK:STDOUT:   %.loc18_34: type = fn_type_with_self_type %Code.WithSelf.Get.type, %.loc16_22.7 [symbolic = %.loc18_34 (constants.%.612)]
// CHECK:STDOUT:   %Code.lookup_impl_witness: <witness> = lookup_impl_witness %.loc16_22.7, @Code [symbolic = %Code.lookup_impl_witness (constants.%Code.lookup_impl_witness.83f)]
// CHECK:STDOUT:   %impl.elem0.loc18_34.2: @tuple.type.as.Code.impl.Get.%.loc18_34 (%.612) = impl_witness_access %Code.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc18_34.2 (constants.%impl.elem0.214)]
// CHECK:STDOUT:   %specific_impl_fn.loc18_34.2: <specific function> = specific_impl_function %impl.elem0.loc18_34.2, @Code.WithSelf.Get(%.loc16_22.7) [symbolic = %specific_impl_fn.loc18_34.2 (constants.%specific_impl_fn.a7e)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @tuple.type.as.Code.impl.Get.%tuple.type (%tuple.type.ecc)) -> out %return.param: %i64 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %self.ref: @tuple.type.as.Code.impl.Get.%tuple.type (%tuple.type.ecc) = name_ref self, %self
// CHECK:STDOUT:     %.loc16_10.1: @tuple.type.as.Code.impl.Get.%pack_type.loc15_10.2 (%pack_type.52f) = pack_expansion_expr %.loc16_10.8 {
// CHECK:STDOUT:       %.loc16_10.4: Core.IntLiteral = pack_index [symbolic = %.loc16_22.6 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc16_10.5: Core.IntLiteral = pack_index [symbolic = %.loc16_22.6 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc16_10.6: %Code.type = pack_element constants.%T.b1a, %.loc16_10.5 [symbolic = %.loc16_22.7 (constants.%.cf0)]
// CHECK:STDOUT:       %as_type.loc16_10: type = facet_access_type %.loc16_10.6 [symbolic = %as_type.loc16_22.2 (constants.%as_type.340)]
// CHECK:STDOUT:       %.loc16_10.7: type = converted %.loc16_10.6, %as_type.loc16_10 [symbolic = %as_type.loc16_22.2 (constants.%as_type.340)]
// CHECK:STDOUT:       %.loc16_10.8: @tuple.type.as.Code.impl.Get.%as_type.loc16_22.2 (%as_type.340) = pack_element %self.ref, %.loc16_10.4
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc16_22.1: type = splice_block %.loc16_22.5 [symbolic = %as_type.loc16_22.2 (constants.%as_type.340)] {
// CHECK:STDOUT:       %.loc16_22.2: @tuple.type.as.Code.impl.Get.%pack_type.loc15_10.1 (%pack_type.32a) = specific_constant @tuple.type.as.Code.impl.%T.loc14_24.2, @tuple.type.as.Code.impl(constants.%arity, constants.%T.b1a) [symbolic = %T (constants.%T.b1a)]
// CHECK:STDOUT:       %T.ref: @tuple.type.as.Code.impl.Get.%pack_type.loc15_10.1 (%pack_type.32a) = name_ref T, %.loc16_22.2 [symbolic = %T (constants.%T.b1a)]
// CHECK:STDOUT:       %.loc16_22.3: Core.IntLiteral = pack_index [symbolic = %.loc16_22.6 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc16_22.4: %Code.type = pack_element %T.ref, %.loc16_22.3 [symbolic = %.loc16_22.7 (constants.%.cf0)]
// CHECK:STDOUT:       %as_type.loc16_22.1: type = facet_access_type %.loc16_22.4 [symbolic = %as_type.loc16_22.2 (constants.%as_type.340)]
// CHECK:STDOUT:       %.loc16_22.5: type = converted %.loc16_22.4, %as_type.loc16_22.1 [symbolic = %as_type.loc16_22.2 (constants.%as_type.340)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @tuple.type.as.Code.impl.Get.%pack_type.loc15_10.2 (%pack_type.52f) = wrapper_binding x, %.loc16_10.1
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %x.patt.loc16_20.1: @tuple.type.as.Code.impl.Get.%pattern_type.loc16 (%pattern_type.167) = value_binding_pattern x [symbolic = %x.patt.loc16_20.2 (constants.%x.patt.94b)]
// CHECK:STDOUT:       %.loc16_10.2: @tuple.type.as.Code.impl.Get.%pattern_type.loc16 (%pattern_type.167) = pack_expansion_pattern %x.patt.loc16_20.1, invalid [symbolic = %.loc16_10.9 (constants.%.27e)]
// CHECK:STDOUT:       %.loc16_10.3: @tuple.type.as.Code.impl.Get.%pattern_type.loc15 (%pattern_type.fc6) = tuple_pattern (%.loc16_10.2) [symbolic = %.loc16_10.10 (constants.%.0e7)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %total.var: ref %i64 = var_storage %total.var_patt
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc17: %.ba3 = impl_witness_access constants.%ImplicitAs.impl_witness.402, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.605]
// CHECK:STDOUT:     %bound_method.loc17_5.1: <bound method> = bound_method %int_0, %impl.elem0.loc17 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:     %specific_fn.loc17: <specific function> = specific_function %impl.elem0.loc17, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc17_5.2: <bound method> = bound_method %int_0, %specific_fn.loc17 [concrete = constants.%bound_method]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i64 = call %bound_method.loc17_5.2(%int_0) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:     %.loc17: init %i64 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.b72]
// CHECK:STDOUT:     assign %total.var, %.loc17
// CHECK:STDOUT:     %i64.loc17: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %total: ref %i64 = wrapper_binding total, %total.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %total.patt: %pattern_type.c0e = ref_binding_pattern total [concrete = constants.%total.patt]
// CHECK:STDOUT:       %total.var_patt: %pattern_type.c0e = var_pattern %total.patt [concrete = constants.%total.var_patt]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc18_5: Core.IntLiteral = specific_constant @tuple.type.as.Code.impl.%arity.loc14_14.2, @tuple.type.as.Code.impl(constants.%arity, constants.%T.b1a) [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:     pack_expansion_statement %.loc18_5 {
// CHECK:STDOUT:       %total.ref.loc18_9: ref %i64 = name_ref total, %total
// CHECK:STDOUT:       %Add.ref: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:       %total.ref.loc18_21: ref %i64 = name_ref total, %total
// CHECK:STDOUT:       %x.ref: @tuple.type.as.Code.impl.Get.%pack_type.loc15_10.2 (%pack_type.52f) = name_ref x, %x
// CHECK:STDOUT:       %.loc18_28.1: Core.IntLiteral = pack_index [symbolic = %.loc16_22.6 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc18_28.2: Core.IntLiteral = pack_index [symbolic = %.loc16_22.6 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc18_28.3: %Code.type = pack_element constants.%T.b1a, %.loc18_28.2 [symbolic = %.loc16_22.7 (constants.%.cf0)]
// CHECK:STDOUT:       %as_type.loc18: type = facet_access_type %.loc18_28.3 [symbolic = %as_type.loc16_22.2 (constants.%as_type.340)]
// CHECK:STDOUT:       %.loc18_28.4: type = converted %.loc18_28.3, %as_type.loc18 [symbolic = %as_type.loc16_22.2 (constants.%as_type.340)]
// CHECK:STDOUT:       %.loc18_28.5: @tuple.type.as.Code.impl.Get.%as_type.loc16_22.2 (%as_type.340) = pack_element %x.ref, %.loc18_28.1
// CHECK:STDOUT:       %Get.ref: %Code.assoc_type = name_ref Get, @Code.WithSelf.%assoc0 [concrete = constants.%assoc0.ce1]
// CHECK:STDOUT:       %impl.elem0.loc18_34.1: @tuple.type.as.Code.impl.Get.%.loc18_34 (%.612) = impl_witness_access constants.%Code.lookup_impl_witness.83f, element0 [symbolic = %impl.elem0.loc18_34.2 (constants.%impl.elem0.214)]
// CHECK:STDOUT:       %bound_method.loc18_34: <bound method> = bound_method %.loc18_28.5, %impl.elem0.loc18_34.1
// CHECK:STDOUT:       %.loc18_39.1: %Code.type = converted constants.%as_type.340, constants.%.cf0 [symbolic = %.loc16_22.7 (constants.%.cf0)]
// CHECK:STDOUT:       %.loc18_39.2: %Code.type = converted constants.%as_type.340, constants.%.cf0 [symbolic = %.loc16_22.7 (constants.%.cf0)]
// CHECK:STDOUT:       %specific_impl_fn.loc18_34.1: <specific function> = specific_impl_function %impl.elem0.loc18_34.1, @Code.WithSelf.Get(constants.%.cf0) [symbolic = %specific_impl_fn.loc18_34.2 (constants.%specific_impl_fn.a7e)]
// CHECK:STDOUT:       %bound_method.loc18_39: <bound method> = bound_method %.loc18_28.5, %specific_impl_fn.loc18_34.1
// CHECK:STDOUT:       %Code.WithSelf.Get.call: init %i64 = call %bound_method.loc18_39(%.loc18_28.5)
// CHECK:STDOUT:       %.loc18_21: %i64 = acquire_value %total.ref.loc18_21
// CHECK:STDOUT:       %.loc18_39.3: %i64 = value_of_initializer %Code.WithSelf.Get.call
// CHECK:STDOUT:       %.loc18_39.4: %i64 = converted %Code.WithSelf.Get.call, %.loc18_39.3
// CHECK:STDOUT:       %Add.call: init %i64 = call %Add.ref(%.loc18_21, %.loc18_39.4)
// CHECK:STDOUT:       assign %total.ref.loc18_9, %Add.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %total.ref.loc19: ref %i64 = name_ref total, %total
// CHECK:STDOUT:     %.loc19: %i64 = acquire_value %total.ref.loc19
// CHECK:STDOUT:     %impl.elem0.loc19: %.b04 = impl_witness_access constants.%Copy.impl_witness.30c, element0 [concrete = constants.%Int.as.Copy.impl.Op.51b]
// CHECK:STDOUT:     %bound_method.loc19_12.1: <bound method> = bound_method %.loc19, %impl.elem0.loc19
// CHECK:STDOUT:     %specific_fn.loc19: <specific function> = specific_function %impl.elem0.loc19, @Int.as.Copy.impl.Op(constants.%int_64) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc19_12.2: <bound method> = bound_method %.loc19, %specific_fn.loc19
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i64 = call %bound_method.loc19_12.2(%.loc19)
// CHECK:STDOUT:     return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_5.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_5.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%t.param: %tuple.type.828) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %t.ref: %tuple.type.828 = name_ref t, %t
// CHECK:STDOUT:   %Code.ref: type = name_ref Code, file.%Code.decl [concrete = constants.%Code.type]
// CHECK:STDOUT:   %Get.ref: %Code.assoc_type = name_ref Get, @Code.WithSelf.%assoc0 [concrete = constants.%assoc0.ce1]
// CHECK:STDOUT:   %impl.elem0: %.dde = impl_witness_access constants.%Code.impl_witness.115, element0 [concrete = constants.%tuple.type.as.Code.impl.Get.178]
// CHECK:STDOUT:   %bound_method.loc26_11: <bound method> = bound_method %t.ref, %impl.elem0
// CHECK:STDOUT:   %int_2.loc26_23.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc26_23.1: %pack_type.b7f = pack_value (constants.%i64, constants.%tuple.type.fc1) [concrete = constants.%.0e4]
// CHECK:STDOUT:   %int_2.loc26_23.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc26_23.2: %pack_type.b7f = pack_value (constants.%i64, constants.%tuple.type.fc1) [concrete = constants.%.0e4]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @tuple.type.as.Code.impl.Get(constants.%int_2, constants.%.722) [concrete = constants.%tuple.type.as.Code.impl.Get.specific_fn.0c8]
// CHECK:STDOUT:   %bound_method.loc26_23: <bound method> = bound_method %t.ref, %specific_fn
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.call: init %i64 = call %bound_method.loc26_23(%t.ref)
// CHECK:STDOUT:   return %tuple.type.as.Code.impl.Get.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Code.impl(constants.%arity, constants.%T.b1a) {
// CHECK:STDOUT:   %arity.patt.loc14_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc14_14.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc14_24 => constants.%pack_type.32a
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.a88
// CHECK:STDOUT:   %T.patt.loc14_24.2 => constants.%T.patt.17c
// CHECK:STDOUT:   %T.loc14_24.1 => constants.%T.b1a
// CHECK:STDOUT:   %.loc14_14.2 => constants.%.58e
// CHECK:STDOUT:   %.loc14_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc14_37.2 => constants.%.cf0
// CHECK:STDOUT:   %tuple.type.loc14_43.1 => constants.%tuple.type.be2
// CHECK:STDOUT:   %tuple => constants.%tuple.98e
// CHECK:STDOUT:   %pack_type.loc14_43 => constants.%pack_type.52f
// CHECK:STDOUT:   %tuple.type.loc14_43.2 => constants.%tuple.type.ecc
// CHECK:STDOUT:   %.loc14_53 => constants.%.834
// CHECK:STDOUT:   %Code.impl_witness.loc14_53.2 => constants.%Code.impl_witness.f85
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type => constants.%tuple.type.as.Code.impl.Get.type.e02
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get => constants.%tuple.type.as.Code.impl.Get.a78
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Code.impl.Get(constants.%arity, constants.%T.b1a) {
// CHECK:STDOUT:   %arity => constants.%arity
// CHECK:STDOUT:   %pack_type.loc15_10.1 => constants.%pack_type.32a
// CHECK:STDOUT:   %T => constants.%T.b1a
// CHECK:STDOUT:   %pack_type.loc15_10.2 => constants.%pack_type.52f
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.ecc
// CHECK:STDOUT:   %pattern_type.loc15 => constants.%pattern_type.fc6
// CHECK:STDOUT:   %self.param_patt.loc15_10.2 => constants.%self.param_patt.95a
// CHECK:STDOUT:   %self.patt.loc15_10.2 => constants.%self.patt.3c2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Code.impl(constants.%int_2, constants.%.2b2) {
// CHECK:STDOUT:   %arity.patt.loc14_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc14_14.1 => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc14_24 => constants.%pack_type.ef8
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.607
// CHECK:STDOUT:   %T.patt.loc14_24.2 => constants.%T.patt.b8d
// CHECK:STDOUT:   %T.loc14_24.1 => constants.%.2b2
// CHECK:STDOUT:   %.loc14_14.2 => constants.%.63c
// CHECK:STDOUT:   %.loc14_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc14_37.2 => constants.%.1db
// CHECK:STDOUT:   %tuple.type.loc14_43.1 => constants.%tuple.type.76e
// CHECK:STDOUT:   %tuple => constants.%tuple.8f4
// CHECK:STDOUT:   %pack_type.loc14_43 => constants.%pack_type.146
// CHECK:STDOUT:   %tuple.type.loc14_43.2 => constants.%tuple.type.fc1
// CHECK:STDOUT:   %.loc14_53 => constants.%.6ba
// CHECK:STDOUT:   %Code.impl_witness.loc14_53.2 => constants.%Code.impl_witness.4fd
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type => constants.%tuple.type.as.Code.impl.Get.type.cb7
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get => constants.%tuple.type.as.Code.impl.Get.c80
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Code.impl(constants.%int_2, constants.%.722) {
// CHECK:STDOUT:   %arity.patt.loc14_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc14_14.1 => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc14_24 => constants.%pack_type.ef8
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.607
// CHECK:STDOUT:   %T.patt.loc14_24.2 => constants.%T.patt.b8d
// CHECK:STDOUT:   %T.loc14_24.1 => constants.%.722
// CHECK:STDOUT:   %.loc14_14.2 => constants.%.63c
// CHECK:STDOUT:   %.loc14_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc14_37.2 => constants.%.a62
// CHECK:STDOUT:   %tuple.type.loc14_43.1 => constants.%tuple.type.76e
// CHECK:STDOUT:   %tuple => constants.%tuple.8cf
// CHECK:STDOUT:   %pack_type.loc14_43 => constants.%pack_type.81b
// CHECK:STDOUT:   %tuple.type.loc14_43.2 => constants.%tuple.type.828
// CHECK:STDOUT:   %.loc14_53 => constants.%.fb6
// CHECK:STDOUT:   %Code.impl_witness.loc14_53.2 => constants.%Code.impl_witness.115
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type => constants.%tuple.type.as.Code.impl.Get.type.f7d
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get => constants.%tuple.type.as.Code.impl.Get.178
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Code.impl.Get(constants.%int_2, constants.%.722) {
// CHECK:STDOUT:   %arity => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc15_10.1 => constants.%pack_type.ef8
// CHECK:STDOUT:   %T => constants.%.722
// CHECK:STDOUT:   %pack_type.loc15_10.2 => constants.%pack_type.81b
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.828
// CHECK:STDOUT:   %pattern_type.loc15 => constants.%pattern_type.a58
// CHECK:STDOUT:   %self.param_patt.loc15_10.2 => constants.%self.param_patt.318
// CHECK:STDOUT:   %self.patt.loc15_10.2 => constants.%self.patt.80f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc15 => constants.%complete_type.dcb
// CHECK:STDOUT:   %.loc16_22.6 => constants.%.4ee
// CHECK:STDOUT:   %.loc16_22.7 => constants.%.a62
// CHECK:STDOUT:   %as_type.loc16_22.2 => constants.%as_type.3d4
// CHECK:STDOUT:   %require_complete.loc16 => constants.%complete_type.b64
// CHECK:STDOUT:   %pattern_type.loc16 => constants.%pattern_type.e130
// CHECK:STDOUT:   %x.patt.loc16_20.2 => constants.%x.patt.f4a
// CHECK:STDOUT:   %.loc16_10.9 => constants.%.8ac
// CHECK:STDOUT:   %.loc16_10.10 => constants.%.4b6
// CHECK:STDOUT:   %require_complete.loc18 => constants.%require_complete.346
// CHECK:STDOUT:   %Code.WithSelf.Get.type => constants.%Code.WithSelf.Get.type.476
// CHECK:STDOUT:   %.loc18_34 => constants.%.c84
// CHECK:STDOUT:   %Code.lookup_impl_witness => constants.%Code.lookup_impl_witness.1cd
// CHECK:STDOUT:   %impl.elem0.loc18_34.2 => constants.%impl.elem0.c26
// CHECK:STDOUT:   %specific_impl_fn.loc18_34.2 => constants.%specific_impl_fn.6a5
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Code.impl.Get(constants.%int_2, constants.%.2b2) {
// CHECK:STDOUT:   %arity => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc15_10.1 => constants.%pack_type.ef8
// CHECK:STDOUT:   %T => constants.%.2b2
// CHECK:STDOUT:   %pack_type.loc15_10.2 => constants.%pack_type.146
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.fc1
// CHECK:STDOUT:   %pattern_type.loc15 => constants.%pattern_type.652
// CHECK:STDOUT:   %self.param_patt.loc15_10.2 => constants.%self.param_patt.32b
// CHECK:STDOUT:   %self.patt.loc15_10.2 => constants.%self.patt.67d
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc15 => constants.%complete_type.062
// CHECK:STDOUT:   %.loc16_22.6 => constants.%.4ee
// CHECK:STDOUT:   %.loc16_22.7 => constants.%.1db
// CHECK:STDOUT:   %as_type.loc16_22.2 => constants.%as_type.624
// CHECK:STDOUT:   %require_complete.loc16 => constants.%complete_type.32c
// CHECK:STDOUT:   %pattern_type.loc16 => constants.%pattern_type.c02
// CHECK:STDOUT:   %x.patt.loc16_20.2 => constants.%x.patt.691
// CHECK:STDOUT:   %.loc16_10.9 => constants.%.cb0
// CHECK:STDOUT:   %.loc16_10.10 => constants.%.99e
// CHECK:STDOUT:   %require_complete.loc18 => constants.%require_complete.352
// CHECK:STDOUT:   %Code.WithSelf.Get.type => constants.%Code.WithSelf.Get.type.e33
// CHECK:STDOUT:   %.loc18_34 => constants.%.963
// CHECK:STDOUT:   %Code.lookup_impl_witness => constants.%Code.lookup_impl_witness.792
// CHECK:STDOUT:   %impl.elem0.loc18_34.2 => constants.%impl.elem0.870
// CHECK:STDOUT:   %specific_impl_fn.loc18_34.2 => constants.%specific_impl_fn.478
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_use.carbon = $generic_use
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Count.type: type = facet_type <@Count> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.0ea: type = tuple_type (%i64, bool) [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.b7f: type = pack_type type, %int_2 [concrete]
// CHECK:STDOUT:   %.7aa: %pack_type.b7f = pack_value (%i64, bool) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.b25: <witness> = impl_witness @tuple.type.as.Count.impl.%Count.impl_witness_table, @tuple.type.as.Count.impl(%int_2, %.7aa) [concrete]
// CHECK:STDOUT:   %Count.facet.1aa: %Count.type = facet_value %tuple.type.0ea, (%Count.impl_witness.b25) [concrete]
// CHECK:STDOUT:   %Use.specific_fn: <specific function> = specific_function %Use, @Use(%Count.facet.1aa) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%t.param: %tuple.type.0ea) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Use.ref: %Use.type = name_ref Use, file.%Use.decl [concrete = constants.%Use]
// CHECK:STDOUT:   %t.ref: %tuple.type.0ea = name_ref t, %t
// CHECK:STDOUT:   %Count.facet.loc15_15.1: %Count.type = facet_value constants.%tuple.type.0ea, (constants.%Count.impl_witness.b25) [concrete = constants.%Count.facet.1aa]
// CHECK:STDOUT:   %.loc15_15.1: %Count.type = converted constants.%tuple.type.0ea, %Count.facet.loc15_15.1 [concrete = constants.%Count.facet.1aa]
// CHECK:STDOUT:   %Count.facet.loc15_15.2: %Count.type = facet_value constants.%tuple.type.0ea, (constants.%Count.impl_witness.b25) [concrete = constants.%Count.facet.1aa]
// CHECK:STDOUT:   %.loc15_15.2: %Count.type = converted constants.%tuple.type.0ea, %Count.facet.loc15_15.2 [concrete = constants.%Count.facet.1aa]
// CHECK:STDOUT:   %Use.specific_fn: <specific function> = specific_function %Use.ref, @Use(constants.%Count.facet.1aa) [concrete = constants.%Use.specific_fn]
// CHECK:STDOUT:   %Use.call: init %i64 = call %Use.specific_fn(%t.ref)
// CHECK:STDOUT:   return %Use.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- non_tuple_query.carbon = $non_tuple_query
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Count.type: type = facet_type <@Count> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Count.assoc_type: type = assoc_entity_type @Count [concrete]
// CHECK:STDOUT:   %assoc0.5ad: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %Count.impl_witness.2f9: <witness> = impl_witness @i64.as.Count.impl.%Count.impl_witness_table [concrete]
// CHECK:STDOUT:   %i64.as.Count.impl.N.type: type = fn_type @i64.as.Count.impl.N [concrete]
// CHECK:STDOUT:   %i64.as.Count.impl.N: %i64.as.Count.impl.N.type = struct_value () [concrete]
// CHECK:STDOUT:   %Count.facet.cdc: %Count.type = facet_value %i64, (%Count.impl_witness.2f9) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.1c0: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.cdc) [concrete]
// CHECK:STDOUT:   %.3d4: type = fn_type_with_self_type %Count.WithSelf.N.type.1c0, %Count.facet.cdc [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%x.param: %i64) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref: %i64 = name_ref x, %x
// CHECK:STDOUT:   %Count.ref: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.5ad]
// CHECK:STDOUT:   %impl.elem0: %.3d4 = impl_witness_access constants.%Count.impl_witness.2f9, element0 [concrete = constants.%i64.as.Count.impl.N]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %x.ref, %impl.elem0
// CHECK:STDOUT:   %i64.as.Count.impl.N.call: init %i64 = call %bound_method(%x.ref)
// CHECK:STDOUT:   return %i64.as.Count.impl.N.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- symbolic_query.carbon = $symbolic_query
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Count.type: type = facet_type <@Count> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %.baa: Core.Form = init_form %i64 [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %return.param_patt.e00: %pattern_type.c0e = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.e8c: %pattern_type.c0e = return_slot_pattern %return.param_patt.e00, %i64 [concrete]
// CHECK:STDOUT:   %Count.assoc_type: type = assoc_entity_type @Count [concrete]
// CHECK:STDOUT:   %assoc0.5ad: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.c59: type = pack_type type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.649: type = pattern_type %pack_type.c59 [symbolic]
// CHECK:STDOUT:   %T.patt: %pattern_type.649 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T: %pack_type.c59 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.208: %pattern_type.649 = pack_expansion_pattern %T.patt, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.501: type = pack_element %T, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.f4f: type = tuple_type (%pack_type.c59) [symbolic]
// CHECK:STDOUT:   %tuple: %tuple.type.f4f = tuple_value (%T) [symbolic]
// CHECK:STDOUT:   %pack_type.0ba: type = pack_type %T, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.56f: type = tuple_type (%pack_type.0ba) [symbolic]
// CHECK:STDOUT:   %pattern_type.931: type = pattern_type %tuple.type.56f [symbolic]
// CHECK:STDOUT:   %require_complete.c21: <witness> = require_complete_type %tuple.type.56f [symbolic]
// CHECK:STDOUT:   %t.param_patt: %pattern_type.931 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt: %pattern_type.931 = wrapper_binding_pattern t, %t.param_patt [symbolic]
// CHECK:STDOUT:   %H.type: type = fn_type @H [concrete]
// CHECK:STDOUT:   %H: %H.type = struct_value () [concrete]
// CHECK:STDOUT:   %Count.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type.56f, @Count [symbolic]
// CHECK:STDOUT:   %Count.facet.ffe: %Count.type = facet_value %tuple.type.56f, (%Count.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %Count.WithSelf.N.type.b3e: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.ffe) [symbolic]
// CHECK:STDOUT:   %.ff9: type = fn_type_with_self_type %Count.WithSelf.N.type.b3e, %Count.facet.ffe [symbolic]
// CHECK:STDOUT:   %impl.elem0: %.ff9 = impl_witness_access %Count.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn: <specific function> = specific_impl_function %impl.elem0, @Count.WithSelf.N(%Count.facet.ffe) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %H.decl: %H.type = fn_decl @H [concrete = constants.%H] {
// CHECK:STDOUT:     %arity.patt.loc12_6.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc12_6.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc12_16.1: @H.%pattern_type.loc12_16 (%pattern_type.649) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc12_16.2 (constants.%T.patt)]
// CHECK:STDOUT:     %.loc12_6.1: @H.%pattern_type.loc12_16 (%pattern_type.649) = pack_expansion_pattern %T.patt.loc12_16.1, %arity.patt.loc12_6.1 [symbolic = %.loc12_6.2 (constants.%.208)]
// CHECK:STDOUT:     %t.param_patt.loc12_25.1: @H.%pattern_type.loc12_25 (%pattern_type.931) = value_param_pattern [symbolic = %t.param_patt.loc12_25.2 (constants.%t.param_patt)]
// CHECK:STDOUT:     %t.patt.loc12_25.1: @H.%pattern_type.loc12_25 (%pattern_type.931) = wrapper_binding_pattern t, %t.param_patt.loc12_25.1 [symbolic = %t.patt.loc12_25.2 (constants.%t.patt)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:     %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %.loc12_44: Core.Form = init_form %i64 [concrete = constants.%.baa]
// CHECK:STDOUT:     %arity.loc12_6.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc12_6.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc12_18.1: type = splice_block %.loc12_18.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc12_18.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc12_16.2: @H.%pack_type.loc12_16 (%pack_type.c59) = symbolic_binding T, 1 [symbolic = %T.loc12_16.1 (constants.%T)]
// CHECK:STDOUT:     %t.param: @H.%tuple.type.loc12_38.2 (%tuple.type.56f) = value_param call_param0
// CHECK:STDOUT:     %.loc12_38.1: type = splice_block %.loc12_38.3 [symbolic = %tuple.type.loc12_38.2 (constants.%tuple.type.56f)] {
// CHECK:STDOUT:       %.loc12_38.2: @H.%tuple.type.loc12_38.1 (%tuple.type.f4f) = tuple_literal (constants.%T) [symbolic = %tuple (constants.%tuple)]
// CHECK:STDOUT:       %.loc12_38.3: type = converted %.loc12_38.2, constants.%tuple.type.56f [symbolic = %tuple.type.loc12_38.2 (constants.%tuple.type.56f)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %t: @H.%tuple.type.loc12_38.2 (%tuple.type.56f) = wrapper_binding t, %t.param
// CHECK:STDOUT:     %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @H(%arity.loc12_6.2: Core.IntLiteral, %T.loc12_16.2: @H.%pack_type.loc12_16 (%pack_type.c59)) {
// CHECK:STDOUT:   %arity.patt.loc12_6.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc12_6.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc12_6.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc12_6.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc12_16: type = pack_type type, %arity.loc12_6.1 [symbolic = %pack_type.loc12_16 (constants.%pack_type.c59)]
// CHECK:STDOUT:   %pattern_type.loc12_16: type = pattern_type %pack_type.loc12_16 [symbolic = %pattern_type.loc12_16 (constants.%pattern_type.649)]
// CHECK:STDOUT:   %T.patt.loc12_16.2: @H.%pattern_type.loc12_16 (%pattern_type.649) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc12_16.2 (constants.%T.patt)]
// CHECK:STDOUT:   %T.loc12_16.1: @H.%pack_type.loc12_16 (%pack_type.c59) = symbolic_binding T, 1 [symbolic = %T.loc12_16.1 (constants.%T)]
// CHECK:STDOUT:   %.loc12_6.2: @H.%pattern_type.loc12_16 (%pattern_type.649) = pack_expansion_pattern %T.patt.loc12_16.2, %arity.patt.loc12_6.2 [symbolic = %.loc12_6.2 (constants.%.208)]
// CHECK:STDOUT:   %.loc12_32.1: Core.IntLiteral = pack_index [symbolic = %.loc12_32.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc12_32.2: type = pack_element %T.loc12_16.1, %.loc12_32.1 [symbolic = %.loc12_32.2 (constants.%.501)]
// CHECK:STDOUT:   %tuple.type.loc12_38.1: type = tuple_type (%pack_type.loc12_16) [symbolic = %tuple.type.loc12_38.1 (constants.%tuple.type.f4f)]
// CHECK:STDOUT:   %tuple: @H.%tuple.type.loc12_38.1 (%tuple.type.f4f) = tuple_value (%T.loc12_16.1) [symbolic = %tuple (constants.%tuple)]
// CHECK:STDOUT:   %pack_type.loc12_38: type = pack_type %T.loc12_16.1, %arity.loc12_6.1 [symbolic = %pack_type.loc12_38 (constants.%pack_type.0ba)]
// CHECK:STDOUT:   %tuple.type.loc12_38.2: type = tuple_type (%pack_type.loc12_38) [symbolic = %tuple.type.loc12_38.2 (constants.%tuple.type.56f)]
// CHECK:STDOUT:   %pattern_type.loc12_25: type = pattern_type %tuple.type.loc12_38.2 [symbolic = %pattern_type.loc12_25 (constants.%pattern_type.931)]
// CHECK:STDOUT:   %t.param_patt.loc12_25.2: @H.%pattern_type.loc12_25 (%pattern_type.931) = value_param_pattern [symbolic = %t.param_patt.loc12_25.2 (constants.%t.param_patt)]
// CHECK:STDOUT:   %t.patt.loc12_25.2: @H.%pattern_type.loc12_25 (%pattern_type.931) = wrapper_binding_pattern t, %t.param_patt.loc12_25.2 [symbolic = %t.patt.loc12_25.2 (constants.%t.patt)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type.loc12_38.2 [symbolic = %require_complete (constants.%require_complete.c21)]
// CHECK:STDOUT:   %Count.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type.loc12_38.2, @Count [symbolic = %Count.lookup_impl_witness (constants.%Count.lookup_impl_witness)]
// CHECK:STDOUT:   %Count.facet.loc13_11: %Count.type = facet_value %tuple.type.loc12_38.2, (%Count.lookup_impl_witness) [symbolic = %Count.facet.loc13_11 (constants.%Count.facet.ffe)]
// CHECK:STDOUT:   %Count.WithSelf.N.type: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.loc13_11) [symbolic = %Count.WithSelf.N.type (constants.%Count.WithSelf.N.type.b3e)]
// CHECK:STDOUT:   %.loc13_11: type = fn_type_with_self_type %Count.WithSelf.N.type, %Count.facet.loc13_11 [symbolic = %.loc13_11 (constants.%.ff9)]
// CHECK:STDOUT:   %impl.elem0.loc13_11.2: @H.%.loc13_11 (%.ff9) = impl_witness_access %Count.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc13_11.2 (constants.%impl.elem0)]
// CHECK:STDOUT:   %specific_impl_fn.loc13_11.2: <specific function> = specific_impl_function %impl.elem0.loc13_11.2, @Count.WithSelf.N(%Count.facet.loc13_11) [symbolic = %specific_impl_fn.loc13_11.2 (constants.%specific_impl_fn)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @H.%tuple.type.loc12_38.2 (%tuple.type.56f)) -> out %return.param: %i64 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %t.ref: @H.%tuple.type.loc12_38.2 (%tuple.type.56f) = name_ref t, %t
// CHECK:STDOUT:     %Count.ref: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:     %N.ref: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.5ad]
// CHECK:STDOUT:     %impl.elem0.loc13_11.1: @H.%.loc13_11 (%.ff9) = impl_witness_access constants.%Count.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc13_11.2 (constants.%impl.elem0)]
// CHECK:STDOUT:     %bound_method.loc13_11: <bound method> = bound_method %t.ref, %impl.elem0.loc13_11.1
// CHECK:STDOUT:     %Count.facet.loc13_22.1: %Count.type = facet_value constants.%tuple.type.56f, (constants.%Count.lookup_impl_witness) [symbolic = %Count.facet.loc13_11 (constants.%Count.facet.ffe)]
// CHECK:STDOUT:     %.loc13_22.1: %Count.type = converted constants.%tuple.type.56f, %Count.facet.loc13_22.1 [symbolic = %Count.facet.loc13_11 (constants.%Count.facet.ffe)]
// CHECK:STDOUT:     %Count.facet.loc13_22.2: %Count.type = facet_value constants.%tuple.type.56f, (constants.%Count.lookup_impl_witness) [symbolic = %Count.facet.loc13_11 (constants.%Count.facet.ffe)]
// CHECK:STDOUT:     %.loc13_22.2: %Count.type = converted constants.%tuple.type.56f, %Count.facet.loc13_22.2 [symbolic = %Count.facet.loc13_11 (constants.%Count.facet.ffe)]
// CHECK:STDOUT:     %specific_impl_fn.loc13_11.1: <specific function> = specific_impl_function %impl.elem0.loc13_11.1, @Count.WithSelf.N(constants.%Count.facet.ffe) [symbolic = %specific_impl_fn.loc13_11.2 (constants.%specific_impl_fn)]
// CHECK:STDOUT:     %bound_method.loc13_22: <bound method> = bound_method %t.ref, %specific_impl_fn.loc13_11.1
// CHECK:STDOUT:     %Count.WithSelf.N.call: init %i64 = call %bound_method.loc13_22(%t.ref)
// CHECK:STDOUT:     return %Count.WithSelf.N.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @H(constants.%arity, constants.%T) {
// CHECK:STDOUT:   %arity.patt.loc12_6.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc12_6.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc12_16 => constants.%pack_type.c59
// CHECK:STDOUT:   %pattern_type.loc12_16 => constants.%pattern_type.649
// CHECK:STDOUT:   %T.patt.loc12_16.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc12_16.1 => constants.%T
// CHECK:STDOUT:   %.loc12_6.2 => constants.%.208
// CHECK:STDOUT:   %.loc12_32.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc12_32.2 => constants.%.501
// CHECK:STDOUT:   %tuple.type.loc12_38.1 => constants.%tuple.type.f4f
// CHECK:STDOUT:   %tuple => constants.%tuple
// CHECK:STDOUT:   %pack_type.loc12_38 => constants.%pack_type.0ba
// CHECK:STDOUT:   %tuple.type.loc12_38.2 => constants.%tuple.type.56f
// CHECK:STDOUT:   %pattern_type.loc12_25 => constants.%pattern_type.931
// CHECK:STDOUT:   %t.param_patt.loc12_25.2 => constants.%t.param_patt
// CHECK:STDOUT:   %t.patt.loc12_25.2 => constants.%t.patt
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- self_query.carbon = $self_query
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Count.type: type = facet_type <@Count> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %.baa: Core.Form = init_form %i64 [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %return.param_patt.e00: %pattern_type.c0e = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.e8c: %pattern_type.c0e = return_slot_pattern %return.param_patt.e00, %i64 [concrete]
// CHECK:STDOUT:   %Count.assoc_type: type = assoc_entity_type @Count [concrete]
// CHECK:STDOUT:   %assoc0.5ad: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.c59: type = pack_type type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.649: type = pattern_type %pack_type.c59 [symbolic]
// CHECK:STDOUT:   %T.patt: %pattern_type.649 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T: %pack_type.c59 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.208: %pattern_type.649 = pack_expansion_pattern %T.patt, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.501: type = pack_element %T, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.f4f: type = tuple_type (%pack_type.c59) [symbolic]
// CHECK:STDOUT:   %tuple: %tuple.type.f4f = tuple_value (%T) [symbolic]
// CHECK:STDOUT:   %pack_type.0ba: type = pack_type %T, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.56f: type = tuple_type (%pack_type.0ba) [symbolic]
// CHECK:STDOUT:   %.0f6: <witness> = impl_self_witness %tuple.type.56f, @Count [symbolic]
// CHECK:STDOUT:   %Count.impl_witness: <witness> = impl_witness @tuple.type.as.Count.impl.%Count.impl_witness_table, @tuple.type.as.Count.impl(%arity, %T) [symbolic]
// CHECK:STDOUT:   %pattern_type.931: type = pattern_type %tuple.type.56f [symbolic]
// CHECK:STDOUT:   %self.param_patt.582: %pattern_type.931 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.ef4: %pattern_type.931 = wrapper_binding_pattern self, %self.param_patt.582 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%arity, %T) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N: %tuple.type.as.Count.impl.N.type = struct_value () [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.Twice.type: type = fn_type @tuple.type.as.Count.impl.Twice, @tuple.type.as.Count.impl(%arity, %T) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.Twice: %tuple.type.as.Count.impl.Twice.type = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.c21: <witness> = require_complete_type %tuple.type.56f [symbolic]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.402: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.402) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.203: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.ba3: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.203, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.605: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.605 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.605, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_7.240: %i64 = int_value 7 [concrete]
// CHECK:STDOUT:   %Count.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type.56f, @Count [symbolic]
// CHECK:STDOUT:   %Count.facet.ffe: %Count.type = facet_value %tuple.type.56f, (%Count.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %Count.WithSelf.N.type.b3e: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.ffe) [symbolic]
// CHECK:STDOUT:   %.ff9: type = fn_type_with_self_type %Count.WithSelf.N.type.b3e, %Count.facet.ffe [symbolic]
// CHECK:STDOUT:   %impl.elem0: %.ff9 = impl_witness_access %Count.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn: <specific function> = specific_impl_function %impl.elem0, @Count.WithSelf.N(%Count.facet.ffe) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @tuple.type.as.Count.impl [concrete] {
// CHECK:STDOUT:     %arity.patt.loc9_14.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc9_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc9_24.1: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.649) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc9_24.2 (constants.%T.patt)]
// CHECK:STDOUT:     %.loc9_14.1: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.649) = pack_expansion_pattern %T.patt.loc9_24.1, %arity.patt.loc9_14.1 [symbolic = %.loc9_14.2 (constants.%.208)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc9_43.1: @tuple.type.as.Count.impl.%tuple.type.loc9_43.1 (%tuple.type.f4f) = tuple_literal (constants.%T) [symbolic = %tuple (constants.%tuple)]
// CHECK:STDOUT:     %.loc9_43.2: type = converted %.loc9_43.1, constants.%tuple.type.56f [symbolic = %tuple.type.loc9_43.2 (constants.%tuple.type.56f)]
// CHECK:STDOUT:     %Count.ref: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:     %arity.loc9_14.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc9_14.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc9_26.1: type = splice_block %.loc9_26.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc9_26.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc9_24.2: @tuple.type.as.Count.impl.%pack_type.loc9_24 (%pack_type.c59) = symbolic_binding T, 1 [symbolic = %T.loc9_24.1 (constants.%T)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc9: <witness> = impl_self_witness @tuple.type.as.Count.impl.%.loc9_43.2, @Count [symbolic = @tuple.type.as.Count.impl.%.loc9_54 (constants.%.0f6)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic impl @tuple.type.as.Count.impl(%arity.loc9_14.2: Core.IntLiteral, %T.loc9_24.2: @tuple.type.as.Count.impl.%pack_type.loc9_24 (%pack_type.c59)) {
// CHECK:STDOUT:   %arity.patt.loc9_14.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc9_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc9_14.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc9_14.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc9_24: type = pack_type type, %arity.loc9_14.1 [symbolic = %pack_type.loc9_24 (constants.%pack_type.c59)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %pack_type.loc9_24 [symbolic = %pattern_type (constants.%pattern_type.649)]
// CHECK:STDOUT:   %T.patt.loc9_24.2: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.649) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc9_24.2 (constants.%T.patt)]
// CHECK:STDOUT:   %T.loc9_24.1: @tuple.type.as.Count.impl.%pack_type.loc9_24 (%pack_type.c59) = symbolic_binding T, 1 [symbolic = %T.loc9_24.1 (constants.%T)]
// CHECK:STDOUT:   %.loc9_14.2: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.649) = pack_expansion_pattern %T.patt.loc9_24.2, %arity.patt.loc9_14.2 [symbolic = %.loc9_14.2 (constants.%.208)]
// CHECK:STDOUT:   %.loc9_37.1: Core.IntLiteral = pack_index [symbolic = %.loc9_37.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc9_37.2: type = pack_element %T.loc9_24.1, %.loc9_37.1 [symbolic = %.loc9_37.2 (constants.%.501)]
// CHECK:STDOUT:   %tuple.type.loc9_43.1: type = tuple_type (%pack_type.loc9_24) [symbolic = %tuple.type.loc9_43.1 (constants.%tuple.type.f4f)]
// CHECK:STDOUT:   %tuple: @tuple.type.as.Count.impl.%tuple.type.loc9_43.1 (%tuple.type.f4f) = tuple_value (%T.loc9_24.1) [symbolic = %tuple (constants.%tuple)]
// CHECK:STDOUT:   %pack_type.loc9_43: type = pack_type %T.loc9_24.1, %arity.loc9_14.1 [symbolic = %pack_type.loc9_43 (constants.%pack_type.0ba)]
// CHECK:STDOUT:   %tuple.type.loc9_43.2: type = tuple_type (%pack_type.loc9_43) [symbolic = %tuple.type.loc9_43.2 (constants.%tuple.type.56f)]
// CHECK:STDOUT:   %.loc9_54: <witness> = impl_self_witness %tuple.type.loc9_43.2, @Count [symbolic = %.loc9_54 (constants.%.0f6)]
// CHECK:STDOUT:   %Count.impl_witness.loc9_54.2: <witness> = impl_witness %Count.impl_witness_table, @tuple.type.as.Count.impl(%arity.loc9_14.1, %T.loc9_24.1) [symbolic = %Count.impl_witness.loc9_54.2 (constants.%Count.impl_witness)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%arity.loc9_14.1, %T.loc9_24.1) [symbolic = %tuple.type.as.Count.impl.N.type (constants.%tuple.type.as.Count.impl.N.type)]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N: @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.N.type (%tuple.type.as.Count.impl.N.type) = struct_value () [symbolic = %tuple.type.as.Count.impl.N (constants.%tuple.type.as.Count.impl.N)]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.Twice.type: type = fn_type @tuple.type.as.Count.impl.Twice, @tuple.type.as.Count.impl(%arity.loc9_14.1, %T.loc9_24.1) [symbolic = %tuple.type.as.Count.impl.Twice.type (constants.%tuple.type.as.Count.impl.Twice.type)]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.Twice: @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.Twice.type (%tuple.type.as.Count.impl.Twice.type) = struct_value () [symbolic = %tuple.type.as.Count.impl.Twice (constants.%tuple.type.as.Count.impl.Twice)]
// CHECK:STDOUT:
// CHECK:STDOUT:   impl: %.loc9_43.2 as %Count.ref {
// CHECK:STDOUT:     %tuple.type.as.Count.impl.N.decl: @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.N.type (%tuple.type.as.Count.impl.N.type) = fn_decl @tuple.type.as.Count.impl.N [symbolic = @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.N (constants.%tuple.type.as.Count.impl.N)] {
// CHECK:STDOUT:       %self.param_patt.loc10_15.1: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.931) = value_param_pattern [symbolic = %self.param_patt.loc10_15.2 (constants.%self.param_patt.582)]
// CHECK:STDOUT:       %self.patt.loc10_15.1: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.931) = wrapper_binding_pattern self, %self.param_patt.loc10_15.1 [symbolic = %self.patt.loc10_15.2 (constants.%self.patt.ef4)]
// CHECK:STDOUT:       %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:       %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %.loc10_24: Core.Form = init_form %i64 [concrete = constants.%.baa]
// CHECK:STDOUT:       %self.param: @tuple.type.as.Count.impl.N.%tuple.type (%tuple.type.56f) = value_param call_param0
// CHECK:STDOUT:       %.loc10_15.1: type = splice_block %Self.ref [symbolic = %tuple.type (constants.%tuple.type.56f)] {
// CHECK:STDOUT:         %.loc10_15.2: type = specific_constant @tuple.type.as.Count.impl.%.loc9_43.2, @tuple.type.as.Count.impl(constants.%arity, constants.%T) [symbolic = %tuple.type (constants.%tuple.type.56f)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc10_15.2 [symbolic = %tuple.type (constants.%tuple.type.56f)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @tuple.type.as.Count.impl.N.%tuple.type (%tuple.type.56f) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:       %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %tuple.type.as.Count.impl.Twice.decl: @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.Twice.type (%tuple.type.as.Count.impl.Twice.type) = fn_decl @tuple.type.as.Count.impl.Twice [symbolic = @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.Twice (constants.%tuple.type.as.Count.impl.Twice)] {
// CHECK:STDOUT:       %self.param_patt.loc11_12.1: @tuple.type.as.Count.impl.Twice.%pattern_type (%pattern_type.931) = value_param_pattern [symbolic = %self.param_patt.loc11_12.2 (constants.%self.param_patt.582)]
// CHECK:STDOUT:       %self.patt.loc11_12.1: @tuple.type.as.Count.impl.Twice.%pattern_type (%pattern_type.931) = wrapper_binding_pattern self, %self.param_patt.loc11_12.1 [symbolic = %self.patt.loc11_12.2 (constants.%self.patt.ef4)]
// CHECK:STDOUT:       %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:       %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %.loc11_21: Core.Form = init_form %i64 [concrete = constants.%.baa]
// CHECK:STDOUT:       %self.param: @tuple.type.as.Count.impl.Twice.%tuple.type (%tuple.type.56f) = value_param call_param0
// CHECK:STDOUT:       %.loc11_12.1: type = splice_block %Self.ref [symbolic = %tuple.type (constants.%tuple.type.56f)] {
// CHECK:STDOUT:         %.loc11_12.2: type = specific_constant @tuple.type.as.Count.impl.%.loc9_43.2, @tuple.type.as.Count.impl(constants.%arity, constants.%T) [symbolic = %tuple.type (constants.%tuple.type.56f)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc11_12.2 [symbolic = %tuple.type (constants.%tuple.type.56f)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @tuple.type.as.Count.impl.Twice.%tuple.type (%tuple.type.56f) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:       %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Count.impl_witness_table = impl_witness_table (%tuple.type.as.Count.impl.N.decl, %tuple.type.as.Count.impl.Twice.decl), @tuple.type.as.Count.impl [concrete]
// CHECK:STDOUT:     %Count.impl_witness.loc9_54.1: <witness> = impl_witness %Count.impl_witness_table, @tuple.type.as.Count.impl(constants.%arity, constants.%T) [symbolic = %Count.impl_witness.loc9_54.2 (constants.%Count.impl_witness)]
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .N = %tuple.type.as.Count.impl.N.decl
// CHECK:STDOUT:     .Twice = %tuple.type.as.Count.impl.Twice.decl
// CHECK:STDOUT:     .Count = <poisoned>
// CHECK:STDOUT:     extend %Count.ref
// CHECK:STDOUT:     witness = %Count.impl_witness.loc9_54.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @tuple.type.as.Count.impl.N(@tuple.type.as.Count.impl.%arity.loc9_14.2: Core.IntLiteral, @tuple.type.as.Count.impl.%T.loc9_24.2: @tuple.type.as.Count.impl.%pack_type.loc9_24 (%pack_type.c59)) {
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc10_15.1: type = pack_type type, %arity [symbolic = %pack_type.loc10_15.1 (constants.%pack_type.c59)]
// CHECK:STDOUT:   %T: @tuple.type.as.Count.impl.N.%pack_type.loc10_15.1 (%pack_type.c59) = symbolic_binding T, 1 [symbolic = %T (constants.%T)]
// CHECK:STDOUT:   %pack_type.loc10_15.2: type = pack_type %T, %arity [symbolic = %pack_type.loc10_15.2 (constants.%pack_type.0ba)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%pack_type.loc10_15.2) [symbolic = %tuple.type (constants.%tuple.type.56f)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %tuple.type [symbolic = %pattern_type (constants.%pattern_type.931)]
// CHECK:STDOUT:   %self.param_patt.loc10_15.2: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.931) = value_param_pattern [symbolic = %self.param_patt.loc10_15.2 (constants.%self.param_patt.582)]
// CHECK:STDOUT:   %self.patt.loc10_15.2: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.931) = wrapper_binding_pattern self, %self.param_patt.loc10_15.2 [symbolic = %self.patt.loc10_15.2 (constants.%self.patt.ef4)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type [symbolic = %require_complete (constants.%require_complete.c21)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @tuple.type.as.Count.impl.N.%tuple.type (%tuple.type.56f)) -> out %return.param: %i64 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:     %impl.elem0: %.ba3 = impl_witness_access constants.%ImplicitAs.impl_witness.402, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.605]
// CHECK:STDOUT:     %bound_method.loc10_38.1: <bound method> = bound_method %int_7, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc10_38.2: <bound method> = bound_method %int_7, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i64 = call %bound_method.loc10_38.2(%int_7) [concrete = constants.%int_7.240]
// CHECK:STDOUT:     %.loc10_38: init %i64 = converted %int_7, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_7.240]
// CHECK:STDOUT:     return %.loc10_38
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @tuple.type.as.Count.impl.Twice(@tuple.type.as.Count.impl.%arity.loc9_14.2: Core.IntLiteral, @tuple.type.as.Count.impl.%T.loc9_24.2: @tuple.type.as.Count.impl.%pack_type.loc9_24 (%pack_type.c59)) {
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc11_12.1: type = pack_type type, %arity [symbolic = %pack_type.loc11_12.1 (constants.%pack_type.c59)]
// CHECK:STDOUT:   %T: @tuple.type.as.Count.impl.Twice.%pack_type.loc11_12.1 (%pack_type.c59) = symbolic_binding T, 1 [symbolic = %T (constants.%T)]
// CHECK:STDOUT:   %pack_type.loc11_12.2: type = pack_type %T, %arity [symbolic = %pack_type.loc11_12.2 (constants.%pack_type.0ba)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%pack_type.loc11_12.2) [symbolic = %tuple.type (constants.%tuple.type.56f)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %tuple.type [symbolic = %pattern_type (constants.%pattern_type.931)]
// CHECK:STDOUT:   %self.param_patt.loc11_12.2: @tuple.type.as.Count.impl.Twice.%pattern_type (%pattern_type.931) = value_param_pattern [symbolic = %self.param_patt.loc11_12.2 (constants.%self.param_patt.582)]
// CHECK:STDOUT:   %self.patt.loc11_12.2: @tuple.type.as.Count.impl.Twice.%pattern_type (%pattern_type.931) = wrapper_binding_pattern self, %self.param_patt.loc11_12.2 [symbolic = %self.patt.loc11_12.2 (constants.%self.patt.ef4)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type [symbolic = %require_complete (constants.%require_complete.c21)]
// CHECK:STDOUT:   %Count.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type, @Count [symbolic = %Count.lookup_impl_witness (constants.%Count.lookup_impl_witness)]
// CHECK:STDOUT:   %Count.facet.loc11_38: %Count.type = facet_value %tuple.type, (%Count.lookup_impl_witness) [symbolic = %Count.facet.loc11_38 (constants.%Count.facet.ffe)]
// CHECK:STDOUT:   %Count.WithSelf.N.type: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.loc11_38) [symbolic = %Count.WithSelf.N.type (constants.%Count.WithSelf.N.type.b3e)]
// CHECK:STDOUT:   %.loc11_38: type = fn_type_with_self_type %Count.WithSelf.N.type, %Count.facet.loc11_38 [symbolic = %.loc11_38 (constants.%.ff9)]
// CHECK:STDOUT:   %impl.elem0.loc11_38.2: @tuple.type.as.Count.impl.Twice.%.loc11_38 (%.ff9) = impl_witness_access %Count.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc11_38.2 (constants.%impl.elem0)]
// CHECK:STDOUT:   %specific_impl_fn.loc11_38.2: <specific function> = specific_impl_function %impl.elem0.loc11_38.2, @Count.WithSelf.N(%Count.facet.loc11_38) [symbolic = %specific_impl_fn.loc11_38.2 (constants.%specific_impl_fn)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @tuple.type.as.Count.impl.Twice.%tuple.type (%tuple.type.56f)) -> out %return.param: %i64 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %self.ref: @tuple.type.as.Count.impl.Twice.%tuple.type (%tuple.type.56f) = name_ref self, %self
// CHECK:STDOUT:     %Count.ref: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:     %N.ref: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.5ad]
// CHECK:STDOUT:     %impl.elem0.loc11_38.1: @tuple.type.as.Count.impl.Twice.%.loc11_38 (%.ff9) = impl_witness_access constants.%Count.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc11_38.2 (constants.%impl.elem0)]
// CHECK:STDOUT:     %bound_method.loc11_38: <bound method> = bound_method %self.ref, %impl.elem0.loc11_38.1
// CHECK:STDOUT:     %Count.facet.loc11_49.1: %Count.type = facet_value constants.%tuple.type.56f, (constants.%Count.lookup_impl_witness) [symbolic = %Count.facet.loc11_38 (constants.%Count.facet.ffe)]
// CHECK:STDOUT:     %.loc11_49.1: %Count.type = converted constants.%tuple.type.56f, %Count.facet.loc11_49.1 [symbolic = %Count.facet.loc11_38 (constants.%Count.facet.ffe)]
// CHECK:STDOUT:     %Count.facet.loc11_49.2: %Count.type = facet_value constants.%tuple.type.56f, (constants.%Count.lookup_impl_witness) [symbolic = %Count.facet.loc11_38 (constants.%Count.facet.ffe)]
// CHECK:STDOUT:     %.loc11_49.2: %Count.type = converted constants.%tuple.type.56f, %Count.facet.loc11_49.2 [symbolic = %Count.facet.loc11_38 (constants.%Count.facet.ffe)]
// CHECK:STDOUT:     %specific_impl_fn.loc11_38.1: <specific function> = specific_impl_function %impl.elem0.loc11_38.1, @Count.WithSelf.N(constants.%Count.facet.ffe) [symbolic = %specific_impl_fn.loc11_38.2 (constants.%specific_impl_fn)]
// CHECK:STDOUT:     %bound_method.loc11_49: <bound method> = bound_method %self.ref, %specific_impl_fn.loc11_38.1
// CHECK:STDOUT:     %Count.WithSelf.N.call: init %i64 = call %bound_method.loc11_49(%self.ref)
// CHECK:STDOUT:     return %Count.WithSelf.N.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl(constants.%arity, constants.%T) {
// CHECK:STDOUT:   %arity.patt.loc9_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc9_14.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc9_24 => constants.%pack_type.c59
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.649
// CHECK:STDOUT:   %T.patt.loc9_24.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc9_24.1 => constants.%T
// CHECK:STDOUT:   %.loc9_14.2 => constants.%.208
// CHECK:STDOUT:   %.loc9_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc9_37.2 => constants.%.501
// CHECK:STDOUT:   %tuple.type.loc9_43.1 => constants.%tuple.type.f4f
// CHECK:STDOUT:   %tuple => constants.%tuple
// CHECK:STDOUT:   %pack_type.loc9_43 => constants.%pack_type.0ba
// CHECK:STDOUT:   %tuple.type.loc9_43.2 => constants.%tuple.type.56f
// CHECK:STDOUT:   %.loc9_54 => constants.%.0f6
// CHECK:STDOUT:   %Count.impl_witness.loc9_54.2 => constants.%Count.impl_witness
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type => constants.%tuple.type.as.Count.impl.N.type
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N => constants.%tuple.type.as.Count.impl.N
// CHECK:STDOUT:   %tuple.type.as.Count.impl.Twice.type => constants.%tuple.type.as.Count.impl.Twice.type
// CHECK:STDOUT:   %tuple.type.as.Count.impl.Twice => constants.%tuple.type.as.Count.impl.Twice
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl.N(constants.%arity, constants.%T) {
// CHECK:STDOUT:   %arity => constants.%arity
// CHECK:STDOUT:   %pack_type.loc10_15.1 => constants.%pack_type.c59
// CHECK:STDOUT:   %T => constants.%T
// CHECK:STDOUT:   %pack_type.loc10_15.2 => constants.%pack_type.0ba
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.56f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.931
// CHECK:STDOUT:   %self.param_patt.loc10_15.2 => constants.%self.param_patt.582
// CHECK:STDOUT:   %self.patt.loc10_15.2 => constants.%self.patt.ef4
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl.Twice(constants.%arity, constants.%T) {
// CHECK:STDOUT:   %arity => constants.%arity
// CHECK:STDOUT:   %pack_type.loc11_12.1 => constants.%pack_type.c59
// CHECK:STDOUT:   %T => constants.%T
// CHECK:STDOUT:   %pack_type.loc11_12.2 => constants.%pack_type.0ba
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.56f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.931
// CHECK:STDOUT:   %self.param_patt.loc11_12.2 => constants.%self.param_patt.582
// CHECK:STDOUT:   %self.patt.loc11_12.2 => constants.%self.patt.ef4
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- use.carbon = $use
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %tuple.type.2df: type = tuple_type (%i64, bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.type: type = facet_type <@Count> [concrete]
// CHECK:STDOUT:   %Self: %Count.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %Count.WithSelf.N.type.7dc: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Self) [symbolic]
// CHECK:STDOUT:   %Count.WithSelf.N.8ac: %Count.WithSelf.N.type.7dc = struct_value () [symbolic]
// CHECK:STDOUT:   %Count.assoc_type: type = assoc_entity_type @Count [concrete]
// CHECK:STDOUT:   %assoc0: %Count.assoc_type = assoc_entity element0, imports.%Main.import_ref.36e [concrete]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.c59: type = pack_type type, %arity [symbolic]
// CHECK:STDOUT:   %T: %pack_type.c59 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.d3e: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%arity, %T) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.d36: %tuple.type.as.Count.impl.N.type.d3e = struct_value () [symbolic]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %pack_type.dba: type = pack_type type, %int_3 [concrete]
// CHECK:STDOUT:   %.4bd: %pack_type.dba = pack_value (%i64, bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.0ef: <witness> = impl_witness imports.%Count.impl_witness_table, @tuple.type.as.Count.impl(%int_3, %.4bd) [concrete]
// CHECK:STDOUT:   %Count.facet: %Count.type = facet_value %tuple.type.2df, (%Count.impl_witness.0ef) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.231: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet) [concrete]
// CHECK:STDOUT:   %.d09: type = fn_type_with_self_type %Count.WithSelf.N.type.231, %Count.facet [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.5cd: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%int_3, %.4bd) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.f93: %tuple.type.as.Count.impl.N.type.5cd = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn: <specific function> = specific_function %tuple.type.as.Count.impl.N.f93, @tuple.type.as.Count.impl.N(%int_3, %.4bd) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Count: type = import_ref Main//lib, Count, loaded [concrete = constants.%Count.type]
// CHECK:STDOUT:   %Main.import_ref.dee: %Count.assoc_type = import_ref Main//lib, loc4_20, loaded [concrete = constants.%assoc0]
// CHECK:STDOUT:   %Main.import_ref.36e: @Count.WithSelf.%Count.WithSelf.N.type (%Count.WithSelf.N.type.7dc) = import_ref Main//lib, loc4_20, loaded [symbolic = @Count.WithSelf.%Count.WithSelf.N (constants.%Count.WithSelf.N.8ac)]
// CHECK:STDOUT:   %Main.import_ref.208: @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.N.type (%tuple.type.as.Count.impl.N.type.d3e) = import_ref Main//lib, loc8_28, loaded [symbolic = @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.N (constants.%tuple.type.as.Count.impl.N.d36)]
// CHECK:STDOUT:   %Count.impl_witness_table = impl_witness_table (%Main.import_ref.208), @tuple.type.as.Count.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%t.param: %tuple.type.2df) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %t.ref: %tuple.type.2df = name_ref t, %t
// CHECK:STDOUT:   %Count.ref: type = name_ref Count, imports.%Main.Count [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref: %Count.assoc_type = name_ref N, imports.%Main.import_ref.dee [concrete = constants.%assoc0]
// CHECK:STDOUT:   %impl.elem0: %.d09 = impl_witness_access constants.%Count.impl_witness.0ef, element0 [concrete = constants.%tuple.type.as.Count.impl.N.f93]
// CHECK:STDOUT:   %bound_method.loc7_11: <bound method> = bound_method %t.ref, %impl.elem0
// CHECK:STDOUT:   %int_3.loc7_22.1: Core.IntLiteral = int_value 3 [concrete = constants.%int_3]
// CHECK:STDOUT:   %.loc7_22.1: %pack_type.dba = pack_value (constants.%i64, bool, constants.%i64) [concrete = constants.%.4bd]
// CHECK:STDOUT:   %int_3.loc7_22.2: Core.IntLiteral = int_value 3 [concrete = constants.%int_3]
// CHECK:STDOUT:   %.loc7_22.2: %pack_type.dba = pack_value (constants.%i64, bool, constants.%i64) [concrete = constants.%.4bd]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @tuple.type.as.Count.impl.N(constants.%int_3, constants.%.4bd) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_22: <bound method> = bound_method %t.ref, %specific_fn
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call: init %i64 = call %bound_method.loc7_22(%t.ref)
// CHECK:STDOUT:   return %tuple.type.as.Count.impl.N.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- rank.carbon = $rank
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Add.type: type = fn_type @Add [concrete]
// CHECK:STDOUT:   %Add: %Add.type = struct_value () [concrete]
// CHECK:STDOUT:   %Count.type: type = facet_type <@Count> [concrete]
// CHECK:STDOUT:   %Count.assoc_type: type = assoc_entity_type @Count [concrete]
// CHECK:STDOUT:   %assoc0.5ad: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %tuple.type.0ea: type = tuple_type (%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.2df: type = tuple_type (%i64, bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.b73: <witness> = impl_witness @T.as.Count.impl.%Count.impl_witness_table, @T.as.Count.impl(%i64) [concrete]
// CHECK:STDOUT:   %Count.facet.e4d: %Count.type = facet_value %i64, (%Count.impl_witness.b73) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.2d8: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.e4d) [concrete]
// CHECK:STDOUT:   %.f9d: type = fn_type_with_self_type %Count.WithSelf.N.type.2d8, %Count.facet.e4d [concrete]
// CHECK:STDOUT:   %T.as.Count.impl.N.type.984: type = fn_type @T.as.Count.impl.N, @T.as.Count.impl(%i64) [concrete]
// CHECK:STDOUT:   %T.as.Count.impl.N.827: %T.as.Count.impl.N.type.984 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as.Count.impl.N.specific_fn: <specific function> = specific_function %T.as.Count.impl.N.827, @T.as.Count.impl.N(%i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.b58: <witness> = impl_witness @tuple.type.as.Count.impl.48b.%Count.impl_witness_table, @tuple.type.as.Count.impl.48b(%i64, bool) [concrete]
// CHECK:STDOUT:   %Count.facet.9a7: %Count.type = facet_value %tuple.type.0ea, (%Count.impl_witness.b58) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.4bf: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.9a7) [concrete]
// CHECK:STDOUT:   %.bb2: type = fn_type_with_self_type %Count.WithSelf.N.type.4bf, %Count.facet.9a7 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.bc3: type = fn_type @tuple.type.as.Count.impl.N.loc18, @tuple.type.as.Count.impl.48b(%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.758: %tuple.type.as.Count.impl.N.type.bc3 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.fb6: <specific function> = specific_function %tuple.type.as.Count.impl.N.758, @tuple.type.as.Count.impl.N.loc18(%i64, bool) [concrete]
// CHECK:STDOUT:   %pack_type.dba: type = pack_type type, %int_3.1ba [concrete]
// CHECK:STDOUT:   %.4bd: %pack_type.dba = pack_value (%i64, bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.e43: <witness> = impl_witness @tuple.type.as.Count.impl.00a.%Count.impl_witness_table, @tuple.type.as.Count.impl.00a(%int_3.1ba, %.4bd) [concrete]
// CHECK:STDOUT:   %Count.facet.1bf: %Count.type = facet_value %tuple.type.2df, (%Count.impl_witness.e43) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.8f9: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.1bf) [concrete]
// CHECK:STDOUT:   %.573: type = fn_type_with_self_type %Count.WithSelf.N.type.8f9, %Count.facet.1bf [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.7a6: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.00a(%int_3.1ba, %.4bd) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.b66: %tuple.type.as.Count.impl.N.type.7a6 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.58e: <specific function> = specific_function %tuple.type.as.Count.impl.N.b66, @tuple.type.as.Count.impl.N.loc14(%int_3.1ba, %.4bd) [concrete]
// CHECK:STDOUT:   %pack_type.258: type = pack_type type, %int_0 [concrete]
// CHECK:STDOUT:   %.942: %pack_type.258 = pack_value () [concrete]
// CHECK:STDOUT:   %Count.impl_witness.34b: <witness> = impl_witness @tuple.type.as.Count.impl.00a.%Count.impl_witness_table, @tuple.type.as.Count.impl.00a(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %Count.facet.5fd: %Count.type = facet_value %empty_tuple.type, (%Count.impl_witness.34b) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.b29: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.5fd) [concrete]
// CHECK:STDOUT:   %.25f: type = fn_type_with_self_type %Count.WithSelf.N.type.b29, %Count.facet.5fd [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.e4b: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.00a(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.f63: %tuple.type.as.Count.impl.N.type.e4b = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.d99: <specific function> = specific_function %tuple.type.as.Count.impl.N.f63, @tuple.type.as.Count.impl.N.loc14(%int_0, %.942) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%x.param: %i64, %p.param: %tuple.type.0ea, %t.param: %tuple.type.2df, %e.param: %empty_tuple.type) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Add.ref.loc23_10: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %Add.ref.loc23_14: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %Add.ref.loc23_18: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %x.ref: %i64 = name_ref x, %x
// CHECK:STDOUT:   %Count.ref.loc23_25: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc23_30: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.5ad]
// CHECK:STDOUT:   %impl.elem0.loc23_23: %.f9d = impl_witness_access constants.%Count.impl_witness.b73, element0 [concrete = constants.%T.as.Count.impl.N.827]
// CHECK:STDOUT:   %bound_method.loc23_23: <bound method> = bound_method %x.ref, %impl.elem0.loc23_23
// CHECK:STDOUT:   %specific_fn.loc23_23: <specific function> = specific_function %impl.elem0.loc23_23, @T.as.Count.impl.N(constants.%i64) [concrete = constants.%T.as.Count.impl.N.specific_fn]
// CHECK:STDOUT:   %bound_method.loc23_34: <bound method> = bound_method %x.ref, %specific_fn.loc23_23
// CHECK:STDOUT:   %T.as.Count.impl.N.call: init %i64 = call %bound_method.loc23_34(%x.ref)
// CHECK:STDOUT:   %p.ref: %tuple.type.0ea = name_ref p, %p
// CHECK:STDOUT:   %Count.ref.loc23_40: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc23_45: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.5ad]
// CHECK:STDOUT:   %impl.elem0.loc23_38: %.bb2 = impl_witness_access constants.%Count.impl_witness.b58, element0 [concrete = constants.%tuple.type.as.Count.impl.N.758]
// CHECK:STDOUT:   %bound_method.loc23_38: <bound method> = bound_method %p.ref, %impl.elem0.loc23_38
// CHECK:STDOUT:   %specific_fn.loc23_38: <specific function> = specific_function %impl.elem0.loc23_38, @tuple.type.as.Count.impl.N.loc18(constants.%i64, bool) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.fb6]
// CHECK:STDOUT:   %bound_method.loc23_49: <bound method> = bound_method %p.ref, %specific_fn.loc23_38
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc23_49: init %i64 = call %bound_method.loc23_49(%p.ref)
// CHECK:STDOUT:   %.loc23_34.1: %i64 = value_of_initializer %T.as.Count.impl.N.call
// CHECK:STDOUT:   %.loc23_34.2: %i64 = converted %T.as.Count.impl.N.call, %.loc23_34.1
// CHECK:STDOUT:   %.loc23_49.1: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc23_49
// CHECK:STDOUT:   %.loc23_49.2: %i64 = converted %tuple.type.as.Count.impl.N.call.loc23_49, %.loc23_49.1
// CHECK:STDOUT:   %Add.call.loc23_50: init %i64 = call %Add.ref.loc23_18(%.loc23_34.2, %.loc23_49.2)
// CHECK:STDOUT:   %t.ref: %tuple.type.2df = name_ref t, %t
// CHECK:STDOUT:   %Count.ref.loc23_56: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc23_61: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.5ad]
// CHECK:STDOUT:   %impl.elem0.loc23_54: %.573 = impl_witness_access constants.%Count.impl_witness.e43, element0 [concrete = constants.%tuple.type.as.Count.impl.N.b66]
// CHECK:STDOUT:   %bound_method.loc23_54: <bound method> = bound_method %t.ref, %impl.elem0.loc23_54
// CHECK:STDOUT:   %int_3.loc23_65.1: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %.loc23_65.1: %pack_type.dba = pack_value (constants.%i64, bool, constants.%i64) [concrete = constants.%.4bd]
// CHECK:STDOUT:   %int_3.loc23_65.2: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %.loc23_65.2: %pack_type.dba = pack_value (constants.%i64, bool, constants.%i64) [concrete = constants.%.4bd]
// CHECK:STDOUT:   %specific_fn.loc23_54: <specific function> = specific_function %impl.elem0.loc23_54, @tuple.type.as.Count.impl.N.loc14(constants.%int_3.1ba, constants.%.4bd) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.58e]
// CHECK:STDOUT:   %bound_method.loc23_65: <bound method> = bound_method %t.ref, %specific_fn.loc23_54
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc23_65: init %i64 = call %bound_method.loc23_65(%t.ref)
// CHECK:STDOUT:   %.loc23_50.1: %i64 = value_of_initializer %Add.call.loc23_50
// CHECK:STDOUT:   %.loc23_50.2: %i64 = converted %Add.call.loc23_50, %.loc23_50.1
// CHECK:STDOUT:   %.loc23_65.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc23_65
// CHECK:STDOUT:   %.loc23_65.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc23_65, %.loc23_65.3
// CHECK:STDOUT:   %Add.call.loc23_66: init %i64 = call %Add.ref.loc23_14(%.loc23_50.2, %.loc23_65.4)
// CHECK:STDOUT:   %e.ref: %empty_tuple.type = name_ref e, %e
// CHECK:STDOUT:   %Count.ref.loc24: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc24: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.5ad]
// CHECK:STDOUT:   %impl.elem0.loc24: %.25f = impl_witness_access constants.%Count.impl_witness.34b, element0 [concrete = constants.%tuple.type.as.Count.impl.N.f63]
// CHECK:STDOUT:   %bound_method.loc24_15: <bound method> = bound_method %e.ref, %impl.elem0.loc24
// CHECK:STDOUT:   %int_0.loc24_26.1: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc24_26.1: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %int_0.loc24_26.2: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc24_26.2: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %specific_fn.loc24: <specific function> = specific_function %impl.elem0.loc24, @tuple.type.as.Count.impl.N.loc14(constants.%int_0, constants.%.942) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.d99]
// CHECK:STDOUT:   %bound_method.loc24_26: <bound method> = bound_method %e.ref, %specific_fn.loc24
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc24: init %i64 = call %bound_method.loc24_26(%e.ref)
// CHECK:STDOUT:   %.loc23_66.1: %i64 = value_of_initializer %Add.call.loc23_66
// CHECK:STDOUT:   %.loc23_66.2: %i64 = converted %Add.call.loc23_66, %.loc23_66.1
// CHECK:STDOUT:   %.loc24_26.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc24
// CHECK:STDOUT:   %.loc24_26.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc24, %.loc24_26.3
// CHECK:STDOUT:   %Add.call.loc24: init %i64 = call %Add.ref.loc23_10(%.loc23_66.2, %.loc24_26.4)
// CHECK:STDOUT:   return %Add.call.loc24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- rank_reversed.carbon = $rank_reversed
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Add.type: type = fn_type @Add [concrete]
// CHECK:STDOUT:   %Add: %Add.type = struct_value () [concrete]
// CHECK:STDOUT:   %Count.type: type = facet_type <@Count> [concrete]
// CHECK:STDOUT:   %Count.assoc_type: type = assoc_entity_type @Count [concrete]
// CHECK:STDOUT:   %assoc0.5ad: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %tuple.type.0ea: type = tuple_type (%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.2df: type = tuple_type (%i64, bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.b73: <witness> = impl_witness @T.as.Count.impl.%Count.impl_witness_table, @T.as.Count.impl(%i64) [concrete]
// CHECK:STDOUT:   %Count.facet.e4d: %Count.type = facet_value %i64, (%Count.impl_witness.b73) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.2d8: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.e4d) [concrete]
// CHECK:STDOUT:   %.f9d: type = fn_type_with_self_type %Count.WithSelf.N.type.2d8, %Count.facet.e4d [concrete]
// CHECK:STDOUT:   %T.as.Count.impl.N.type.984: type = fn_type @T.as.Count.impl.N, @T.as.Count.impl(%i64) [concrete]
// CHECK:STDOUT:   %T.as.Count.impl.N.827: %T.as.Count.impl.N.type.984 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as.Count.impl.N.specific_fn: <specific function> = specific_function %T.as.Count.impl.N.827, @T.as.Count.impl.N(%i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.b58: <witness> = impl_witness @tuple.type.as.Count.impl.48b.%Count.impl_witness_table, @tuple.type.as.Count.impl.48b(%i64, bool) [concrete]
// CHECK:STDOUT:   %Count.facet.9a7: %Count.type = facet_value %tuple.type.0ea, (%Count.impl_witness.b58) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.4bf: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.9a7) [concrete]
// CHECK:STDOUT:   %.bb2: type = fn_type_with_self_type %Count.WithSelf.N.type.4bf, %Count.facet.9a7 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.bc3: type = fn_type @tuple.type.as.Count.impl.N.loc10, @tuple.type.as.Count.impl.48b(%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.758: %tuple.type.as.Count.impl.N.type.bc3 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.fb6: <specific function> = specific_function %tuple.type.as.Count.impl.N.758, @tuple.type.as.Count.impl.N.loc10(%i64, bool) [concrete]
// CHECK:STDOUT:   %pack_type.dba: type = pack_type type, %int_3.1ba [concrete]
// CHECK:STDOUT:   %.4bd: %pack_type.dba = pack_value (%i64, bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.e43: <witness> = impl_witness @tuple.type.as.Count.impl.00a.%Count.impl_witness_table, @tuple.type.as.Count.impl.00a(%int_3.1ba, %.4bd) [concrete]
// CHECK:STDOUT:   %Count.facet.1bf: %Count.type = facet_value %tuple.type.2df, (%Count.impl_witness.e43) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.8f9: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.1bf) [concrete]
// CHECK:STDOUT:   %.573: type = fn_type_with_self_type %Count.WithSelf.N.type.8f9, %Count.facet.1bf [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.7a6: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.00a(%int_3.1ba, %.4bd) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.b66: %tuple.type.as.Count.impl.N.type.7a6 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.58e: <specific function> = specific_function %tuple.type.as.Count.impl.N.b66, @tuple.type.as.Count.impl.N.loc14(%int_3.1ba, %.4bd) [concrete]
// CHECK:STDOUT:   %pack_type.258: type = pack_type type, %int_0 [concrete]
// CHECK:STDOUT:   %.942: %pack_type.258 = pack_value () [concrete]
// CHECK:STDOUT:   %Count.impl_witness.34b: <witness> = impl_witness @tuple.type.as.Count.impl.00a.%Count.impl_witness_table, @tuple.type.as.Count.impl.00a(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %Count.facet.5fd: %Count.type = facet_value %empty_tuple.type, (%Count.impl_witness.34b) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.b29: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.5fd) [concrete]
// CHECK:STDOUT:   %.25f: type = fn_type_with_self_type %Count.WithSelf.N.type.b29, %Count.facet.5fd [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.e4b: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.00a(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.f63: %tuple.type.as.Count.impl.N.type.e4b = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.d99: <specific function> = specific_function %tuple.type.as.Count.impl.N.f63, @tuple.type.as.Count.impl.N.loc14(%int_0, %.942) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%x.param: %i64, %p.param: %tuple.type.0ea, %t.param: %tuple.type.2df, %e.param: %empty_tuple.type) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Add.ref.loc23_10: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %Add.ref.loc23_14: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %Add.ref.loc23_18: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %x.ref: %i64 = name_ref x, %x
// CHECK:STDOUT:   %Count.ref.loc23_25: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc23_30: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.5ad]
// CHECK:STDOUT:   %impl.elem0.loc23_23: %.f9d = impl_witness_access constants.%Count.impl_witness.b73, element0 [concrete = constants.%T.as.Count.impl.N.827]
// CHECK:STDOUT:   %bound_method.loc23_23: <bound method> = bound_method %x.ref, %impl.elem0.loc23_23
// CHECK:STDOUT:   %specific_fn.loc23_23: <specific function> = specific_function %impl.elem0.loc23_23, @T.as.Count.impl.N(constants.%i64) [concrete = constants.%T.as.Count.impl.N.specific_fn]
// CHECK:STDOUT:   %bound_method.loc23_34: <bound method> = bound_method %x.ref, %specific_fn.loc23_23
// CHECK:STDOUT:   %T.as.Count.impl.N.call: init %i64 = call %bound_method.loc23_34(%x.ref)
// CHECK:STDOUT:   %p.ref: %tuple.type.0ea = name_ref p, %p
// CHECK:STDOUT:   %Count.ref.loc23_40: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc23_45: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.5ad]
// CHECK:STDOUT:   %impl.elem0.loc23_38: %.bb2 = impl_witness_access constants.%Count.impl_witness.b58, element0 [concrete = constants.%tuple.type.as.Count.impl.N.758]
// CHECK:STDOUT:   %bound_method.loc23_38: <bound method> = bound_method %p.ref, %impl.elem0.loc23_38
// CHECK:STDOUT:   %specific_fn.loc23_38: <specific function> = specific_function %impl.elem0.loc23_38, @tuple.type.as.Count.impl.N.loc10(constants.%i64, bool) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.fb6]
// CHECK:STDOUT:   %bound_method.loc23_49: <bound method> = bound_method %p.ref, %specific_fn.loc23_38
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc23_49: init %i64 = call %bound_method.loc23_49(%p.ref)
// CHECK:STDOUT:   %.loc23_34.1: %i64 = value_of_initializer %T.as.Count.impl.N.call
// CHECK:STDOUT:   %.loc23_34.2: %i64 = converted %T.as.Count.impl.N.call, %.loc23_34.1
// CHECK:STDOUT:   %.loc23_49.1: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc23_49
// CHECK:STDOUT:   %.loc23_49.2: %i64 = converted %tuple.type.as.Count.impl.N.call.loc23_49, %.loc23_49.1
// CHECK:STDOUT:   %Add.call.loc23_50: init %i64 = call %Add.ref.loc23_18(%.loc23_34.2, %.loc23_49.2)
// CHECK:STDOUT:   %t.ref: %tuple.type.2df = name_ref t, %t
// CHECK:STDOUT:   %Count.ref.loc23_56: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc23_61: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.5ad]
// CHECK:STDOUT:   %impl.elem0.loc23_54: %.573 = impl_witness_access constants.%Count.impl_witness.e43, element0 [concrete = constants.%tuple.type.as.Count.impl.N.b66]
// CHECK:STDOUT:   %bound_method.loc23_54: <bound method> = bound_method %t.ref, %impl.elem0.loc23_54
// CHECK:STDOUT:   %int_3.loc23_65.1: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %.loc23_65.1: %pack_type.dba = pack_value (constants.%i64, bool, constants.%i64) [concrete = constants.%.4bd]
// CHECK:STDOUT:   %int_3.loc23_65.2: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %.loc23_65.2: %pack_type.dba = pack_value (constants.%i64, bool, constants.%i64) [concrete = constants.%.4bd]
// CHECK:STDOUT:   %specific_fn.loc23_54: <specific function> = specific_function %impl.elem0.loc23_54, @tuple.type.as.Count.impl.N.loc14(constants.%int_3.1ba, constants.%.4bd) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.58e]
// CHECK:STDOUT:   %bound_method.loc23_65: <bound method> = bound_method %t.ref, %specific_fn.loc23_54
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc23_65: init %i64 = call %bound_method.loc23_65(%t.ref)
// CHECK:STDOUT:   %.loc23_50.1: %i64 = value_of_initializer %Add.call.loc23_50
// CHECK:STDOUT:   %.loc23_50.2: %i64 = converted %Add.call.loc23_50, %.loc23_50.1
// CHECK:STDOUT:   %.loc23_65.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc23_65
// CHECK:STDOUT:   %.loc23_65.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc23_65, %.loc23_65.3
// CHECK:STDOUT:   %Add.call.loc23_66: init %i64 = call %Add.ref.loc23_14(%.loc23_50.2, %.loc23_65.4)
// CHECK:STDOUT:   %e.ref: %empty_tuple.type = name_ref e, %e
// CHECK:STDOUT:   %Count.ref.loc24: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc24: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.5ad]
// CHECK:STDOUT:   %impl.elem0.loc24: %.25f = impl_witness_access constants.%Count.impl_witness.34b, element0 [concrete = constants.%tuple.type.as.Count.impl.N.f63]
// CHECK:STDOUT:   %bound_method.loc24_15: <bound method> = bound_method %e.ref, %impl.elem0.loc24
// CHECK:STDOUT:   %int_0.loc24_26.1: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc24_26.1: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %int_0.loc24_26.2: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc24_26.2: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %specific_fn.loc24: <specific function> = specific_function %impl.elem0.loc24, @tuple.type.as.Count.impl.N.loc14(constants.%int_0, constants.%.942) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.d99]
// CHECK:STDOUT:   %bound_method.loc24_26: <bound method> = bound_method %e.ref, %specific_fn.loc24
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc24: init %i64 = call %bound_method.loc24_26(%e.ref)
// CHECK:STDOUT:   %.loc23_66.1: %i64 = value_of_initializer %Add.call.loc23_66
// CHECK:STDOUT:   %.loc23_66.2: %i64 = converted %Add.call.loc23_66, %.loc23_66.1
// CHECK:STDOUT:   %.loc24_26.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc24
// CHECK:STDOUT:   %.loc24_26.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc24, %.loc24_26.3
// CHECK:STDOUT:   %Add.call.loc24: init %i64 = call %Add.ref.loc23_10(%.loc23_66.2, %.loc24_26.4)
// CHECK:STDOUT:   return %Add.call.loc24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- rank_elements_after.carbon = $rank_elements_after
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Add.type: type = fn_type @Add [concrete]
// CHECK:STDOUT:   %Add: %Add.type = struct_value () [concrete]
// CHECK:STDOUT:   %Count.type: type = facet_type <@Count> [concrete]
// CHECK:STDOUT:   %Count.assoc_type: type = assoc_entity_type @Count [concrete]
// CHECK:STDOUT:   %assoc0.5ad: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %tuple.type.0ea: type = tuple_type (%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.adc: type = tuple_type (bool, %i64) [concrete]
// CHECK:STDOUT:   %tuple.type.bc0: type = tuple_type (bool) [concrete]
// CHECK:STDOUT:   %pack_type.150: type = pack_type type, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %.879: %pack_type.150 = pack_value (%i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.b1f: <witness> = impl_witness @tuple.type.as.Count.impl.c03.%Count.impl_witness_table, @tuple.type.as.Count.impl.c03(%int_1.5b8, %.879) [concrete]
// CHECK:STDOUT:   %Count.facet.aea: %Count.type = facet_value %tuple.type.0ea, (%Count.impl_witness.b1f) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.814: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.aea) [concrete]
// CHECK:STDOUT:   %.153: type = fn_type_with_self_type %Count.WithSelf.N.type.814, %Count.facet.aea [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.c3d: type = fn_type @tuple.type.as.Count.impl.N.loc10, @tuple.type.as.Count.impl.c03(%int_1.5b8, %.879) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.770: %tuple.type.as.Count.impl.N.type.c3d = struct_value () [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.74f: <specific function> = specific_function %tuple.type.as.Count.impl.N.770, @tuple.type.as.Count.impl.N.loc10(%int_1.5b8, %.879) [concrete]
// CHECK:STDOUT:   %pack_type.b7f: type = pack_type type, %int_2.ecc [concrete]
// CHECK:STDOUT:   %.037: %pack_type.b7f = pack_value (bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.5ae: <witness> = impl_witness @tuple.type.as.Count.impl.00a.%Count.impl_witness_table, @tuple.type.as.Count.impl.00a(%int_2.ecc, %.037) [concrete]
// CHECK:STDOUT:   %Count.facet.0c6: %Count.type = facet_value %tuple.type.adc, (%Count.impl_witness.5ae) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.6ea: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.0c6) [concrete]
// CHECK:STDOUT:   %.733: type = fn_type_with_self_type %Count.WithSelf.N.type.6ea, %Count.facet.0c6 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.123: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.00a(%int_2.ecc, %.037) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.c4f: %tuple.type.as.Count.impl.N.type.123 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.531: <specific function> = specific_function %tuple.type.as.Count.impl.N.c4f, @tuple.type.as.Count.impl.N.loc14(%int_2.ecc, %.037) [concrete]
// CHECK:STDOUT:   %pack_type.258: type = pack_type type, %int_0 [concrete]
// CHECK:STDOUT:   %.942: %pack_type.258 = pack_value () [concrete]
// CHECK:STDOUT:   %Count.impl_witness.60c: <witness> = impl_witness @tuple.type.as.Count.impl.c03.%Count.impl_witness_table, @tuple.type.as.Count.impl.c03(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %Count.facet.a00: %Count.type = facet_value %tuple.type.bc0, (%Count.impl_witness.60c) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.ff4: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.a00) [concrete]
// CHECK:STDOUT:   %.870: type = fn_type_with_self_type %Count.WithSelf.N.type.ff4, %Count.facet.a00 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.a10: type = fn_type @tuple.type.as.Count.impl.N.loc10, @tuple.type.as.Count.impl.c03(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.a83: %tuple.type.as.Count.impl.N.type.a10 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.6d8: <specific function> = specific_function %tuple.type.as.Count.impl.N.a83, @tuple.type.as.Count.impl.N.loc10(%int_0, %.942) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%a.param: %tuple.type.0ea, %b.param: %tuple.type.adc, %c.param: %tuple.type.bc0) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Add.ref.loc19_10: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %Add.ref.loc19_14: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %a.ref: %tuple.type.0ea = name_ref a, %a
// CHECK:STDOUT:   %Count.ref.loc19_21: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc19_26: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.5ad]
// CHECK:STDOUT:   %impl.elem0.loc19_19: %.153 = impl_witness_access constants.%Count.impl_witness.b1f, element0 [concrete = constants.%tuple.type.as.Count.impl.N.770]
// CHECK:STDOUT:   %bound_method.loc19_19: <bound method> = bound_method %a.ref, %impl.elem0.loc19_19
// CHECK:STDOUT:   %int_1.loc19_30.1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc19_30.1: %pack_type.150 = pack_value (constants.%i64) [concrete = constants.%.879]
// CHECK:STDOUT:   %int_1.loc19_30.2: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc19_30.2: %pack_type.150 = pack_value (constants.%i64) [concrete = constants.%.879]
// CHECK:STDOUT:   %specific_fn.loc19_19: <specific function> = specific_function %impl.elem0.loc19_19, @tuple.type.as.Count.impl.N.loc10(constants.%int_1.5b8, constants.%.879) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.74f]
// CHECK:STDOUT:   %bound_method.loc19_30: <bound method> = bound_method %a.ref, %specific_fn.loc19_19
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc19_30: init %i64 = call %bound_method.loc19_30(%a.ref)
// CHECK:STDOUT:   %b.ref: %tuple.type.adc = name_ref b, %b
// CHECK:STDOUT:   %Count.ref.loc19_36: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc19_41: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.5ad]
// CHECK:STDOUT:   %impl.elem0.loc19_34: %.733 = impl_witness_access constants.%Count.impl_witness.5ae, element0 [concrete = constants.%tuple.type.as.Count.impl.N.c4f]
// CHECK:STDOUT:   %bound_method.loc19_34: <bound method> = bound_method %b.ref, %impl.elem0.loc19_34
// CHECK:STDOUT:   %int_2.loc19_45.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc19_45.1: %pack_type.b7f = pack_value (bool, constants.%i64) [concrete = constants.%.037]
// CHECK:STDOUT:   %int_2.loc19_45.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc19_45.2: %pack_type.b7f = pack_value (bool, constants.%i64) [concrete = constants.%.037]
// CHECK:STDOUT:   %specific_fn.loc19_34: <specific function> = specific_function %impl.elem0.loc19_34, @tuple.type.as.Count.impl.N.loc14(constants.%int_2.ecc, constants.%.037) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.531]
// CHECK:STDOUT:   %bound_method.loc19_45: <bound method> = bound_method %b.ref, %specific_fn.loc19_34
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc19_45: init %i64 = call %bound_method.loc19_45(%b.ref)
// CHECK:STDOUT:   %.loc19_30.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc19_30
// CHECK:STDOUT:   %.loc19_30.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc19_30, %.loc19_30.3
// CHECK:STDOUT:   %.loc19_45.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc19_45
// CHECK:STDOUT:   %.loc19_45.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc19_45, %.loc19_45.3
// CHECK:STDOUT:   %Add.call.loc19_46: init %i64 = call %Add.ref.loc19_14(%.loc19_30.4, %.loc19_45.4)
// CHECK:STDOUT:   %c.ref: %tuple.type.bc0 = name_ref c, %c
// CHECK:STDOUT:   %Count.ref.loc19_52: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc19_57: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.5ad]
// CHECK:STDOUT:   %impl.elem0.loc19_50: %.870 = impl_witness_access constants.%Count.impl_witness.60c, element0 [concrete = constants.%tuple.type.as.Count.impl.N.a83]
// CHECK:STDOUT:   %bound_method.loc19_50: <bound method> = bound_method %c.ref, %impl.elem0.loc19_50
// CHECK:STDOUT:   %int_0.loc19_61.1: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc19_61.1: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %int_0.loc19_61.2: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc19_61.2: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %specific_fn.loc19_50: <specific function> = specific_function %impl.elem0.loc19_50, @tuple.type.as.Count.impl.N.loc10(constants.%int_0, constants.%.942) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.6d8]
// CHECK:STDOUT:   %bound_method.loc19_61: <bound method> = bound_method %c.ref, %specific_fn.loc19_50
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc19_61: init %i64 = call %bound_method.loc19_61(%c.ref)
// CHECK:STDOUT:   %.loc19_46.1: %i64 = value_of_initializer %Add.call.loc19_46
// CHECK:STDOUT:   %.loc19_46.2: %i64 = converted %Add.call.loc19_46, %.loc19_46.1
// CHECK:STDOUT:   %.loc19_61.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc19_61
// CHECK:STDOUT:   %.loc19_61.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc19_61, %.loc19_61.3
// CHECK:STDOUT:   %Add.call.loc19_62: init %i64 = call %Add.ref.loc19_10(%.loc19_46.2, %.loc19_61.4)
// CHECK:STDOUT:   return %Add.call.loc19_62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- rank_elements_after_reversed.carbon = $rank_elements_after_reversed
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Add.type: type = fn_type @Add [concrete]
// CHECK:STDOUT:   %Add: %Add.type = struct_value () [concrete]
// CHECK:STDOUT:   %Count.type: type = facet_type <@Count> [concrete]
// CHECK:STDOUT:   %Count.assoc_type: type = assoc_entity_type @Count [concrete]
// CHECK:STDOUT:   %assoc0.5ad: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %tuple.type.0ea: type = tuple_type (%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.adc: type = tuple_type (bool, %i64) [concrete]
// CHECK:STDOUT:   %tuple.type.bc0: type = tuple_type (bool) [concrete]
// CHECK:STDOUT:   %pack_type.150: type = pack_type type, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %.879: %pack_type.150 = pack_value (%i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.b1f: <witness> = impl_witness @tuple.type.as.Count.impl.c03.%Count.impl_witness_table, @tuple.type.as.Count.impl.c03(%int_1.5b8, %.879) [concrete]
// CHECK:STDOUT:   %Count.facet.aea: %Count.type = facet_value %tuple.type.0ea, (%Count.impl_witness.b1f) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.814: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.aea) [concrete]
// CHECK:STDOUT:   %.153: type = fn_type_with_self_type %Count.WithSelf.N.type.814, %Count.facet.aea [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.c3d: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.c03(%int_1.5b8, %.879) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.770: %tuple.type.as.Count.impl.N.type.c3d = struct_value () [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.74f: <specific function> = specific_function %tuple.type.as.Count.impl.N.770, @tuple.type.as.Count.impl.N.loc14(%int_1.5b8, %.879) [concrete]
// CHECK:STDOUT:   %pack_type.b7f: type = pack_type type, %int_2.ecc [concrete]
// CHECK:STDOUT:   %.037: %pack_type.b7f = pack_value (bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.5ae: <witness> = impl_witness @tuple.type.as.Count.impl.00a.%Count.impl_witness_table, @tuple.type.as.Count.impl.00a(%int_2.ecc, %.037) [concrete]
// CHECK:STDOUT:   %Count.facet.0c6: %Count.type = facet_value %tuple.type.adc, (%Count.impl_witness.5ae) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.6ea: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.0c6) [concrete]
// CHECK:STDOUT:   %.733: type = fn_type_with_self_type %Count.WithSelf.N.type.6ea, %Count.facet.0c6 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.123: type = fn_type @tuple.type.as.Count.impl.N.loc10, @tuple.type.as.Count.impl.00a(%int_2.ecc, %.037) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.c4f: %tuple.type.as.Count.impl.N.type.123 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.531: <specific function> = specific_function %tuple.type.as.Count.impl.N.c4f, @tuple.type.as.Count.impl.N.loc10(%int_2.ecc, %.037) [concrete]
// CHECK:STDOUT:   %pack_type.258: type = pack_type type, %int_0 [concrete]
// CHECK:STDOUT:   %.942: %pack_type.258 = pack_value () [concrete]
// CHECK:STDOUT:   %Count.impl_witness.60c: <witness> = impl_witness @tuple.type.as.Count.impl.c03.%Count.impl_witness_table, @tuple.type.as.Count.impl.c03(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %Count.facet.a00: %Count.type = facet_value %tuple.type.bc0, (%Count.impl_witness.60c) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.ff4: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.a00) [concrete]
// CHECK:STDOUT:   %.870: type = fn_type_with_self_type %Count.WithSelf.N.type.ff4, %Count.facet.a00 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.a10: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.c03(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.a83: %tuple.type.as.Count.impl.N.type.a10 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.6d8: <specific function> = specific_function %tuple.type.as.Count.impl.N.a83, @tuple.type.as.Count.impl.N.loc14(%int_0, %.942) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%a.param: %tuple.type.0ea, %b.param: %tuple.type.adc, %c.param: %tuple.type.bc0) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Add.ref.loc19_10: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %Add.ref.loc19_14: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %a.ref: %tuple.type.0ea = name_ref a, %a
// CHECK:STDOUT:   %Count.ref.loc19_21: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc19_26: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.5ad]
// CHECK:STDOUT:   %impl.elem0.loc19_19: %.153 = impl_witness_access constants.%Count.impl_witness.b1f, element0 [concrete = constants.%tuple.type.as.Count.impl.N.770]
// CHECK:STDOUT:   %bound_method.loc19_19: <bound method> = bound_method %a.ref, %impl.elem0.loc19_19
// CHECK:STDOUT:   %int_1.loc19_30.1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc19_30.1: %pack_type.150 = pack_value (constants.%i64) [concrete = constants.%.879]
// CHECK:STDOUT:   %int_1.loc19_30.2: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc19_30.2: %pack_type.150 = pack_value (constants.%i64) [concrete = constants.%.879]
// CHECK:STDOUT:   %specific_fn.loc19_19: <specific function> = specific_function %impl.elem0.loc19_19, @tuple.type.as.Count.impl.N.loc14(constants.%int_1.5b8, constants.%.879) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.74f]
// CHECK:STDOUT:   %bound_method.loc19_30: <bound method> = bound_method %a.ref, %specific_fn.loc19_19
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc19_30: init %i64 = call %bound_method.loc19_30(%a.ref)
// CHECK:STDOUT:   %b.ref: %tuple.type.adc = name_ref b, %b
// CHECK:STDOUT:   %Count.ref.loc19_36: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc19_41: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.5ad]
// CHECK:STDOUT:   %impl.elem0.loc19_34: %.733 = impl_witness_access constants.%Count.impl_witness.5ae, element0 [concrete = constants.%tuple.type.as.Count.impl.N.c4f]
// CHECK:STDOUT:   %bound_method.loc19_34: <bound method> = bound_method %b.ref, %impl.elem0.loc19_34
// CHECK:STDOUT:   %int_2.loc19_45.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc19_45.1: %pack_type.b7f = pack_value (bool, constants.%i64) [concrete = constants.%.037]
// CHECK:STDOUT:   %int_2.loc19_45.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc19_45.2: %pack_type.b7f = pack_value (bool, constants.%i64) [concrete = constants.%.037]
// CHECK:STDOUT:   %specific_fn.loc19_34: <specific function> = specific_function %impl.elem0.loc19_34, @tuple.type.as.Count.impl.N.loc10(constants.%int_2.ecc, constants.%.037) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.531]
// CHECK:STDOUT:   %bound_method.loc19_45: <bound method> = bound_method %b.ref, %specific_fn.loc19_34
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc19_45: init %i64 = call %bound_method.loc19_45(%b.ref)
// CHECK:STDOUT:   %.loc19_30.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc19_30
// CHECK:STDOUT:   %.loc19_30.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc19_30, %.loc19_30.3
// CHECK:STDOUT:   %.loc19_45.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc19_45
// CHECK:STDOUT:   %.loc19_45.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc19_45, %.loc19_45.3
// CHECK:STDOUT:   %Add.call.loc19_46: init %i64 = call %Add.ref.loc19_14(%.loc19_30.4, %.loc19_45.4)
// CHECK:STDOUT:   %c.ref: %tuple.type.bc0 = name_ref c, %c
// CHECK:STDOUT:   %Count.ref.loc19_52: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc19_57: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.5ad]
// CHECK:STDOUT:   %impl.elem0.loc19_50: %.870 = impl_witness_access constants.%Count.impl_witness.60c, element0 [concrete = constants.%tuple.type.as.Count.impl.N.a83]
// CHECK:STDOUT:   %bound_method.loc19_50: <bound method> = bound_method %c.ref, %impl.elem0.loc19_50
// CHECK:STDOUT:   %int_0.loc19_61.1: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc19_61.1: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %int_0.loc19_61.2: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc19_61.2: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %specific_fn.loc19_50: <specific function> = specific_function %impl.elem0.loc19_50, @tuple.type.as.Count.impl.N.loc14(constants.%int_0, constants.%.942) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.6d8]
// CHECK:STDOUT:   %bound_method.loc19_61: <bound method> = bound_method %c.ref, %specific_fn.loc19_50
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc19_61: init %i64 = call %bound_method.loc19_61(%c.ref)
// CHECK:STDOUT:   %.loc19_46.1: %i64 = value_of_initializer %Add.call.loc19_46
// CHECK:STDOUT:   %.loc19_46.2: %i64 = converted %Add.call.loc19_46, %.loc19_46.1
// CHECK:STDOUT:   %.loc19_61.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc19_61
// CHECK:STDOUT:   %.loc19_61.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc19_61, %.loc19_61.3
// CHECK:STDOUT:   %Add.call.loc19_62: init %i64 = call %Add.ref.loc19_10(%.loc19_46.2, %.loc19_61.4)
// CHECK:STDOUT:   return %Add.call.loc19_62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- body_expansion.carbon = $body_expansion
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasN.type: type = facet_type <@HasN> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %HasN.assoc_type: type = assoc_entity_type @HasN [concrete]
// CHECK:STDOUT:   %assoc0.042: %HasN.assoc_type = assoc_entity element0, @HasN.WithSelf.%N [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.402: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.402) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.203: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.ba3: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.203, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.605: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65 = struct_value () [concrete]
// CHECK:STDOUT:   %.baa: Core.Form = init_form %i64 [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %return.param_patt.e00: %pattern_type.c0e = out_param_pattern [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.605, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %HasN.impl_witness.545: <witness> = impl_witness @i64.as.HasN.impl.%HasN.impl_witness_table [concrete]
// CHECK:STDOUT:   %HasN.facet.cb9: %HasN.type = facet_value %i64, (%HasN.impl_witness.545) [concrete]
// CHECK:STDOUT:   %HasN.impl_witness.6bc: <witness> = impl_witness @bool.as.HasN.impl.%HasN.impl_witness_table [concrete]
// CHECK:STDOUT:   %HasN.facet.cee: %HasN.type = facet_value bool, (%HasN.impl_witness.6bc) [concrete]
// CHECK:STDOUT:   %Sum.type: type = facet_type <@Sum> [concrete]
// CHECK:STDOUT:   %return.patt.e8c: %pattern_type.c0e = return_slot_pattern %return.param_patt.e00, %i64 [concrete]
// CHECK:STDOUT:   %Add.type: type = fn_type @Add [concrete]
// CHECK:STDOUT:   %Add: %Add.type = struct_value () [concrete]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.c8b: type = pack_type %HasN.type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.ea6: type = pattern_type %pack_type.c8b [symbolic]
// CHECK:STDOUT:   %T.patt.d30: %pattern_type.ea6 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.a3e: %pack_type.c8b = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.194: %pattern_type.ea6 = pack_expansion_pattern %T.patt.d30, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.788: %HasN.type = pack_element %T.a3e, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.44e: type = tuple_type (%pack_type.c8b) [symbolic]
// CHECK:STDOUT:   %tuple.dc5: %tuple.type.44e = tuple_value (%T.a3e) [symbolic]
// CHECK:STDOUT:   %pack_type.f02: type = pack_type %T.a3e, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.6a6: type = tuple_type (%pack_type.f02) [symbolic]
// CHECK:STDOUT:   %.0d4: <witness> = impl_self_witness %tuple.type.6a6, @Sum [symbolic]
// CHECK:STDOUT:   %Sum.impl_witness.c18: <witness> = impl_witness @tuple.type.as.Sum.impl.%Sum.impl_witness_table, @tuple.type.as.Sum.impl(%arity, %T.a3e) [symbolic]
// CHECK:STDOUT:   %pattern_type.571: type = pattern_type %tuple.type.6a6 [symbolic]
// CHECK:STDOUT:   %self.param_patt.912: %pattern_type.571 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.357: %pattern_type.571 = wrapper_binding_pattern self, %self.param_patt.912 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.type.864: type = fn_type @tuple.type.as.Sum.impl.Get, @tuple.type.as.Sum.impl(%arity, %T.a3e) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.a4f: %tuple.type.as.Sum.impl.Get.type.864 = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.cd2: <witness> = require_complete_type %tuple.type.6a6 [symbolic]
// CHECK:STDOUT:   %s.patt: %pattern_type.c0e = ref_binding_pattern s [concrete]
// CHECK:STDOUT:   %s.var_patt: %pattern_type.c0e = var_pattern %s.patt [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.cb0: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.605 [concrete]
// CHECK:STDOUT:   %bound_method.e0f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %as_type.6ec: type = facet_access_type %.788 [symbolic]
// CHECK:STDOUT:   %HasN.lookup_impl_witness.687: <witness> = lookup_impl_witness %.788, @HasN [symbolic]
// CHECK:STDOUT:   %impl.elem0.d88: %i64 = impl_witness_access %HasN.lookup_impl_witness.687, element0 [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.30c: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i64, (%Copy.impl_witness.30c) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.742: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.b04: type = fn_type_with_self_type %Copy.WithSelf.Op.type.742, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.991: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.51b: %Int.as.Copy.impl.Op.type.991 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.51b, @Int.as.Copy.impl.Op(%int_64) [concrete]
// CHECK:STDOUT:   %tuple.type.2df: type = tuple_type (%i64, bool, %i64) [concrete]
// CHECK:STDOUT:   %pattern_type.df3: type = pattern_type %tuple.type.2df [concrete]
// CHECK:STDOUT:   %pack_type.9ad: type = pack_type %HasN.type, %int_3.1ba [concrete]
// CHECK:STDOUT:   %.85b: %pack_type.9ad = pack_value (%HasN.facet.cb9, %HasN.facet.cee, %HasN.facet.cb9) [concrete]
// CHECK:STDOUT:   %pattern_type.bac: type = pattern_type %pack_type.9ad [concrete]
// CHECK:STDOUT:   %T.patt.ec7: %pattern_type.bac = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.6bf: %pattern_type.bac = pack_expansion_pattern %T.patt.ec7, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4eb: %HasN.type = pack_element %.85b, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.d67: type = tuple_type (%HasN.type, %HasN.type, %HasN.type) [concrete]
// CHECK:STDOUT:   %tuple.c14: %tuple.type.d67 = tuple_value (%HasN.facet.cb9, %HasN.facet.cee, %HasN.facet.cb9) [concrete]
// CHECK:STDOUT:   %pack_type.d34: type = pack_type %.85b, %int_3.1ba [concrete]
// CHECK:STDOUT:   %.709: <witness> = impl_self_witness %tuple.type.2df, @Sum [symbolic_self]
// CHECK:STDOUT:   %Sum.impl_witness.871: <witness> = impl_witness @tuple.type.as.Sum.impl.%Sum.impl_witness_table, @tuple.type.as.Sum.impl(%int_3.1ba, %.85b) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.type.6ae: type = fn_type @tuple.type.as.Sum.impl.Get, @tuple.type.as.Sum.impl(%int_3.1ba, %.85b) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.51d: %tuple.type.as.Sum.impl.Get.type.6ae = struct_value () [concrete]
// CHECK:STDOUT:   %self.param_patt.c66: %pattern_type.df3 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.94a: %pattern_type.df3 = wrapper_binding_pattern self, %self.param_patt.c66 [concrete]
// CHECK:STDOUT:   %complete_type.88d: <witness> = complete_type_witness %tuple.type.2df [concrete]
// CHECK:STDOUT:   %as_type.69b: type = facet_access_type %.4eb [symbolic]
// CHECK:STDOUT:   %HasN.lookup_impl_witness.fd9: <witness> = lookup_impl_witness %.4eb, @HasN [symbolic]
// CHECK:STDOUT:   %impl.elem0.9a1: %i64 = impl_witness_access %HasN.lookup_impl_witness.fd9, element0 [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @tuple.type.as.Sum.impl [concrete] {
// CHECK:STDOUT:     %arity.patt.loc16_14.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc16_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc16_24.1: @tuple.type.as.Sum.impl.%pattern_type (%pattern_type.ea6) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc16_24.2 (constants.%T.patt.d30)]
// CHECK:STDOUT:     %.loc16_14.1: @tuple.type.as.Sum.impl.%pattern_type (%pattern_type.ea6) = pack_expansion_pattern %T.patt.loc16_24.1, %arity.patt.loc16_14.1 [symbolic = %.loc16_14.2 (constants.%.194)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc16_43.1: @tuple.type.as.Sum.impl.%tuple.type.loc16_43.1 (%tuple.type.44e) = tuple_literal (constants.%T.a3e) [symbolic = %tuple (constants.%tuple.dc5)]
// CHECK:STDOUT:     %.loc16_43.2: type = converted %.loc16_43.1, constants.%tuple.type.6a6 [symbolic = %tuple.type.loc16_43.2 (constants.%tuple.type.6a6)]
// CHECK:STDOUT:     %Sum.ref: type = name_ref Sum, file.%Sum.decl [concrete = constants.%Sum.type]
// CHECK:STDOUT:     %arity.loc16_14.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc16_14.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc16_26: type = splice_block %HasN.ref [concrete = constants.%HasN.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %HasN.ref: type = name_ref HasN, file.%HasN.decl [concrete = constants.%HasN.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc16_24.2: @tuple.type.as.Sum.impl.%pack_type.loc16_24 (%pack_type.c8b) = symbolic_binding T, 1 [symbolic = %T.loc16_24.1 (constants.%T.a3e)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc16: <witness> = impl_self_witness @tuple.type.as.Sum.impl.%.loc16_43.2, @Sum [symbolic = @tuple.type.as.Sum.impl.%.loc16_52 (constants.%.0d4)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic impl @tuple.type.as.Sum.impl(%arity.loc16_14.2: Core.IntLiteral, %T.loc16_24.2: @tuple.type.as.Sum.impl.%pack_type.loc16_24 (%pack_type.c8b)) {
// CHECK:STDOUT:   %arity.patt.loc16_14.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc16_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc16_14.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc16_14.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc16_24: type = pack_type constants.%HasN.type, %arity.loc16_14.1 [symbolic = %pack_type.loc16_24 (constants.%pack_type.c8b)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %pack_type.loc16_24 [symbolic = %pattern_type (constants.%pattern_type.ea6)]
// CHECK:STDOUT:   %T.patt.loc16_24.2: @tuple.type.as.Sum.impl.%pattern_type (%pattern_type.ea6) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc16_24.2 (constants.%T.patt.d30)]
// CHECK:STDOUT:   %T.loc16_24.1: @tuple.type.as.Sum.impl.%pack_type.loc16_24 (%pack_type.c8b) = symbolic_binding T, 1 [symbolic = %T.loc16_24.1 (constants.%T.a3e)]
// CHECK:STDOUT:   %.loc16_14.2: @tuple.type.as.Sum.impl.%pattern_type (%pattern_type.ea6) = pack_expansion_pattern %T.patt.loc16_24.2, %arity.patt.loc16_14.2 [symbolic = %.loc16_14.2 (constants.%.194)]
// CHECK:STDOUT:   %.loc16_37.1: Core.IntLiteral = pack_index [symbolic = %.loc16_37.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc16_37.2: %HasN.type = pack_element %T.loc16_24.1, %.loc16_37.1 [symbolic = %.loc16_37.2 (constants.%.788)]
// CHECK:STDOUT:   %tuple.type.loc16_43.1: type = tuple_type (%pack_type.loc16_24) [symbolic = %tuple.type.loc16_43.1 (constants.%tuple.type.44e)]
// CHECK:STDOUT:   %tuple: @tuple.type.as.Sum.impl.%tuple.type.loc16_43.1 (%tuple.type.44e) = tuple_value (%T.loc16_24.1) [symbolic = %tuple (constants.%tuple.dc5)]
// CHECK:STDOUT:   %pack_type.loc16_43: type = pack_type %T.loc16_24.1, %arity.loc16_14.1 [symbolic = %pack_type.loc16_43 (constants.%pack_type.f02)]
// CHECK:STDOUT:   %tuple.type.loc16_43.2: type = tuple_type (%pack_type.loc16_43) [symbolic = %tuple.type.loc16_43.2 (constants.%tuple.type.6a6)]
// CHECK:STDOUT:   %.loc16_52: <witness> = impl_self_witness %tuple.type.loc16_43.2, @Sum [symbolic = %.loc16_52 (constants.%.0d4)]
// CHECK:STDOUT:   %Sum.impl_witness.loc16_52.2: <witness> = impl_witness %Sum.impl_witness_table, @tuple.type.as.Sum.impl(%arity.loc16_14.1, %T.loc16_24.1) [symbolic = %Sum.impl_witness.loc16_52.2 (constants.%Sum.impl_witness.c18)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.type: type = fn_type @tuple.type.as.Sum.impl.Get, @tuple.type.as.Sum.impl(%arity.loc16_14.1, %T.loc16_24.1) [symbolic = %tuple.type.as.Sum.impl.Get.type (constants.%tuple.type.as.Sum.impl.Get.type.864)]
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get: @tuple.type.as.Sum.impl.%tuple.type.as.Sum.impl.Get.type (%tuple.type.as.Sum.impl.Get.type.864) = struct_value () [symbolic = %tuple.type.as.Sum.impl.Get (constants.%tuple.type.as.Sum.impl.Get.a4f)]
// CHECK:STDOUT:
// CHECK:STDOUT:   impl: %.loc16_43.2 as %Sum.ref {
// CHECK:STDOUT:     %tuple.type.as.Sum.impl.Get.decl: @tuple.type.as.Sum.impl.%tuple.type.as.Sum.impl.Get.type (%tuple.type.as.Sum.impl.Get.type.864) = fn_decl @tuple.type.as.Sum.impl.Get [symbolic = @tuple.type.as.Sum.impl.%tuple.type.as.Sum.impl.Get (constants.%tuple.type.as.Sum.impl.Get.a4f)] {
// CHECK:STDOUT:       %self.param_patt.loc17_17.1: @tuple.type.as.Sum.impl.Get.%pattern_type (%pattern_type.571) = value_param_pattern [symbolic = %self.param_patt.loc17_17.2 (constants.%self.param_patt.912)]
// CHECK:STDOUT:       %self.patt.loc17_17.1: @tuple.type.as.Sum.impl.Get.%pattern_type (%pattern_type.571) = wrapper_binding_pattern self, %self.param_patt.loc17_17.1 [symbolic = %self.patt.loc17_17.2 (constants.%self.patt.357)]
// CHECK:STDOUT:       %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:       %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64.loc17 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %i64.loc17: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %.loc17_26: Core.Form = init_form %i64.loc17 [concrete = constants.%.baa]
// CHECK:STDOUT:       %self.param: @tuple.type.as.Sum.impl.Get.%tuple.type (%tuple.type.6a6) = value_param call_param0
// CHECK:STDOUT:       %.loc17_17.1: type = splice_block %Self.ref [symbolic = %tuple.type (constants.%tuple.type.6a6)] {
// CHECK:STDOUT:         %.loc17_17.2: type = specific_constant @tuple.type.as.Sum.impl.%.loc16_43.2, @tuple.type.as.Sum.impl(constants.%arity, constants.%T.a3e) [symbolic = %tuple.type (constants.%tuple.type.6a6)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc17_17.2 [symbolic = %tuple.type (constants.%tuple.type.6a6)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @tuple.type.as.Sum.impl.Get.%tuple.type (%tuple.type.6a6) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:       %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Sum.impl_witness_table = impl_witness_table (%tuple.type.as.Sum.impl.Get.decl), @tuple.type.as.Sum.impl [concrete]
// CHECK:STDOUT:     %Sum.impl_witness.loc16_52.1: <witness> = impl_witness %Sum.impl_witness_table, @tuple.type.as.Sum.impl(constants.%arity, constants.%T.a3e) [symbolic = %Sum.impl_witness.loc16_52.2 (constants.%Sum.impl_witness.c18)]
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Get = %tuple.type.as.Sum.impl.Get.decl
// CHECK:STDOUT:     .Add = <poisoned>
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     extend %Sum.ref
// CHECK:STDOUT:     witness = %Sum.impl_witness.loc16_52.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @tuple.type.as.Sum.impl.Get(@tuple.type.as.Sum.impl.%arity.loc16_14.2: Core.IntLiteral, @tuple.type.as.Sum.impl.%T.loc16_24.2: @tuple.type.as.Sum.impl.%pack_type.loc16_24 (%pack_type.c8b)) {
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc17_17.1: type = pack_type constants.%HasN.type, %arity [symbolic = %pack_type.loc17_17.1 (constants.%pack_type.c8b)]
// CHECK:STDOUT:   %T: @tuple.type.as.Sum.impl.Get.%pack_type.loc17_17.1 (%pack_type.c8b) = symbolic_binding T, 1 [symbolic = %T (constants.%T.a3e)]
// CHECK:STDOUT:   %pack_type.loc17_17.2: type = pack_type %T, %arity [symbolic = %pack_type.loc17_17.2 (constants.%pack_type.f02)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%pack_type.loc17_17.2) [symbolic = %tuple.type (constants.%tuple.type.6a6)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %tuple.type [symbolic = %pattern_type (constants.%pattern_type.571)]
// CHECK:STDOUT:   %self.param_patt.loc17_17.2: @tuple.type.as.Sum.impl.Get.%pattern_type (%pattern_type.571) = value_param_pattern [symbolic = %self.param_patt.loc17_17.2 (constants.%self.param_patt.912)]
// CHECK:STDOUT:   %self.patt.loc17_17.2: @tuple.type.as.Sum.impl.Get.%pattern_type (%pattern_type.571) = wrapper_binding_pattern self, %self.param_patt.loc17_17.2 [symbolic = %self.patt.loc17_17.2 (constants.%self.patt.357)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type [symbolic = %require_complete (constants.%require_complete.cd2)]
// CHECK:STDOUT:   %.loc19_21.4: Core.IntLiteral = pack_index [symbolic = %.loc19_21.4 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc19_21.5: %HasN.type = pack_element %T, %.loc19_21.4 [symbolic = %.loc19_21.5 (constants.%.788)]
// CHECK:STDOUT:   %as_type.loc19_28.2: type = facet_access_type %.loc19_21.5 [symbolic = %as_type.loc19_28.2 (constants.%as_type.6ec)]
// CHECK:STDOUT:   %HasN.lookup_impl_witness: <witness> = lookup_impl_witness %.loc19_21.5, @HasN [symbolic = %HasN.lookup_impl_witness (constants.%HasN.lookup_impl_witness.687)]
// CHECK:STDOUT:   %impl.elem0.loc19_28.2: %i64 = impl_witness_access %HasN.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc19_28.2 (constants.%impl.elem0.d88)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @tuple.type.as.Sum.impl.Get.%tuple.type (%tuple.type.6a6)) -> out %return.param: %i64 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %s.var: ref %i64 = var_storage %s.var_patt
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc18: %.ba3 = impl_witness_access constants.%ImplicitAs.impl_witness.402, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.605]
// CHECK:STDOUT:     %bound_method.loc18_5.1: <bound method> = bound_method %int_0, %impl.elem0.loc18 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.cb0]
// CHECK:STDOUT:     %specific_fn.loc18: <specific function> = specific_function %impl.elem0.loc18, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc18_5.2: <bound method> = bound_method %int_0, %specific_fn.loc18 [concrete = constants.%bound_method.e0f]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i64 = call %bound_method.loc18_5.2(%int_0) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:     %.loc18: init %i64 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.b72]
// CHECK:STDOUT:     assign %s.var, %.loc18
// CHECK:STDOUT:     %i64.loc18: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %s: ref %i64 = wrapper_binding s, %s.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %s.patt: %pattern_type.c0e = ref_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:       %s.var_patt: %pattern_type.c0e = var_pattern %s.patt [concrete = constants.%s.var_patt]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc19_5: Core.IntLiteral = specific_constant @tuple.type.as.Sum.impl.%arity.loc16_14.2, @tuple.type.as.Sum.impl(constants.%arity, constants.%T.a3e) [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:     pack_expansion_statement %.loc19_5 {
// CHECK:STDOUT:       %s.ref.loc19_9: ref %i64 = name_ref s, %s
// CHECK:STDOUT:       %Add.ref: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:       %s.ref.loc19_17: ref %i64 = name_ref s, %s
// CHECK:STDOUT:       %.loc19_21.1: @tuple.type.as.Sum.impl.Get.%pack_type.loc17_17.1 (%pack_type.c8b) = specific_constant @tuple.type.as.Sum.impl.%T.loc16_24.2, @tuple.type.as.Sum.impl(constants.%arity, constants.%T.a3e) [symbolic = %T (constants.%T.a3e)]
// CHECK:STDOUT:       %T.ref: @tuple.type.as.Sum.impl.Get.%pack_type.loc17_17.1 (%pack_type.c8b) = name_ref T, %.loc19_21.1 [symbolic = %T (constants.%T.a3e)]
// CHECK:STDOUT:       %.loc19_21.2: Core.IntLiteral = pack_index [symbolic = %.loc19_21.4 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc19_21.3: %HasN.type = pack_element %T.ref, %.loc19_21.2 [symbolic = %.loc19_21.5 (constants.%.788)]
// CHECK:STDOUT:       %as_type.loc19_28.1: type = facet_access_type %.loc19_21.3 [symbolic = %as_type.loc19_28.2 (constants.%as_type.6ec)]
// CHECK:STDOUT:       %.loc19_28: type = converted %.loc19_21.3, %as_type.loc19_28.1 [symbolic = %as_type.loc19_28.2 (constants.%as_type.6ec)]
// CHECK:STDOUT:       %N.ref: %HasN.assoc_type = name_ref N, @N.%assoc0 [concrete = constants.%assoc0.042]
// CHECK:STDOUT:       %impl.elem0.loc19_28.1: %i64 = impl_witness_access constants.%HasN.lookup_impl_witness.687, element0 [symbolic = %impl.elem0.loc19_28.2 (constants.%impl.elem0.d88)]
// CHECK:STDOUT:       %.loc19_17: %i64 = acquire_value %s.ref.loc19_17
// CHECK:STDOUT:       %Add.call: init %i64 = call %Add.ref(%.loc19_17, %impl.elem0.loc19_28.1)
// CHECK:STDOUT:       assign %s.ref.loc19_9, %Add.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %s.ref.loc20: ref %i64 = name_ref s, %s
// CHECK:STDOUT:     %.loc20: %i64 = acquire_value %s.ref.loc20
// CHECK:STDOUT:     %impl.elem0.loc20: %.b04 = impl_witness_access constants.%Copy.impl_witness.30c, element0 [concrete = constants.%Int.as.Copy.impl.Op.51b]
// CHECK:STDOUT:     %bound_method.loc20_12.1: <bound method> = bound_method %.loc20, %impl.elem0.loc20
// CHECK:STDOUT:     %specific_fn.loc20: <specific function> = specific_function %impl.elem0.loc20, @Int.as.Copy.impl.Op(constants.%int_64) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc20_12.2: <bound method> = bound_method %.loc20, %specific_fn.loc20
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i64 = call %bound_method.loc20_12.2(%.loc20)
// CHECK:STDOUT:     return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_5.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_5.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Sum.impl(constants.%arity, constants.%T.a3e) {
// CHECK:STDOUT:   %arity.patt.loc16_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc16_14.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc16_24 => constants.%pack_type.c8b
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.ea6
// CHECK:STDOUT:   %T.patt.loc16_24.2 => constants.%T.patt.d30
// CHECK:STDOUT:   %T.loc16_24.1 => constants.%T.a3e
// CHECK:STDOUT:   %.loc16_14.2 => constants.%.194
// CHECK:STDOUT:   %.loc16_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc16_37.2 => constants.%.788
// CHECK:STDOUT:   %tuple.type.loc16_43.1 => constants.%tuple.type.44e
// CHECK:STDOUT:   %tuple => constants.%tuple.dc5
// CHECK:STDOUT:   %pack_type.loc16_43 => constants.%pack_type.f02
// CHECK:STDOUT:   %tuple.type.loc16_43.2 => constants.%tuple.type.6a6
// CHECK:STDOUT:   %.loc16_52 => constants.%.0d4
// CHECK:STDOUT:   %Sum.impl_witness.loc16_52.2 => constants.%Sum.impl_witness.c18
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.type => constants.%tuple.type.as.Sum.impl.Get.type.864
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get => constants.%tuple.type.as.Sum.impl.Get.a4f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Sum.impl.Get(constants.%arity, constants.%T.a3e) {
// CHECK:STDOUT:   %arity => constants.%arity
// CHECK:STDOUT:   %pack_type.loc17_17.1 => constants.%pack_type.c8b
// CHECK:STDOUT:   %T => constants.%T.a3e
// CHECK:STDOUT:   %pack_type.loc17_17.2 => constants.%pack_type.f02
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.6a6
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.571
// CHECK:STDOUT:   %self.param_patt.loc17_17.2 => constants.%self.param_patt.912
// CHECK:STDOUT:   %self.patt.loc17_17.2 => constants.%self.patt.357
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Sum.impl(constants.%int_3.1ba, constants.%.85b) {
// CHECK:STDOUT:   %arity.patt.loc16_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc16_14.1 => constants.%int_3.1ba
// CHECK:STDOUT:   %pack_type.loc16_24 => constants.%pack_type.9ad
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bac
// CHECK:STDOUT:   %T.patt.loc16_24.2 => constants.%T.patt.ec7
// CHECK:STDOUT:   %T.loc16_24.1 => constants.%.85b
// CHECK:STDOUT:   %.loc16_14.2 => constants.%.6bf
// CHECK:STDOUT:   %.loc16_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc16_37.2 => constants.%.4eb
// CHECK:STDOUT:   %tuple.type.loc16_43.1 => constants.%tuple.type.d67
// CHECK:STDOUT:   %tuple => constants.%tuple.c14
// CHECK:STDOUT:   %pack_type.loc16_43 => constants.%pack_type.d34
// CHECK:STDOUT:   %tuple.type.loc16_43.2 => constants.%tuple.type.2df
// CHECK:STDOUT:   %.loc16_52 => constants.%.709
// CHECK:STDOUT:   %Sum.impl_witness.loc16_52.2 => constants.%Sum.impl_witness.871
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.type => constants.%tuple.type.as.Sum.impl.Get.type.6ae
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get => constants.%tuple.type.as.Sum.impl.Get.51d
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Sum.impl.Get(constants.%int_3.1ba, constants.%.85b) {
// CHECK:STDOUT:   %arity => constants.%int_3.1ba
// CHECK:STDOUT:   %pack_type.loc17_17.1 => constants.%pack_type.9ad
// CHECK:STDOUT:   %T => constants.%.85b
// CHECK:STDOUT:   %pack_type.loc17_17.2 => constants.%pack_type.d34
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.2df
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.df3
// CHECK:STDOUT:   %self.param_patt.loc17_17.2 => constants.%self.param_patt.c66
// CHECK:STDOUT:   %self.patt.loc17_17.2 => constants.%self.patt.94a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.88d
// CHECK:STDOUT:   %.loc19_21.4 => constants.%.4ee
// CHECK:STDOUT:   %.loc19_21.5 => constants.%.4eb
// CHECK:STDOUT:   %as_type.loc19_28.2 => constants.%as_type.69b
// CHECK:STDOUT:   %HasN.lookup_impl_witness => constants.%HasN.lookup_impl_witness.fd9
// CHECK:STDOUT:   %impl.elem0.loc19_28.2 => constants.%impl.elem0.9a1
// CHECK:STDOUT: }
// CHECK:STDOUT:
