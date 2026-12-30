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
// CHECK:STDOUT:   %assoc0.84d: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.601: type = pack_type type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.8bd: type = pattern_type %pack_type.601 [symbolic]
// CHECK:STDOUT:   %T.patt.ad8: %pattern_type.8bd = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.730: %pack_type.601 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.994: %pattern_type.8bd = pack_expansion_pattern %T.patt.ad8, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.3fb: type = pack_element %T.730, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.66f: type = tuple_type (%pack_type.601) [symbolic]
// CHECK:STDOUT:   %tuple.21f: %tuple.type.66f = tuple_value (%T.730) [symbolic]
// CHECK:STDOUT:   %pack_type.fb2: type = pack_type %T.730, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.328: type = tuple_type (%pack_type.fb2) [symbolic]
// CHECK:STDOUT:   %.9c6: <witness> = impl_self_witness %tuple.type.328, @Count [symbolic]
// CHECK:STDOUT:   %Count.impl_witness.802: <witness> = impl_witness @tuple.type.as.Count.impl.%Count.impl_witness_table, @tuple.type.as.Count.impl(%arity, %T.730) [symbolic]
// CHECK:STDOUT:   %pattern_type.ef6: type = pattern_type %tuple.type.328 [symbolic]
// CHECK:STDOUT:   %self.param_patt.c24: %pattern_type.ef6 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.f46: %pattern_type.ef6 = wrapper_binding_pattern self, %self.param_patt.c24 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.5e2: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%arity, %T.730) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.900: %tuple.type.as.Count.impl.N.type.5e2 = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.464: <witness> = require_complete_type %tuple.type.328 [symbolic]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.352: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.352) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6b9: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.b6d: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6b9, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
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
// CHECK:STDOUT:   %T.patt.d4f: %pattern_type.ce9 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.572: %pattern_type.ce9 = pack_expansion_pattern %T.patt.d4f, %arity.patt [symbolic]
// CHECK:STDOUT:   %.e37: type = pack_element %.7aa, %.4ee [symbolic]
// CHECK:STDOUT:   %pack_type.aa2: type = pack_type %.7aa, %int_2 [concrete]
// CHECK:STDOUT:   %.2bb: <witness> = impl_self_witness %tuple.type.0ea, @Count [symbolic_self]
// CHECK:STDOUT:   %Count.impl_witness.313: <witness> = impl_witness @tuple.type.as.Count.impl.%Count.impl_witness_table, @tuple.type.as.Count.impl(%int_2, %.7aa) [concrete]
// CHECK:STDOUT:   %Count.facet.78b: %Count.type = facet_value %tuple.type.0ea, (%Count.impl_witness.313) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.098: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.78b) [concrete]
// CHECK:STDOUT:   %.d5e: type = fn_type_with_self_type %Count.WithSelf.N.type.098, %Count.facet.78b [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.396: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%int_2, %.7aa) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.47c: %tuple.type.as.Count.impl.N.type.396 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %self.param_patt.697: %pattern_type.52a = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.807: %pattern_type.52a = wrapper_binding_pattern self, %self.param_patt.697 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.dc5: <specific function> = specific_function %tuple.type.as.Count.impl.N.47c, @tuple.type.as.Count.impl.N(%int_2, %.7aa) [concrete]
// CHECK:STDOUT:   %pack_type.258: type = pack_type type, %int_0 [concrete]
// CHECK:STDOUT:   %.942: %pack_type.258 = pack_value () [concrete]
// CHECK:STDOUT:   %pattern_type.118: type = pattern_type %pack_type.258 [concrete]
// CHECK:STDOUT:   %T.patt.453: %pattern_type.118 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.c40: %pattern_type.118 = pack_expansion_pattern %T.patt.453, %arity.patt [symbolic]
// CHECK:STDOUT:   %.985: type = pack_element %.942, %.4ee [symbolic]
// CHECK:STDOUT:   %pack_type.487: type = pack_type %.942, %int_0 [concrete]
// CHECK:STDOUT:   %.406: <witness> = impl_self_witness %empty_tuple.type, @Count [symbolic_self]
// CHECK:STDOUT:   %Count.impl_witness.33b: <witness> = impl_witness @tuple.type.as.Count.impl.%Count.impl_witness_table, @tuple.type.as.Count.impl(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %Count.facet.ecd: %Count.type = facet_value %empty_tuple.type, (%Count.impl_witness.33b) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.c1b: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.ecd) [concrete]
// CHECK:STDOUT:   %.5ae: type = fn_type_with_self_type %Count.WithSelf.N.type.c1b, %Count.facet.ecd [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.575: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.51f: %tuple.type.as.Count.impl.N.type.575 = struct_value () [concrete]
// CHECK:STDOUT:   %self.param_patt.154: %pattern_type.cb1 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.462: %pattern_type.cb1 = wrapper_binding_pattern self, %self.param_patt.154 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.2d2: <specific function> = specific_function %tuple.type.as.Count.impl.N.51f, @tuple.type.as.Count.impl.N(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %complete_type.970: <witness> = complete_type_witness %tuple.type.0ea [concrete]
// CHECK:STDOUT:   %complete_type.782: <witness> = complete_type_witness %empty_tuple.type [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @tuple.type.as.Count.impl [concrete] {
// CHECK:STDOUT:     %arity.patt.loc8_14.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc8_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc8_24.1: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.8bd) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc8_24.2 (constants.%T.patt.ad8)]
// CHECK:STDOUT:     %.loc8_14.1: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.8bd) = pack_expansion_pattern %T.patt.loc8_24.1, %arity.patt.loc8_14.1 [symbolic = %.loc8_14.2 (constants.%.994)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc8_43.1: @tuple.type.as.Count.impl.%tuple.type.loc8_43.1 (%tuple.type.66f) = tuple_literal (constants.%T.730) [symbolic = %tuple (constants.%tuple.21f)]
// CHECK:STDOUT:     %.loc8_43.2: type = converted %.loc8_43.1, constants.%tuple.type.328 [symbolic = %tuple.type.loc8_43.2 (constants.%tuple.type.328)]
// CHECK:STDOUT:     %Count.ref: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:     %arity.loc8_14.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc8_14.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc8_26.1: type = splice_block %.loc8_26.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc8_26.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc8_24.2: @tuple.type.as.Count.impl.%pack_type.loc8_24 (%pack_type.601) = symbolic_binding T, 1 [symbolic = %T.loc8_24.1 (constants.%T.730)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc8: <witness> = impl_self_witness @tuple.type.as.Count.impl.%.loc8_43.2, @Count [symbolic = @tuple.type.as.Count.impl.%.loc8_54 (constants.%.9c6)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic impl @tuple.type.as.Count.impl(%arity.loc8_14.2: Core.IntLiteral, %T.loc8_24.2: @tuple.type.as.Count.impl.%pack_type.loc8_24 (%pack_type.601)) {
// CHECK:STDOUT:   %arity.patt.loc8_14.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc8_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc8_14.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc8_14.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc8_24: type = pack_type type, %arity.loc8_14.1 [symbolic = %pack_type.loc8_24 (constants.%pack_type.601)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %pack_type.loc8_24 [symbolic = %pattern_type (constants.%pattern_type.8bd)]
// CHECK:STDOUT:   %T.patt.loc8_24.2: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.8bd) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc8_24.2 (constants.%T.patt.ad8)]
// CHECK:STDOUT:   %T.loc8_24.1: @tuple.type.as.Count.impl.%pack_type.loc8_24 (%pack_type.601) = symbolic_binding T, 1 [symbolic = %T.loc8_24.1 (constants.%T.730)]
// CHECK:STDOUT:   %.loc8_14.2: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.8bd) = pack_expansion_pattern %T.patt.loc8_24.2, %arity.patt.loc8_14.2 [symbolic = %.loc8_14.2 (constants.%.994)]
// CHECK:STDOUT:   %.loc8_37.1: Core.IntLiteral = pack_index [symbolic = %.loc8_37.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc8_37.2: type = pack_element %T.loc8_24.1, %.loc8_37.1 [symbolic = %.loc8_37.2 (constants.%.3fb)]
// CHECK:STDOUT:   %tuple.type.loc8_43.1: type = tuple_type (%pack_type.loc8_24) [symbolic = %tuple.type.loc8_43.1 (constants.%tuple.type.66f)]
// CHECK:STDOUT:   %tuple: @tuple.type.as.Count.impl.%tuple.type.loc8_43.1 (%tuple.type.66f) = tuple_value (%T.loc8_24.1) [symbolic = %tuple (constants.%tuple.21f)]
// CHECK:STDOUT:   %pack_type.loc8_43: type = pack_type %T.loc8_24.1, %arity.loc8_14.1 [symbolic = %pack_type.loc8_43 (constants.%pack_type.fb2)]
// CHECK:STDOUT:   %tuple.type.loc8_43.2: type = tuple_type (%pack_type.loc8_43) [symbolic = %tuple.type.loc8_43.2 (constants.%tuple.type.328)]
// CHECK:STDOUT:   %.loc8_54: <witness> = impl_self_witness %tuple.type.loc8_43.2, @Count [symbolic = %.loc8_54 (constants.%.9c6)]
// CHECK:STDOUT:   %Count.impl_witness.loc8_54.2: <witness> = impl_witness %Count.impl_witness_table, @tuple.type.as.Count.impl(%arity.loc8_14.1, %T.loc8_24.1) [symbolic = %Count.impl_witness.loc8_54.2 (constants.%Count.impl_witness.802)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%arity.loc8_14.1, %T.loc8_24.1) [symbolic = %tuple.type.as.Count.impl.N.type (constants.%tuple.type.as.Count.impl.N.type.5e2)]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N: @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.N.type (%tuple.type.as.Count.impl.N.type.5e2) = struct_value () [symbolic = %tuple.type.as.Count.impl.N (constants.%tuple.type.as.Count.impl.N.900)]
// CHECK:STDOUT:
// CHECK:STDOUT:   impl: %.loc8_43.2 as %Count.ref {
// CHECK:STDOUT:     %tuple.type.as.Count.impl.N.decl: @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.N.type (%tuple.type.as.Count.impl.N.type.5e2) = fn_decl @tuple.type.as.Count.impl.N [symbolic = @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.N (constants.%tuple.type.as.Count.impl.N.900)] {
// CHECK:STDOUT:       %self.param_patt.loc9_15.1: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.ef6) = value_param_pattern [symbolic = %self.param_patt.loc9_15.2 (constants.%self.param_patt.c24)]
// CHECK:STDOUT:       %self.patt.loc9_15.1: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.ef6) = wrapper_binding_pattern self, %self.param_patt.loc9_15.1 [symbolic = %self.patt.loc9_15.2 (constants.%self.patt.f46)]
// CHECK:STDOUT:       %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:       %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %.loc9_24: Core.Form = init_form %i64 [concrete = constants.%.baa]
// CHECK:STDOUT:       %self.param: @tuple.type.as.Count.impl.N.%tuple.type (%tuple.type.328) = value_param call_param0
// CHECK:STDOUT:       %.loc9_15.1: type = splice_block %Self.ref [symbolic = %tuple.type (constants.%tuple.type.328)] {
// CHECK:STDOUT:         %.loc9_15.2: type = specific_constant @tuple.type.as.Count.impl.%.loc8_43.2, @tuple.type.as.Count.impl(constants.%arity, constants.%T.730) [symbolic = %tuple.type (constants.%tuple.type.328)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc9_15.2 [symbolic = %tuple.type (constants.%tuple.type.328)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @tuple.type.as.Count.impl.N.%tuple.type (%tuple.type.328) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:       %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Count.impl_witness_table = impl_witness_table (%tuple.type.as.Count.impl.N.decl), @tuple.type.as.Count.impl [concrete]
// CHECK:STDOUT:     %Count.impl_witness.loc8_54.1: <witness> = impl_witness %Count.impl_witness_table, @tuple.type.as.Count.impl(constants.%arity, constants.%T.730) [symbolic = %Count.impl_witness.loc8_54.2 (constants.%Count.impl_witness.802)]
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .N = %tuple.type.as.Count.impl.N.decl
// CHECK:STDOUT:     extend %Count.ref
// CHECK:STDOUT:     witness = %Count.impl_witness.loc8_54.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @tuple.type.as.Count.impl.N(@tuple.type.as.Count.impl.%arity.loc8_14.2: Core.IntLiteral, @tuple.type.as.Count.impl.%T.loc8_24.2: @tuple.type.as.Count.impl.%pack_type.loc8_24 (%pack_type.601)) {
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc9_15.1: type = pack_type type, %arity [symbolic = %pack_type.loc9_15.1 (constants.%pack_type.601)]
// CHECK:STDOUT:   %T: @tuple.type.as.Count.impl.N.%pack_type.loc9_15.1 (%pack_type.601) = symbolic_binding T, 1 [symbolic = %T (constants.%T.730)]
// CHECK:STDOUT:   %pack_type.loc9_15.2: type = pack_type %T, %arity [symbolic = %pack_type.loc9_15.2 (constants.%pack_type.fb2)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%pack_type.loc9_15.2) [symbolic = %tuple.type (constants.%tuple.type.328)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %tuple.type [symbolic = %pattern_type (constants.%pattern_type.ef6)]
// CHECK:STDOUT:   %self.param_patt.loc9_15.2: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.ef6) = value_param_pattern [symbolic = %self.param_patt.loc9_15.2 (constants.%self.param_patt.c24)]
// CHECK:STDOUT:   %self.patt.loc9_15.2: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.ef6) = wrapper_binding_pattern self, %self.param_patt.loc9_15.2 [symbolic = %self.patt.loc9_15.2 (constants.%self.patt.f46)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type [symbolic = %require_complete (constants.%require_complete.464)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @tuple.type.as.Count.impl.N.%tuple.type (%tuple.type.328)) -> out %return.param: %i64 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:     %impl.elem0: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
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
// CHECK:STDOUT:   %N.ref.loc15: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.84d]
// CHECK:STDOUT:   %impl.elem0.loc15: %.d5e = impl_witness_access constants.%Count.impl_witness.313, element0 [concrete = constants.%tuple.type.as.Count.impl.N.47c]
// CHECK:STDOUT:   %bound_method.loc15_4: <bound method> = bound_method %t.ref, %impl.elem0.loc15
// CHECK:STDOUT:   %int_2.loc15_15.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc15_15.1: %pack_type.b7f = pack_value (constants.%i64, bool) [concrete = constants.%.7aa]
// CHECK:STDOUT:   %int_2.loc15_15.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc15_15.2: %pack_type.b7f = pack_value (constants.%i64, bool) [concrete = constants.%.7aa]
// CHECK:STDOUT:   %specific_fn.loc15: <specific function> = specific_function %impl.elem0.loc15, @tuple.type.as.Count.impl.N(constants.%int_2, constants.%.7aa) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.dc5]
// CHECK:STDOUT:   %bound_method.loc15_15: <bound method> = bound_method %t.ref, %specific_fn.loc15
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc15: init %i64 = call %bound_method.loc15_15(%t.ref)
// CHECK:STDOUT:   %e.ref: %empty_tuple.type = name_ref e, %e
// CHECK:STDOUT:   %Count.ref.loc16: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc16: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.84d]
// CHECK:STDOUT:   %impl.elem0.loc16: %.5ae = impl_witness_access constants.%Count.impl_witness.33b, element0 [concrete = constants.%tuple.type.as.Count.impl.N.51f]
// CHECK:STDOUT:   %bound_method.loc16_11: <bound method> = bound_method %e.ref, %impl.elem0.loc16
// CHECK:STDOUT:   %int_0.loc16_22.1: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc16_22.1: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %int_0.loc16_22.2: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc16_22.2: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %specific_fn.loc16: <specific function> = specific_function %impl.elem0.loc16, @tuple.type.as.Count.impl.N(constants.%int_0, constants.%.942) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.2d2]
// CHECK:STDOUT:   %bound_method.loc16_22: <bound method> = bound_method %e.ref, %specific_fn.loc16
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc16: init %i64 = call %bound_method.loc16_22(%e.ref)
// CHECK:STDOUT:   return %tuple.type.as.Count.impl.N.call.loc16
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_15.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_15.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl(constants.%arity, constants.%T.730) {
// CHECK:STDOUT:   %arity.patt.loc8_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc8_14.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc8_24 => constants.%pack_type.601
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.8bd
// CHECK:STDOUT:   %T.patt.loc8_24.2 => constants.%T.patt.ad8
// CHECK:STDOUT:   %T.loc8_24.1 => constants.%T.730
// CHECK:STDOUT:   %.loc8_14.2 => constants.%.994
// CHECK:STDOUT:   %.loc8_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc8_37.2 => constants.%.3fb
// CHECK:STDOUT:   %tuple.type.loc8_43.1 => constants.%tuple.type.66f
// CHECK:STDOUT:   %tuple => constants.%tuple.21f
// CHECK:STDOUT:   %pack_type.loc8_43 => constants.%pack_type.fb2
// CHECK:STDOUT:   %tuple.type.loc8_43.2 => constants.%tuple.type.328
// CHECK:STDOUT:   %.loc8_54 => constants.%.9c6
// CHECK:STDOUT:   %Count.impl_witness.loc8_54.2 => constants.%Count.impl_witness.802
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type => constants.%tuple.type.as.Count.impl.N.type.5e2
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N => constants.%tuple.type.as.Count.impl.N.900
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl.N(constants.%arity, constants.%T.730) {
// CHECK:STDOUT:   %arity => constants.%arity
// CHECK:STDOUT:   %pack_type.loc9_15.1 => constants.%pack_type.601
// CHECK:STDOUT:   %T => constants.%T.730
// CHECK:STDOUT:   %pack_type.loc9_15.2 => constants.%pack_type.fb2
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.328
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.ef6
// CHECK:STDOUT:   %self.param_patt.loc9_15.2 => constants.%self.param_patt.c24
// CHECK:STDOUT:   %self.patt.loc9_15.2 => constants.%self.patt.f46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl(constants.%int_2, constants.%.7aa) {
// CHECK:STDOUT:   %arity.patt.loc8_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc8_14.1 => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc8_24 => constants.%pack_type.b7f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.ce9
// CHECK:STDOUT:   %T.patt.loc8_24.2 => constants.%T.patt.d4f
// CHECK:STDOUT:   %T.loc8_24.1 => constants.%.7aa
// CHECK:STDOUT:   %.loc8_14.2 => constants.%.572
// CHECK:STDOUT:   %.loc8_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc8_37.2 => constants.%.e37
// CHECK:STDOUT:   %tuple.type.loc8_43.1 => constants.%tuple.type.315
// CHECK:STDOUT:   %tuple => constants.%tuple.ae9
// CHECK:STDOUT:   %pack_type.loc8_43 => constants.%pack_type.aa2
// CHECK:STDOUT:   %tuple.type.loc8_43.2 => constants.%tuple.type.0ea
// CHECK:STDOUT:   %.loc8_54 => constants.%.2bb
// CHECK:STDOUT:   %Count.impl_witness.loc8_54.2 => constants.%Count.impl_witness.313
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type => constants.%tuple.type.as.Count.impl.N.type.396
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N => constants.%tuple.type.as.Count.impl.N.47c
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
// CHECK:STDOUT:   %T.patt.loc8_24.2 => constants.%T.patt.453
// CHECK:STDOUT:   %T.loc8_24.1 => constants.%.942
// CHECK:STDOUT:   %.loc8_14.2 => constants.%.c40
// CHECK:STDOUT:   %.loc8_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc8_37.2 => constants.%.985
// CHECK:STDOUT:   %tuple.type.loc8_43.1 => constants.%empty_tuple.type
// CHECK:STDOUT:   %tuple => constants.%empty_tuple
// CHECK:STDOUT:   %pack_type.loc8_43 => constants.%pack_type.487
// CHECK:STDOUT:   %tuple.type.loc8_43.2 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc8_54 => constants.%.406
// CHECK:STDOUT:   %Count.impl_witness.loc8_54.2 => constants.%Count.impl_witness.33b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type => constants.%tuple.type.as.Count.impl.N.type.575
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N => constants.%tuple.type.as.Count.impl.N.51f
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
// CHECK:STDOUT:   %assoc0.37d: %Code.assoc_type = assoc_entity element0, @Code.WithSelf.%Code.WithSelf.Get.decl [concrete]
// CHECK:STDOUT:   %Code.impl_witness.01a: <witness> = impl_witness @i64.as.Code.impl.%Code.impl_witness_table [concrete]
// CHECK:STDOUT:   %Code.facet.900: %Code.type = facet_value %i64, (%Code.impl_witness.01a) [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.705: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i64, (%Copy.impl_witness.705) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.751: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.85d: type = fn_type_with_self_type %Copy.WithSelf.Op.type.751, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.49e: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.7f0: %Int.as.Copy.impl.Op.type.49e = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.7f0, @Int.as.Copy.impl.Op(%int_64) [concrete]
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
// CHECK:STDOUT:   %tuple.type.9b8: type = tuple_type (%pack_type.86a) [symbolic]
// CHECK:STDOUT:   %tuple.d3e: %tuple.type.9b8 = tuple_value (%T.202) [symbolic]
// CHECK:STDOUT:   %pack_type.d03: type = pack_type %T.202, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.3de: type = tuple_type (%pack_type.d03) [symbolic]
// CHECK:STDOUT:   %.6bd: <witness> = impl_self_witness %tuple.type.3de, @Code [symbolic]
// CHECK:STDOUT:   %Code.impl_witness.85e: <witness> = impl_witness @tuple.type.as.Code.impl.%Code.impl_witness_table, @tuple.type.as.Code.impl(%arity, %T.202) [symbolic]
// CHECK:STDOUT:   %pattern_type.245: type = pattern_type %tuple.type.3de [symbolic]
// CHECK:STDOUT:   %self.param_patt.10b: %pattern_type.245 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.e95: %pattern_type.245 = wrapper_binding_pattern self, %self.param_patt.10b [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type.999: type = fn_type @tuple.type.as.Code.impl.Get, @tuple.type.as.Code.impl(%arity, %T.202) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.982: %tuple.type.as.Code.impl.Get.type.999 = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.637: <witness> = require_complete_type %tuple.type.3de [symbolic]
// CHECK:STDOUT:   %as_type.648: type = facet_access_type %.b9c [symbolic]
// CHECK:STDOUT:   %require_complete.115: <witness> = require_complete_type %pack_type.d03 [symbolic]
// CHECK:STDOUT:   %pattern_type.804: type = pattern_type %pack_type.d03 [symbolic]
// CHECK:STDOUT:   %x.patt.f22: %pattern_type.804 = value_binding_pattern x [symbolic]
// CHECK:STDOUT:   %.e51a: %pattern_type.804 = pack_expansion_pattern %x.patt.f22, invalid [symbolic]
// CHECK:STDOUT:   %.181: %pattern_type.245 = tuple_pattern (%.e51a) [symbolic]
// CHECK:STDOUT:   %total.patt: %pattern_type.c0e = ref_binding_pattern total [concrete]
// CHECK:STDOUT:   %total.var_patt: %pattern_type.c0e = var_pattern %total.patt [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.352: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.352) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6b9: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.b6d: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6b9, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %require_complete.2d8: <witness> = require_complete_type %as_type.648 [symbolic]
// CHECK:STDOUT:   %Code.WithSelf.Get.type.cf2: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%.b9c) [symbolic]
// CHECK:STDOUT:   %Code.lookup_impl_witness.cea: <witness> = lookup_impl_witness %.b9c, @Code [symbolic]
// CHECK:STDOUT:   %.073: type = fn_type_with_self_type %Code.WithSelf.Get.type.cf2, %.b9c [symbolic]
// CHECK:STDOUT:   %impl.elem0.326: %.073 = impl_witness_access %Code.lookup_impl_witness.cea, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.188: <specific function> = specific_impl_function %impl.elem0.326, @Code.WithSelf.Get(%.b9c) [symbolic]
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
// CHECK:STDOUT:   %T.patt.705: %pattern_type.607 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.e58: %pattern_type.607 = pack_expansion_pattern %T.patt.705, %arity.patt [symbolic]
// CHECK:STDOUT:   %.1db: %Code.type = pack_element %.2b2, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.76e: type = tuple_type (%Code.type, %Code.type) [concrete]
// CHECK:STDOUT:   %tuple.8f4: %tuple.type.76e = tuple_value (%Code.facet.900, %Code.facet.900) [concrete]
// CHECK:STDOUT:   %pack_type.146: type = pack_type %.2b2, %int_2 [concrete]
// CHECK:STDOUT:   %.6ba: <witness> = impl_self_witness %tuple.type.fc1, @Code [symbolic_self]
// CHECK:STDOUT:   %Code.impl_witness.48e: <witness> = impl_witness @tuple.type.as.Code.impl.%Code.impl_witness_table, @tuple.type.as.Code.impl(%int_2, %.2b2) [concrete]
// CHECK:STDOUT:   %Code.facet.258: %Code.type = facet_value %tuple.type.fc1, (%Code.impl_witness.48e) [concrete]
// CHECK:STDOUT:   %.127: %pack_type.ef8 = pack_value (%Code.facet.900, %Code.facet.258) [concrete]
// CHECK:STDOUT:   %.47f: %Code.type = pack_element %.127, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.fa0: %tuple.type.76e = tuple_value (%Code.facet.900, %Code.facet.258) [concrete]
// CHECK:STDOUT:   %pack_type.fc2: type = pack_type %.127, %int_2 [concrete]
// CHECK:STDOUT:   %.fb6: <witness> = impl_self_witness %tuple.type.828, @Code [symbolic_self]
// CHECK:STDOUT:   %Code.impl_witness.b8f: <witness> = impl_witness @tuple.type.as.Code.impl.%Code.impl_witness_table, @tuple.type.as.Code.impl(%int_2, %.127) [concrete]
// CHECK:STDOUT:   %Code.facet.f8a: %Code.type = facet_value %tuple.type.828, (%Code.impl_witness.b8f) [concrete]
// CHECK:STDOUT:   %Code.WithSelf.Get.type.9cf: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%Code.facet.f8a) [concrete]
// CHECK:STDOUT:   %.e51f: type = fn_type_with_self_type %Code.WithSelf.Get.type.9cf, %Code.facet.f8a [concrete]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type.c97: type = fn_type @tuple.type.as.Code.impl.Get, @tuple.type.as.Code.impl(%int_2, %.127) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.110: %tuple.type.as.Code.impl.Get.type.c97 = struct_value () [concrete]
// CHECK:STDOUT:   %self.param_patt.318: %pattern_type.a58 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.80f: %pattern_type.a58 = wrapper_binding_pattern self, %self.param_patt.318 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.specific_fn.9ca: <specific function> = specific_function %tuple.type.as.Code.impl.Get.110, @tuple.type.as.Code.impl.Get(%int_2, %.127) [concrete]
// CHECK:STDOUT:   %complete_type.dcb: <witness> = complete_type_witness %tuple.type.828 [concrete]
// CHECK:STDOUT:   %as_type.8d2: type = facet_access_type %.47f [symbolic]
// CHECK:STDOUT:   %.e55: %pack_type.b7f = pack_value (%i64.builtin, %ptr.c2c) [concrete]
// CHECK:STDOUT:   %complete_type.9c4: <witness> = complete_type_witness %pack_type.fc2 [concrete]
// CHECK:STDOUT:   %pattern_type.e51: type = pattern_type %pack_type.fc2 [concrete]
// CHECK:STDOUT:   %x.patt.671: %pattern_type.e51 = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %.ef7: %pattern_type.e51 = pack_expansion_pattern %x.patt.671, invalid [concrete]
// CHECK:STDOUT:   %.b10: %pattern_type.a58 = tuple_pattern (%.ef7) [concrete]
// CHECK:STDOUT:   %require_complete.218: <witness> = require_complete_type %as_type.8d2 [symbolic]
// CHECK:STDOUT:   %Code.WithSelf.Get.type.62b: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%.47f) [symbolic]
// CHECK:STDOUT:   %.e24: type = fn_type_with_self_type %Code.WithSelf.Get.type.62b, %.47f [symbolic]
// CHECK:STDOUT:   %Code.lookup_impl_witness.d5a: <witness> = lookup_impl_witness %.47f, @Code [symbolic]
// CHECK:STDOUT:   %impl.elem0.29a: %.e24 = impl_witness_access %Code.lookup_impl_witness.d5a, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.d43: <specific function> = specific_impl_function %impl.elem0.29a, @Code.WithSelf.Get(%.47f) [symbolic]
// CHECK:STDOUT:   %complete_type.062: <witness> = complete_type_witness %tuple.type.fc1 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type.99a: type = fn_type @tuple.type.as.Code.impl.Get, @tuple.type.as.Code.impl(%int_2, %.2b2) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.e11: %tuple.type.as.Code.impl.Get.type.99a = struct_value () [concrete]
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
// CHECK:STDOUT:   %Code.WithSelf.Get.type.5b7: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%.1db) [symbolic]
// CHECK:STDOUT:   %.0ff: type = fn_type_with_self_type %Code.WithSelf.Get.type.5b7, %.1db [symbolic]
// CHECK:STDOUT:   %Code.lookup_impl_witness.792: <witness> = lookup_impl_witness %.1db, @Code [symbolic]
// CHECK:STDOUT:   %impl.elem0.b47: %.0ff = impl_witness_access %Code.lookup_impl_witness.792, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.8cb: <specific function> = specific_impl_function %impl.elem0.b47, @Code.WithSelf.Get(%.1db) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @tuple.type.as.Code.impl [concrete] {
// CHECK:STDOUT:     %arity.patt.loc14_14.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc14_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc14_24.1: @tuple.type.as.Code.impl.%pattern_type (%pattern_type.493) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc14_24.2 (constants.%T.patt.a6b)]
// CHECK:STDOUT:     %.loc14_14.1: @tuple.type.as.Code.impl.%pattern_type (%pattern_type.493) = pack_expansion_pattern %T.patt.loc14_24.1, %arity.patt.loc14_14.1 [symbolic = %.loc14_14.2 (constants.%.75c)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc14_43.1: @tuple.type.as.Code.impl.%tuple.type.loc14_43.1 (%tuple.type.9b8) = tuple_literal (constants.%T.202) [symbolic = %tuple (constants.%tuple.d3e)]
// CHECK:STDOUT:     %.loc14_43.2: type = converted %.loc14_43.1, constants.%tuple.type.3de [symbolic = %tuple.type.loc14_43.2 (constants.%tuple.type.3de)]
// CHECK:STDOUT:     %Code.ref.loc14_48: type = name_ref Code, file.%Code.decl [concrete = constants.%Code.type]
// CHECK:STDOUT:     %arity.loc14_14.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc14_14.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc14_26: type = splice_block %Code.ref.loc14_26 [concrete = constants.%Code.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Code.ref.loc14_26: type = name_ref Code, file.%Code.decl [concrete = constants.%Code.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc14_24.2: @tuple.type.as.Code.impl.%pack_type.loc14_24 (%pack_type.86a) = symbolic_binding T, 1 [symbolic = %T.loc14_24.1 (constants.%T.202)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc14: <witness> = impl_self_witness @tuple.type.as.Code.impl.%.loc14_43.2, @Code [symbolic = @tuple.type.as.Code.impl.%.loc14_53 (constants.%.6bd)]
// CHECK:STDOUT:   %.loc16: %pack_type.b7f = pack_value (constants.%i64.builtin, constants.%ptr.c2c) [concrete = constants.%.e55]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic impl @tuple.type.as.Code.impl(%arity.loc14_14.2: Core.IntLiteral, %T.loc14_24.2: @tuple.type.as.Code.impl.%pack_type.loc14_24 (%pack_type.86a)) {
// CHECK:STDOUT:   %arity.patt.loc14_14.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc14_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc14_14.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc14_14.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc14_24: type = pack_type constants.%Code.type, %arity.loc14_14.1 [symbolic = %pack_type.loc14_24 (constants.%pack_type.86a)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %pack_type.loc14_24 [symbolic = %pattern_type (constants.%pattern_type.493)]
// CHECK:STDOUT:   %T.patt.loc14_24.2: @tuple.type.as.Code.impl.%pattern_type (%pattern_type.493) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc14_24.2 (constants.%T.patt.a6b)]
// CHECK:STDOUT:   %T.loc14_24.1: @tuple.type.as.Code.impl.%pack_type.loc14_24 (%pack_type.86a) = symbolic_binding T, 1 [symbolic = %T.loc14_24.1 (constants.%T.202)]
// CHECK:STDOUT:   %.loc14_14.2: @tuple.type.as.Code.impl.%pattern_type (%pattern_type.493) = pack_expansion_pattern %T.patt.loc14_24.2, %arity.patt.loc14_14.2 [symbolic = %.loc14_14.2 (constants.%.75c)]
// CHECK:STDOUT:   %.loc14_37.1: Core.IntLiteral = pack_index [symbolic = %.loc14_37.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc14_37.2: %Code.type = pack_element %T.loc14_24.1, %.loc14_37.1 [symbolic = %.loc14_37.2 (constants.%.b9c)]
// CHECK:STDOUT:   %tuple.type.loc14_43.1: type = tuple_type (%pack_type.loc14_24) [symbolic = %tuple.type.loc14_43.1 (constants.%tuple.type.9b8)]
// CHECK:STDOUT:   %tuple: @tuple.type.as.Code.impl.%tuple.type.loc14_43.1 (%tuple.type.9b8) = tuple_value (%T.loc14_24.1) [symbolic = %tuple (constants.%tuple.d3e)]
// CHECK:STDOUT:   %pack_type.loc14_43: type = pack_type %T.loc14_24.1, %arity.loc14_14.1 [symbolic = %pack_type.loc14_43 (constants.%pack_type.d03)]
// CHECK:STDOUT:   %tuple.type.loc14_43.2: type = tuple_type (%pack_type.loc14_43) [symbolic = %tuple.type.loc14_43.2 (constants.%tuple.type.3de)]
// CHECK:STDOUT:   %.loc14_53: <witness> = impl_self_witness %tuple.type.loc14_43.2, @Code [symbolic = %.loc14_53 (constants.%.6bd)]
// CHECK:STDOUT:   %Code.impl_witness.loc14_53.2: <witness> = impl_witness %Code.impl_witness_table, @tuple.type.as.Code.impl(%arity.loc14_14.1, %T.loc14_24.1) [symbolic = %Code.impl_witness.loc14_53.2 (constants.%Code.impl_witness.85e)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type: type = fn_type @tuple.type.as.Code.impl.Get, @tuple.type.as.Code.impl(%arity.loc14_14.1, %T.loc14_24.1) [symbolic = %tuple.type.as.Code.impl.Get.type (constants.%tuple.type.as.Code.impl.Get.type.999)]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get: @tuple.type.as.Code.impl.%tuple.type.as.Code.impl.Get.type (%tuple.type.as.Code.impl.Get.type.999) = struct_value () [symbolic = %tuple.type.as.Code.impl.Get (constants.%tuple.type.as.Code.impl.Get.982)]
// CHECK:STDOUT:
// CHECK:STDOUT:   impl: %.loc14_43.2 as %Code.ref.loc14_48 {
// CHECK:STDOUT:     %tuple.type.as.Code.impl.Get.decl: @tuple.type.as.Code.impl.%tuple.type.as.Code.impl.Get.type (%tuple.type.as.Code.impl.Get.type.999) = fn_decl @tuple.type.as.Code.impl.Get [symbolic = @tuple.type.as.Code.impl.%tuple.type.as.Code.impl.Get (constants.%tuple.type.as.Code.impl.Get.982)] {
// CHECK:STDOUT:       %self.param_patt.loc15_10.1: @tuple.type.as.Code.impl.Get.%pattern_type.loc15 (%pattern_type.245) = value_param_pattern [symbolic = %self.param_patt.loc15_10.2 (constants.%self.param_patt.10b)]
// CHECK:STDOUT:       %self.patt.loc15_10.1: @tuple.type.as.Code.impl.Get.%pattern_type.loc15 (%pattern_type.245) = wrapper_binding_pattern self, %self.param_patt.loc15_10.1 [symbolic = %self.patt.loc15_10.2 (constants.%self.patt.e95)]
// CHECK:STDOUT:       %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:       %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64.loc15 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %i64.loc15: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %.loc15_19: Core.Form = init_form %i64.loc15 [concrete = constants.%.baa]
// CHECK:STDOUT:       %self.param: @tuple.type.as.Code.impl.Get.%tuple.type (%tuple.type.3de) = value_param call_param0
// CHECK:STDOUT:       %.loc15_10.1: type = splice_block %Self.ref [symbolic = %tuple.type (constants.%tuple.type.3de)] {
// CHECK:STDOUT:         %.loc15_10.2: type = specific_constant @tuple.type.as.Code.impl.%.loc14_43.2, @tuple.type.as.Code.impl(constants.%arity, constants.%T.202) [symbolic = %tuple.type (constants.%tuple.type.3de)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc15_10.2 [symbolic = %tuple.type (constants.%tuple.type.3de)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @tuple.type.as.Code.impl.Get.%tuple.type (%tuple.type.3de) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:       %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Code.impl_witness_table = impl_witness_table (%tuple.type.as.Code.impl.Get.decl), @tuple.type.as.Code.impl [concrete]
// CHECK:STDOUT:     %Code.impl_witness.loc14_53.1: <witness> = impl_witness %Code.impl_witness_table, @tuple.type.as.Code.impl(constants.%arity, constants.%T.202) [symbolic = %Code.impl_witness.loc14_53.2 (constants.%Code.impl_witness.85e)]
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
// CHECK:STDOUT: generic fn @tuple.type.as.Code.impl.Get(@tuple.type.as.Code.impl.%arity.loc14_14.2: Core.IntLiteral, @tuple.type.as.Code.impl.%T.loc14_24.2: @tuple.type.as.Code.impl.%pack_type.loc14_24 (%pack_type.86a)) {
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc15_10.1: type = pack_type constants.%Code.type, %arity [symbolic = %pack_type.loc15_10.1 (constants.%pack_type.86a)]
// CHECK:STDOUT:   %T: @tuple.type.as.Code.impl.Get.%pack_type.loc15_10.1 (%pack_type.86a) = symbolic_binding T, 1 [symbolic = %T (constants.%T.202)]
// CHECK:STDOUT:   %pack_type.loc15_10.2: type = pack_type %T, %arity [symbolic = %pack_type.loc15_10.2 (constants.%pack_type.d03)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%pack_type.loc15_10.2) [symbolic = %tuple.type (constants.%tuple.type.3de)]
// CHECK:STDOUT:   %pattern_type.loc15: type = pattern_type %tuple.type [symbolic = %pattern_type.loc15 (constants.%pattern_type.245)]
// CHECK:STDOUT:   %self.param_patt.loc15_10.2: @tuple.type.as.Code.impl.Get.%pattern_type.loc15 (%pattern_type.245) = value_param_pattern [symbolic = %self.param_patt.loc15_10.2 (constants.%self.param_patt.10b)]
// CHECK:STDOUT:   %self.patt.loc15_10.2: @tuple.type.as.Code.impl.Get.%pattern_type.loc15 (%pattern_type.245) = wrapper_binding_pattern self, %self.param_patt.loc15_10.2 [symbolic = %self.patt.loc15_10.2 (constants.%self.patt.e95)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc15: <witness> = require_complete_type %tuple.type [symbolic = %require_complete.loc15 (constants.%require_complete.637)]
// CHECK:STDOUT:   %.loc16_22.6: Core.IntLiteral = pack_index [symbolic = %.loc16_22.6 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc16_22.7: %Code.type = pack_element %T, %.loc16_22.6 [symbolic = %.loc16_22.7 (constants.%.b9c)]
// CHECK:STDOUT:   %as_type.loc16_22.2: type = facet_access_type %.loc16_22.7 [symbolic = %as_type.loc16_22.2 (constants.%as_type.648)]
// CHECK:STDOUT:   %require_complete.loc16: <witness> = require_complete_type %pack_type.loc15_10.2 [symbolic = %require_complete.loc16 (constants.%require_complete.115)]
// CHECK:STDOUT:   %pattern_type.loc16: type = pattern_type %pack_type.loc15_10.2 [symbolic = %pattern_type.loc16 (constants.%pattern_type.804)]
// CHECK:STDOUT:   %x.patt.loc16_20.2: @tuple.type.as.Code.impl.Get.%pattern_type.loc16 (%pattern_type.804) = value_binding_pattern x [symbolic = %x.patt.loc16_20.2 (constants.%x.patt.f22)]
// CHECK:STDOUT:   %.loc16_10.9: @tuple.type.as.Code.impl.Get.%pattern_type.loc16 (%pattern_type.804) = pack_expansion_pattern %x.patt.loc16_20.2, invalid [symbolic = %.loc16_10.9 (constants.%.e51a)]
// CHECK:STDOUT:   %.loc16_10.10: @tuple.type.as.Code.impl.Get.%pattern_type.loc15 (%pattern_type.245) = tuple_pattern (%.loc16_10.9) [symbolic = %.loc16_10.10 (constants.%.181)]
// CHECK:STDOUT:   %require_complete.loc18: <witness> = require_complete_type %as_type.loc16_22.2 [symbolic = %require_complete.loc18 (constants.%require_complete.2d8)]
// CHECK:STDOUT:   %Code.WithSelf.Get.type: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%.loc16_22.7) [symbolic = %Code.WithSelf.Get.type (constants.%Code.WithSelf.Get.type.cf2)]
// CHECK:STDOUT:   %.loc18_34: type = fn_type_with_self_type %Code.WithSelf.Get.type, %.loc16_22.7 [symbolic = %.loc18_34 (constants.%.073)]
// CHECK:STDOUT:   %Code.lookup_impl_witness: <witness> = lookup_impl_witness %.loc16_22.7, @Code [symbolic = %Code.lookup_impl_witness (constants.%Code.lookup_impl_witness.cea)]
// CHECK:STDOUT:   %impl.elem0.loc18_34.2: @tuple.type.as.Code.impl.Get.%.loc18_34 (%.073) = impl_witness_access %Code.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc18_34.2 (constants.%impl.elem0.326)]
// CHECK:STDOUT:   %specific_impl_fn.loc18_34.2: <specific function> = specific_impl_function %impl.elem0.loc18_34.2, @Code.WithSelf.Get(%.loc16_22.7) [symbolic = %specific_impl_fn.loc18_34.2 (constants.%specific_impl_fn.188)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @tuple.type.as.Code.impl.Get.%tuple.type (%tuple.type.3de)) -> out %return.param: %i64 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %self.ref: @tuple.type.as.Code.impl.Get.%tuple.type (%tuple.type.3de) = name_ref self, %self
// CHECK:STDOUT:     %.loc16_10.1: @tuple.type.as.Code.impl.Get.%pack_type.loc15_10.2 (%pack_type.d03) = pack_expansion_expr %.loc16_10.8 {
// CHECK:STDOUT:       %.loc16_10.4: Core.IntLiteral = pack_index [symbolic = %.loc16_22.6 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc16_10.5: Core.IntLiteral = pack_index [symbolic = %.loc16_22.6 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc16_10.6: %Code.type = pack_element constants.%T.202, %.loc16_10.5 [symbolic = %.loc16_22.7 (constants.%.b9c)]
// CHECK:STDOUT:       %as_type.loc16_10: type = facet_access_type %.loc16_10.6 [symbolic = %as_type.loc16_22.2 (constants.%as_type.648)]
// CHECK:STDOUT:       %.loc16_10.7: type = converted %.loc16_10.6, %as_type.loc16_10 [symbolic = %as_type.loc16_22.2 (constants.%as_type.648)]
// CHECK:STDOUT:       %.loc16_10.8: @tuple.type.as.Code.impl.Get.%as_type.loc16_22.2 (%as_type.648) = pack_element %self.ref, %.loc16_10.4
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc16_22.1: type = splice_block %.loc16_22.5 [symbolic = %as_type.loc16_22.2 (constants.%as_type.648)] {
// CHECK:STDOUT:       %.loc16_22.2: @tuple.type.as.Code.impl.Get.%pack_type.loc15_10.1 (%pack_type.86a) = specific_constant @tuple.type.as.Code.impl.%T.loc14_24.2, @tuple.type.as.Code.impl(constants.%arity, constants.%T.202) [symbolic = %T (constants.%T.202)]
// CHECK:STDOUT:       %T.ref: @tuple.type.as.Code.impl.Get.%pack_type.loc15_10.1 (%pack_type.86a) = name_ref T, %.loc16_22.2 [symbolic = %T (constants.%T.202)]
// CHECK:STDOUT:       %.loc16_22.3: Core.IntLiteral = pack_index [symbolic = %.loc16_22.6 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc16_22.4: %Code.type = pack_element %T.ref, %.loc16_22.3 [symbolic = %.loc16_22.7 (constants.%.b9c)]
// CHECK:STDOUT:       %as_type.loc16_22.1: type = facet_access_type %.loc16_22.4 [symbolic = %as_type.loc16_22.2 (constants.%as_type.648)]
// CHECK:STDOUT:       %.loc16_22.5: type = converted %.loc16_22.4, %as_type.loc16_22.1 [symbolic = %as_type.loc16_22.2 (constants.%as_type.648)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @tuple.type.as.Code.impl.Get.%pack_type.loc15_10.2 (%pack_type.d03) = wrapper_binding x, %.loc16_10.1
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %x.patt.loc16_20.1: @tuple.type.as.Code.impl.Get.%pattern_type.loc16 (%pattern_type.804) = value_binding_pattern x [symbolic = %x.patt.loc16_20.2 (constants.%x.patt.f22)]
// CHECK:STDOUT:       %.loc16_10.2: @tuple.type.as.Code.impl.Get.%pattern_type.loc16 (%pattern_type.804) = pack_expansion_pattern %x.patt.loc16_20.1, invalid [symbolic = %.loc16_10.9 (constants.%.e51a)]
// CHECK:STDOUT:       %.loc16_10.3: @tuple.type.as.Code.impl.Get.%pattern_type.loc15 (%pattern_type.245) = tuple_pattern (%.loc16_10.2) [symbolic = %.loc16_10.10 (constants.%.181)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %total.var: ref %i64 = var_storage %total.var_patt
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc17: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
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
// CHECK:STDOUT:     %.loc18_5: Core.IntLiteral = specific_constant @tuple.type.as.Code.impl.%arity.loc14_14.2, @tuple.type.as.Code.impl(constants.%arity, constants.%T.202) [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:     pack_expansion_statement %.loc18_5 {
// CHECK:STDOUT:       %total.ref.loc18_9: ref %i64 = name_ref total, %total
// CHECK:STDOUT:       %Add.ref: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:       %total.ref.loc18_21: ref %i64 = name_ref total, %total
// CHECK:STDOUT:       %.loc18_21: %i64 = acquire_value %total.ref.loc18_21
// CHECK:STDOUT:       %x.ref: @tuple.type.as.Code.impl.Get.%pack_type.loc15_10.2 (%pack_type.d03) = name_ref x, %x
// CHECK:STDOUT:       %.loc18_28.1: Core.IntLiteral = pack_index [symbolic = %.loc16_22.6 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc18_28.2: Core.IntLiteral = pack_index [symbolic = %.loc16_22.6 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc18_28.3: %Code.type = pack_element constants.%T.202, %.loc18_28.2 [symbolic = %.loc16_22.7 (constants.%.b9c)]
// CHECK:STDOUT:       %as_type.loc18: type = facet_access_type %.loc18_28.3 [symbolic = %as_type.loc16_22.2 (constants.%as_type.648)]
// CHECK:STDOUT:       %.loc18_28.4: type = converted %.loc18_28.3, %as_type.loc18 [symbolic = %as_type.loc16_22.2 (constants.%as_type.648)]
// CHECK:STDOUT:       %.loc18_28.5: @tuple.type.as.Code.impl.Get.%as_type.loc16_22.2 (%as_type.648) = pack_element %x.ref, %.loc18_28.1
// CHECK:STDOUT:       %Get.ref: %Code.assoc_type = name_ref Get, @Code.WithSelf.%assoc0 [concrete = constants.%assoc0.37d]
// CHECK:STDOUT:       %impl.elem0.loc18_34.1: @tuple.type.as.Code.impl.Get.%.loc18_34 (%.073) = impl_witness_access constants.%Code.lookup_impl_witness.cea, element0 [symbolic = %impl.elem0.loc18_34.2 (constants.%impl.elem0.326)]
// CHECK:STDOUT:       %bound_method.loc18_34: <bound method> = bound_method %.loc18_28.5, %impl.elem0.loc18_34.1
// CHECK:STDOUT:       %specific_impl_fn.loc18_34.1: <specific function> = specific_impl_function %impl.elem0.loc18_34.1, @Code.WithSelf.Get(constants.%.b9c) [symbolic = %specific_impl_fn.loc18_34.2 (constants.%specific_impl_fn.188)]
// CHECK:STDOUT:       %bound_method.loc18_39: <bound method> = bound_method %.loc18_28.5, %specific_impl_fn.loc18_34.1
// CHECK:STDOUT:       %Code.WithSelf.Get.call: init %i64 = call %bound_method.loc18_39(%.loc18_28.5)
// CHECK:STDOUT:       %.loc18_39.1: %i64 = value_of_initializer %Code.WithSelf.Get.call
// CHECK:STDOUT:       %.loc18_39.2: %i64 = converted %Code.WithSelf.Get.call, %.loc18_39.1
// CHECK:STDOUT:       %Add.call: init %i64 = call %Add.ref(%.loc18_21, %.loc18_39.2)
// CHECK:STDOUT:       assign %total.ref.loc18_9, %Add.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %total.ref.loc19: ref %i64 = name_ref total, %total
// CHECK:STDOUT:     %.loc19: %i64 = acquire_value %total.ref.loc19
// CHECK:STDOUT:     %impl.elem0.loc19: %.85d = impl_witness_access constants.%Copy.impl_witness.705, element0 [concrete = constants.%Int.as.Copy.impl.Op.7f0]
// CHECK:STDOUT:     %bound_method.loc19_12.1: <bound method> = bound_method %.loc19, %impl.elem0.loc19
// CHECK:STDOUT:     %specific_fn.loc19: <specific function> = specific_function %impl.elem0.loc19, @Int.as.Copy.impl.Op(constants.%int_64) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc19_12.2: <bound method> = bound_method %.loc19, %specific_fn.loc19
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i64 = call %bound_method.loc19_12.2(%.loc19)
// CHECK:STDOUT:     return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_39.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_39.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%t.param: %tuple.type.828) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %t.ref: %tuple.type.828 = name_ref t, %t
// CHECK:STDOUT:   %Code.ref: type = name_ref Code, file.%Code.decl [concrete = constants.%Code.type]
// CHECK:STDOUT:   %Get.ref: %Code.assoc_type = name_ref Get, @Code.WithSelf.%assoc0 [concrete = constants.%assoc0.37d]
// CHECK:STDOUT:   %impl.elem0: %.e51f = impl_witness_access constants.%Code.impl_witness.b8f, element0 [concrete = constants.%tuple.type.as.Code.impl.Get.110]
// CHECK:STDOUT:   %bound_method.loc26_11: <bound method> = bound_method %t.ref, %impl.elem0
// CHECK:STDOUT:   %int_2.loc26_23.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc26_23.1: %pack_type.b7f = pack_value (constants.%i64, constants.%tuple.type.fc1) [concrete = constants.%.0e4]
// CHECK:STDOUT:   %int_2.loc26_23.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc26_23.2: %pack_type.b7f = pack_value (constants.%i64, constants.%tuple.type.fc1) [concrete = constants.%.0e4]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @tuple.type.as.Code.impl.Get(constants.%int_2, constants.%.127) [concrete = constants.%tuple.type.as.Code.impl.Get.specific_fn.9ca]
// CHECK:STDOUT:   %bound_method.loc26_23: <bound method> = bound_method %t.ref, %specific_fn
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.call: init %i64 = call %bound_method.loc26_23(%t.ref)
// CHECK:STDOUT:   return %tuple.type.as.Code.impl.Get.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Code.impl(constants.%arity, constants.%T.202) {
// CHECK:STDOUT:   %arity.patt.loc14_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc14_14.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc14_24 => constants.%pack_type.86a
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.493
// CHECK:STDOUT:   %T.patt.loc14_24.2 => constants.%T.patt.a6b
// CHECK:STDOUT:   %T.loc14_24.1 => constants.%T.202
// CHECK:STDOUT:   %.loc14_14.2 => constants.%.75c
// CHECK:STDOUT:   %.loc14_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc14_37.2 => constants.%.b9c
// CHECK:STDOUT:   %tuple.type.loc14_43.1 => constants.%tuple.type.9b8
// CHECK:STDOUT:   %tuple => constants.%tuple.d3e
// CHECK:STDOUT:   %pack_type.loc14_43 => constants.%pack_type.d03
// CHECK:STDOUT:   %tuple.type.loc14_43.2 => constants.%tuple.type.3de
// CHECK:STDOUT:   %.loc14_53 => constants.%.6bd
// CHECK:STDOUT:   %Code.impl_witness.loc14_53.2 => constants.%Code.impl_witness.85e
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type => constants.%tuple.type.as.Code.impl.Get.type.999
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get => constants.%tuple.type.as.Code.impl.Get.982
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Code.impl.Get(constants.%arity, constants.%T.202) {
// CHECK:STDOUT:   %arity => constants.%arity
// CHECK:STDOUT:   %pack_type.loc15_10.1 => constants.%pack_type.86a
// CHECK:STDOUT:   %T => constants.%T.202
// CHECK:STDOUT:   %pack_type.loc15_10.2 => constants.%pack_type.d03
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.3de
// CHECK:STDOUT:   %pattern_type.loc15 => constants.%pattern_type.245
// CHECK:STDOUT:   %self.param_patt.loc15_10.2 => constants.%self.param_patt.10b
// CHECK:STDOUT:   %self.patt.loc15_10.2 => constants.%self.patt.e95
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Code.impl(constants.%int_2, constants.%.2b2) {
// CHECK:STDOUT:   %arity.patt.loc14_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc14_14.1 => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc14_24 => constants.%pack_type.ef8
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.607
// CHECK:STDOUT:   %T.patt.loc14_24.2 => constants.%T.patt.705
// CHECK:STDOUT:   %T.loc14_24.1 => constants.%.2b2
// CHECK:STDOUT:   %.loc14_14.2 => constants.%.e58
// CHECK:STDOUT:   %.loc14_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc14_37.2 => constants.%.1db
// CHECK:STDOUT:   %tuple.type.loc14_43.1 => constants.%tuple.type.76e
// CHECK:STDOUT:   %tuple => constants.%tuple.8f4
// CHECK:STDOUT:   %pack_type.loc14_43 => constants.%pack_type.146
// CHECK:STDOUT:   %tuple.type.loc14_43.2 => constants.%tuple.type.fc1
// CHECK:STDOUT:   %.loc14_53 => constants.%.6ba
// CHECK:STDOUT:   %Code.impl_witness.loc14_53.2 => constants.%Code.impl_witness.48e
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type => constants.%tuple.type.as.Code.impl.Get.type.99a
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get => constants.%tuple.type.as.Code.impl.Get.e11
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Code.impl(constants.%int_2, constants.%.127) {
// CHECK:STDOUT:   %arity.patt.loc14_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc14_14.1 => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc14_24 => constants.%pack_type.ef8
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.607
// CHECK:STDOUT:   %T.patt.loc14_24.2 => constants.%T.patt.705
// CHECK:STDOUT:   %T.loc14_24.1 => constants.%.127
// CHECK:STDOUT:   %.loc14_14.2 => constants.%.e58
// CHECK:STDOUT:   %.loc14_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc14_37.2 => constants.%.47f
// CHECK:STDOUT:   %tuple.type.loc14_43.1 => constants.%tuple.type.76e
// CHECK:STDOUT:   %tuple => constants.%tuple.fa0
// CHECK:STDOUT:   %pack_type.loc14_43 => constants.%pack_type.fc2
// CHECK:STDOUT:   %tuple.type.loc14_43.2 => constants.%tuple.type.828
// CHECK:STDOUT:   %.loc14_53 => constants.%.fb6
// CHECK:STDOUT:   %Code.impl_witness.loc14_53.2 => constants.%Code.impl_witness.b8f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type => constants.%tuple.type.as.Code.impl.Get.type.c97
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get => constants.%tuple.type.as.Code.impl.Get.110
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Code.impl.Get(constants.%int_2, constants.%.127) {
// CHECK:STDOUT:   %arity => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc15_10.1 => constants.%pack_type.ef8
// CHECK:STDOUT:   %T => constants.%.127
// CHECK:STDOUT:   %pack_type.loc15_10.2 => constants.%pack_type.fc2
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.828
// CHECK:STDOUT:   %pattern_type.loc15 => constants.%pattern_type.a58
// CHECK:STDOUT:   %self.param_patt.loc15_10.2 => constants.%self.param_patt.318
// CHECK:STDOUT:   %self.patt.loc15_10.2 => constants.%self.patt.80f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc15 => constants.%complete_type.dcb
// CHECK:STDOUT:   %.loc16_22.6 => constants.%.4ee
// CHECK:STDOUT:   %.loc16_22.7 => constants.%.47f
// CHECK:STDOUT:   %as_type.loc16_22.2 => constants.%as_type.8d2
// CHECK:STDOUT:   %require_complete.loc16 => constants.%complete_type.9c4
// CHECK:STDOUT:   %pattern_type.loc16 => constants.%pattern_type.e51
// CHECK:STDOUT:   %x.patt.loc16_20.2 => constants.%x.patt.671
// CHECK:STDOUT:   %.loc16_10.9 => constants.%.ef7
// CHECK:STDOUT:   %.loc16_10.10 => constants.%.b10
// CHECK:STDOUT:   %require_complete.loc18 => constants.%require_complete.218
// CHECK:STDOUT:   %Code.WithSelf.Get.type => constants.%Code.WithSelf.Get.type.62b
// CHECK:STDOUT:   %.loc18_34 => constants.%.e24
// CHECK:STDOUT:   %Code.lookup_impl_witness => constants.%Code.lookup_impl_witness.d5a
// CHECK:STDOUT:   %impl.elem0.loc18_34.2 => constants.%impl.elem0.29a
// CHECK:STDOUT:   %specific_impl_fn.loc18_34.2 => constants.%specific_impl_fn.d43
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
// CHECK:STDOUT:   %Code.WithSelf.Get.type => constants.%Code.WithSelf.Get.type.5b7
// CHECK:STDOUT:   %.loc18_34 => constants.%.0ff
// CHECK:STDOUT:   %Code.lookup_impl_witness => constants.%Code.lookup_impl_witness.792
// CHECK:STDOUT:   %impl.elem0.loc18_34.2 => constants.%impl.elem0.b47
// CHECK:STDOUT:   %specific_impl_fn.loc18_34.2 => constants.%specific_impl_fn.8cb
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
// CHECK:STDOUT:   %Count.impl_witness.313: <witness> = impl_witness @tuple.type.as.Count.impl.%Count.impl_witness_table, @tuple.type.as.Count.impl(%int_2, %.7aa) [concrete]
// CHECK:STDOUT:   %Count.facet.78b: %Count.type = facet_value %tuple.type.0ea, (%Count.impl_witness.313) [concrete]
// CHECK:STDOUT:   %Use.specific_fn: <specific function> = specific_function %Use, @Use(%Count.facet.78b) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%t.param: %tuple.type.0ea) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Use.ref: %Use.type = name_ref Use, file.%Use.decl [concrete = constants.%Use]
// CHECK:STDOUT:   %t.ref: %tuple.type.0ea = name_ref t, %t
// CHECK:STDOUT:   %Count.facet.loc15_15.1: %Count.type = facet_value constants.%tuple.type.0ea, (constants.%Count.impl_witness.313) [concrete = constants.%Count.facet.78b]
// CHECK:STDOUT:   %.loc15_15.1: %Count.type = converted constants.%tuple.type.0ea, %Count.facet.loc15_15.1 [concrete = constants.%Count.facet.78b]
// CHECK:STDOUT:   %Count.facet.loc15_15.2: %Count.type = facet_value constants.%tuple.type.0ea, (constants.%Count.impl_witness.313) [concrete = constants.%Count.facet.78b]
// CHECK:STDOUT:   %.loc15_15.2: %Count.type = converted constants.%tuple.type.0ea, %Count.facet.loc15_15.2 [concrete = constants.%Count.facet.78b]
// CHECK:STDOUT:   %Use.specific_fn: <specific function> = specific_function %Use.ref, @Use(constants.%Count.facet.78b) [concrete = constants.%Use.specific_fn]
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
// CHECK:STDOUT:   %assoc0.84d: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %Count.impl_witness.2f9: <witness> = impl_witness @i64.as.Count.impl.%Count.impl_witness_table [concrete]
// CHECK:STDOUT:   %i64.as.Count.impl.N.type: type = fn_type @i64.as.Count.impl.N [concrete]
// CHECK:STDOUT:   %i64.as.Count.impl.N: %i64.as.Count.impl.N.type = struct_value () [concrete]
// CHECK:STDOUT:   %Count.facet.cdc: %Count.type = facet_value %i64, (%Count.impl_witness.2f9) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.8c9: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.cdc) [concrete]
// CHECK:STDOUT:   %.4c0: type = fn_type_with_self_type %Count.WithSelf.N.type.8c9, %Count.facet.cdc [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%x.param: %i64) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref: %i64 = name_ref x, %x
// CHECK:STDOUT:   %Count.ref: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.84d]
// CHECK:STDOUT:   %impl.elem0: %.4c0 = impl_witness_access constants.%Count.impl_witness.2f9, element0 [concrete = constants.%i64.as.Count.impl.N]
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
// CHECK:STDOUT:   %assoc0.84d: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.601: type = pack_type type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.8bd: type = pattern_type %pack_type.601 [symbolic]
// CHECK:STDOUT:   %T.patt: %pattern_type.8bd = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T: %pack_type.601 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.994: %pattern_type.8bd = pack_expansion_pattern %T.patt, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.3fb: type = pack_element %T, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.66f: type = tuple_type (%pack_type.601) [symbolic]
// CHECK:STDOUT:   %tuple: %tuple.type.66f = tuple_value (%T) [symbolic]
// CHECK:STDOUT:   %pack_type.fb2: type = pack_type %T, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.328: type = tuple_type (%pack_type.fb2) [symbolic]
// CHECK:STDOUT:   %pattern_type.ef6: type = pattern_type %tuple.type.328 [symbolic]
// CHECK:STDOUT:   %require_complete.464: <witness> = require_complete_type %tuple.type.328 [symbolic]
// CHECK:STDOUT:   %t.param_patt: %pattern_type.ef6 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt: %pattern_type.ef6 = wrapper_binding_pattern t, %t.param_patt [symbolic]
// CHECK:STDOUT:   %H.type: type = fn_type @H [concrete]
// CHECK:STDOUT:   %H: %H.type = struct_value () [concrete]
// CHECK:STDOUT:   %Count.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type.328, @Count [symbolic]
// CHECK:STDOUT:   %Count.facet.915: %Count.type = facet_value %tuple.type.328, (%Count.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %Count.WithSelf.N.type.d3e: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.915) [symbolic]
// CHECK:STDOUT:   %.389: type = fn_type_with_self_type %Count.WithSelf.N.type.d3e, %Count.facet.915 [symbolic]
// CHECK:STDOUT:   %impl.elem0: %.389 = impl_witness_access %Count.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn: <specific function> = specific_impl_function %impl.elem0, @Count.WithSelf.N(%Count.facet.915) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %H.decl: %H.type = fn_decl @H [concrete = constants.%H] {
// CHECK:STDOUT:     %arity.patt.loc12_6.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc12_6.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc12_16.1: @H.%pattern_type.loc12_16 (%pattern_type.8bd) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc12_16.2 (constants.%T.patt)]
// CHECK:STDOUT:     %.loc12_6.1: @H.%pattern_type.loc12_16 (%pattern_type.8bd) = pack_expansion_pattern %T.patt.loc12_16.1, %arity.patt.loc12_6.1 [symbolic = %.loc12_6.2 (constants.%.994)]
// CHECK:STDOUT:     %t.param_patt.loc12_25.1: @H.%pattern_type.loc12_25 (%pattern_type.ef6) = value_param_pattern [symbolic = %t.param_patt.loc12_25.2 (constants.%t.param_patt)]
// CHECK:STDOUT:     %t.patt.loc12_25.1: @H.%pattern_type.loc12_25 (%pattern_type.ef6) = wrapper_binding_pattern t, %t.param_patt.loc12_25.1 [symbolic = %t.patt.loc12_25.2 (constants.%t.patt)]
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
// CHECK:STDOUT:     %T.loc12_16.2: @H.%pack_type.loc12_16 (%pack_type.601) = symbolic_binding T, 1 [symbolic = %T.loc12_16.1 (constants.%T)]
// CHECK:STDOUT:     %t.param: @H.%tuple.type.loc12_38.2 (%tuple.type.328) = value_param call_param0
// CHECK:STDOUT:     %.loc12_38.1: type = splice_block %.loc12_38.3 [symbolic = %tuple.type.loc12_38.2 (constants.%tuple.type.328)] {
// CHECK:STDOUT:       %.loc12_38.2: @H.%tuple.type.loc12_38.1 (%tuple.type.66f) = tuple_literal (constants.%T) [symbolic = %tuple (constants.%tuple)]
// CHECK:STDOUT:       %.loc12_38.3: type = converted %.loc12_38.2, constants.%tuple.type.328 [symbolic = %tuple.type.loc12_38.2 (constants.%tuple.type.328)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %t: @H.%tuple.type.loc12_38.2 (%tuple.type.328) = wrapper_binding t, %t.param
// CHECK:STDOUT:     %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @H(%arity.loc12_6.2: Core.IntLiteral, %T.loc12_16.2: @H.%pack_type.loc12_16 (%pack_type.601)) {
// CHECK:STDOUT:   %arity.patt.loc12_6.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc12_6.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc12_6.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc12_6.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc12_16: type = pack_type type, %arity.loc12_6.1 [symbolic = %pack_type.loc12_16 (constants.%pack_type.601)]
// CHECK:STDOUT:   %pattern_type.loc12_16: type = pattern_type %pack_type.loc12_16 [symbolic = %pattern_type.loc12_16 (constants.%pattern_type.8bd)]
// CHECK:STDOUT:   %T.patt.loc12_16.2: @H.%pattern_type.loc12_16 (%pattern_type.8bd) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc12_16.2 (constants.%T.patt)]
// CHECK:STDOUT:   %T.loc12_16.1: @H.%pack_type.loc12_16 (%pack_type.601) = symbolic_binding T, 1 [symbolic = %T.loc12_16.1 (constants.%T)]
// CHECK:STDOUT:   %.loc12_6.2: @H.%pattern_type.loc12_16 (%pattern_type.8bd) = pack_expansion_pattern %T.patt.loc12_16.2, %arity.patt.loc12_6.2 [symbolic = %.loc12_6.2 (constants.%.994)]
// CHECK:STDOUT:   %.loc12_32.1: Core.IntLiteral = pack_index [symbolic = %.loc12_32.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc12_32.2: type = pack_element %T.loc12_16.1, %.loc12_32.1 [symbolic = %.loc12_32.2 (constants.%.3fb)]
// CHECK:STDOUT:   %tuple.type.loc12_38.1: type = tuple_type (%pack_type.loc12_16) [symbolic = %tuple.type.loc12_38.1 (constants.%tuple.type.66f)]
// CHECK:STDOUT:   %tuple: @H.%tuple.type.loc12_38.1 (%tuple.type.66f) = tuple_value (%T.loc12_16.1) [symbolic = %tuple (constants.%tuple)]
// CHECK:STDOUT:   %pack_type.loc12_38: type = pack_type %T.loc12_16.1, %arity.loc12_6.1 [symbolic = %pack_type.loc12_38 (constants.%pack_type.fb2)]
// CHECK:STDOUT:   %tuple.type.loc12_38.2: type = tuple_type (%pack_type.loc12_38) [symbolic = %tuple.type.loc12_38.2 (constants.%tuple.type.328)]
// CHECK:STDOUT:   %pattern_type.loc12_25: type = pattern_type %tuple.type.loc12_38.2 [symbolic = %pattern_type.loc12_25 (constants.%pattern_type.ef6)]
// CHECK:STDOUT:   %t.param_patt.loc12_25.2: @H.%pattern_type.loc12_25 (%pattern_type.ef6) = value_param_pattern [symbolic = %t.param_patt.loc12_25.2 (constants.%t.param_patt)]
// CHECK:STDOUT:   %t.patt.loc12_25.2: @H.%pattern_type.loc12_25 (%pattern_type.ef6) = wrapper_binding_pattern t, %t.param_patt.loc12_25.2 [symbolic = %t.patt.loc12_25.2 (constants.%t.patt)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type.loc12_38.2 [symbolic = %require_complete (constants.%require_complete.464)]
// CHECK:STDOUT:   %Count.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type.loc12_38.2, @Count [symbolic = %Count.lookup_impl_witness (constants.%Count.lookup_impl_witness)]
// CHECK:STDOUT:   %Count.facet: %Count.type = facet_value %tuple.type.loc12_38.2, (%Count.lookup_impl_witness) [symbolic = %Count.facet (constants.%Count.facet.915)]
// CHECK:STDOUT:   %Count.WithSelf.N.type: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet) [symbolic = %Count.WithSelf.N.type (constants.%Count.WithSelf.N.type.d3e)]
// CHECK:STDOUT:   %.loc13: type = fn_type_with_self_type %Count.WithSelf.N.type, %Count.facet [symbolic = %.loc13 (constants.%.389)]
// CHECK:STDOUT:   %impl.elem0.loc13_11.2: @H.%.loc13 (%.389) = impl_witness_access %Count.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc13_11.2 (constants.%impl.elem0)]
// CHECK:STDOUT:   %specific_impl_fn.loc13_11.2: <specific function> = specific_impl_function %impl.elem0.loc13_11.2, @Count.WithSelf.N(%Count.facet) [symbolic = %specific_impl_fn.loc13_11.2 (constants.%specific_impl_fn)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @H.%tuple.type.loc12_38.2 (%tuple.type.328)) -> out %return.param: %i64 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %t.ref: @H.%tuple.type.loc12_38.2 (%tuple.type.328) = name_ref t, %t
// CHECK:STDOUT:     %Count.ref: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:     %N.ref: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.84d]
// CHECK:STDOUT:     %impl.elem0.loc13_11.1: @H.%.loc13 (%.389) = impl_witness_access constants.%Count.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc13_11.2 (constants.%impl.elem0)]
// CHECK:STDOUT:     %bound_method.loc13_11: <bound method> = bound_method %t.ref, %impl.elem0.loc13_11.1
// CHECK:STDOUT:     %specific_impl_fn.loc13_11.1: <specific function> = specific_impl_function %impl.elem0.loc13_11.1, @Count.WithSelf.N(constants.%Count.facet.915) [symbolic = %specific_impl_fn.loc13_11.2 (constants.%specific_impl_fn)]
// CHECK:STDOUT:     %bound_method.loc13_22: <bound method> = bound_method %t.ref, %specific_impl_fn.loc13_11.1
// CHECK:STDOUT:     %Count.WithSelf.N.call: init %i64 = call %bound_method.loc13_22(%t.ref)
// CHECK:STDOUT:     return %Count.WithSelf.N.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @H(constants.%arity, constants.%T) {
// CHECK:STDOUT:   %arity.patt.loc12_6.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc12_6.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc12_16 => constants.%pack_type.601
// CHECK:STDOUT:   %pattern_type.loc12_16 => constants.%pattern_type.8bd
// CHECK:STDOUT:   %T.patt.loc12_16.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc12_16.1 => constants.%T
// CHECK:STDOUT:   %.loc12_6.2 => constants.%.994
// CHECK:STDOUT:   %.loc12_32.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc12_32.2 => constants.%.3fb
// CHECK:STDOUT:   %tuple.type.loc12_38.1 => constants.%tuple.type.66f
// CHECK:STDOUT:   %tuple => constants.%tuple
// CHECK:STDOUT:   %pack_type.loc12_38 => constants.%pack_type.fb2
// CHECK:STDOUT:   %tuple.type.loc12_38.2 => constants.%tuple.type.328
// CHECK:STDOUT:   %pattern_type.loc12_25 => constants.%pattern_type.ef6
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
// CHECK:STDOUT:   %assoc0.84d: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.601: type = pack_type type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.8bd: type = pattern_type %pack_type.601 [symbolic]
// CHECK:STDOUT:   %T.patt: %pattern_type.8bd = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T: %pack_type.601 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.994: %pattern_type.8bd = pack_expansion_pattern %T.patt, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.3fb: type = pack_element %T, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.66f: type = tuple_type (%pack_type.601) [symbolic]
// CHECK:STDOUT:   %tuple: %tuple.type.66f = tuple_value (%T) [symbolic]
// CHECK:STDOUT:   %pack_type.fb2: type = pack_type %T, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.328: type = tuple_type (%pack_type.fb2) [symbolic]
// CHECK:STDOUT:   %.9c6: <witness> = impl_self_witness %tuple.type.328, @Count [symbolic]
// CHECK:STDOUT:   %Count.impl_witness: <witness> = impl_witness @tuple.type.as.Count.impl.%Count.impl_witness_table, @tuple.type.as.Count.impl(%arity, %T) [symbolic]
// CHECK:STDOUT:   %pattern_type.ef6: type = pattern_type %tuple.type.328 [symbolic]
// CHECK:STDOUT:   %self.param_patt.c24: %pattern_type.ef6 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.f46: %pattern_type.ef6 = wrapper_binding_pattern self, %self.param_patt.c24 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%arity, %T) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N: %tuple.type.as.Count.impl.N.type = struct_value () [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.Twice.type: type = fn_type @tuple.type.as.Count.impl.Twice, @tuple.type.as.Count.impl(%arity, %T) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.Twice: %tuple.type.as.Count.impl.Twice.type = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.464: <witness> = require_complete_type %tuple.type.328 [symbolic]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.352: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.352) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6b9: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.b6d: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6b9, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_7.240: %i64 = int_value 7 [concrete]
// CHECK:STDOUT:   %Count.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type.328, @Count [symbolic]
// CHECK:STDOUT:   %Count.facet.915: %Count.type = facet_value %tuple.type.328, (%Count.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %Count.WithSelf.N.type.d3e: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.915) [symbolic]
// CHECK:STDOUT:   %.389: type = fn_type_with_self_type %Count.WithSelf.N.type.d3e, %Count.facet.915 [symbolic]
// CHECK:STDOUT:   %impl.elem0: %.389 = impl_witness_access %Count.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn: <specific function> = specific_impl_function %impl.elem0, @Count.WithSelf.N(%Count.facet.915) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @tuple.type.as.Count.impl [concrete] {
// CHECK:STDOUT:     %arity.patt.loc9_14.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc9_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc9_24.1: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.8bd) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc9_24.2 (constants.%T.patt)]
// CHECK:STDOUT:     %.loc9_14.1: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.8bd) = pack_expansion_pattern %T.patt.loc9_24.1, %arity.patt.loc9_14.1 [symbolic = %.loc9_14.2 (constants.%.994)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc9_43.1: @tuple.type.as.Count.impl.%tuple.type.loc9_43.1 (%tuple.type.66f) = tuple_literal (constants.%T) [symbolic = %tuple (constants.%tuple)]
// CHECK:STDOUT:     %.loc9_43.2: type = converted %.loc9_43.1, constants.%tuple.type.328 [symbolic = %tuple.type.loc9_43.2 (constants.%tuple.type.328)]
// CHECK:STDOUT:     %Count.ref: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:     %arity.loc9_14.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc9_14.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc9_26.1: type = splice_block %.loc9_26.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc9_26.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc9_24.2: @tuple.type.as.Count.impl.%pack_type.loc9_24 (%pack_type.601) = symbolic_binding T, 1 [symbolic = %T.loc9_24.1 (constants.%T)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc9: <witness> = impl_self_witness @tuple.type.as.Count.impl.%.loc9_43.2, @Count [symbolic = @tuple.type.as.Count.impl.%.loc9_54 (constants.%.9c6)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic impl @tuple.type.as.Count.impl(%arity.loc9_14.2: Core.IntLiteral, %T.loc9_24.2: @tuple.type.as.Count.impl.%pack_type.loc9_24 (%pack_type.601)) {
// CHECK:STDOUT:   %arity.patt.loc9_14.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc9_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc9_14.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc9_14.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc9_24: type = pack_type type, %arity.loc9_14.1 [symbolic = %pack_type.loc9_24 (constants.%pack_type.601)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %pack_type.loc9_24 [symbolic = %pattern_type (constants.%pattern_type.8bd)]
// CHECK:STDOUT:   %T.patt.loc9_24.2: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.8bd) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc9_24.2 (constants.%T.patt)]
// CHECK:STDOUT:   %T.loc9_24.1: @tuple.type.as.Count.impl.%pack_type.loc9_24 (%pack_type.601) = symbolic_binding T, 1 [symbolic = %T.loc9_24.1 (constants.%T)]
// CHECK:STDOUT:   %.loc9_14.2: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.8bd) = pack_expansion_pattern %T.patt.loc9_24.2, %arity.patt.loc9_14.2 [symbolic = %.loc9_14.2 (constants.%.994)]
// CHECK:STDOUT:   %.loc9_37.1: Core.IntLiteral = pack_index [symbolic = %.loc9_37.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc9_37.2: type = pack_element %T.loc9_24.1, %.loc9_37.1 [symbolic = %.loc9_37.2 (constants.%.3fb)]
// CHECK:STDOUT:   %tuple.type.loc9_43.1: type = tuple_type (%pack_type.loc9_24) [symbolic = %tuple.type.loc9_43.1 (constants.%tuple.type.66f)]
// CHECK:STDOUT:   %tuple: @tuple.type.as.Count.impl.%tuple.type.loc9_43.1 (%tuple.type.66f) = tuple_value (%T.loc9_24.1) [symbolic = %tuple (constants.%tuple)]
// CHECK:STDOUT:   %pack_type.loc9_43: type = pack_type %T.loc9_24.1, %arity.loc9_14.1 [symbolic = %pack_type.loc9_43 (constants.%pack_type.fb2)]
// CHECK:STDOUT:   %tuple.type.loc9_43.2: type = tuple_type (%pack_type.loc9_43) [symbolic = %tuple.type.loc9_43.2 (constants.%tuple.type.328)]
// CHECK:STDOUT:   %.loc9_54: <witness> = impl_self_witness %tuple.type.loc9_43.2, @Count [symbolic = %.loc9_54 (constants.%.9c6)]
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
// CHECK:STDOUT:       %self.param_patt.loc10_15.1: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.ef6) = value_param_pattern [symbolic = %self.param_patt.loc10_15.2 (constants.%self.param_patt.c24)]
// CHECK:STDOUT:       %self.patt.loc10_15.1: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.ef6) = wrapper_binding_pattern self, %self.param_patt.loc10_15.1 [symbolic = %self.patt.loc10_15.2 (constants.%self.patt.f46)]
// CHECK:STDOUT:       %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:       %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %.loc10_24: Core.Form = init_form %i64 [concrete = constants.%.baa]
// CHECK:STDOUT:       %self.param: @tuple.type.as.Count.impl.N.%tuple.type (%tuple.type.328) = value_param call_param0
// CHECK:STDOUT:       %.loc10_15.1: type = splice_block %Self.ref [symbolic = %tuple.type (constants.%tuple.type.328)] {
// CHECK:STDOUT:         %.loc10_15.2: type = specific_constant @tuple.type.as.Count.impl.%.loc9_43.2, @tuple.type.as.Count.impl(constants.%arity, constants.%T) [symbolic = %tuple.type (constants.%tuple.type.328)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc10_15.2 [symbolic = %tuple.type (constants.%tuple.type.328)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @tuple.type.as.Count.impl.N.%tuple.type (%tuple.type.328) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:       %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %tuple.type.as.Count.impl.Twice.decl: @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.Twice.type (%tuple.type.as.Count.impl.Twice.type) = fn_decl @tuple.type.as.Count.impl.Twice [symbolic = @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.Twice (constants.%tuple.type.as.Count.impl.Twice)] {
// CHECK:STDOUT:       %self.param_patt.loc11_12.1: @tuple.type.as.Count.impl.Twice.%pattern_type (%pattern_type.ef6) = value_param_pattern [symbolic = %self.param_patt.loc11_12.2 (constants.%self.param_patt.c24)]
// CHECK:STDOUT:       %self.patt.loc11_12.1: @tuple.type.as.Count.impl.Twice.%pattern_type (%pattern_type.ef6) = wrapper_binding_pattern self, %self.param_patt.loc11_12.1 [symbolic = %self.patt.loc11_12.2 (constants.%self.patt.f46)]
// CHECK:STDOUT:       %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:       %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %.loc11_21: Core.Form = init_form %i64 [concrete = constants.%.baa]
// CHECK:STDOUT:       %self.param: @tuple.type.as.Count.impl.Twice.%tuple.type (%tuple.type.328) = value_param call_param0
// CHECK:STDOUT:       %.loc11_12.1: type = splice_block %Self.ref [symbolic = %tuple.type (constants.%tuple.type.328)] {
// CHECK:STDOUT:         %.loc11_12.2: type = specific_constant @tuple.type.as.Count.impl.%.loc9_43.2, @tuple.type.as.Count.impl(constants.%arity, constants.%T) [symbolic = %tuple.type (constants.%tuple.type.328)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc11_12.2 [symbolic = %tuple.type (constants.%tuple.type.328)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @tuple.type.as.Count.impl.Twice.%tuple.type (%tuple.type.328) = wrapper_binding self, %self.param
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
// CHECK:STDOUT: generic fn @tuple.type.as.Count.impl.N(@tuple.type.as.Count.impl.%arity.loc9_14.2: Core.IntLiteral, @tuple.type.as.Count.impl.%T.loc9_24.2: @tuple.type.as.Count.impl.%pack_type.loc9_24 (%pack_type.601)) {
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc10_15.1: type = pack_type type, %arity [symbolic = %pack_type.loc10_15.1 (constants.%pack_type.601)]
// CHECK:STDOUT:   %T: @tuple.type.as.Count.impl.N.%pack_type.loc10_15.1 (%pack_type.601) = symbolic_binding T, 1 [symbolic = %T (constants.%T)]
// CHECK:STDOUT:   %pack_type.loc10_15.2: type = pack_type %T, %arity [symbolic = %pack_type.loc10_15.2 (constants.%pack_type.fb2)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%pack_type.loc10_15.2) [symbolic = %tuple.type (constants.%tuple.type.328)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %tuple.type [symbolic = %pattern_type (constants.%pattern_type.ef6)]
// CHECK:STDOUT:   %self.param_patt.loc10_15.2: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.ef6) = value_param_pattern [symbolic = %self.param_patt.loc10_15.2 (constants.%self.param_patt.c24)]
// CHECK:STDOUT:   %self.patt.loc10_15.2: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.ef6) = wrapper_binding_pattern self, %self.param_patt.loc10_15.2 [symbolic = %self.patt.loc10_15.2 (constants.%self.patt.f46)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type [symbolic = %require_complete (constants.%require_complete.464)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @tuple.type.as.Count.impl.N.%tuple.type (%tuple.type.328)) -> out %return.param: %i64 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:     %impl.elem0: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:     %bound_method.loc10_38.1: <bound method> = bound_method %int_7, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc10_38.2: <bound method> = bound_method %int_7, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i64 = call %bound_method.loc10_38.2(%int_7) [concrete = constants.%int_7.240]
// CHECK:STDOUT:     %.loc10_38: init %i64 = converted %int_7, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_7.240]
// CHECK:STDOUT:     return %.loc10_38
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @tuple.type.as.Count.impl.Twice(@tuple.type.as.Count.impl.%arity.loc9_14.2: Core.IntLiteral, @tuple.type.as.Count.impl.%T.loc9_24.2: @tuple.type.as.Count.impl.%pack_type.loc9_24 (%pack_type.601)) {
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc11_12.1: type = pack_type type, %arity [symbolic = %pack_type.loc11_12.1 (constants.%pack_type.601)]
// CHECK:STDOUT:   %T: @tuple.type.as.Count.impl.Twice.%pack_type.loc11_12.1 (%pack_type.601) = symbolic_binding T, 1 [symbolic = %T (constants.%T)]
// CHECK:STDOUT:   %pack_type.loc11_12.2: type = pack_type %T, %arity [symbolic = %pack_type.loc11_12.2 (constants.%pack_type.fb2)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%pack_type.loc11_12.2) [symbolic = %tuple.type (constants.%tuple.type.328)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %tuple.type [symbolic = %pattern_type (constants.%pattern_type.ef6)]
// CHECK:STDOUT:   %self.param_patt.loc11_12.2: @tuple.type.as.Count.impl.Twice.%pattern_type (%pattern_type.ef6) = value_param_pattern [symbolic = %self.param_patt.loc11_12.2 (constants.%self.param_patt.c24)]
// CHECK:STDOUT:   %self.patt.loc11_12.2: @tuple.type.as.Count.impl.Twice.%pattern_type (%pattern_type.ef6) = wrapper_binding_pattern self, %self.param_patt.loc11_12.2 [symbolic = %self.patt.loc11_12.2 (constants.%self.patt.f46)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type [symbolic = %require_complete (constants.%require_complete.464)]
// CHECK:STDOUT:   %Count.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type, @Count [symbolic = %Count.lookup_impl_witness (constants.%Count.lookup_impl_witness)]
// CHECK:STDOUT:   %Count.facet: %Count.type = facet_value %tuple.type, (%Count.lookup_impl_witness) [symbolic = %Count.facet (constants.%Count.facet.915)]
// CHECK:STDOUT:   %Count.WithSelf.N.type: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet) [symbolic = %Count.WithSelf.N.type (constants.%Count.WithSelf.N.type.d3e)]
// CHECK:STDOUT:   %.loc11_38: type = fn_type_with_self_type %Count.WithSelf.N.type, %Count.facet [symbolic = %.loc11_38 (constants.%.389)]
// CHECK:STDOUT:   %impl.elem0.loc11_38.2: @tuple.type.as.Count.impl.Twice.%.loc11_38 (%.389) = impl_witness_access %Count.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc11_38.2 (constants.%impl.elem0)]
// CHECK:STDOUT:   %specific_impl_fn.loc11_38.2: <specific function> = specific_impl_function %impl.elem0.loc11_38.2, @Count.WithSelf.N(%Count.facet) [symbolic = %specific_impl_fn.loc11_38.2 (constants.%specific_impl_fn)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @tuple.type.as.Count.impl.Twice.%tuple.type (%tuple.type.328)) -> out %return.param: %i64 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %self.ref: @tuple.type.as.Count.impl.Twice.%tuple.type (%tuple.type.328) = name_ref self, %self
// CHECK:STDOUT:     %Count.ref: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:     %N.ref: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.84d]
// CHECK:STDOUT:     %impl.elem0.loc11_38.1: @tuple.type.as.Count.impl.Twice.%.loc11_38 (%.389) = impl_witness_access constants.%Count.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc11_38.2 (constants.%impl.elem0)]
// CHECK:STDOUT:     %bound_method.loc11_38: <bound method> = bound_method %self.ref, %impl.elem0.loc11_38.1
// CHECK:STDOUT:     %specific_impl_fn.loc11_38.1: <specific function> = specific_impl_function %impl.elem0.loc11_38.1, @Count.WithSelf.N(constants.%Count.facet.915) [symbolic = %specific_impl_fn.loc11_38.2 (constants.%specific_impl_fn)]
// CHECK:STDOUT:     %bound_method.loc11_49: <bound method> = bound_method %self.ref, %specific_impl_fn.loc11_38.1
// CHECK:STDOUT:     %Count.WithSelf.N.call: init %i64 = call %bound_method.loc11_49(%self.ref)
// CHECK:STDOUT:     return %Count.WithSelf.N.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl(constants.%arity, constants.%T) {
// CHECK:STDOUT:   %arity.patt.loc9_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc9_14.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc9_24 => constants.%pack_type.601
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.8bd
// CHECK:STDOUT:   %T.patt.loc9_24.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc9_24.1 => constants.%T
// CHECK:STDOUT:   %.loc9_14.2 => constants.%.994
// CHECK:STDOUT:   %.loc9_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc9_37.2 => constants.%.3fb
// CHECK:STDOUT:   %tuple.type.loc9_43.1 => constants.%tuple.type.66f
// CHECK:STDOUT:   %tuple => constants.%tuple
// CHECK:STDOUT:   %pack_type.loc9_43 => constants.%pack_type.fb2
// CHECK:STDOUT:   %tuple.type.loc9_43.2 => constants.%tuple.type.328
// CHECK:STDOUT:   %.loc9_54 => constants.%.9c6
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
// CHECK:STDOUT:   %pack_type.loc10_15.1 => constants.%pack_type.601
// CHECK:STDOUT:   %T => constants.%T
// CHECK:STDOUT:   %pack_type.loc10_15.2 => constants.%pack_type.fb2
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.328
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.ef6
// CHECK:STDOUT:   %self.param_patt.loc10_15.2 => constants.%self.param_patt.c24
// CHECK:STDOUT:   %self.patt.loc10_15.2 => constants.%self.patt.f46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl.Twice(constants.%arity, constants.%T) {
// CHECK:STDOUT:   %arity => constants.%arity
// CHECK:STDOUT:   %pack_type.loc11_12.1 => constants.%pack_type.601
// CHECK:STDOUT:   %T => constants.%T
// CHECK:STDOUT:   %pack_type.loc11_12.2 => constants.%pack_type.fb2
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.328
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.ef6
// CHECK:STDOUT:   %self.param_patt.loc11_12.2 => constants.%self.param_patt.c24
// CHECK:STDOUT:   %self.patt.loc11_12.2 => constants.%self.patt.f46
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
// CHECK:STDOUT:   %Count.WithSelf.N.type.9d5: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Self) [symbolic]
// CHECK:STDOUT:   %Count.WithSelf.N.3d8: %Count.WithSelf.N.type.9d5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Count.assoc_type: type = assoc_entity_type @Count [concrete]
// CHECK:STDOUT:   %assoc0: %Count.assoc_type = assoc_entity element0, imports.%Main.N [concrete]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.601: type = pack_type type, %arity [symbolic]
// CHECK:STDOUT:   %T: %pack_type.601 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.5e2: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%arity, %T) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.900: %tuple.type.as.Count.impl.N.type.5e2 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %pack_type.dba: type = pack_type type, %int_3 [concrete]
// CHECK:STDOUT:   %.4bd: %pack_type.dba = pack_value (%i64, bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.601: <witness> = impl_witness imports.%Count.impl_witness_table, @tuple.type.as.Count.impl(%int_3, %.4bd) [concrete]
// CHECK:STDOUT:   %Count.facet: %Count.type = facet_value %tuple.type.2df, (%Count.impl_witness.601) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.332: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet) [concrete]
// CHECK:STDOUT:   %.bb4: type = fn_type_with_self_type %Count.WithSelf.N.type.332, %Count.facet [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.587: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%int_3, %.4bd) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.325: %tuple.type.as.Count.impl.N.type.587 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn: <specific function> = specific_function %tuple.type.as.Count.impl.N.325, @tuple.type.as.Count.impl.N(%int_3, %.4bd) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Count: type = import_ref Main//lib, Count, loaded [concrete = constants.%Count.type]
// CHECK:STDOUT:   %Main.import_ref.312: %Count.assoc_type = import_ref Main//lib, loc4_20, loaded [concrete = constants.%assoc0]
// CHECK:STDOUT:   %Main.N: @Count.WithSelf.%Count.WithSelf.N.type (%Count.WithSelf.N.type.9d5) = import_ref Main//lib, N, loaded [symbolic = @Count.WithSelf.%Count.WithSelf.N (constants.%Count.WithSelf.N.3d8)]
// CHECK:STDOUT:   %Main.import_ref.709: @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.N.type (%tuple.type.as.Count.impl.N.type.5e2) = import_ref Main//lib, loc8_28, loaded [symbolic = @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.N (constants.%tuple.type.as.Count.impl.N.900)]
// CHECK:STDOUT:   %Count.impl_witness_table = impl_witness_table (%Main.import_ref.709), @tuple.type.as.Count.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%t.param: %tuple.type.2df) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %t.ref: %tuple.type.2df = name_ref t, %t
// CHECK:STDOUT:   %Count.ref: type = name_ref Count, imports.%Main.Count [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref: %Count.assoc_type = name_ref N, imports.%Main.import_ref.312 [concrete = constants.%assoc0]
// CHECK:STDOUT:   %impl.elem0: %.bb4 = impl_witness_access constants.%Count.impl_witness.601, element0 [concrete = constants.%tuple.type.as.Count.impl.N.325]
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
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %Count.type: type = facet_type <@Count> [concrete]
// CHECK:STDOUT:   %Count.assoc_type: type = assoc_entity_type @Count [concrete]
// CHECK:STDOUT:   %assoc0.84d: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %tuple.type.0ea: type = tuple_type (%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.2df: type = tuple_type (%i64, bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.879: <witness> = impl_witness @T.as.Count.impl.%Count.impl_witness_table, @T.as.Count.impl(%i64) [concrete]
// CHECK:STDOUT:   %Count.facet.6aa: %Count.type = facet_value %i64, (%Count.impl_witness.879) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.1f1: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.6aa) [concrete]
// CHECK:STDOUT:   %.97a: type = fn_type_with_self_type %Count.WithSelf.N.type.1f1, %Count.facet.6aa [concrete]
// CHECK:STDOUT:   %T.as.Count.impl.N.type.3b3: type = fn_type @T.as.Count.impl.N, @T.as.Count.impl(%i64) [concrete]
// CHECK:STDOUT:   %T.as.Count.impl.N.64e: %T.as.Count.impl.N.type.3b3 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as.Count.impl.N.specific_fn: <specific function> = specific_function %T.as.Count.impl.N.64e, @T.as.Count.impl.N(%i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.d18: <witness> = impl_witness @tuple.type.as.Count.impl.bbe.%Count.impl_witness_table, @tuple.type.as.Count.impl.bbe(%i64, bool) [concrete]
// CHECK:STDOUT:   %Count.facet.e62: %Count.type = facet_value %tuple.type.0ea, (%Count.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.1a8: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.e62) [concrete]
// CHECK:STDOUT:   %.fdf: type = fn_type_with_self_type %Count.WithSelf.N.type.1a8, %Count.facet.e62 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.53a: type = fn_type @tuple.type.as.Count.impl.N.loc18, @tuple.type.as.Count.impl.bbe(%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.7c7: %tuple.type.as.Count.impl.N.type.53a = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.bbe: <specific function> = specific_function %tuple.type.as.Count.impl.N.7c7, @tuple.type.as.Count.impl.N.loc18(%i64, bool) [concrete]
// CHECK:STDOUT:   %pack_type.dba: type = pack_type type, %int_3.1ba [concrete]
// CHECK:STDOUT:   %.4bd: %pack_type.dba = pack_value (%i64, bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.601: <witness> = impl_witness @tuple.type.as.Count.impl.63b.%Count.impl_witness_table, @tuple.type.as.Count.impl.63b(%int_3.1ba, %.4bd) [concrete]
// CHECK:STDOUT:   %Count.facet.9df: %Count.type = facet_value %tuple.type.2df, (%Count.impl_witness.601) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.332: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.9df) [concrete]
// CHECK:STDOUT:   %.bb4: type = fn_type_with_self_type %Count.WithSelf.N.type.332, %Count.facet.9df [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.587: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.63b(%int_3.1ba, %.4bd) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.325: %tuple.type.as.Count.impl.N.type.587 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.fc1: <specific function> = specific_function %tuple.type.as.Count.impl.N.325, @tuple.type.as.Count.impl.N.loc14(%int_3.1ba, %.4bd) [concrete]
// CHECK:STDOUT:   %pack_type.258: type = pack_type type, %int_0 [concrete]
// CHECK:STDOUT:   %.942: %pack_type.258 = pack_value () [concrete]
// CHECK:STDOUT:   %Count.impl_witness.33b: <witness> = impl_witness @tuple.type.as.Count.impl.63b.%Count.impl_witness_table, @tuple.type.as.Count.impl.63b(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %Count.facet.ecd: %Count.type = facet_value %empty_tuple.type, (%Count.impl_witness.33b) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.c1b: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.ecd) [concrete]
// CHECK:STDOUT:   %.5ae: type = fn_type_with_self_type %Count.WithSelf.N.type.c1b, %Count.facet.ecd [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.575: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.63b(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.51f: %tuple.type.as.Count.impl.N.type.575 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.2d2: <specific function> = specific_function %tuple.type.as.Count.impl.N.51f, @tuple.type.as.Count.impl.N.loc14(%int_0, %.942) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%x.param: %i64, %p.param: %tuple.type.0ea, %t.param: %tuple.type.2df, %e.param: %empty_tuple.type) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Add.ref.loc23_10: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %Add.ref.loc23_14: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %Add.ref.loc23_18: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %x.ref: %i64 = name_ref x, %x
// CHECK:STDOUT:   %Count.ref.loc23_25: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc23_30: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.84d]
// CHECK:STDOUT:   %impl.elem0.loc23_23: %.97a = impl_witness_access constants.%Count.impl_witness.879, element0 [concrete = constants.%T.as.Count.impl.N.64e]
// CHECK:STDOUT:   %bound_method.loc23_23: <bound method> = bound_method %x.ref, %impl.elem0.loc23_23
// CHECK:STDOUT:   %specific_fn.loc23_23: <specific function> = specific_function %impl.elem0.loc23_23, @T.as.Count.impl.N(constants.%i64) [concrete = constants.%T.as.Count.impl.N.specific_fn]
// CHECK:STDOUT:   %bound_method.loc23_34: <bound method> = bound_method %x.ref, %specific_fn.loc23_23
// CHECK:STDOUT:   %T.as.Count.impl.N.call: init %i64 = call %bound_method.loc23_34(%x.ref)
// CHECK:STDOUT:   %.loc23_34.1: %i64 = value_of_initializer %T.as.Count.impl.N.call
// CHECK:STDOUT:   %.loc23_34.2: %i64 = converted %T.as.Count.impl.N.call, %.loc23_34.1
// CHECK:STDOUT:   %p.ref: %tuple.type.0ea = name_ref p, %p
// CHECK:STDOUT:   %Count.ref.loc23_40: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc23_45: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.84d]
// CHECK:STDOUT:   %impl.elem0.loc23_38: %.fdf = impl_witness_access constants.%Count.impl_witness.d18, element0 [concrete = constants.%tuple.type.as.Count.impl.N.7c7]
// CHECK:STDOUT:   %bound_method.loc23_38: <bound method> = bound_method %p.ref, %impl.elem0.loc23_38
// CHECK:STDOUT:   %specific_fn.loc23_38: <specific function> = specific_function %impl.elem0.loc23_38, @tuple.type.as.Count.impl.N.loc18(constants.%i64, bool) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.bbe]
// CHECK:STDOUT:   %bound_method.loc23_49: <bound method> = bound_method %p.ref, %specific_fn.loc23_38
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc23_49: init %i64 = call %bound_method.loc23_49(%p.ref)
// CHECK:STDOUT:   %.loc23_49.1: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc23_49
// CHECK:STDOUT:   %.loc23_49.2: %i64 = converted %tuple.type.as.Count.impl.N.call.loc23_49, %.loc23_49.1
// CHECK:STDOUT:   %Add.call.loc23_50: init %i64 = call %Add.ref.loc23_18(%.loc23_34.2, %.loc23_49.2)
// CHECK:STDOUT:   %.loc23_50.1: %i64 = value_of_initializer %Add.call.loc23_50
// CHECK:STDOUT:   %.loc23_50.2: %i64 = converted %Add.call.loc23_50, %.loc23_50.1
// CHECK:STDOUT:   %t.ref: %tuple.type.2df = name_ref t, %t
// CHECK:STDOUT:   %Count.ref.loc23_56: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc23_61: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.84d]
// CHECK:STDOUT:   %impl.elem0.loc23_54: %.bb4 = impl_witness_access constants.%Count.impl_witness.601, element0 [concrete = constants.%tuple.type.as.Count.impl.N.325]
// CHECK:STDOUT:   %bound_method.loc23_54: <bound method> = bound_method %t.ref, %impl.elem0.loc23_54
// CHECK:STDOUT:   %int_3.loc23_65.1: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %.loc23_65.1: %pack_type.dba = pack_value (constants.%i64, bool, constants.%i64) [concrete = constants.%.4bd]
// CHECK:STDOUT:   %int_3.loc23_65.2: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %.loc23_65.2: %pack_type.dba = pack_value (constants.%i64, bool, constants.%i64) [concrete = constants.%.4bd]
// CHECK:STDOUT:   %specific_fn.loc23_54: <specific function> = specific_function %impl.elem0.loc23_54, @tuple.type.as.Count.impl.N.loc14(constants.%int_3.1ba, constants.%.4bd) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.fc1]
// CHECK:STDOUT:   %bound_method.loc23_65: <bound method> = bound_method %t.ref, %specific_fn.loc23_54
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc23_65: init %i64 = call %bound_method.loc23_65(%t.ref)
// CHECK:STDOUT:   %.loc23_65.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc23_65
// CHECK:STDOUT:   %.loc23_65.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc23_65, %.loc23_65.3
// CHECK:STDOUT:   %Add.call.loc23_66: init %i64 = call %Add.ref.loc23_14(%.loc23_50.2, %.loc23_65.4)
// CHECK:STDOUT:   %.loc23_66.1: %i64 = value_of_initializer %Add.call.loc23_66
// CHECK:STDOUT:   %.loc23_66.2: %i64 = converted %Add.call.loc23_66, %.loc23_66.1
// CHECK:STDOUT:   %e.ref: %empty_tuple.type = name_ref e, %e
// CHECK:STDOUT:   %Count.ref.loc24: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc24: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.84d]
// CHECK:STDOUT:   %impl.elem0.loc24: %.5ae = impl_witness_access constants.%Count.impl_witness.33b, element0 [concrete = constants.%tuple.type.as.Count.impl.N.51f]
// CHECK:STDOUT:   %bound_method.loc24_15: <bound method> = bound_method %e.ref, %impl.elem0.loc24
// CHECK:STDOUT:   %int_0.loc24_26.1: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc24_26.1: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %int_0.loc24_26.2: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc24_26.2: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %specific_fn.loc24: <specific function> = specific_function %impl.elem0.loc24, @tuple.type.as.Count.impl.N.loc14(constants.%int_0, constants.%.942) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.2d2]
// CHECK:STDOUT:   %bound_method.loc24_26: <bound method> = bound_method %e.ref, %specific_fn.loc24
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc24: init %i64 = call %bound_method.loc24_26(%e.ref)
// CHECK:STDOUT:   %.loc24_26.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc24
// CHECK:STDOUT:   %.loc24_26.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc24, %.loc24_26.3
// CHECK:STDOUT:   %Add.call.loc24: init %i64 = call %Add.ref.loc23_10(%.loc23_66.2, %.loc24_26.4)
// CHECK:STDOUT:   return %Add.call.loc24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_34.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_34.2(%self.param: ref %i64) = "no_op";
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
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %Count.type: type = facet_type <@Count> [concrete]
// CHECK:STDOUT:   %Count.assoc_type: type = assoc_entity_type @Count [concrete]
// CHECK:STDOUT:   %assoc0.84d: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %tuple.type.0ea: type = tuple_type (%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.2df: type = tuple_type (%i64, bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.879: <witness> = impl_witness @T.as.Count.impl.%Count.impl_witness_table, @T.as.Count.impl(%i64) [concrete]
// CHECK:STDOUT:   %Count.facet.6aa: %Count.type = facet_value %i64, (%Count.impl_witness.879) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.1f1: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.6aa) [concrete]
// CHECK:STDOUT:   %.97a: type = fn_type_with_self_type %Count.WithSelf.N.type.1f1, %Count.facet.6aa [concrete]
// CHECK:STDOUT:   %T.as.Count.impl.N.type.3b3: type = fn_type @T.as.Count.impl.N, @T.as.Count.impl(%i64) [concrete]
// CHECK:STDOUT:   %T.as.Count.impl.N.64e: %T.as.Count.impl.N.type.3b3 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as.Count.impl.N.specific_fn: <specific function> = specific_function %T.as.Count.impl.N.64e, @T.as.Count.impl.N(%i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.d18: <witness> = impl_witness @tuple.type.as.Count.impl.bbe.%Count.impl_witness_table, @tuple.type.as.Count.impl.bbe(%i64, bool) [concrete]
// CHECK:STDOUT:   %Count.facet.e62: %Count.type = facet_value %tuple.type.0ea, (%Count.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.1a8: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.e62) [concrete]
// CHECK:STDOUT:   %.fdf: type = fn_type_with_self_type %Count.WithSelf.N.type.1a8, %Count.facet.e62 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.53a: type = fn_type @tuple.type.as.Count.impl.N.loc10, @tuple.type.as.Count.impl.bbe(%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.7c7: %tuple.type.as.Count.impl.N.type.53a = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.bbe: <specific function> = specific_function %tuple.type.as.Count.impl.N.7c7, @tuple.type.as.Count.impl.N.loc10(%i64, bool) [concrete]
// CHECK:STDOUT:   %pack_type.dba: type = pack_type type, %int_3.1ba [concrete]
// CHECK:STDOUT:   %.4bd: %pack_type.dba = pack_value (%i64, bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.601: <witness> = impl_witness @tuple.type.as.Count.impl.63b.%Count.impl_witness_table, @tuple.type.as.Count.impl.63b(%int_3.1ba, %.4bd) [concrete]
// CHECK:STDOUT:   %Count.facet.9df: %Count.type = facet_value %tuple.type.2df, (%Count.impl_witness.601) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.332: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.9df) [concrete]
// CHECK:STDOUT:   %.bb4: type = fn_type_with_self_type %Count.WithSelf.N.type.332, %Count.facet.9df [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.587: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.63b(%int_3.1ba, %.4bd) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.325: %tuple.type.as.Count.impl.N.type.587 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.fc1: <specific function> = specific_function %tuple.type.as.Count.impl.N.325, @tuple.type.as.Count.impl.N.loc14(%int_3.1ba, %.4bd) [concrete]
// CHECK:STDOUT:   %pack_type.258: type = pack_type type, %int_0 [concrete]
// CHECK:STDOUT:   %.942: %pack_type.258 = pack_value () [concrete]
// CHECK:STDOUT:   %Count.impl_witness.33b: <witness> = impl_witness @tuple.type.as.Count.impl.63b.%Count.impl_witness_table, @tuple.type.as.Count.impl.63b(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %Count.facet.ecd: %Count.type = facet_value %empty_tuple.type, (%Count.impl_witness.33b) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.c1b: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.ecd) [concrete]
// CHECK:STDOUT:   %.5ae: type = fn_type_with_self_type %Count.WithSelf.N.type.c1b, %Count.facet.ecd [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.575: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.63b(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.51f: %tuple.type.as.Count.impl.N.type.575 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.2d2: <specific function> = specific_function %tuple.type.as.Count.impl.N.51f, @tuple.type.as.Count.impl.N.loc14(%int_0, %.942) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%x.param: %i64, %p.param: %tuple.type.0ea, %t.param: %tuple.type.2df, %e.param: %empty_tuple.type) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Add.ref.loc23_10: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %Add.ref.loc23_14: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %Add.ref.loc23_18: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %x.ref: %i64 = name_ref x, %x
// CHECK:STDOUT:   %Count.ref.loc23_25: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc23_30: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.84d]
// CHECK:STDOUT:   %impl.elem0.loc23_23: %.97a = impl_witness_access constants.%Count.impl_witness.879, element0 [concrete = constants.%T.as.Count.impl.N.64e]
// CHECK:STDOUT:   %bound_method.loc23_23: <bound method> = bound_method %x.ref, %impl.elem0.loc23_23
// CHECK:STDOUT:   %specific_fn.loc23_23: <specific function> = specific_function %impl.elem0.loc23_23, @T.as.Count.impl.N(constants.%i64) [concrete = constants.%T.as.Count.impl.N.specific_fn]
// CHECK:STDOUT:   %bound_method.loc23_34: <bound method> = bound_method %x.ref, %specific_fn.loc23_23
// CHECK:STDOUT:   %T.as.Count.impl.N.call: init %i64 = call %bound_method.loc23_34(%x.ref)
// CHECK:STDOUT:   %.loc23_34.1: %i64 = value_of_initializer %T.as.Count.impl.N.call
// CHECK:STDOUT:   %.loc23_34.2: %i64 = converted %T.as.Count.impl.N.call, %.loc23_34.1
// CHECK:STDOUT:   %p.ref: %tuple.type.0ea = name_ref p, %p
// CHECK:STDOUT:   %Count.ref.loc23_40: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc23_45: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.84d]
// CHECK:STDOUT:   %impl.elem0.loc23_38: %.fdf = impl_witness_access constants.%Count.impl_witness.d18, element0 [concrete = constants.%tuple.type.as.Count.impl.N.7c7]
// CHECK:STDOUT:   %bound_method.loc23_38: <bound method> = bound_method %p.ref, %impl.elem0.loc23_38
// CHECK:STDOUT:   %specific_fn.loc23_38: <specific function> = specific_function %impl.elem0.loc23_38, @tuple.type.as.Count.impl.N.loc10(constants.%i64, bool) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.bbe]
// CHECK:STDOUT:   %bound_method.loc23_49: <bound method> = bound_method %p.ref, %specific_fn.loc23_38
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc23_49: init %i64 = call %bound_method.loc23_49(%p.ref)
// CHECK:STDOUT:   %.loc23_49.1: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc23_49
// CHECK:STDOUT:   %.loc23_49.2: %i64 = converted %tuple.type.as.Count.impl.N.call.loc23_49, %.loc23_49.1
// CHECK:STDOUT:   %Add.call.loc23_50: init %i64 = call %Add.ref.loc23_18(%.loc23_34.2, %.loc23_49.2)
// CHECK:STDOUT:   %.loc23_50.1: %i64 = value_of_initializer %Add.call.loc23_50
// CHECK:STDOUT:   %.loc23_50.2: %i64 = converted %Add.call.loc23_50, %.loc23_50.1
// CHECK:STDOUT:   %t.ref: %tuple.type.2df = name_ref t, %t
// CHECK:STDOUT:   %Count.ref.loc23_56: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc23_61: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.84d]
// CHECK:STDOUT:   %impl.elem0.loc23_54: %.bb4 = impl_witness_access constants.%Count.impl_witness.601, element0 [concrete = constants.%tuple.type.as.Count.impl.N.325]
// CHECK:STDOUT:   %bound_method.loc23_54: <bound method> = bound_method %t.ref, %impl.elem0.loc23_54
// CHECK:STDOUT:   %int_3.loc23_65.1: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %.loc23_65.1: %pack_type.dba = pack_value (constants.%i64, bool, constants.%i64) [concrete = constants.%.4bd]
// CHECK:STDOUT:   %int_3.loc23_65.2: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %.loc23_65.2: %pack_type.dba = pack_value (constants.%i64, bool, constants.%i64) [concrete = constants.%.4bd]
// CHECK:STDOUT:   %specific_fn.loc23_54: <specific function> = specific_function %impl.elem0.loc23_54, @tuple.type.as.Count.impl.N.loc14(constants.%int_3.1ba, constants.%.4bd) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.fc1]
// CHECK:STDOUT:   %bound_method.loc23_65: <bound method> = bound_method %t.ref, %specific_fn.loc23_54
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc23_65: init %i64 = call %bound_method.loc23_65(%t.ref)
// CHECK:STDOUT:   %.loc23_65.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc23_65
// CHECK:STDOUT:   %.loc23_65.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc23_65, %.loc23_65.3
// CHECK:STDOUT:   %Add.call.loc23_66: init %i64 = call %Add.ref.loc23_14(%.loc23_50.2, %.loc23_65.4)
// CHECK:STDOUT:   %.loc23_66.1: %i64 = value_of_initializer %Add.call.loc23_66
// CHECK:STDOUT:   %.loc23_66.2: %i64 = converted %Add.call.loc23_66, %.loc23_66.1
// CHECK:STDOUT:   %e.ref: %empty_tuple.type = name_ref e, %e
// CHECK:STDOUT:   %Count.ref.loc24: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc24: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.84d]
// CHECK:STDOUT:   %impl.elem0.loc24: %.5ae = impl_witness_access constants.%Count.impl_witness.33b, element0 [concrete = constants.%tuple.type.as.Count.impl.N.51f]
// CHECK:STDOUT:   %bound_method.loc24_15: <bound method> = bound_method %e.ref, %impl.elem0.loc24
// CHECK:STDOUT:   %int_0.loc24_26.1: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc24_26.1: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %int_0.loc24_26.2: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc24_26.2: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %specific_fn.loc24: <specific function> = specific_function %impl.elem0.loc24, @tuple.type.as.Count.impl.N.loc14(constants.%int_0, constants.%.942) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.2d2]
// CHECK:STDOUT:   %bound_method.loc24_26: <bound method> = bound_method %e.ref, %specific_fn.loc24
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc24: init %i64 = call %bound_method.loc24_26(%e.ref)
// CHECK:STDOUT:   %.loc24_26.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc24
// CHECK:STDOUT:   %.loc24_26.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc24, %.loc24_26.3
// CHECK:STDOUT:   %Add.call.loc24: init %i64 = call %Add.ref.loc23_10(%.loc23_66.2, %.loc24_26.4)
// CHECK:STDOUT:   return %Add.call.loc24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_34.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_34.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- rank_elements_after.carbon = $rank_elements_after
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Add.type: type = fn_type @Add [concrete]
// CHECK:STDOUT:   %Add: %Add.type = struct_value () [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %Count.type: type = facet_type <@Count> [concrete]
// CHECK:STDOUT:   %Count.assoc_type: type = assoc_entity_type @Count [concrete]
// CHECK:STDOUT:   %assoc0.84d: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %tuple.type.0ea: type = tuple_type (%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.adc: type = tuple_type (bool, %i64) [concrete]
// CHECK:STDOUT:   %tuple.type.bc0: type = tuple_type (bool) [concrete]
// CHECK:STDOUT:   %pack_type.150: type = pack_type type, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %.879: %pack_type.150 = pack_value (%i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.cb5: <witness> = impl_witness @tuple.type.as.Count.impl.bbf.%Count.impl_witness_table, @tuple.type.as.Count.impl.bbf(%int_1.5b8, %.879) [concrete]
// CHECK:STDOUT:   %Count.facet.f7a: %Count.type = facet_value %tuple.type.0ea, (%Count.impl_witness.cb5) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.66b: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.f7a) [concrete]
// CHECK:STDOUT:   %.b57: type = fn_type_with_self_type %Count.WithSelf.N.type.66b, %Count.facet.f7a [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.f22: type = fn_type @tuple.type.as.Count.impl.N.loc10, @tuple.type.as.Count.impl.bbf(%int_1.5b8, %.879) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.c38: %tuple.type.as.Count.impl.N.type.f22 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.bd8: <specific function> = specific_function %tuple.type.as.Count.impl.N.c38, @tuple.type.as.Count.impl.N.loc10(%int_1.5b8, %.879) [concrete]
// CHECK:STDOUT:   %pack_type.b7f: type = pack_type type, %int_2.ecc [concrete]
// CHECK:STDOUT:   %.037: %pack_type.b7f = pack_value (bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.d77: <witness> = impl_witness @tuple.type.as.Count.impl.63b.%Count.impl_witness_table, @tuple.type.as.Count.impl.63b(%int_2.ecc, %.037) [concrete]
// CHECK:STDOUT:   %Count.facet.b46: %Count.type = facet_value %tuple.type.adc, (%Count.impl_witness.d77) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.7f4: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.b46) [concrete]
// CHECK:STDOUT:   %.82f: type = fn_type_with_self_type %Count.WithSelf.N.type.7f4, %Count.facet.b46 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.600: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.63b(%int_2.ecc, %.037) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.386: %tuple.type.as.Count.impl.N.type.600 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.514: <specific function> = specific_function %tuple.type.as.Count.impl.N.386, @tuple.type.as.Count.impl.N.loc14(%int_2.ecc, %.037) [concrete]
// CHECK:STDOUT:   %pack_type.258: type = pack_type type, %int_0 [concrete]
// CHECK:STDOUT:   %.942: %pack_type.258 = pack_value () [concrete]
// CHECK:STDOUT:   %Count.impl_witness.083: <witness> = impl_witness @tuple.type.as.Count.impl.bbf.%Count.impl_witness_table, @tuple.type.as.Count.impl.bbf(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %Count.facet.caf: %Count.type = facet_value %tuple.type.bc0, (%Count.impl_witness.083) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.4c5: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.caf) [concrete]
// CHECK:STDOUT:   %.68e: type = fn_type_with_self_type %Count.WithSelf.N.type.4c5, %Count.facet.caf [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.3c9: type = fn_type @tuple.type.as.Count.impl.N.loc10, @tuple.type.as.Count.impl.bbf(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.26c: %tuple.type.as.Count.impl.N.type.3c9 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.cb5: <specific function> = specific_function %tuple.type.as.Count.impl.N.26c, @tuple.type.as.Count.impl.N.loc10(%int_0, %.942) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%a.param: %tuple.type.0ea, %b.param: %tuple.type.adc, %c.param: %tuple.type.bc0) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Add.ref.loc19_10: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %Add.ref.loc19_14: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %a.ref: %tuple.type.0ea = name_ref a, %a
// CHECK:STDOUT:   %Count.ref.loc19_21: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc19_26: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.84d]
// CHECK:STDOUT:   %impl.elem0.loc19_19: %.b57 = impl_witness_access constants.%Count.impl_witness.cb5, element0 [concrete = constants.%tuple.type.as.Count.impl.N.c38]
// CHECK:STDOUT:   %bound_method.loc19_19: <bound method> = bound_method %a.ref, %impl.elem0.loc19_19
// CHECK:STDOUT:   %int_1.loc19_30.1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc19_30.1: %pack_type.150 = pack_value (constants.%i64) [concrete = constants.%.879]
// CHECK:STDOUT:   %int_1.loc19_30.2: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc19_30.2: %pack_type.150 = pack_value (constants.%i64) [concrete = constants.%.879]
// CHECK:STDOUT:   %specific_fn.loc19_19: <specific function> = specific_function %impl.elem0.loc19_19, @tuple.type.as.Count.impl.N.loc10(constants.%int_1.5b8, constants.%.879) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.bd8]
// CHECK:STDOUT:   %bound_method.loc19_30: <bound method> = bound_method %a.ref, %specific_fn.loc19_19
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc19_30: init %i64 = call %bound_method.loc19_30(%a.ref)
// CHECK:STDOUT:   %.loc19_30.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc19_30
// CHECK:STDOUT:   %.loc19_30.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc19_30, %.loc19_30.3
// CHECK:STDOUT:   %b.ref: %tuple.type.adc = name_ref b, %b
// CHECK:STDOUT:   %Count.ref.loc19_36: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc19_41: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.84d]
// CHECK:STDOUT:   %impl.elem0.loc19_34: %.82f = impl_witness_access constants.%Count.impl_witness.d77, element0 [concrete = constants.%tuple.type.as.Count.impl.N.386]
// CHECK:STDOUT:   %bound_method.loc19_34: <bound method> = bound_method %b.ref, %impl.elem0.loc19_34
// CHECK:STDOUT:   %int_2.loc19_45.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc19_45.1: %pack_type.b7f = pack_value (bool, constants.%i64) [concrete = constants.%.037]
// CHECK:STDOUT:   %int_2.loc19_45.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc19_45.2: %pack_type.b7f = pack_value (bool, constants.%i64) [concrete = constants.%.037]
// CHECK:STDOUT:   %specific_fn.loc19_34: <specific function> = specific_function %impl.elem0.loc19_34, @tuple.type.as.Count.impl.N.loc14(constants.%int_2.ecc, constants.%.037) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.514]
// CHECK:STDOUT:   %bound_method.loc19_45: <bound method> = bound_method %b.ref, %specific_fn.loc19_34
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc19_45: init %i64 = call %bound_method.loc19_45(%b.ref)
// CHECK:STDOUT:   %.loc19_45.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc19_45
// CHECK:STDOUT:   %.loc19_45.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc19_45, %.loc19_45.3
// CHECK:STDOUT:   %Add.call.loc19_46: init %i64 = call %Add.ref.loc19_14(%.loc19_30.4, %.loc19_45.4)
// CHECK:STDOUT:   %.loc19_46.1: %i64 = value_of_initializer %Add.call.loc19_46
// CHECK:STDOUT:   %.loc19_46.2: %i64 = converted %Add.call.loc19_46, %.loc19_46.1
// CHECK:STDOUT:   %c.ref: %tuple.type.bc0 = name_ref c, %c
// CHECK:STDOUT:   %Count.ref.loc19_52: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc19_57: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.84d]
// CHECK:STDOUT:   %impl.elem0.loc19_50: %.68e = impl_witness_access constants.%Count.impl_witness.083, element0 [concrete = constants.%tuple.type.as.Count.impl.N.26c]
// CHECK:STDOUT:   %bound_method.loc19_50: <bound method> = bound_method %c.ref, %impl.elem0.loc19_50
// CHECK:STDOUT:   %int_0.loc19_61.1: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc19_61.1: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %int_0.loc19_61.2: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc19_61.2: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %specific_fn.loc19_50: <specific function> = specific_function %impl.elem0.loc19_50, @tuple.type.as.Count.impl.N.loc10(constants.%int_0, constants.%.942) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.cb5]
// CHECK:STDOUT:   %bound_method.loc19_61: <bound method> = bound_method %c.ref, %specific_fn.loc19_50
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc19_61: init %i64 = call %bound_method.loc19_61(%c.ref)
// CHECK:STDOUT:   %.loc19_61.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc19_61
// CHECK:STDOUT:   %.loc19_61.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc19_61, %.loc19_61.3
// CHECK:STDOUT:   %Add.call.loc19_62: init %i64 = call %Add.ref.loc19_10(%.loc19_46.2, %.loc19_61.4)
// CHECK:STDOUT:   return %Add.call.loc19_62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_30.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_30.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- rank_elements_after_reversed.carbon = $rank_elements_after_reversed
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Add.type: type = fn_type @Add [concrete]
// CHECK:STDOUT:   %Add: %Add.type = struct_value () [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %Count.type: type = facet_type <@Count> [concrete]
// CHECK:STDOUT:   %Count.assoc_type: type = assoc_entity_type @Count [concrete]
// CHECK:STDOUT:   %assoc0.84d: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %tuple.type.0ea: type = tuple_type (%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.adc: type = tuple_type (bool, %i64) [concrete]
// CHECK:STDOUT:   %tuple.type.bc0: type = tuple_type (bool) [concrete]
// CHECK:STDOUT:   %pack_type.150: type = pack_type type, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %.879: %pack_type.150 = pack_value (%i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.cb5: <witness> = impl_witness @tuple.type.as.Count.impl.bbf.%Count.impl_witness_table, @tuple.type.as.Count.impl.bbf(%int_1.5b8, %.879) [concrete]
// CHECK:STDOUT:   %Count.facet.f7a: %Count.type = facet_value %tuple.type.0ea, (%Count.impl_witness.cb5) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.66b: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.f7a) [concrete]
// CHECK:STDOUT:   %.b57: type = fn_type_with_self_type %Count.WithSelf.N.type.66b, %Count.facet.f7a [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.f22: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.bbf(%int_1.5b8, %.879) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.c38: %tuple.type.as.Count.impl.N.type.f22 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.bd8: <specific function> = specific_function %tuple.type.as.Count.impl.N.c38, @tuple.type.as.Count.impl.N.loc14(%int_1.5b8, %.879) [concrete]
// CHECK:STDOUT:   %pack_type.b7f: type = pack_type type, %int_2.ecc [concrete]
// CHECK:STDOUT:   %.037: %pack_type.b7f = pack_value (bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.d77: <witness> = impl_witness @tuple.type.as.Count.impl.63b.%Count.impl_witness_table, @tuple.type.as.Count.impl.63b(%int_2.ecc, %.037) [concrete]
// CHECK:STDOUT:   %Count.facet.b46: %Count.type = facet_value %tuple.type.adc, (%Count.impl_witness.d77) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.7f4: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.b46) [concrete]
// CHECK:STDOUT:   %.82f: type = fn_type_with_self_type %Count.WithSelf.N.type.7f4, %Count.facet.b46 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.600: type = fn_type @tuple.type.as.Count.impl.N.loc10, @tuple.type.as.Count.impl.63b(%int_2.ecc, %.037) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.386: %tuple.type.as.Count.impl.N.type.600 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.514: <specific function> = specific_function %tuple.type.as.Count.impl.N.386, @tuple.type.as.Count.impl.N.loc10(%int_2.ecc, %.037) [concrete]
// CHECK:STDOUT:   %pack_type.258: type = pack_type type, %int_0 [concrete]
// CHECK:STDOUT:   %.942: %pack_type.258 = pack_value () [concrete]
// CHECK:STDOUT:   %Count.impl_witness.083: <witness> = impl_witness @tuple.type.as.Count.impl.bbf.%Count.impl_witness_table, @tuple.type.as.Count.impl.bbf(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %Count.facet.caf: %Count.type = facet_value %tuple.type.bc0, (%Count.impl_witness.083) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.4c5: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.caf) [concrete]
// CHECK:STDOUT:   %.68e: type = fn_type_with_self_type %Count.WithSelf.N.type.4c5, %Count.facet.caf [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.3c9: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.bbf(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.26c: %tuple.type.as.Count.impl.N.type.3c9 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.cb5: <specific function> = specific_function %tuple.type.as.Count.impl.N.26c, @tuple.type.as.Count.impl.N.loc14(%int_0, %.942) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%a.param: %tuple.type.0ea, %b.param: %tuple.type.adc, %c.param: %tuple.type.bc0) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Add.ref.loc19_10: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %Add.ref.loc19_14: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %a.ref: %tuple.type.0ea = name_ref a, %a
// CHECK:STDOUT:   %Count.ref.loc19_21: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc19_26: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.84d]
// CHECK:STDOUT:   %impl.elem0.loc19_19: %.b57 = impl_witness_access constants.%Count.impl_witness.cb5, element0 [concrete = constants.%tuple.type.as.Count.impl.N.c38]
// CHECK:STDOUT:   %bound_method.loc19_19: <bound method> = bound_method %a.ref, %impl.elem0.loc19_19
// CHECK:STDOUT:   %int_1.loc19_30.1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc19_30.1: %pack_type.150 = pack_value (constants.%i64) [concrete = constants.%.879]
// CHECK:STDOUT:   %int_1.loc19_30.2: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc19_30.2: %pack_type.150 = pack_value (constants.%i64) [concrete = constants.%.879]
// CHECK:STDOUT:   %specific_fn.loc19_19: <specific function> = specific_function %impl.elem0.loc19_19, @tuple.type.as.Count.impl.N.loc14(constants.%int_1.5b8, constants.%.879) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.bd8]
// CHECK:STDOUT:   %bound_method.loc19_30: <bound method> = bound_method %a.ref, %specific_fn.loc19_19
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc19_30: init %i64 = call %bound_method.loc19_30(%a.ref)
// CHECK:STDOUT:   %.loc19_30.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc19_30
// CHECK:STDOUT:   %.loc19_30.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc19_30, %.loc19_30.3
// CHECK:STDOUT:   %b.ref: %tuple.type.adc = name_ref b, %b
// CHECK:STDOUT:   %Count.ref.loc19_36: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc19_41: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.84d]
// CHECK:STDOUT:   %impl.elem0.loc19_34: %.82f = impl_witness_access constants.%Count.impl_witness.d77, element0 [concrete = constants.%tuple.type.as.Count.impl.N.386]
// CHECK:STDOUT:   %bound_method.loc19_34: <bound method> = bound_method %b.ref, %impl.elem0.loc19_34
// CHECK:STDOUT:   %int_2.loc19_45.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc19_45.1: %pack_type.b7f = pack_value (bool, constants.%i64) [concrete = constants.%.037]
// CHECK:STDOUT:   %int_2.loc19_45.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc19_45.2: %pack_type.b7f = pack_value (bool, constants.%i64) [concrete = constants.%.037]
// CHECK:STDOUT:   %specific_fn.loc19_34: <specific function> = specific_function %impl.elem0.loc19_34, @tuple.type.as.Count.impl.N.loc10(constants.%int_2.ecc, constants.%.037) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.514]
// CHECK:STDOUT:   %bound_method.loc19_45: <bound method> = bound_method %b.ref, %specific_fn.loc19_34
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc19_45: init %i64 = call %bound_method.loc19_45(%b.ref)
// CHECK:STDOUT:   %.loc19_45.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc19_45
// CHECK:STDOUT:   %.loc19_45.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc19_45, %.loc19_45.3
// CHECK:STDOUT:   %Add.call.loc19_46: init %i64 = call %Add.ref.loc19_14(%.loc19_30.4, %.loc19_45.4)
// CHECK:STDOUT:   %.loc19_46.1: %i64 = value_of_initializer %Add.call.loc19_46
// CHECK:STDOUT:   %.loc19_46.2: %i64 = converted %Add.call.loc19_46, %.loc19_46.1
// CHECK:STDOUT:   %c.ref: %tuple.type.bc0 = name_ref c, %c
// CHECK:STDOUT:   %Count.ref.loc19_52: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc19_57: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.84d]
// CHECK:STDOUT:   %impl.elem0.loc19_50: %.68e = impl_witness_access constants.%Count.impl_witness.083, element0 [concrete = constants.%tuple.type.as.Count.impl.N.26c]
// CHECK:STDOUT:   %bound_method.loc19_50: <bound method> = bound_method %c.ref, %impl.elem0.loc19_50
// CHECK:STDOUT:   %int_0.loc19_61.1: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc19_61.1: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %int_0.loc19_61.2: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc19_61.2: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %specific_fn.loc19_50: <specific function> = specific_function %impl.elem0.loc19_50, @tuple.type.as.Count.impl.N.loc14(constants.%int_0, constants.%.942) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.cb5]
// CHECK:STDOUT:   %bound_method.loc19_61: <bound method> = bound_method %c.ref, %specific_fn.loc19_50
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc19_61: init %i64 = call %bound_method.loc19_61(%c.ref)
// CHECK:STDOUT:   %.loc19_61.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc19_61
// CHECK:STDOUT:   %.loc19_61.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc19_61, %.loc19_61.3
// CHECK:STDOUT:   %Add.call.loc19_62: init %i64 = call %Add.ref.loc19_10(%.loc19_46.2, %.loc19_61.4)
// CHECK:STDOUT:   return %Add.call.loc19_62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_30.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_30.2(%self.param: ref %i64) = "no_op";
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
// CHECK:STDOUT:   %assoc0.606: %HasN.assoc_type = assoc_entity element0, @HasN.WithSelf.%N [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.352: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.352) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6b9: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.b6d: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6b9, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125 = struct_value () [concrete]
// CHECK:STDOUT:   %.baa: Core.Form = init_form %i64 [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %return.param_patt.e00: %pattern_type.c0e = out_param_pattern [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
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
// CHECK:STDOUT:   %pack_type.114: type = pack_type %HasN.type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.3ae: type = pattern_type %pack_type.114 [symbolic]
// CHECK:STDOUT:   %T.patt.ccd: %pattern_type.3ae = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.f02: %pack_type.114 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.77e: %pattern_type.3ae = pack_expansion_pattern %T.patt.ccd, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.c9b1: %HasN.type = pack_element %T.f02, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.610: type = tuple_type (%pack_type.114) [symbolic]
// CHECK:STDOUT:   %tuple.1bd: %tuple.type.610 = tuple_value (%T.f02) [symbolic]
// CHECK:STDOUT:   %pack_type.4c6: type = pack_type %T.f02, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.f33: type = tuple_type (%pack_type.4c6) [symbolic]
// CHECK:STDOUT:   %.5c0: <witness> = impl_self_witness %tuple.type.f33, @Sum [symbolic]
// CHECK:STDOUT:   %Sum.impl_witness.b40: <witness> = impl_witness @tuple.type.as.Sum.impl.%Sum.impl_witness_table, @tuple.type.as.Sum.impl(%arity, %T.f02) [symbolic]
// CHECK:STDOUT:   %pattern_type.b7c: type = pattern_type %tuple.type.f33 [symbolic]
// CHECK:STDOUT:   %self.param_patt.de8: %pattern_type.b7c = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.08e: %pattern_type.b7c = wrapper_binding_pattern self, %self.param_patt.de8 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.type.f2b: type = fn_type @tuple.type.as.Sum.impl.Get, @tuple.type.as.Sum.impl(%arity, %T.f02) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.bf1: %tuple.type.as.Sum.impl.Get.type.f2b = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.6bb: <witness> = require_complete_type %tuple.type.f33 [symbolic]
// CHECK:STDOUT:   %s.patt: %pattern_type.c0e = ref_binding_pattern s [concrete]
// CHECK:STDOUT:   %s.var_patt: %pattern_type.c0e = var_pattern %s.patt [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.491: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %bound_method.b36: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %as_type.166: type = facet_access_type %.c9b1 [symbolic]
// CHECK:STDOUT:   %HasN.lookup_impl_witness.1f7: <witness> = lookup_impl_witness %.c9b1, @HasN [symbolic]
// CHECK:STDOUT:   %impl.elem0.f5c: %i64 = impl_witness_access %HasN.lookup_impl_witness.1f7, element0 [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.705: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i64, (%Copy.impl_witness.705) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.751: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.85d: type = fn_type_with_self_type %Copy.WithSelf.Op.type.751, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.49e: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.7f0: %Int.as.Copy.impl.Op.type.49e = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.7f0, @Int.as.Copy.impl.Op(%int_64) [concrete]
// CHECK:STDOUT:   %tuple.type.2df: type = tuple_type (%i64, bool, %i64) [concrete]
// CHECK:STDOUT:   %pattern_type.df3: type = pattern_type %tuple.type.2df [concrete]
// CHECK:STDOUT:   %pack_type.9ad: type = pack_type %HasN.type, %int_3.1ba [concrete]
// CHECK:STDOUT:   %.85b: %pack_type.9ad = pack_value (%HasN.facet.cb9, %HasN.facet.cee, %HasN.facet.cb9) [concrete]
// CHECK:STDOUT:   %pattern_type.bac: type = pattern_type %pack_type.9ad [concrete]
// CHECK:STDOUT:   %T.patt.176: %pattern_type.bac = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.0e2: %pattern_type.bac = pack_expansion_pattern %T.patt.176, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4eb: %HasN.type = pack_element %.85b, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.d67: type = tuple_type (%HasN.type, %HasN.type, %HasN.type) [concrete]
// CHECK:STDOUT:   %tuple.c14: %tuple.type.d67 = tuple_value (%HasN.facet.cb9, %HasN.facet.cee, %HasN.facet.cb9) [concrete]
// CHECK:STDOUT:   %pack_type.d34: type = pack_type %.85b, %int_3.1ba [concrete]
// CHECK:STDOUT:   %.709: <witness> = impl_self_witness %tuple.type.2df, @Sum [symbolic_self]
// CHECK:STDOUT:   %Sum.impl_witness.512: <witness> = impl_witness @tuple.type.as.Sum.impl.%Sum.impl_witness_table, @tuple.type.as.Sum.impl(%int_3.1ba, %.85b) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.type.197: type = fn_type @tuple.type.as.Sum.impl.Get, @tuple.type.as.Sum.impl(%int_3.1ba, %.85b) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.b7a: %tuple.type.as.Sum.impl.Get.type.197 = struct_value () [concrete]
// CHECK:STDOUT:   %self.param_patt.c66: %pattern_type.df3 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.94a: %pattern_type.df3 = wrapper_binding_pattern self, %self.param_patt.c66 [concrete]
// CHECK:STDOUT:   %complete_type.88d: <witness> = complete_type_witness %tuple.type.2df [concrete]
// CHECK:STDOUT:   %as_type.69b: type = facet_access_type %.4eb [symbolic]
// CHECK:STDOUT:   %HasN.lookup_impl_witness.fd9: <witness> = lookup_impl_witness %.4eb, @HasN [symbolic]
// CHECK:STDOUT:   %impl.elem0.9a1: %i64 = impl_witness_access %HasN.lookup_impl_witness.fd9, element0 [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @tuple.type.as.Sum.impl [concrete] {
// CHECK:STDOUT:     %arity.patt.loc16_14.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc16_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc16_24.1: @tuple.type.as.Sum.impl.%pattern_type (%pattern_type.3ae) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc16_24.2 (constants.%T.patt.ccd)]
// CHECK:STDOUT:     %.loc16_14.1: @tuple.type.as.Sum.impl.%pattern_type (%pattern_type.3ae) = pack_expansion_pattern %T.patt.loc16_24.1, %arity.patt.loc16_14.1 [symbolic = %.loc16_14.2 (constants.%.77e)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc16_43.1: @tuple.type.as.Sum.impl.%tuple.type.loc16_43.1 (%tuple.type.610) = tuple_literal (constants.%T.f02) [symbolic = %tuple (constants.%tuple.1bd)]
// CHECK:STDOUT:     %.loc16_43.2: type = converted %.loc16_43.1, constants.%tuple.type.f33 [symbolic = %tuple.type.loc16_43.2 (constants.%tuple.type.f33)]
// CHECK:STDOUT:     %Sum.ref: type = name_ref Sum, file.%Sum.decl [concrete = constants.%Sum.type]
// CHECK:STDOUT:     %arity.loc16_14.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc16_14.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc16_26: type = splice_block %HasN.ref [concrete = constants.%HasN.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %HasN.ref: type = name_ref HasN, file.%HasN.decl [concrete = constants.%HasN.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc16_24.2: @tuple.type.as.Sum.impl.%pack_type.loc16_24 (%pack_type.114) = symbolic_binding T, 1 [symbolic = %T.loc16_24.1 (constants.%T.f02)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc16: <witness> = impl_self_witness @tuple.type.as.Sum.impl.%.loc16_43.2, @Sum [symbolic = @tuple.type.as.Sum.impl.%.loc16_52 (constants.%.5c0)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic impl @tuple.type.as.Sum.impl(%arity.loc16_14.2: Core.IntLiteral, %T.loc16_24.2: @tuple.type.as.Sum.impl.%pack_type.loc16_24 (%pack_type.114)) {
// CHECK:STDOUT:   %arity.patt.loc16_14.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc16_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc16_14.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc16_14.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc16_24: type = pack_type constants.%HasN.type, %arity.loc16_14.1 [symbolic = %pack_type.loc16_24 (constants.%pack_type.114)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %pack_type.loc16_24 [symbolic = %pattern_type (constants.%pattern_type.3ae)]
// CHECK:STDOUT:   %T.patt.loc16_24.2: @tuple.type.as.Sum.impl.%pattern_type (%pattern_type.3ae) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc16_24.2 (constants.%T.patt.ccd)]
// CHECK:STDOUT:   %T.loc16_24.1: @tuple.type.as.Sum.impl.%pack_type.loc16_24 (%pack_type.114) = symbolic_binding T, 1 [symbolic = %T.loc16_24.1 (constants.%T.f02)]
// CHECK:STDOUT:   %.loc16_14.2: @tuple.type.as.Sum.impl.%pattern_type (%pattern_type.3ae) = pack_expansion_pattern %T.patt.loc16_24.2, %arity.patt.loc16_14.2 [symbolic = %.loc16_14.2 (constants.%.77e)]
// CHECK:STDOUT:   %.loc16_37.1: Core.IntLiteral = pack_index [symbolic = %.loc16_37.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc16_37.2: %HasN.type = pack_element %T.loc16_24.1, %.loc16_37.1 [symbolic = %.loc16_37.2 (constants.%.c9b1)]
// CHECK:STDOUT:   %tuple.type.loc16_43.1: type = tuple_type (%pack_type.loc16_24) [symbolic = %tuple.type.loc16_43.1 (constants.%tuple.type.610)]
// CHECK:STDOUT:   %tuple: @tuple.type.as.Sum.impl.%tuple.type.loc16_43.1 (%tuple.type.610) = tuple_value (%T.loc16_24.1) [symbolic = %tuple (constants.%tuple.1bd)]
// CHECK:STDOUT:   %pack_type.loc16_43: type = pack_type %T.loc16_24.1, %arity.loc16_14.1 [symbolic = %pack_type.loc16_43 (constants.%pack_type.4c6)]
// CHECK:STDOUT:   %tuple.type.loc16_43.2: type = tuple_type (%pack_type.loc16_43) [symbolic = %tuple.type.loc16_43.2 (constants.%tuple.type.f33)]
// CHECK:STDOUT:   %.loc16_52: <witness> = impl_self_witness %tuple.type.loc16_43.2, @Sum [symbolic = %.loc16_52 (constants.%.5c0)]
// CHECK:STDOUT:   %Sum.impl_witness.loc16_52.2: <witness> = impl_witness %Sum.impl_witness_table, @tuple.type.as.Sum.impl(%arity.loc16_14.1, %T.loc16_24.1) [symbolic = %Sum.impl_witness.loc16_52.2 (constants.%Sum.impl_witness.b40)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.type: type = fn_type @tuple.type.as.Sum.impl.Get, @tuple.type.as.Sum.impl(%arity.loc16_14.1, %T.loc16_24.1) [symbolic = %tuple.type.as.Sum.impl.Get.type (constants.%tuple.type.as.Sum.impl.Get.type.f2b)]
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get: @tuple.type.as.Sum.impl.%tuple.type.as.Sum.impl.Get.type (%tuple.type.as.Sum.impl.Get.type.f2b) = struct_value () [symbolic = %tuple.type.as.Sum.impl.Get (constants.%tuple.type.as.Sum.impl.Get.bf1)]
// CHECK:STDOUT:
// CHECK:STDOUT:   impl: %.loc16_43.2 as %Sum.ref {
// CHECK:STDOUT:     %tuple.type.as.Sum.impl.Get.decl: @tuple.type.as.Sum.impl.%tuple.type.as.Sum.impl.Get.type (%tuple.type.as.Sum.impl.Get.type.f2b) = fn_decl @tuple.type.as.Sum.impl.Get [symbolic = @tuple.type.as.Sum.impl.%tuple.type.as.Sum.impl.Get (constants.%tuple.type.as.Sum.impl.Get.bf1)] {
// CHECK:STDOUT:       %self.param_patt.loc17_17.1: @tuple.type.as.Sum.impl.Get.%pattern_type (%pattern_type.b7c) = value_param_pattern [symbolic = %self.param_patt.loc17_17.2 (constants.%self.param_patt.de8)]
// CHECK:STDOUT:       %self.patt.loc17_17.1: @tuple.type.as.Sum.impl.Get.%pattern_type (%pattern_type.b7c) = wrapper_binding_pattern self, %self.param_patt.loc17_17.1 [symbolic = %self.patt.loc17_17.2 (constants.%self.patt.08e)]
// CHECK:STDOUT:       %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:       %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64.loc17 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %i64.loc17: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %.loc17_26: Core.Form = init_form %i64.loc17 [concrete = constants.%.baa]
// CHECK:STDOUT:       %self.param: @tuple.type.as.Sum.impl.Get.%tuple.type (%tuple.type.f33) = value_param call_param0
// CHECK:STDOUT:       %.loc17_17.1: type = splice_block %Self.ref [symbolic = %tuple.type (constants.%tuple.type.f33)] {
// CHECK:STDOUT:         %.loc17_17.2: type = specific_constant @tuple.type.as.Sum.impl.%.loc16_43.2, @tuple.type.as.Sum.impl(constants.%arity, constants.%T.f02) [symbolic = %tuple.type (constants.%tuple.type.f33)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc17_17.2 [symbolic = %tuple.type (constants.%tuple.type.f33)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @tuple.type.as.Sum.impl.Get.%tuple.type (%tuple.type.f33) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:       %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Sum.impl_witness_table = impl_witness_table (%tuple.type.as.Sum.impl.Get.decl), @tuple.type.as.Sum.impl [concrete]
// CHECK:STDOUT:     %Sum.impl_witness.loc16_52.1: <witness> = impl_witness %Sum.impl_witness_table, @tuple.type.as.Sum.impl(constants.%arity, constants.%T.f02) [symbolic = %Sum.impl_witness.loc16_52.2 (constants.%Sum.impl_witness.b40)]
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
// CHECK:STDOUT: generic fn @tuple.type.as.Sum.impl.Get(@tuple.type.as.Sum.impl.%arity.loc16_14.2: Core.IntLiteral, @tuple.type.as.Sum.impl.%T.loc16_24.2: @tuple.type.as.Sum.impl.%pack_type.loc16_24 (%pack_type.114)) {
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc17_17.1: type = pack_type constants.%HasN.type, %arity [symbolic = %pack_type.loc17_17.1 (constants.%pack_type.114)]
// CHECK:STDOUT:   %T: @tuple.type.as.Sum.impl.Get.%pack_type.loc17_17.1 (%pack_type.114) = symbolic_binding T, 1 [symbolic = %T (constants.%T.f02)]
// CHECK:STDOUT:   %pack_type.loc17_17.2: type = pack_type %T, %arity [symbolic = %pack_type.loc17_17.2 (constants.%pack_type.4c6)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%pack_type.loc17_17.2) [symbolic = %tuple.type (constants.%tuple.type.f33)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %tuple.type [symbolic = %pattern_type (constants.%pattern_type.b7c)]
// CHECK:STDOUT:   %self.param_patt.loc17_17.2: @tuple.type.as.Sum.impl.Get.%pattern_type (%pattern_type.b7c) = value_param_pattern [symbolic = %self.param_patt.loc17_17.2 (constants.%self.param_patt.de8)]
// CHECK:STDOUT:   %self.patt.loc17_17.2: @tuple.type.as.Sum.impl.Get.%pattern_type (%pattern_type.b7c) = wrapper_binding_pattern self, %self.param_patt.loc17_17.2 [symbolic = %self.patt.loc17_17.2 (constants.%self.patt.08e)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type [symbolic = %require_complete (constants.%require_complete.6bb)]
// CHECK:STDOUT:   %.loc19_21.4: Core.IntLiteral = pack_index [symbolic = %.loc19_21.4 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc19_21.5: %HasN.type = pack_element %T, %.loc19_21.4 [symbolic = %.loc19_21.5 (constants.%.c9b1)]
// CHECK:STDOUT:   %as_type.loc19_28.2: type = facet_access_type %.loc19_21.5 [symbolic = %as_type.loc19_28.2 (constants.%as_type.166)]
// CHECK:STDOUT:   %HasN.lookup_impl_witness: <witness> = lookup_impl_witness %.loc19_21.5, @HasN [symbolic = %HasN.lookup_impl_witness (constants.%HasN.lookup_impl_witness.1f7)]
// CHECK:STDOUT:   %impl.elem0.loc19_28.2: %i64 = impl_witness_access %HasN.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc19_28.2 (constants.%impl.elem0.f5c)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @tuple.type.as.Sum.impl.Get.%tuple.type (%tuple.type.f33)) -> out %return.param: %i64 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %s.var: ref %i64 = var_storage %s.var_patt
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc18: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:     %bound_method.loc18_5.1: <bound method> = bound_method %int_0, %impl.elem0.loc18 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.491]
// CHECK:STDOUT:     %specific_fn.loc18: <specific function> = specific_function %impl.elem0.loc18, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc18_5.2: <bound method> = bound_method %int_0, %specific_fn.loc18 [concrete = constants.%bound_method.b36]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i64 = call %bound_method.loc18_5.2(%int_0) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:     %.loc18: init %i64 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.b72]
// CHECK:STDOUT:     assign %s.var, %.loc18
// CHECK:STDOUT:     %i64.loc18: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %s: ref %i64 = wrapper_binding s, %s.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %s.patt: %pattern_type.c0e = ref_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:       %s.var_patt: %pattern_type.c0e = var_pattern %s.patt [concrete = constants.%s.var_patt]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc19_5: Core.IntLiteral = specific_constant @tuple.type.as.Sum.impl.%arity.loc16_14.2, @tuple.type.as.Sum.impl(constants.%arity, constants.%T.f02) [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:     pack_expansion_statement %.loc19_5 {
// CHECK:STDOUT:       %s.ref.loc19_9: ref %i64 = name_ref s, %s
// CHECK:STDOUT:       %Add.ref: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:       %s.ref.loc19_17: ref %i64 = name_ref s, %s
// CHECK:STDOUT:       %.loc19_17: %i64 = acquire_value %s.ref.loc19_17
// CHECK:STDOUT:       %.loc19_21.1: @tuple.type.as.Sum.impl.Get.%pack_type.loc17_17.1 (%pack_type.114) = specific_constant @tuple.type.as.Sum.impl.%T.loc16_24.2, @tuple.type.as.Sum.impl(constants.%arity, constants.%T.f02) [symbolic = %T (constants.%T.f02)]
// CHECK:STDOUT:       %T.ref: @tuple.type.as.Sum.impl.Get.%pack_type.loc17_17.1 (%pack_type.114) = name_ref T, %.loc19_21.1 [symbolic = %T (constants.%T.f02)]
// CHECK:STDOUT:       %.loc19_21.2: Core.IntLiteral = pack_index [symbolic = %.loc19_21.4 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc19_21.3: %HasN.type = pack_element %T.ref, %.loc19_21.2 [symbolic = %.loc19_21.5 (constants.%.c9b1)]
// CHECK:STDOUT:       %as_type.loc19_28.1: type = facet_access_type %.loc19_21.3 [symbolic = %as_type.loc19_28.2 (constants.%as_type.166)]
// CHECK:STDOUT:       %.loc19_28: type = converted %.loc19_21.3, %as_type.loc19_28.1 [symbolic = %as_type.loc19_28.2 (constants.%as_type.166)]
// CHECK:STDOUT:       %N.ref: %HasN.assoc_type = name_ref N, @N.%assoc0 [concrete = constants.%assoc0.606]
// CHECK:STDOUT:       %impl.elem0.loc19_28.1: %i64 = impl_witness_access constants.%HasN.lookup_impl_witness.1f7, element0 [symbolic = %impl.elem0.loc19_28.2 (constants.%impl.elem0.f5c)]
// CHECK:STDOUT:       %Add.call: init %i64 = call %Add.ref(%.loc19_17, %impl.elem0.loc19_28.1)
// CHECK:STDOUT:       assign %s.ref.loc19_9, %Add.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %s.ref.loc20: ref %i64 = name_ref s, %s
// CHECK:STDOUT:     %.loc20: %i64 = acquire_value %s.ref.loc20
// CHECK:STDOUT:     %impl.elem0.loc20: %.85d = impl_witness_access constants.%Copy.impl_witness.705, element0 [concrete = constants.%Int.as.Copy.impl.Op.7f0]
// CHECK:STDOUT:     %bound_method.loc20_12.1: <bound method> = bound_method %.loc20, %impl.elem0.loc20
// CHECK:STDOUT:     %specific_fn.loc20: <specific function> = specific_function %impl.elem0.loc20, @Int.as.Copy.impl.Op(constants.%int_64) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc20_12.2: <bound method> = bound_method %.loc20, %specific_fn.loc20
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i64 = call %bound_method.loc20_12.2(%.loc20)
// CHECK:STDOUT:     return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_9.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_9.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Sum.impl(constants.%arity, constants.%T.f02) {
// CHECK:STDOUT:   %arity.patt.loc16_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc16_14.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc16_24 => constants.%pack_type.114
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.3ae
// CHECK:STDOUT:   %T.patt.loc16_24.2 => constants.%T.patt.ccd
// CHECK:STDOUT:   %T.loc16_24.1 => constants.%T.f02
// CHECK:STDOUT:   %.loc16_14.2 => constants.%.77e
// CHECK:STDOUT:   %.loc16_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc16_37.2 => constants.%.c9b1
// CHECK:STDOUT:   %tuple.type.loc16_43.1 => constants.%tuple.type.610
// CHECK:STDOUT:   %tuple => constants.%tuple.1bd
// CHECK:STDOUT:   %pack_type.loc16_43 => constants.%pack_type.4c6
// CHECK:STDOUT:   %tuple.type.loc16_43.2 => constants.%tuple.type.f33
// CHECK:STDOUT:   %.loc16_52 => constants.%.5c0
// CHECK:STDOUT:   %Sum.impl_witness.loc16_52.2 => constants.%Sum.impl_witness.b40
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.type => constants.%tuple.type.as.Sum.impl.Get.type.f2b
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get => constants.%tuple.type.as.Sum.impl.Get.bf1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Sum.impl.Get(constants.%arity, constants.%T.f02) {
// CHECK:STDOUT:   %arity => constants.%arity
// CHECK:STDOUT:   %pack_type.loc17_17.1 => constants.%pack_type.114
// CHECK:STDOUT:   %T => constants.%T.f02
// CHECK:STDOUT:   %pack_type.loc17_17.2 => constants.%pack_type.4c6
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.f33
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.b7c
// CHECK:STDOUT:   %self.param_patt.loc17_17.2 => constants.%self.param_patt.de8
// CHECK:STDOUT:   %self.patt.loc17_17.2 => constants.%self.patt.08e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Sum.impl(constants.%int_3.1ba, constants.%.85b) {
// CHECK:STDOUT:   %arity.patt.loc16_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc16_14.1 => constants.%int_3.1ba
// CHECK:STDOUT:   %pack_type.loc16_24 => constants.%pack_type.9ad
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bac
// CHECK:STDOUT:   %T.patt.loc16_24.2 => constants.%T.patt.176
// CHECK:STDOUT:   %T.loc16_24.1 => constants.%.85b
// CHECK:STDOUT:   %.loc16_14.2 => constants.%.0e2
// CHECK:STDOUT:   %.loc16_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc16_37.2 => constants.%.4eb
// CHECK:STDOUT:   %tuple.type.loc16_43.1 => constants.%tuple.type.d67
// CHECK:STDOUT:   %tuple => constants.%tuple.c14
// CHECK:STDOUT:   %pack_type.loc16_43 => constants.%pack_type.d34
// CHECK:STDOUT:   %tuple.type.loc16_43.2 => constants.%tuple.type.2df
// CHECK:STDOUT:   %.loc16_52 => constants.%.709
// CHECK:STDOUT:   %Sum.impl_witness.loc16_52.2 => constants.%Sum.impl_witness.512
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.type => constants.%tuple.type.as.Sum.impl.Get.type.197
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get => constants.%tuple.type.as.Sum.impl.Get.b7a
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
