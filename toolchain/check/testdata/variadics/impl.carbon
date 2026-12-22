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
// CHECK:STDOUT:   %assoc0.32a: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.c29: type = pack_type type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.fc0: type = pattern_type %pack_type.c29 [symbolic]
// CHECK:STDOUT:   %T.patt.f84: %pattern_type.fc0 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T: %pack_type.c29 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.99e: %pattern_type.fc0 = pack_expansion_pattern %T.patt.f84, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.425: type = pack_element %T, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.852: type = tuple_type (%pack_type.c29) [symbolic]
// CHECK:STDOUT:   %tuple.d38: %tuple.type.852 = tuple_value (%T) [symbolic]
// CHECK:STDOUT:   %pack_type.8fb: type = pack_type %T, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.423: type = tuple_type (%pack_type.8fb) [symbolic]
// CHECK:STDOUT:   %.317: <witness> = impl_self_witness %tuple.type.423, @Count [symbolic]
// CHECK:STDOUT:   %Count.impl_witness.495: <witness> = impl_witness @tuple.type.as.Count.impl.%Count.impl_witness_table, @tuple.type.as.Count.impl(%arity, %T) [symbolic]
// CHECK:STDOUT:   %pattern_type.e36: type = pattern_type %tuple.type.423 [symbolic]
// CHECK:STDOUT:   %self.param_patt.280: %pattern_type.e36 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.d43: %pattern_type.e36 = wrapper_binding_pattern self, %self.param_patt.280 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.da0: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%arity, %T) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.20d: %tuple.type.as.Count.impl.N.type.da0 = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.f6f: <witness> = require_complete_type %tuple.type.423 [symbolic]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.e56: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.b1b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.e56 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.b1b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.4cd: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.7ee: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.4cd, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.8f5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.8f5 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_7.240: %i64 = int_value 7 [concrete]
// CHECK:STDOUT:   %tuple.type.693: type = tuple_type (type, type) [concrete]
// CHECK:STDOUT:   %tuple.d41: %tuple.type.693 = tuple_value (%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.0ea: type = tuple_type (%i64, bool) [concrete]
// CHECK:STDOUT:   %pattern_type.52a: type = pattern_type %tuple.type.0ea [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %pattern_type.cb1: type = pattern_type %empty_tuple.type [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.8f6: type = pack_type type, %int_2 [concrete]
// CHECK:STDOUT:   %.215: %pack_type.8f6 = pack_value (%i64, bool) [concrete]
// CHECK:STDOUT:   %pattern_type.b37: type = pattern_type %pack_type.8f6 [concrete]
// CHECK:STDOUT:   %T.patt.8a9: %pattern_type.b37 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.6c7: %pattern_type.b37 = pack_expansion_pattern %T.patt.8a9, %arity.patt [symbolic]
// CHECK:STDOUT:   %.e5b: type = pack_element %.215, %.4ee [symbolic]
// CHECK:STDOUT:   %pack_type.2cc: type = pack_type %.215, %int_2 [concrete]
// CHECK:STDOUT:   %.2bb: <witness> = impl_self_witness %tuple.type.0ea, @Count [symbolic_self]
// CHECK:STDOUT:   %Count.impl_witness.d54: <witness> = impl_witness @tuple.type.as.Count.impl.%Count.impl_witness_table, @tuple.type.as.Count.impl(%int_2, %.215) [concrete]
// CHECK:STDOUT:   %Count.facet.7a1: %Count.type = facet_value %tuple.type.0ea, (%Count.impl_witness.d54) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.8a5: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.7a1) [concrete]
// CHECK:STDOUT:   %.a80: type = fn_type_with_self_type %Count.WithSelf.N.type.8a5, %Count.facet.7a1 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.f95: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%int_2, %.215) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.824: %tuple.type.as.Count.impl.N.type.f95 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %self.param_patt.697: %pattern_type.52a = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.807: %pattern_type.52a = wrapper_binding_pattern self, %self.param_patt.697 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.495: <specific function> = specific_function %tuple.type.as.Count.impl.N.824, @tuple.type.as.Count.impl.N(%int_2, %.215) [concrete]
// CHECK:STDOUT:   %pack_type.28d: type = pack_type type, %int_0 [concrete]
// CHECK:STDOUT:   %.d3f: %pack_type.28d = pack_value () [concrete]
// CHECK:STDOUT:   %pattern_type.94c: type = pattern_type %pack_type.28d [concrete]
// CHECK:STDOUT:   %T.patt.75e: %pattern_type.94c = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.b4d: %pattern_type.94c = pack_expansion_pattern %T.patt.75e, %arity.patt [symbolic]
// CHECK:STDOUT:   %.8a1: type = pack_element %.d3f, %.4ee [symbolic]
// CHECK:STDOUT:   %pack_type.54a: type = pack_type %.d3f, %int_0 [concrete]
// CHECK:STDOUT:   %.406: <witness> = impl_self_witness %empty_tuple.type, @Count [symbolic_self]
// CHECK:STDOUT:   %Count.impl_witness.24e: <witness> = impl_witness @tuple.type.as.Count.impl.%Count.impl_witness_table, @tuple.type.as.Count.impl(%int_0, %.d3f) [concrete]
// CHECK:STDOUT:   %Count.facet.364: %Count.type = facet_value %empty_tuple.type, (%Count.impl_witness.24e) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.dbb: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.364) [concrete]
// CHECK:STDOUT:   %.3b6: type = fn_type_with_self_type %Count.WithSelf.N.type.dbb, %Count.facet.364 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.d62: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%int_0, %.d3f) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.020: %tuple.type.as.Count.impl.N.type.d62 = struct_value () [concrete]
// CHECK:STDOUT:   %self.param_patt.154: %pattern_type.cb1 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.462: %pattern_type.cb1 = wrapper_binding_pattern self, %self.param_patt.154 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.6ea: <specific function> = specific_function %tuple.type.as.Count.impl.N.020, @tuple.type.as.Count.impl.N(%int_0, %.d3f) [concrete]
// CHECK:STDOUT:   %complete_type.970: <witness> = complete_type_witness %tuple.type.0ea [concrete]
// CHECK:STDOUT:   %complete_type.782: <witness> = complete_type_witness %empty_tuple.type [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @tuple.type.as.Count.impl [concrete] {
// CHECK:STDOUT:     %arity.patt.loc8_14.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc8_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc8_24.1: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.fc0) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc8_24.2 (constants.%T.patt.f84)]
// CHECK:STDOUT:     %.loc8_14.1: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.fc0) = pack_expansion_pattern %T.patt.loc8_24.1, %arity.patt.loc8_14.1 [symbolic = %.loc8_14.2 (constants.%.99e)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc8_43.1: @tuple.type.as.Count.impl.%tuple.type.loc8_43.1 (%tuple.type.852) = tuple_literal (constants.%T) [symbolic = %tuple (constants.%tuple.d38)]
// CHECK:STDOUT:     %.loc8_43.2: type = converted %.loc8_43.1, constants.%tuple.type.423 [symbolic = %tuple.type.loc8_43.2 (constants.%tuple.type.423)]
// CHECK:STDOUT:     %Count.ref: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:     %arity.loc8_14.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc8_14.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc8_26.1: type = splice_block %.loc8_26.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc8_26.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc8_24.2: @tuple.type.as.Count.impl.%pack_type.loc8_24 (%pack_type.c29) = symbolic_binding T, 1 [symbolic = %T.loc8_24.1 (constants.%T)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc8: <witness> = impl_self_witness @tuple.type.as.Count.impl.%.loc8_43.2, @Count [symbolic = @tuple.type.as.Count.impl.%.loc8_54 (constants.%.317)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic impl @tuple.type.as.Count.impl(%arity.loc8_14.2: Core.IntLiteral, %T.loc8_24.2: @tuple.type.as.Count.impl.%pack_type.loc8_24 (%pack_type.c29)) {
// CHECK:STDOUT:   %arity.patt.loc8_14.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc8_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc8_14.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc8_14.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc8_24: type = pack_type type, %arity.loc8_14.1 [symbolic = %pack_type.loc8_24 (constants.%pack_type.c29)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %pack_type.loc8_24 [symbolic = %pattern_type (constants.%pattern_type.fc0)]
// CHECK:STDOUT:   %T.patt.loc8_24.2: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.fc0) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc8_24.2 (constants.%T.patt.f84)]
// CHECK:STDOUT:   %T.loc8_24.1: @tuple.type.as.Count.impl.%pack_type.loc8_24 (%pack_type.c29) = symbolic_binding T, 1 [symbolic = %T.loc8_24.1 (constants.%T)]
// CHECK:STDOUT:   %.loc8_14.2: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.fc0) = pack_expansion_pattern %T.patt.loc8_24.2, %arity.patt.loc8_14.2 [symbolic = %.loc8_14.2 (constants.%.99e)]
// CHECK:STDOUT:   %.loc8_37.1: Core.IntLiteral = pack_index [symbolic = %.loc8_37.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc8_37.2: type = pack_element %T.loc8_24.1, %.loc8_37.1 [symbolic = %.loc8_37.2 (constants.%.425)]
// CHECK:STDOUT:   %tuple.type.loc8_43.1: type = tuple_type (%pack_type.loc8_24) [symbolic = %tuple.type.loc8_43.1 (constants.%tuple.type.852)]
// CHECK:STDOUT:   %tuple: @tuple.type.as.Count.impl.%tuple.type.loc8_43.1 (%tuple.type.852) = tuple_value (%T.loc8_24.1) [symbolic = %tuple (constants.%tuple.d38)]
// CHECK:STDOUT:   %pack_type.loc8_43: type = pack_type %T.loc8_24.1, %arity.loc8_14.1 [symbolic = %pack_type.loc8_43 (constants.%pack_type.8fb)]
// CHECK:STDOUT:   %tuple.type.loc8_43.2: type = tuple_type (%pack_type.loc8_43) [symbolic = %tuple.type.loc8_43.2 (constants.%tuple.type.423)]
// CHECK:STDOUT:   %.loc8_54: <witness> = impl_self_witness %tuple.type.loc8_43.2, @Count [symbolic = %.loc8_54 (constants.%.317)]
// CHECK:STDOUT:   %Count.impl_witness.loc8_54.2: <witness> = impl_witness %Count.impl_witness_table, @tuple.type.as.Count.impl(%arity.loc8_14.1, %T.loc8_24.1) [symbolic = %Count.impl_witness.loc8_54.2 (constants.%Count.impl_witness.495)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%arity.loc8_14.1, %T.loc8_24.1) [symbolic = %tuple.type.as.Count.impl.N.type (constants.%tuple.type.as.Count.impl.N.type.da0)]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N: @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.N.type (%tuple.type.as.Count.impl.N.type.da0) = struct_value () [symbolic = %tuple.type.as.Count.impl.N (constants.%tuple.type.as.Count.impl.N.20d)]
// CHECK:STDOUT:
// CHECK:STDOUT:   impl: %.loc8_43.2 as %Count.ref {
// CHECK:STDOUT:     %tuple.type.as.Count.impl.N.decl: @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.N.type (%tuple.type.as.Count.impl.N.type.da0) = fn_decl @tuple.type.as.Count.impl.N [symbolic = @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.N (constants.%tuple.type.as.Count.impl.N.20d)] {
// CHECK:STDOUT:       %self.param_patt.loc9_15.1: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.e36) = value_param_pattern [symbolic = %self.param_patt.loc9_15.2 (constants.%self.param_patt.280)]
// CHECK:STDOUT:       %self.patt.loc9_15.1: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.e36) = wrapper_binding_pattern self, %self.param_patt.loc9_15.1 [symbolic = %self.patt.loc9_15.2 (constants.%self.patt.d43)]
// CHECK:STDOUT:       %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:       %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %.loc9_24: Core.Form = init_form %i64 [concrete = constants.%.baa]
// CHECK:STDOUT:       %self.param: @tuple.type.as.Count.impl.N.%tuple.type (%tuple.type.423) = value_param call_param0
// CHECK:STDOUT:       %.loc9_15.1: type = splice_block %Self.ref [symbolic = %tuple.type (constants.%tuple.type.423)] {
// CHECK:STDOUT:         %.loc9_15.2: type = specific_constant @tuple.type.as.Count.impl.%.loc8_43.2, @tuple.type.as.Count.impl(constants.%arity, constants.%T) [symbolic = %tuple.type (constants.%tuple.type.423)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc9_15.2 [symbolic = %tuple.type (constants.%tuple.type.423)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @tuple.type.as.Count.impl.N.%tuple.type (%tuple.type.423) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:       %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Count.impl_witness_table = impl_witness_table (%tuple.type.as.Count.impl.N.decl), @tuple.type.as.Count.impl [concrete]
// CHECK:STDOUT:     %Count.impl_witness.loc8_54.1: <witness> = impl_witness %Count.impl_witness_table, @tuple.type.as.Count.impl(constants.%arity, constants.%T) [symbolic = %Count.impl_witness.loc8_54.2 (constants.%Count.impl_witness.495)]
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .N = %tuple.type.as.Count.impl.N.decl
// CHECK:STDOUT:     extend %Count.ref
// CHECK:STDOUT:     witness = %Count.impl_witness.loc8_54.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @tuple.type.as.Count.impl.N(@tuple.type.as.Count.impl.%arity.loc8_14.2: Core.IntLiteral, @tuple.type.as.Count.impl.%T.loc8_24.2: @tuple.type.as.Count.impl.%pack_type.loc8_24 (%pack_type.c29)) {
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc9_15.1: type = pack_type type, %arity [symbolic = %pack_type.loc9_15.1 (constants.%pack_type.c29)]
// CHECK:STDOUT:   %T: @tuple.type.as.Count.impl.N.%pack_type.loc9_15.1 (%pack_type.c29) = symbolic_binding T, 1 [symbolic = %T (constants.%T)]
// CHECK:STDOUT:   %pack_type.loc9_15.2: type = pack_type %T, %arity [symbolic = %pack_type.loc9_15.2 (constants.%pack_type.8fb)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%pack_type.loc9_15.2) [symbolic = %tuple.type (constants.%tuple.type.423)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %tuple.type [symbolic = %pattern_type (constants.%pattern_type.e36)]
// CHECK:STDOUT:   %self.param_patt.loc9_15.2: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.e36) = value_param_pattern [symbolic = %self.param_patt.loc9_15.2 (constants.%self.param_patt.280)]
// CHECK:STDOUT:   %self.patt.loc9_15.2: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.e36) = wrapper_binding_pattern self, %self.param_patt.loc9_15.2 [symbolic = %self.patt.loc9_15.2 (constants.%self.patt.d43)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type [symbolic = %require_complete (constants.%require_complete.f6f)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @tuple.type.as.Count.impl.N.%tuple.type (%tuple.type.423)) -> out %return.param: %i64 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:     %impl.elem0: %.7ee = impl_witness_access constants.%ImplicitAs.impl_witness.b1b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd]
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
// CHECK:STDOUT:   %N.ref.loc15: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.32a]
// CHECK:STDOUT:   %impl.elem0.loc15: %.a80 = impl_witness_access constants.%Count.impl_witness.d54, element0 [concrete = constants.%tuple.type.as.Count.impl.N.824]
// CHECK:STDOUT:   %bound_method.loc15_4: <bound method> = bound_method %t.ref, %impl.elem0.loc15
// CHECK:STDOUT:   %int_2.loc15_15.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc15_15.1: %pack_type.8f6 = pack_value (constants.%i64, bool) [concrete = constants.%.215]
// CHECK:STDOUT:   %int_2.loc15_15.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc15_15.2: %pack_type.8f6 = pack_value (constants.%i64, bool) [concrete = constants.%.215]
// CHECK:STDOUT:   %specific_fn.loc15: <specific function> = specific_function %impl.elem0.loc15, @tuple.type.as.Count.impl.N(constants.%int_2, constants.%.215) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.495]
// CHECK:STDOUT:   %bound_method.loc15_15: <bound method> = bound_method %t.ref, %specific_fn.loc15
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc15: init %i64 = call %bound_method.loc15_15(%t.ref)
// CHECK:STDOUT:   %e.ref: %empty_tuple.type = name_ref e, %e
// CHECK:STDOUT:   %Count.ref.loc16: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc16: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.32a]
// CHECK:STDOUT:   %impl.elem0.loc16: %.3b6 = impl_witness_access constants.%Count.impl_witness.24e, element0 [concrete = constants.%tuple.type.as.Count.impl.N.020]
// CHECK:STDOUT:   %bound_method.loc16_11: <bound method> = bound_method %e.ref, %impl.elem0.loc16
// CHECK:STDOUT:   %int_0.loc16_22.1: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc16_22.1: %pack_type.28d = pack_value () [concrete = constants.%.d3f]
// CHECK:STDOUT:   %int_0.loc16_22.2: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc16_22.2: %pack_type.28d = pack_value () [concrete = constants.%.d3f]
// CHECK:STDOUT:   %specific_fn.loc16: <specific function> = specific_function %impl.elem0.loc16, @tuple.type.as.Count.impl.N(constants.%int_0, constants.%.d3f) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.6ea]
// CHECK:STDOUT:   %bound_method.loc16_22: <bound method> = bound_method %e.ref, %specific_fn.loc16
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc16: init %i64 = call %bound_method.loc16_22(%e.ref)
// CHECK:STDOUT:   return %tuple.type.as.Count.impl.N.call.loc16
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl(constants.%arity, constants.%T) {
// CHECK:STDOUT:   %arity.patt.loc8_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc8_14.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc8_24 => constants.%pack_type.c29
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.fc0
// CHECK:STDOUT:   %T.patt.loc8_24.2 => constants.%T.patt.f84
// CHECK:STDOUT:   %T.loc8_24.1 => constants.%T
// CHECK:STDOUT:   %.loc8_14.2 => constants.%.99e
// CHECK:STDOUT:   %.loc8_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc8_37.2 => constants.%.425
// CHECK:STDOUT:   %tuple.type.loc8_43.1 => constants.%tuple.type.852
// CHECK:STDOUT:   %tuple => constants.%tuple.d38
// CHECK:STDOUT:   %pack_type.loc8_43 => constants.%pack_type.8fb
// CHECK:STDOUT:   %tuple.type.loc8_43.2 => constants.%tuple.type.423
// CHECK:STDOUT:   %.loc8_54 => constants.%.317
// CHECK:STDOUT:   %Count.impl_witness.loc8_54.2 => constants.%Count.impl_witness.495
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type => constants.%tuple.type.as.Count.impl.N.type.da0
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N => constants.%tuple.type.as.Count.impl.N.20d
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl.N(constants.%arity, constants.%T) {
// CHECK:STDOUT:   %arity => constants.%arity
// CHECK:STDOUT:   %pack_type.loc9_15.1 => constants.%pack_type.c29
// CHECK:STDOUT:   %T => constants.%T
// CHECK:STDOUT:   %pack_type.loc9_15.2 => constants.%pack_type.8fb
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.423
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e36
// CHECK:STDOUT:   %self.param_patt.loc9_15.2 => constants.%self.param_patt.280
// CHECK:STDOUT:   %self.patt.loc9_15.2 => constants.%self.patt.d43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl(constants.%int_2, constants.%.215) {
// CHECK:STDOUT:   %arity.patt.loc8_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc8_14.1 => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc8_24 => constants.%pack_type.8f6
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.b37
// CHECK:STDOUT:   %T.patt.loc8_24.2 => constants.%T.patt.8a9
// CHECK:STDOUT:   %T.loc8_24.1 => constants.%.215
// CHECK:STDOUT:   %.loc8_14.2 => constants.%.6c7
// CHECK:STDOUT:   %.loc8_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc8_37.2 => constants.%.e5b
// CHECK:STDOUT:   %tuple.type.loc8_43.1 => constants.%tuple.type.693
// CHECK:STDOUT:   %tuple => constants.%tuple.d41
// CHECK:STDOUT:   %pack_type.loc8_43 => constants.%pack_type.2cc
// CHECK:STDOUT:   %tuple.type.loc8_43.2 => constants.%tuple.type.0ea
// CHECK:STDOUT:   %.loc8_54 => constants.%.2bb
// CHECK:STDOUT:   %Count.impl_witness.loc8_54.2 => constants.%Count.impl_witness.d54
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type => constants.%tuple.type.as.Count.impl.N.type.f95
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N => constants.%tuple.type.as.Count.impl.N.824
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl.N(constants.%int_2, constants.%.215) {
// CHECK:STDOUT:   %arity => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc9_15.1 => constants.%pack_type.8f6
// CHECK:STDOUT:   %T => constants.%.215
// CHECK:STDOUT:   %pack_type.loc9_15.2 => constants.%pack_type.2cc
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.0ea
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.52a
// CHECK:STDOUT:   %self.param_patt.loc9_15.2 => constants.%self.param_patt.697
// CHECK:STDOUT:   %self.patt.loc9_15.2 => constants.%self.patt.807
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.970
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl(constants.%int_0, constants.%.d3f) {
// CHECK:STDOUT:   %arity.patt.loc8_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc8_14.1 => constants.%int_0
// CHECK:STDOUT:   %pack_type.loc8_24 => constants.%pack_type.28d
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.94c
// CHECK:STDOUT:   %T.patt.loc8_24.2 => constants.%T.patt.75e
// CHECK:STDOUT:   %T.loc8_24.1 => constants.%.d3f
// CHECK:STDOUT:   %.loc8_14.2 => constants.%.b4d
// CHECK:STDOUT:   %.loc8_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc8_37.2 => constants.%.8a1
// CHECK:STDOUT:   %tuple.type.loc8_43.1 => constants.%empty_tuple.type
// CHECK:STDOUT:   %tuple => constants.%empty_tuple
// CHECK:STDOUT:   %pack_type.loc8_43 => constants.%pack_type.54a
// CHECK:STDOUT:   %tuple.type.loc8_43.2 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc8_54 => constants.%.406
// CHECK:STDOUT:   %Count.impl_witness.loc8_54.2 => constants.%Count.impl_witness.24e
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type => constants.%tuple.type.as.Count.impl.N.type.d62
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N => constants.%tuple.type.as.Count.impl.N.020
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl.N(constants.%int_0, constants.%.d3f) {
// CHECK:STDOUT:   %arity => constants.%int_0
// CHECK:STDOUT:   %pack_type.loc9_15.1 => constants.%pack_type.28d
// CHECK:STDOUT:   %T => constants.%.d3f
// CHECK:STDOUT:   %pack_type.loc9_15.2 => constants.%pack_type.54a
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
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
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
// CHECK:STDOUT:   %assoc0.a46: %Code.assoc_type = assoc_entity element0, @Code.WithSelf.%Code.WithSelf.Get.decl [concrete]
// CHECK:STDOUT:   %Code.impl_witness.748: <witness> = impl_witness @i64.as.Code.impl.%Code.impl_witness_table [concrete]
// CHECK:STDOUT:   %Code.facet.8fd: %Code.type = facet_value %i64, (%Code.impl_witness.748) [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.ecc: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i64, (%Copy.impl_witness.ecc) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.bb9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.828: type = fn_type_with_self_type %Copy.WithSelf.Op.type.bb9, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.92c: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.f9d: %Int.as.Copy.impl.Op.type.92c = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.f9d, @Int.as.Copy.impl.Op(%int_64) [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.104: type = pack_type %Code.type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.2ee: type = pattern_type %pack_type.104 [symbolic]
// CHECK:STDOUT:   %T.patt.003: %pattern_type.2ee = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.7c0: %pack_type.104 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.cc3: %pattern_type.2ee = pack_expansion_pattern %T.patt.003, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.3c6: %Code.type = pack_element %T.7c0, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.85b: type = tuple_type (%pack_type.104) [symbolic]
// CHECK:STDOUT:   %tuple.277: %tuple.type.85b = tuple_value (%T.7c0) [symbolic]
// CHECK:STDOUT:   %pack_type.6c6: type = pack_type %T.7c0, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.950: type = tuple_type (%pack_type.6c6) [symbolic]
// CHECK:STDOUT:   %.23d: <witness> = impl_self_witness %tuple.type.950, @Code [symbolic]
// CHECK:STDOUT:   %Code.impl_witness.125: <witness> = impl_witness @tuple.type.as.Code.impl.%Code.impl_witness_table, @tuple.type.as.Code.impl(%arity, %T.7c0) [symbolic]
// CHECK:STDOUT:   %pattern_type.26d: type = pattern_type %tuple.type.950 [symbolic]
// CHECK:STDOUT:   %self.param_patt.929: %pattern_type.26d = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.a0d: %pattern_type.26d = wrapper_binding_pattern self, %self.param_patt.929 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type.692: type = fn_type @tuple.type.as.Code.impl.Get, @tuple.type.as.Code.impl(%arity, %T.7c0) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.c17: %tuple.type.as.Code.impl.Get.type.692 = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.254: <witness> = require_complete_type %tuple.type.950 [symbolic]
// CHECK:STDOUT:   %as_type.0f9: type = facet_access_type %.3c6 [symbolic]
// CHECK:STDOUT:   %require_complete.aa7: <witness> = require_complete_type %pack_type.6c6 [symbolic]
// CHECK:STDOUT:   %pattern_type.2b9: type = pattern_type %pack_type.6c6 [symbolic]
// CHECK:STDOUT:   %x.patt.572: %pattern_type.2b9 = value_binding_pattern x [symbolic]
// CHECK:STDOUT:   %.20c: %pattern_type.2b9 = pack_expansion_pattern %x.patt.572, invalid [symbolic]
// CHECK:STDOUT:   %.b39: %pattern_type.26d = tuple_pattern (%.20c) [symbolic]
// CHECK:STDOUT:   %total.patt: %pattern_type.c0e = ref_binding_pattern total [concrete]
// CHECK:STDOUT:   %total.var_patt: %pattern_type.c0e = var_pattern %total.patt [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.e56: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.b1b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.e56 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.b1b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.4cd: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.7ee: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.4cd, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.8f5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.8f5 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %require_complete.d18: <witness> = require_complete_type %as_type.0f9 [symbolic]
// CHECK:STDOUT:   %Code.WithSelf.Get.type.3f2: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%.3c6) [symbolic]
// CHECK:STDOUT:   %Code.lookup_impl_witness.57d: <witness> = lookup_impl_witness %.3c6, @Code [symbolic]
// CHECK:STDOUT:   %.8a1: type = fn_type_with_self_type %Code.WithSelf.Get.type.3f2, %.3c6 [symbolic]
// CHECK:STDOUT:   %impl.elem0.623: %.8a1 = impl_witness_access %Code.lookup_impl_witness.57d, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.db5: <specific function> = specific_impl_function %impl.elem0.623, @Code.WithSelf.Get(%.3c6) [symbolic]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_5.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.0fb: %SubobjectDestroy.type = facet_value %i64, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.92e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.0fb) [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %i64, (%DestroyImpl.impl_witness.92e, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %tuple.type.fc1: type = tuple_type (%i64, %i64) [concrete]
// CHECK:STDOUT:   %tuple.type.828: type = tuple_type (%i64, %tuple.type.fc1) [concrete]
// CHECK:STDOUT:   %pattern_type.a58: type = pattern_type %tuple.type.828 [concrete]
// CHECK:STDOUT:   %ptr.c2c: type = ptr_type %tuple.type.fc1 [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.8f6: type = pack_type type, %int_2 [concrete]
// CHECK:STDOUT:   %.ab9: %pack_type.8f6 = pack_value (%i64, %tuple.type.fc1) [concrete]
// CHECK:STDOUT:   %pack_type.a94: type = pack_type %Code.type, %int_2 [concrete]
// CHECK:STDOUT:   %.8e9: %pack_type.a94 = pack_value (%Code.facet.8fd, %Code.facet.8fd) [concrete]
// CHECK:STDOUT:   %pattern_type.773: type = pattern_type %pack_type.a94 [concrete]
// CHECK:STDOUT:   %T.patt.b9f: %pattern_type.773 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.65a: %pattern_type.773 = pack_expansion_pattern %T.patt.b9f, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4da: %Code.type = pack_element %.8e9, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.5bf: type = tuple_type (%Code.type, %Code.type) [concrete]
// CHECK:STDOUT:   %tuple.4b5: %tuple.type.5bf = tuple_value (%Code.facet.8fd, %Code.facet.8fd) [concrete]
// CHECK:STDOUT:   %pack_type.872: type = pack_type %.8e9, %int_2 [concrete]
// CHECK:STDOUT:   %.6ba: <witness> = impl_self_witness %tuple.type.fc1, @Code [symbolic_self]
// CHECK:STDOUT:   %Code.impl_witness.1bd: <witness> = impl_witness @tuple.type.as.Code.impl.%Code.impl_witness_table, @tuple.type.as.Code.impl(%int_2, %.8e9) [concrete]
// CHECK:STDOUT:   %Code.facet.7c1: %Code.type = facet_value %tuple.type.fc1, (%Code.impl_witness.1bd) [concrete]
// CHECK:STDOUT:   %.1b4: %pack_type.a94 = pack_value (%Code.facet.8fd, %Code.facet.7c1) [concrete]
// CHECK:STDOUT:   %.c54: %Code.type = pack_element %.1b4, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.1cc: %tuple.type.5bf = tuple_value (%Code.facet.8fd, %Code.facet.7c1) [concrete]
// CHECK:STDOUT:   %pack_type.b96: type = pack_type %.1b4, %int_2 [concrete]
// CHECK:STDOUT:   %.fb6: <witness> = impl_self_witness %tuple.type.828, @Code [symbolic_self]
// CHECK:STDOUT:   %Code.impl_witness.55c: <witness> = impl_witness @tuple.type.as.Code.impl.%Code.impl_witness_table, @tuple.type.as.Code.impl(%int_2, %.1b4) [concrete]
// CHECK:STDOUT:   %Code.facet.aad: %Code.type = facet_value %tuple.type.828, (%Code.impl_witness.55c) [concrete]
// CHECK:STDOUT:   %Code.WithSelf.Get.type.7c3: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%Code.facet.aad) [concrete]
// CHECK:STDOUT:   %.c4e: type = fn_type_with_self_type %Code.WithSelf.Get.type.7c3, %Code.facet.aad [concrete]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type.262: type = fn_type @tuple.type.as.Code.impl.Get, @tuple.type.as.Code.impl(%int_2, %.1b4) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.8e1: %tuple.type.as.Code.impl.Get.type.262 = struct_value () [concrete]
// CHECK:STDOUT:   %self.param_patt.318: %pattern_type.a58 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.80f: %pattern_type.a58 = wrapper_binding_pattern self, %self.param_patt.318 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.specific_fn.ffa: <specific function> = specific_function %tuple.type.as.Code.impl.Get.8e1, @tuple.type.as.Code.impl.Get(%int_2, %.1b4) [concrete]
// CHECK:STDOUT:   %complete_type.dcb: <witness> = complete_type_witness %tuple.type.828 [concrete]
// CHECK:STDOUT:   %as_type.3f9: type = facet_access_type %.c54 [symbolic]
// CHECK:STDOUT:   %.3bc: %pack_type.8f6 = pack_value (%i64.builtin, %ptr.c2c) [concrete]
// CHECK:STDOUT:   %complete_type.f9e: <witness> = complete_type_witness %pack_type.b96 [concrete]
// CHECK:STDOUT:   %pattern_type.5d7: type = pattern_type %pack_type.b96 [concrete]
// CHECK:STDOUT:   %x.patt.50c: %pattern_type.5d7 = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %.c73: %pattern_type.5d7 = pack_expansion_pattern %x.patt.50c, invalid [concrete]
// CHECK:STDOUT:   %.83f: %pattern_type.a58 = tuple_pattern (%.c73) [concrete]
// CHECK:STDOUT:   %require_complete.b28: <witness> = require_complete_type %as_type.3f9 [symbolic]
// CHECK:STDOUT:   %Code.WithSelf.Get.type.4ad: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%.c54) [symbolic]
// CHECK:STDOUT:   %.b26: type = fn_type_with_self_type %Code.WithSelf.Get.type.4ad, %.c54 [symbolic]
// CHECK:STDOUT:   %Code.lookup_impl_witness.4cc: <witness> = lookup_impl_witness %.c54, @Code [symbolic]
// CHECK:STDOUT:   %impl.elem0.9ff: %.b26 = impl_witness_access %Code.lookup_impl_witness.4cc, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.3d4: <specific function> = specific_impl_function %impl.elem0.9ff, @Code.WithSelf.Get(%.c54) [symbolic]
// CHECK:STDOUT:   %complete_type.062: <witness> = complete_type_witness %tuple.type.fc1 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type.e83: type = fn_type @tuple.type.as.Code.impl.Get, @tuple.type.as.Code.impl(%int_2, %.8e9) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.d0d: %tuple.type.as.Code.impl.Get.type.e83 = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.652: type = pattern_type %tuple.type.fc1 [concrete]
// CHECK:STDOUT:   %self.param_patt.32b: %pattern_type.652 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.67d: %pattern_type.652 = wrapper_binding_pattern self, %self.param_patt.32b [concrete]
// CHECK:STDOUT:   %as_type.770: type = facet_access_type %.4da [symbolic]
// CHECK:STDOUT:   %complete_type.839: <witness> = complete_type_witness %pack_type.872 [concrete]
// CHECK:STDOUT:   %pattern_type.274: type = pattern_type %pack_type.872 [concrete]
// CHECK:STDOUT:   %x.patt.67b: %pattern_type.274 = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %.4df: %pattern_type.274 = pack_expansion_pattern %x.patt.67b, invalid [concrete]
// CHECK:STDOUT:   %.78f: %pattern_type.652 = tuple_pattern (%.4df) [concrete]
// CHECK:STDOUT:   %require_complete.763: <witness> = require_complete_type %as_type.770 [symbolic]
// CHECK:STDOUT:   %Code.WithSelf.Get.type.b3a: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%.4da) [symbolic]
// CHECK:STDOUT:   %.e99: type = fn_type_with_self_type %Code.WithSelf.Get.type.b3a, %.4da [symbolic]
// CHECK:STDOUT:   %Code.lookup_impl_witness.8e0: <witness> = lookup_impl_witness %.4da, @Code [symbolic]
// CHECK:STDOUT:   %impl.elem0.cdc: %.e99 = impl_witness_access %Code.lookup_impl_witness.8e0, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.037: <specific function> = specific_impl_function %impl.elem0.cdc, @Code.WithSelf.Get(%.4da) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @tuple.type.as.Code.impl [concrete] {
// CHECK:STDOUT:     %arity.patt.loc14_14.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc14_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc14_24.1: @tuple.type.as.Code.impl.%pattern_type (%pattern_type.2ee) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc14_24.2 (constants.%T.patt.003)]
// CHECK:STDOUT:     %.loc14_14.1: @tuple.type.as.Code.impl.%pattern_type (%pattern_type.2ee) = pack_expansion_pattern %T.patt.loc14_24.1, %arity.patt.loc14_14.1 [symbolic = %.loc14_14.2 (constants.%.cc3)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc14_43.1: @tuple.type.as.Code.impl.%tuple.type.loc14_43.1 (%tuple.type.85b) = tuple_literal (constants.%T.7c0) [symbolic = %tuple (constants.%tuple.277)]
// CHECK:STDOUT:     %.loc14_43.2: type = converted %.loc14_43.1, constants.%tuple.type.950 [symbolic = %tuple.type.loc14_43.2 (constants.%tuple.type.950)]
// CHECK:STDOUT:     %Code.ref.loc14_48: type = name_ref Code, file.%Code.decl [concrete = constants.%Code.type]
// CHECK:STDOUT:     %arity.loc14_14.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc14_14.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc14_26: type = splice_block %Code.ref.loc14_26 [concrete = constants.%Code.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Code.ref.loc14_26: type = name_ref Code, file.%Code.decl [concrete = constants.%Code.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc14_24.2: @tuple.type.as.Code.impl.%pack_type.loc14_24 (%pack_type.104) = symbolic_binding T, 1 [symbolic = %T.loc14_24.1 (constants.%T.7c0)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc14: <witness> = impl_self_witness @tuple.type.as.Code.impl.%.loc14_43.2, @Code [symbolic = @tuple.type.as.Code.impl.%.loc14_53 (constants.%.23d)]
// CHECK:STDOUT:   %.loc16: %pack_type.8f6 = pack_value (constants.%i64.builtin, constants.%ptr.c2c) [concrete = constants.%.3bc]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic impl @tuple.type.as.Code.impl(%arity.loc14_14.2: Core.IntLiteral, %T.loc14_24.2: @tuple.type.as.Code.impl.%pack_type.loc14_24 (%pack_type.104)) {
// CHECK:STDOUT:   %arity.patt.loc14_14.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc14_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc14_14.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc14_14.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc14_24: type = pack_type constants.%Code.type, %arity.loc14_14.1 [symbolic = %pack_type.loc14_24 (constants.%pack_type.104)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %pack_type.loc14_24 [symbolic = %pattern_type (constants.%pattern_type.2ee)]
// CHECK:STDOUT:   %T.patt.loc14_24.2: @tuple.type.as.Code.impl.%pattern_type (%pattern_type.2ee) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc14_24.2 (constants.%T.patt.003)]
// CHECK:STDOUT:   %T.loc14_24.1: @tuple.type.as.Code.impl.%pack_type.loc14_24 (%pack_type.104) = symbolic_binding T, 1 [symbolic = %T.loc14_24.1 (constants.%T.7c0)]
// CHECK:STDOUT:   %.loc14_14.2: @tuple.type.as.Code.impl.%pattern_type (%pattern_type.2ee) = pack_expansion_pattern %T.patt.loc14_24.2, %arity.patt.loc14_14.2 [symbolic = %.loc14_14.2 (constants.%.cc3)]
// CHECK:STDOUT:   %.loc14_37.1: Core.IntLiteral = pack_index [symbolic = %.loc14_37.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc14_37.2: %Code.type = pack_element %T.loc14_24.1, %.loc14_37.1 [symbolic = %.loc14_37.2 (constants.%.3c6)]
// CHECK:STDOUT:   %tuple.type.loc14_43.1: type = tuple_type (%pack_type.loc14_24) [symbolic = %tuple.type.loc14_43.1 (constants.%tuple.type.85b)]
// CHECK:STDOUT:   %tuple: @tuple.type.as.Code.impl.%tuple.type.loc14_43.1 (%tuple.type.85b) = tuple_value (%T.loc14_24.1) [symbolic = %tuple (constants.%tuple.277)]
// CHECK:STDOUT:   %pack_type.loc14_43: type = pack_type %T.loc14_24.1, %arity.loc14_14.1 [symbolic = %pack_type.loc14_43 (constants.%pack_type.6c6)]
// CHECK:STDOUT:   %tuple.type.loc14_43.2: type = tuple_type (%pack_type.loc14_43) [symbolic = %tuple.type.loc14_43.2 (constants.%tuple.type.950)]
// CHECK:STDOUT:   %.loc14_53: <witness> = impl_self_witness %tuple.type.loc14_43.2, @Code [symbolic = %.loc14_53 (constants.%.23d)]
// CHECK:STDOUT:   %Code.impl_witness.loc14_53.2: <witness> = impl_witness %Code.impl_witness_table, @tuple.type.as.Code.impl(%arity.loc14_14.1, %T.loc14_24.1) [symbolic = %Code.impl_witness.loc14_53.2 (constants.%Code.impl_witness.125)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type: type = fn_type @tuple.type.as.Code.impl.Get, @tuple.type.as.Code.impl(%arity.loc14_14.1, %T.loc14_24.1) [symbolic = %tuple.type.as.Code.impl.Get.type (constants.%tuple.type.as.Code.impl.Get.type.692)]
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get: @tuple.type.as.Code.impl.%tuple.type.as.Code.impl.Get.type (%tuple.type.as.Code.impl.Get.type.692) = struct_value () [symbolic = %tuple.type.as.Code.impl.Get (constants.%tuple.type.as.Code.impl.Get.c17)]
// CHECK:STDOUT:
// CHECK:STDOUT:   impl: %.loc14_43.2 as %Code.ref.loc14_48 {
// CHECK:STDOUT:     %tuple.type.as.Code.impl.Get.decl: @tuple.type.as.Code.impl.%tuple.type.as.Code.impl.Get.type (%tuple.type.as.Code.impl.Get.type.692) = fn_decl @tuple.type.as.Code.impl.Get [symbolic = @tuple.type.as.Code.impl.%tuple.type.as.Code.impl.Get (constants.%tuple.type.as.Code.impl.Get.c17)] {
// CHECK:STDOUT:       %self.param_patt.loc15_10.1: @tuple.type.as.Code.impl.Get.%pattern_type.loc15 (%pattern_type.26d) = value_param_pattern [symbolic = %self.param_patt.loc15_10.2 (constants.%self.param_patt.929)]
// CHECK:STDOUT:       %self.patt.loc15_10.1: @tuple.type.as.Code.impl.Get.%pattern_type.loc15 (%pattern_type.26d) = wrapper_binding_pattern self, %self.param_patt.loc15_10.1 [symbolic = %self.patt.loc15_10.2 (constants.%self.patt.a0d)]
// CHECK:STDOUT:       %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:       %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64.loc15 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %i64.loc15: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %.loc15_19: Core.Form = init_form %i64.loc15 [concrete = constants.%.baa]
// CHECK:STDOUT:       %self.param: @tuple.type.as.Code.impl.Get.%tuple.type (%tuple.type.950) = value_param call_param0
// CHECK:STDOUT:       %.loc15_10.1: type = splice_block %Self.ref [symbolic = %tuple.type (constants.%tuple.type.950)] {
// CHECK:STDOUT:         %.loc15_10.2: type = specific_constant @tuple.type.as.Code.impl.%.loc14_43.2, @tuple.type.as.Code.impl(constants.%arity, constants.%T.7c0) [symbolic = %tuple.type (constants.%tuple.type.950)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc15_10.2 [symbolic = %tuple.type (constants.%tuple.type.950)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @tuple.type.as.Code.impl.Get.%tuple.type (%tuple.type.950) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:       %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Code.impl_witness_table = impl_witness_table (%tuple.type.as.Code.impl.Get.decl), @tuple.type.as.Code.impl [concrete]
// CHECK:STDOUT:     %Code.impl_witness.loc14_53.1: <witness> = impl_witness %Code.impl_witness_table, @tuple.type.as.Code.impl(constants.%arity, constants.%T.7c0) [symbolic = %Code.impl_witness.loc14_53.2 (constants.%Code.impl_witness.125)]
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
// CHECK:STDOUT: generic fn @tuple.type.as.Code.impl.Get(@tuple.type.as.Code.impl.%arity.loc14_14.2: Core.IntLiteral, @tuple.type.as.Code.impl.%T.loc14_24.2: @tuple.type.as.Code.impl.%pack_type.loc14_24 (%pack_type.104)) {
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc15_10.1: type = pack_type constants.%Code.type, %arity [symbolic = %pack_type.loc15_10.1 (constants.%pack_type.104)]
// CHECK:STDOUT:   %T: @tuple.type.as.Code.impl.Get.%pack_type.loc15_10.1 (%pack_type.104) = symbolic_binding T, 1 [symbolic = %T (constants.%T.7c0)]
// CHECK:STDOUT:   %pack_type.loc15_10.2: type = pack_type %T, %arity [symbolic = %pack_type.loc15_10.2 (constants.%pack_type.6c6)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%pack_type.loc15_10.2) [symbolic = %tuple.type (constants.%tuple.type.950)]
// CHECK:STDOUT:   %pattern_type.loc15: type = pattern_type %tuple.type [symbolic = %pattern_type.loc15 (constants.%pattern_type.26d)]
// CHECK:STDOUT:   %self.param_patt.loc15_10.2: @tuple.type.as.Code.impl.Get.%pattern_type.loc15 (%pattern_type.26d) = value_param_pattern [symbolic = %self.param_patt.loc15_10.2 (constants.%self.param_patt.929)]
// CHECK:STDOUT:   %self.patt.loc15_10.2: @tuple.type.as.Code.impl.Get.%pattern_type.loc15 (%pattern_type.26d) = wrapper_binding_pattern self, %self.param_patt.loc15_10.2 [symbolic = %self.patt.loc15_10.2 (constants.%self.patt.a0d)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc15: <witness> = require_complete_type %tuple.type [symbolic = %require_complete.loc15 (constants.%require_complete.254)]
// CHECK:STDOUT:   %.loc16_22.6: Core.IntLiteral = pack_index [symbolic = %.loc16_22.6 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc16_22.7: %Code.type = pack_element %T, %.loc16_22.6 [symbolic = %.loc16_22.7 (constants.%.3c6)]
// CHECK:STDOUT:   %as_type.loc16_22.2: type = facet_access_type %.loc16_22.7 [symbolic = %as_type.loc16_22.2 (constants.%as_type.0f9)]
// CHECK:STDOUT:   %require_complete.loc16: <witness> = require_complete_type %pack_type.loc15_10.2 [symbolic = %require_complete.loc16 (constants.%require_complete.aa7)]
// CHECK:STDOUT:   %pattern_type.loc16: type = pattern_type %pack_type.loc15_10.2 [symbolic = %pattern_type.loc16 (constants.%pattern_type.2b9)]
// CHECK:STDOUT:   %x.patt.loc16_20.2: @tuple.type.as.Code.impl.Get.%pattern_type.loc16 (%pattern_type.2b9) = value_binding_pattern x [symbolic = %x.patt.loc16_20.2 (constants.%x.patt.572)]
// CHECK:STDOUT:   %.loc16_10.9: @tuple.type.as.Code.impl.Get.%pattern_type.loc16 (%pattern_type.2b9) = pack_expansion_pattern %x.patt.loc16_20.2, invalid [symbolic = %.loc16_10.9 (constants.%.20c)]
// CHECK:STDOUT:   %.loc16_10.10: @tuple.type.as.Code.impl.Get.%pattern_type.loc15 (%pattern_type.26d) = tuple_pattern (%.loc16_10.9) [symbolic = %.loc16_10.10 (constants.%.b39)]
// CHECK:STDOUT:   %require_complete.loc18: <witness> = require_complete_type %as_type.loc16_22.2 [symbolic = %require_complete.loc18 (constants.%require_complete.d18)]
// CHECK:STDOUT:   %Code.WithSelf.Get.type: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%.loc16_22.7) [symbolic = %Code.WithSelf.Get.type (constants.%Code.WithSelf.Get.type.3f2)]
// CHECK:STDOUT:   %.loc18_34: type = fn_type_with_self_type %Code.WithSelf.Get.type, %.loc16_22.7 [symbolic = %.loc18_34 (constants.%.8a1)]
// CHECK:STDOUT:   %Code.lookup_impl_witness: <witness> = lookup_impl_witness %.loc16_22.7, @Code [symbolic = %Code.lookup_impl_witness (constants.%Code.lookup_impl_witness.57d)]
// CHECK:STDOUT:   %impl.elem0.loc18_34.2: @tuple.type.as.Code.impl.Get.%.loc18_34 (%.8a1) = impl_witness_access %Code.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc18_34.2 (constants.%impl.elem0.623)]
// CHECK:STDOUT:   %specific_impl_fn.loc18_34.2: <specific function> = specific_impl_function %impl.elem0.loc18_34.2, @Code.WithSelf.Get(%.loc16_22.7) [symbolic = %specific_impl_fn.loc18_34.2 (constants.%specific_impl_fn.db5)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @tuple.type.as.Code.impl.Get.%tuple.type (%tuple.type.950)) -> out %return.param: %i64 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %self.ref: @tuple.type.as.Code.impl.Get.%tuple.type (%tuple.type.950) = name_ref self, %self
// CHECK:STDOUT:     %.loc16_10.1: @tuple.type.as.Code.impl.Get.%pack_type.loc15_10.2 (%pack_type.6c6) = pack_expansion_expr %.loc16_10.8 {
// CHECK:STDOUT:       %.loc16_10.4: Core.IntLiteral = pack_index [symbolic = %.loc16_22.6 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc16_10.5: Core.IntLiteral = pack_index [symbolic = %.loc16_22.6 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc16_10.6: %Code.type = pack_element constants.%T.7c0, %.loc16_10.5 [symbolic = %.loc16_22.7 (constants.%.3c6)]
// CHECK:STDOUT:       %as_type.loc16_10: type = facet_access_type %.loc16_10.6 [symbolic = %as_type.loc16_22.2 (constants.%as_type.0f9)]
// CHECK:STDOUT:       %.loc16_10.7: type = converted %.loc16_10.6, %as_type.loc16_10 [symbolic = %as_type.loc16_22.2 (constants.%as_type.0f9)]
// CHECK:STDOUT:       %.loc16_10.8: @tuple.type.as.Code.impl.Get.%as_type.loc16_22.2 (%as_type.0f9) = pack_element %self.ref, %.loc16_10.4
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc16_22.1: type = splice_block %.loc16_22.5 [symbolic = %as_type.loc16_22.2 (constants.%as_type.0f9)] {
// CHECK:STDOUT:       %.loc16_22.2: @tuple.type.as.Code.impl.Get.%pack_type.loc15_10.1 (%pack_type.104) = specific_constant @tuple.type.as.Code.impl.%T.loc14_24.2, @tuple.type.as.Code.impl(constants.%arity, constants.%T.7c0) [symbolic = %T (constants.%T.7c0)]
// CHECK:STDOUT:       %T.ref: @tuple.type.as.Code.impl.Get.%pack_type.loc15_10.1 (%pack_type.104) = name_ref T, %.loc16_22.2 [symbolic = %T (constants.%T.7c0)]
// CHECK:STDOUT:       %.loc16_22.3: Core.IntLiteral = pack_index [symbolic = %.loc16_22.6 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc16_22.4: %Code.type = pack_element %T.ref, %.loc16_22.3 [symbolic = %.loc16_22.7 (constants.%.3c6)]
// CHECK:STDOUT:       %as_type.loc16_22.1: type = facet_access_type %.loc16_22.4 [symbolic = %as_type.loc16_22.2 (constants.%as_type.0f9)]
// CHECK:STDOUT:       %.loc16_22.5: type = converted %.loc16_22.4, %as_type.loc16_22.1 [symbolic = %as_type.loc16_22.2 (constants.%as_type.0f9)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @tuple.type.as.Code.impl.Get.%pack_type.loc15_10.2 (%pack_type.6c6) = wrapper_binding x, %.loc16_10.1
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %x.patt.loc16_20.1: @tuple.type.as.Code.impl.Get.%pattern_type.loc16 (%pattern_type.2b9) = value_binding_pattern x [symbolic = %x.patt.loc16_20.2 (constants.%x.patt.572)]
// CHECK:STDOUT:       %.loc16_10.2: @tuple.type.as.Code.impl.Get.%pattern_type.loc16 (%pattern_type.2b9) = pack_expansion_pattern %x.patt.loc16_20.1, invalid [symbolic = %.loc16_10.9 (constants.%.20c)]
// CHECK:STDOUT:       %.loc16_10.3: @tuple.type.as.Code.impl.Get.%pattern_type.loc15 (%pattern_type.26d) = tuple_pattern (%.loc16_10.2) [symbolic = %.loc16_10.10 (constants.%.b39)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %total.var: ref %i64 = var_storage %total.var_patt
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc17: %.7ee = impl_witness_access constants.%ImplicitAs.impl_witness.b1b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd]
// CHECK:STDOUT:     %bound_method.loc17_5.1: <bound method> = bound_method %int_0, %impl.elem0.loc17 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:     %specific_fn.loc17: <specific function> = specific_function %impl.elem0.loc17, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc17_5.2: <bound method> = bound_method %int_0, %specific_fn.loc17 [concrete = constants.%bound_method]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i64 = call %bound_method.loc17_5.2(%int_0) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:     %.loc17_5.1: init %i64 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.b72]
// CHECK:STDOUT:     assign %total.var, %.loc17_5.1
// CHECK:STDOUT:     %i64.loc17: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %total: ref %i64 = wrapper_binding total, %total.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %total.patt: %pattern_type.c0e = ref_binding_pattern total [concrete = constants.%total.patt]
// CHECK:STDOUT:       %total.var_patt: %pattern_type.c0e = var_pattern %total.patt [concrete = constants.%total.var_patt]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc18_5: Core.IntLiteral = specific_constant @tuple.type.as.Code.impl.%arity.loc14_14.2, @tuple.type.as.Code.impl(constants.%arity, constants.%T.7c0) [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:     pack_expansion_statement %.loc18_5 {
// CHECK:STDOUT:       %total.ref.loc18_9: ref %i64 = name_ref total, %total
// CHECK:STDOUT:       %Add.ref: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:       %total.ref.loc18_21: ref %i64 = name_ref total, %total
// CHECK:STDOUT:       %x.ref: @tuple.type.as.Code.impl.Get.%pack_type.loc15_10.2 (%pack_type.6c6) = name_ref x, %x
// CHECK:STDOUT:       %.loc18_28.1: Core.IntLiteral = pack_index [symbolic = %.loc16_22.6 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc18_28.2: Core.IntLiteral = pack_index [symbolic = %.loc16_22.6 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc18_28.3: %Code.type = pack_element constants.%T.7c0, %.loc18_28.2 [symbolic = %.loc16_22.7 (constants.%.3c6)]
// CHECK:STDOUT:       %as_type.loc18: type = facet_access_type %.loc18_28.3 [symbolic = %as_type.loc16_22.2 (constants.%as_type.0f9)]
// CHECK:STDOUT:       %.loc18_28.4: type = converted %.loc18_28.3, %as_type.loc18 [symbolic = %as_type.loc16_22.2 (constants.%as_type.0f9)]
// CHECK:STDOUT:       %.loc18_28.5: @tuple.type.as.Code.impl.Get.%as_type.loc16_22.2 (%as_type.0f9) = pack_element %x.ref, %.loc18_28.1
// CHECK:STDOUT:       %Get.ref: %Code.assoc_type = name_ref Get, @Code.WithSelf.%assoc0 [concrete = constants.%assoc0.a46]
// CHECK:STDOUT:       %impl.elem0.loc18_34.1: @tuple.type.as.Code.impl.Get.%.loc18_34 (%.8a1) = impl_witness_access constants.%Code.lookup_impl_witness.57d, element0 [symbolic = %impl.elem0.loc18_34.2 (constants.%impl.elem0.623)]
// CHECK:STDOUT:       %bound_method.loc18_34: <bound method> = bound_method %.loc18_28.5, %impl.elem0.loc18_34.1
// CHECK:STDOUT:       %.loc18_39.1: %Code.type = converted constants.%as_type.0f9, constants.%.3c6 [symbolic = %.loc16_22.7 (constants.%.3c6)]
// CHECK:STDOUT:       %.loc18_39.2: %Code.type = converted constants.%as_type.0f9, constants.%.3c6 [symbolic = %.loc16_22.7 (constants.%.3c6)]
// CHECK:STDOUT:       %specific_impl_fn.loc18_34.1: <specific function> = specific_impl_function %impl.elem0.loc18_34.1, @Code.WithSelf.Get(constants.%.3c6) [symbolic = %specific_impl_fn.loc18_34.2 (constants.%specific_impl_fn.db5)]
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
// CHECK:STDOUT:     %impl.elem0.loc19: %.828 = impl_witness_access constants.%Copy.impl_witness.ecc, element0 [concrete = constants.%Int.as.Copy.impl.Op.f9d]
// CHECK:STDOUT:     %bound_method.loc19_12.1: <bound method> = bound_method %.loc19, %impl.elem0.loc19
// CHECK:STDOUT:     %specific_fn.loc19: <specific function> = specific_function %impl.elem0.loc19, @Int.as.Copy.impl.Op(constants.%int_64) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc19_12.2: <bound method> = bound_method %.loc19, %specific_fn.loc19
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i64 = call %bound_method.loc19_12.2(%.loc19)
// CHECK:STDOUT:     %Destroy.facet.loc17_5.1: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:     %.loc17_5.2: %Destroy.type = converted constants.%i64, %Destroy.facet.loc17_5.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:     %Destroy.facet.loc17_5.2: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:     %.loc17_5.3: %Destroy.type = converted constants.%i64, %Destroy.facet.loc17_5.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%total.var)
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
// CHECK:STDOUT:   %Get.ref: %Code.assoc_type = name_ref Get, @Code.WithSelf.%assoc0 [concrete = constants.%assoc0.a46]
// CHECK:STDOUT:   %impl.elem0: %.c4e = impl_witness_access constants.%Code.impl_witness.55c, element0 [concrete = constants.%tuple.type.as.Code.impl.Get.8e1]
// CHECK:STDOUT:   %bound_method.loc26_11: <bound method> = bound_method %t.ref, %impl.elem0
// CHECK:STDOUT:   %int_2.loc26_23.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc26_23.1: %pack_type.8f6 = pack_value (constants.%i64, constants.%tuple.type.fc1) [concrete = constants.%.ab9]
// CHECK:STDOUT:   %int_2.loc26_23.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc26_23.2: %pack_type.8f6 = pack_value (constants.%i64, constants.%tuple.type.fc1) [concrete = constants.%.ab9]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @tuple.type.as.Code.impl.Get(constants.%int_2, constants.%.1b4) [concrete = constants.%tuple.type.as.Code.impl.Get.specific_fn.ffa]
// CHECK:STDOUT:   %bound_method.loc26_23: <bound method> = bound_method %t.ref, %specific_fn
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.call: init %i64 = call %bound_method.loc26_23(%t.ref)
// CHECK:STDOUT:   return %tuple.type.as.Code.impl.Get.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Code.impl(constants.%arity, constants.%T.7c0) {
// CHECK:STDOUT:   %arity.patt.loc14_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc14_14.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc14_24 => constants.%pack_type.104
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.2ee
// CHECK:STDOUT:   %T.patt.loc14_24.2 => constants.%T.patt.003
// CHECK:STDOUT:   %T.loc14_24.1 => constants.%T.7c0
// CHECK:STDOUT:   %.loc14_14.2 => constants.%.cc3
// CHECK:STDOUT:   %.loc14_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc14_37.2 => constants.%.3c6
// CHECK:STDOUT:   %tuple.type.loc14_43.1 => constants.%tuple.type.85b
// CHECK:STDOUT:   %tuple => constants.%tuple.277
// CHECK:STDOUT:   %pack_type.loc14_43 => constants.%pack_type.6c6
// CHECK:STDOUT:   %tuple.type.loc14_43.2 => constants.%tuple.type.950
// CHECK:STDOUT:   %.loc14_53 => constants.%.23d
// CHECK:STDOUT:   %Code.impl_witness.loc14_53.2 => constants.%Code.impl_witness.125
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type => constants.%tuple.type.as.Code.impl.Get.type.692
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get => constants.%tuple.type.as.Code.impl.Get.c17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Code.impl.Get(constants.%arity, constants.%T.7c0) {
// CHECK:STDOUT:   %arity => constants.%arity
// CHECK:STDOUT:   %pack_type.loc15_10.1 => constants.%pack_type.104
// CHECK:STDOUT:   %T => constants.%T.7c0
// CHECK:STDOUT:   %pack_type.loc15_10.2 => constants.%pack_type.6c6
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.950
// CHECK:STDOUT:   %pattern_type.loc15 => constants.%pattern_type.26d
// CHECK:STDOUT:   %self.param_patt.loc15_10.2 => constants.%self.param_patt.929
// CHECK:STDOUT:   %self.patt.loc15_10.2 => constants.%self.patt.a0d
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Code.impl(constants.%int_2, constants.%.8e9) {
// CHECK:STDOUT:   %arity.patt.loc14_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc14_14.1 => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc14_24 => constants.%pack_type.a94
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.773
// CHECK:STDOUT:   %T.patt.loc14_24.2 => constants.%T.patt.b9f
// CHECK:STDOUT:   %T.loc14_24.1 => constants.%.8e9
// CHECK:STDOUT:   %.loc14_14.2 => constants.%.65a
// CHECK:STDOUT:   %.loc14_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc14_37.2 => constants.%.4da
// CHECK:STDOUT:   %tuple.type.loc14_43.1 => constants.%tuple.type.5bf
// CHECK:STDOUT:   %tuple => constants.%tuple.4b5
// CHECK:STDOUT:   %pack_type.loc14_43 => constants.%pack_type.872
// CHECK:STDOUT:   %tuple.type.loc14_43.2 => constants.%tuple.type.fc1
// CHECK:STDOUT:   %.loc14_53 => constants.%.6ba
// CHECK:STDOUT:   %Code.impl_witness.loc14_53.2 => constants.%Code.impl_witness.1bd
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type => constants.%tuple.type.as.Code.impl.Get.type.e83
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get => constants.%tuple.type.as.Code.impl.Get.d0d
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Code.impl(constants.%int_2, constants.%.1b4) {
// CHECK:STDOUT:   %arity.patt.loc14_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc14_14.1 => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc14_24 => constants.%pack_type.a94
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.773
// CHECK:STDOUT:   %T.patt.loc14_24.2 => constants.%T.patt.b9f
// CHECK:STDOUT:   %T.loc14_24.1 => constants.%.1b4
// CHECK:STDOUT:   %.loc14_14.2 => constants.%.65a
// CHECK:STDOUT:   %.loc14_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc14_37.2 => constants.%.c54
// CHECK:STDOUT:   %tuple.type.loc14_43.1 => constants.%tuple.type.5bf
// CHECK:STDOUT:   %tuple => constants.%tuple.1cc
// CHECK:STDOUT:   %pack_type.loc14_43 => constants.%pack_type.b96
// CHECK:STDOUT:   %tuple.type.loc14_43.2 => constants.%tuple.type.828
// CHECK:STDOUT:   %.loc14_53 => constants.%.fb6
// CHECK:STDOUT:   %Code.impl_witness.loc14_53.2 => constants.%Code.impl_witness.55c
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.type => constants.%tuple.type.as.Code.impl.Get.type.262
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get => constants.%tuple.type.as.Code.impl.Get.8e1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Code.impl.Get(constants.%int_2, constants.%.1b4) {
// CHECK:STDOUT:   %arity => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc15_10.1 => constants.%pack_type.a94
// CHECK:STDOUT:   %T => constants.%.1b4
// CHECK:STDOUT:   %pack_type.loc15_10.2 => constants.%pack_type.b96
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.828
// CHECK:STDOUT:   %pattern_type.loc15 => constants.%pattern_type.a58
// CHECK:STDOUT:   %self.param_patt.loc15_10.2 => constants.%self.param_patt.318
// CHECK:STDOUT:   %self.patt.loc15_10.2 => constants.%self.patt.80f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc15 => constants.%complete_type.dcb
// CHECK:STDOUT:   %.loc16_22.6 => constants.%.4ee
// CHECK:STDOUT:   %.loc16_22.7 => constants.%.c54
// CHECK:STDOUT:   %as_type.loc16_22.2 => constants.%as_type.3f9
// CHECK:STDOUT:   %require_complete.loc16 => constants.%complete_type.f9e
// CHECK:STDOUT:   %pattern_type.loc16 => constants.%pattern_type.5d7
// CHECK:STDOUT:   %x.patt.loc16_20.2 => constants.%x.patt.50c
// CHECK:STDOUT:   %.loc16_10.9 => constants.%.c73
// CHECK:STDOUT:   %.loc16_10.10 => constants.%.83f
// CHECK:STDOUT:   %require_complete.loc18 => constants.%require_complete.b28
// CHECK:STDOUT:   %Code.WithSelf.Get.type => constants.%Code.WithSelf.Get.type.4ad
// CHECK:STDOUT:   %.loc18_34 => constants.%.b26
// CHECK:STDOUT:   %Code.lookup_impl_witness => constants.%Code.lookup_impl_witness.4cc
// CHECK:STDOUT:   %impl.elem0.loc18_34.2 => constants.%impl.elem0.9ff
// CHECK:STDOUT:   %specific_impl_fn.loc18_34.2 => constants.%specific_impl_fn.3d4
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Code.impl.Get(constants.%int_2, constants.%.8e9) {
// CHECK:STDOUT:   %arity => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc15_10.1 => constants.%pack_type.a94
// CHECK:STDOUT:   %T => constants.%.8e9
// CHECK:STDOUT:   %pack_type.loc15_10.2 => constants.%pack_type.872
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.fc1
// CHECK:STDOUT:   %pattern_type.loc15 => constants.%pattern_type.652
// CHECK:STDOUT:   %self.param_patt.loc15_10.2 => constants.%self.param_patt.32b
// CHECK:STDOUT:   %self.patt.loc15_10.2 => constants.%self.patt.67d
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc15 => constants.%complete_type.062
// CHECK:STDOUT:   %.loc16_22.6 => constants.%.4ee
// CHECK:STDOUT:   %.loc16_22.7 => constants.%.4da
// CHECK:STDOUT:   %as_type.loc16_22.2 => constants.%as_type.770
// CHECK:STDOUT:   %require_complete.loc16 => constants.%complete_type.839
// CHECK:STDOUT:   %pattern_type.loc16 => constants.%pattern_type.274
// CHECK:STDOUT:   %x.patt.loc16_20.2 => constants.%x.patt.67b
// CHECK:STDOUT:   %.loc16_10.9 => constants.%.4df
// CHECK:STDOUT:   %.loc16_10.10 => constants.%.78f
// CHECK:STDOUT:   %require_complete.loc18 => constants.%require_complete.763
// CHECK:STDOUT:   %Code.WithSelf.Get.type => constants.%Code.WithSelf.Get.type.b3a
// CHECK:STDOUT:   %.loc18_34 => constants.%.e99
// CHECK:STDOUT:   %Code.lookup_impl_witness => constants.%Code.lookup_impl_witness.8e0
// CHECK:STDOUT:   %impl.elem0.loc18_34.2 => constants.%impl.elem0.cdc
// CHECK:STDOUT:   %specific_impl_fn.loc18_34.2 => constants.%specific_impl_fn.037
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
// CHECK:STDOUT:   %pack_type.8f6: type = pack_type type, %int_2 [concrete]
// CHECK:STDOUT:   %.215: %pack_type.8f6 = pack_value (%i64, bool) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.d54: <witness> = impl_witness @tuple.type.as.Count.impl.%Count.impl_witness_table, @tuple.type.as.Count.impl(%int_2, %.215) [concrete]
// CHECK:STDOUT:   %Count.facet.7a1: %Count.type = facet_value %tuple.type.0ea, (%Count.impl_witness.d54) [concrete]
// CHECK:STDOUT:   %Use.specific_fn: <specific function> = specific_function %Use, @Use(%Count.facet.7a1) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%t.param: %tuple.type.0ea) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Use.ref: %Use.type = name_ref Use, file.%Use.decl [concrete = constants.%Use]
// CHECK:STDOUT:   %t.ref: %tuple.type.0ea = name_ref t, %t
// CHECK:STDOUT:   %Count.facet.loc15_15.1: %Count.type = facet_value constants.%tuple.type.0ea, (constants.%Count.impl_witness.d54) [concrete = constants.%Count.facet.7a1]
// CHECK:STDOUT:   %.loc15_15.1: %Count.type = converted constants.%tuple.type.0ea, %Count.facet.loc15_15.1 [concrete = constants.%Count.facet.7a1]
// CHECK:STDOUT:   %Count.facet.loc15_15.2: %Count.type = facet_value constants.%tuple.type.0ea, (constants.%Count.impl_witness.d54) [concrete = constants.%Count.facet.7a1]
// CHECK:STDOUT:   %.loc15_15.2: %Count.type = converted constants.%tuple.type.0ea, %Count.facet.loc15_15.2 [concrete = constants.%Count.facet.7a1]
// CHECK:STDOUT:   %Use.specific_fn: <specific function> = specific_function %Use.ref, @Use(constants.%Count.facet.7a1) [concrete = constants.%Use.specific_fn]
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
// CHECK:STDOUT:   %assoc0.32a: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %Count.impl_witness.573: <witness> = impl_witness @i64.as.Count.impl.%Count.impl_witness_table [concrete]
// CHECK:STDOUT:   %i64.as.Count.impl.N.type: type = fn_type @i64.as.Count.impl.N [concrete]
// CHECK:STDOUT:   %i64.as.Count.impl.N: %i64.as.Count.impl.N.type = struct_value () [concrete]
// CHECK:STDOUT:   %Count.facet.084: %Count.type = facet_value %i64, (%Count.impl_witness.573) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.84c: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.084) [concrete]
// CHECK:STDOUT:   %.e0a: type = fn_type_with_self_type %Count.WithSelf.N.type.84c, %Count.facet.084 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%x.param: %i64) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref: %i64 = name_ref x, %x
// CHECK:STDOUT:   %Count.ref: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.32a]
// CHECK:STDOUT:   %impl.elem0: %.e0a = impl_witness_access constants.%Count.impl_witness.573, element0 [concrete = constants.%i64.as.Count.impl.N]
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
// CHECK:STDOUT:   %assoc0.32a: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.c29: type = pack_type type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.fc0: type = pattern_type %pack_type.c29 [symbolic]
// CHECK:STDOUT:   %T.patt: %pattern_type.fc0 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T: %pack_type.c29 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.99e: %pattern_type.fc0 = pack_expansion_pattern %T.patt, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.425: type = pack_element %T, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.852: type = tuple_type (%pack_type.c29) [symbolic]
// CHECK:STDOUT:   %tuple: %tuple.type.852 = tuple_value (%T) [symbolic]
// CHECK:STDOUT:   %pack_type.8fb: type = pack_type %T, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.423: type = tuple_type (%pack_type.8fb) [symbolic]
// CHECK:STDOUT:   %pattern_type.e36: type = pattern_type %tuple.type.423 [symbolic]
// CHECK:STDOUT:   %require_complete.f6f: <witness> = require_complete_type %tuple.type.423 [symbolic]
// CHECK:STDOUT:   %t.param_patt: %pattern_type.e36 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt: %pattern_type.e36 = wrapper_binding_pattern t, %t.param_patt [symbolic]
// CHECK:STDOUT:   %H.type: type = fn_type @H [concrete]
// CHECK:STDOUT:   %H: %H.type = struct_value () [concrete]
// CHECK:STDOUT:   %Count.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type.423, @Count [symbolic]
// CHECK:STDOUT:   %Count.facet.2b3: %Count.type = facet_value %tuple.type.423, (%Count.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %Count.WithSelf.N.type.573: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.2b3) [symbolic]
// CHECK:STDOUT:   %.f73: type = fn_type_with_self_type %Count.WithSelf.N.type.573, %Count.facet.2b3 [symbolic]
// CHECK:STDOUT:   %impl.elem0: %.f73 = impl_witness_access %Count.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn: <specific function> = specific_impl_function %impl.elem0, @Count.WithSelf.N(%Count.facet.2b3) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %H.decl: %H.type = fn_decl @H [concrete = constants.%H] {
// CHECK:STDOUT:     %arity.patt.loc12_6.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc12_6.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc12_16.1: @H.%pattern_type.loc12_16 (%pattern_type.fc0) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc12_16.2 (constants.%T.patt)]
// CHECK:STDOUT:     %.loc12_6.1: @H.%pattern_type.loc12_16 (%pattern_type.fc0) = pack_expansion_pattern %T.patt.loc12_16.1, %arity.patt.loc12_6.1 [symbolic = %.loc12_6.2 (constants.%.99e)]
// CHECK:STDOUT:     %t.param_patt.loc12_25.1: @H.%pattern_type.loc12_25 (%pattern_type.e36) = value_param_pattern [symbolic = %t.param_patt.loc12_25.2 (constants.%t.param_patt)]
// CHECK:STDOUT:     %t.patt.loc12_25.1: @H.%pattern_type.loc12_25 (%pattern_type.e36) = wrapper_binding_pattern t, %t.param_patt.loc12_25.1 [symbolic = %t.patt.loc12_25.2 (constants.%t.patt)]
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
// CHECK:STDOUT:     %T.loc12_16.2: @H.%pack_type.loc12_16 (%pack_type.c29) = symbolic_binding T, 1 [symbolic = %T.loc12_16.1 (constants.%T)]
// CHECK:STDOUT:     %t.param: @H.%tuple.type.loc12_38.2 (%tuple.type.423) = value_param call_param0
// CHECK:STDOUT:     %.loc12_38.1: type = splice_block %.loc12_38.3 [symbolic = %tuple.type.loc12_38.2 (constants.%tuple.type.423)] {
// CHECK:STDOUT:       %.loc12_38.2: @H.%tuple.type.loc12_38.1 (%tuple.type.852) = tuple_literal (constants.%T) [symbolic = %tuple (constants.%tuple)]
// CHECK:STDOUT:       %.loc12_38.3: type = converted %.loc12_38.2, constants.%tuple.type.423 [symbolic = %tuple.type.loc12_38.2 (constants.%tuple.type.423)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %t: @H.%tuple.type.loc12_38.2 (%tuple.type.423) = wrapper_binding t, %t.param
// CHECK:STDOUT:     %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @H(%arity.loc12_6.2: Core.IntLiteral, %T.loc12_16.2: @H.%pack_type.loc12_16 (%pack_type.c29)) {
// CHECK:STDOUT:   %arity.patt.loc12_6.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc12_6.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc12_6.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc12_6.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc12_16: type = pack_type type, %arity.loc12_6.1 [symbolic = %pack_type.loc12_16 (constants.%pack_type.c29)]
// CHECK:STDOUT:   %pattern_type.loc12_16: type = pattern_type %pack_type.loc12_16 [symbolic = %pattern_type.loc12_16 (constants.%pattern_type.fc0)]
// CHECK:STDOUT:   %T.patt.loc12_16.2: @H.%pattern_type.loc12_16 (%pattern_type.fc0) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc12_16.2 (constants.%T.patt)]
// CHECK:STDOUT:   %T.loc12_16.1: @H.%pack_type.loc12_16 (%pack_type.c29) = symbolic_binding T, 1 [symbolic = %T.loc12_16.1 (constants.%T)]
// CHECK:STDOUT:   %.loc12_6.2: @H.%pattern_type.loc12_16 (%pattern_type.fc0) = pack_expansion_pattern %T.patt.loc12_16.2, %arity.patt.loc12_6.2 [symbolic = %.loc12_6.2 (constants.%.99e)]
// CHECK:STDOUT:   %.loc12_32.1: Core.IntLiteral = pack_index [symbolic = %.loc12_32.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc12_32.2: type = pack_element %T.loc12_16.1, %.loc12_32.1 [symbolic = %.loc12_32.2 (constants.%.425)]
// CHECK:STDOUT:   %tuple.type.loc12_38.1: type = tuple_type (%pack_type.loc12_16) [symbolic = %tuple.type.loc12_38.1 (constants.%tuple.type.852)]
// CHECK:STDOUT:   %tuple: @H.%tuple.type.loc12_38.1 (%tuple.type.852) = tuple_value (%T.loc12_16.1) [symbolic = %tuple (constants.%tuple)]
// CHECK:STDOUT:   %pack_type.loc12_38: type = pack_type %T.loc12_16.1, %arity.loc12_6.1 [symbolic = %pack_type.loc12_38 (constants.%pack_type.8fb)]
// CHECK:STDOUT:   %tuple.type.loc12_38.2: type = tuple_type (%pack_type.loc12_38) [symbolic = %tuple.type.loc12_38.2 (constants.%tuple.type.423)]
// CHECK:STDOUT:   %pattern_type.loc12_25: type = pattern_type %tuple.type.loc12_38.2 [symbolic = %pattern_type.loc12_25 (constants.%pattern_type.e36)]
// CHECK:STDOUT:   %t.param_patt.loc12_25.2: @H.%pattern_type.loc12_25 (%pattern_type.e36) = value_param_pattern [symbolic = %t.param_patt.loc12_25.2 (constants.%t.param_patt)]
// CHECK:STDOUT:   %t.patt.loc12_25.2: @H.%pattern_type.loc12_25 (%pattern_type.e36) = wrapper_binding_pattern t, %t.param_patt.loc12_25.2 [symbolic = %t.patt.loc12_25.2 (constants.%t.patt)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type.loc12_38.2 [symbolic = %require_complete (constants.%require_complete.f6f)]
// CHECK:STDOUT:   %Count.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type.loc12_38.2, @Count [symbolic = %Count.lookup_impl_witness (constants.%Count.lookup_impl_witness)]
// CHECK:STDOUT:   %Count.facet.loc13_11: %Count.type = facet_value %tuple.type.loc12_38.2, (%Count.lookup_impl_witness) [symbolic = %Count.facet.loc13_11 (constants.%Count.facet.2b3)]
// CHECK:STDOUT:   %Count.WithSelf.N.type: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.loc13_11) [symbolic = %Count.WithSelf.N.type (constants.%Count.WithSelf.N.type.573)]
// CHECK:STDOUT:   %.loc13_11: type = fn_type_with_self_type %Count.WithSelf.N.type, %Count.facet.loc13_11 [symbolic = %.loc13_11 (constants.%.f73)]
// CHECK:STDOUT:   %impl.elem0.loc13_11.2: @H.%.loc13_11 (%.f73) = impl_witness_access %Count.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc13_11.2 (constants.%impl.elem0)]
// CHECK:STDOUT:   %specific_impl_fn.loc13_11.2: <specific function> = specific_impl_function %impl.elem0.loc13_11.2, @Count.WithSelf.N(%Count.facet.loc13_11) [symbolic = %specific_impl_fn.loc13_11.2 (constants.%specific_impl_fn)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @H.%tuple.type.loc12_38.2 (%tuple.type.423)) -> out %return.param: %i64 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %t.ref: @H.%tuple.type.loc12_38.2 (%tuple.type.423) = name_ref t, %t
// CHECK:STDOUT:     %Count.ref: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:     %N.ref: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.32a]
// CHECK:STDOUT:     %impl.elem0.loc13_11.1: @H.%.loc13_11 (%.f73) = impl_witness_access constants.%Count.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc13_11.2 (constants.%impl.elem0)]
// CHECK:STDOUT:     %bound_method.loc13_11: <bound method> = bound_method %t.ref, %impl.elem0.loc13_11.1
// CHECK:STDOUT:     %Count.facet.loc13_22.1: %Count.type = facet_value constants.%tuple.type.423, (constants.%Count.lookup_impl_witness) [symbolic = %Count.facet.loc13_11 (constants.%Count.facet.2b3)]
// CHECK:STDOUT:     %.loc13_22.1: %Count.type = converted constants.%tuple.type.423, %Count.facet.loc13_22.1 [symbolic = %Count.facet.loc13_11 (constants.%Count.facet.2b3)]
// CHECK:STDOUT:     %Count.facet.loc13_22.2: %Count.type = facet_value constants.%tuple.type.423, (constants.%Count.lookup_impl_witness) [symbolic = %Count.facet.loc13_11 (constants.%Count.facet.2b3)]
// CHECK:STDOUT:     %.loc13_22.2: %Count.type = converted constants.%tuple.type.423, %Count.facet.loc13_22.2 [symbolic = %Count.facet.loc13_11 (constants.%Count.facet.2b3)]
// CHECK:STDOUT:     %specific_impl_fn.loc13_11.1: <specific function> = specific_impl_function %impl.elem0.loc13_11.1, @Count.WithSelf.N(constants.%Count.facet.2b3) [symbolic = %specific_impl_fn.loc13_11.2 (constants.%specific_impl_fn)]
// CHECK:STDOUT:     %bound_method.loc13_22: <bound method> = bound_method %t.ref, %specific_impl_fn.loc13_11.1
// CHECK:STDOUT:     %Count.WithSelf.N.call: init %i64 = call %bound_method.loc13_22(%t.ref)
// CHECK:STDOUT:     return %Count.WithSelf.N.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @H(constants.%arity, constants.%T) {
// CHECK:STDOUT:   %arity.patt.loc12_6.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc12_6.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc12_16 => constants.%pack_type.c29
// CHECK:STDOUT:   %pattern_type.loc12_16 => constants.%pattern_type.fc0
// CHECK:STDOUT:   %T.patt.loc12_16.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc12_16.1 => constants.%T
// CHECK:STDOUT:   %.loc12_6.2 => constants.%.99e
// CHECK:STDOUT:   %.loc12_32.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc12_32.2 => constants.%.425
// CHECK:STDOUT:   %tuple.type.loc12_38.1 => constants.%tuple.type.852
// CHECK:STDOUT:   %tuple => constants.%tuple
// CHECK:STDOUT:   %pack_type.loc12_38 => constants.%pack_type.8fb
// CHECK:STDOUT:   %tuple.type.loc12_38.2 => constants.%tuple.type.423
// CHECK:STDOUT:   %pattern_type.loc12_25 => constants.%pattern_type.e36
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
// CHECK:STDOUT:   %assoc0.32a: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.c29: type = pack_type type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.fc0: type = pattern_type %pack_type.c29 [symbolic]
// CHECK:STDOUT:   %T.patt: %pattern_type.fc0 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T: %pack_type.c29 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.99e: %pattern_type.fc0 = pack_expansion_pattern %T.patt, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.425: type = pack_element %T, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.852: type = tuple_type (%pack_type.c29) [symbolic]
// CHECK:STDOUT:   %tuple: %tuple.type.852 = tuple_value (%T) [symbolic]
// CHECK:STDOUT:   %pack_type.8fb: type = pack_type %T, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.423: type = tuple_type (%pack_type.8fb) [symbolic]
// CHECK:STDOUT:   %.317: <witness> = impl_self_witness %tuple.type.423, @Count [symbolic]
// CHECK:STDOUT:   %Count.impl_witness: <witness> = impl_witness @tuple.type.as.Count.impl.%Count.impl_witness_table, @tuple.type.as.Count.impl(%arity, %T) [symbolic]
// CHECK:STDOUT:   %pattern_type.e36: type = pattern_type %tuple.type.423 [symbolic]
// CHECK:STDOUT:   %self.param_patt.280: %pattern_type.e36 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.d43: %pattern_type.e36 = wrapper_binding_pattern self, %self.param_patt.280 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%arity, %T) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N: %tuple.type.as.Count.impl.N.type = struct_value () [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.Twice.type: type = fn_type @tuple.type.as.Count.impl.Twice, @tuple.type.as.Count.impl(%arity, %T) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.Twice: %tuple.type.as.Count.impl.Twice.type = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.f6f: <witness> = require_complete_type %tuple.type.423 [symbolic]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.e56: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.b1b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.e56 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.b1b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.4cd: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.7ee: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.4cd, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.8f5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.8f5 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_7.240: %i64 = int_value 7 [concrete]
// CHECK:STDOUT:   %Count.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type.423, @Count [symbolic]
// CHECK:STDOUT:   %Count.facet.2b3: %Count.type = facet_value %tuple.type.423, (%Count.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %Count.WithSelf.N.type.573: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.2b3) [symbolic]
// CHECK:STDOUT:   %.f73: type = fn_type_with_self_type %Count.WithSelf.N.type.573, %Count.facet.2b3 [symbolic]
// CHECK:STDOUT:   %impl.elem0: %.f73 = impl_witness_access %Count.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn: <specific function> = specific_impl_function %impl.elem0, @Count.WithSelf.N(%Count.facet.2b3) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @tuple.type.as.Count.impl [concrete] {
// CHECK:STDOUT:     %arity.patt.loc9_14.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc9_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc9_24.1: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.fc0) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc9_24.2 (constants.%T.patt)]
// CHECK:STDOUT:     %.loc9_14.1: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.fc0) = pack_expansion_pattern %T.patt.loc9_24.1, %arity.patt.loc9_14.1 [symbolic = %.loc9_14.2 (constants.%.99e)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc9_43.1: @tuple.type.as.Count.impl.%tuple.type.loc9_43.1 (%tuple.type.852) = tuple_literal (constants.%T) [symbolic = %tuple (constants.%tuple)]
// CHECK:STDOUT:     %.loc9_43.2: type = converted %.loc9_43.1, constants.%tuple.type.423 [symbolic = %tuple.type.loc9_43.2 (constants.%tuple.type.423)]
// CHECK:STDOUT:     %Count.ref: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:     %arity.loc9_14.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc9_14.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc9_26.1: type = splice_block %.loc9_26.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc9_26.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc9_24.2: @tuple.type.as.Count.impl.%pack_type.loc9_24 (%pack_type.c29) = symbolic_binding T, 1 [symbolic = %T.loc9_24.1 (constants.%T)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc9: <witness> = impl_self_witness @tuple.type.as.Count.impl.%.loc9_43.2, @Count [symbolic = @tuple.type.as.Count.impl.%.loc9_54 (constants.%.317)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic impl @tuple.type.as.Count.impl(%arity.loc9_14.2: Core.IntLiteral, %T.loc9_24.2: @tuple.type.as.Count.impl.%pack_type.loc9_24 (%pack_type.c29)) {
// CHECK:STDOUT:   %arity.patt.loc9_14.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc9_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc9_14.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc9_14.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc9_24: type = pack_type type, %arity.loc9_14.1 [symbolic = %pack_type.loc9_24 (constants.%pack_type.c29)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %pack_type.loc9_24 [symbolic = %pattern_type (constants.%pattern_type.fc0)]
// CHECK:STDOUT:   %T.patt.loc9_24.2: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.fc0) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc9_24.2 (constants.%T.patt)]
// CHECK:STDOUT:   %T.loc9_24.1: @tuple.type.as.Count.impl.%pack_type.loc9_24 (%pack_type.c29) = symbolic_binding T, 1 [symbolic = %T.loc9_24.1 (constants.%T)]
// CHECK:STDOUT:   %.loc9_14.2: @tuple.type.as.Count.impl.%pattern_type (%pattern_type.fc0) = pack_expansion_pattern %T.patt.loc9_24.2, %arity.patt.loc9_14.2 [symbolic = %.loc9_14.2 (constants.%.99e)]
// CHECK:STDOUT:   %.loc9_37.1: Core.IntLiteral = pack_index [symbolic = %.loc9_37.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc9_37.2: type = pack_element %T.loc9_24.1, %.loc9_37.1 [symbolic = %.loc9_37.2 (constants.%.425)]
// CHECK:STDOUT:   %tuple.type.loc9_43.1: type = tuple_type (%pack_type.loc9_24) [symbolic = %tuple.type.loc9_43.1 (constants.%tuple.type.852)]
// CHECK:STDOUT:   %tuple: @tuple.type.as.Count.impl.%tuple.type.loc9_43.1 (%tuple.type.852) = tuple_value (%T.loc9_24.1) [symbolic = %tuple (constants.%tuple)]
// CHECK:STDOUT:   %pack_type.loc9_43: type = pack_type %T.loc9_24.1, %arity.loc9_14.1 [symbolic = %pack_type.loc9_43 (constants.%pack_type.8fb)]
// CHECK:STDOUT:   %tuple.type.loc9_43.2: type = tuple_type (%pack_type.loc9_43) [symbolic = %tuple.type.loc9_43.2 (constants.%tuple.type.423)]
// CHECK:STDOUT:   %.loc9_54: <witness> = impl_self_witness %tuple.type.loc9_43.2, @Count [symbolic = %.loc9_54 (constants.%.317)]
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
// CHECK:STDOUT:       %self.param_patt.loc10_15.1: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.e36) = value_param_pattern [symbolic = %self.param_patt.loc10_15.2 (constants.%self.param_patt.280)]
// CHECK:STDOUT:       %self.patt.loc10_15.1: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.e36) = wrapper_binding_pattern self, %self.param_patt.loc10_15.1 [symbolic = %self.patt.loc10_15.2 (constants.%self.patt.d43)]
// CHECK:STDOUT:       %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:       %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %.loc10_24: Core.Form = init_form %i64 [concrete = constants.%.baa]
// CHECK:STDOUT:       %self.param: @tuple.type.as.Count.impl.N.%tuple.type (%tuple.type.423) = value_param call_param0
// CHECK:STDOUT:       %.loc10_15.1: type = splice_block %Self.ref [symbolic = %tuple.type (constants.%tuple.type.423)] {
// CHECK:STDOUT:         %.loc10_15.2: type = specific_constant @tuple.type.as.Count.impl.%.loc9_43.2, @tuple.type.as.Count.impl(constants.%arity, constants.%T) [symbolic = %tuple.type (constants.%tuple.type.423)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc10_15.2 [symbolic = %tuple.type (constants.%tuple.type.423)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @tuple.type.as.Count.impl.N.%tuple.type (%tuple.type.423) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:       %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %tuple.type.as.Count.impl.Twice.decl: @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.Twice.type (%tuple.type.as.Count.impl.Twice.type) = fn_decl @tuple.type.as.Count.impl.Twice [symbolic = @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.Twice (constants.%tuple.type.as.Count.impl.Twice)] {
// CHECK:STDOUT:       %self.param_patt.loc11_12.1: @tuple.type.as.Count.impl.Twice.%pattern_type (%pattern_type.e36) = value_param_pattern [symbolic = %self.param_patt.loc11_12.2 (constants.%self.param_patt.280)]
// CHECK:STDOUT:       %self.patt.loc11_12.1: @tuple.type.as.Count.impl.Twice.%pattern_type (%pattern_type.e36) = wrapper_binding_pattern self, %self.param_patt.loc11_12.1 [symbolic = %self.patt.loc11_12.2 (constants.%self.patt.d43)]
// CHECK:STDOUT:       %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:       %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %.loc11_21: Core.Form = init_form %i64 [concrete = constants.%.baa]
// CHECK:STDOUT:       %self.param: @tuple.type.as.Count.impl.Twice.%tuple.type (%tuple.type.423) = value_param call_param0
// CHECK:STDOUT:       %.loc11_12.1: type = splice_block %Self.ref [symbolic = %tuple.type (constants.%tuple.type.423)] {
// CHECK:STDOUT:         %.loc11_12.2: type = specific_constant @tuple.type.as.Count.impl.%.loc9_43.2, @tuple.type.as.Count.impl(constants.%arity, constants.%T) [symbolic = %tuple.type (constants.%tuple.type.423)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc11_12.2 [symbolic = %tuple.type (constants.%tuple.type.423)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @tuple.type.as.Count.impl.Twice.%tuple.type (%tuple.type.423) = wrapper_binding self, %self.param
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
// CHECK:STDOUT: generic fn @tuple.type.as.Count.impl.N(@tuple.type.as.Count.impl.%arity.loc9_14.2: Core.IntLiteral, @tuple.type.as.Count.impl.%T.loc9_24.2: @tuple.type.as.Count.impl.%pack_type.loc9_24 (%pack_type.c29)) {
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc10_15.1: type = pack_type type, %arity [symbolic = %pack_type.loc10_15.1 (constants.%pack_type.c29)]
// CHECK:STDOUT:   %T: @tuple.type.as.Count.impl.N.%pack_type.loc10_15.1 (%pack_type.c29) = symbolic_binding T, 1 [symbolic = %T (constants.%T)]
// CHECK:STDOUT:   %pack_type.loc10_15.2: type = pack_type %T, %arity [symbolic = %pack_type.loc10_15.2 (constants.%pack_type.8fb)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%pack_type.loc10_15.2) [symbolic = %tuple.type (constants.%tuple.type.423)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %tuple.type [symbolic = %pattern_type (constants.%pattern_type.e36)]
// CHECK:STDOUT:   %self.param_patt.loc10_15.2: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.e36) = value_param_pattern [symbolic = %self.param_patt.loc10_15.2 (constants.%self.param_patt.280)]
// CHECK:STDOUT:   %self.patt.loc10_15.2: @tuple.type.as.Count.impl.N.%pattern_type (%pattern_type.e36) = wrapper_binding_pattern self, %self.param_patt.loc10_15.2 [symbolic = %self.patt.loc10_15.2 (constants.%self.patt.d43)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type [symbolic = %require_complete (constants.%require_complete.f6f)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @tuple.type.as.Count.impl.N.%tuple.type (%tuple.type.423)) -> out %return.param: %i64 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:     %impl.elem0: %.7ee = impl_witness_access constants.%ImplicitAs.impl_witness.b1b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd]
// CHECK:STDOUT:     %bound_method.loc10_38.1: <bound method> = bound_method %int_7, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc10_38.2: <bound method> = bound_method %int_7, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i64 = call %bound_method.loc10_38.2(%int_7) [concrete = constants.%int_7.240]
// CHECK:STDOUT:     %.loc10_38: init %i64 = converted %int_7, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_7.240]
// CHECK:STDOUT:     return %.loc10_38
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @tuple.type.as.Count.impl.Twice(@tuple.type.as.Count.impl.%arity.loc9_14.2: Core.IntLiteral, @tuple.type.as.Count.impl.%T.loc9_24.2: @tuple.type.as.Count.impl.%pack_type.loc9_24 (%pack_type.c29)) {
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc11_12.1: type = pack_type type, %arity [symbolic = %pack_type.loc11_12.1 (constants.%pack_type.c29)]
// CHECK:STDOUT:   %T: @tuple.type.as.Count.impl.Twice.%pack_type.loc11_12.1 (%pack_type.c29) = symbolic_binding T, 1 [symbolic = %T (constants.%T)]
// CHECK:STDOUT:   %pack_type.loc11_12.2: type = pack_type %T, %arity [symbolic = %pack_type.loc11_12.2 (constants.%pack_type.8fb)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%pack_type.loc11_12.2) [symbolic = %tuple.type (constants.%tuple.type.423)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %tuple.type [symbolic = %pattern_type (constants.%pattern_type.e36)]
// CHECK:STDOUT:   %self.param_patt.loc11_12.2: @tuple.type.as.Count.impl.Twice.%pattern_type (%pattern_type.e36) = value_param_pattern [symbolic = %self.param_patt.loc11_12.2 (constants.%self.param_patt.280)]
// CHECK:STDOUT:   %self.patt.loc11_12.2: @tuple.type.as.Count.impl.Twice.%pattern_type (%pattern_type.e36) = wrapper_binding_pattern self, %self.param_patt.loc11_12.2 [symbolic = %self.patt.loc11_12.2 (constants.%self.patt.d43)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type [symbolic = %require_complete (constants.%require_complete.f6f)]
// CHECK:STDOUT:   %Count.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type, @Count [symbolic = %Count.lookup_impl_witness (constants.%Count.lookup_impl_witness)]
// CHECK:STDOUT:   %Count.facet.loc11_38: %Count.type = facet_value %tuple.type, (%Count.lookup_impl_witness) [symbolic = %Count.facet.loc11_38 (constants.%Count.facet.2b3)]
// CHECK:STDOUT:   %Count.WithSelf.N.type: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.loc11_38) [symbolic = %Count.WithSelf.N.type (constants.%Count.WithSelf.N.type.573)]
// CHECK:STDOUT:   %.loc11_38: type = fn_type_with_self_type %Count.WithSelf.N.type, %Count.facet.loc11_38 [symbolic = %.loc11_38 (constants.%.f73)]
// CHECK:STDOUT:   %impl.elem0.loc11_38.2: @tuple.type.as.Count.impl.Twice.%.loc11_38 (%.f73) = impl_witness_access %Count.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc11_38.2 (constants.%impl.elem0)]
// CHECK:STDOUT:   %specific_impl_fn.loc11_38.2: <specific function> = specific_impl_function %impl.elem0.loc11_38.2, @Count.WithSelf.N(%Count.facet.loc11_38) [symbolic = %specific_impl_fn.loc11_38.2 (constants.%specific_impl_fn)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @tuple.type.as.Count.impl.Twice.%tuple.type (%tuple.type.423)) -> out %return.param: %i64 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %self.ref: @tuple.type.as.Count.impl.Twice.%tuple.type (%tuple.type.423) = name_ref self, %self
// CHECK:STDOUT:     %Count.ref: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:     %N.ref: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.32a]
// CHECK:STDOUT:     %impl.elem0.loc11_38.1: @tuple.type.as.Count.impl.Twice.%.loc11_38 (%.f73) = impl_witness_access constants.%Count.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc11_38.2 (constants.%impl.elem0)]
// CHECK:STDOUT:     %bound_method.loc11_38: <bound method> = bound_method %self.ref, %impl.elem0.loc11_38.1
// CHECK:STDOUT:     %Count.facet.loc11_49.1: %Count.type = facet_value constants.%tuple.type.423, (constants.%Count.lookup_impl_witness) [symbolic = %Count.facet.loc11_38 (constants.%Count.facet.2b3)]
// CHECK:STDOUT:     %.loc11_49.1: %Count.type = converted constants.%tuple.type.423, %Count.facet.loc11_49.1 [symbolic = %Count.facet.loc11_38 (constants.%Count.facet.2b3)]
// CHECK:STDOUT:     %Count.facet.loc11_49.2: %Count.type = facet_value constants.%tuple.type.423, (constants.%Count.lookup_impl_witness) [symbolic = %Count.facet.loc11_38 (constants.%Count.facet.2b3)]
// CHECK:STDOUT:     %.loc11_49.2: %Count.type = converted constants.%tuple.type.423, %Count.facet.loc11_49.2 [symbolic = %Count.facet.loc11_38 (constants.%Count.facet.2b3)]
// CHECK:STDOUT:     %specific_impl_fn.loc11_38.1: <specific function> = specific_impl_function %impl.elem0.loc11_38.1, @Count.WithSelf.N(constants.%Count.facet.2b3) [symbolic = %specific_impl_fn.loc11_38.2 (constants.%specific_impl_fn)]
// CHECK:STDOUT:     %bound_method.loc11_49: <bound method> = bound_method %self.ref, %specific_impl_fn.loc11_38.1
// CHECK:STDOUT:     %Count.WithSelf.N.call: init %i64 = call %bound_method.loc11_49(%self.ref)
// CHECK:STDOUT:     return %Count.WithSelf.N.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl(constants.%arity, constants.%T) {
// CHECK:STDOUT:   %arity.patt.loc9_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc9_14.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc9_24 => constants.%pack_type.c29
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.fc0
// CHECK:STDOUT:   %T.patt.loc9_24.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc9_24.1 => constants.%T
// CHECK:STDOUT:   %.loc9_14.2 => constants.%.99e
// CHECK:STDOUT:   %.loc9_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc9_37.2 => constants.%.425
// CHECK:STDOUT:   %tuple.type.loc9_43.1 => constants.%tuple.type.852
// CHECK:STDOUT:   %tuple => constants.%tuple
// CHECK:STDOUT:   %pack_type.loc9_43 => constants.%pack_type.8fb
// CHECK:STDOUT:   %tuple.type.loc9_43.2 => constants.%tuple.type.423
// CHECK:STDOUT:   %.loc9_54 => constants.%.317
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
// CHECK:STDOUT:   %pack_type.loc10_15.1 => constants.%pack_type.c29
// CHECK:STDOUT:   %T => constants.%T
// CHECK:STDOUT:   %pack_type.loc10_15.2 => constants.%pack_type.8fb
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.423
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e36
// CHECK:STDOUT:   %self.param_patt.loc10_15.2 => constants.%self.param_patt.280
// CHECK:STDOUT:   %self.patt.loc10_15.2 => constants.%self.patt.d43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Count.impl.Twice(constants.%arity, constants.%T) {
// CHECK:STDOUT:   %arity => constants.%arity
// CHECK:STDOUT:   %pack_type.loc11_12.1 => constants.%pack_type.c29
// CHECK:STDOUT:   %T => constants.%T
// CHECK:STDOUT:   %pack_type.loc11_12.2 => constants.%pack_type.8fb
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.423
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e36
// CHECK:STDOUT:   %self.param_patt.loc11_12.2 => constants.%self.param_patt.280
// CHECK:STDOUT:   %self.patt.loc11_12.2 => constants.%self.patt.d43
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
// CHECK:STDOUT:   %Count.WithSelf.N.type.2b0: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Self) [symbolic]
// CHECK:STDOUT:   %Count.WithSelf.N.935: %Count.WithSelf.N.type.2b0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Count.assoc_type: type = assoc_entity_type @Count [concrete]
// CHECK:STDOUT:   %assoc0: %Count.assoc_type = assoc_entity element0, imports.%Main.import_ref.040 [concrete]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.c29: type = pack_type type, %arity [symbolic]
// CHECK:STDOUT:   %T: %pack_type.c29 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.13e: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%arity, %T) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.240: %tuple.type.as.Count.impl.N.type.13e = struct_value () [symbolic]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %pack_type.043: type = pack_type type, %int_3 [concrete]
// CHECK:STDOUT:   %.ad4: %pack_type.043 = pack_value (%i64, bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.459: <witness> = impl_witness imports.%Count.impl_witness_table, @tuple.type.as.Count.impl(%int_3, %.ad4) [concrete]
// CHECK:STDOUT:   %Count.facet: %Count.type = facet_value %tuple.type.2df, (%Count.impl_witness.459) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.4ee: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet) [concrete]
// CHECK:STDOUT:   %.a2c: type = fn_type_with_self_type %Count.WithSelf.N.type.4ee, %Count.facet [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.a49: type = fn_type @tuple.type.as.Count.impl.N, @tuple.type.as.Count.impl(%int_3, %.ad4) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.94b: %tuple.type.as.Count.impl.N.type.a49 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn: <specific function> = specific_function %tuple.type.as.Count.impl.N.94b, @tuple.type.as.Count.impl.N(%int_3, %.ad4) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Count: type = import_ref Main//lib, Count, loaded [concrete = constants.%Count.type]
// CHECK:STDOUT:   %Main.import_ref.35d: %Count.assoc_type = import_ref Main//lib, loc4_20, loaded [concrete = constants.%assoc0]
// CHECK:STDOUT:   %Main.import_ref.040: @Count.WithSelf.%Count.WithSelf.N.type (%Count.WithSelf.N.type.2b0) = import_ref Main//lib, loc4_20, loaded [symbolic = @Count.WithSelf.%Count.WithSelf.N (constants.%Count.WithSelf.N.935)]
// CHECK:STDOUT:   %Main.import_ref.ed1: @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.N.type (%tuple.type.as.Count.impl.N.type.13e) = import_ref Main//lib, loc8_28, loaded [symbolic = @tuple.type.as.Count.impl.%tuple.type.as.Count.impl.N (constants.%tuple.type.as.Count.impl.N.240)]
// CHECK:STDOUT:   %Count.impl_witness_table = impl_witness_table (%Main.import_ref.ed1), @tuple.type.as.Count.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%t.param: %tuple.type.2df) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %t.ref: %tuple.type.2df = name_ref t, %t
// CHECK:STDOUT:   %Count.ref: type = name_ref Count, imports.%Main.Count [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref: %Count.assoc_type = name_ref N, imports.%Main.import_ref.35d [concrete = constants.%assoc0]
// CHECK:STDOUT:   %impl.elem0: %.a2c = impl_witness_access constants.%Count.impl_witness.459, element0 [concrete = constants.%tuple.type.as.Count.impl.N.94b]
// CHECK:STDOUT:   %bound_method.loc7_11: <bound method> = bound_method %t.ref, %impl.elem0
// CHECK:STDOUT:   %int_3.loc7_22.1: Core.IntLiteral = int_value 3 [concrete = constants.%int_3]
// CHECK:STDOUT:   %.loc7_22.1: %pack_type.043 = pack_value (constants.%i64, bool, constants.%i64) [concrete = constants.%.ad4]
// CHECK:STDOUT:   %int_3.loc7_22.2: Core.IntLiteral = int_value 3 [concrete = constants.%int_3]
// CHECK:STDOUT:   %.loc7_22.2: %pack_type.043 = pack_value (constants.%i64, bool, constants.%i64) [concrete = constants.%.ad4]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @tuple.type.as.Count.impl.N(constants.%int_3, constants.%.ad4) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn]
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
// CHECK:STDOUT:   %assoc0.32a: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %tuple.type.0ea: type = tuple_type (%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.2df: type = tuple_type (%i64, bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.88c: <witness> = impl_witness @T.as.Count.impl.%Count.impl_witness_table, @T.as.Count.impl(%i64) [concrete]
// CHECK:STDOUT:   %Count.facet.15c: %Count.type = facet_value %i64, (%Count.impl_witness.88c) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.f2b: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.15c) [concrete]
// CHECK:STDOUT:   %.77c: type = fn_type_with_self_type %Count.WithSelf.N.type.f2b, %Count.facet.15c [concrete]
// CHECK:STDOUT:   %T.as.Count.impl.N.type.63b: type = fn_type @T.as.Count.impl.N, @T.as.Count.impl(%i64) [concrete]
// CHECK:STDOUT:   %T.as.Count.impl.N.20d: %T.as.Count.impl.N.type.63b = struct_value () [concrete]
// CHECK:STDOUT:   %T.as.Count.impl.N.specific_fn: <specific function> = specific_function %T.as.Count.impl.N.20d, @T.as.Count.impl.N(%i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.1fd: <witness> = impl_witness @tuple.type.as.Count.impl.28b.%Count.impl_witness_table, @tuple.type.as.Count.impl.28b(%i64, bool) [concrete]
// CHECK:STDOUT:   %Count.facet.20c: %Count.type = facet_value %tuple.type.0ea, (%Count.impl_witness.1fd) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.31d: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.20c) [concrete]
// CHECK:STDOUT:   %.591: type = fn_type_with_self_type %Count.WithSelf.N.type.31d, %Count.facet.20c [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.0b7: type = fn_type @tuple.type.as.Count.impl.N.loc18, @tuple.type.as.Count.impl.28b(%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.48c: %tuple.type.as.Count.impl.N.type.0b7 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.c08: <specific function> = specific_function %tuple.type.as.Count.impl.N.48c, @tuple.type.as.Count.impl.N.loc18(%i64, bool) [concrete]
// CHECK:STDOUT:   %pack_type.043: type = pack_type type, %int_3.1ba [concrete]
// CHECK:STDOUT:   %.ad4: %pack_type.043 = pack_value (%i64, bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.371: <witness> = impl_witness @tuple.type.as.Count.impl.653.%Count.impl_witness_table, @tuple.type.as.Count.impl.653(%int_3.1ba, %.ad4) [concrete]
// CHECK:STDOUT:   %Count.facet.420: %Count.type = facet_value %tuple.type.2df, (%Count.impl_witness.371) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.4c5: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.420) [concrete]
// CHECK:STDOUT:   %.97e: type = fn_type_with_self_type %Count.WithSelf.N.type.4c5, %Count.facet.420 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.020: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.653(%int_3.1ba, %.ad4) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.bf3: %tuple.type.as.Count.impl.N.type.020 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.58e: <specific function> = specific_function %tuple.type.as.Count.impl.N.bf3, @tuple.type.as.Count.impl.N.loc14(%int_3.1ba, %.ad4) [concrete]
// CHECK:STDOUT:   %pack_type.28d: type = pack_type type, %int_0 [concrete]
// CHECK:STDOUT:   %.d3f: %pack_type.28d = pack_value () [concrete]
// CHECK:STDOUT:   %Count.impl_witness.24e: <witness> = impl_witness @tuple.type.as.Count.impl.653.%Count.impl_witness_table, @tuple.type.as.Count.impl.653(%int_0, %.d3f) [concrete]
// CHECK:STDOUT:   %Count.facet.364: %Count.type = facet_value %empty_tuple.type, (%Count.impl_witness.24e) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.dbb: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.364) [concrete]
// CHECK:STDOUT:   %.3b6: type = fn_type_with_self_type %Count.WithSelf.N.type.dbb, %Count.facet.364 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.d62: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.653(%int_0, %.d3f) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.020: %tuple.type.as.Count.impl.N.type.d62 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.6ea: <specific function> = specific_function %tuple.type.as.Count.impl.N.020, @tuple.type.as.Count.impl.N.loc14(%int_0, %.d3f) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%x.param: %i64, %p.param: %tuple.type.0ea, %t.param: %tuple.type.2df, %e.param: %empty_tuple.type) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Add.ref.loc23_10: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %Add.ref.loc23_14: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %Add.ref.loc23_18: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %x.ref: %i64 = name_ref x, %x
// CHECK:STDOUT:   %Count.ref.loc23_25: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc23_30: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.32a]
// CHECK:STDOUT:   %impl.elem0.loc23_23: %.77c = impl_witness_access constants.%Count.impl_witness.88c, element0 [concrete = constants.%T.as.Count.impl.N.20d]
// CHECK:STDOUT:   %bound_method.loc23_23: <bound method> = bound_method %x.ref, %impl.elem0.loc23_23
// CHECK:STDOUT:   %specific_fn.loc23_23: <specific function> = specific_function %impl.elem0.loc23_23, @T.as.Count.impl.N(constants.%i64) [concrete = constants.%T.as.Count.impl.N.specific_fn]
// CHECK:STDOUT:   %bound_method.loc23_34: <bound method> = bound_method %x.ref, %specific_fn.loc23_23
// CHECK:STDOUT:   %T.as.Count.impl.N.call: init %i64 = call %bound_method.loc23_34(%x.ref)
// CHECK:STDOUT:   %p.ref: %tuple.type.0ea = name_ref p, %p
// CHECK:STDOUT:   %Count.ref.loc23_40: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc23_45: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.32a]
// CHECK:STDOUT:   %impl.elem0.loc23_38: %.591 = impl_witness_access constants.%Count.impl_witness.1fd, element0 [concrete = constants.%tuple.type.as.Count.impl.N.48c]
// CHECK:STDOUT:   %bound_method.loc23_38: <bound method> = bound_method %p.ref, %impl.elem0.loc23_38
// CHECK:STDOUT:   %specific_fn.loc23_38: <specific function> = specific_function %impl.elem0.loc23_38, @tuple.type.as.Count.impl.N.loc18(constants.%i64, bool) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.c08]
// CHECK:STDOUT:   %bound_method.loc23_49: <bound method> = bound_method %p.ref, %specific_fn.loc23_38
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc23_49: init %i64 = call %bound_method.loc23_49(%p.ref)
// CHECK:STDOUT:   %.loc23_34.1: %i64 = value_of_initializer %T.as.Count.impl.N.call
// CHECK:STDOUT:   %.loc23_34.2: %i64 = converted %T.as.Count.impl.N.call, %.loc23_34.1
// CHECK:STDOUT:   %.loc23_49.1: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc23_49
// CHECK:STDOUT:   %.loc23_49.2: %i64 = converted %tuple.type.as.Count.impl.N.call.loc23_49, %.loc23_49.1
// CHECK:STDOUT:   %Add.call.loc23_50: init %i64 = call %Add.ref.loc23_18(%.loc23_34.2, %.loc23_49.2)
// CHECK:STDOUT:   %t.ref: %tuple.type.2df = name_ref t, %t
// CHECK:STDOUT:   %Count.ref.loc23_56: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc23_61: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.32a]
// CHECK:STDOUT:   %impl.elem0.loc23_54: %.97e = impl_witness_access constants.%Count.impl_witness.371, element0 [concrete = constants.%tuple.type.as.Count.impl.N.bf3]
// CHECK:STDOUT:   %bound_method.loc23_54: <bound method> = bound_method %t.ref, %impl.elem0.loc23_54
// CHECK:STDOUT:   %int_3.loc23_65.1: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %.loc23_65.1: %pack_type.043 = pack_value (constants.%i64, bool, constants.%i64) [concrete = constants.%.ad4]
// CHECK:STDOUT:   %int_3.loc23_65.2: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %.loc23_65.2: %pack_type.043 = pack_value (constants.%i64, bool, constants.%i64) [concrete = constants.%.ad4]
// CHECK:STDOUT:   %specific_fn.loc23_54: <specific function> = specific_function %impl.elem0.loc23_54, @tuple.type.as.Count.impl.N.loc14(constants.%int_3.1ba, constants.%.ad4) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.58e]
// CHECK:STDOUT:   %bound_method.loc23_65: <bound method> = bound_method %t.ref, %specific_fn.loc23_54
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc23_65: init %i64 = call %bound_method.loc23_65(%t.ref)
// CHECK:STDOUT:   %.loc23_50.1: %i64 = value_of_initializer %Add.call.loc23_50
// CHECK:STDOUT:   %.loc23_50.2: %i64 = converted %Add.call.loc23_50, %.loc23_50.1
// CHECK:STDOUT:   %.loc23_65.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc23_65
// CHECK:STDOUT:   %.loc23_65.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc23_65, %.loc23_65.3
// CHECK:STDOUT:   %Add.call.loc23_66: init %i64 = call %Add.ref.loc23_14(%.loc23_50.2, %.loc23_65.4)
// CHECK:STDOUT:   %e.ref: %empty_tuple.type = name_ref e, %e
// CHECK:STDOUT:   %Count.ref.loc24: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc24: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.32a]
// CHECK:STDOUT:   %impl.elem0.loc24: %.3b6 = impl_witness_access constants.%Count.impl_witness.24e, element0 [concrete = constants.%tuple.type.as.Count.impl.N.020]
// CHECK:STDOUT:   %bound_method.loc24_15: <bound method> = bound_method %e.ref, %impl.elem0.loc24
// CHECK:STDOUT:   %int_0.loc24_26.1: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc24_26.1: %pack_type.28d = pack_value () [concrete = constants.%.d3f]
// CHECK:STDOUT:   %int_0.loc24_26.2: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc24_26.2: %pack_type.28d = pack_value () [concrete = constants.%.d3f]
// CHECK:STDOUT:   %specific_fn.loc24: <specific function> = specific_function %impl.elem0.loc24, @tuple.type.as.Count.impl.N.loc14(constants.%int_0, constants.%.d3f) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.6ea]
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
// CHECK:STDOUT:   %assoc0.32a: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %tuple.type.0ea: type = tuple_type (%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.2df: type = tuple_type (%i64, bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.88c: <witness> = impl_witness @T.as.Count.impl.%Count.impl_witness_table, @T.as.Count.impl(%i64) [concrete]
// CHECK:STDOUT:   %Count.facet.15c: %Count.type = facet_value %i64, (%Count.impl_witness.88c) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.f2b: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.15c) [concrete]
// CHECK:STDOUT:   %.77c: type = fn_type_with_self_type %Count.WithSelf.N.type.f2b, %Count.facet.15c [concrete]
// CHECK:STDOUT:   %T.as.Count.impl.N.type.63b: type = fn_type @T.as.Count.impl.N, @T.as.Count.impl(%i64) [concrete]
// CHECK:STDOUT:   %T.as.Count.impl.N.20d: %T.as.Count.impl.N.type.63b = struct_value () [concrete]
// CHECK:STDOUT:   %T.as.Count.impl.N.specific_fn: <specific function> = specific_function %T.as.Count.impl.N.20d, @T.as.Count.impl.N(%i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.1fd: <witness> = impl_witness @tuple.type.as.Count.impl.28b.%Count.impl_witness_table, @tuple.type.as.Count.impl.28b(%i64, bool) [concrete]
// CHECK:STDOUT:   %Count.facet.20c: %Count.type = facet_value %tuple.type.0ea, (%Count.impl_witness.1fd) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.31d: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.20c) [concrete]
// CHECK:STDOUT:   %.591: type = fn_type_with_self_type %Count.WithSelf.N.type.31d, %Count.facet.20c [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.0b7: type = fn_type @tuple.type.as.Count.impl.N.loc10, @tuple.type.as.Count.impl.28b(%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.48c: %tuple.type.as.Count.impl.N.type.0b7 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.c08: <specific function> = specific_function %tuple.type.as.Count.impl.N.48c, @tuple.type.as.Count.impl.N.loc10(%i64, bool) [concrete]
// CHECK:STDOUT:   %pack_type.043: type = pack_type type, %int_3.1ba [concrete]
// CHECK:STDOUT:   %.ad4: %pack_type.043 = pack_value (%i64, bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.371: <witness> = impl_witness @tuple.type.as.Count.impl.653.%Count.impl_witness_table, @tuple.type.as.Count.impl.653(%int_3.1ba, %.ad4) [concrete]
// CHECK:STDOUT:   %Count.facet.420: %Count.type = facet_value %tuple.type.2df, (%Count.impl_witness.371) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.4c5: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.420) [concrete]
// CHECK:STDOUT:   %.97e: type = fn_type_with_self_type %Count.WithSelf.N.type.4c5, %Count.facet.420 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.020: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.653(%int_3.1ba, %.ad4) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.bf3: %tuple.type.as.Count.impl.N.type.020 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.58e: <specific function> = specific_function %tuple.type.as.Count.impl.N.bf3, @tuple.type.as.Count.impl.N.loc14(%int_3.1ba, %.ad4) [concrete]
// CHECK:STDOUT:   %pack_type.28d: type = pack_type type, %int_0 [concrete]
// CHECK:STDOUT:   %.d3f: %pack_type.28d = pack_value () [concrete]
// CHECK:STDOUT:   %Count.impl_witness.24e: <witness> = impl_witness @tuple.type.as.Count.impl.653.%Count.impl_witness_table, @tuple.type.as.Count.impl.653(%int_0, %.d3f) [concrete]
// CHECK:STDOUT:   %Count.facet.364: %Count.type = facet_value %empty_tuple.type, (%Count.impl_witness.24e) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.dbb: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.364) [concrete]
// CHECK:STDOUT:   %.3b6: type = fn_type_with_self_type %Count.WithSelf.N.type.dbb, %Count.facet.364 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.d62: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.653(%int_0, %.d3f) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.020: %tuple.type.as.Count.impl.N.type.d62 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.6ea: <specific function> = specific_function %tuple.type.as.Count.impl.N.020, @tuple.type.as.Count.impl.N.loc14(%int_0, %.d3f) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%x.param: %i64, %p.param: %tuple.type.0ea, %t.param: %tuple.type.2df, %e.param: %empty_tuple.type) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Add.ref.loc23_10: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %Add.ref.loc23_14: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %Add.ref.loc23_18: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %x.ref: %i64 = name_ref x, %x
// CHECK:STDOUT:   %Count.ref.loc23_25: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc23_30: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.32a]
// CHECK:STDOUT:   %impl.elem0.loc23_23: %.77c = impl_witness_access constants.%Count.impl_witness.88c, element0 [concrete = constants.%T.as.Count.impl.N.20d]
// CHECK:STDOUT:   %bound_method.loc23_23: <bound method> = bound_method %x.ref, %impl.elem0.loc23_23
// CHECK:STDOUT:   %specific_fn.loc23_23: <specific function> = specific_function %impl.elem0.loc23_23, @T.as.Count.impl.N(constants.%i64) [concrete = constants.%T.as.Count.impl.N.specific_fn]
// CHECK:STDOUT:   %bound_method.loc23_34: <bound method> = bound_method %x.ref, %specific_fn.loc23_23
// CHECK:STDOUT:   %T.as.Count.impl.N.call: init %i64 = call %bound_method.loc23_34(%x.ref)
// CHECK:STDOUT:   %p.ref: %tuple.type.0ea = name_ref p, %p
// CHECK:STDOUT:   %Count.ref.loc23_40: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc23_45: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.32a]
// CHECK:STDOUT:   %impl.elem0.loc23_38: %.591 = impl_witness_access constants.%Count.impl_witness.1fd, element0 [concrete = constants.%tuple.type.as.Count.impl.N.48c]
// CHECK:STDOUT:   %bound_method.loc23_38: <bound method> = bound_method %p.ref, %impl.elem0.loc23_38
// CHECK:STDOUT:   %specific_fn.loc23_38: <specific function> = specific_function %impl.elem0.loc23_38, @tuple.type.as.Count.impl.N.loc10(constants.%i64, bool) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.c08]
// CHECK:STDOUT:   %bound_method.loc23_49: <bound method> = bound_method %p.ref, %specific_fn.loc23_38
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc23_49: init %i64 = call %bound_method.loc23_49(%p.ref)
// CHECK:STDOUT:   %.loc23_34.1: %i64 = value_of_initializer %T.as.Count.impl.N.call
// CHECK:STDOUT:   %.loc23_34.2: %i64 = converted %T.as.Count.impl.N.call, %.loc23_34.1
// CHECK:STDOUT:   %.loc23_49.1: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc23_49
// CHECK:STDOUT:   %.loc23_49.2: %i64 = converted %tuple.type.as.Count.impl.N.call.loc23_49, %.loc23_49.1
// CHECK:STDOUT:   %Add.call.loc23_50: init %i64 = call %Add.ref.loc23_18(%.loc23_34.2, %.loc23_49.2)
// CHECK:STDOUT:   %t.ref: %tuple.type.2df = name_ref t, %t
// CHECK:STDOUT:   %Count.ref.loc23_56: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc23_61: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.32a]
// CHECK:STDOUT:   %impl.elem0.loc23_54: %.97e = impl_witness_access constants.%Count.impl_witness.371, element0 [concrete = constants.%tuple.type.as.Count.impl.N.bf3]
// CHECK:STDOUT:   %bound_method.loc23_54: <bound method> = bound_method %t.ref, %impl.elem0.loc23_54
// CHECK:STDOUT:   %int_3.loc23_65.1: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %.loc23_65.1: %pack_type.043 = pack_value (constants.%i64, bool, constants.%i64) [concrete = constants.%.ad4]
// CHECK:STDOUT:   %int_3.loc23_65.2: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %.loc23_65.2: %pack_type.043 = pack_value (constants.%i64, bool, constants.%i64) [concrete = constants.%.ad4]
// CHECK:STDOUT:   %specific_fn.loc23_54: <specific function> = specific_function %impl.elem0.loc23_54, @tuple.type.as.Count.impl.N.loc14(constants.%int_3.1ba, constants.%.ad4) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.58e]
// CHECK:STDOUT:   %bound_method.loc23_65: <bound method> = bound_method %t.ref, %specific_fn.loc23_54
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc23_65: init %i64 = call %bound_method.loc23_65(%t.ref)
// CHECK:STDOUT:   %.loc23_50.1: %i64 = value_of_initializer %Add.call.loc23_50
// CHECK:STDOUT:   %.loc23_50.2: %i64 = converted %Add.call.loc23_50, %.loc23_50.1
// CHECK:STDOUT:   %.loc23_65.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc23_65
// CHECK:STDOUT:   %.loc23_65.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc23_65, %.loc23_65.3
// CHECK:STDOUT:   %Add.call.loc23_66: init %i64 = call %Add.ref.loc23_14(%.loc23_50.2, %.loc23_65.4)
// CHECK:STDOUT:   %e.ref: %empty_tuple.type = name_ref e, %e
// CHECK:STDOUT:   %Count.ref.loc24: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc24: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.32a]
// CHECK:STDOUT:   %impl.elem0.loc24: %.3b6 = impl_witness_access constants.%Count.impl_witness.24e, element0 [concrete = constants.%tuple.type.as.Count.impl.N.020]
// CHECK:STDOUT:   %bound_method.loc24_15: <bound method> = bound_method %e.ref, %impl.elem0.loc24
// CHECK:STDOUT:   %int_0.loc24_26.1: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc24_26.1: %pack_type.28d = pack_value () [concrete = constants.%.d3f]
// CHECK:STDOUT:   %int_0.loc24_26.2: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc24_26.2: %pack_type.28d = pack_value () [concrete = constants.%.d3f]
// CHECK:STDOUT:   %specific_fn.loc24: <specific function> = specific_function %impl.elem0.loc24, @tuple.type.as.Count.impl.N.loc14(constants.%int_0, constants.%.d3f) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.6ea]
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
// CHECK:STDOUT:   %assoc0.32a: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %tuple.type.0ea: type = tuple_type (%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.adc: type = tuple_type (bool, %i64) [concrete]
// CHECK:STDOUT:   %tuple.type.bc0: type = tuple_type (bool) [concrete]
// CHECK:STDOUT:   %pack_type.5da: type = pack_type type, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %.45e: %pack_type.5da = pack_value (%i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.e3d: <witness> = impl_witness @tuple.type.as.Count.impl.d86.%Count.impl_witness_table, @tuple.type.as.Count.impl.d86(%int_1.5b8, %.45e) [concrete]
// CHECK:STDOUT:   %Count.facet.1a8: %Count.type = facet_value %tuple.type.0ea, (%Count.impl_witness.e3d) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.6c1: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.1a8) [concrete]
// CHECK:STDOUT:   %.d5e: type = fn_type_with_self_type %Count.WithSelf.N.type.6c1, %Count.facet.1a8 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.749: type = fn_type @tuple.type.as.Count.impl.N.loc10, @tuple.type.as.Count.impl.d86(%int_1.5b8, %.45e) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.d85: %tuple.type.as.Count.impl.N.type.749 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.4df: <specific function> = specific_function %tuple.type.as.Count.impl.N.d85, @tuple.type.as.Count.impl.N.loc10(%int_1.5b8, %.45e) [concrete]
// CHECK:STDOUT:   %pack_type.8f6: type = pack_type type, %int_2.ecc [concrete]
// CHECK:STDOUT:   %.a2f: %pack_type.8f6 = pack_value (bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.d4f: <witness> = impl_witness @tuple.type.as.Count.impl.653.%Count.impl_witness_table, @tuple.type.as.Count.impl.653(%int_2.ecc, %.a2f) [concrete]
// CHECK:STDOUT:   %Count.facet.028: %Count.type = facet_value %tuple.type.adc, (%Count.impl_witness.d4f) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.10b: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.028) [concrete]
// CHECK:STDOUT:   %.1f3: type = fn_type_with_self_type %Count.WithSelf.N.type.10b, %Count.facet.028 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.20f: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.653(%int_2.ecc, %.a2f) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.2ae: %tuple.type.as.Count.impl.N.type.20f = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.ed8: <specific function> = specific_function %tuple.type.as.Count.impl.N.2ae, @tuple.type.as.Count.impl.N.loc14(%int_2.ecc, %.a2f) [concrete]
// CHECK:STDOUT:   %pack_type.28d: type = pack_type type, %int_0 [concrete]
// CHECK:STDOUT:   %.d3f: %pack_type.28d = pack_value () [concrete]
// CHECK:STDOUT:   %Count.impl_witness.736: <witness> = impl_witness @tuple.type.as.Count.impl.d86.%Count.impl_witness_table, @tuple.type.as.Count.impl.d86(%int_0, %.d3f) [concrete]
// CHECK:STDOUT:   %Count.facet.545: %Count.type = facet_value %tuple.type.bc0, (%Count.impl_witness.736) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.5b7: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.545) [concrete]
// CHECK:STDOUT:   %.aed: type = fn_type_with_self_type %Count.WithSelf.N.type.5b7, %Count.facet.545 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.d99: type = fn_type @tuple.type.as.Count.impl.N.loc10, @tuple.type.as.Count.impl.d86(%int_0, %.d3f) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.e3f: %tuple.type.as.Count.impl.N.type.d99 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.28f: <specific function> = specific_function %tuple.type.as.Count.impl.N.e3f, @tuple.type.as.Count.impl.N.loc10(%int_0, %.d3f) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%a.param: %tuple.type.0ea, %b.param: %tuple.type.adc, %c.param: %tuple.type.bc0) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Add.ref.loc19_10: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %Add.ref.loc19_14: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %a.ref: %tuple.type.0ea = name_ref a, %a
// CHECK:STDOUT:   %Count.ref.loc19_21: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc19_26: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.32a]
// CHECK:STDOUT:   %impl.elem0.loc19_19: %.d5e = impl_witness_access constants.%Count.impl_witness.e3d, element0 [concrete = constants.%tuple.type.as.Count.impl.N.d85]
// CHECK:STDOUT:   %bound_method.loc19_19: <bound method> = bound_method %a.ref, %impl.elem0.loc19_19
// CHECK:STDOUT:   %int_1.loc19_30.1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc19_30.1: %pack_type.5da = pack_value (constants.%i64) [concrete = constants.%.45e]
// CHECK:STDOUT:   %int_1.loc19_30.2: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc19_30.2: %pack_type.5da = pack_value (constants.%i64) [concrete = constants.%.45e]
// CHECK:STDOUT:   %specific_fn.loc19_19: <specific function> = specific_function %impl.elem0.loc19_19, @tuple.type.as.Count.impl.N.loc10(constants.%int_1.5b8, constants.%.45e) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.4df]
// CHECK:STDOUT:   %bound_method.loc19_30: <bound method> = bound_method %a.ref, %specific_fn.loc19_19
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc19_30: init %i64 = call %bound_method.loc19_30(%a.ref)
// CHECK:STDOUT:   %b.ref: %tuple.type.adc = name_ref b, %b
// CHECK:STDOUT:   %Count.ref.loc19_36: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc19_41: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.32a]
// CHECK:STDOUT:   %impl.elem0.loc19_34: %.1f3 = impl_witness_access constants.%Count.impl_witness.d4f, element0 [concrete = constants.%tuple.type.as.Count.impl.N.2ae]
// CHECK:STDOUT:   %bound_method.loc19_34: <bound method> = bound_method %b.ref, %impl.elem0.loc19_34
// CHECK:STDOUT:   %int_2.loc19_45.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc19_45.1: %pack_type.8f6 = pack_value (bool, constants.%i64) [concrete = constants.%.a2f]
// CHECK:STDOUT:   %int_2.loc19_45.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc19_45.2: %pack_type.8f6 = pack_value (bool, constants.%i64) [concrete = constants.%.a2f]
// CHECK:STDOUT:   %specific_fn.loc19_34: <specific function> = specific_function %impl.elem0.loc19_34, @tuple.type.as.Count.impl.N.loc14(constants.%int_2.ecc, constants.%.a2f) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.ed8]
// CHECK:STDOUT:   %bound_method.loc19_45: <bound method> = bound_method %b.ref, %specific_fn.loc19_34
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc19_45: init %i64 = call %bound_method.loc19_45(%b.ref)
// CHECK:STDOUT:   %.loc19_30.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc19_30
// CHECK:STDOUT:   %.loc19_30.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc19_30, %.loc19_30.3
// CHECK:STDOUT:   %.loc19_45.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc19_45
// CHECK:STDOUT:   %.loc19_45.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc19_45, %.loc19_45.3
// CHECK:STDOUT:   %Add.call.loc19_46: init %i64 = call %Add.ref.loc19_14(%.loc19_30.4, %.loc19_45.4)
// CHECK:STDOUT:   %c.ref: %tuple.type.bc0 = name_ref c, %c
// CHECK:STDOUT:   %Count.ref.loc19_52: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc19_57: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.32a]
// CHECK:STDOUT:   %impl.elem0.loc19_50: %.aed = impl_witness_access constants.%Count.impl_witness.736, element0 [concrete = constants.%tuple.type.as.Count.impl.N.e3f]
// CHECK:STDOUT:   %bound_method.loc19_50: <bound method> = bound_method %c.ref, %impl.elem0.loc19_50
// CHECK:STDOUT:   %int_0.loc19_61.1: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc19_61.1: %pack_type.28d = pack_value () [concrete = constants.%.d3f]
// CHECK:STDOUT:   %int_0.loc19_61.2: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc19_61.2: %pack_type.28d = pack_value () [concrete = constants.%.d3f]
// CHECK:STDOUT:   %specific_fn.loc19_50: <specific function> = specific_function %impl.elem0.loc19_50, @tuple.type.as.Count.impl.N.loc10(constants.%int_0, constants.%.d3f) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.28f]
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
// CHECK:STDOUT:   %assoc0.32a: %Count.assoc_type = assoc_entity element0, @Count.WithSelf.%Count.WithSelf.N.decl [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %tuple.type.0ea: type = tuple_type (%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.adc: type = tuple_type (bool, %i64) [concrete]
// CHECK:STDOUT:   %tuple.type.bc0: type = tuple_type (bool) [concrete]
// CHECK:STDOUT:   %pack_type.5da: type = pack_type type, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %.45e: %pack_type.5da = pack_value (%i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.e3d: <witness> = impl_witness @tuple.type.as.Count.impl.d86.%Count.impl_witness_table, @tuple.type.as.Count.impl.d86(%int_1.5b8, %.45e) [concrete]
// CHECK:STDOUT:   %Count.facet.1a8: %Count.type = facet_value %tuple.type.0ea, (%Count.impl_witness.e3d) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.6c1: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.1a8) [concrete]
// CHECK:STDOUT:   %.d5e: type = fn_type_with_self_type %Count.WithSelf.N.type.6c1, %Count.facet.1a8 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.749: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.d86(%int_1.5b8, %.45e) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.d85: %tuple.type.as.Count.impl.N.type.749 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.4df: <specific function> = specific_function %tuple.type.as.Count.impl.N.d85, @tuple.type.as.Count.impl.N.loc14(%int_1.5b8, %.45e) [concrete]
// CHECK:STDOUT:   %pack_type.8f6: type = pack_type type, %int_2.ecc [concrete]
// CHECK:STDOUT:   %.a2f: %pack_type.8f6 = pack_value (bool, %i64) [concrete]
// CHECK:STDOUT:   %Count.impl_witness.d4f: <witness> = impl_witness @tuple.type.as.Count.impl.653.%Count.impl_witness_table, @tuple.type.as.Count.impl.653(%int_2.ecc, %.a2f) [concrete]
// CHECK:STDOUT:   %Count.facet.028: %Count.type = facet_value %tuple.type.adc, (%Count.impl_witness.d4f) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.10b: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.028) [concrete]
// CHECK:STDOUT:   %.1f3: type = fn_type_with_self_type %Count.WithSelf.N.type.10b, %Count.facet.028 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.20f: type = fn_type @tuple.type.as.Count.impl.N.loc10, @tuple.type.as.Count.impl.653(%int_2.ecc, %.a2f) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.2ae: %tuple.type.as.Count.impl.N.type.20f = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.ed8: <specific function> = specific_function %tuple.type.as.Count.impl.N.2ae, @tuple.type.as.Count.impl.N.loc10(%int_2.ecc, %.a2f) [concrete]
// CHECK:STDOUT:   %pack_type.28d: type = pack_type type, %int_0 [concrete]
// CHECK:STDOUT:   %.d3f: %pack_type.28d = pack_value () [concrete]
// CHECK:STDOUT:   %Count.impl_witness.736: <witness> = impl_witness @tuple.type.as.Count.impl.d86.%Count.impl_witness_table, @tuple.type.as.Count.impl.d86(%int_0, %.d3f) [concrete]
// CHECK:STDOUT:   %Count.facet.545: %Count.type = facet_value %tuple.type.bc0, (%Count.impl_witness.736) [concrete]
// CHECK:STDOUT:   %Count.WithSelf.N.type.5b7: type = fn_type @Count.WithSelf.N, @Count.WithSelf(%Count.facet.545) [concrete]
// CHECK:STDOUT:   %.aed: type = fn_type_with_self_type %Count.WithSelf.N.type.5b7, %Count.facet.545 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.type.d99: type = fn_type @tuple.type.as.Count.impl.N.loc14, @tuple.type.as.Count.impl.d86(%int_0, %.d3f) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.e3f: %tuple.type.as.Count.impl.N.type.d99 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.specific_fn.28f: <specific function> = specific_function %tuple.type.as.Count.impl.N.e3f, @tuple.type.as.Count.impl.N.loc14(%int_0, %.d3f) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%a.param: %tuple.type.0ea, %b.param: %tuple.type.adc, %c.param: %tuple.type.bc0) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Add.ref.loc19_10: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %Add.ref.loc19_14: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:   %a.ref: %tuple.type.0ea = name_ref a, %a
// CHECK:STDOUT:   %Count.ref.loc19_21: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc19_26: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.32a]
// CHECK:STDOUT:   %impl.elem0.loc19_19: %.d5e = impl_witness_access constants.%Count.impl_witness.e3d, element0 [concrete = constants.%tuple.type.as.Count.impl.N.d85]
// CHECK:STDOUT:   %bound_method.loc19_19: <bound method> = bound_method %a.ref, %impl.elem0.loc19_19
// CHECK:STDOUT:   %int_1.loc19_30.1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc19_30.1: %pack_type.5da = pack_value (constants.%i64) [concrete = constants.%.45e]
// CHECK:STDOUT:   %int_1.loc19_30.2: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc19_30.2: %pack_type.5da = pack_value (constants.%i64) [concrete = constants.%.45e]
// CHECK:STDOUT:   %specific_fn.loc19_19: <specific function> = specific_function %impl.elem0.loc19_19, @tuple.type.as.Count.impl.N.loc14(constants.%int_1.5b8, constants.%.45e) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.4df]
// CHECK:STDOUT:   %bound_method.loc19_30: <bound method> = bound_method %a.ref, %specific_fn.loc19_19
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc19_30: init %i64 = call %bound_method.loc19_30(%a.ref)
// CHECK:STDOUT:   %b.ref: %tuple.type.adc = name_ref b, %b
// CHECK:STDOUT:   %Count.ref.loc19_36: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc19_41: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.32a]
// CHECK:STDOUT:   %impl.elem0.loc19_34: %.1f3 = impl_witness_access constants.%Count.impl_witness.d4f, element0 [concrete = constants.%tuple.type.as.Count.impl.N.2ae]
// CHECK:STDOUT:   %bound_method.loc19_34: <bound method> = bound_method %b.ref, %impl.elem0.loc19_34
// CHECK:STDOUT:   %int_2.loc19_45.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc19_45.1: %pack_type.8f6 = pack_value (bool, constants.%i64) [concrete = constants.%.a2f]
// CHECK:STDOUT:   %int_2.loc19_45.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc19_45.2: %pack_type.8f6 = pack_value (bool, constants.%i64) [concrete = constants.%.a2f]
// CHECK:STDOUT:   %specific_fn.loc19_34: <specific function> = specific_function %impl.elem0.loc19_34, @tuple.type.as.Count.impl.N.loc10(constants.%int_2.ecc, constants.%.a2f) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.ed8]
// CHECK:STDOUT:   %bound_method.loc19_45: <bound method> = bound_method %b.ref, %specific_fn.loc19_34
// CHECK:STDOUT:   %tuple.type.as.Count.impl.N.call.loc19_45: init %i64 = call %bound_method.loc19_45(%b.ref)
// CHECK:STDOUT:   %.loc19_30.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc19_30
// CHECK:STDOUT:   %.loc19_30.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc19_30, %.loc19_30.3
// CHECK:STDOUT:   %.loc19_45.3: %i64 = value_of_initializer %tuple.type.as.Count.impl.N.call.loc19_45
// CHECK:STDOUT:   %.loc19_45.4: %i64 = converted %tuple.type.as.Count.impl.N.call.loc19_45, %.loc19_45.3
// CHECK:STDOUT:   %Add.call.loc19_46: init %i64 = call %Add.ref.loc19_14(%.loc19_30.4, %.loc19_45.4)
// CHECK:STDOUT:   %c.ref: %tuple.type.bc0 = name_ref c, %c
// CHECK:STDOUT:   %Count.ref.loc19_52: type = name_ref Count, file.%Count.decl [concrete = constants.%Count.type]
// CHECK:STDOUT:   %N.ref.loc19_57: %Count.assoc_type = name_ref N, @Count.WithSelf.%assoc0 [concrete = constants.%assoc0.32a]
// CHECK:STDOUT:   %impl.elem0.loc19_50: %.aed = impl_witness_access constants.%Count.impl_witness.736, element0 [concrete = constants.%tuple.type.as.Count.impl.N.e3f]
// CHECK:STDOUT:   %bound_method.loc19_50: <bound method> = bound_method %c.ref, %impl.elem0.loc19_50
// CHECK:STDOUT:   %int_0.loc19_61.1: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc19_61.1: %pack_type.28d = pack_value () [concrete = constants.%.d3f]
// CHECK:STDOUT:   %int_0.loc19_61.2: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc19_61.2: %pack_type.28d = pack_value () [concrete = constants.%.d3f]
// CHECK:STDOUT:   %specific_fn.loc19_50: <specific function> = specific_function %impl.elem0.loc19_50, @tuple.type.as.Count.impl.N.loc14(constants.%int_0, constants.%.d3f) [concrete = constants.%tuple.type.as.Count.impl.N.specific_fn.28f]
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
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %HasN.assoc_type: type = assoc_entity_type @HasN [concrete]
// CHECK:STDOUT:   %assoc0.042: %HasN.assoc_type = assoc_entity element0, @HasN.WithSelf.%N [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.e56: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.b1b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.e56 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.b1b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.4cd: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.7ee: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.4cd, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.8f5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.8f5 = struct_value () [concrete]
// CHECK:STDOUT:   %.baa: Core.Form = init_form %i64 [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %return.param_patt.e00: %pattern_type.c0e = out_param_pattern [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %HasN.impl_witness.1bb: <witness> = impl_witness @i64.as.HasN.impl.%HasN.impl_witness_table [concrete]
// CHECK:STDOUT:   %HasN.facet.26f: %HasN.type = facet_value %i64, (%HasN.impl_witness.1bb) [concrete]
// CHECK:STDOUT:   %HasN.impl_witness.39b: <witness> = impl_witness @bool.as.HasN.impl.%HasN.impl_witness_table [concrete]
// CHECK:STDOUT:   %HasN.facet.949: %HasN.type = facet_value bool, (%HasN.impl_witness.39b) [concrete]
// CHECK:STDOUT:   %Sum.type: type = facet_type <@Sum> [concrete]
// CHECK:STDOUT:   %return.patt.e8c: %pattern_type.c0e = return_slot_pattern %return.param_patt.e00, %i64 [concrete]
// CHECK:STDOUT:   %Add.type: type = fn_type @Add [concrete]
// CHECK:STDOUT:   %Add: %Add.type = struct_value () [concrete]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.e84: type = pack_type %HasN.type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.932: type = pattern_type %pack_type.e84 [symbolic]
// CHECK:STDOUT:   %T.patt.b23: %pattern_type.932 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.cb9: %pack_type.e84 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.853: %pattern_type.932 = pack_expansion_pattern %T.patt.b23, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.fc8: %HasN.type = pack_element %T.cb9, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.2d2: type = tuple_type (%pack_type.e84) [symbolic]
// CHECK:STDOUT:   %tuple.88b: %tuple.type.2d2 = tuple_value (%T.cb9) [symbolic]
// CHECK:STDOUT:   %pack_type.fce: type = pack_type %T.cb9, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.57a: type = tuple_type (%pack_type.fce) [symbolic]
// CHECK:STDOUT:   %.991: <witness> = impl_self_witness %tuple.type.57a, @Sum [symbolic]
// CHECK:STDOUT:   %Sum.impl_witness.011: <witness> = impl_witness @tuple.type.as.Sum.impl.%Sum.impl_witness_table, @tuple.type.as.Sum.impl(%arity, %T.cb9) [symbolic]
// CHECK:STDOUT:   %pattern_type.37d: type = pattern_type %tuple.type.57a [symbolic]
// CHECK:STDOUT:   %self.param_patt.3d0: %pattern_type.37d = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.5a6: %pattern_type.37d = wrapper_binding_pattern self, %self.param_patt.3d0 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.type.474: type = fn_type @tuple.type.as.Sum.impl.Get, @tuple.type.as.Sum.impl(%arity, %T.cb9) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.029: %tuple.type.as.Sum.impl.Get.type.474 = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.0cf: <witness> = require_complete_type %tuple.type.57a [symbolic]
// CHECK:STDOUT:   %s.patt: %pattern_type.c0e = ref_binding_pattern s [concrete]
// CHECK:STDOUT:   %s.var_patt: %pattern_type.c0e = var_pattern %s.patt [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.6b5: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd [concrete]
// CHECK:STDOUT:   %bound_method.d5b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %as_type.8b7: type = facet_access_type %.fc8 [symbolic]
// CHECK:STDOUT:   %HasN.lookup_impl_witness.413: <witness> = lookup_impl_witness %.fc8, @HasN [symbolic]
// CHECK:STDOUT:   %impl.elem0.968: %i64 = impl_witness_access %HasN.lookup_impl_witness.413, element0 [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.ecc: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i64, (%Copy.impl_witness.ecc) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.bb9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.828: type = fn_type_with_self_type %Copy.WithSelf.Op.type.bb9, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.92c: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.f9d: %Int.as.Copy.impl.Op.type.92c = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.f9d, @Int.as.Copy.impl.Op(%int_64) [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc18_5.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.0fb: %SubobjectDestroy.type = facet_value %i64, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.92e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.0fb) [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %i64, (%DestroyImpl.impl_witness.92e, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %tuple.type.2df: type = tuple_type (%i64, bool, %i64) [concrete]
// CHECK:STDOUT:   %pattern_type.df3: type = pattern_type %tuple.type.2df [concrete]
// CHECK:STDOUT:   %pack_type.fa3: type = pack_type %HasN.type, %int_3.1ba [concrete]
// CHECK:STDOUT:   %.c16: %pack_type.fa3 = pack_value (%HasN.facet.26f, %HasN.facet.949, %HasN.facet.26f) [concrete]
// CHECK:STDOUT:   %pattern_type.07b: type = pattern_type %pack_type.fa3 [concrete]
// CHECK:STDOUT:   %T.patt.c66: %pattern_type.07b = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.28d: %pattern_type.07b = pack_expansion_pattern %T.patt.c66, %arity.patt [symbolic]
// CHECK:STDOUT:   %.396: %HasN.type = pack_element %.c16, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.5bc: type = tuple_type (%HasN.type, %HasN.type, %HasN.type) [concrete]
// CHECK:STDOUT:   %tuple.b1b: %tuple.type.5bc = tuple_value (%HasN.facet.26f, %HasN.facet.949, %HasN.facet.26f) [concrete]
// CHECK:STDOUT:   %pack_type.768: type = pack_type %.c16, %int_3.1ba [concrete]
// CHECK:STDOUT:   %.709: <witness> = impl_self_witness %tuple.type.2df, @Sum [symbolic_self]
// CHECK:STDOUT:   %Sum.impl_witness.47b: <witness> = impl_witness @tuple.type.as.Sum.impl.%Sum.impl_witness_table, @tuple.type.as.Sum.impl(%int_3.1ba, %.c16) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.type.967: type = fn_type @tuple.type.as.Sum.impl.Get, @tuple.type.as.Sum.impl(%int_3.1ba, %.c16) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.ea8: %tuple.type.as.Sum.impl.Get.type.967 = struct_value () [concrete]
// CHECK:STDOUT:   %self.param_patt.c66: %pattern_type.df3 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.94a: %pattern_type.df3 = wrapper_binding_pattern self, %self.param_patt.c66 [concrete]
// CHECK:STDOUT:   %complete_type.88d: <witness> = complete_type_witness %tuple.type.2df [concrete]
// CHECK:STDOUT:   %as_type.ff6: type = facet_access_type %.396 [symbolic]
// CHECK:STDOUT:   %HasN.lookup_impl_witness.49f: <witness> = lookup_impl_witness %.396, @HasN [symbolic]
// CHECK:STDOUT:   %impl.elem0.c0d: %i64 = impl_witness_access %HasN.lookup_impl_witness.49f, element0 [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @tuple.type.as.Sum.impl [concrete] {
// CHECK:STDOUT:     %arity.patt.loc16_14.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc16_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc16_24.1: @tuple.type.as.Sum.impl.%pattern_type (%pattern_type.932) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc16_24.2 (constants.%T.patt.b23)]
// CHECK:STDOUT:     %.loc16_14.1: @tuple.type.as.Sum.impl.%pattern_type (%pattern_type.932) = pack_expansion_pattern %T.patt.loc16_24.1, %arity.patt.loc16_14.1 [symbolic = %.loc16_14.2 (constants.%.853)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc16_43.1: @tuple.type.as.Sum.impl.%tuple.type.loc16_43.1 (%tuple.type.2d2) = tuple_literal (constants.%T.cb9) [symbolic = %tuple (constants.%tuple.88b)]
// CHECK:STDOUT:     %.loc16_43.2: type = converted %.loc16_43.1, constants.%tuple.type.57a [symbolic = %tuple.type.loc16_43.2 (constants.%tuple.type.57a)]
// CHECK:STDOUT:     %Sum.ref: type = name_ref Sum, file.%Sum.decl [concrete = constants.%Sum.type]
// CHECK:STDOUT:     %arity.loc16_14.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc16_14.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc16_26: type = splice_block %HasN.ref [concrete = constants.%HasN.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %HasN.ref: type = name_ref HasN, file.%HasN.decl [concrete = constants.%HasN.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc16_24.2: @tuple.type.as.Sum.impl.%pack_type.loc16_24 (%pack_type.e84) = symbolic_binding T, 1 [symbolic = %T.loc16_24.1 (constants.%T.cb9)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc16: <witness> = impl_self_witness @tuple.type.as.Sum.impl.%.loc16_43.2, @Sum [symbolic = @tuple.type.as.Sum.impl.%.loc16_52 (constants.%.991)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic impl @tuple.type.as.Sum.impl(%arity.loc16_14.2: Core.IntLiteral, %T.loc16_24.2: @tuple.type.as.Sum.impl.%pack_type.loc16_24 (%pack_type.e84)) {
// CHECK:STDOUT:   %arity.patt.loc16_14.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc16_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc16_14.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc16_14.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc16_24: type = pack_type constants.%HasN.type, %arity.loc16_14.1 [symbolic = %pack_type.loc16_24 (constants.%pack_type.e84)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %pack_type.loc16_24 [symbolic = %pattern_type (constants.%pattern_type.932)]
// CHECK:STDOUT:   %T.patt.loc16_24.2: @tuple.type.as.Sum.impl.%pattern_type (%pattern_type.932) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc16_24.2 (constants.%T.patt.b23)]
// CHECK:STDOUT:   %T.loc16_24.1: @tuple.type.as.Sum.impl.%pack_type.loc16_24 (%pack_type.e84) = symbolic_binding T, 1 [symbolic = %T.loc16_24.1 (constants.%T.cb9)]
// CHECK:STDOUT:   %.loc16_14.2: @tuple.type.as.Sum.impl.%pattern_type (%pattern_type.932) = pack_expansion_pattern %T.patt.loc16_24.2, %arity.patt.loc16_14.2 [symbolic = %.loc16_14.2 (constants.%.853)]
// CHECK:STDOUT:   %.loc16_37.1: Core.IntLiteral = pack_index [symbolic = %.loc16_37.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc16_37.2: %HasN.type = pack_element %T.loc16_24.1, %.loc16_37.1 [symbolic = %.loc16_37.2 (constants.%.fc8)]
// CHECK:STDOUT:   %tuple.type.loc16_43.1: type = tuple_type (%pack_type.loc16_24) [symbolic = %tuple.type.loc16_43.1 (constants.%tuple.type.2d2)]
// CHECK:STDOUT:   %tuple: @tuple.type.as.Sum.impl.%tuple.type.loc16_43.1 (%tuple.type.2d2) = tuple_value (%T.loc16_24.1) [symbolic = %tuple (constants.%tuple.88b)]
// CHECK:STDOUT:   %pack_type.loc16_43: type = pack_type %T.loc16_24.1, %arity.loc16_14.1 [symbolic = %pack_type.loc16_43 (constants.%pack_type.fce)]
// CHECK:STDOUT:   %tuple.type.loc16_43.2: type = tuple_type (%pack_type.loc16_43) [symbolic = %tuple.type.loc16_43.2 (constants.%tuple.type.57a)]
// CHECK:STDOUT:   %.loc16_52: <witness> = impl_self_witness %tuple.type.loc16_43.2, @Sum [symbolic = %.loc16_52 (constants.%.991)]
// CHECK:STDOUT:   %Sum.impl_witness.loc16_52.2: <witness> = impl_witness %Sum.impl_witness_table, @tuple.type.as.Sum.impl(%arity.loc16_14.1, %T.loc16_24.1) [symbolic = %Sum.impl_witness.loc16_52.2 (constants.%Sum.impl_witness.011)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.type: type = fn_type @tuple.type.as.Sum.impl.Get, @tuple.type.as.Sum.impl(%arity.loc16_14.1, %T.loc16_24.1) [symbolic = %tuple.type.as.Sum.impl.Get.type (constants.%tuple.type.as.Sum.impl.Get.type.474)]
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get: @tuple.type.as.Sum.impl.%tuple.type.as.Sum.impl.Get.type (%tuple.type.as.Sum.impl.Get.type.474) = struct_value () [symbolic = %tuple.type.as.Sum.impl.Get (constants.%tuple.type.as.Sum.impl.Get.029)]
// CHECK:STDOUT:
// CHECK:STDOUT:   impl: %.loc16_43.2 as %Sum.ref {
// CHECK:STDOUT:     %tuple.type.as.Sum.impl.Get.decl: @tuple.type.as.Sum.impl.%tuple.type.as.Sum.impl.Get.type (%tuple.type.as.Sum.impl.Get.type.474) = fn_decl @tuple.type.as.Sum.impl.Get [symbolic = @tuple.type.as.Sum.impl.%tuple.type.as.Sum.impl.Get (constants.%tuple.type.as.Sum.impl.Get.029)] {
// CHECK:STDOUT:       %self.param_patt.loc17_17.1: @tuple.type.as.Sum.impl.Get.%pattern_type (%pattern_type.37d) = value_param_pattern [symbolic = %self.param_patt.loc17_17.2 (constants.%self.param_patt.3d0)]
// CHECK:STDOUT:       %self.patt.loc17_17.1: @tuple.type.as.Sum.impl.Get.%pattern_type (%pattern_type.37d) = wrapper_binding_pattern self, %self.param_patt.loc17_17.1 [symbolic = %self.patt.loc17_17.2 (constants.%self.patt.5a6)]
// CHECK:STDOUT:       %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:       %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64.loc17 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %i64.loc17: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %.loc17_26: Core.Form = init_form %i64.loc17 [concrete = constants.%.baa]
// CHECK:STDOUT:       %self.param: @tuple.type.as.Sum.impl.Get.%tuple.type (%tuple.type.57a) = value_param call_param0
// CHECK:STDOUT:       %.loc17_17.1: type = splice_block %Self.ref [symbolic = %tuple.type (constants.%tuple.type.57a)] {
// CHECK:STDOUT:         %.loc17_17.2: type = specific_constant @tuple.type.as.Sum.impl.%.loc16_43.2, @tuple.type.as.Sum.impl(constants.%arity, constants.%T.cb9) [symbolic = %tuple.type (constants.%tuple.type.57a)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc17_17.2 [symbolic = %tuple.type (constants.%tuple.type.57a)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @tuple.type.as.Sum.impl.Get.%tuple.type (%tuple.type.57a) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:       %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Sum.impl_witness_table = impl_witness_table (%tuple.type.as.Sum.impl.Get.decl), @tuple.type.as.Sum.impl [concrete]
// CHECK:STDOUT:     %Sum.impl_witness.loc16_52.1: <witness> = impl_witness %Sum.impl_witness_table, @tuple.type.as.Sum.impl(constants.%arity, constants.%T.cb9) [symbolic = %Sum.impl_witness.loc16_52.2 (constants.%Sum.impl_witness.011)]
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
// CHECK:STDOUT: generic fn @tuple.type.as.Sum.impl.Get(@tuple.type.as.Sum.impl.%arity.loc16_14.2: Core.IntLiteral, @tuple.type.as.Sum.impl.%T.loc16_24.2: @tuple.type.as.Sum.impl.%pack_type.loc16_24 (%pack_type.e84)) {
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc17_17.1: type = pack_type constants.%HasN.type, %arity [symbolic = %pack_type.loc17_17.1 (constants.%pack_type.e84)]
// CHECK:STDOUT:   %T: @tuple.type.as.Sum.impl.Get.%pack_type.loc17_17.1 (%pack_type.e84) = symbolic_binding T, 1 [symbolic = %T (constants.%T.cb9)]
// CHECK:STDOUT:   %pack_type.loc17_17.2: type = pack_type %T, %arity [symbolic = %pack_type.loc17_17.2 (constants.%pack_type.fce)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%pack_type.loc17_17.2) [symbolic = %tuple.type (constants.%tuple.type.57a)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %tuple.type [symbolic = %pattern_type (constants.%pattern_type.37d)]
// CHECK:STDOUT:   %self.param_patt.loc17_17.2: @tuple.type.as.Sum.impl.Get.%pattern_type (%pattern_type.37d) = value_param_pattern [symbolic = %self.param_patt.loc17_17.2 (constants.%self.param_patt.3d0)]
// CHECK:STDOUT:   %self.patt.loc17_17.2: @tuple.type.as.Sum.impl.Get.%pattern_type (%pattern_type.37d) = wrapper_binding_pattern self, %self.param_patt.loc17_17.2 [symbolic = %self.patt.loc17_17.2 (constants.%self.patt.5a6)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type [symbolic = %require_complete (constants.%require_complete.0cf)]
// CHECK:STDOUT:   %.loc19_21.4: Core.IntLiteral = pack_index [symbolic = %.loc19_21.4 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc19_21.5: %HasN.type = pack_element %T, %.loc19_21.4 [symbolic = %.loc19_21.5 (constants.%.fc8)]
// CHECK:STDOUT:   %as_type.loc19_28.2: type = facet_access_type %.loc19_21.5 [symbolic = %as_type.loc19_28.2 (constants.%as_type.8b7)]
// CHECK:STDOUT:   %HasN.lookup_impl_witness: <witness> = lookup_impl_witness %.loc19_21.5, @HasN [symbolic = %HasN.lookup_impl_witness (constants.%HasN.lookup_impl_witness.413)]
// CHECK:STDOUT:   %impl.elem0.loc19_28.2: %i64 = impl_witness_access %HasN.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc19_28.2 (constants.%impl.elem0.968)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @tuple.type.as.Sum.impl.Get.%tuple.type (%tuple.type.57a)) -> out %return.param: %i64 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %s.var: ref %i64 = var_storage %s.var_patt
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc18: %.7ee = impl_witness_access constants.%ImplicitAs.impl_witness.b1b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd]
// CHECK:STDOUT:     %bound_method.loc18_5.1: <bound method> = bound_method %int_0, %impl.elem0.loc18 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.6b5]
// CHECK:STDOUT:     %specific_fn.loc18: <specific function> = specific_function %impl.elem0.loc18, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc18_5.2: <bound method> = bound_method %int_0, %specific_fn.loc18 [concrete = constants.%bound_method.d5b]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i64 = call %bound_method.loc18_5.2(%int_0) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:     %.loc18_5.1: init %i64 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.b72]
// CHECK:STDOUT:     assign %s.var, %.loc18_5.1
// CHECK:STDOUT:     %i64.loc18: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %s: ref %i64 = wrapper_binding s, %s.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %s.patt: %pattern_type.c0e = ref_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:       %s.var_patt: %pattern_type.c0e = var_pattern %s.patt [concrete = constants.%s.var_patt]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc19_5: Core.IntLiteral = specific_constant @tuple.type.as.Sum.impl.%arity.loc16_14.2, @tuple.type.as.Sum.impl(constants.%arity, constants.%T.cb9) [symbolic = %arity (constants.%arity)]
// CHECK:STDOUT:     pack_expansion_statement %.loc19_5 {
// CHECK:STDOUT:       %s.ref.loc19_9: ref %i64 = name_ref s, %s
// CHECK:STDOUT:       %Add.ref: %Add.type = name_ref Add, file.%Add.decl [concrete = constants.%Add]
// CHECK:STDOUT:       %s.ref.loc19_17: ref %i64 = name_ref s, %s
// CHECK:STDOUT:       %.loc19_21.1: @tuple.type.as.Sum.impl.Get.%pack_type.loc17_17.1 (%pack_type.e84) = specific_constant @tuple.type.as.Sum.impl.%T.loc16_24.2, @tuple.type.as.Sum.impl(constants.%arity, constants.%T.cb9) [symbolic = %T (constants.%T.cb9)]
// CHECK:STDOUT:       %T.ref: @tuple.type.as.Sum.impl.Get.%pack_type.loc17_17.1 (%pack_type.e84) = name_ref T, %.loc19_21.1 [symbolic = %T (constants.%T.cb9)]
// CHECK:STDOUT:       %.loc19_21.2: Core.IntLiteral = pack_index [symbolic = %.loc19_21.4 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc19_21.3: %HasN.type = pack_element %T.ref, %.loc19_21.2 [symbolic = %.loc19_21.5 (constants.%.fc8)]
// CHECK:STDOUT:       %as_type.loc19_28.1: type = facet_access_type %.loc19_21.3 [symbolic = %as_type.loc19_28.2 (constants.%as_type.8b7)]
// CHECK:STDOUT:       %.loc19_28: type = converted %.loc19_21.3, %as_type.loc19_28.1 [symbolic = %as_type.loc19_28.2 (constants.%as_type.8b7)]
// CHECK:STDOUT:       %N.ref: %HasN.assoc_type = name_ref N, @N.%assoc0 [concrete = constants.%assoc0.042]
// CHECK:STDOUT:       %impl.elem0.loc19_28.1: %i64 = impl_witness_access constants.%HasN.lookup_impl_witness.413, element0 [symbolic = %impl.elem0.loc19_28.2 (constants.%impl.elem0.968)]
// CHECK:STDOUT:       %.loc19_17: %i64 = acquire_value %s.ref.loc19_17
// CHECK:STDOUT:       %Add.call: init %i64 = call %Add.ref(%.loc19_17, %impl.elem0.loc19_28.1)
// CHECK:STDOUT:       assign %s.ref.loc19_9, %Add.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %s.ref.loc20: ref %i64 = name_ref s, %s
// CHECK:STDOUT:     %.loc20: %i64 = acquire_value %s.ref.loc20
// CHECK:STDOUT:     %impl.elem0.loc20: %.828 = impl_witness_access constants.%Copy.impl_witness.ecc, element0 [concrete = constants.%Int.as.Copy.impl.Op.f9d]
// CHECK:STDOUT:     %bound_method.loc20_12.1: <bound method> = bound_method %.loc20, %impl.elem0.loc20
// CHECK:STDOUT:     %specific_fn.loc20: <specific function> = specific_function %impl.elem0.loc20, @Int.as.Copy.impl.Op(constants.%int_64) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc20_12.2: <bound method> = bound_method %.loc20, %specific_fn.loc20
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i64 = call %bound_method.loc20_12.2(%.loc20)
// CHECK:STDOUT:     %Destroy.facet.loc18_5.1: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:     %.loc18_5.2: %Destroy.type = converted constants.%i64, %Destroy.facet.loc18_5.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:     %Destroy.facet.loc18_5.2: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:     %.loc18_5.3: %Destroy.type = converted constants.%i64, %Destroy.facet.loc18_5.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%s.var)
// CHECK:STDOUT:     return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_5.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_5.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Sum.impl(constants.%arity, constants.%T.cb9) {
// CHECK:STDOUT:   %arity.patt.loc16_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc16_14.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc16_24 => constants.%pack_type.e84
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.932
// CHECK:STDOUT:   %T.patt.loc16_24.2 => constants.%T.patt.b23
// CHECK:STDOUT:   %T.loc16_24.1 => constants.%T.cb9
// CHECK:STDOUT:   %.loc16_14.2 => constants.%.853
// CHECK:STDOUT:   %.loc16_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc16_37.2 => constants.%.fc8
// CHECK:STDOUT:   %tuple.type.loc16_43.1 => constants.%tuple.type.2d2
// CHECK:STDOUT:   %tuple => constants.%tuple.88b
// CHECK:STDOUT:   %pack_type.loc16_43 => constants.%pack_type.fce
// CHECK:STDOUT:   %tuple.type.loc16_43.2 => constants.%tuple.type.57a
// CHECK:STDOUT:   %.loc16_52 => constants.%.991
// CHECK:STDOUT:   %Sum.impl_witness.loc16_52.2 => constants.%Sum.impl_witness.011
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.type => constants.%tuple.type.as.Sum.impl.Get.type.474
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get => constants.%tuple.type.as.Sum.impl.Get.029
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Sum.impl.Get(constants.%arity, constants.%T.cb9) {
// CHECK:STDOUT:   %arity => constants.%arity
// CHECK:STDOUT:   %pack_type.loc17_17.1 => constants.%pack_type.e84
// CHECK:STDOUT:   %T => constants.%T.cb9
// CHECK:STDOUT:   %pack_type.loc17_17.2 => constants.%pack_type.fce
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.57a
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.37d
// CHECK:STDOUT:   %self.param_patt.loc17_17.2 => constants.%self.param_patt.3d0
// CHECK:STDOUT:   %self.patt.loc17_17.2 => constants.%self.patt.5a6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Sum.impl(constants.%int_3.1ba, constants.%.c16) {
// CHECK:STDOUT:   %arity.patt.loc16_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc16_14.1 => constants.%int_3.1ba
// CHECK:STDOUT:   %pack_type.loc16_24 => constants.%pack_type.fa3
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.07b
// CHECK:STDOUT:   %T.patt.loc16_24.2 => constants.%T.patt.c66
// CHECK:STDOUT:   %T.loc16_24.1 => constants.%.c16
// CHECK:STDOUT:   %.loc16_14.2 => constants.%.28d
// CHECK:STDOUT:   %.loc16_37.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc16_37.2 => constants.%.396
// CHECK:STDOUT:   %tuple.type.loc16_43.1 => constants.%tuple.type.5bc
// CHECK:STDOUT:   %tuple => constants.%tuple.b1b
// CHECK:STDOUT:   %pack_type.loc16_43 => constants.%pack_type.768
// CHECK:STDOUT:   %tuple.type.loc16_43.2 => constants.%tuple.type.2df
// CHECK:STDOUT:   %.loc16_52 => constants.%.709
// CHECK:STDOUT:   %Sum.impl_witness.loc16_52.2 => constants.%Sum.impl_witness.47b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.type => constants.%tuple.type.as.Sum.impl.Get.type.967
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get => constants.%tuple.type.as.Sum.impl.Get.ea8
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.Sum.impl.Get(constants.%int_3.1ba, constants.%.c16) {
// CHECK:STDOUT:   %arity => constants.%int_3.1ba
// CHECK:STDOUT:   %pack_type.loc17_17.1 => constants.%pack_type.fa3
// CHECK:STDOUT:   %T => constants.%.c16
// CHECK:STDOUT:   %pack_type.loc17_17.2 => constants.%pack_type.768
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.2df
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.df3
// CHECK:STDOUT:   %self.param_patt.loc17_17.2 => constants.%self.param_patt.c66
// CHECK:STDOUT:   %self.patt.loc17_17.2 => constants.%self.patt.94a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.88d
// CHECK:STDOUT:   %.loc19_21.4 => constants.%.4ee
// CHECK:STDOUT:   %.loc19_21.5 => constants.%.396
// CHECK:STDOUT:   %as_type.loc19_28.2 => constants.%as_type.ff6
// CHECK:STDOUT:   %HasN.lookup_impl_witness => constants.%HasN.lookup_impl_witness.49f
// CHECK:STDOUT:   %impl.elem0.loc19_28.2 => constants.%impl.elem0.c0d
// CHECK:STDOUT: }
// CHECK:STDOUT:
