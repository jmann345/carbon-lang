// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/variadics/tuple_segment.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/variadics/tuple_segment.carbon

// --- param.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn F[... each T: type](unused t: (... each T)) {}
//@dump-sem-ir-end

fn Call() {
  //@dump-sem-ir-begin
  F((1 as i64, true));
  F(());
  //@dump-sem-ir-end
}

// --- return.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn MakeTuple[... each T: Core.Copy](... each x: each T) -> (... each T) {
  return (... each x);
}
//@dump-sem-ir-end

fn Call() -> (i64, bool) {
  //@dump-sem-ir-begin
  return MakeTuple(1 as i64, true);
  //@dump-sem-ir-end
}

// --- let.carbon
library "[[@TEST_NAME]]";

fn Consume(x: i64);

interface Code {
  fn Get(self) -> i64;
}

//@dump-sem-ir-begin
fn ForEach[... each T: Code](t: (... each T)) {
  let (... each x: each T) = t;
  ... Consume(each x.Get());
}
//@dump-sem-ir-end

// --- tuple_value.carbon
library "[[@TEST_NAME]]";

fn Take[... each U: type](unused t: (... each U)) {}

//@dump-sem-ir-begin
fn Pass[... each T: type](... each x: each T) {
  Take((... each x));
}
//@dump-sem-ir-end

// --- elements_around_segment.carbon
library "[[@TEST_NAME]]";

fn F[... each T: type](unused t: (i64, ... each T, bool)) {}

fn Call() {
  //@dump-sem-ir-begin
  F((1 as i64, 2 as i32, false, true));
  F((1 as i64, true));
  //@dump-sem-ir-end
}

// --- index_before_segment.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn First[... each T: type](t: (i64, ... each T)) -> i64 {
  return t.0;
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- param.carbon = $param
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
// CHECK:STDOUT:   %tuple.type.66f: type = tuple_type (%pack_type.601) [symbolic]
// CHECK:STDOUT:   %tuple.21f: %tuple.type.66f = tuple_value (%T.730) [symbolic]
// CHECK:STDOUT:   %pack_type.fb2: type = pack_type %T.730, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.328: type = tuple_type (%pack_type.fb2) [symbolic]
// CHECK:STDOUT:   %pattern_type.ef6: type = pattern_type %tuple.type.328 [symbolic]
// CHECK:STDOUT:   %t.param_patt.20b: %pattern_type.ef6 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt.ee3: %pattern_type.ef6 = wrapper_binding_pattern t, %t.param_patt.20b [symbolic]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.464: <witness> = require_complete_type %tuple.type.328 [symbolic]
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
// CHECK:STDOUT:   %tuple.type.0ea: type = tuple_type (%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.053: %tuple.type.0ea = tuple_value (%int_1.836, %true) [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.b7f: type = pack_type type, %int_2 [concrete]
// CHECK:STDOUT:   %.7aa: %pack_type.b7f = pack_value (%i64, bool) [concrete]
// CHECK:STDOUT:   %pattern_type.ce9: type = pattern_type %pack_type.b7f [concrete]
// CHECK:STDOUT:   %T.patt.d4f: %pattern_type.ce9 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.572: %pattern_type.ce9 = pack_expansion_pattern %T.patt.d4f, %arity.patt [symbolic]
// CHECK:STDOUT:   %.e37: type = pack_element %.7aa, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.315: type = tuple_type (type, type) [concrete]
// CHECK:STDOUT:   %tuple.ae9: %tuple.type.315 = tuple_value (%i64, bool) [concrete]
// CHECK:STDOUT:   %pack_type.aa2: type = pack_type %.7aa, %int_2 [concrete]
// CHECK:STDOUT:   %pattern_type.52a: type = pattern_type %tuple.type.0ea [concrete]
// CHECK:STDOUT:   %t.param_patt.6a9: %pattern_type.52a = value_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.fcb: %pattern_type.52a = wrapper_binding_pattern t, %t.param_patt.6a9 [concrete]
// CHECK:STDOUT:   %F.specific_fn.a26: <specific function> = specific_function %F, @F(%int_2, %.7aa) [concrete]
// CHECK:STDOUT:   %pattern_type.cb1: type = pattern_type %empty_tuple.type [concrete]
// CHECK:STDOUT:   %complete_type.782: <witness> = complete_type_witness %empty_tuple.type [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %pack_type.258: type = pack_type type, %int_0 [concrete]
// CHECK:STDOUT:   %.942: %pack_type.258 = pack_value () [concrete]
// CHECK:STDOUT:   %pattern_type.118: type = pattern_type %pack_type.258 [concrete]
// CHECK:STDOUT:   %T.patt.453: %pattern_type.118 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.c40: %pattern_type.118 = pack_expansion_pattern %T.patt.453, %arity.patt [symbolic]
// CHECK:STDOUT:   %.985: type = pack_element %.942, %.4ee [symbolic]
// CHECK:STDOUT:   %pack_type.487: type = pack_type %.942, %int_0 [concrete]
// CHECK:STDOUT:   %t.param_patt.e86: %pattern_type.cb1 = value_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.efd: %pattern_type.cb1 = wrapper_binding_pattern t, %t.param_patt.e86 [concrete]
// CHECK:STDOUT:   %F.specific_fn.8cb: <specific function> = specific_function %F, @F(%int_0, %.942) [concrete]
// CHECK:STDOUT:   %complete_type.970: <witness> = complete_type_witness %tuple.type.0ea [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.b99: @Core.IntLiteral.as.As.impl.%Core.IntLiteral.as.As.impl.Convert.type (%Core.IntLiteral.as.As.impl.Convert.type.465) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.As.impl.%Core.IntLiteral.as.As.impl.Convert (constants.%Core.IntLiteral.as.As.impl.Convert.34c)]
// CHECK:STDOUT:   %As.impl_witness_table.8db = impl_witness_table (%Core.import_ref.b99), @Core.IntLiteral.as.As.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %arity.patt.loc4_6.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc4_6.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc4_16.1: @F.%pattern_type.loc4_16 (%pattern_type.8bd) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc4_16.2 (constants.%T.patt.ad8)]
// CHECK:STDOUT:     %.loc4_6.1: @F.%pattern_type.loc4_16 (%pattern_type.8bd) = pack_expansion_pattern %T.patt.loc4_16.1, %arity.patt.loc4_6.1 [symbolic = %.loc4_6.2 (constants.%.994)]
// CHECK:STDOUT:     %t.param_patt.loc4_32.1: @F.%pattern_type.loc4_32 (%pattern_type.ef6) = value_param_pattern [symbolic = %t.param_patt.loc4_32.2 (constants.%t.param_patt.20b)]
// CHECK:STDOUT:     %t.patt.loc4_32.1: @F.%pattern_type.loc4_32 (%pattern_type.ef6) = wrapper_binding_pattern t, %t.param_patt.loc4_32.1 [symbolic = %t.patt.loc4_32.2 (constants.%t.patt.ee3)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %arity.loc4_6.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc4_6.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc4_18.1: type = splice_block %.loc4_18.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc4_18.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc4_16.2: @F.%pack_type.loc4_16 (%pack_type.601) = symbolic_binding T, 1 [symbolic = %T.loc4_16.1 (constants.%T.730)]
// CHECK:STDOUT:     %t.param: @F.%tuple.type.loc4_45.2 (%tuple.type.328) = value_param call_param0
// CHECK:STDOUT:     %.loc4_45.1: type = splice_block %.loc4_45.3 [symbolic = %tuple.type.loc4_45.2 (constants.%tuple.type.328)] {
// CHECK:STDOUT:       %.loc4_45.2: @F.%tuple.type.loc4_45.1 (%tuple.type.66f) = tuple_literal (constants.%T.730) [symbolic = %tuple (constants.%tuple.21f)]
// CHECK:STDOUT:       %.loc4_45.3: type = converted %.loc4_45.2, constants.%tuple.type.328 [symbolic = %tuple.type.loc4_45.2 (constants.%tuple.type.328)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %t: @F.%tuple.type.loc4_45.2 (%tuple.type.328) = wrapper_binding t, %t.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%arity.loc4_6.2: Core.IntLiteral, %T.loc4_16.2: @F.%pack_type.loc4_16 (%pack_type.601)) {
// CHECK:STDOUT:   %arity.patt.loc4_6.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc4_6.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc4_6.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc4_6.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc4_16: type = pack_type type, %arity.loc4_6.1 [symbolic = %pack_type.loc4_16 (constants.%pack_type.601)]
// CHECK:STDOUT:   %pattern_type.loc4_16: type = pattern_type %pack_type.loc4_16 [symbolic = %pattern_type.loc4_16 (constants.%pattern_type.8bd)]
// CHECK:STDOUT:   %T.patt.loc4_16.2: @F.%pattern_type.loc4_16 (%pattern_type.8bd) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc4_16.2 (constants.%T.patt.ad8)]
// CHECK:STDOUT:   %T.loc4_16.1: @F.%pack_type.loc4_16 (%pack_type.601) = symbolic_binding T, 1 [symbolic = %T.loc4_16.1 (constants.%T.730)]
// CHECK:STDOUT:   %.loc4_6.2: @F.%pattern_type.loc4_16 (%pattern_type.8bd) = pack_expansion_pattern %T.patt.loc4_16.2, %arity.patt.loc4_6.2 [symbolic = %.loc4_6.2 (constants.%.994)]
// CHECK:STDOUT:   %.loc4_39.1: Core.IntLiteral = pack_index [symbolic = %.loc4_39.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc4_39.2: type = pack_element %T.loc4_16.1, %.loc4_39.1 [symbolic = %.loc4_39.2 (constants.%.3fb)]
// CHECK:STDOUT:   %tuple.type.loc4_45.1: type = tuple_type (%pack_type.loc4_16) [symbolic = %tuple.type.loc4_45.1 (constants.%tuple.type.66f)]
// CHECK:STDOUT:   %tuple: @F.%tuple.type.loc4_45.1 (%tuple.type.66f) = tuple_value (%T.loc4_16.1) [symbolic = %tuple (constants.%tuple.21f)]
// CHECK:STDOUT:   %pack_type.loc4_45: type = pack_type %T.loc4_16.1, %arity.loc4_6.1 [symbolic = %pack_type.loc4_45 (constants.%pack_type.fb2)]
// CHECK:STDOUT:   %tuple.type.loc4_45.2: type = tuple_type (%pack_type.loc4_45) [symbolic = %tuple.type.loc4_45.2 (constants.%tuple.type.328)]
// CHECK:STDOUT:   %pattern_type.loc4_32: type = pattern_type %tuple.type.loc4_45.2 [symbolic = %pattern_type.loc4_32 (constants.%pattern_type.ef6)]
// CHECK:STDOUT:   %t.param_patt.loc4_32.2: @F.%pattern_type.loc4_32 (%pattern_type.ef6) = value_param_pattern [symbolic = %t.param_patt.loc4_32.2 (constants.%t.param_patt.20b)]
// CHECK:STDOUT:   %t.patt.loc4_32.2: @F.%pattern_type.loc4_32 (%pattern_type.ef6) = wrapper_binding_pattern t, %t.param_patt.loc4_32.2 [symbolic = %t.patt.loc4_32.2 (constants.%t.patt.ee3)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type.loc4_45.2 [symbolic = %require_complete (constants.%require_complete.464)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @F.%tuple.type.loc4_45.2 (%tuple.type.328)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref.loc9: %F.type = name_ref F, file.%F.decl [concrete = constants.%F]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %impl.elem0: %.d0c = impl_witness_access constants.%As.impl_witness.332, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.861]
// CHECK:STDOUT:   %bound_method.loc9_8.1: <bound method> = bound_method %int_1, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.As.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_8.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call: init %i64 = call %bound_method.loc9_8.2(%int_1) [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc9_8.1: %i64 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc9_8.2: %i64 = converted %int_1, %.loc9_8.1 [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %.loc9_20.1: %tuple.type.0ea = tuple_literal (%.loc9_8.2, %true) [concrete = constants.%tuple.053]
// CHECK:STDOUT:   %int_2.loc9_21.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc9_21.1: %pack_type.b7f = pack_value (constants.%i64, bool) [concrete = constants.%.7aa]
// CHECK:STDOUT:   %int_2.loc9_21.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc9_21.2: %pack_type.b7f = pack_value (constants.%i64, bool) [concrete = constants.%.7aa]
// CHECK:STDOUT:   %F.specific_fn.loc9: <specific function> = specific_function %F.ref.loc9, @F(constants.%int_2, constants.%.7aa) [concrete = constants.%F.specific_fn.a26]
// CHECK:STDOUT:   %tuple: %tuple.type.0ea = tuple_value (%.loc9_8.2, %true) [concrete = constants.%tuple.053]
// CHECK:STDOUT:   %.loc9_20.2: %tuple.type.0ea = converted %.loc9_20.1, %tuple [concrete = constants.%tuple.053]
// CHECK:STDOUT:   %F.call.loc9: init %empty_tuple.type = call %F.specific_fn.loc9(%.loc9_20.2)
// CHECK:STDOUT:   %F.ref.loc10: %F.type = name_ref F, file.%F.decl [concrete = constants.%F]
// CHECK:STDOUT:   %.loc10_6.1: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %int_0.loc10_7.1: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc10_7.1: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %int_0.loc10_7.2: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc10_7.2: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %F.specific_fn.loc10: <specific function> = specific_function %F.ref.loc10, @F(constants.%int_0, constants.%.942) [concrete = constants.%F.specific_fn.8cb]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc10_6.2: %empty_tuple.type = converted %.loc10_6.1, %empty_tuple [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %F.call.loc10: init %empty_tuple.type = call %F.specific_fn.loc10(%.loc10_6.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_8.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_8.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_21(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%arity, constants.%T.730) {
// CHECK:STDOUT:   %arity.patt.loc4_6.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc4_6.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc4_16 => constants.%pack_type.601
// CHECK:STDOUT:   %pattern_type.loc4_16 => constants.%pattern_type.8bd
// CHECK:STDOUT:   %T.patt.loc4_16.2 => constants.%T.patt.ad8
// CHECK:STDOUT:   %T.loc4_16.1 => constants.%T.730
// CHECK:STDOUT:   %.loc4_6.2 => constants.%.994
// CHECK:STDOUT:   %.loc4_39.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc4_39.2 => constants.%.3fb
// CHECK:STDOUT:   %tuple.type.loc4_45.1 => constants.%tuple.type.66f
// CHECK:STDOUT:   %tuple => constants.%tuple.21f
// CHECK:STDOUT:   %pack_type.loc4_45 => constants.%pack_type.fb2
// CHECK:STDOUT:   %tuple.type.loc4_45.2 => constants.%tuple.type.328
// CHECK:STDOUT:   %pattern_type.loc4_32 => constants.%pattern_type.ef6
// CHECK:STDOUT:   %t.param_patt.loc4_32.2 => constants.%t.param_patt.20b
// CHECK:STDOUT:   %t.patt.loc4_32.2 => constants.%t.patt.ee3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%int_2, constants.%.7aa) {
// CHECK:STDOUT:   %arity.patt.loc4_6.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc4_6.1 => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc4_16 => constants.%pack_type.b7f
// CHECK:STDOUT:   %pattern_type.loc4_16 => constants.%pattern_type.ce9
// CHECK:STDOUT:   %T.patt.loc4_16.2 => constants.%T.patt.d4f
// CHECK:STDOUT:   %T.loc4_16.1 => constants.%.7aa
// CHECK:STDOUT:   %.loc4_6.2 => constants.%.572
// CHECK:STDOUT:   %.loc4_39.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc4_39.2 => constants.%.e37
// CHECK:STDOUT:   %tuple.type.loc4_45.1 => constants.%tuple.type.315
// CHECK:STDOUT:   %tuple => constants.%tuple.ae9
// CHECK:STDOUT:   %pack_type.loc4_45 => constants.%pack_type.aa2
// CHECK:STDOUT:   %tuple.type.loc4_45.2 => constants.%tuple.type.0ea
// CHECK:STDOUT:   %pattern_type.loc4_32 => constants.%pattern_type.52a
// CHECK:STDOUT:   %t.param_patt.loc4_32.2 => constants.%t.param_patt.6a9
// CHECK:STDOUT:   %t.patt.loc4_32.2 => constants.%t.patt.fcb
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.970
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%int_0, constants.%.942) {
// CHECK:STDOUT:   %arity.patt.loc4_6.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc4_6.1 => constants.%int_0
// CHECK:STDOUT:   %pack_type.loc4_16 => constants.%pack_type.258
// CHECK:STDOUT:   %pattern_type.loc4_16 => constants.%pattern_type.118
// CHECK:STDOUT:   %T.patt.loc4_16.2 => constants.%T.patt.453
// CHECK:STDOUT:   %T.loc4_16.1 => constants.%.942
// CHECK:STDOUT:   %.loc4_6.2 => constants.%.c40
// CHECK:STDOUT:   %.loc4_39.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc4_39.2 => constants.%.985
// CHECK:STDOUT:   %tuple.type.loc4_45.1 => constants.%empty_tuple.type
// CHECK:STDOUT:   %tuple => constants.%empty_tuple
// CHECK:STDOUT:   %pack_type.loc4_45 => constants.%pack_type.487
// CHECK:STDOUT:   %tuple.type.loc4_45.2 => constants.%empty_tuple.type
// CHECK:STDOUT:   %pattern_type.loc4_32 => constants.%pattern_type.cb1
// CHECK:STDOUT:   %t.param_patt.loc4_32.2 => constants.%t.param_patt.e86
// CHECK:STDOUT:   %t.patt.loc4_32.2 => constants.%t.patt.efd
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.782
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- return.carbon = $return
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.8be: type = pack_type %Copy.type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.6b5: type = pattern_type %pack_type.8be [symbolic]
// CHECK:STDOUT:   %T.patt.9d6: %pattern_type.6b5 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.8c5: %pack_type.8be = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.30b: %pattern_type.6b5 = pack_expansion_pattern %T.patt.9d6, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.f39: %Copy.type = pack_element %T.8c5, %.4ee [symbolic]
// CHECK:STDOUT:   %as_type.922: type = facet_access_type %.f39 [symbolic]
// CHECK:STDOUT:   %pack_type.443: type = pack_type %T.8c5, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.2bb: type = pattern_type %pack_type.443 [symbolic]
// CHECK:STDOUT:   %x.param_patt.928: %pattern_type.2bb = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.d54: %pattern_type.2bb = wrapper_binding_pattern x, %x.param_patt.928 [symbolic]
// CHECK:STDOUT:   %.d4c: %pattern_type.2bb = pack_expansion_pattern %x.patt.d54, invalid [symbolic]
// CHECK:STDOUT:   %tuple.type.be8: type = tuple_type (%pack_type.8be) [symbolic]
// CHECK:STDOUT:   %tuple.5ab: %tuple.type.be8 = tuple_value (%T.8c5) [symbolic]
// CHECK:STDOUT:   %tuple.type.89f: type = tuple_type (%pack_type.443) [symbolic]
// CHECK:STDOUT:   %.540: Core.Form = init_form %tuple.type.89f [symbolic]
// CHECK:STDOUT:   %pattern_type.666: type = pattern_type %tuple.type.89f [symbolic]
// CHECK:STDOUT:   %return.param_patt.9d6: %pattern_type.666 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.8f2: %pattern_type.666 = return_slot_pattern %return.param_patt.9d6, %tuple.type.89f [symbolic]
// CHECK:STDOUT:   %MakeTuple.type: type = fn_type @MakeTuple [concrete]
// CHECK:STDOUT:   %MakeTuple: %MakeTuple.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.787: <witness> = require_complete_type %pack_type.443 [symbolic]
// CHECK:STDOUT:   %require_complete.76e: <witness> = require_complete_type %tuple.type.89f [symbolic]
// CHECK:STDOUT:   %require_complete.f3f: <witness> = require_complete_type %as_type.922 [symbolic]
// CHECK:STDOUT:   %tuple.type.319: type = tuple_type (%Copy.type, %Copy.type) [concrete]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.6b8: <witness> = lookup_impl_witness %.f39, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.1e2: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%.f39) [symbolic]
// CHECK:STDOUT:   %.82b: type = fn_type_with_self_type %Copy.WithSelf.Op.type.1e2, %.f39 [symbolic]
// CHECK:STDOUT:   %impl.elem0.f25: %.82b = impl_witness_access %Copy.lookup_impl_witness.6b8, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.962: <specific function> = specific_impl_function %impl.elem0.f25, @Copy.WithSelf.Op(%.f39) [symbolic]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %tuple.type.0ea: type = tuple_type (%i64, bool) [concrete]
// CHECK:STDOUT:   %.7d1: Core.Form = init_form %tuple.type.0ea [concrete]
// CHECK:STDOUT:   %pattern_type.52a: type = pattern_type %tuple.type.0ea [concrete]
// CHECK:STDOUT:   %return.param_patt.f37: %pattern_type.52a = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.f10: %pattern_type.52a = return_slot_pattern %return.param_patt.f37, %tuple.type.0ea [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %As.type.116: type = generic_interface_type @As [concrete]
// CHECK:STDOUT:   %As.generic: %As.type.116 = struct_value () [concrete]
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
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.b7f: type = pack_type type, %int_2 [concrete]
// CHECK:STDOUT:   %.7aa: %pack_type.b7f = pack_value (%i64, bool) [concrete]
// CHECK:STDOUT:   %pack_type.6fe: type = pack_type %Copy.type, %int_2 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.705: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.facet.46e: %Copy.type = facet_value %i64, (%Copy.impl_witness.705) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.d17: <witness> = impl_witness imports.%Copy.impl_witness_table.99c [concrete]
// CHECK:STDOUT:   %Copy.facet.ed3: %Copy.type = facet_value bool, (%Copy.impl_witness.d17) [concrete]
// CHECK:STDOUT:   %.193: %pack_type.6fe = pack_value (%Copy.facet.46e, %Copy.facet.ed3) [concrete]
// CHECK:STDOUT:   %pattern_type.a57: type = pattern_type %pack_type.6fe [concrete]
// CHECK:STDOUT:   %T.patt.6e4: %pattern_type.a57 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.aa2: %pattern_type.a57 = pack_expansion_pattern %T.patt.6e4, %arity.patt [symbolic]
// CHECK:STDOUT:   %.479: %Copy.type = pack_element %.193, %.4ee [symbolic]
// CHECK:STDOUT:   %as_type.48f: type = facet_access_type %.479 [symbolic]
// CHECK:STDOUT:   %pack_type.9df: type = pack_type %.193, %int_2 [concrete]
// CHECK:STDOUT:   %pattern_type.394: type = pattern_type %pack_type.9df [concrete]
// CHECK:STDOUT:   %x.param_patt.9ea: %pattern_type.394 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.716: %pattern_type.394 = wrapper_binding_pattern x, %x.param_patt.9ea [concrete]
// CHECK:STDOUT:   %.f0a: %pattern_type.394 = pack_expansion_pattern %x.patt.716, invalid [concrete]
// CHECK:STDOUT:   %tuple.50f: %tuple.type.319 = tuple_value (%Copy.facet.46e, %Copy.facet.ed3) [concrete]
// CHECK:STDOUT:   %MakeTuple.specific_fn: <specific function> = specific_function %MakeTuple, @MakeTuple(%int_2, %.193) [concrete]
// CHECK:STDOUT:   %.4c6: %pack_type.9df = pack_value (%int_1.836, %true) [concrete]
// CHECK:STDOUT:   %complete_type.19a: <witness> = complete_type_witness %pack_type.9df [concrete]
// CHECK:STDOUT:   %complete_type.970: <witness> = complete_type_witness %tuple.type.0ea [concrete]
// CHECK:STDOUT:   %require_complete.371: <witness> = require_complete_type %as_type.48f [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.91f: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%.479) [symbolic]
// CHECK:STDOUT:   %.bf7: type = fn_type_with_self_type %Copy.WithSelf.Op.type.91f, %.479 [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.129: <witness> = lookup_impl_witness %.479, @Copy [symbolic]
// CHECK:STDOUT:   %impl.elem0.6d9: %.bf7 = impl_witness_access %Copy.lookup_impl_witness.129, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.63e: <specific function> = specific_impl_function %impl.elem0.6d9, @Copy.WithSelf.Op(%.479) [symbolic]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     .As = %Core.As
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/parts/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/parts/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/parts/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.As: %As.type.116 = import_ref Core//prelude/parts/as, As, loaded [concrete = constants.%As.generic]
// CHECK:STDOUT:   %Core.import_ref.b99: @Core.IntLiteral.as.As.impl.%Core.IntLiteral.as.As.impl.Convert.type (%Core.IntLiteral.as.As.impl.Convert.type.465) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.As.impl.%Core.IntLiteral.as.As.impl.Convert (constants.%Core.IntLiteral.as.As.impl.Convert.34c)]
// CHECK:STDOUT:   %As.impl_witness_table.8db = impl_witness_table (%Core.import_ref.b99), @Core.IntLiteral.as.As.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.613: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/parts/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.99c = impl_witness_table (%Core.import_ref.613), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %MakeTuple.decl: %MakeTuple.type = fn_decl @MakeTuple [concrete = constants.%MakeTuple] {
// CHECK:STDOUT:     %arity.patt.loc4_14.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc4_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc4_24.1: @MakeTuple.%pattern_type.loc4_24 (%pattern_type.6b5) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc4_24.2 (constants.%T.patt.9d6)]
// CHECK:STDOUT:     %.loc4_14.1: @MakeTuple.%pattern_type.loc4_24 (%pattern_type.6b5) = pack_expansion_pattern %T.patt.loc4_24.1, %arity.patt.loc4_14.1 [symbolic = %.loc4_14.2 (constants.%.30b)]
// CHECK:STDOUT:     %x.param_patt.loc4_47.1: @MakeTuple.%pattern_type.loc4_47 (%pattern_type.2bb) = value_param_pattern [symbolic = %x.param_patt.loc4_47.2 (constants.%x.param_patt.928)]
// CHECK:STDOUT:     %x.patt.loc4_47.1: @MakeTuple.%pattern_type.loc4_47 (%pattern_type.2bb) = wrapper_binding_pattern x, %x.param_patt.loc4_47.1 [symbolic = %x.patt.loc4_47.2 (constants.%x.patt.d54)]
// CHECK:STDOUT:     %.loc4_37.1: @MakeTuple.%pattern_type.loc4_47 (%pattern_type.2bb) = pack_expansion_pattern %x.patt.loc4_47.1, invalid [symbolic = %.loc4_37.2 (constants.%.d4c)]
// CHECK:STDOUT:     %return.param_patt.loc4_71.1: @MakeTuple.%pattern_type.loc4_71 (%pattern_type.666) = out_param_pattern [symbolic = %return.param_patt.loc4_71.2 (constants.%return.param_patt.9d6)]
// CHECK:STDOUT:     %return.patt.loc4_57.1: @MakeTuple.%pattern_type.loc4_71 (%pattern_type.666) = return_slot_pattern %return.param_patt.loc4_71.1, %.loc4_71.3 [symbolic = %return.patt.loc4_57.2 (constants.%return.patt.8f2)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc4_71.2: @MakeTuple.%tuple.type.loc4_71.1 (%tuple.type.be8) = tuple_literal (constants.%T.8c5) [symbolic = %tuple (constants.%tuple.5ab)]
// CHECK:STDOUT:     %.loc4_71.3: type = converted %.loc4_71.2, constants.%tuple.type.89f [symbolic = %tuple.type.loc4_71.2 (constants.%tuple.type.89f)]
// CHECK:STDOUT:     %.loc4_71.4: Core.Form = init_form %.loc4_71.3 [symbolic = %.loc4_71.1 (constants.%.540)]
// CHECK:STDOUT:     %arity.loc4_14.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc4_14.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc4_30: type = splice_block %Copy.ref [concrete = constants.%Copy.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc4_24.2: @MakeTuple.%pack_type.loc4_24 (%pack_type.8be) = symbolic_binding T, 1 [symbolic = %T.loc4_24.1 (constants.%T.8c5)]
// CHECK:STDOUT:     %x.param: @MakeTuple.%pack_type.loc4_47 (%pack_type.443) = value_param call_param0
// CHECK:STDOUT:     %.loc4_49.3: type = splice_block %.loc4_49.6 [symbolic = %as_type.loc4_49.1 (constants.%as_type.922)] {
// CHECK:STDOUT:       %T.ref: @MakeTuple.%pack_type.loc4_24 (%pack_type.8be) = name_ref T, %T.loc4_24.2 [symbolic = %T.loc4_24.1 (constants.%T.8c5)]
// CHECK:STDOUT:       %.loc4_49.4: Core.IntLiteral = pack_index [symbolic = %.loc4_49.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc4_49.5: %Copy.type = pack_element %T.ref, %.loc4_49.4 [symbolic = %.loc4_49.2 (constants.%.f39)]
// CHECK:STDOUT:       %as_type.loc4_49.2: type = facet_access_type %.loc4_49.5 [symbolic = %as_type.loc4_49.1 (constants.%as_type.922)]
// CHECK:STDOUT:       %.loc4_49.6: type = converted %.loc4_49.5, %as_type.loc4_49.2 [symbolic = %as_type.loc4_49.1 (constants.%as_type.922)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @MakeTuple.%pack_type.loc4_47 (%pack_type.443) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref @MakeTuple.%tuple.type.loc4_71.2 (%tuple.type.89f) = out_param call_param1
// CHECK:STDOUT:     %return: ref @MakeTuple.%tuple.type.loc4_71.2 (%tuple.type.89f) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @MakeTuple(%arity.loc4_14.2: Core.IntLiteral, %T.loc4_24.2: @MakeTuple.%pack_type.loc4_24 (%pack_type.8be)) {
// CHECK:STDOUT:   %arity.patt.loc4_14.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc4_14.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc4_14.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc4_14.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc4_24: type = pack_type constants.%Copy.type, %arity.loc4_14.1 [symbolic = %pack_type.loc4_24 (constants.%pack_type.8be)]
// CHECK:STDOUT:   %pattern_type.loc4_24: type = pattern_type %pack_type.loc4_24 [symbolic = %pattern_type.loc4_24 (constants.%pattern_type.6b5)]
// CHECK:STDOUT:   %T.patt.loc4_24.2: @MakeTuple.%pattern_type.loc4_24 (%pattern_type.6b5) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc4_24.2 (constants.%T.patt.9d6)]
// CHECK:STDOUT:   %T.loc4_24.1: @MakeTuple.%pack_type.loc4_24 (%pack_type.8be) = symbolic_binding T, 1 [symbolic = %T.loc4_24.1 (constants.%T.8c5)]
// CHECK:STDOUT:   %.loc4_14.2: @MakeTuple.%pattern_type.loc4_24 (%pattern_type.6b5) = pack_expansion_pattern %T.patt.loc4_24.2, %arity.patt.loc4_14.2 [symbolic = %.loc4_14.2 (constants.%.30b)]
// CHECK:STDOUT:   %.loc4_49.1: Core.IntLiteral = pack_index [symbolic = %.loc4_49.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc4_49.2: %Copy.type = pack_element %T.loc4_24.1, %.loc4_49.1 [symbolic = %.loc4_49.2 (constants.%.f39)]
// CHECK:STDOUT:   %as_type.loc4_49.1: type = facet_access_type %.loc4_49.2 [symbolic = %as_type.loc4_49.1 (constants.%as_type.922)]
// CHECK:STDOUT:   %pack_type.loc4_47: type = pack_type %T.loc4_24.1, %arity.loc4_14.1 [symbolic = %pack_type.loc4_47 (constants.%pack_type.443)]
// CHECK:STDOUT:   %pattern_type.loc4_47: type = pattern_type %pack_type.loc4_47 [symbolic = %pattern_type.loc4_47 (constants.%pattern_type.2bb)]
// CHECK:STDOUT:   %x.param_patt.loc4_47.2: @MakeTuple.%pattern_type.loc4_47 (%pattern_type.2bb) = value_param_pattern [symbolic = %x.param_patt.loc4_47.2 (constants.%x.param_patt.928)]
// CHECK:STDOUT:   %x.patt.loc4_47.2: @MakeTuple.%pattern_type.loc4_47 (%pattern_type.2bb) = wrapper_binding_pattern x, %x.param_patt.loc4_47.2 [symbolic = %x.patt.loc4_47.2 (constants.%x.patt.d54)]
// CHECK:STDOUT:   %.loc4_37.2: @MakeTuple.%pattern_type.loc4_47 (%pattern_type.2bb) = pack_expansion_pattern %x.patt.loc4_47.2, invalid [symbolic = %.loc4_37.2 (constants.%.d4c)]
// CHECK:STDOUT:   %tuple.type.loc4_71.1: type = tuple_type (%pack_type.loc4_24) [symbolic = %tuple.type.loc4_71.1 (constants.%tuple.type.be8)]
// CHECK:STDOUT:   %tuple: @MakeTuple.%tuple.type.loc4_71.1 (%tuple.type.be8) = tuple_value (%T.loc4_24.1) [symbolic = %tuple (constants.%tuple.5ab)]
// CHECK:STDOUT:   %tuple.type.loc4_71.2: type = tuple_type (%pack_type.loc4_47) [symbolic = %tuple.type.loc4_71.2 (constants.%tuple.type.89f)]
// CHECK:STDOUT:   %.loc4_71.1: Core.Form = init_form %tuple.type.loc4_71.2 [symbolic = %.loc4_71.1 (constants.%.540)]
// CHECK:STDOUT:   %pattern_type.loc4_71: type = pattern_type %tuple.type.loc4_71.2 [symbolic = %pattern_type.loc4_71 (constants.%pattern_type.666)]
// CHECK:STDOUT:   %return.param_patt.loc4_71.2: @MakeTuple.%pattern_type.loc4_71 (%pattern_type.666) = out_param_pattern [symbolic = %return.param_patt.loc4_71.2 (constants.%return.param_patt.9d6)]
// CHECK:STDOUT:   %return.patt.loc4_57.2: @MakeTuple.%pattern_type.loc4_71 (%pattern_type.666) = return_slot_pattern %return.param_patt.loc4_71.2, %tuple.type.loc4_71.2 [symbolic = %return.patt.loc4_57.2 (constants.%return.patt.8f2)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc4_47: <witness> = require_complete_type %pack_type.loc4_47 [symbolic = %require_complete.loc4_47 (constants.%require_complete.787)]
// CHECK:STDOUT:   %require_complete.loc4_57: <witness> = require_complete_type %tuple.type.loc4_71.2 [symbolic = %require_complete.loc4_57 (constants.%require_complete.76e)]
// CHECK:STDOUT:   %require_complete.loc5: <witness> = require_complete_type %as_type.loc4_49.1 [symbolic = %require_complete.loc5 (constants.%require_complete.f3f)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%.loc4_49.2) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.1e2)]
// CHECK:STDOUT:   %.loc5_21.13: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %.loc4_49.2 [symbolic = %.loc5_21.13 (constants.%.82b)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %.loc4_49.2, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.6b8)]
// CHECK:STDOUT:   %impl.elem0.loc5_21.2: @MakeTuple.%.loc5_21.13 (%.82b) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc5_21.2 (constants.%impl.elem0.f25)]
// CHECK:STDOUT:   %specific_impl_fn.loc5_21.2: <specific function> = specific_impl_function %impl.elem0.loc5_21.2, @Copy.WithSelf.Op(%.loc4_49.2) [symbolic = %specific_impl_fn.loc5_21.2 (constants.%specific_impl_fn.962)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @MakeTuple.%pack_type.loc4_47 (%pack_type.443)) -> out %return.param: @MakeTuple.%tuple.type.loc4_71.2 (%tuple.type.89f) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: @MakeTuple.%pack_type.loc4_47 (%pack_type.443) = name_ref x, %x
// CHECK:STDOUT:     %.loc5_21.1: @MakeTuple.%tuple.type.loc4_71.2 (%tuple.type.89f) = tuple_literal (%x.ref)
// CHECK:STDOUT:     %.loc5_21.2: init @MakeTuple.%tuple.type.loc4_71.2 (%tuple.type.89f) to %return.param = pack_segment_init {
// CHECK:STDOUT:       %.loc5_21.3: Core.IntLiteral = pack_index [symbolic = %.loc4_49.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc5_21.4: Core.IntLiteral = pack_index [symbolic = %.loc4_49.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc5_21.5: %Copy.type = pack_element constants.%T.8c5, %.loc5_21.4 [symbolic = %.loc4_49.2 (constants.%.f39)]
// CHECK:STDOUT:       %as_type.loc5_21.1: type = facet_access_type %.loc5_21.5 [symbolic = %as_type.loc4_49.1 (constants.%as_type.922)]
// CHECK:STDOUT:       %.loc5_21.6: type = converted %.loc5_21.5, %as_type.loc5_21.1 [symbolic = %as_type.loc4_49.1 (constants.%as_type.922)]
// CHECK:STDOUT:       %.loc5_21.7: @MakeTuple.%as_type.loc4_49.1 (%as_type.922) = pack_element %x.ref, %.loc5_21.3
// CHECK:STDOUT:       %.loc5_21.8: Core.IntLiteral = pack_index [symbolic = %.loc4_49.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc5_21.9: %Copy.type = pack_element constants.%T.8c5, %.loc5_21.8 [symbolic = %.loc4_49.2 (constants.%.f39)]
// CHECK:STDOUT:       %as_type.loc5_21.2: type = facet_access_type %.loc5_21.9 [symbolic = %as_type.loc4_49.1 (constants.%as_type.922)]
// CHECK:STDOUT:       %.loc5_21.10: type = converted %.loc5_21.9, %as_type.loc5_21.2 [symbolic = %as_type.loc4_49.1 (constants.%as_type.922)]
// CHECK:STDOUT:       %impl.elem0.loc5_21.1: @MakeTuple.%.loc5_21.13 (%.82b) = impl_witness_access constants.%Copy.lookup_impl_witness.6b8, element0 [symbolic = %impl.elem0.loc5_21.2 (constants.%impl.elem0.f25)]
// CHECK:STDOUT:       %bound_method.loc5_21.1: <bound method> = bound_method %.loc5_21.7, %impl.elem0.loc5_21.1
// CHECK:STDOUT:       %specific_impl_fn.loc5_21.1: <specific function> = specific_impl_function %impl.elem0.loc5_21.1, @Copy.WithSelf.Op(constants.%.f39) [symbolic = %specific_impl_fn.loc5_21.2 (constants.%specific_impl_fn.962)]
// CHECK:STDOUT:       %bound_method.loc5_21.2: <bound method> = bound_method %.loc5_21.7, %specific_impl_fn.loc5_21.1
// CHECK:STDOUT:       %.loc5_21.11: ref @MakeTuple.%as_type.loc4_49.1 (%as_type.922) = pack_element %return.param, %.loc5_21.3
// CHECK:STDOUT:       %Copy.WithSelf.Op.call: init @MakeTuple.%as_type.loc4_49.1 (%as_type.922) to %.loc5_21.11 = call %bound_method.loc5_21.2(%.loc5_21.7)
// CHECK:STDOUT:       %.loc5_21.12: init @MakeTuple.%as_type.loc4_49.1 (%as_type.922) to %.loc5_21.11 = in_place_init %Copy.WithSelf.Op.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc5_22: init @MakeTuple.%tuple.type.loc4_71.2 (%tuple.type.89f) = converted %.loc5_21.1, %.loc5_21.2
// CHECK:STDOUT:     return %.loc5_22 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call() -> out %return.param: %tuple.type.0ea {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %MakeTuple.ref: %MakeTuple.type = name_ref MakeTuple, file.%MakeTuple.decl [concrete = constants.%MakeTuple]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %i64.loc11: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %impl.elem0: %.d0c = impl_witness_access constants.%As.impl_witness.332, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.861]
// CHECK:STDOUT:   %bound_method.loc11_22.1: <bound method> = bound_method %int_1, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.As.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_22.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call: init %i64 = call %bound_method.loc11_22.2(%int_1) [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc11_22.1: %i64 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc11_22.2: %i64 = converted %int_1, %.loc11_22.1 [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %.loc11_22.3: %tuple.type.0ea = pack_literal (%.loc11_22.2, %true)
// CHECK:STDOUT:   %int_2.loc11_34.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc11_34.1: %pack_type.b7f = pack_value (constants.%i64, bool) [concrete = constants.%.7aa]
// CHECK:STDOUT:   %int_2.loc11_34.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc11_34.2: %pack_type.b7f = pack_value (constants.%i64, bool) [concrete = constants.%.7aa]
// CHECK:STDOUT:   %Copy.facet.loc11_34.1: %Copy.type = facet_value constants.%i64, (constants.%Copy.impl_witness.705) [concrete = constants.%Copy.facet.46e]
// CHECK:STDOUT:   %.loc11_34.3: %Copy.type = converted constants.%i64, %Copy.facet.loc11_34.1 [concrete = constants.%Copy.facet.46e]
// CHECK:STDOUT:   %Copy.facet.loc11_34.2: %Copy.type = facet_value bool, (constants.%Copy.impl_witness.d17) [concrete = constants.%Copy.facet.ed3]
// CHECK:STDOUT:   %.loc11_34.4: %Copy.type = converted bool, %Copy.facet.loc11_34.2 [concrete = constants.%Copy.facet.ed3]
// CHECK:STDOUT:   %.loc11_34.5: %pack_type.6fe = pack_value (%.loc11_34.3, %.loc11_34.4) [concrete = constants.%.193]
// CHECK:STDOUT:   %.loc11_34.6: %pack_type.6fe = converted constants.%.7aa, %.loc11_34.5 [concrete = constants.%.193]
// CHECK:STDOUT:   %MakeTuple.specific_fn: <specific function> = specific_function %MakeTuple.ref, @MakeTuple(constants.%int_2, constants.%.193) [concrete = constants.%MakeTuple.specific_fn]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc11_22.4: %pack_type.9df = pack_value (%.loc11_22.2, %true) [concrete = constants.%.4c6]
// CHECK:STDOUT:   %.loc11_22.5: %pack_type.9df = converted %.loc11_22.3, %.loc11_22.4 [concrete = constants.%.4c6]
// CHECK:STDOUT:   %MakeTuple.call: init %tuple.type.0ea to %.loc9_24.1 = call %MakeTuple.specific_fn(%.loc11_22.5)
// CHECK:STDOUT:   return %MakeTuple.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_22.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_22.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @MakeTuple(constants.%arity, constants.%T.8c5) {
// CHECK:STDOUT:   %arity.patt.loc4_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc4_14.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc4_24 => constants.%pack_type.8be
// CHECK:STDOUT:   %pattern_type.loc4_24 => constants.%pattern_type.6b5
// CHECK:STDOUT:   %T.patt.loc4_24.2 => constants.%T.patt.9d6
// CHECK:STDOUT:   %T.loc4_24.1 => constants.%T.8c5
// CHECK:STDOUT:   %.loc4_14.2 => constants.%.30b
// CHECK:STDOUT:   %.loc4_49.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc4_49.2 => constants.%.f39
// CHECK:STDOUT:   %as_type.loc4_49.1 => constants.%as_type.922
// CHECK:STDOUT:   %pack_type.loc4_47 => constants.%pack_type.443
// CHECK:STDOUT:   %pattern_type.loc4_47 => constants.%pattern_type.2bb
// CHECK:STDOUT:   %x.param_patt.loc4_47.2 => constants.%x.param_patt.928
// CHECK:STDOUT:   %x.patt.loc4_47.2 => constants.%x.patt.d54
// CHECK:STDOUT:   %.loc4_37.2 => constants.%.d4c
// CHECK:STDOUT:   %tuple.type.loc4_71.1 => constants.%tuple.type.be8
// CHECK:STDOUT:   %tuple => constants.%tuple.5ab
// CHECK:STDOUT:   %tuple.type.loc4_71.2 => constants.%tuple.type.89f
// CHECK:STDOUT:   %.loc4_71.1 => constants.%.540
// CHECK:STDOUT:   %pattern_type.loc4_71 => constants.%pattern_type.666
// CHECK:STDOUT:   %return.param_patt.loc4_71.2 => constants.%return.param_patt.9d6
// CHECK:STDOUT:   %return.patt.loc4_57.2 => constants.%return.patt.8f2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @MakeTuple(constants.%int_2, constants.%.193) {
// CHECK:STDOUT:   %arity.patt.loc4_14.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc4_14.1 => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc4_24 => constants.%pack_type.6fe
// CHECK:STDOUT:   %pattern_type.loc4_24 => constants.%pattern_type.a57
// CHECK:STDOUT:   %T.patt.loc4_24.2 => constants.%T.patt.6e4
// CHECK:STDOUT:   %T.loc4_24.1 => constants.%.193
// CHECK:STDOUT:   %.loc4_14.2 => constants.%.aa2
// CHECK:STDOUT:   %.loc4_49.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc4_49.2 => constants.%.479
// CHECK:STDOUT:   %as_type.loc4_49.1 => constants.%as_type.48f
// CHECK:STDOUT:   %pack_type.loc4_47 => constants.%pack_type.9df
// CHECK:STDOUT:   %pattern_type.loc4_47 => constants.%pattern_type.394
// CHECK:STDOUT:   %x.param_patt.loc4_47.2 => constants.%x.param_patt.9ea
// CHECK:STDOUT:   %x.patt.loc4_47.2 => constants.%x.patt.716
// CHECK:STDOUT:   %.loc4_37.2 => constants.%.f0a
// CHECK:STDOUT:   %tuple.type.loc4_71.1 => constants.%tuple.type.319
// CHECK:STDOUT:   %tuple => constants.%tuple.50f
// CHECK:STDOUT:   %tuple.type.loc4_71.2 => constants.%tuple.type.0ea
// CHECK:STDOUT:   %.loc4_71.1 => constants.%.7d1
// CHECK:STDOUT:   %pattern_type.loc4_71 => constants.%pattern_type.52a
// CHECK:STDOUT:   %return.param_patt.loc4_71.2 => constants.%return.param_patt.f37
// CHECK:STDOUT:   %return.patt.loc4_57.2 => constants.%return.patt.f10
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc4_47 => constants.%complete_type.19a
// CHECK:STDOUT:   %require_complete.loc4_57 => constants.%complete_type.970
// CHECK:STDOUT:   %require_complete.loc5 => constants.%require_complete.371
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.91f
// CHECK:STDOUT:   %.loc5_21.13 => constants.%.bf7
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.lookup_impl_witness.129
// CHECK:STDOUT:   %impl.elem0.loc5_21.2 => constants.%impl.elem0.6d9
// CHECK:STDOUT:   %specific_impl_fn.loc5_21.2 => constants.%specific_impl_fn.63e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- let.carbon = $let
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Consume.type: type = fn_type @Consume [concrete]
// CHECK:STDOUT:   %Consume: %Consume.type = struct_value () [concrete]
// CHECK:STDOUT:   %Code.type: type = facet_type <@Code> [concrete]
// CHECK:STDOUT:   %Code.assoc_type: type = assoc_entity_type @Code [concrete]
// CHECK:STDOUT:   %assoc0.37d: %Code.assoc_type = assoc_entity element0, @Code.WithSelf.%Code.WithSelf.Get.decl [concrete]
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
// CHECK:STDOUT:   %tuple: %tuple.type.9b8 = tuple_value (%T.202) [symbolic]
// CHECK:STDOUT:   %pack_type.d03: type = pack_type %T.202, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.3de: type = tuple_type (%pack_type.d03) [symbolic]
// CHECK:STDOUT:   %pattern_type.245: type = pattern_type %tuple.type.3de [symbolic]
// CHECK:STDOUT:   %t.param_patt: %pattern_type.245 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt: %pattern_type.245 = wrapper_binding_pattern t, %t.param_patt [symbolic]
// CHECK:STDOUT:   %ForEach.type: type = fn_type @ForEach [concrete]
// CHECK:STDOUT:   %ForEach: %ForEach.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.637: <witness> = require_complete_type %tuple.type.3de [symbolic]
// CHECK:STDOUT:   %as_type: type = facet_access_type %.b9c [symbolic]
// CHECK:STDOUT:   %require_complete.115: <witness> = require_complete_type %pack_type.d03 [symbolic]
// CHECK:STDOUT:   %pattern_type.804: type = pattern_type %pack_type.d03 [symbolic]
// CHECK:STDOUT:   %x.patt.f22: %pattern_type.804 = value_binding_pattern x [symbolic]
// CHECK:STDOUT:   %.e51: %pattern_type.804 = pack_expansion_pattern %x.patt.f22, invalid [symbolic]
// CHECK:STDOUT:   %.181: %pattern_type.245 = tuple_pattern (%.e51) [symbolic]
// CHECK:STDOUT:   %require_complete.2d8: <witness> = require_complete_type %as_type [symbolic]
// CHECK:STDOUT:   %Code.WithSelf.Get.type.cf2: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%.b9c) [symbolic]
// CHECK:STDOUT:   %Code.lookup_impl_witness: <witness> = lookup_impl_witness %.b9c, @Code [symbolic]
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
// CHECK:STDOUT:     %t.param_patt.loc10_31.1: @ForEach.%pattern_type.loc10_31 (%pattern_type.245) = value_param_pattern [symbolic = %t.param_patt.loc10_31.2 (constants.%t.param_patt)]
// CHECK:STDOUT:     %t.patt.loc10_31.1: @ForEach.%pattern_type.loc10_31 (%pattern_type.245) = wrapper_binding_pattern t, %t.param_patt.loc10_31.1 [symbolic = %t.patt.loc10_31.2 (constants.%t.patt)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %arity.loc10_12.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc10_12.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc10_24: type = splice_block %Code.ref [concrete = constants.%Code.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Code.ref: type = name_ref Code, file.%Code.decl [concrete = constants.%Code.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc10_22.2: @ForEach.%pack_type.loc10_22 (%pack_type.86a) = symbolic_binding T, 1 [symbolic = %T.loc10_22.1 (constants.%T.202)]
// CHECK:STDOUT:     %t.param: @ForEach.%tuple.type.loc10_44.2 (%tuple.type.3de) = value_param call_param0
// CHECK:STDOUT:     %.loc10_44.1: type = splice_block %.loc10_44.3 [symbolic = %tuple.type.loc10_44.2 (constants.%tuple.type.3de)] {
// CHECK:STDOUT:       %.loc10_44.2: @ForEach.%tuple.type.loc10_44.1 (%tuple.type.9b8) = tuple_literal (constants.%T.202) [symbolic = %tuple (constants.%tuple)]
// CHECK:STDOUT:       %.loc10_44.3: type = converted %.loc10_44.2, constants.%tuple.type.3de [symbolic = %tuple.type.loc10_44.2 (constants.%tuple.type.3de)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %t: @ForEach.%tuple.type.loc10_44.2 (%tuple.type.3de) = wrapper_binding t, %t.param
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
// CHECK:STDOUT:   %.loc10_38.1: Core.IntLiteral = pack_index [symbolic = %.loc10_38.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc10_38.2: %Code.type = pack_element %T.loc10_22.1, %.loc10_38.1 [symbolic = %.loc10_38.2 (constants.%.b9c)]
// CHECK:STDOUT:   %tuple.type.loc10_44.1: type = tuple_type (%pack_type.loc10_22) [symbolic = %tuple.type.loc10_44.1 (constants.%tuple.type.9b8)]
// CHECK:STDOUT:   %tuple: @ForEach.%tuple.type.loc10_44.1 (%tuple.type.9b8) = tuple_value (%T.loc10_22.1) [symbolic = %tuple (constants.%tuple)]
// CHECK:STDOUT:   %pack_type.loc10_44: type = pack_type %T.loc10_22.1, %arity.loc10_12.1 [symbolic = %pack_type.loc10_44 (constants.%pack_type.d03)]
// CHECK:STDOUT:   %tuple.type.loc10_44.2: type = tuple_type (%pack_type.loc10_44) [symbolic = %tuple.type.loc10_44.2 (constants.%tuple.type.3de)]
// CHECK:STDOUT:   %pattern_type.loc10_31: type = pattern_type %tuple.type.loc10_44.2 [symbolic = %pattern_type.loc10_31 (constants.%pattern_type.245)]
// CHECK:STDOUT:   %t.param_patt.loc10_31.2: @ForEach.%pattern_type.loc10_31 (%pattern_type.245) = value_param_pattern [symbolic = %t.param_patt.loc10_31.2 (constants.%t.param_patt)]
// CHECK:STDOUT:   %t.patt.loc10_31.2: @ForEach.%pattern_type.loc10_31 (%pattern_type.245) = wrapper_binding_pattern t, %t.param_patt.loc10_31.2 [symbolic = %t.patt.loc10_31.2 (constants.%t.patt)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc10: <witness> = require_complete_type %tuple.type.loc10_44.2 [symbolic = %require_complete.loc10 (constants.%require_complete.637)]
// CHECK:STDOUT:   %as_type.loc11_20.2: type = facet_access_type %.loc10_38.2 [symbolic = %as_type.loc11_20.2 (constants.%as_type)]
// CHECK:STDOUT:   %require_complete.loc11: <witness> = require_complete_type %pack_type.loc10_44 [symbolic = %require_complete.loc11 (constants.%require_complete.115)]
// CHECK:STDOUT:   %pattern_type.loc11: type = pattern_type %pack_type.loc10_44 [symbolic = %pattern_type.loc11 (constants.%pattern_type.804)]
// CHECK:STDOUT:   %x.patt.loc11_18.2: @ForEach.%pattern_type.loc11 (%pattern_type.804) = value_binding_pattern x [symbolic = %x.patt.loc11_18.2 (constants.%x.patt.f22)]
// CHECK:STDOUT:   %.loc11_8.9: @ForEach.%pattern_type.loc11 (%pattern_type.804) = pack_expansion_pattern %x.patt.loc11_18.2, invalid [symbolic = %.loc11_8.9 (constants.%.e51)]
// CHECK:STDOUT:   %.loc11_8.10: @ForEach.%pattern_type.loc10_31 (%pattern_type.245) = tuple_pattern (%.loc11_8.9) [symbolic = %.loc11_8.10 (constants.%.181)]
// CHECK:STDOUT:   %require_complete.loc12: <witness> = require_complete_type %as_type.loc11_20.2 [symbolic = %require_complete.loc12 (constants.%require_complete.2d8)]
// CHECK:STDOUT:   %Code.WithSelf.Get.type: type = fn_type @Code.WithSelf.Get, @Code.WithSelf(%.loc10_38.2) [symbolic = %Code.WithSelf.Get.type (constants.%Code.WithSelf.Get.type.cf2)]
// CHECK:STDOUT:   %.loc12_21: type = fn_type_with_self_type %Code.WithSelf.Get.type, %.loc10_38.2 [symbolic = %.loc12_21 (constants.%.073)]
// CHECK:STDOUT:   %Code.lookup_impl_witness: <witness> = lookup_impl_witness %.loc10_38.2, @Code [symbolic = %Code.lookup_impl_witness (constants.%Code.lookup_impl_witness)]
// CHECK:STDOUT:   %impl.elem0.loc12_21.2: @ForEach.%.loc12_21 (%.073) = impl_witness_access %Code.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc12_21.2 (constants.%impl.elem0.326)]
// CHECK:STDOUT:   %specific_impl_fn.loc12_21.2: <specific function> = specific_impl_function %impl.elem0.loc12_21.2, @Code.WithSelf.Get(%.loc10_38.2) [symbolic = %specific_impl_fn.loc12_21.2 (constants.%specific_impl_fn.188)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @ForEach.%tuple.type.loc10_44.2 (%tuple.type.3de)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %t.ref: @ForEach.%tuple.type.loc10_44.2 (%tuple.type.3de) = name_ref t, %t
// CHECK:STDOUT:     %.loc11_8.1: @ForEach.%pack_type.loc10_44 (%pack_type.d03) = pack_expansion_expr %.loc11_8.8 {
// CHECK:STDOUT:       %.loc11_8.4: Core.IntLiteral = pack_index [symbolic = %.loc10_38.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc11_8.5: Core.IntLiteral = pack_index [symbolic = %.loc10_38.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc11_8.6: %Code.type = pack_element constants.%T.202, %.loc11_8.5 [symbolic = %.loc10_38.2 (constants.%.b9c)]
// CHECK:STDOUT:       %as_type.loc11_8: type = facet_access_type %.loc11_8.6 [symbolic = %as_type.loc11_20.2 (constants.%as_type)]
// CHECK:STDOUT:       %.loc11_8.7: type = converted %.loc11_8.6, %as_type.loc11_8 [symbolic = %as_type.loc11_20.2 (constants.%as_type)]
// CHECK:STDOUT:       %.loc11_8.8: @ForEach.%as_type.loc11_20.2 (%as_type) = pack_element %t.ref, %.loc11_8.4
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc11_20.1: type = splice_block %.loc11_20.4 [symbolic = %as_type.loc11_20.2 (constants.%as_type)] {
// CHECK:STDOUT:       %T.ref: @ForEach.%pack_type.loc10_22 (%pack_type.86a) = name_ref T, %T.loc10_22.2 [symbolic = %T.loc10_22.1 (constants.%T.202)]
// CHECK:STDOUT:       %.loc11_20.2: Core.IntLiteral = pack_index [symbolic = %.loc10_38.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc11_20.3: %Code.type = pack_element %T.ref, %.loc11_20.2 [symbolic = %.loc10_38.2 (constants.%.b9c)]
// CHECK:STDOUT:       %as_type.loc11_20.1: type = facet_access_type %.loc11_20.3 [symbolic = %as_type.loc11_20.2 (constants.%as_type)]
// CHECK:STDOUT:       %.loc11_20.4: type = converted %.loc11_20.3, %as_type.loc11_20.1 [symbolic = %as_type.loc11_20.2 (constants.%as_type)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @ForEach.%pack_type.loc10_44 (%pack_type.d03) = wrapper_binding x, %.loc11_8.1
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %x.patt.loc11_18.1: @ForEach.%pattern_type.loc11 (%pattern_type.804) = value_binding_pattern x [symbolic = %x.patt.loc11_18.2 (constants.%x.patt.f22)]
// CHECK:STDOUT:       %.loc11_8.2: @ForEach.%pattern_type.loc11 (%pattern_type.804) = pack_expansion_pattern %x.patt.loc11_18.1, invalid [symbolic = %.loc11_8.9 (constants.%.e51)]
// CHECK:STDOUT:       %.loc11_8.3: @ForEach.%pattern_type.loc10_31 (%pattern_type.245) = tuple_pattern (%.loc11_8.2) [symbolic = %.loc11_8.10 (constants.%.181)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     pack_expansion_statement %arity.loc10_12.2 {
// CHECK:STDOUT:       %Consume.ref: %Consume.type = name_ref Consume, file.%Consume.decl [concrete = constants.%Consume]
// CHECK:STDOUT:       %x.ref: @ForEach.%pack_type.loc10_44 (%pack_type.d03) = name_ref x, %x
// CHECK:STDOUT:       %.loc12_15.1: Core.IntLiteral = pack_index [symbolic = %.loc10_38.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc12_15.2: Core.IntLiteral = pack_index [symbolic = %.loc10_38.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc12_15.3: %Code.type = pack_element constants.%T.202, %.loc12_15.2 [symbolic = %.loc10_38.2 (constants.%.b9c)]
// CHECK:STDOUT:       %as_type.loc12: type = facet_access_type %.loc12_15.3 [symbolic = %as_type.loc11_20.2 (constants.%as_type)]
// CHECK:STDOUT:       %.loc12_15.4: type = converted %.loc12_15.3, %as_type.loc12 [symbolic = %as_type.loc11_20.2 (constants.%as_type)]
// CHECK:STDOUT:       %.loc12_15.5: @ForEach.%as_type.loc11_20.2 (%as_type) = pack_element %x.ref, %.loc12_15.1
// CHECK:STDOUT:       %Get.ref: %Code.assoc_type = name_ref Get, @Code.WithSelf.%assoc0 [concrete = constants.%assoc0.37d]
// CHECK:STDOUT:       %impl.elem0.loc12_21.1: @ForEach.%.loc12_21 (%.073) = impl_witness_access constants.%Code.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc12_21.2 (constants.%impl.elem0.326)]
// CHECK:STDOUT:       %bound_method.loc12_21: <bound method> = bound_method %.loc12_15.5, %impl.elem0.loc12_21.1
// CHECK:STDOUT:       %specific_impl_fn.loc12_21.1: <specific function> = specific_impl_function %impl.elem0.loc12_21.1, @Code.WithSelf.Get(constants.%.b9c) [symbolic = %specific_impl_fn.loc12_21.2 (constants.%specific_impl_fn.188)]
// CHECK:STDOUT:       %bound_method.loc12_26: <bound method> = bound_method %.loc12_15.5, %specific_impl_fn.loc12_21.1
// CHECK:STDOUT:       %Code.WithSelf.Get.call: init %i64 = call %bound_method.loc12_26(%.loc12_15.5)
// CHECK:STDOUT:       %.loc12_26.1: %i64 = value_of_initializer %Code.WithSelf.Get.call
// CHECK:STDOUT:       %.loc12_26.2: %i64 = converted %Code.WithSelf.Get.call, %.loc12_26.1
// CHECK:STDOUT:       %Consume.call: init %empty_tuple.type = call %Consume.ref(%.loc12_26.2)
// CHECK:STDOUT:     }
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_26.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_26.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_27(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ForEach(constants.%arity, constants.%T.202) {
// CHECK:STDOUT:   %arity.patt.loc10_12.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc10_12.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc10_22 => constants.%pack_type.86a
// CHECK:STDOUT:   %pattern_type.loc10_22 => constants.%pattern_type.493
// CHECK:STDOUT:   %T.patt.loc10_22.2 => constants.%T.patt.a6b
// CHECK:STDOUT:   %T.loc10_22.1 => constants.%T.202
// CHECK:STDOUT:   %.loc10_12.2 => constants.%.75c
// CHECK:STDOUT:   %.loc10_38.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc10_38.2 => constants.%.b9c
// CHECK:STDOUT:   %tuple.type.loc10_44.1 => constants.%tuple.type.9b8
// CHECK:STDOUT:   %tuple => constants.%tuple
// CHECK:STDOUT:   %pack_type.loc10_44 => constants.%pack_type.d03
// CHECK:STDOUT:   %tuple.type.loc10_44.2 => constants.%tuple.type.3de
// CHECK:STDOUT:   %pattern_type.loc10_31 => constants.%pattern_type.245
// CHECK:STDOUT:   %t.param_patt.loc10_31.2 => constants.%t.param_patt
// CHECK:STDOUT:   %t.patt.loc10_31.2 => constants.%t.patt
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- tuple_value.carbon = $tuple_value
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.601: type = pack_type type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.8bd: type = pattern_type %pack_type.601 [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %Take.type: type = fn_type @Take [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Take: %Take.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.patt.ad8: %pattern_type.8bd = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.730: %pack_type.601 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.994aca.2: %pattern_type.8bd = pack_expansion_pattern %T.patt.ad8, %arity.patt [symbolic]
// CHECK:STDOUT:   %.3fbb19.2: type = pack_element %T.730, %.4ee [symbolic]
// CHECK:STDOUT:   %pack_type.fb256c.2: type = pack_type %T.730, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.e72: type = pattern_type %pack_type.fb256c.2 [symbolic]
// CHECK:STDOUT:   %x.param_patt: %pattern_type.e72 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt: %pattern_type.e72 = wrapper_binding_pattern x, %x.param_patt [symbolic]
// CHECK:STDOUT:   %.410: %pattern_type.e72 = pack_expansion_pattern %x.patt, invalid [symbolic]
// CHECK:STDOUT:   %Pass.type: type = fn_type @Pass [concrete]
// CHECK:STDOUT:   %Pass: %Pass.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.646: <witness> = require_complete_type %pack_type.fb256c.2 [symbolic]
// CHECK:STDOUT:   %tuple.type.3286c7.2: type = tuple_type (%pack_type.fb256c.2) [symbolic]
// CHECK:STDOUT:   %Take.specific_fn: <specific function> = specific_function %Take, @Take(%arity, %T.730) [symbolic]
// CHECK:STDOUT:   %require_complete.464a9b.2: <witness> = require_complete_type %tuple.type.3286c7.2 [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Pass.decl: %Pass.type = fn_decl @Pass [concrete = constants.%Pass] {
// CHECK:STDOUT:     %arity.patt.loc6_9.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc6_9.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc6_19.1: @Pass.%pattern_type.loc6_19 (%pattern_type.8bd) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc6_19.2 (constants.%T.patt.ad8)]
// CHECK:STDOUT:     %.loc6_9.1: @Pass.%pattern_type.loc6_19 (%pattern_type.8bd) = pack_expansion_pattern %T.patt.loc6_19.1, %arity.patt.loc6_9.1 [symbolic = %.loc6_9.2 (constants.%.994aca.2)]
// CHECK:STDOUT:     %x.param_patt.loc6_37.1: @Pass.%pattern_type.loc6_37 (%pattern_type.e72) = value_param_pattern [symbolic = %x.param_patt.loc6_37.2 (constants.%x.param_patt)]
// CHECK:STDOUT:     %x.patt.loc6_37.1: @Pass.%pattern_type.loc6_37 (%pattern_type.e72) = wrapper_binding_pattern x, %x.param_patt.loc6_37.1 [symbolic = %x.patt.loc6_37.2 (constants.%x.patt)]
// CHECK:STDOUT:     %.loc6_27.1: @Pass.%pattern_type.loc6_37 (%pattern_type.e72) = pack_expansion_pattern %x.patt.loc6_37.1, invalid [symbolic = %.loc6_27.2 (constants.%.410)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %arity.loc6_9.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc6_9.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc6_21.1: type = splice_block %.loc6_21.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc6_21.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc6_19.2: @Pass.%pack_type.loc6_19 (%pack_type.601) = symbolic_binding T, 1 [symbolic = %T.loc6_19.1 (constants.%T.730)]
// CHECK:STDOUT:     %x.param: @Pass.%pack_type.loc6_37 (%pack_type.fb256c.2) = value_param call_param0
// CHECK:STDOUT:     %.loc6_39.3: type = splice_block %.loc6_39.5 [symbolic = %.loc6_39.2 (constants.%.3fbb19.2)] {
// CHECK:STDOUT:       %T.ref: @Pass.%pack_type.loc6_19 (%pack_type.601) = name_ref T, %T.loc6_19.2 [symbolic = %T.loc6_19.1 (constants.%T.730)]
// CHECK:STDOUT:       %.loc6_39.4: Core.IntLiteral = pack_index [symbolic = %.loc6_39.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc6_39.5: type = pack_element %T.ref, %.loc6_39.4 [symbolic = %.loc6_39.2 (constants.%.3fbb19.2)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @Pass.%pack_type.loc6_37 (%pack_type.fb256c.2) = wrapper_binding x, %x.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Pass(%arity.loc6_9.2: Core.IntLiteral, %T.loc6_19.2: @Pass.%pack_type.loc6_19 (%pack_type.601)) {
// CHECK:STDOUT:   %arity.patt.loc6_9.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc6_9.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc6_9.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc6_9.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc6_19: type = pack_type type, %arity.loc6_9.1 [symbolic = %pack_type.loc6_19 (constants.%pack_type.601)]
// CHECK:STDOUT:   %pattern_type.loc6_19: type = pattern_type %pack_type.loc6_19 [symbolic = %pattern_type.loc6_19 (constants.%pattern_type.8bd)]
// CHECK:STDOUT:   %T.patt.loc6_19.2: @Pass.%pattern_type.loc6_19 (%pattern_type.8bd) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc6_19.2 (constants.%T.patt.ad8)]
// CHECK:STDOUT:   %T.loc6_19.1: @Pass.%pack_type.loc6_19 (%pack_type.601) = symbolic_binding T, 1 [symbolic = %T.loc6_19.1 (constants.%T.730)]
// CHECK:STDOUT:   %.loc6_9.2: @Pass.%pattern_type.loc6_19 (%pattern_type.8bd) = pack_expansion_pattern %T.patt.loc6_19.2, %arity.patt.loc6_9.2 [symbolic = %.loc6_9.2 (constants.%.994aca.2)]
// CHECK:STDOUT:   %.loc6_39.1: Core.IntLiteral = pack_index [symbolic = %.loc6_39.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc6_39.2: type = pack_element %T.loc6_19.1, %.loc6_39.1 [symbolic = %.loc6_39.2 (constants.%.3fbb19.2)]
// CHECK:STDOUT:   %pack_type.loc6_37: type = pack_type %T.loc6_19.1, %arity.loc6_9.1 [symbolic = %pack_type.loc6_37 (constants.%pack_type.fb256c.2)]
// CHECK:STDOUT:   %pattern_type.loc6_37: type = pattern_type %pack_type.loc6_37 [symbolic = %pattern_type.loc6_37 (constants.%pattern_type.e72)]
// CHECK:STDOUT:   %x.param_patt.loc6_37.2: @Pass.%pattern_type.loc6_37 (%pattern_type.e72) = value_param_pattern [symbolic = %x.param_patt.loc6_37.2 (constants.%x.param_patt)]
// CHECK:STDOUT:   %x.patt.loc6_37.2: @Pass.%pattern_type.loc6_37 (%pattern_type.e72) = wrapper_binding_pattern x, %x.param_patt.loc6_37.2 [symbolic = %x.patt.loc6_37.2 (constants.%x.patt)]
// CHECK:STDOUT:   %.loc6_27.2: @Pass.%pattern_type.loc6_37 (%pattern_type.e72) = pack_expansion_pattern %x.patt.loc6_37.2, invalid [symbolic = %.loc6_27.2 (constants.%.410)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc6: <witness> = require_complete_type %pack_type.loc6_37 [symbolic = %require_complete.loc6 (constants.%require_complete.646)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%pack_type.loc6_37) [symbolic = %tuple.type (constants.%tuple.type.3286c7.2)]
// CHECK:STDOUT:   %Take.specific_fn.loc7_3.2: <specific function> = specific_function constants.%Take, @Take(%arity.loc6_9.1, %T.loc6_19.1) [symbolic = %Take.specific_fn.loc7_3.2 (constants.%Take.specific_fn)]
// CHECK:STDOUT:   %require_complete.loc7: <witness> = require_complete_type %tuple.type [symbolic = %require_complete.loc7 (constants.%require_complete.464a9b.2)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @Pass.%pack_type.loc6_37 (%pack_type.fb256c.2)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Take.ref: %Take.type = name_ref Take, file.%Take.decl [concrete = constants.%Take]
// CHECK:STDOUT:     %x.ref: @Pass.%pack_type.loc6_37 (%pack_type.fb256c.2) = name_ref x, %x
// CHECK:STDOUT:     %.loc7_19.1: @Pass.%tuple.type (%tuple.type.3286c7.2) = tuple_literal (%x.ref)
// CHECK:STDOUT:     %Take.specific_fn.loc7_3.1: <specific function> = specific_function %Take.ref, @Take(constants.%arity, constants.%T.730) [symbolic = %Take.specific_fn.loc7_3.2 (constants.%Take.specific_fn)]
// CHECK:STDOUT:     %tuple: @Pass.%tuple.type (%tuple.type.3286c7.2) = tuple_value (%x.ref)
// CHECK:STDOUT:     %.loc7_19.2: @Pass.%tuple.type (%tuple.type.3286c7.2) = converted %.loc7_19.1, %tuple
// CHECK:STDOUT:     %Take.call: init %empty_tuple.type = call %Take.specific_fn.loc7_3.1(%.loc7_19.2)
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Pass(constants.%arity, constants.%T.730) {
// CHECK:STDOUT:   %arity.patt.loc6_9.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc6_9.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc6_19 => constants.%pack_type.601
// CHECK:STDOUT:   %pattern_type.loc6_19 => constants.%pattern_type.8bd
// CHECK:STDOUT:   %T.patt.loc6_19.2 => constants.%T.patt.ad8
// CHECK:STDOUT:   %T.loc6_19.1 => constants.%T.730
// CHECK:STDOUT:   %.loc6_9.2 => constants.%.994aca.2
// CHECK:STDOUT:   %.loc6_39.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc6_39.2 => constants.%.3fbb19.2
// CHECK:STDOUT:   %pack_type.loc6_37 => constants.%pack_type.fb256c.2
// CHECK:STDOUT:   %pattern_type.loc6_37 => constants.%pattern_type.e72
// CHECK:STDOUT:   %x.param_patt.loc6_37.2 => constants.%x.param_patt
// CHECK:STDOUT:   %x.patt.loc6_37.2 => constants.%x.patt
// CHECK:STDOUT:   %.loc6_27.2 => constants.%.410
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- elements_around_segment.carbon = $elements_around_segment
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %As.type.19e: type = facet_type <@As, @As(%i64)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.465: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.34c: %Core.IntLiteral.as.As.impl.Convert.type.465 = struct_value () [symbolic]
// CHECK:STDOUT:   %As.impl_witness.332: <witness> = impl_witness imports.%As.impl_witness_table.8db, @Core.IntLiteral.as.As.impl(%int_64) [concrete]
// CHECK:STDOUT:   %As.facet.08f: %As.type.19e = facet_value Core.IntLiteral, (%As.impl_witness.332) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.3f5: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%i64, %As.facet.08f) [concrete]
// CHECK:STDOUT:   %.d0c: type = fn_type_with_self_type %As.WithSelf.Convert.type.3f5, %As.facet.08f [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.d9d: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.861: %Core.IntLiteral.as.As.impl.Convert.type.d9d = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound.44d: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.As.impl.Convert.861 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.specific_fn.21e: <specific function> = specific_function %Core.IntLiteral.as.As.impl.Convert.861, @Core.IntLiteral.as.As.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method.77c: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.As.impl.Convert.specific_fn.21e [concrete]
// CHECK:STDOUT:   %int_1.836: %i64 = int_value 1 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %As.type.f78: type = facet_type <@As, @As(%i32)> [concrete]
// CHECK:STDOUT:   %As.impl_witness.80f: <witness> = impl_witness imports.%As.impl_witness_table.8db, @Core.IntLiteral.as.As.impl(%int_32) [concrete]
// CHECK:STDOUT:   %As.facet.442: %As.type.f78 = facet_value Core.IntLiteral, (%As.impl_witness.80f) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.8a5: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%i32, %As.facet.442) [concrete]
// CHECK:STDOUT:   %.70d: type = fn_type_with_self_type %As.WithSelf.Convert.type.8a5, %As.facet.442 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.feb: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.4c9: %Core.IntLiteral.as.As.impl.Convert.type.feb = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound.987: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.As.impl.Convert.4c9 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.specific_fn.bf5: <specific function> = specific_function %Core.IntLiteral.as.As.impl.Convert.4c9, @Core.IntLiteral.as.As.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.d1d: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.As.impl.Convert.specific_fn.bf5 [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %tuple.type.639: type = tuple_type (%i64, %i32, bool, bool) [concrete]
// CHECK:STDOUT:   %tuple.840: %tuple.type.639 = tuple_value (%int_1.836, %int_2.2e0, %false, %true) [concrete]
// CHECK:STDOUT:   %pack_type.b7f: type = pack_type type, %int_2.ecc [concrete]
// CHECK:STDOUT:   %.c87: %pack_type.b7f = pack_value (%i32, bool) [concrete]
// CHECK:STDOUT:   %F.specific_fn.d1b: <specific function> = specific_function %F, @F(%int_2.ecc, %.c87) [concrete]
// CHECK:STDOUT:   %tuple.type.0ea: type = tuple_type (%i64, bool) [concrete]
// CHECK:STDOUT:   %tuple.053: %tuple.type.0ea = tuple_value (%int_1.836, %true) [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %pack_type.258: type = pack_type type, %int_0 [concrete]
// CHECK:STDOUT:   %.942: %pack_type.258 = pack_value () [concrete]
// CHECK:STDOUT:   %F.specific_fn.8cb: <specific function> = specific_function %F, @F(%int_0, %.942) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.b99: @Core.IntLiteral.as.As.impl.%Core.IntLiteral.as.As.impl.Convert.type (%Core.IntLiteral.as.As.impl.Convert.type.465) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.As.impl.%Core.IntLiteral.as.As.impl.Convert (constants.%Core.IntLiteral.as.As.impl.Convert.34c)]
// CHECK:STDOUT:   %As.impl_witness_table.8db = impl_witness_table (%Core.import_ref.b99), @Core.IntLiteral.as.As.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref.loc7: %F.type = name_ref F, file.%F.decl [concrete = constants.%F]
// CHECK:STDOUT:   %int_1.loc7: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %i64.loc7: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %impl.elem0.loc7_8: %.d0c = impl_witness_access constants.%As.impl_witness.332, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.861]
// CHECK:STDOUT:   %bound_method.loc7_8.1: <bound method> = bound_method %int_1.loc7, %impl.elem0.loc7_8 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound.44d]
// CHECK:STDOUT:   %specific_fn.loc7_8: <specific function> = specific_function %impl.elem0.loc7_8, @Core.IntLiteral.as.As.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn.21e]
// CHECK:STDOUT:   %bound_method.loc7_8.2: <bound method> = bound_method %int_1.loc7, %specific_fn.loc7_8 [concrete = constants.%bound_method.77c]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call.loc7_8: init %i64 = call %bound_method.loc7_8.2(%int_1.loc7) [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc7_8.1: %i64 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call.loc7_8 [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc7_8.2: %i64 = converted %int_1.loc7, %.loc7_8.1 [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %int_2.loc7_16: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %impl.elem0.loc7_18: %.70d = impl_witness_access constants.%As.impl_witness.80f, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.4c9]
// CHECK:STDOUT:   %bound_method.loc7_18.1: <bound method> = bound_method %int_2.loc7_16, %impl.elem0.loc7_18 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound.987]
// CHECK:STDOUT:   %specific_fn.loc7_18: <specific function> = specific_function %impl.elem0.loc7_18, @Core.IntLiteral.as.As.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn.bf5]
// CHECK:STDOUT:   %bound_method.loc7_18.2: <bound method> = bound_method %int_2.loc7_16, %specific_fn.loc7_18 [concrete = constants.%bound_method.d1d]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call.loc7_18: init %i32 = call %bound_method.loc7_18.2(%int_2.loc7_16) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc7_18.1: %i32 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call.loc7_18 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc7_18.2: %i32 = converted %int_2.loc7_16, %.loc7_18.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   %true.loc7: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %.loc7_37.1: %tuple.type.639 = tuple_literal (%.loc7_8.2, %.loc7_18.2, %false, %true.loc7) [concrete = constants.%tuple.840]
// CHECK:STDOUT:   %int_2.loc7_38.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc7_38.1: %pack_type.b7f = pack_value (constants.%i32, bool) [concrete = constants.%.c87]
// CHECK:STDOUT:   %int_2.loc7_38.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc7_38.2: %pack_type.b7f = pack_value (constants.%i32, bool) [concrete = constants.%.c87]
// CHECK:STDOUT:   %F.specific_fn.loc7: <specific function> = specific_function %F.ref.loc7, @F(constants.%int_2.ecc, constants.%.c87) [concrete = constants.%F.specific_fn.d1b]
// CHECK:STDOUT:   %tuple.loc7: %tuple.type.639 = tuple_value (%.loc7_8.2, %.loc7_18.2, %false, %true.loc7) [concrete = constants.%tuple.840]
// CHECK:STDOUT:   %.loc7_37.2: %tuple.type.639 = converted %.loc7_37.1, %tuple.loc7 [concrete = constants.%tuple.840]
// CHECK:STDOUT:   %F.call.loc7: init %empty_tuple.type = call %F.specific_fn.loc7(%.loc7_37.2)
// CHECK:STDOUT:   %F.ref.loc8: %F.type = name_ref F, file.%F.decl [concrete = constants.%F]
// CHECK:STDOUT:   %int_1.loc8: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %i64.loc8: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %impl.elem0.loc8: %.d0c = impl_witness_access constants.%As.impl_witness.332, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.861]
// CHECK:STDOUT:   %bound_method.loc8_8.1: <bound method> = bound_method %int_1.loc8, %impl.elem0.loc8 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound.44d]
// CHECK:STDOUT:   %specific_fn.loc8: <specific function> = specific_function %impl.elem0.loc8, @Core.IntLiteral.as.As.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn.21e]
// CHECK:STDOUT:   %bound_method.loc8_8.2: <bound method> = bound_method %int_1.loc8, %specific_fn.loc8 [concrete = constants.%bound_method.77c]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call.loc8: init %i64 = call %bound_method.loc8_8.2(%int_1.loc8) [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc8_8.1: %i64 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call.loc8 [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc8_8.2: %i64 = converted %int_1.loc8, %.loc8_8.1 [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %true.loc8: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %.loc8_20.1: %tuple.type.0ea = tuple_literal (%.loc8_8.2, %true.loc8) [concrete = constants.%tuple.053]
// CHECK:STDOUT:   %int_0.loc8_21.1: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc8_21.1: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %int_0.loc8_21.2: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc8_21.2: %pack_type.258 = pack_value () [concrete = constants.%.942]
// CHECK:STDOUT:   %F.specific_fn.loc8: <specific function> = specific_function %F.ref.loc8, @F(constants.%int_0, constants.%.942) [concrete = constants.%F.specific_fn.8cb]
// CHECK:STDOUT:   %tuple.loc8: %tuple.type.0ea = tuple_value (%.loc8_8.2, %true.loc8) [concrete = constants.%tuple.053]
// CHECK:STDOUT:   %.loc8_20.2: %tuple.type.0ea = converted %.loc8_20.1, %tuple.loc8 [concrete = constants.%tuple.053]
// CHECK:STDOUT:   %F.call.loc8: init %empty_tuple.type = call %F.specific_fn.loc8(%.loc8_20.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_8.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_8.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_18.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_18.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_38(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- index_before_segment.carbon = $index_before_segment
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
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.3fb: type = pack_element %T.730, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.1b7: type = tuple_type (type, %pack_type.601) [symbolic]
// CHECK:STDOUT:   %tuple.9b0: %tuple.type.1b7 = tuple_value (%i64, %T.730) [symbolic]
// CHECK:STDOUT:   %pack_type.fb2: type = pack_type %T.730, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.6c8: type = tuple_type (%i64, %pack_type.fb2) [symbolic]
// CHECK:STDOUT:   %pattern_type.e9c: type = pattern_type %tuple.type.6c8 [symbolic]
// CHECK:STDOUT:   %t.param_patt: %pattern_type.e9c = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt: %pattern_type.e9c = wrapper_binding_pattern t, %t.param_patt [symbolic]
// CHECK:STDOUT:   %.baa: Core.Form = init_form %i64 [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %return.param_patt.e00: %pattern_type.c0e = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.e8c: %pattern_type.c0e = return_slot_pattern %return.param_patt.e00, %i64 [concrete]
// CHECK:STDOUT:   %First.type: type = fn_type @First [concrete]
// CHECK:STDOUT:   %First: %First.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.4fb: <witness> = require_complete_type %tuple.type.6c8 [symbolic]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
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
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %First.decl: %First.type = fn_decl @First [concrete = constants.%First] {
// CHECK:STDOUT:     %arity.patt.loc4_10.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc4_10.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc4_20.1: @First.%pattern_type.loc4_20 (%pattern_type.8bd) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc4_20.2 (constants.%T.patt.ad8)]
// CHECK:STDOUT:     %.loc4_10.1: @First.%pattern_type.loc4_20 (%pattern_type.8bd) = pack_expansion_pattern %T.patt.loc4_20.1, %arity.patt.loc4_10.1 [symbolic = %.loc4_10.2 (constants.%.994)]
// CHECK:STDOUT:     %t.param_patt.loc4_29.1: @First.%pattern_type.loc4_29 (%pattern_type.e9c) = value_param_pattern [symbolic = %t.param_patt.loc4_29.2 (constants.%t.param_patt)]
// CHECK:STDOUT:     %t.patt.loc4_29.1: @First.%pattern_type.loc4_29 (%pattern_type.e9c) = wrapper_binding_pattern t, %t.param_patt.loc4_29.1 [symbolic = %t.patt.loc4_29.2 (constants.%t.patt)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:     %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64.loc4_53 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i64.loc4_53: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %.loc4_53: Core.Form = init_form %i64.loc4_53 [concrete = constants.%.baa]
// CHECK:STDOUT:     %arity.loc4_10.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc4_10.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc4_22.1: type = splice_block %.loc4_22.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc4_22.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc4_20.2: @First.%pack_type.loc4_20 (%pack_type.601) = symbolic_binding T, 1 [symbolic = %T.loc4_20.1 (constants.%T.730)]
// CHECK:STDOUT:     %t.param: @First.%tuple.type.loc4_47.2 (%tuple.type.6c8) = value_param call_param0
// CHECK:STDOUT:     %.loc4_47.1: type = splice_block %.loc4_47.3 [symbolic = %tuple.type.loc4_47.2 (constants.%tuple.type.6c8)] {
// CHECK:STDOUT:       %i64.loc4_32: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %.loc4_47.2: @First.%tuple.type.loc4_47.1 (%tuple.type.1b7) = tuple_literal (%i64.loc4_32, constants.%T.730) [symbolic = %tuple (constants.%tuple.9b0)]
// CHECK:STDOUT:       %.loc4_47.3: type = converted %.loc4_47.2, constants.%tuple.type.6c8 [symbolic = %tuple.type.loc4_47.2 (constants.%tuple.type.6c8)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %t: @First.%tuple.type.loc4_47.2 (%tuple.type.6c8) = wrapper_binding t, %t.param
// CHECK:STDOUT:     %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @First(%arity.loc4_10.2: Core.IntLiteral, %T.loc4_20.2: @First.%pack_type.loc4_20 (%pack_type.601)) {
// CHECK:STDOUT:   %arity.patt.loc4_10.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc4_10.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc4_10.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc4_10.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc4_20: type = pack_type type, %arity.loc4_10.1 [symbolic = %pack_type.loc4_20 (constants.%pack_type.601)]
// CHECK:STDOUT:   %pattern_type.loc4_20: type = pattern_type %pack_type.loc4_20 [symbolic = %pattern_type.loc4_20 (constants.%pattern_type.8bd)]
// CHECK:STDOUT:   %T.patt.loc4_20.2: @First.%pattern_type.loc4_20 (%pattern_type.8bd) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc4_20.2 (constants.%T.patt.ad8)]
// CHECK:STDOUT:   %T.loc4_20.1: @First.%pack_type.loc4_20 (%pack_type.601) = symbolic_binding T, 1 [symbolic = %T.loc4_20.1 (constants.%T.730)]
// CHECK:STDOUT:   %.loc4_10.2: @First.%pattern_type.loc4_20 (%pattern_type.8bd) = pack_expansion_pattern %T.patt.loc4_20.2, %arity.patt.loc4_10.2 [symbolic = %.loc4_10.2 (constants.%.994)]
// CHECK:STDOUT:   %.loc4_41.1: Core.IntLiteral = pack_index [symbolic = %.loc4_41.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc4_41.2: type = pack_element %T.loc4_20.1, %.loc4_41.1 [symbolic = %.loc4_41.2 (constants.%.3fb)]
// CHECK:STDOUT:   %tuple.type.loc4_47.1: type = tuple_type (type, %pack_type.loc4_20) [symbolic = %tuple.type.loc4_47.1 (constants.%tuple.type.1b7)]
// CHECK:STDOUT:   %tuple: @First.%tuple.type.loc4_47.1 (%tuple.type.1b7) = tuple_value (constants.%i64, %T.loc4_20.1) [symbolic = %tuple (constants.%tuple.9b0)]
// CHECK:STDOUT:   %pack_type.loc4_47: type = pack_type %T.loc4_20.1, %arity.loc4_10.1 [symbolic = %pack_type.loc4_47 (constants.%pack_type.fb2)]
// CHECK:STDOUT:   %tuple.type.loc4_47.2: type = tuple_type (constants.%i64, %pack_type.loc4_47) [symbolic = %tuple.type.loc4_47.2 (constants.%tuple.type.6c8)]
// CHECK:STDOUT:   %pattern_type.loc4_29: type = pattern_type %tuple.type.loc4_47.2 [symbolic = %pattern_type.loc4_29 (constants.%pattern_type.e9c)]
// CHECK:STDOUT:   %t.param_patt.loc4_29.2: @First.%pattern_type.loc4_29 (%pattern_type.e9c) = value_param_pattern [symbolic = %t.param_patt.loc4_29.2 (constants.%t.param_patt)]
// CHECK:STDOUT:   %t.patt.loc4_29.2: @First.%pattern_type.loc4_29 (%pattern_type.e9c) = wrapper_binding_pattern t, %t.param_patt.loc4_29.2 [symbolic = %t.patt.loc4_29.2 (constants.%t.patt)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type.loc4_47.2 [symbolic = %require_complete (constants.%require_complete.4fb)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @First.%tuple.type.loc4_47.2 (%tuple.type.6c8)) -> out %return.param: %i64 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %t.ref: @First.%tuple.type.loc4_47.2 (%tuple.type.6c8) = name_ref t, %t
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:     %tuple.elem0: %i64 = tuple_access %t.ref, element0
// CHECK:STDOUT:     %impl.elem0: %.85d = impl_witness_access constants.%Copy.impl_witness.705, element0 [concrete = constants.%Int.as.Copy.impl.Op.7f0]
// CHECK:STDOUT:     %bound_method.loc5_11.1: <bound method> = bound_method %tuple.elem0, %impl.elem0
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_64) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc5_11.2: <bound method> = bound_method %tuple.elem0, %specific_fn
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i64 = call %bound_method.loc5_11.2(%tuple.elem0)
// CHECK:STDOUT:     return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @First(constants.%arity, constants.%T.730) {
// CHECK:STDOUT:   %arity.patt.loc4_10.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc4_10.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc4_20 => constants.%pack_type.601
// CHECK:STDOUT:   %pattern_type.loc4_20 => constants.%pattern_type.8bd
// CHECK:STDOUT:   %T.patt.loc4_20.2 => constants.%T.patt.ad8
// CHECK:STDOUT:   %T.loc4_20.1 => constants.%T.730
// CHECK:STDOUT:   %.loc4_10.2 => constants.%.994
// CHECK:STDOUT:   %.loc4_41.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc4_41.2 => constants.%.3fb
// CHECK:STDOUT:   %tuple.type.loc4_47.1 => constants.%tuple.type.1b7
// CHECK:STDOUT:   %tuple => constants.%tuple.9b0
// CHECK:STDOUT:   %pack_type.loc4_47 => constants.%pack_type.fb2
// CHECK:STDOUT:   %tuple.type.loc4_47.2 => constants.%tuple.type.6c8
// CHECK:STDOUT:   %pattern_type.loc4_29 => constants.%pattern_type.e9c
// CHECK:STDOUT:   %t.param_patt.loc4_29.2 => constants.%t.param_patt
// CHECK:STDOUT:   %t.patt.loc4_29.2 => constants.%t.patt
// CHECK:STDOUT: }
// CHECK:STDOUT:
