// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/variadics/prelude_tuple_impls.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/variadics/prelude_tuple_impls.carbon

// --- copy.carbon
library "[[@TEST_NAME]]";

fn Dup[T: Core.Copy](x: T) -> T { return x.(Core.Copy.Op)(); }

fn Call() -> (i32, i32, i32, i32) {
  //@dump-sem-ir-begin
  return Dup((1 as i32, 2 as i32, 3 as i32, 4 as i32));
  //@dump-sem-ir-end
}

// --- eq.carbon
library "[[@TEST_NAME]]";

fn Call(a: (i32, i64), b: (i32, i64)) -> bool {
  //@dump-sem-ir-begin
  return a == b;
  //@dump-sem-ir-end
}

// --- ordered.carbon
library "[[@TEST_NAME]]";

fn Call(a: (i32, i64), b: (i32, i64)) -> bool {
  //@dump-sem-ir-begin
  return a < b;
  //@dump-sem-ir-end
}

// --- generic_elements.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Dup[T: Core.Copy](x: T) -> (T, T) {
  let p: (T, T) = (x, x);
  return p.(Core.Copy.Op)();
}

fn Same[T: Core.Eq](a: (T, T), b: (T, T)) -> bool {
  return a == b;
}

fn Before[T: Core.Ordered, U: Core.Ordered](a: (T, U), b: (T, U)) -> bool {
  return a < b;
}
//@dump-sem-ir-end

// --- eq_wider_facet.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Same[... each T: Core.Eq & Core.Copy](a: (... each T), b: (... each T))
    -> bool {
  return a == b;
}
//@dump-sem-ir-end

fn Call(a: (i32, bool), b: (i32, bool)) -> bool {
  return Same(a, b);
}

// --- forward_wider_facet.carbon
library "[[@TEST_NAME]]";

fn TakeTuple[... each U: Core.Copy](unused u: (... each U)) {}
fn TakeTypes[... each U: type](unused u: (... each U)) {}
fn TakeOne[U: Core.Copy](unused u: U) {}

//@dump-sem-ir-begin
fn TakePack[... each U: Core.Copy](... unused each u: each U) {}

fn ForwardTuple[... each T: Core.Copy & Core.Destroy](t: (... each T)) {
  TakeTuple(t);
  TakeTypes(t);
  TakeOne(t);
}

fn ForwardPack[... each T: Core.Copy & Core.Destroy](... each x: each T) {
  TakePack(... each x);
}
//@dump-sem-ir-end

fn Call() {
  ForwardTuple((1 as i32, true));
  ForwardPack(2 as i32, false);
}

// --- import_forward_wider_facet_lib.carbon
library "[[@TEST_NAME]]";

fn G[... each U: Core.Copy](u: (... each U)) -> (... each U) { return u; }

fn F[... each T: Core.Copy & Core.Destroy](t: (... each T)) -> (... each T) {
  return G(t);
}

// --- import_forward_wider_facet.carbon
library "[[@TEST_NAME]]";

import library "import_forward_wider_facet_lib";

//@dump-sem-ir-begin
fn Concrete() -> (i32, bool) {
  return F((1 as i32, true));
}

fn Generic[... each T: Core.Copy & Core.Destroy & Core.Eq](t: (... each T))
    -> (... each T) {
  return F(t);
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- copy.carbon = $copy.2
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Dup.type: type = fn_type @Dup [concrete]
// CHECK:STDOUT:   %Dup: %Dup.type = struct_value () [concrete]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.dee: type = pack_type %Copy.type, %arity [symbolic]
// CHECK:STDOUT:   %T.49b: %pack_type.dee = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Copy.impl.Op.type.444: type = fn_type @tuple.type.as.Copy.impl.Op, @tuple.type.as.Copy.impl(%arity, %T.49b) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Copy.impl.Op.433: %tuple.type.as.Copy.impl.Op.type.444 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.022: type = tuple_type (%i32, %i32, %i32, %i32) [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %As.type.b93: type = facet_type <@As, @As(%i32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.396: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.753(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.84a: %Core.IntLiteral.as.As.impl.Convert.type.396 = struct_value () [symbolic]
// CHECK:STDOUT:   %As.impl_witness.e09: <witness> = impl_witness imports.%As.impl_witness_table.1c2, @Core.IntLiteral.as.As.impl.753(%int_32) [concrete]
// CHECK:STDOUT:   %As.facet: %As.type.b93 = facet_value Core.IntLiteral, (%As.impl_witness.e09) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.2be: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%i32, %As.facet) [concrete]
// CHECK:STDOUT:   %.979: type = fn_type_with_self_type %As.WithSelf.Convert.type.2be, %As.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.2b0: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.753(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.94f: %Core.IntLiteral.as.As.impl.Convert.type.2b0 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound.022: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.As.impl.Convert.94f [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.As.impl.Convert.94f, @Core.IntLiteral.as.As.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.5c4: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound.c48: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.As.impl.Convert.94f [concrete]
// CHECK:STDOUT:   %bound_method.c61: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound.933: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.As.impl.Convert.94f [concrete]
// CHECK:STDOUT:   %bound_method.06e: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT:   %int_4.0c1: Core.IntLiteral = int_value 4 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound.8dc: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.As.impl.Convert.94f [concrete]
// CHECK:STDOUT:   %bound_method.af6: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_4.6bf: %i32 = int_value 4 [concrete]
// CHECK:STDOUT:   %tuple.cd8: %tuple.type.022 = tuple_value (%int_1.68a, %int_2.2e0, %int_3.9f3, %int_4.6bf) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %pack_type.ca1: type = pack_type %Copy.type, %int_4.0c1 [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %.2bb: %pack_type.ca1 = pack_value (%Copy.facet.95d, %Copy.facet.95d, %Copy.facet.95d, %Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.b4d: <witness> = impl_witness imports.%Copy.impl_witness_table.3fa, @tuple.type.as.Copy.impl(%int_4.0c1, %.2bb) [concrete]
// CHECK:STDOUT:   %Copy.facet.04e: %Copy.type = facet_value %tuple.type.022, (%Copy.impl_witness.b4d) [concrete]
// CHECK:STDOUT:   %Dup.specific_fn: <specific function> = specific_function %Dup, @Dup(%Copy.facet.04e) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.023: @tuple.type.as.Copy.impl.%tuple.type.as.Copy.impl.Op.type (%tuple.type.as.Copy.impl.Op.type.444) = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [symbolic = @tuple.type.as.Copy.impl.%tuple.type.as.Copy.impl.Op (constants.%tuple.type.as.Copy.impl.Op.433)]
// CHECK:STDOUT:   %Copy.impl_witness_table.3fa = impl_witness_table (%Core.import_ref.023), @tuple.type.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.9e0: @Core.IntLiteral.as.As.impl.753.%Core.IntLiteral.as.As.impl.Convert.type (%Core.IntLiteral.as.As.impl.Convert.type.396) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.As.impl.753.%Core.IntLiteral.as.As.impl.Convert (constants.%Core.IntLiteral.as.As.impl.Convert.84a)]
// CHECK:STDOUT:   %As.impl_witness_table.1c2 = impl_witness_table (%Core.import_ref.9e0), @Core.IntLiteral.as.As.impl.753 [concrete]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call() -> out %return.param: %tuple.type.022 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Dup.ref: %Dup.type = name_ref Dup, file.%Dup.decl [concrete = constants.%Dup]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %i32.loc7_20: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %impl.elem0.loc7_17: %.979 = impl_witness_access constants.%As.impl_witness.e09, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.94f]
// CHECK:STDOUT:   %bound_method.loc7_17.1: <bound method> = bound_method %int_1, %impl.elem0.loc7_17 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound.022]
// CHECK:STDOUT:   %specific_fn.loc7_17: <specific function> = specific_function %impl.elem0.loc7_17, @Core.IntLiteral.as.As.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_17.2: <bound method> = bound_method %int_1, %specific_fn.loc7_17 [concrete = constants.%bound_method.5c4]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call.loc7_17: init %i32 = call %bound_method.loc7_17.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc7_17.1: %i32 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call.loc7_17 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc7_17.2: %i32 = converted %int_1, %.loc7_17.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %i32.loc7_30: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %impl.elem0.loc7_27: %.979 = impl_witness_access constants.%As.impl_witness.e09, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.94f]
// CHECK:STDOUT:   %bound_method.loc7_27.1: <bound method> = bound_method %int_2, %impl.elem0.loc7_27 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound.c48]
// CHECK:STDOUT:   %specific_fn.loc7_27: <specific function> = specific_function %impl.elem0.loc7_27, @Core.IntLiteral.as.As.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_27.2: <bound method> = bound_method %int_2, %specific_fn.loc7_27 [concrete = constants.%bound_method.c61]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call.loc7_27: init %i32 = call %bound_method.loc7_27.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc7_27.1: %i32 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call.loc7_27 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc7_27.2: %i32 = converted %int_2, %.loc7_27.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %i32.loc7_40: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %impl.elem0.loc7_37: %.979 = impl_witness_access constants.%As.impl_witness.e09, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.94f]
// CHECK:STDOUT:   %bound_method.loc7_37.1: <bound method> = bound_method %int_3, %impl.elem0.loc7_37 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound.933]
// CHECK:STDOUT:   %specific_fn.loc7_37: <specific function> = specific_function %impl.elem0.loc7_37, @Core.IntLiteral.as.As.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_37.2: <bound method> = bound_method %int_3, %specific_fn.loc7_37 [concrete = constants.%bound_method.06e]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call.loc7_37: init %i32 = call %bound_method.loc7_37.2(%int_3) [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc7_37.1: %i32 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call.loc7_37 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc7_37.2: %i32 = converted %int_3, %.loc7_37.1 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %int_4: Core.IntLiteral = int_value 4 [concrete = constants.%int_4.0c1]
// CHECK:STDOUT:   %i32.loc7_50: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %impl.elem0.loc7_47: %.979 = impl_witness_access constants.%As.impl_witness.e09, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.94f]
// CHECK:STDOUT:   %bound_method.loc7_47.1: <bound method> = bound_method %int_4, %impl.elem0.loc7_47 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound.8dc]
// CHECK:STDOUT:   %specific_fn.loc7_47: <specific function> = specific_function %impl.elem0.loc7_47, @Core.IntLiteral.as.As.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_47.2: <bound method> = bound_method %int_4, %specific_fn.loc7_47 [concrete = constants.%bound_method.af6]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call.loc7_47: init %i32 = call %bound_method.loc7_47.2(%int_4) [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc7_47.1: %i32 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call.loc7_47 [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc7_47.2: %i32 = converted %int_4, %.loc7_47.1 [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc7_53.1: %tuple.type.022 = tuple_literal (%.loc7_17.2, %.loc7_27.2, %.loc7_37.2, %.loc7_47.2) [concrete = constants.%tuple.cd8]
// CHECK:STDOUT:   %Copy.facet.loc7_54.1: %Copy.type = facet_value constants.%tuple.type.022, (constants.%Copy.impl_witness.b4d) [concrete = constants.%Copy.facet.04e]
// CHECK:STDOUT:   %.loc7_54.1: %Copy.type = converted constants.%tuple.type.022, %Copy.facet.loc7_54.1 [concrete = constants.%Copy.facet.04e]
// CHECK:STDOUT:   %Copy.facet.loc7_54.2: %Copy.type = facet_value constants.%tuple.type.022, (constants.%Copy.impl_witness.b4d) [concrete = constants.%Copy.facet.04e]
// CHECK:STDOUT:   %.loc7_54.2: %Copy.type = converted constants.%tuple.type.022, %Copy.facet.loc7_54.2 [concrete = constants.%Copy.facet.04e]
// CHECK:STDOUT:   %Dup.specific_fn: <specific function> = specific_function %Dup.ref, @Dup(constants.%Copy.facet.04e) [concrete = constants.%Dup.specific_fn]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %tuple: %tuple.type.022 = tuple_value (%.loc7_17.2, %.loc7_27.2, %.loc7_37.2, %.loc7_47.2) [concrete = constants.%tuple.cd8]
// CHECK:STDOUT:   %.loc7_53.2: %tuple.type.022 = converted %.loc7_53.1, %tuple [concrete = constants.%tuple.cd8]
// CHECK:STDOUT:   %Dup.call: init %tuple.type.022 to %.loc5_33.1 = call %Dup.specific_fn(%.loc7_53.2)
// CHECK:STDOUT:   return %Dup.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- eq.carbon = $eq
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %tuple.type.8a6: type = tuple_type (%i32, %i64) [concrete]
// CHECK:STDOUT:   %EqWith.type.eaa: type = facet_type <@EqWith, @EqWith(%tuple.type.8a6)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.802: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.c0a: %Int.as.EqWith.impl.Equal.type.802 = struct_value () [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %Eq.type: type = facet_type <@Eq> [concrete]
// CHECK:STDOUT:   %pack_type.c29: type = pack_type %Eq.type, %arity [symbolic]
// CHECK:STDOUT:   %T.621: %pack_type.c29 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.type.ef6: type = fn_type @tuple.type.as.EqWith.impl.Equal, @tuple.type.as.EqWith.impl(%arity, %T.621) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.bb8: %tuple.type.as.EqWith.impl.Equal.type.ef6 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.8f6539.1: type = pack_type type, %int_2 [concrete]
// CHECK:STDOUT:   %.1b0: %pack_type.8f6539.1 = pack_value (%i32, %i64) [concrete]
// CHECK:STDOUT:   %pack_type.8f6539.2: type = pack_type %Eq.type, %int_2 [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.9a0: <witness> = impl_witness imports.%EqWith.impl_witness_table.b09, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Eq.facet.4c6: %Eq.type = facet_value %i32, (%EqWith.impl_witness.9a0) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.9f5: <witness> = impl_witness imports.%EqWith.impl_witness_table.b09, @Int.as.EqWith.impl.add(%int_64, %int_64) [concrete]
// CHECK:STDOUT:   %Eq.facet.26f: %Eq.type = facet_value %i64, (%EqWith.impl_witness.9f5) [concrete]
// CHECK:STDOUT:   %.83a: %pack_type.8f6539.2 = pack_value (%Eq.facet.4c6, %Eq.facet.26f) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.654: <witness> = impl_witness imports.%EqWith.impl_witness_table.1b3, @tuple.type.as.EqWith.impl(%int_2, %.83a) [concrete]
// CHECK:STDOUT:   %EqWith.facet.610: %EqWith.type.eaa = facet_value %tuple.type.8a6, (%EqWith.impl_witness.654) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b7: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%tuple.type.8a6, %EqWith.facet.610) [concrete]
// CHECK:STDOUT:   %.d5a: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b7, %EqWith.facet.610 [concrete]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.type.881: type = fn_type @tuple.type.as.EqWith.impl.Equal, @tuple.type.as.EqWith.impl(%int_2, %.83a) [concrete]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.6fb: %tuple.type.as.EqWith.impl.Equal.type.881 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %tuple.type.as.EqWith.impl.Equal.6fb, @tuple.type.as.EqWith.impl.Equal(%int_2, %.83a) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.35a: @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.802) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.c0a)]
// CHECK:STDOUT:   %Core.import_ref.6f7 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.b09 = impl_witness_table (%Core.import_ref.35a, %Core.import_ref.6f7), @Int.as.EqWith.impl.add [concrete]
// CHECK:STDOUT:   %Core.import_ref.c13: @tuple.type.as.EqWith.impl.%tuple.type.as.EqWith.impl.Equal.type (%tuple.type.as.EqWith.impl.Equal.type.ef6) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @tuple.type.as.EqWith.impl.%tuple.type.as.EqWith.impl.Equal (constants.%tuple.type.as.EqWith.impl.Equal.bb8)]
// CHECK:STDOUT:   %Core.import_ref.b07 = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.1b3 = impl_witness_table (%Core.import_ref.c13, %Core.import_ref.b07), @tuple.type.as.EqWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%a.param: %tuple.type.8a6, %b.param: %tuple.type.8a6) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %tuple.type.8a6 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %tuple.type.8a6 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.d5a = impl_witness_access constants.%EqWith.impl_witness.654, element0 [concrete = constants.%tuple.type.as.EqWith.impl.Equal.6fb]
// CHECK:STDOUT:   %bound_method.loc5_12.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %int_2.loc5_12.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc5_12.1: %pack_type.8f6539.1 = pack_value (constants.%i32, constants.%i64) [concrete = constants.%.1b0]
// CHECK:STDOUT:   %int_2.loc5_12.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc5_12.2: %pack_type.8f6539.1 = pack_value (constants.%i32, constants.%i64) [concrete = constants.%.1b0]
// CHECK:STDOUT:   %int_2.loc5_12.3: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc5_12.3: %pack_type.8f6539.1 = pack_value (constants.%i32, constants.%i64) [concrete = constants.%.1b0]
// CHECK:STDOUT:   %int_2.loc5_12.4: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc5_12.4: %pack_type.8f6539.1 = pack_value (constants.%i32, constants.%i64) [concrete = constants.%.1b0]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @tuple.type.as.EqWith.impl.Equal(constants.%int_2, constants.%.83a) [concrete = constants.%tuple.type.as.EqWith.impl.Equal.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_12.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc5_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %tuple.type.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- ordered.carbon = $ordered
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %tuple.type.8a6: type = tuple_type (%i32, %i64) [concrete]
// CHECK:STDOUT:   %OrderedWith.type.593: type = facet_type <@OrderedWith, @OrderedWith(%tuple.type.8a6)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.type.a29: type = fn_type @Int.as.OrderedWith.impl.Less.1, @Int.as.OrderedWith.impl.97c(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.245: %Int.as.OrderedWith.impl.Less.type.a29 = struct_value () [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %Ordered.type: type = facet_type <@Ordered> [concrete]
// CHECK:STDOUT:   %pack_type.c29: type = pack_type %Ordered.type, %arity [symbolic]
// CHECK:STDOUT:   %T.621: %pack_type.c29 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.OrderedWith.impl.Less.type.19f: type = fn_type @tuple.type.as.OrderedWith.impl.Less, @tuple.type.as.OrderedWith.impl(%arity, %T.621) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.OrderedWith.impl.Less.fdc: %tuple.type.as.OrderedWith.impl.Less.type.19f = struct_value () [symbolic]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.8f6539.1: type = pack_type type, %int_2 [concrete]
// CHECK:STDOUT:   %.1b0: %pack_type.8f6539.1 = pack_value (%i32, %i64) [concrete]
// CHECK:STDOUT:   %pack_type.8f6539.2: type = pack_type %Ordered.type, %int_2 [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.3c6: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.ef8, @Int.as.OrderedWith.impl.97c(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Ordered.facet.302: %Ordered.type = facet_value %i32, (%OrderedWith.impl_witness.3c6) [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.d81: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.ef8, @Int.as.OrderedWith.impl.97c(%int_64, %int_64) [concrete]
// CHECK:STDOUT:   %Ordered.facet.16d: %Ordered.type = facet_value %i64, (%OrderedWith.impl_witness.d81) [concrete]
// CHECK:STDOUT:   %.878: %pack_type.8f6539.2 = pack_value (%Ordered.facet.302, %Ordered.facet.16d) [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.e19: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.538, @tuple.type.as.OrderedWith.impl(%int_2, %.878) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.3d3: %OrderedWith.type.593 = facet_value %tuple.type.8a6, (%OrderedWith.impl_witness.e19) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.00b: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%tuple.type.8a6, %OrderedWith.facet.3d3) [concrete]
// CHECK:STDOUT:   %.0e6: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.00b, %OrderedWith.facet.3d3 [concrete]
// CHECK:STDOUT:   %tuple.type.as.OrderedWith.impl.Less.type.f38: type = fn_type @tuple.type.as.OrderedWith.impl.Less, @tuple.type.as.OrderedWith.impl(%int_2, %.878) [concrete]
// CHECK:STDOUT:   %tuple.type.as.OrderedWith.impl.Less.f64: %tuple.type.as.OrderedWith.impl.Less.type.f38 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.OrderedWith.impl.Less.specific_fn: <specific function> = specific_function %tuple.type.as.OrderedWith.impl.Less.f64, @tuple.type.as.OrderedWith.impl.Less(%int_2, %.878) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.03e: @Int.as.OrderedWith.impl.97c.%Int.as.OrderedWith.impl.Less.type (%Int.as.OrderedWith.impl.Less.type.a29) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.97c.%Int.as.OrderedWith.impl.Less (constants.%Int.as.OrderedWith.impl.Less.245)]
// CHECK:STDOUT:   %Core.import_ref.27a = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.3c0 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.ae2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.ef8 = impl_witness_table (%Core.import_ref.03e, %Core.import_ref.27a, %Core.import_ref.3c0, %Core.import_ref.ae2), @Int.as.OrderedWith.impl.97c [concrete]
// CHECK:STDOUT:   %Core.import_ref.fc7: @tuple.type.as.OrderedWith.impl.%tuple.type.as.OrderedWith.impl.Less.type (%tuple.type.as.OrderedWith.impl.Less.type.19f) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @tuple.type.as.OrderedWith.impl.%tuple.type.as.OrderedWith.impl.Less (constants.%tuple.type.as.OrderedWith.impl.Less.fdc)]
// CHECK:STDOUT:   %Core.import_ref.d0c = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.2fb = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.d45 = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.538 = impl_witness_table (%Core.import_ref.fc7, %Core.import_ref.d0c, %Core.import_ref.2fb, %Core.import_ref.d45), @tuple.type.as.OrderedWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%a.param: %tuple.type.8a6, %b.param: %tuple.type.8a6) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %tuple.type.8a6 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %tuple.type.8a6 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.0e6 = impl_witness_access constants.%OrderedWith.impl_witness.e19, element0 [concrete = constants.%tuple.type.as.OrderedWith.impl.Less.f64]
// CHECK:STDOUT:   %bound_method.loc5_12.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %int_2.loc5_12.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc5_12.1: %pack_type.8f6539.1 = pack_value (constants.%i32, constants.%i64) [concrete = constants.%.1b0]
// CHECK:STDOUT:   %int_2.loc5_12.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc5_12.2: %pack_type.8f6539.1 = pack_value (constants.%i32, constants.%i64) [concrete = constants.%.1b0]
// CHECK:STDOUT:   %int_2.loc5_12.3: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc5_12.3: %pack_type.8f6539.1 = pack_value (constants.%i32, constants.%i64) [concrete = constants.%.1b0]
// CHECK:STDOUT:   %int_2.loc5_12.4: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc5_12.4: %pack_type.8f6539.1 = pack_value (constants.%i32, constants.%i64) [concrete = constants.%.1b0]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @tuple.type.as.OrderedWith.impl.Less(constants.%int_2, constants.%.878) [concrete = constants.%tuple.type.as.OrderedWith.impl.Less.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_12.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %tuple.type.as.OrderedWith.impl.Less.call: init bool = call %bound_method.loc5_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %tuple.type.as.OrderedWith.impl.Less.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_elements.carbon = $generic_elements
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Self.f84: %Copy.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.d2f9c3.1: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Self.f84) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.3f89b0.1: %Copy.WithSelf.Op.type.d2f9c3.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %pattern_type.e81: type = pattern_type %Copy.type [concrete]
// CHECK:STDOUT:   %T.patt.fe6: %pattern_type.e81 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.f84: %Copy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.c1c: type = facet_access_type %T.f84 [symbolic]
// CHECK:STDOUT:   %pattern_type.2c66b4.2: type = pattern_type %T.as_type.c1c [symbolic]
// CHECK:STDOUT:   %x.param_patt: %pattern_type.2c66b4.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.cec: %pattern_type.2c66b4.2 = wrapper_binding_pattern x, %x.param_patt [symbolic]
// CHECK:STDOUT:   %tuple.type.24a: type = tuple_type (%Copy.type, %Copy.type) [concrete]
// CHECK:STDOUT:   %tuple.598: %tuple.type.24a = tuple_value (%T.f84, %T.f84) [symbolic]
// CHECK:STDOUT:   %tuple.type.db8: type = tuple_type (%T.as_type.c1c, %T.as_type.c1c) [symbolic]
// CHECK:STDOUT:   %.58c: Core.Form = init_form %tuple.type.db8 [symbolic]
// CHECK:STDOUT:   %pattern_type.aac: type = pattern_type %tuple.type.db8 [symbolic]
// CHECK:STDOUT:   %return.param_patt.1c7: %pattern_type.aac = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.e7a: %pattern_type.aac = return_slot_pattern %return.param_patt.1c7, %tuple.type.db8 [symbolic]
// CHECK:STDOUT:   %Dup.type: type = fn_type @Dup [concrete]
// CHECK:STDOUT:   %Dup: %Dup.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.d83: <witness> = require_complete_type %T.as_type.c1c [symbolic]
// CHECK:STDOUT:   %require_complete.b86: <witness> = require_complete_type %tuple.type.db8 [symbolic]
// CHECK:STDOUT:   %p.patt: %pattern_type.aac = value_binding_pattern p [symbolic]
// CHECK:STDOUT:   %Copy.assoc_type: type = assoc_entity_type @Copy [concrete]
// CHECK:STDOUT:   %assoc0.b1e: %Copy.assoc_type = assoc_entity element0, imports.%Core.import_ref.ea5 [concrete]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.921: <witness> = lookup_impl_witness %tuple.type.db8, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %tuple.type.db8, (%Copy.lookup_impl_witness.921) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.415: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %.364: type = fn_type_with_self_type %Copy.WithSelf.Op.type.415, %Copy.facet [symbolic]
// CHECK:STDOUT:   %impl.elem0.c54: %.364 = impl_witness_access %Copy.lookup_impl_witness.921, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.6ee: <specific function> = specific_impl_function %impl.elem0.c54, @Copy.WithSelf.Op(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %Eq.type: type = facet_type <@Eq> [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %EqWith.type.686: type = facet_type <@EqWith, @EqWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.bd1: %EqWith.type.686 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.92e: type = assoc_entity_type @EqWith, @EqWith(%Other) [symbolic]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.4e5: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Other, %Self.bd1) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.74d: %EqWith.WithSelf.Equal.type.4e5 = struct_value () [symbolic]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %pattern_type.9a587c.2: type = pattern_type %Eq.type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.2: %pattern_type.9a587c.2 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.f45530.1: %Eq.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %tuple.type.693f06.1: type = tuple_type (%Eq.type, %Eq.type) [concrete]
// CHECK:STDOUT:   %tuple.771: %tuple.type.693f06.1 = tuple_value (%T.f45530.1, %T.f45530.1) [symbolic]
// CHECK:STDOUT:   %T.as_type.190bb7.1: type = facet_access_type %T.f45530.1 [symbolic]
// CHECK:STDOUT:   %tuple.type.f50: type = tuple_type (%T.as_type.190bb7.1, %T.as_type.190bb7.1) [symbolic]
// CHECK:STDOUT:   %pattern_type.9f5: type = pattern_type %tuple.type.f50 [symbolic]
// CHECK:STDOUT:   %a.param_patt.4b6: %pattern_type.9f5 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.895: %pattern_type.9f5 = wrapper_binding_pattern a, %a.param_patt.4b6 [symbolic]
// CHECK:STDOUT:   %b.param_patt.d8d: %pattern_type.9f5 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.516: %pattern_type.9f5 = wrapper_binding_pattern b, %b.param_patt.d8d [symbolic]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Same.type: type = fn_type @Same [concrete]
// CHECK:STDOUT:   %Same: %Same.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.f79: <witness> = require_complete_type %tuple.type.f50 [symbolic]
// CHECK:STDOUT:   %EqWith.type.cbb: type = facet_type <@EqWith, @EqWith(%tuple.type.f50)> [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.274: type = assoc_entity_type @EqWith, @EqWith(%tuple.type.f50) [symbolic]
// CHECK:STDOUT:   %assoc0.223: %EqWith.assoc_type.274 = assoc_entity element0, imports.%Core.import_ref.def [symbolic]
// CHECK:STDOUT:   %require_complete.77c: <witness> = require_complete_type %EqWith.type.cbb [symbolic]
// CHECK:STDOUT:   %assoc0.485f43.3: %EqWith.assoc_type.92e = assoc_entity element0, imports.%Core.import_ref.a05e82.3 [symbolic]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness.9af: <witness> = lookup_impl_witness %tuple.type.f50, @EqWith, @EqWith(%tuple.type.f50) [symbolic]
// CHECK:STDOUT:   %EqWith.facet.080: %EqWith.type.cbb = facet_value %tuple.type.f50, (%EqWith.lookup_impl_witness.9af) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.74c: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%tuple.type.f50, %EqWith.facet.080) [symbolic]
// CHECK:STDOUT:   %.7b5: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.74c, %EqWith.facet.080 [symbolic]
// CHECK:STDOUT:   %impl.elem0.b5f: %.7b5 = impl_witness_access %EqWith.lookup_impl_witness.9af, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.397: <specific function> = specific_impl_function %impl.elem0.b5f, @EqWith.WithSelf.Equal(%tuple.type.f50, %EqWith.facet.080) [symbolic]
// CHECK:STDOUT:   %Ordered.type: type = facet_type <@Ordered> [concrete]
// CHECK:STDOUT:   %OrderedWith.type.ad8: type = generic_interface_type @OrderedWith [concrete]
// CHECK:STDOUT:   %OrderedWith.generic: %OrderedWith.type.ad8 = struct_value () [concrete]
// CHECK:STDOUT:   %OrderedWith.type.507: type = facet_type <@OrderedWith, @OrderedWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.635: %OrderedWith.type.507 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %OrderedWith.assoc_type.06a: type = assoc_entity_type @OrderedWith, @OrderedWith(%Other) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.104: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%Other, %Self.635) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.51e: %OrderedWith.WithSelf.Less.type.104 = struct_value () [symbolic]
// CHECK:STDOUT:   %pattern_type.9a587c.3: type = pattern_type %Ordered.type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.3: %pattern_type.9a587c.3 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.f45530.2: %Ordered.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %U.patt: %pattern_type.9a587c.3 = symbolic_binding_pattern U, 1 [symbolic]
// CHECK:STDOUT:   %U: %Ordered.type = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %tuple.type.693f06.2: type = tuple_type (%Ordered.type, %Ordered.type) [concrete]
// CHECK:STDOUT:   %tuple.a01: %tuple.type.693f06.2 = tuple_value (%T.f45530.2, %U) [symbolic]
// CHECK:STDOUT:   %T.as_type.190bb7.2: type = facet_access_type %T.f45530.2 [symbolic]
// CHECK:STDOUT:   %U.as_type: type = facet_access_type %U [symbolic]
// CHECK:STDOUT:   %tuple.type.d09: type = tuple_type (%T.as_type.190bb7.2, %U.as_type) [symbolic]
// CHECK:STDOUT:   %pattern_type.05e: type = pattern_type %tuple.type.d09 [symbolic]
// CHECK:STDOUT:   %a.param_patt.2ba: %pattern_type.05e = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.407: %pattern_type.05e = wrapper_binding_pattern a, %a.param_patt.2ba [symbolic]
// CHECK:STDOUT:   %b.param_patt.65a: %pattern_type.05e = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.816: %pattern_type.05e = wrapper_binding_pattern b, %b.param_patt.65a [symbolic]
// CHECK:STDOUT:   %Before.type: type = fn_type @Before [concrete]
// CHECK:STDOUT:   %Before: %Before.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.eca: <witness> = require_complete_type %tuple.type.d09 [symbolic]
// CHECK:STDOUT:   %OrderedWith.type.bdd: type = facet_type <@OrderedWith, @OrderedWith(%tuple.type.d09)> [symbolic]
// CHECK:STDOUT:   %OrderedWith.assoc_type.dca: type = assoc_entity_type @OrderedWith, @OrderedWith(%tuple.type.d09) [symbolic]
// CHECK:STDOUT:   %assoc0.51d: %OrderedWith.assoc_type.dca = assoc_entity element0, imports.%Core.import_ref.b46 [symbolic]
// CHECK:STDOUT:   %require_complete.574: <witness> = require_complete_type %OrderedWith.type.bdd [symbolic]
// CHECK:STDOUT:   %assoc0.d91: %OrderedWith.assoc_type.06a = assoc_entity element0, imports.%Core.import_ref.97ffa9.1 [symbolic]
// CHECK:STDOUT:   %OrderedWith.lookup_impl_witness.697: <witness> = lookup_impl_witness %tuple.type.d09, @OrderedWith, @OrderedWith(%tuple.type.d09) [symbolic]
// CHECK:STDOUT:   %OrderedWith.facet.619: %OrderedWith.type.bdd = facet_value %tuple.type.d09, (%OrderedWith.lookup_impl_witness.697) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.8a3: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%tuple.type.d09, %OrderedWith.facet.619) [symbolic]
// CHECK:STDOUT:   %.223: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.8a3, %OrderedWith.facet.619 [symbolic]
// CHECK:STDOUT:   %impl.elem0.836: %.223 = impl_witness_access %OrderedWith.lookup_impl_witness.697, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.321: <specific function> = specific_impl_function %impl.elem0.836, @OrderedWith.WithSelf.Less(%tuple.type.d09, %OrderedWith.facet.619) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .Eq = %Core.Eq
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .Ordered = %Core.Ordered
// CHECK:STDOUT:     .OrderedWith = %Core.OrderedWith
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.import_ref.258: %Copy.assoc_type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc0.b1e]
// CHECK:STDOUT:   %Core.import_ref.ea5: @Copy.WithSelf.%Copy.WithSelf.Op.type (%Copy.WithSelf.Op.type.d2f9c3.1) = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [symbolic = @Copy.WithSelf.%Copy.WithSelf.Op (constants.%Copy.WithSelf.Op.3f89b0.1)]
// CHECK:STDOUT:   %Core.Eq: type = import_ref Core//prelude/operators/comparison, Eq, loaded [concrete = constants.%Eq.type]
// CHECK:STDOUT:   %Core.import_ref.f86: @EqWith.WithSelf.%EqWith.assoc_type (%EqWith.assoc_type.92e) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%assoc0 (constants.%assoc0.485f43.3)]
// CHECK:STDOUT:   %Core.import_ref.def: @EqWith.WithSelf.%EqWith.WithSelf.Equal.type (%EqWith.WithSelf.Equal.type.4e5) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%EqWith.WithSelf.Equal (constants.%EqWith.WithSelf.Equal.74d)]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.a05e82.3 = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.Ordered: type = import_ref Core//prelude/operators/comparison, Ordered, loaded [concrete = constants.%Ordered.type]
// CHECK:STDOUT:   %Core.import_ref.8cd: @OrderedWith.WithSelf.%OrderedWith.assoc_type (%OrderedWith.assoc_type.06a) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @OrderedWith.WithSelf.%assoc0 (constants.%assoc0.d91)]
// CHECK:STDOUT:   %Core.import_ref.b46: @OrderedWith.WithSelf.%OrderedWith.WithSelf.Less.type (%OrderedWith.WithSelf.Less.type.104) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @OrderedWith.WithSelf.%OrderedWith.WithSelf.Less (constants.%OrderedWith.WithSelf.Less.51e)]
// CHECK:STDOUT:   %Core.OrderedWith: %OrderedWith.type.ad8 = import_ref Core//prelude/operators/comparison, OrderedWith, loaded [concrete = constants.%OrderedWith.generic]
// CHECK:STDOUT:   %Core.import_ref.97ffa9.1 = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Dup.decl: %Dup.type = fn_decl @Dup [concrete = constants.%Dup] {
// CHECK:STDOUT:     %T.patt.loc4_9.1: %pattern_type.e81 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc4_9.2 (constants.%T.patt.fe6)]
// CHECK:STDOUT:     %x.param_patt.loc4_23.1: @Dup.%pattern_type.loc4_23 (%pattern_type.2c66b4.2) = value_param_pattern [symbolic = %x.param_patt.loc4_23.2 (constants.%x.param_patt)]
// CHECK:STDOUT:     %x.patt.loc4_23.1: @Dup.%pattern_type.loc4_23 (%pattern_type.2c66b4.2) = wrapper_binding_pattern x, %x.param_patt.loc4_23.1 [symbolic = %x.patt.loc4_23.2 (constants.%x.patt.cec)]
// CHECK:STDOUT:     %return.param_patt.loc4_36.1: @Dup.%pattern_type.loc4_36 (%pattern_type.aac) = out_param_pattern [symbolic = %return.param_patt.loc4_36.2 (constants.%return.param_patt.1c7)]
// CHECK:STDOUT:     %return.patt.loc4_28.1: @Dup.%pattern_type.loc4_36 (%pattern_type.aac) = return_slot_pattern %return.param_patt.loc4_36.1, %.loc4_36.6 [symbolic = %return.patt.loc4_28.2 (constants.%return.patt.e7a)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref.loc4_32: %Copy.type = name_ref T, %T.loc4_9.2 [symbolic = %T.loc4_9.1 (constants.%T.f84)]
// CHECK:STDOUT:     %T.ref.loc4_35: %Copy.type = name_ref T, %T.loc4_9.2 [symbolic = %T.loc4_9.1 (constants.%T.f84)]
// CHECK:STDOUT:     %.loc4_36.3: %tuple.type.24a = tuple_literal (%T.ref.loc4_32, %T.ref.loc4_35) [symbolic = %tuple.loc4 (constants.%tuple.598)]
// CHECK:STDOUT:     %T.as_type.loc4_36.1: type = facet_access_type constants.%T.f84 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.c1c)]
// CHECK:STDOUT:     %.loc4_36.4: type = converted constants.%T.f84, %T.as_type.loc4_36.1 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.c1c)]
// CHECK:STDOUT:     %T.as_type.loc4_36.2: type = facet_access_type constants.%T.f84 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.c1c)]
// CHECK:STDOUT:     %.loc4_36.5: type = converted constants.%T.f84, %T.as_type.loc4_36.2 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.c1c)]
// CHECK:STDOUT:     %.loc4_36.6: type = converted %.loc4_36.3, constants.%tuple.type.db8 [symbolic = %tuple.type (constants.%tuple.type.db8)]
// CHECK:STDOUT:     %.loc4_36.7: Core.Form = init_form %.loc4_36.6 [symbolic = %.loc4_36.2 (constants.%.58c)]
// CHECK:STDOUT:     %.loc4_15: type = splice_block %Copy.ref.loc4 [concrete = constants.%Copy.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref.loc4: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref.loc4: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc4_9.2: %Copy.type = symbolic_binding T, 0 [symbolic = %T.loc4_9.1 (constants.%T.f84)]
// CHECK:STDOUT:     %x.param: @Dup.%T.as_type.loc4_25.1 (%T.as_type.c1c) = value_param call_param0
// CHECK:STDOUT:     %.loc4_25.1: type = splice_block %.loc4_25.2 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.c1c)] {
// CHECK:STDOUT:       %T.ref.loc4_25: %Copy.type = name_ref T, %T.loc4_9.2 [symbolic = %T.loc4_9.1 (constants.%T.f84)]
// CHECK:STDOUT:       %T.as_type.loc4_25.2: type = facet_access_type %T.ref.loc4_25 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.c1c)]
// CHECK:STDOUT:       %.loc4_25.2: type = converted %T.ref.loc4_25, %T.as_type.loc4_25.2 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.c1c)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @Dup.%T.as_type.loc4_25.1 (%T.as_type.c1c) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref @Dup.%tuple.type (%tuple.type.db8) = out_param call_param1
// CHECK:STDOUT:     %return: ref @Dup.%tuple.type (%tuple.type.db8) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Same.decl: %Same.type = fn_decl @Same [concrete = constants.%Same] {
// CHECK:STDOUT:     %T.patt.loc9_10.1: %pattern_type.9a587c.2 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc9_10.2 (constants.%T.patt.3a0592.2)]
// CHECK:STDOUT:     %a.param_patt.loc9_22.1: @Same.%pattern_type (%pattern_type.9f5) = value_param_pattern [symbolic = %a.param_patt.loc9_22.2 (constants.%a.param_patt.4b6)]
// CHECK:STDOUT:     %a.patt.loc9_22.1: @Same.%pattern_type (%pattern_type.9f5) = wrapper_binding_pattern a, %a.param_patt.loc9_22.1 [symbolic = %a.patt.loc9_22.2 (constants.%a.patt.895)]
// CHECK:STDOUT:     %b.param_patt.loc9_33.1: @Same.%pattern_type (%pattern_type.9f5) = value_param_pattern [symbolic = %b.param_patt.loc9_33.2 (constants.%b.param_patt.d8d)]
// CHECK:STDOUT:     %b.patt.loc9_33.1: @Same.%pattern_type (%pattern_type.9f5) = wrapper_binding_pattern b, %b.param_patt.loc9_33.1 [symbolic = %b.patt.loc9_33.2 (constants.%b.patt.516)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc9_46.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc9_46.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc9_46.2: Core.Form = init_form %.loc9_46.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %.loc9_16: type = splice_block %Eq.ref [concrete = constants.%Eq.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Eq.ref: type = name_ref Eq, imports.%Core.Eq [concrete = constants.%Eq.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc9_10.2: %Eq.type = symbolic_binding T, 0 [symbolic = %T.loc9_10.1 (constants.%T.f45530.1)]
// CHECK:STDOUT:     %a.param: @Same.%tuple.type (%tuple.type.f50) = value_param call_param0
// CHECK:STDOUT:     %.loc9_29.1: type = splice_block %.loc9_29.5 [symbolic = %tuple.type (constants.%tuple.type.f50)] {
// CHECK:STDOUT:       %T.ref.loc9_25: %Eq.type = name_ref T, %T.loc9_10.2 [symbolic = %T.loc9_10.1 (constants.%T.f45530.1)]
// CHECK:STDOUT:       %T.ref.loc9_28: %Eq.type = name_ref T, %T.loc9_10.2 [symbolic = %T.loc9_10.1 (constants.%T.f45530.1)]
// CHECK:STDOUT:       %.loc9_29.2: %tuple.type.693f06.1 = tuple_literal (%T.ref.loc9_25, %T.ref.loc9_28) [symbolic = %tuple (constants.%tuple.771)]
// CHECK:STDOUT:       %T.as_type.loc9_29.2: type = facet_access_type constants.%T.f45530.1 [symbolic = %T.as_type.loc9_29.1 (constants.%T.as_type.190bb7.1)]
// CHECK:STDOUT:       %.loc9_29.3: type = converted constants.%T.f45530.1, %T.as_type.loc9_29.2 [symbolic = %T.as_type.loc9_29.1 (constants.%T.as_type.190bb7.1)]
// CHECK:STDOUT:       %T.as_type.loc9_29.3: type = facet_access_type constants.%T.f45530.1 [symbolic = %T.as_type.loc9_29.1 (constants.%T.as_type.190bb7.1)]
// CHECK:STDOUT:       %.loc9_29.4: type = converted constants.%T.f45530.1, %T.as_type.loc9_29.3 [symbolic = %T.as_type.loc9_29.1 (constants.%T.as_type.190bb7.1)]
// CHECK:STDOUT:       %.loc9_29.5: type = converted %.loc9_29.2, constants.%tuple.type.f50 [symbolic = %tuple.type (constants.%tuple.type.f50)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: @Same.%tuple.type (%tuple.type.f50) = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: @Same.%tuple.type (%tuple.type.f50) = value_param call_param1
// CHECK:STDOUT:     %.loc9_40.1: type = splice_block %.loc9_40.5 [symbolic = %tuple.type (constants.%tuple.type.f50)] {
// CHECK:STDOUT:       %T.ref.loc9_36: %Eq.type = name_ref T, %T.loc9_10.2 [symbolic = %T.loc9_10.1 (constants.%T.f45530.1)]
// CHECK:STDOUT:       %T.ref.loc9_39: %Eq.type = name_ref T, %T.loc9_10.2 [symbolic = %T.loc9_10.1 (constants.%T.f45530.1)]
// CHECK:STDOUT:       %.loc9_40.2: %tuple.type.693f06.1 = tuple_literal (%T.ref.loc9_36, %T.ref.loc9_39) [symbolic = %tuple (constants.%tuple.771)]
// CHECK:STDOUT:       %T.as_type.loc9_40.1: type = facet_access_type constants.%T.f45530.1 [symbolic = %T.as_type.loc9_29.1 (constants.%T.as_type.190bb7.1)]
// CHECK:STDOUT:       %.loc9_40.3: type = converted constants.%T.f45530.1, %T.as_type.loc9_40.1 [symbolic = %T.as_type.loc9_29.1 (constants.%T.as_type.190bb7.1)]
// CHECK:STDOUT:       %T.as_type.loc9_40.2: type = facet_access_type constants.%T.f45530.1 [symbolic = %T.as_type.loc9_29.1 (constants.%T.as_type.190bb7.1)]
// CHECK:STDOUT:       %.loc9_40.4: type = converted constants.%T.f45530.1, %T.as_type.loc9_40.2 [symbolic = %T.as_type.loc9_29.1 (constants.%T.as_type.190bb7.1)]
// CHECK:STDOUT:       %.loc9_40.5: type = converted %.loc9_40.2, constants.%tuple.type.f50 [symbolic = %tuple.type (constants.%tuple.type.f50)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: @Same.%tuple.type (%tuple.type.f50) = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Before.decl: %Before.type = fn_decl @Before [concrete = constants.%Before] {
// CHECK:STDOUT:     %T.patt.loc13_12.1: %pattern_type.9a587c.3 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc13_12.2 (constants.%T.patt.3a0592.3)]
// CHECK:STDOUT:     %U.patt.loc13_29.1: %pattern_type.9a587c.3 = symbolic_binding_pattern U, 1 [symbolic = %U.patt.loc13_29.2 (constants.%U.patt)]
// CHECK:STDOUT:     %a.param_patt.loc13_46.1: @Before.%pattern_type (%pattern_type.05e) = value_param_pattern [symbolic = %a.param_patt.loc13_46.2 (constants.%a.param_patt.2ba)]
// CHECK:STDOUT:     %a.patt.loc13_46.1: @Before.%pattern_type (%pattern_type.05e) = wrapper_binding_pattern a, %a.param_patt.loc13_46.1 [symbolic = %a.patt.loc13_46.2 (constants.%a.patt.407)]
// CHECK:STDOUT:     %b.param_patt.loc13_57.1: @Before.%pattern_type (%pattern_type.05e) = value_param_pattern [symbolic = %b.param_patt.loc13_57.2 (constants.%b.param_patt.65a)]
// CHECK:STDOUT:     %b.patt.loc13_57.1: @Before.%pattern_type (%pattern_type.05e) = wrapper_binding_pattern b, %b.param_patt.loc13_57.1 [symbolic = %b.patt.loc13_57.2 (constants.%b.patt.816)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc13_70.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc13_70.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc13_70.2: Core.Form = init_form %.loc13_70.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %.loc13_18: type = splice_block %Ordered.ref.loc13_18 [concrete = constants.%Ordered.type] {
// CHECK:STDOUT:       %.Self.frozen.loc13_12: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref.loc13_14: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Ordered.ref.loc13_18: type = name_ref Ordered, imports.%Core.Ordered [concrete = constants.%Ordered.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc13_12.2: %Ordered.type = symbolic_binding T, 0 [symbolic = %T.loc13_12.1 (constants.%T.f45530.2)]
// CHECK:STDOUT:     %.loc13_35: type = splice_block %Ordered.ref.loc13_35 [concrete = constants.%Ordered.type] {
// CHECK:STDOUT:       %.Self.frozen.loc13_29: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref.loc13_31: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Ordered.ref.loc13_35: type = name_ref Ordered, imports.%Core.Ordered [concrete = constants.%Ordered.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc13_29.2: %Ordered.type = symbolic_binding U, 1 [symbolic = %U.loc13_29.1 (constants.%U)]
// CHECK:STDOUT:     %a.param: @Before.%tuple.type (%tuple.type.d09) = value_param call_param0
// CHECK:STDOUT:     %.loc13_53.1: type = splice_block %.loc13_53.5 [symbolic = %tuple.type (constants.%tuple.type.d09)] {
// CHECK:STDOUT:       %T.ref.loc13_49: %Ordered.type = name_ref T, %T.loc13_12.2 [symbolic = %T.loc13_12.1 (constants.%T.f45530.2)]
// CHECK:STDOUT:       %U.ref.loc13_52: %Ordered.type = name_ref U, %U.loc13_29.2 [symbolic = %U.loc13_29.1 (constants.%U)]
// CHECK:STDOUT:       %.loc13_53.2: %tuple.type.693f06.2 = tuple_literal (%T.ref.loc13_49, %U.ref.loc13_52) [symbolic = %tuple (constants.%tuple.a01)]
// CHECK:STDOUT:       %T.as_type.loc13_53.2: type = facet_access_type constants.%T.f45530.2 [symbolic = %T.as_type.loc13_53.1 (constants.%T.as_type.190bb7.2)]
// CHECK:STDOUT:       %.loc13_53.3: type = converted constants.%T.f45530.2, %T.as_type.loc13_53.2 [symbolic = %T.as_type.loc13_53.1 (constants.%T.as_type.190bb7.2)]
// CHECK:STDOUT:       %U.as_type.loc13_53.2: type = facet_access_type constants.%U [symbolic = %U.as_type.loc13_53.1 (constants.%U.as_type)]
// CHECK:STDOUT:       %.loc13_53.4: type = converted constants.%U, %U.as_type.loc13_53.2 [symbolic = %U.as_type.loc13_53.1 (constants.%U.as_type)]
// CHECK:STDOUT:       %.loc13_53.5: type = converted %.loc13_53.2, constants.%tuple.type.d09 [symbolic = %tuple.type (constants.%tuple.type.d09)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: @Before.%tuple.type (%tuple.type.d09) = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: @Before.%tuple.type (%tuple.type.d09) = value_param call_param1
// CHECK:STDOUT:     %.loc13_64.1: type = splice_block %.loc13_64.5 [symbolic = %tuple.type (constants.%tuple.type.d09)] {
// CHECK:STDOUT:       %T.ref.loc13_60: %Ordered.type = name_ref T, %T.loc13_12.2 [symbolic = %T.loc13_12.1 (constants.%T.f45530.2)]
// CHECK:STDOUT:       %U.ref.loc13_63: %Ordered.type = name_ref U, %U.loc13_29.2 [symbolic = %U.loc13_29.1 (constants.%U)]
// CHECK:STDOUT:       %.loc13_64.2: %tuple.type.693f06.2 = tuple_literal (%T.ref.loc13_60, %U.ref.loc13_63) [symbolic = %tuple (constants.%tuple.a01)]
// CHECK:STDOUT:       %T.as_type.loc13_64: type = facet_access_type constants.%T.f45530.2 [symbolic = %T.as_type.loc13_53.1 (constants.%T.as_type.190bb7.2)]
// CHECK:STDOUT:       %.loc13_64.3: type = converted constants.%T.f45530.2, %T.as_type.loc13_64 [symbolic = %T.as_type.loc13_53.1 (constants.%T.as_type.190bb7.2)]
// CHECK:STDOUT:       %U.as_type.loc13_64: type = facet_access_type constants.%U [symbolic = %U.as_type.loc13_53.1 (constants.%U.as_type)]
// CHECK:STDOUT:       %.loc13_64.4: type = converted constants.%U, %U.as_type.loc13_64 [symbolic = %U.as_type.loc13_53.1 (constants.%U.as_type)]
// CHECK:STDOUT:       %.loc13_64.5: type = converted %.loc13_64.2, constants.%tuple.type.d09 [symbolic = %tuple.type (constants.%tuple.type.d09)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: @Before.%tuple.type (%tuple.type.d09) = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Dup(%T.loc4_9.2: %Copy.type) {
// CHECK:STDOUT:   %T.patt.loc4_9.2: %pattern_type.e81 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc4_9.2 (constants.%T.patt.fe6)]
// CHECK:STDOUT:   %T.loc4_9.1: %Copy.type = symbolic_binding T, 0 [symbolic = %T.loc4_9.1 (constants.%T.f84)]
// CHECK:STDOUT:   %T.as_type.loc4_25.1: type = facet_access_type %T.loc4_9.1 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.c1c)]
// CHECK:STDOUT:   %pattern_type.loc4_23: type = pattern_type %T.as_type.loc4_25.1 [symbolic = %pattern_type.loc4_23 (constants.%pattern_type.2c66b4.2)]
// CHECK:STDOUT:   %x.param_patt.loc4_23.2: @Dup.%pattern_type.loc4_23 (%pattern_type.2c66b4.2) = value_param_pattern [symbolic = %x.param_patt.loc4_23.2 (constants.%x.param_patt)]
// CHECK:STDOUT:   %x.patt.loc4_23.2: @Dup.%pattern_type.loc4_23 (%pattern_type.2c66b4.2) = wrapper_binding_pattern x, %x.param_patt.loc4_23.2 [symbolic = %x.patt.loc4_23.2 (constants.%x.patt.cec)]
// CHECK:STDOUT:   %tuple.loc4: %tuple.type.24a = tuple_value (%T.loc4_9.1, %T.loc4_9.1) [symbolic = %tuple.loc4 (constants.%tuple.598)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.as_type.loc4_25.1, %T.as_type.loc4_25.1) [symbolic = %tuple.type (constants.%tuple.type.db8)]
// CHECK:STDOUT:   %.loc4_36.2: Core.Form = init_form %tuple.type [symbolic = %.loc4_36.2 (constants.%.58c)]
// CHECK:STDOUT:   %pattern_type.loc4_36: type = pattern_type %tuple.type [symbolic = %pattern_type.loc4_36 (constants.%pattern_type.aac)]
// CHECK:STDOUT:   %return.param_patt.loc4_36.2: @Dup.%pattern_type.loc4_36 (%pattern_type.aac) = out_param_pattern [symbolic = %return.param_patt.loc4_36.2 (constants.%return.param_patt.1c7)]
// CHECK:STDOUT:   %return.patt.loc4_28.2: @Dup.%pattern_type.loc4_36 (%pattern_type.aac) = return_slot_pattern %return.param_patt.loc4_36.2, %tuple.type [symbolic = %return.patt.loc4_28.2 (constants.%return.patt.e7a)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc4_23: <witness> = require_complete_type %T.as_type.loc4_25.1 [symbolic = %require_complete.loc4_23 (constants.%require_complete.d83)]
// CHECK:STDOUT:   %require_complete.loc4_28: <witness> = require_complete_type %tuple.type [symbolic = %require_complete.loc4_28 (constants.%require_complete.b86)]
// CHECK:STDOUT:   %p.patt.loc5_8.2: @Dup.%pattern_type.loc4_36 (%pattern_type.aac) = value_binding_pattern p [symbolic = %p.patt.loc5_8.2 (constants.%p.patt)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.921)]
// CHECK:STDOUT:   %Copy.facet.loc6_11: %Copy.type = facet_value %tuple.type, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet.loc6_11 (constants.%Copy.facet)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.loc6_11) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.415)]
// CHECK:STDOUT:   %.loc6_11: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet.loc6_11 [symbolic = %.loc6_11 (constants.%.364)]
// CHECK:STDOUT:   %impl.elem0.loc6_11.2: @Dup.%.loc6_11 (%.364) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc6_11.2 (constants.%impl.elem0.c54)]
// CHECK:STDOUT:   %specific_impl_fn.loc6_11.2: <specific function> = specific_impl_function %impl.elem0.loc6_11.2, @Copy.WithSelf.Op(%Copy.facet.loc6_11) [symbolic = %specific_impl_fn.loc6_11.2 (constants.%specific_impl_fn.6ee)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @Dup.%T.as_type.loc4_25.1 (%T.as_type.c1c)) -> out %return.param: @Dup.%tuple.type (%tuple.type.db8) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref.loc5_20: @Dup.%T.as_type.loc4_25.1 (%T.as_type.c1c) = name_ref x, %x
// CHECK:STDOUT:     %x.ref.loc5_23: @Dup.%T.as_type.loc4_25.1 (%T.as_type.c1c) = name_ref x, %x
// CHECK:STDOUT:     %.loc5_24.1: @Dup.%tuple.type (%tuple.type.db8) = tuple_literal (%x.ref.loc5_20, %x.ref.loc5_23)
// CHECK:STDOUT:     %tuple.loc5: @Dup.%tuple.type (%tuple.type.db8) = tuple_value (%x.ref.loc5_20, %x.ref.loc5_23)
// CHECK:STDOUT:     %.loc5_24.2: @Dup.%tuple.type (%tuple.type.db8) = converted %.loc5_24.1, %tuple.loc5
// CHECK:STDOUT:     %.loc5_15.1: type = splice_block %.loc5_15.5 [symbolic = %tuple.type (constants.%tuple.type.db8)] {
// CHECK:STDOUT:       %T.ref.loc5_11: %Copy.type = name_ref T, %T.loc4_9.2 [symbolic = %T.loc4_9.1 (constants.%T.f84)]
// CHECK:STDOUT:       %T.ref.loc5_14: %Copy.type = name_ref T, %T.loc4_9.2 [symbolic = %T.loc4_9.1 (constants.%T.f84)]
// CHECK:STDOUT:       %.loc5_15.2: %tuple.type.24a = tuple_literal (%T.ref.loc5_11, %T.ref.loc5_14) [symbolic = %tuple.loc4 (constants.%tuple.598)]
// CHECK:STDOUT:       %T.as_type.loc5_15.1: type = facet_access_type constants.%T.f84 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.c1c)]
// CHECK:STDOUT:       %.loc5_15.3: type = converted constants.%T.f84, %T.as_type.loc5_15.1 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.c1c)]
// CHECK:STDOUT:       %T.as_type.loc5_15.2: type = facet_access_type constants.%T.f84 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.c1c)]
// CHECK:STDOUT:       %.loc5_15.4: type = converted constants.%T.f84, %T.as_type.loc5_15.2 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.c1c)]
// CHECK:STDOUT:       %.loc5_15.5: type = converted %.loc5_15.2, constants.%tuple.type.db8 [symbolic = %tuple.type (constants.%tuple.type.db8)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: @Dup.%tuple.type (%tuple.type.db8) = wrapper_binding p, %.loc5_24.2
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %p.patt.loc5_8.1: @Dup.%pattern_type.loc4_36 (%pattern_type.aac) = value_binding_pattern p [symbolic = %p.patt.loc5_8.2 (constants.%p.patt)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p.ref: @Dup.%tuple.type (%tuple.type.db8) = name_ref p, %p
// CHECK:STDOUT:     %Core.ref.loc6: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Copy.ref.loc6: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:     %Op.ref: %Copy.assoc_type = name_ref Op, imports.%Core.import_ref.258 [concrete = constants.%assoc0.b1e]
// CHECK:STDOUT:     %impl.elem0.loc6_11.1: @Dup.%.loc6_11 (%.364) = impl_witness_access constants.%Copy.lookup_impl_witness.921, element0 [symbolic = %impl.elem0.loc6_11.2 (constants.%impl.elem0.c54)]
// CHECK:STDOUT:     %bound_method.loc6_11: <bound method> = bound_method %p.ref, %impl.elem0.loc6_11.1
// CHECK:STDOUT:     %Copy.facet.loc6_27.1: %Copy.type = facet_value constants.%tuple.type.db8, (constants.%Copy.lookup_impl_witness.921) [symbolic = %Copy.facet.loc6_11 (constants.%Copy.facet)]
// CHECK:STDOUT:     %.loc6_27.1: %Copy.type = converted constants.%tuple.type.db8, %Copy.facet.loc6_27.1 [symbolic = %Copy.facet.loc6_11 (constants.%Copy.facet)]
// CHECK:STDOUT:     %Copy.facet.loc6_27.2: %Copy.type = facet_value constants.%tuple.type.db8, (constants.%Copy.lookup_impl_witness.921) [symbolic = %Copy.facet.loc6_11 (constants.%Copy.facet)]
// CHECK:STDOUT:     %.loc6_27.2: %Copy.type = converted constants.%tuple.type.db8, %Copy.facet.loc6_27.2 [symbolic = %Copy.facet.loc6_11 (constants.%Copy.facet)]
// CHECK:STDOUT:     %specific_impl_fn.loc6_11.1: <specific function> = specific_impl_function %impl.elem0.loc6_11.1, @Copy.WithSelf.Op(constants.%Copy.facet) [symbolic = %specific_impl_fn.loc6_11.2 (constants.%specific_impl_fn.6ee)]
// CHECK:STDOUT:     %bound_method.loc6_27: <bound method> = bound_method %p.ref, %specific_impl_fn.loc6_11.1
// CHECK:STDOUT:     %.loc4_36.1: ref @Dup.%tuple.type (%tuple.type.db8) = splice_block %return.param {}
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @Dup.%tuple.type (%tuple.type.db8) to %.loc4_36.1 = call %bound_method.loc6_27(%p.ref)
// CHECK:STDOUT:     return %Copy.WithSelf.Op.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Same(%T.loc9_10.2: %Eq.type) {
// CHECK:STDOUT:   %T.patt.loc9_10.2: %pattern_type.9a587c.2 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc9_10.2 (constants.%T.patt.3a0592.2)]
// CHECK:STDOUT:   %T.loc9_10.1: %Eq.type = symbolic_binding T, 0 [symbolic = %T.loc9_10.1 (constants.%T.f45530.1)]
// CHECK:STDOUT:   %tuple: %tuple.type.693f06.1 = tuple_value (%T.loc9_10.1, %T.loc9_10.1) [symbolic = %tuple (constants.%tuple.771)]
// CHECK:STDOUT:   %T.as_type.loc9_29.1: type = facet_access_type %T.loc9_10.1 [symbolic = %T.as_type.loc9_29.1 (constants.%T.as_type.190bb7.1)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.as_type.loc9_29.1, %T.as_type.loc9_29.1) [symbolic = %tuple.type (constants.%tuple.type.f50)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %tuple.type [symbolic = %pattern_type (constants.%pattern_type.9f5)]
// CHECK:STDOUT:   %a.param_patt.loc9_22.2: @Same.%pattern_type (%pattern_type.9f5) = value_param_pattern [symbolic = %a.param_patt.loc9_22.2 (constants.%a.param_patt.4b6)]
// CHECK:STDOUT:   %a.patt.loc9_22.2: @Same.%pattern_type (%pattern_type.9f5) = wrapper_binding_pattern a, %a.param_patt.loc9_22.2 [symbolic = %a.patt.loc9_22.2 (constants.%a.patt.895)]
// CHECK:STDOUT:   %b.param_patt.loc9_33.2: @Same.%pattern_type (%pattern_type.9f5) = value_param_pattern [symbolic = %b.param_patt.loc9_33.2 (constants.%b.param_patt.d8d)]
// CHECK:STDOUT:   %b.patt.loc9_33.2: @Same.%pattern_type (%pattern_type.9f5) = wrapper_binding_pattern b, %b.param_patt.loc9_33.2 [symbolic = %b.patt.loc9_33.2 (constants.%b.patt.516)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc9: <witness> = require_complete_type %tuple.type [symbolic = %require_complete.loc9 (constants.%require_complete.f79)]
// CHECK:STDOUT:   %EqWith.type.loc10_12.2: type = facet_type <@EqWith, @EqWith(%tuple.type)> [symbolic = %EqWith.type.loc10_12.2 (constants.%EqWith.type.cbb)]
// CHECK:STDOUT:   %require_complete.loc10: <witness> = require_complete_type %EqWith.type.loc10_12.2 [symbolic = %require_complete.loc10 (constants.%require_complete.77c)]
// CHECK:STDOUT:   %EqWith.assoc_type: type = assoc_entity_type @EqWith, @EqWith(%tuple.type) [symbolic = %EqWith.assoc_type (constants.%EqWith.assoc_type.274)]
// CHECK:STDOUT:   %assoc0: @Same.%EqWith.assoc_type (%EqWith.assoc_type.274) = assoc_entity element0, imports.%Core.import_ref.def [symbolic = %assoc0 (constants.%assoc0.223)]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type, @EqWith, @EqWith(%tuple.type) [symbolic = %EqWith.lookup_impl_witness (constants.%EqWith.lookup_impl_witness.9af)]
// CHECK:STDOUT:   %EqWith.facet: @Same.%EqWith.type.loc10_12.2 (%EqWith.type.cbb) = facet_value %tuple.type, (%EqWith.lookup_impl_witness) [symbolic = %EqWith.facet (constants.%EqWith.facet.080)]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%tuple.type, %EqWith.facet) [symbolic = %EqWith.WithSelf.Equal.type (constants.%EqWith.WithSelf.Equal.type.74c)]
// CHECK:STDOUT:   %.loc10_12.2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type, %EqWith.facet [symbolic = %.loc10_12.2 (constants.%.7b5)]
// CHECK:STDOUT:   %impl.elem0.loc10_12.2: @Same.%.loc10_12.2 (%.7b5) = impl_witness_access %EqWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc10_12.2 (constants.%impl.elem0.b5f)]
// CHECK:STDOUT:   %specific_impl_fn.loc10_12.2: <specific function> = specific_impl_function %impl.elem0.loc10_12.2, @EqWith.WithSelf.Equal(%tuple.type, %EqWith.facet) [symbolic = %specific_impl_fn.loc10_12.2 (constants.%specific_impl_fn.397)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @Same.%tuple.type (%tuple.type.f50), %b.param: @Same.%tuple.type (%tuple.type.f50)) -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @Same.%tuple.type (%tuple.type.f50) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @Same.%tuple.type (%tuple.type.f50) = name_ref b, %b
// CHECK:STDOUT:     %EqWith.type.loc10_12.1: type = facet_type <@EqWith, @EqWith(constants.%tuple.type.f50)> [symbolic = %EqWith.type.loc10_12.2 (constants.%EqWith.type.cbb)]
// CHECK:STDOUT:     %.loc10_12.1: @Same.%EqWith.assoc_type (%EqWith.assoc_type.274) = specific_constant imports.%Core.import_ref.f86, @EqWith.WithSelf(constants.%tuple.type.f50, constants.%Self.bd1) [symbolic = %assoc0 (constants.%assoc0.223)]
// CHECK:STDOUT:     %Equal.ref: @Same.%EqWith.assoc_type (%EqWith.assoc_type.274) = name_ref Equal, %.loc10_12.1 [symbolic = %assoc0 (constants.%assoc0.223)]
// CHECK:STDOUT:     %impl.elem0.loc10_12.1: @Same.%.loc10_12.2 (%.7b5) = impl_witness_access constants.%EqWith.lookup_impl_witness.9af, element0 [symbolic = %impl.elem0.loc10_12.2 (constants.%impl.elem0.b5f)]
// CHECK:STDOUT:     %bound_method.loc10_12.1: <bound method> = bound_method %a.ref, %impl.elem0.loc10_12.1
// CHECK:STDOUT:     %specific_impl_fn.loc10_12.1: <specific function> = specific_impl_function %impl.elem0.loc10_12.1, @EqWith.WithSelf.Equal(constants.%tuple.type.f50, constants.%EqWith.facet.080) [symbolic = %specific_impl_fn.loc10_12.2 (constants.%specific_impl_fn.397)]
// CHECK:STDOUT:     %bound_method.loc10_12.2: <bound method> = bound_method %a.ref, %specific_impl_fn.loc10_12.1
// CHECK:STDOUT:     %EqWith.WithSelf.Equal.call: init bool = call %bound_method.loc10_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:     return %EqWith.WithSelf.Equal.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Before(%T.loc13_12.2: %Ordered.type, %U.loc13_29.2: %Ordered.type) {
// CHECK:STDOUT:   %T.patt.loc13_12.2: %pattern_type.9a587c.3 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc13_12.2 (constants.%T.patt.3a0592.3)]
// CHECK:STDOUT:   %T.loc13_12.1: %Ordered.type = symbolic_binding T, 0 [symbolic = %T.loc13_12.1 (constants.%T.f45530.2)]
// CHECK:STDOUT:   %U.patt.loc13_29.2: %pattern_type.9a587c.3 = symbolic_binding_pattern U, 1 [symbolic = %U.patt.loc13_29.2 (constants.%U.patt)]
// CHECK:STDOUT:   %U.loc13_29.1: %Ordered.type = symbolic_binding U, 1 [symbolic = %U.loc13_29.1 (constants.%U)]
// CHECK:STDOUT:   %tuple: %tuple.type.693f06.2 = tuple_value (%T.loc13_12.1, %U.loc13_29.1) [symbolic = %tuple (constants.%tuple.a01)]
// CHECK:STDOUT:   %T.as_type.loc13_53.1: type = facet_access_type %T.loc13_12.1 [symbolic = %T.as_type.loc13_53.1 (constants.%T.as_type.190bb7.2)]
// CHECK:STDOUT:   %U.as_type.loc13_53.1: type = facet_access_type %U.loc13_29.1 [symbolic = %U.as_type.loc13_53.1 (constants.%U.as_type)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.as_type.loc13_53.1, %U.as_type.loc13_53.1) [symbolic = %tuple.type (constants.%tuple.type.d09)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %tuple.type [symbolic = %pattern_type (constants.%pattern_type.05e)]
// CHECK:STDOUT:   %a.param_patt.loc13_46.2: @Before.%pattern_type (%pattern_type.05e) = value_param_pattern [symbolic = %a.param_patt.loc13_46.2 (constants.%a.param_patt.2ba)]
// CHECK:STDOUT:   %a.patt.loc13_46.2: @Before.%pattern_type (%pattern_type.05e) = wrapper_binding_pattern a, %a.param_patt.loc13_46.2 [symbolic = %a.patt.loc13_46.2 (constants.%a.patt.407)]
// CHECK:STDOUT:   %b.param_patt.loc13_57.2: @Before.%pattern_type (%pattern_type.05e) = value_param_pattern [symbolic = %b.param_patt.loc13_57.2 (constants.%b.param_patt.65a)]
// CHECK:STDOUT:   %b.patt.loc13_57.2: @Before.%pattern_type (%pattern_type.05e) = wrapper_binding_pattern b, %b.param_patt.loc13_57.2 [symbolic = %b.patt.loc13_57.2 (constants.%b.patt.816)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc13: <witness> = require_complete_type %tuple.type [symbolic = %require_complete.loc13 (constants.%require_complete.eca)]
// CHECK:STDOUT:   %OrderedWith.type.loc14_12.2: type = facet_type <@OrderedWith, @OrderedWith(%tuple.type)> [symbolic = %OrderedWith.type.loc14_12.2 (constants.%OrderedWith.type.bdd)]
// CHECK:STDOUT:   %require_complete.loc14: <witness> = require_complete_type %OrderedWith.type.loc14_12.2 [symbolic = %require_complete.loc14 (constants.%require_complete.574)]
// CHECK:STDOUT:   %OrderedWith.assoc_type: type = assoc_entity_type @OrderedWith, @OrderedWith(%tuple.type) [symbolic = %OrderedWith.assoc_type (constants.%OrderedWith.assoc_type.dca)]
// CHECK:STDOUT:   %assoc0: @Before.%OrderedWith.assoc_type (%OrderedWith.assoc_type.dca) = assoc_entity element0, imports.%Core.import_ref.b46 [symbolic = %assoc0 (constants.%assoc0.51d)]
// CHECK:STDOUT:   %OrderedWith.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type, @OrderedWith, @OrderedWith(%tuple.type) [symbolic = %OrderedWith.lookup_impl_witness (constants.%OrderedWith.lookup_impl_witness.697)]
// CHECK:STDOUT:   %OrderedWith.facet: @Before.%OrderedWith.type.loc14_12.2 (%OrderedWith.type.bdd) = facet_value %tuple.type, (%OrderedWith.lookup_impl_witness) [symbolic = %OrderedWith.facet (constants.%OrderedWith.facet.619)]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%tuple.type, %OrderedWith.facet) [symbolic = %OrderedWith.WithSelf.Less.type (constants.%OrderedWith.WithSelf.Less.type.8a3)]
// CHECK:STDOUT:   %.loc14_12.2: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type, %OrderedWith.facet [symbolic = %.loc14_12.2 (constants.%.223)]
// CHECK:STDOUT:   %impl.elem0.loc14_12.2: @Before.%.loc14_12.2 (%.223) = impl_witness_access %OrderedWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc14_12.2 (constants.%impl.elem0.836)]
// CHECK:STDOUT:   %specific_impl_fn.loc14_12.2: <specific function> = specific_impl_function %impl.elem0.loc14_12.2, @OrderedWith.WithSelf.Less(%tuple.type, %OrderedWith.facet) [symbolic = %specific_impl_fn.loc14_12.2 (constants.%specific_impl_fn.321)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @Before.%tuple.type (%tuple.type.d09), %b.param: @Before.%tuple.type (%tuple.type.d09)) -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @Before.%tuple.type (%tuple.type.d09) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @Before.%tuple.type (%tuple.type.d09) = name_ref b, %b
// CHECK:STDOUT:     %OrderedWith.type.loc14_12.1: type = facet_type <@OrderedWith, @OrderedWith(constants.%tuple.type.d09)> [symbolic = %OrderedWith.type.loc14_12.2 (constants.%OrderedWith.type.bdd)]
// CHECK:STDOUT:     %.loc14_12.1: @Before.%OrderedWith.assoc_type (%OrderedWith.assoc_type.dca) = specific_constant imports.%Core.import_ref.8cd, @OrderedWith.WithSelf(constants.%tuple.type.d09, constants.%Self.635) [symbolic = %assoc0 (constants.%assoc0.51d)]
// CHECK:STDOUT:     %Less.ref: @Before.%OrderedWith.assoc_type (%OrderedWith.assoc_type.dca) = name_ref Less, %.loc14_12.1 [symbolic = %assoc0 (constants.%assoc0.51d)]
// CHECK:STDOUT:     %impl.elem0.loc14_12.1: @Before.%.loc14_12.2 (%.223) = impl_witness_access constants.%OrderedWith.lookup_impl_witness.697, element0 [symbolic = %impl.elem0.loc14_12.2 (constants.%impl.elem0.836)]
// CHECK:STDOUT:     %bound_method.loc14_12.1: <bound method> = bound_method %a.ref, %impl.elem0.loc14_12.1
// CHECK:STDOUT:     %specific_impl_fn.loc14_12.1: <specific function> = specific_impl_function %impl.elem0.loc14_12.1, @OrderedWith.WithSelf.Less(constants.%tuple.type.d09, constants.%OrderedWith.facet.619) [symbolic = %specific_impl_fn.loc14_12.2 (constants.%specific_impl_fn.321)]
// CHECK:STDOUT:     %bound_method.loc14_12.2: <bound method> = bound_method %a.ref, %specific_impl_fn.loc14_12.1
// CHECK:STDOUT:     %OrderedWith.WithSelf.Less.call: init bool = call %bound_method.loc14_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:     return %OrderedWith.WithSelf.Less.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Dup(constants.%T.f84) {
// CHECK:STDOUT:   %T.patt.loc4_9.2 => constants.%T.patt.fe6
// CHECK:STDOUT:   %T.loc4_9.1 => constants.%T.f84
// CHECK:STDOUT:   %T.as_type.loc4_25.1 => constants.%T.as_type.c1c
// CHECK:STDOUT:   %pattern_type.loc4_23 => constants.%pattern_type.2c66b4.2
// CHECK:STDOUT:   %x.param_patt.loc4_23.2 => constants.%x.param_patt
// CHECK:STDOUT:   %x.patt.loc4_23.2 => constants.%x.patt.cec
// CHECK:STDOUT:   %tuple.loc4 => constants.%tuple.598
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.db8
// CHECK:STDOUT:   %.loc4_36.2 => constants.%.58c
// CHECK:STDOUT:   %pattern_type.loc4_36 => constants.%pattern_type.aac
// CHECK:STDOUT:   %return.param_patt.loc4_36.2 => constants.%return.param_patt.1c7
// CHECK:STDOUT:   %return.patt.loc4_28.2 => constants.%return.patt.e7a
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Same(constants.%T.f45530.1) {
// CHECK:STDOUT:   %T.patt.loc9_10.2 => constants.%T.patt.3a0592.2
// CHECK:STDOUT:   %T.loc9_10.1 => constants.%T.f45530.1
// CHECK:STDOUT:   %tuple => constants.%tuple.771
// CHECK:STDOUT:   %T.as_type.loc9_29.1 => constants.%T.as_type.190bb7.1
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.f50
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.9f5
// CHECK:STDOUT:   %a.param_patt.loc9_22.2 => constants.%a.param_patt.4b6
// CHECK:STDOUT:   %a.patt.loc9_22.2 => constants.%a.patt.895
// CHECK:STDOUT:   %b.param_patt.loc9_33.2 => constants.%b.param_patt.d8d
// CHECK:STDOUT:   %b.patt.loc9_33.2 => constants.%b.patt.516
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Before(constants.%T.f45530.2, constants.%U) {
// CHECK:STDOUT:   %T.patt.loc13_12.2 => constants.%T.patt.3a0592.3
// CHECK:STDOUT:   %T.loc13_12.1 => constants.%T.f45530.2
// CHECK:STDOUT:   %U.patt.loc13_29.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc13_29.1 => constants.%U
// CHECK:STDOUT:   %tuple => constants.%tuple.a01
// CHECK:STDOUT:   %T.as_type.loc13_53.1 => constants.%T.as_type.190bb7.2
// CHECK:STDOUT:   %U.as_type.loc13_53.1 => constants.%U.as_type
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.d09
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.05e
// CHECK:STDOUT:   %a.param_patt.loc13_46.2 => constants.%a.param_patt.2ba
// CHECK:STDOUT:   %a.patt.loc13_46.2 => constants.%a.patt.407
// CHECK:STDOUT:   %b.param_patt.loc13_57.2 => constants.%b.param_patt.65a
// CHECK:STDOUT:   %b.patt.loc13_57.2 => constants.%b.patt.816
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- eq_wider_facet.carbon = $eq_wider_facet
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Eq.type: type = facet_type <@Eq> [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %EqWith.type.686: type = facet_type <@EqWith, @EqWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.bd1: %EqWith.type.686 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.92e: type = assoc_entity_type @EqWith, @EqWith(%Other) [symbolic]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.4e5: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Other, %Self.bd1) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.74d: %EqWith.WithSelf.Equal.type.4e5 = struct_value () [symbolic]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %BitAndWith.type.a06: type = generic_interface_type @BitAndWith [concrete]
// CHECK:STDOUT:   %BitAndWith.generic: %BitAndWith.type.a06 = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndWith.type.7f7: type = facet_type <@BitAndWith, @BitAndWith(type)> [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness: <witness> = impl_witness imports.%BitAndWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %BitAndWith.facet: %BitAndWith.type.7f7 = facet_value type, (%BitAndWith.impl_witness) [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.1a6: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(type, %BitAndWith.facet) [concrete]
// CHECK:STDOUT:   %.b4e: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.1a6, %BitAndWith.facet [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.type: type = fn_type @type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op: %type.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound: <bound method> = bound_method %Eq.type, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type: type = facet_type <@Copy & @Eq> [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.dee276.1: type = pack_type %facet_type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.f66aac.1: type = pattern_type %pack_type.dee276.1 [symbolic]
// CHECK:STDOUT:   %T.patt.fcff5e.1: %pattern_type.f66aac.1 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.49b384.1: %pack_type.dee276.1 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.c7260c.1: %pattern_type.f66aac.1 = pack_expansion_pattern %T.patt.fcff5e.1, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.375b6f.1: %facet_type = pack_element %T.49b384.1, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.7dbd9d.1: type = tuple_type (%pack_type.dee276.1) [symbolic]
// CHECK:STDOUT:   %tuple.8465a0.1: %tuple.type.7dbd9d.1 = tuple_value (%T.49b384.1) [symbolic]
// CHECK:STDOUT:   %pack_type.8fe525.1: type = pack_type %T.49b384.1, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.e97d0c.1: type = tuple_type (%pack_type.8fe525.1) [symbolic]
// CHECK:STDOUT:   %pattern_type.605822.1: type = pattern_type %tuple.type.e97d0c.1 [symbolic]
// CHECK:STDOUT:   %a.param_patt.8cd: %pattern_type.605822.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.956: %pattern_type.605822.1 = wrapper_binding_pattern a, %a.param_patt.8cd [symbolic]
// CHECK:STDOUT:   %b.param_patt.a3e: %pattern_type.605822.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.ce0: %pattern_type.605822.1 = wrapper_binding_pattern b, %b.param_patt.a3e [symbolic]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Same.type: type = fn_type @Same [concrete]
// CHECK:STDOUT:   %Same: %Same.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.b74760.1: <witness> = require_complete_type %tuple.type.e97d0c.1 [symbolic]
// CHECK:STDOUT:   %EqWith.type.763: type = facet_type <@EqWith, @EqWith(%tuple.type.e97d0c.1)> [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.c78: type = assoc_entity_type @EqWith, @EqWith(%tuple.type.e97d0c.1) [symbolic]
// CHECK:STDOUT:   %assoc0.74c: %EqWith.assoc_type.c78 = assoc_entity element0, imports.%Core.import_ref.def [symbolic]
// CHECK:STDOUT:   %require_complete.607: <witness> = require_complete_type %EqWith.type.763 [symbolic]
// CHECK:STDOUT:   %assoc0.485f43.3: %EqWith.assoc_type.92e = assoc_entity element0, imports.%Core.import_ref.a05e82.3 [symbolic]
// CHECK:STDOUT:   %pack_type.c29: type = pack_type %Eq.type, %arity [symbolic]
// CHECK:STDOUT:   %T.621: %pack_type.c29 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.type.ef6: type = fn_type @tuple.type.as.EqWith.impl.Equal, @tuple.type.as.EqWith.impl(%arity, %T.621) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.bb8: %tuple.type.as.EqWith.impl.Equal.type.ef6 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness.46d: <witness> = lookup_impl_witness %tuple.type.e97d0c.1, @EqWith, @EqWith(%tuple.type.e97d0c.1) [symbolic]
// CHECK:STDOUT:   %EqWith.facet.5ae: %EqWith.type.763 = facet_value %tuple.type.e97d0c.1, (%EqWith.lookup_impl_witness.46d) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ba1: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%tuple.type.e97d0c.1, %EqWith.facet.5ae) [symbolic]
// CHECK:STDOUT:   %.046: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ba1, %EqWith.facet.5ae [symbolic]
// CHECK:STDOUT:   %impl.elem0.c54: %.046 = impl_witness_access %EqWith.lookup_impl_witness.46d, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.6db: <specific function> = specific_impl_function %impl.elem0.c54, @EqWith.WithSelf.Equal(%tuple.type.e97d0c.1, %EqWith.facet.5ae) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.2e0: type = tuple_type (%i32, bool) [concrete]
// CHECK:STDOUT:   %pattern_type.e6a: type = pattern_type %tuple.type.2e0 [concrete]
// CHECK:STDOUT:   %a.param_patt.10f: %pattern_type.e6a = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.018: %pattern_type.e6a = wrapper_binding_pattern a, %a.param_patt.10f [concrete]
// CHECK:STDOUT:   %b.param_patt.e5c: %pattern_type.e6a = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.192: %pattern_type.e6a = wrapper_binding_pattern b, %b.param_patt.e5c [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.8ea: type = pack_type %facet_type, %int_2 [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.802: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.c0a: %Int.as.EqWith.impl.Equal.type.802 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.9a0: <witness> = impl_witness imports.%EqWith.impl_witness_table.b09, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.add: %facet_type = facet_value %i32, (%EqWith.impl_witness.9a0, %Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.181: <witness> = impl_witness imports.%EqWith.impl_witness_table.ca4 [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.5e1: <witness> = impl_witness imports.%Copy.impl_witness_table.bda [concrete]
// CHECK:STDOUT:   %facet_value.21d: %facet_type = facet_value bool, (%EqWith.impl_witness.181, %Copy.impl_witness.5e1) [concrete]
// CHECK:STDOUT:   %.51b: %pack_type.8ea = pack_value (%facet_value.add, %facet_value.21d) [concrete]
// CHECK:STDOUT:   %pattern_type.488: type = pattern_type %pack_type.8ea [concrete]
// CHECK:STDOUT:   %T.patt.31f: %pattern_type.488 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.586: %pattern_type.488 = pack_expansion_pattern %T.patt.31f, %arity.patt [symbolic]
// CHECK:STDOUT:   %.3d3: %facet_type = pack_element %.51b, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.24a: type = tuple_type (%facet_type, %facet_type) [concrete]
// CHECK:STDOUT:   %tuple.22f: %tuple.type.24a = tuple_value (%facet_value.add, %facet_value.21d) [concrete]
// CHECK:STDOUT:   %pack_type.5a8: type = pack_type %.51b, %int_2 [concrete]
// CHECK:STDOUT:   %complete_type.7cb: <witness> = complete_type_witness %tuple.type.2e0 [concrete]
// CHECK:STDOUT:   %EqWith.type.866: type = facet_type <@EqWith, @EqWith(%tuple.type.2e0)> [concrete]
// CHECK:STDOUT:   %EqWith.assoc_type.042: type = assoc_entity_type @EqWith, @EqWith(%tuple.type.2e0) [concrete]
// CHECK:STDOUT:   %assoc0.e78: %EqWith.assoc_type.042 = assoc_entity element0, imports.%Core.import_ref.def [concrete]
// CHECK:STDOUT:   %complete_type.798: <witness> = complete_type_witness %EqWith.type.866 [concrete]
// CHECK:STDOUT:   %pack_type.8f6539.2: type = pack_type %Eq.type, %int_2 [concrete]
// CHECK:STDOUT:   %Eq.facet.4c6: %Eq.type = facet_value %i32, (%EqWith.impl_witness.9a0) [concrete]
// CHECK:STDOUT:   %Eq.facet.d6f: %Eq.type = facet_value bool, (%EqWith.impl_witness.181) [concrete]
// CHECK:STDOUT:   %.be2: %pack_type.8f6539.2 = pack_value (%Eq.facet.4c6, %Eq.facet.d6f) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.0b6: <witness> = impl_witness imports.%EqWith.impl_witness_table.1b3, @tuple.type.as.EqWith.impl(%int_2, %.be2) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3b5: %EqWith.type.866 = facet_value %tuple.type.2e0, (%EqWith.impl_witness.0b6) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.09d: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%tuple.type.2e0, %EqWith.facet.3b5) [concrete]
// CHECK:STDOUT:   %.2fb: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.09d, %EqWith.facet.3b5 [concrete]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.type.040: type = fn_type @tuple.type.as.EqWith.impl.Equal, @tuple.type.as.EqWith.impl(%int_2, %.be2) [concrete]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.6fd: %tuple.type.as.EqWith.impl.Equal.type.040 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %tuple.type.as.EqWith.impl.Equal.6fd, @tuple.type.as.EqWith.impl.Equal(%int_2, %.be2) [concrete]
// CHECK:STDOUT:   %bool.as.EqWith.impl.Equal.type: type = fn_type @bool.as.EqWith.impl.Equal [concrete]
// CHECK:STDOUT:   %bool.as.EqWith.impl.Equal: %bool.as.EqWith.impl.Equal.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Eq = %Core.Eq
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .BitAndWith = %Core.BitAndWith
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Eq: type = import_ref Core//prelude/operators/comparison, Eq, loaded [concrete = constants.%Eq.type]
// CHECK:STDOUT:   %Core.import_ref.f86: @EqWith.WithSelf.%EqWith.assoc_type (%EqWith.assoc_type.92e) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%assoc0 (constants.%assoc0.485f43.3)]
// CHECK:STDOUT:   %Core.import_ref.def: @EqWith.WithSelf.%EqWith.WithSelf.Equal.type (%EqWith.WithSelf.Equal.type.4e5) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%EqWith.WithSelf.Equal (constants.%EqWith.WithSelf.Equal.74d)]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.BitAndWith: %BitAndWith.type.a06 = import_ref Core//prelude/operators/bitwise, BitAndWith, loaded [concrete = constants.%BitAndWith.generic]
// CHECK:STDOUT:   %Core.import_ref.05b = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9c34: %type.as.BitAndWith.impl.Op.type = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table = impl_witness_table (%Core.import_ref.05b, %Core.import_ref.9c34), @type.as.BitAndWith.impl [concrete]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.a05e82.3 = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.c13: @tuple.type.as.EqWith.impl.%tuple.type.as.EqWith.impl.Equal.type (%tuple.type.as.EqWith.impl.Equal.type.ef6) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @tuple.type.as.EqWith.impl.%tuple.type.as.EqWith.impl.Equal (constants.%tuple.type.as.EqWith.impl.Equal.bb8)]
// CHECK:STDOUT:   %Core.import_ref.b07 = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.1b3 = impl_witness_table (%Core.import_ref.c13, %Core.import_ref.b07), @tuple.type.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.import_ref.35a: @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.802) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.c0a)]
// CHECK:STDOUT:   %Core.import_ref.6f7 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.b09 = impl_witness_table (%Core.import_ref.35a, %Core.import_ref.6f7), @Int.as.EqWith.impl.add [concrete]
// CHECK:STDOUT:   %Core.import_ref.6e2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.6e2), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.a87: %bool.as.EqWith.impl.Equal.type = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.EqWith.impl.Equal]
// CHECK:STDOUT:   %Core.import_ref.e3a = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.ca4 = impl_witness_table (%Core.import_ref.a87, %Core.import_ref.e3a), @bool.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.bbf = import_ref Core//prelude/copy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.bda = impl_witness_table (%Core.import_ref.bbf), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Same.decl: %Same.type = fn_decl @Same [concrete = constants.%Same] {
// CHECK:STDOUT:     %arity.patt.loc4_9.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc4_9.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc4_19.1: @Same.%pattern_type.loc4_19 (%pattern_type.f66aac.1) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc4_19.2 (constants.%T.patt.fcff5e.1)]
// CHECK:STDOUT:     %.loc4_9.1: @Same.%pattern_type.loc4_19 (%pattern_type.f66aac.1) = pack_expansion_pattern %T.patt.loc4_19.1, %arity.patt.loc4_9.1 [symbolic = %.loc4_9.2 (constants.%.c7260c.1)]
// CHECK:STDOUT:     %a.param_patt.loc4_43.1: @Same.%pattern_type.loc4_43 (%pattern_type.605822.1) = value_param_pattern [symbolic = %a.param_patt.loc4_43.2 (constants.%a.param_patt.8cd)]
// CHECK:STDOUT:     %a.patt.loc4_43.1: @Same.%pattern_type.loc4_43 (%pattern_type.605822.1) = wrapper_binding_pattern a, %a.param_patt.loc4_43.1 [symbolic = %a.patt.loc4_43.2 (constants.%a.patt.956)]
// CHECK:STDOUT:     %b.param_patt.loc4_60.1: @Same.%pattern_type.loc4_43 (%pattern_type.605822.1) = value_param_pattern [symbolic = %b.param_patt.loc4_60.2 (constants.%b.param_patt.a3e)]
// CHECK:STDOUT:     %b.patt.loc4_60.1: @Same.%pattern_type.loc4_43 (%pattern_type.605822.1) = wrapper_binding_pattern b, %b.param_patt.loc4_60.1 [symbolic = %b.patt.loc4_60.2 (constants.%b.patt.ce0)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc5_8.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc5_8.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc5_8.2: Core.Form = init_form %.loc5_8.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %arity.loc4_9.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc4_9.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc4_29.1: type = splice_block %.loc4_29.3 [concrete = constants.%facet_type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref.loc4_21: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Eq.ref: type = name_ref Eq, imports.%Core.Eq [concrete = constants.%Eq.type]
// CHECK:STDOUT:       %Core.ref.loc4_31: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:       %impl.elem1: %.b4e = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method.loc4: <bound method> = bound_method %Eq.ref, %impl.elem1 [concrete = constants.%type.as.BitAndWith.impl.Op.bound]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call: init type = call %bound_method.loc4(%Eq.ref, %Copy.ref) [concrete = constants.%facet_type]
// CHECK:STDOUT:       %.loc4_29.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call [concrete = constants.%facet_type]
// CHECK:STDOUT:       %.loc4_29.3: type = converted %type.as.BitAndWith.impl.Op.call, %.loc4_29.2 [concrete = constants.%facet_type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc4_19.2: @Same.%pack_type.loc4_19 (%pack_type.dee276.1) = symbolic_binding T, 1 [symbolic = %T.loc4_19.1 (constants.%T.49b384.1)]
// CHECK:STDOUT:     %a.param: @Same.%tuple.type.loc4_56.2 (%tuple.type.e97d0c.1) = value_param call_param0
// CHECK:STDOUT:     %.loc4_56.1: type = splice_block %.loc4_56.3 [symbolic = %tuple.type.loc4_56.2 (constants.%tuple.type.e97d0c.1)] {
// CHECK:STDOUT:       %.loc4_56.2: @Same.%tuple.type.loc4_56.1 (%tuple.type.7dbd9d.1) = tuple_literal (constants.%T.49b384.1) [symbolic = %tuple (constants.%tuple.8465a0.1)]
// CHECK:STDOUT:       %.loc4_56.3: type = converted %.loc4_56.2, constants.%tuple.type.e97d0c.1 [symbolic = %tuple.type.loc4_56.2 (constants.%tuple.type.e97d0c.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: @Same.%tuple.type.loc4_56.2 (%tuple.type.e97d0c.1) = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: @Same.%tuple.type.loc4_56.2 (%tuple.type.e97d0c.1) = value_param call_param1
// CHECK:STDOUT:     %.loc4_73.1: type = splice_block %.loc4_73.3 [symbolic = %tuple.type.loc4_56.2 (constants.%tuple.type.e97d0c.1)] {
// CHECK:STDOUT:       %.loc4_73.2: @Same.%tuple.type.loc4_56.1 (%tuple.type.7dbd9d.1) = tuple_literal (constants.%T.49b384.1) [symbolic = %tuple (constants.%tuple.8465a0.1)]
// CHECK:STDOUT:       %.loc4_73.3: type = converted %.loc4_73.2, constants.%tuple.type.e97d0c.1 [symbolic = %tuple.type.loc4_56.2 (constants.%tuple.type.e97d0c.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: @Same.%tuple.type.loc4_56.2 (%tuple.type.e97d0c.1) = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Same(%arity.loc4_9.2: Core.IntLiteral, %T.loc4_19.2: @Same.%pack_type.loc4_19 (%pack_type.dee276.1)) {
// CHECK:STDOUT:   %arity.patt.loc4_9.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc4_9.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc4_9.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc4_9.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc4_19: type = pack_type constants.%facet_type, %arity.loc4_9.1 [symbolic = %pack_type.loc4_19 (constants.%pack_type.dee276.1)]
// CHECK:STDOUT:   %pattern_type.loc4_19: type = pattern_type %pack_type.loc4_19 [symbolic = %pattern_type.loc4_19 (constants.%pattern_type.f66aac.1)]
// CHECK:STDOUT:   %T.patt.loc4_19.2: @Same.%pattern_type.loc4_19 (%pattern_type.f66aac.1) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc4_19.2 (constants.%T.patt.fcff5e.1)]
// CHECK:STDOUT:   %T.loc4_19.1: @Same.%pack_type.loc4_19 (%pack_type.dee276.1) = symbolic_binding T, 1 [symbolic = %T.loc4_19.1 (constants.%T.49b384.1)]
// CHECK:STDOUT:   %.loc4_9.2: @Same.%pattern_type.loc4_19 (%pattern_type.f66aac.1) = pack_expansion_pattern %T.patt.loc4_19.2, %arity.patt.loc4_9.2 [symbolic = %.loc4_9.2 (constants.%.c7260c.1)]
// CHECK:STDOUT:   %.loc4_50.1: Core.IntLiteral = pack_index [symbolic = %.loc4_50.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc4_50.2: %facet_type = pack_element %T.loc4_19.1, %.loc4_50.1 [symbolic = %.loc4_50.2 (constants.%.375b6f.1)]
// CHECK:STDOUT:   %tuple.type.loc4_56.1: type = tuple_type (%pack_type.loc4_19) [symbolic = %tuple.type.loc4_56.1 (constants.%tuple.type.7dbd9d.1)]
// CHECK:STDOUT:   %tuple: @Same.%tuple.type.loc4_56.1 (%tuple.type.7dbd9d.1) = tuple_value (%T.loc4_19.1) [symbolic = %tuple (constants.%tuple.8465a0.1)]
// CHECK:STDOUT:   %pack_type.loc4_56: type = pack_type %T.loc4_19.1, %arity.loc4_9.1 [symbolic = %pack_type.loc4_56 (constants.%pack_type.8fe525.1)]
// CHECK:STDOUT:   %tuple.type.loc4_56.2: type = tuple_type (%pack_type.loc4_56) [symbolic = %tuple.type.loc4_56.2 (constants.%tuple.type.e97d0c.1)]
// CHECK:STDOUT:   %pattern_type.loc4_43: type = pattern_type %tuple.type.loc4_56.2 [symbolic = %pattern_type.loc4_43 (constants.%pattern_type.605822.1)]
// CHECK:STDOUT:   %a.param_patt.loc4_43.2: @Same.%pattern_type.loc4_43 (%pattern_type.605822.1) = value_param_pattern [symbolic = %a.param_patt.loc4_43.2 (constants.%a.param_patt.8cd)]
// CHECK:STDOUT:   %a.patt.loc4_43.2: @Same.%pattern_type.loc4_43 (%pattern_type.605822.1) = wrapper_binding_pattern a, %a.param_patt.loc4_43.2 [symbolic = %a.patt.loc4_43.2 (constants.%a.patt.956)]
// CHECK:STDOUT:   %b.param_patt.loc4_60.2: @Same.%pattern_type.loc4_43 (%pattern_type.605822.1) = value_param_pattern [symbolic = %b.param_patt.loc4_60.2 (constants.%b.param_patt.a3e)]
// CHECK:STDOUT:   %b.patt.loc4_60.2: @Same.%pattern_type.loc4_43 (%pattern_type.605822.1) = wrapper_binding_pattern b, %b.param_patt.loc4_60.2 [symbolic = %b.patt.loc4_60.2 (constants.%b.patt.ce0)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc4: <witness> = require_complete_type %tuple.type.loc4_56.2 [symbolic = %require_complete.loc4 (constants.%require_complete.b74760.1)]
// CHECK:STDOUT:   %EqWith.type.loc6_12.2: type = facet_type <@EqWith, @EqWith(%tuple.type.loc4_56.2)> [symbolic = %EqWith.type.loc6_12.2 (constants.%EqWith.type.763)]
// CHECK:STDOUT:   %require_complete.loc6: <witness> = require_complete_type %EqWith.type.loc6_12.2 [symbolic = %require_complete.loc6 (constants.%require_complete.607)]
// CHECK:STDOUT:   %EqWith.assoc_type: type = assoc_entity_type @EqWith, @EqWith(%tuple.type.loc4_56.2) [symbolic = %EqWith.assoc_type (constants.%EqWith.assoc_type.c78)]
// CHECK:STDOUT:   %assoc0: @Same.%EqWith.assoc_type (%EqWith.assoc_type.c78) = assoc_entity element0, imports.%Core.import_ref.def [symbolic = %assoc0 (constants.%assoc0.74c)]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type.loc4_56.2, @EqWith, @EqWith(%tuple.type.loc4_56.2) [symbolic = %EqWith.lookup_impl_witness (constants.%EqWith.lookup_impl_witness.46d)]
// CHECK:STDOUT:   %EqWith.facet: @Same.%EqWith.type.loc6_12.2 (%EqWith.type.763) = facet_value %tuple.type.loc4_56.2, (%EqWith.lookup_impl_witness) [symbolic = %EqWith.facet (constants.%EqWith.facet.5ae)]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%tuple.type.loc4_56.2, %EqWith.facet) [symbolic = %EqWith.WithSelf.Equal.type (constants.%EqWith.WithSelf.Equal.type.ba1)]
// CHECK:STDOUT:   %.loc6_12.2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type, %EqWith.facet [symbolic = %.loc6_12.2 (constants.%.046)]
// CHECK:STDOUT:   %impl.elem0.loc6_12.2: @Same.%.loc6_12.2 (%.046) = impl_witness_access %EqWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc6_12.2 (constants.%impl.elem0.c54)]
// CHECK:STDOUT:   %specific_impl_fn.loc6_12.2: <specific function> = specific_impl_function %impl.elem0.loc6_12.2, @EqWith.WithSelf.Equal(%tuple.type.loc4_56.2, %EqWith.facet) [symbolic = %specific_impl_fn.loc6_12.2 (constants.%specific_impl_fn.6db)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @Same.%tuple.type.loc4_56.2 (%tuple.type.e97d0c.1), %b.param: @Same.%tuple.type.loc4_56.2 (%tuple.type.e97d0c.1)) -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @Same.%tuple.type.loc4_56.2 (%tuple.type.e97d0c.1) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @Same.%tuple.type.loc4_56.2 (%tuple.type.e97d0c.1) = name_ref b, %b
// CHECK:STDOUT:     %EqWith.type.loc6_12.1: type = facet_type <@EqWith, @EqWith(constants.%tuple.type.e97d0c.1)> [symbolic = %EqWith.type.loc6_12.2 (constants.%EqWith.type.763)]
// CHECK:STDOUT:     %.loc6_12.1: @Same.%EqWith.assoc_type (%EqWith.assoc_type.c78) = specific_constant imports.%Core.import_ref.f86, @EqWith.WithSelf(constants.%tuple.type.e97d0c.1, constants.%Self.bd1) [symbolic = %assoc0 (constants.%assoc0.74c)]
// CHECK:STDOUT:     %Equal.ref: @Same.%EqWith.assoc_type (%EqWith.assoc_type.c78) = name_ref Equal, %.loc6_12.1 [symbolic = %assoc0 (constants.%assoc0.74c)]
// CHECK:STDOUT:     %impl.elem0.loc6_12.1: @Same.%.loc6_12.2 (%.046) = impl_witness_access constants.%EqWith.lookup_impl_witness.46d, element0 [symbolic = %impl.elem0.loc6_12.2 (constants.%impl.elem0.c54)]
// CHECK:STDOUT:     %bound_method.loc6_12.1: <bound method> = bound_method %a.ref, %impl.elem0.loc6_12.1
// CHECK:STDOUT:     %specific_impl_fn.loc6_12.1: <specific function> = specific_impl_function %impl.elem0.loc6_12.1, @EqWith.WithSelf.Equal(constants.%tuple.type.e97d0c.1, constants.%EqWith.facet.5ae) [symbolic = %specific_impl_fn.loc6_12.2 (constants.%specific_impl_fn.6db)]
// CHECK:STDOUT:     %bound_method.loc6_12.2: <bound method> = bound_method %a.ref, %specific_impl_fn.loc6_12.1
// CHECK:STDOUT:     %EqWith.WithSelf.Equal.call: init bool = call %bound_method.loc6_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:     return %EqWith.WithSelf.Equal.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Same(constants.%arity, constants.%T.49b384.1) {
// CHECK:STDOUT:   %arity.patt.loc4_9.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc4_9.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc4_19 => constants.%pack_type.dee276.1
// CHECK:STDOUT:   %pattern_type.loc4_19 => constants.%pattern_type.f66aac.1
// CHECK:STDOUT:   %T.patt.loc4_19.2 => constants.%T.patt.fcff5e.1
// CHECK:STDOUT:   %T.loc4_19.1 => constants.%T.49b384.1
// CHECK:STDOUT:   %.loc4_9.2 => constants.%.c7260c.1
// CHECK:STDOUT:   %.loc4_50.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc4_50.2 => constants.%.375b6f.1
// CHECK:STDOUT:   %tuple.type.loc4_56.1 => constants.%tuple.type.7dbd9d.1
// CHECK:STDOUT:   %tuple => constants.%tuple.8465a0.1
// CHECK:STDOUT:   %pack_type.loc4_56 => constants.%pack_type.8fe525.1
// CHECK:STDOUT:   %tuple.type.loc4_56.2 => constants.%tuple.type.e97d0c.1
// CHECK:STDOUT:   %pattern_type.loc4_43 => constants.%pattern_type.605822.1
// CHECK:STDOUT:   %a.param_patt.loc4_43.2 => constants.%a.param_patt.8cd
// CHECK:STDOUT:   %a.patt.loc4_43.2 => constants.%a.patt.956
// CHECK:STDOUT:   %b.param_patt.loc4_60.2 => constants.%b.param_patt.a3e
// CHECK:STDOUT:   %b.patt.loc4_60.2 => constants.%b.patt.ce0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Same(constants.%int_2, constants.%.51b) {
// CHECK:STDOUT:   %arity.patt.loc4_9.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc4_9.1 => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc4_19 => constants.%pack_type.8ea
// CHECK:STDOUT:   %pattern_type.loc4_19 => constants.%pattern_type.488
// CHECK:STDOUT:   %T.patt.loc4_19.2 => constants.%T.patt.31f
// CHECK:STDOUT:   %T.loc4_19.1 => constants.%.51b
// CHECK:STDOUT:   %.loc4_9.2 => constants.%.586
// CHECK:STDOUT:   %.loc4_50.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc4_50.2 => constants.%.3d3
// CHECK:STDOUT:   %tuple.type.loc4_56.1 => constants.%tuple.type.24a
// CHECK:STDOUT:   %tuple => constants.%tuple.22f
// CHECK:STDOUT:   %pack_type.loc4_56 => constants.%pack_type.5a8
// CHECK:STDOUT:   %tuple.type.loc4_56.2 => constants.%tuple.type.2e0
// CHECK:STDOUT:   %pattern_type.loc4_43 => constants.%pattern_type.e6a
// CHECK:STDOUT:   %a.param_patt.loc4_43.2 => constants.%a.param_patt.10f
// CHECK:STDOUT:   %a.patt.loc4_43.2 => constants.%a.patt.018
// CHECK:STDOUT:   %b.param_patt.loc4_60.2 => constants.%b.param_patt.e5c
// CHECK:STDOUT:   %b.patt.loc4_60.2 => constants.%b.patt.192
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc4 => constants.%complete_type.7cb
// CHECK:STDOUT:   %EqWith.type.loc6_12.2 => constants.%EqWith.type.866
// CHECK:STDOUT:   %require_complete.loc6 => constants.%complete_type.798
// CHECK:STDOUT:   %EqWith.assoc_type => constants.%EqWith.assoc_type.042
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.e78
// CHECK:STDOUT:   %EqWith.lookup_impl_witness => constants.%EqWith.impl_witness.0b6
// CHECK:STDOUT:   %EqWith.facet => constants.%EqWith.facet.3b5
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type => constants.%EqWith.WithSelf.Equal.type.09d
// CHECK:STDOUT:   %.loc6_12.2 => constants.%.2fb
// CHECK:STDOUT:   %impl.elem0.loc6_12.2 => constants.%tuple.type.as.EqWith.impl.Equal.6fd
// CHECK:STDOUT:   %specific_impl_fn.loc6_12.2 => constants.%tuple.type.as.EqWith.impl.Equal.specific_fn
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- forward_wider_facet.carbon = $forward_wider_facet
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.dee276.1: type = pack_type %Copy.type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.f66aac.1: type = pattern_type %pack_type.dee276.1 [symbolic]
// CHECK:STDOUT:   %U.patt.fcf: %pattern_type.f66aac.1 = symbolic_binding_pattern U, 1 [symbolic]
// CHECK:STDOUT:   %U.49b: %pack_type.dee276.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %.c7260c.1: %pattern_type.f66aac.1 = pack_expansion_pattern %U.patt.fcf, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.375b6f.1: %Copy.type = pack_element %U.49b, %.4ee [symbolic]
// CHECK:STDOUT:   %pack_type.8fe525.1: type = pack_type %U.49b, %arity [symbolic]
// CHECK:STDOUT:   %TakeTuple.type: type = fn_type @TakeTuple [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %TakeTuple: %TakeTuple.type = struct_value () [concrete]
// CHECK:STDOUT:   %pack_type.c29: type = pack_type type, %arity [symbolic]
// CHECK:STDOUT:   %TakeTypes.type: type = fn_type @TakeTypes [concrete]
// CHECK:STDOUT:   %TakeTypes: %TakeTypes.type = struct_value () [concrete]
// CHECK:STDOUT:   %TakeOne.type: type = fn_type @TakeOne [concrete]
// CHECK:STDOUT:   %TakeOne: %TakeOne.type = struct_value () [concrete]
// CHECK:STDOUT:   %as_type.bf997a.1: type = facet_access_type %.375b6f.1 [symbolic]
// CHECK:STDOUT:   %pattern_type.550da3.1: type = pattern_type %pack_type.8fe525.1 [symbolic]
// CHECK:STDOUT:   %u.param_patt.0459bf.1: %pattern_type.550da3.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %u.patt.17f2e6.1: %pattern_type.550da3.1 = wrapper_binding_pattern u, %u.param_patt.0459bf.1 [symbolic]
// CHECK:STDOUT:   %.a57364.1: %pattern_type.550da3.1 = pack_expansion_pattern %u.patt.17f2e6.1, invalid [symbolic]
// CHECK:STDOUT:   %u.patt.17f2e6.2: %pattern_type.550da3.1 = wrapper_binding_pattern u, %u.param_patt.0459bf.1 [symbolic]
// CHECK:STDOUT:   %.a57364.2: %pattern_type.550da3.1 = pack_expansion_pattern %u.patt.17f2e6.2, invalid [symbolic]
// CHECK:STDOUT:   %TakePack.type: type = fn_type @TakePack [concrete]
// CHECK:STDOUT:   %TakePack: %TakePack.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.6607ff.1: <witness> = require_complete_type %pack_type.8fe525.1 [symbolic]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %BitAndWith.type.a06: type = generic_interface_type @BitAndWith [concrete]
// CHECK:STDOUT:   %BitAndWith.generic: %BitAndWith.type.a06 = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndWith.type.7f7: type = facet_type <@BitAndWith, @BitAndWith(type)> [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness: <witness> = impl_witness imports.%BitAndWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %BitAndWith.facet: %BitAndWith.type.7f7 = facet_value type, (%BitAndWith.impl_witness) [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.1a6: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(type, %BitAndWith.facet) [concrete]
// CHECK:STDOUT:   %.b4e: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.1a6, %BitAndWith.facet [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.type: type = fn_type @type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op: %type.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound: <bound method> = bound_method %Copy.type, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type.bd0: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %pack_type.dee276.2: type = pack_type %facet_type.bd0, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.f66aac.2: type = pattern_type %pack_type.dee276.2 [symbolic]
// CHECK:STDOUT:   %T.patt.fcff5e.1: %pattern_type.f66aac.2 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.49b384.1: %pack_type.dee276.2 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.c7260c.2: %pattern_type.f66aac.2 = pack_expansion_pattern %T.patt.fcff5e.1, %arity.patt [symbolic]
// CHECK:STDOUT:   %.375b6f.2: %facet_type.bd0 = pack_element %T.49b384.1, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.7dbd9d.2: type = tuple_type (%pack_type.dee276.2) [symbolic]
// CHECK:STDOUT:   %tuple.8465a0.2: %tuple.type.7dbd9d.2 = tuple_value (%T.49b384.1) [symbolic]
// CHECK:STDOUT:   %pack_type.8fe525.2: type = pack_type %T.49b384.1, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.e97d0c.2: type = tuple_type (%pack_type.8fe525.2) [symbolic]
// CHECK:STDOUT:   %pattern_type.605822.2: type = pattern_type %tuple.type.e97d0c.2 [symbolic]
// CHECK:STDOUT:   %t.param_patt.288: %pattern_type.605822.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt.2ac: %pattern_type.605822.2 = wrapper_binding_pattern t, %t.param_patt.288 [symbolic]
// CHECK:STDOUT:   %ForwardTuple.type: type = fn_type @ForwardTuple [concrete]
// CHECK:STDOUT:   %ForwardTuple: %ForwardTuple.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.b74760.2: <witness> = require_complete_type %tuple.type.e97d0c.2 [symbolic]
// CHECK:STDOUT:   %require_complete.769: <witness> = require_complete_type %pack_type.dee276.1 [symbolic]
// CHECK:STDOUT:   %as_type.bf997a.2: type = facet_access_type %.375b6f.2 [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.5fe2c7.2: <witness> = lookup_impl_witness %.375b6f.2, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.630: %Copy.type = facet_value %as_type.bf997a.2, (%Copy.lookup_impl_witness.5fe2c7.2) [symbolic]
// CHECK:STDOUT:   %.e43: %pack_type.dee276.1 = pack_facet_value %T.49b384.1 [symbolic]
// CHECK:STDOUT:   %TakeTuple.specific_fn.23b: <specific function> = specific_function %TakeTuple, @TakeTuple(%arity, %.e43) [symbolic]
// CHECK:STDOUT:   %require_complete.03d: <witness> = require_complete_type %pack_type.c29 [symbolic]
// CHECK:STDOUT:   %.229: %pack_type.c29 = pack_facet_value %T.49b384.1 [symbolic]
// CHECK:STDOUT:   %TakeTypes.specific_fn.8d7: <specific function> = specific_function %TakeTypes, @TakeTypes(%arity, %.229) [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.dc6: <witness> = lookup_impl_witness %tuple.type.e97d0c.2, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.246: %Copy.type = facet_value %tuple.type.e97d0c.2, (%Copy.lookup_impl_witness.dc6) [symbolic]
// CHECK:STDOUT:   %TakeOne.specific_fn.b36: <specific function> = specific_function %TakeOne, @TakeOne(%Copy.facet.246) [symbolic]
// CHECK:STDOUT:   %pattern_type.550da3.3: type = pattern_type %pack_type.8fe525.2 [symbolic]
// CHECK:STDOUT:   %x.param_patt.da7: %pattern_type.550da3.3 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.c61: %pattern_type.550da3.3 = wrapper_binding_pattern x, %x.param_patt.da7 [symbolic]
// CHECK:STDOUT:   %.c31: %pattern_type.550da3.3 = pack_expansion_pattern %x.patt.c61, invalid [symbolic]
// CHECK:STDOUT:   %ForwardPack.type: type = fn_type @ForwardPack [concrete]
// CHECK:STDOUT:   %ForwardPack: %ForwardPack.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.6607ff.3: <witness> = require_complete_type %pack_type.8fe525.2 [symbolic]
// CHECK:STDOUT:   %u.param_patt.0459bf.2: %pattern_type.550da3.3 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %u.patt.17f2e6.3: %pattern_type.550da3.3 = wrapper_binding_pattern u, %u.param_patt.0459bf.2 [symbolic]
// CHECK:STDOUT:   %.a57364.3: %pattern_type.550da3.3 = pack_expansion_pattern %u.patt.17f2e6.3, invalid [symbolic]
// CHECK:STDOUT:   %TakePack.specific_fn.5cf: <specific function> = specific_function %TakePack, @TakePack(%arity, %.e43) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %As.type.116: type = generic_interface_type @As [concrete]
// CHECK:STDOUT:   %As.generic: %As.type.116 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.2e0: type = tuple_type (%i32, bool) [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.8f6: type = pack_type type, %int_2.ecc [concrete]
// CHECK:STDOUT:   %.0c3: %pack_type.8f6 = pack_value (%i32, bool) [concrete]
// CHECK:STDOUT:   %pack_type.8ea137.1: type = pack_type %facet_type.bd0, %int_2.ecc [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_32.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %facet_value.ec7: %facet_type.bd0 = facet_value %i32, (%Copy.impl_witness.8af, %DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.5e1: <witness> = impl_witness imports.%Copy.impl_witness_table.bda [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_32.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a87: %SubobjectDestroy.type = facet_value bool, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.778: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a87) [concrete]
// CHECK:STDOUT:   %facet_value.9e8: %facet_type.bd0 = facet_value bool, (%Copy.impl_witness.5e1, %DestroyImpl.impl_witness.778, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %.a59: %pack_type.8ea137.1 = pack_value (%facet_value.ec7, %facet_value.9e8) [concrete]
// CHECK:STDOUT:   %pattern_type.4881c5.1: type = pattern_type %pack_type.8ea137.1 [concrete]
// CHECK:STDOUT:   %T.patt.31fb4b.1: %pattern_type.4881c5.1 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.586726.1: %pattern_type.4881c5.1 = pack_expansion_pattern %T.patt.31fb4b.1, %arity.patt [symbolic]
// CHECK:STDOUT:   %.9f0b: %facet_type.bd0 = pack_element %.a59, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.24a5ba.1: type = tuple_type (%facet_type.bd0, %facet_type.bd0) [concrete]
// CHECK:STDOUT:   %tuple.960: %tuple.type.24a5ba.1 = tuple_value (%facet_value.ec7, %facet_value.9e8) [concrete]
// CHECK:STDOUT:   %pack_type.054: type = pack_type %.a59, %int_2.ecc [concrete]
// CHECK:STDOUT:   %pattern_type.e6a: type = pattern_type %tuple.type.2e0 [concrete]
// CHECK:STDOUT:   %t.param_patt.a08: %pattern_type.e6a = value_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.15b: %pattern_type.e6a = wrapper_binding_pattern t, %t.param_patt.a08 [concrete]
// CHECK:STDOUT:   %as_type.47e: type = facet_access_type %.9f0b [symbolic]
// CHECK:STDOUT:   %pattern_type.889: type = pattern_type %pack_type.054 [concrete]
// CHECK:STDOUT:   %x.param_patt.579: %pattern_type.889 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.ee3: %pattern_type.889 = wrapper_binding_pattern x, %x.param_patt.579 [concrete]
// CHECK:STDOUT:   %.d6c: %pattern_type.889 = pack_expansion_pattern %x.patt.ee3, invalid [concrete]
// CHECK:STDOUT:   %complete_type.7cb: <witness> = complete_type_witness %tuple.type.2e0 [concrete]
// CHECK:STDOUT:   %pack_type.8ea137.2: type = pack_type %Copy.type, %int_2.ecc [concrete]
// CHECK:STDOUT:   %complete_type.08d: <witness> = complete_type_witness %pack_type.8ea137.2 [concrete]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.182: <witness> = lookup_impl_witness %.9f0b, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.133: %Copy.type = facet_value %as_type.47e, (%Copy.lookup_impl_witness.182) [symbolic]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.facet.7af: %Copy.type = facet_value bool, (%Copy.impl_witness.5e1) [concrete]
// CHECK:STDOUT:   %.ed0: %pack_type.8ea137.2 = pack_value (%Copy.facet.95d, %Copy.facet.7af) [concrete]
// CHECK:STDOUT:   %pattern_type.4881c5.2: type = pattern_type %pack_type.8ea137.2 [concrete]
// CHECK:STDOUT:   %U.patt.31f: %pattern_type.4881c5.2 = symbolic_binding_pattern U, 1 [symbolic]
// CHECK:STDOUT:   %.586726.2: %pattern_type.4881c5.2 = pack_expansion_pattern %U.patt.31f, %arity.patt [symbolic]
// CHECK:STDOUT:   %.e33: %Copy.type = pack_element %.ed0, %.4ee [symbolic]
// CHECK:STDOUT:   %pack_type.d50: type = pack_type %.ed0, %int_2.ecc [concrete]
// CHECK:STDOUT:   %TakeTuple.specific_fn.5f4: <specific function> = specific_function %TakeTuple, @TakeTuple(%int_2.ecc, %.ed0) [concrete]
// CHECK:STDOUT:   %complete_type.907: <witness> = complete_type_witness %pack_type.8f6 [concrete]
// CHECK:STDOUT:   %TakeTypes.specific_fn.7f1: <specific function> = specific_function %TakeTypes, @TakeTypes(%int_2.ecc, %.0c3) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.a16: <witness> = impl_witness imports.%Copy.impl_witness_table.3fa, @tuple.type.as.Copy.impl(%int_2.ecc, %.ed0) [concrete]
// CHECK:STDOUT:   %Copy.facet.8d1: %Copy.type = facet_value %tuple.type.2e0, (%Copy.impl_witness.a16) [concrete]
// CHECK:STDOUT:   %TakeOne.specific_fn.ddf: <specific function> = specific_function %TakeOne, @TakeOne(%Copy.facet.8d1) [concrete]
// CHECK:STDOUT:   %complete_type.0d7: <witness> = complete_type_witness %pack_type.054 [concrete]
// CHECK:STDOUT:   %as_type.b9d: type = facet_access_type %.e33 [symbolic]
// CHECK:STDOUT:   %pattern_type.917: type = pattern_type %pack_type.d50 [concrete]
// CHECK:STDOUT:   %u.param_patt.00e: %pattern_type.917 = value_param_pattern [concrete]
// CHECK:STDOUT:   %u.patt.f55: %pattern_type.917 = wrapper_binding_pattern u, %u.param_patt.00e [concrete]
// CHECK:STDOUT:   %.74e: %pattern_type.917 = pack_expansion_pattern %u.patt.f55, invalid [concrete]
// CHECK:STDOUT:   %TakePack.specific_fn.830: <specific function> = specific_function %TakePack, @TakePack(%int_2.ecc, %.ed0) [concrete]
// CHECK:STDOUT:   %complete_type.c51: <witness> = complete_type_witness %pack_type.d50 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .BitAndWith = %Core.BitAndWith
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .As = %Core.As
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.BitAndWith: %BitAndWith.type.a06 = import_ref Core//prelude/operators/bitwise, BitAndWith, loaded [concrete = constants.%BitAndWith.generic]
// CHECK:STDOUT:   %Core.import_ref.05b = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9c34: %type.as.BitAndWith.impl.Op.type = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table = impl_witness_table (%Core.import_ref.05b, %Core.import_ref.9c34), @type.as.BitAndWith.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.5f36 = import_ref Core//prelude/copy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.3fa = impl_witness_table (%Core.import_ref.5f36), @tuple.type.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.As: %As.type.116 = import_ref Core//prelude/operators/as, As, loaded [concrete = constants.%As.generic]
// CHECK:STDOUT:   %Core.import_ref.6e2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.6e2), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.bbf = import_ref Core//prelude/copy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.bda = impl_witness_table (%Core.import_ref.bbf), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %TakePack.decl: %TakePack.type = fn_decl @TakePack [concrete = constants.%TakePack] {
// CHECK:STDOUT:     %arity.patt.loc8_13.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc8_13.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %U.patt.loc8_23.1: @TakePack.%pattern_type.loc8_23 (%pattern_type.f66aac.1) = symbolic_binding_pattern U, 1 [symbolic = %U.patt.loc8_23.2 (constants.%U.patt.fcf)]
// CHECK:STDOUT:     %.loc8_13.1: @TakePack.%pattern_type.loc8_23 (%pattern_type.f66aac.1) = pack_expansion_pattern %U.patt.loc8_23.1, %arity.patt.loc8_13.1 [symbolic = %.loc8_13.2 (constants.%.c7260c.1)]
// CHECK:STDOUT:     %u.param_patt.loc8_53.1: @TakePack.%pattern_type.loc8_53 (%pattern_type.550da3.1) = value_param_pattern [symbolic = %u.param_patt.loc8_53.2 (constants.%u.param_patt.0459bf.1)]
// CHECK:STDOUT:     %u.patt.loc8_53.1: @TakePack.%pattern_type.loc8_53 (%pattern_type.550da3.1) = wrapper_binding_pattern u, %u.param_patt.loc8_53.1 [symbolic = %u.patt.loc8_53.2 (constants.%u.patt.17f2e6.1)]
// CHECK:STDOUT:     %.loc8_36.1: @TakePack.%pattern_type.loc8_53 (%pattern_type.550da3.1) = pack_expansion_pattern %u.patt.loc8_53.1, invalid [symbolic = %.loc8_36.2 (constants.%.a57364.1)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %arity.loc8_13.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc8_13.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc8_29: type = splice_block %Copy.ref [concrete = constants.%Copy.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc8_23.2: @TakePack.%pack_type.loc8_23 (%pack_type.dee276.1) = symbolic_binding U, 1 [symbolic = %U.loc8_23.1 (constants.%U.49b)]
// CHECK:STDOUT:     %u.param: @TakePack.%pack_type.loc8_53 (%pack_type.8fe525.1) = value_param call_param0
// CHECK:STDOUT:     %.loc8_55.3: type = splice_block %.loc8_55.6 [symbolic = %as_type.loc8_55.1 (constants.%as_type.bf997a.1)] {
// CHECK:STDOUT:       %U.ref: @TakePack.%pack_type.loc8_23 (%pack_type.dee276.1) = name_ref U, %U.loc8_23.2 [symbolic = %U.loc8_23.1 (constants.%U.49b)]
// CHECK:STDOUT:       %.loc8_55.4: Core.IntLiteral = pack_index [symbolic = %.loc8_55.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc8_55.5: %Copy.type = pack_element %U.ref, %.loc8_55.4 [symbolic = %.loc8_55.2 (constants.%.375b6f.1)]
// CHECK:STDOUT:       %as_type.loc8_55.2: type = facet_access_type %.loc8_55.5 [symbolic = %as_type.loc8_55.1 (constants.%as_type.bf997a.1)]
// CHECK:STDOUT:       %.loc8_55.6: type = converted %.loc8_55.5, %as_type.loc8_55.2 [symbolic = %as_type.loc8_55.1 (constants.%as_type.bf997a.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %u: @TakePack.%pack_type.loc8_53 (%pack_type.8fe525.1) = wrapper_binding u, %u.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ForwardTuple.decl: %ForwardTuple.type = fn_decl @ForwardTuple [concrete = constants.%ForwardTuple] {
// CHECK:STDOUT:     %arity.patt.loc10_17.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc10_17.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc10_27.1: @ForwardTuple.%pattern_type.loc10_27 (%pattern_type.f66aac.2) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc10_27.2 (constants.%T.patt.fcff5e.1)]
// CHECK:STDOUT:     %.loc10_17.1: @ForwardTuple.%pattern_type.loc10_27 (%pattern_type.f66aac.2) = pack_expansion_pattern %T.patt.loc10_27.1, %arity.patt.loc10_17.1 [symbolic = %.loc10_17.2 (constants.%.c7260c.2)]
// CHECK:STDOUT:     %t.param_patt.loc10_56.1: @ForwardTuple.%pattern_type.loc10_56 (%pattern_type.605822.2) = value_param_pattern [symbolic = %t.param_patt.loc10_56.2 (constants.%t.param_patt.288)]
// CHECK:STDOUT:     %t.patt.loc10_56.1: @ForwardTuple.%pattern_type.loc10_56 (%pattern_type.605822.2) = wrapper_binding_pattern t, %t.param_patt.loc10_56.1 [symbolic = %t.patt.loc10_56.2 (constants.%t.patt.2ac)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %arity.loc10_17.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc10_17.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc10_39.1: type = splice_block %.loc10_39.3 [concrete = constants.%facet_type.bd0] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref.loc10_29: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:       %Core.ref.loc10_41: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Destroy.ref: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:       %impl.elem1: %.b4e = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %Copy.ref, %impl.elem1 [concrete = constants.%type.as.BitAndWith.impl.Op.bound]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call: init type = call %bound_method(%Copy.ref, %Destroy.ref) [concrete = constants.%facet_type.bd0]
// CHECK:STDOUT:       %.loc10_39.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call [concrete = constants.%facet_type.bd0]
// CHECK:STDOUT:       %.loc10_39.3: type = converted %type.as.BitAndWith.impl.Op.call, %.loc10_39.2 [concrete = constants.%facet_type.bd0]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc10_27.2: @ForwardTuple.%pack_type.loc10_27 (%pack_type.dee276.2) = symbolic_binding T, 1 [symbolic = %T.loc10_27.1 (constants.%T.49b384.1)]
// CHECK:STDOUT:     %t.param: @ForwardTuple.%tuple.type.loc10_69.2 (%tuple.type.e97d0c.2) = value_param call_param0
// CHECK:STDOUT:     %.loc10_69.1: type = splice_block %.loc10_69.3 [symbolic = %tuple.type.loc10_69.2 (constants.%tuple.type.e97d0c.2)] {
// CHECK:STDOUT:       %.loc10_69.2: @ForwardTuple.%tuple.type.loc10_69.1 (%tuple.type.7dbd9d.2) = tuple_literal (constants.%T.49b384.1) [symbolic = %tuple (constants.%tuple.8465a0.2)]
// CHECK:STDOUT:       %.loc10_69.3: type = converted %.loc10_69.2, constants.%tuple.type.e97d0c.2 [symbolic = %tuple.type.loc10_69.2 (constants.%tuple.type.e97d0c.2)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %t: @ForwardTuple.%tuple.type.loc10_69.2 (%tuple.type.e97d0c.2) = wrapper_binding t, %t.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ForwardPack.decl: %ForwardPack.type = fn_decl @ForwardPack [concrete = constants.%ForwardPack] {
// CHECK:STDOUT:     %arity.patt.loc16_16.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc16_16.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc16_26.1: @ForwardPack.%pattern_type.loc16_26 (%pattern_type.f66aac.2) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc16_26.2 (constants.%T.patt.fcff5e.1)]
// CHECK:STDOUT:     %.loc16_16.1: @ForwardPack.%pattern_type.loc16_26 (%pattern_type.f66aac.2) = pack_expansion_pattern %T.patt.loc16_26.1, %arity.patt.loc16_16.1 [symbolic = %.loc16_16.2 (constants.%.c7260c.2)]
// CHECK:STDOUT:     %x.param_patt.loc16_64.1: @ForwardPack.%pattern_type.loc16_64 (%pattern_type.550da3.3) = value_param_pattern [symbolic = %x.param_patt.loc16_64.2 (constants.%x.param_patt.da7)]
// CHECK:STDOUT:     %x.patt.loc16_64.1: @ForwardPack.%pattern_type.loc16_64 (%pattern_type.550da3.3) = wrapper_binding_pattern x, %x.param_patt.loc16_64.1 [symbolic = %x.patt.loc16_64.2 (constants.%x.patt.c61)]
// CHECK:STDOUT:     %.loc16_54.1: @ForwardPack.%pattern_type.loc16_64 (%pattern_type.550da3.3) = pack_expansion_pattern %x.patt.loc16_64.1, invalid [symbolic = %.loc16_54.2 (constants.%.c31)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %arity.loc16_16.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc16_16.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc16_38.1: type = splice_block %.loc16_38.3 [concrete = constants.%facet_type.bd0] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref.loc16_28: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:       %Core.ref.loc16_40: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Destroy.ref: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:       %impl.elem1: %.b4e = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %Copy.ref, %impl.elem1 [concrete = constants.%type.as.BitAndWith.impl.Op.bound]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call: init type = call %bound_method(%Copy.ref, %Destroy.ref) [concrete = constants.%facet_type.bd0]
// CHECK:STDOUT:       %.loc16_38.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call [concrete = constants.%facet_type.bd0]
// CHECK:STDOUT:       %.loc16_38.3: type = converted %type.as.BitAndWith.impl.Op.call, %.loc16_38.2 [concrete = constants.%facet_type.bd0]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc16_26.2: @ForwardPack.%pack_type.loc16_26 (%pack_type.dee276.2) = symbolic_binding T, 1 [symbolic = %T.loc16_26.1 (constants.%T.49b384.1)]
// CHECK:STDOUT:     %x.param: @ForwardPack.%pack_type.loc16_64 (%pack_type.8fe525.2) = value_param call_param0
// CHECK:STDOUT:     %.loc16_66.3: type = splice_block %.loc16_66.6 [symbolic = %as_type.loc16_66.1 (constants.%as_type.bf997a.2)] {
// CHECK:STDOUT:       %T.ref: @ForwardPack.%pack_type.loc16_26 (%pack_type.dee276.2) = name_ref T, %T.loc16_26.2 [symbolic = %T.loc16_26.1 (constants.%T.49b384.1)]
// CHECK:STDOUT:       %.loc16_66.4: Core.IntLiteral = pack_index [symbolic = %.loc16_66.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc16_66.5: %facet_type.bd0 = pack_element %T.ref, %.loc16_66.4 [symbolic = %.loc16_66.2 (constants.%.375b6f.2)]
// CHECK:STDOUT:       %as_type.loc16_66.2: type = facet_access_type %.loc16_66.5 [symbolic = %as_type.loc16_66.1 (constants.%as_type.bf997a.2)]
// CHECK:STDOUT:       %.loc16_66.6: type = converted %.loc16_66.5, %as_type.loc16_66.2 [symbolic = %as_type.loc16_66.1 (constants.%as_type.bf997a.2)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @ForwardPack.%pack_type.loc16_64 (%pack_type.8fe525.2) = wrapper_binding x, %x.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TakePack(%arity.loc8_13.2: Core.IntLiteral, %U.loc8_23.2: @TakePack.%pack_type.loc8_23 (%pack_type.dee276.1)) {
// CHECK:STDOUT:   %arity.patt.loc8_13.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc8_13.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc8_13.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc8_13.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc8_23: type = pack_type constants.%Copy.type, %arity.loc8_13.1 [symbolic = %pack_type.loc8_23 (constants.%pack_type.dee276.1)]
// CHECK:STDOUT:   %pattern_type.loc8_23: type = pattern_type %pack_type.loc8_23 [symbolic = %pattern_type.loc8_23 (constants.%pattern_type.f66aac.1)]
// CHECK:STDOUT:   %U.patt.loc8_23.2: @TakePack.%pattern_type.loc8_23 (%pattern_type.f66aac.1) = symbolic_binding_pattern U, 1 [symbolic = %U.patt.loc8_23.2 (constants.%U.patt.fcf)]
// CHECK:STDOUT:   %U.loc8_23.1: @TakePack.%pack_type.loc8_23 (%pack_type.dee276.1) = symbolic_binding U, 1 [symbolic = %U.loc8_23.1 (constants.%U.49b)]
// CHECK:STDOUT:   %.loc8_13.2: @TakePack.%pattern_type.loc8_23 (%pattern_type.f66aac.1) = pack_expansion_pattern %U.patt.loc8_23.2, %arity.patt.loc8_13.2 [symbolic = %.loc8_13.2 (constants.%.c7260c.1)]
// CHECK:STDOUT:   %.loc8_55.1: Core.IntLiteral = pack_index [symbolic = %.loc8_55.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc8_55.2: %Copy.type = pack_element %U.loc8_23.1, %.loc8_55.1 [symbolic = %.loc8_55.2 (constants.%.375b6f.1)]
// CHECK:STDOUT:   %as_type.loc8_55.1: type = facet_access_type %.loc8_55.2 [symbolic = %as_type.loc8_55.1 (constants.%as_type.bf997a.1)]
// CHECK:STDOUT:   %pack_type.loc8_53: type = pack_type %U.loc8_23.1, %arity.loc8_13.1 [symbolic = %pack_type.loc8_53 (constants.%pack_type.8fe525.1)]
// CHECK:STDOUT:   %pattern_type.loc8_53: type = pattern_type %pack_type.loc8_53 [symbolic = %pattern_type.loc8_53 (constants.%pattern_type.550da3.1)]
// CHECK:STDOUT:   %u.param_patt.loc8_53.2: @TakePack.%pattern_type.loc8_53 (%pattern_type.550da3.1) = value_param_pattern [symbolic = %u.param_patt.loc8_53.2 (constants.%u.param_patt.0459bf.1)]
// CHECK:STDOUT:   %u.patt.loc8_53.2: @TakePack.%pattern_type.loc8_53 (%pattern_type.550da3.1) = wrapper_binding_pattern u, %u.param_patt.loc8_53.2 [symbolic = %u.patt.loc8_53.2 (constants.%u.patt.17f2e6.1)]
// CHECK:STDOUT:   %.loc8_36.2: @TakePack.%pattern_type.loc8_53 (%pattern_type.550da3.1) = pack_expansion_pattern %u.patt.loc8_53.2, invalid [symbolic = %.loc8_36.2 (constants.%.a57364.1)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %pack_type.loc8_53 [symbolic = %require_complete (constants.%require_complete.6607ff.1)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%u.param: @TakePack.%pack_type.loc8_53 (%pack_type.8fe525.1)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @ForwardTuple(%arity.loc10_17.2: Core.IntLiteral, %T.loc10_27.2: @ForwardTuple.%pack_type.loc10_27 (%pack_type.dee276.2)) {
// CHECK:STDOUT:   %arity.patt.loc10_17.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc10_17.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc10_17.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc10_17.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc10_27: type = pack_type constants.%facet_type.bd0, %arity.loc10_17.1 [symbolic = %pack_type.loc10_27 (constants.%pack_type.dee276.2)]
// CHECK:STDOUT:   %pattern_type.loc10_27: type = pattern_type %pack_type.loc10_27 [symbolic = %pattern_type.loc10_27 (constants.%pattern_type.f66aac.2)]
// CHECK:STDOUT:   %T.patt.loc10_27.2: @ForwardTuple.%pattern_type.loc10_27 (%pattern_type.f66aac.2) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc10_27.2 (constants.%T.patt.fcff5e.1)]
// CHECK:STDOUT:   %T.loc10_27.1: @ForwardTuple.%pack_type.loc10_27 (%pack_type.dee276.2) = symbolic_binding T, 1 [symbolic = %T.loc10_27.1 (constants.%T.49b384.1)]
// CHECK:STDOUT:   %.loc10_17.2: @ForwardTuple.%pattern_type.loc10_27 (%pattern_type.f66aac.2) = pack_expansion_pattern %T.patt.loc10_27.2, %arity.patt.loc10_17.2 [symbolic = %.loc10_17.2 (constants.%.c7260c.2)]
// CHECK:STDOUT:   %.loc10_63.1: Core.IntLiteral = pack_index [symbolic = %.loc10_63.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc10_63.2: %facet_type.bd0 = pack_element %T.loc10_27.1, %.loc10_63.1 [symbolic = %.loc10_63.2 (constants.%.375b6f.2)]
// CHECK:STDOUT:   %tuple.type.loc10_69.1: type = tuple_type (%pack_type.loc10_27) [symbolic = %tuple.type.loc10_69.1 (constants.%tuple.type.7dbd9d.2)]
// CHECK:STDOUT:   %tuple: @ForwardTuple.%tuple.type.loc10_69.1 (%tuple.type.7dbd9d.2) = tuple_value (%T.loc10_27.1) [symbolic = %tuple (constants.%tuple.8465a0.2)]
// CHECK:STDOUT:   %pack_type.loc10_69: type = pack_type %T.loc10_27.1, %arity.loc10_17.1 [symbolic = %pack_type.loc10_69 (constants.%pack_type.8fe525.2)]
// CHECK:STDOUT:   %tuple.type.loc10_69.2: type = tuple_type (%pack_type.loc10_69) [symbolic = %tuple.type.loc10_69.2 (constants.%tuple.type.e97d0c.2)]
// CHECK:STDOUT:   %pattern_type.loc10_56: type = pattern_type %tuple.type.loc10_69.2 [symbolic = %pattern_type.loc10_56 (constants.%pattern_type.605822.2)]
// CHECK:STDOUT:   %t.param_patt.loc10_56.2: @ForwardTuple.%pattern_type.loc10_56 (%pattern_type.605822.2) = value_param_pattern [symbolic = %t.param_patt.loc10_56.2 (constants.%t.param_patt.288)]
// CHECK:STDOUT:   %t.patt.loc10_56.2: @ForwardTuple.%pattern_type.loc10_56 (%pattern_type.605822.2) = wrapper_binding_pattern t, %t.param_patt.loc10_56.2 [symbolic = %t.patt.loc10_56.2 (constants.%t.patt.2ac)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc10: <witness> = require_complete_type %tuple.type.loc10_69.2 [symbolic = %require_complete.loc10 (constants.%require_complete.b74760.2)]
// CHECK:STDOUT:   %pack_type.loc11: type = pack_type constants.%Copy.type, %arity.loc10_17.1 [symbolic = %pack_type.loc11 (constants.%pack_type.dee276.1)]
// CHECK:STDOUT:   %require_complete.loc11: <witness> = require_complete_type %pack_type.loc11 [symbolic = %require_complete.loc11 (constants.%require_complete.769)]
// CHECK:STDOUT:   %as_type: type = facet_access_type %.loc10_63.2 [symbolic = %as_type (constants.%as_type.bf997a.2)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.loc11: <witness> = lookup_impl_witness %.loc10_63.2, @Copy [symbolic = %Copy.lookup_impl_witness.loc11 (constants.%Copy.lookup_impl_witness.5fe2c7.2)]
// CHECK:STDOUT:   %Copy.facet.loc11: %Copy.type = facet_value %as_type, (%Copy.lookup_impl_witness.loc11) [symbolic = %Copy.facet.loc11 (constants.%Copy.facet.630)]
// CHECK:STDOUT:   %.loc11_14.3: @ForwardTuple.%pack_type.loc11 (%pack_type.dee276.1) = pack_facet_value %T.loc10_27.1 [symbolic = %.loc11_14.3 (constants.%.e43)]
// CHECK:STDOUT:   %TakeTuple.specific_fn.loc11_3.2: <specific function> = specific_function constants.%TakeTuple, @TakeTuple(%arity.loc10_17.1, %.loc11_14.3) [symbolic = %TakeTuple.specific_fn.loc11_3.2 (constants.%TakeTuple.specific_fn.23b)]
// CHECK:STDOUT:   %pack_type.loc12: type = pack_type type, %arity.loc10_17.1 [symbolic = %pack_type.loc12 (constants.%pack_type.c29)]
// CHECK:STDOUT:   %require_complete.loc12: <witness> = require_complete_type %pack_type.loc12 [symbolic = %require_complete.loc12 (constants.%require_complete.03d)]
// CHECK:STDOUT:   %.loc12_14.3: @ForwardTuple.%pack_type.loc12 (%pack_type.c29) = pack_facet_value %T.loc10_27.1 [symbolic = %.loc12_14.3 (constants.%.229)]
// CHECK:STDOUT:   %TakeTypes.specific_fn.loc12_3.2: <specific function> = specific_function constants.%TakeTypes, @TakeTypes(%arity.loc10_17.1, %.loc12_14.3) [symbolic = %TakeTypes.specific_fn.loc12_3.2 (constants.%TakeTypes.specific_fn.8d7)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.loc13: <witness> = lookup_impl_witness %tuple.type.loc10_69.2, @Copy [symbolic = %Copy.lookup_impl_witness.loc13 (constants.%Copy.lookup_impl_witness.dc6)]
// CHECK:STDOUT:   %Copy.facet.loc13_12.3: %Copy.type = facet_value %tuple.type.loc10_69.2, (%Copy.lookup_impl_witness.loc13) [symbolic = %Copy.facet.loc13_12.3 (constants.%Copy.facet.246)]
// CHECK:STDOUT:   %TakeOne.specific_fn.loc13_3.2: <specific function> = specific_function constants.%TakeOne, @TakeOne(%Copy.facet.loc13_12.3) [symbolic = %TakeOne.specific_fn.loc13_3.2 (constants.%TakeOne.specific_fn.b36)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @ForwardTuple.%tuple.type.loc10_69.2 (%tuple.type.e97d0c.2)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %TakeTuple.ref: %TakeTuple.type = name_ref TakeTuple, file.%TakeTuple.decl [concrete = constants.%TakeTuple]
// CHECK:STDOUT:     %t.ref.loc11: @ForwardTuple.%tuple.type.loc10_69.2 (%tuple.type.e97d0c.2) = name_ref t, %t
// CHECK:STDOUT:     %.loc11_14.1: @ForwardTuple.%pack_type.loc11 (%pack_type.dee276.1) = pack_facet_value constants.%T.49b384.1 [symbolic = %.loc11_14.3 (constants.%.e43)]
// CHECK:STDOUT:     %.loc11_14.2: @ForwardTuple.%pack_type.loc11 (%pack_type.dee276.1) = converted constants.%T.49b384.1, %.loc11_14.1 [symbolic = %.loc11_14.3 (constants.%.e43)]
// CHECK:STDOUT:     %TakeTuple.specific_fn.loc11_3.1: <specific function> = specific_function %TakeTuple.ref, @TakeTuple(constants.%arity, constants.%.e43) [symbolic = %TakeTuple.specific_fn.loc11_3.2 (constants.%TakeTuple.specific_fn.23b)]
// CHECK:STDOUT:     %TakeTuple.call: init %empty_tuple.type = call %TakeTuple.specific_fn.loc11_3.1(%t.ref.loc11)
// CHECK:STDOUT:     %TakeTypes.ref: %TakeTypes.type = name_ref TakeTypes, file.%TakeTypes.decl [concrete = constants.%TakeTypes]
// CHECK:STDOUT:     %t.ref.loc12: @ForwardTuple.%tuple.type.loc10_69.2 (%tuple.type.e97d0c.2) = name_ref t, %t
// CHECK:STDOUT:     %.loc12_14.1: @ForwardTuple.%pack_type.loc12 (%pack_type.c29) = pack_facet_value constants.%T.49b384.1 [symbolic = %.loc12_14.3 (constants.%.229)]
// CHECK:STDOUT:     %.loc12_14.2: @ForwardTuple.%pack_type.loc12 (%pack_type.c29) = converted constants.%T.49b384.1, %.loc12_14.1 [symbolic = %.loc12_14.3 (constants.%.229)]
// CHECK:STDOUT:     %TakeTypes.specific_fn.loc12_3.1: <specific function> = specific_function %TakeTypes.ref, @TakeTypes(constants.%arity, constants.%.229) [symbolic = %TakeTypes.specific_fn.loc12_3.2 (constants.%TakeTypes.specific_fn.8d7)]
// CHECK:STDOUT:     %TakeTypes.call: init %empty_tuple.type = call %TakeTypes.specific_fn.loc12_3.1(%t.ref.loc12)
// CHECK:STDOUT:     %TakeOne.ref: %TakeOne.type = name_ref TakeOne, file.%TakeOne.decl [concrete = constants.%TakeOne]
// CHECK:STDOUT:     %t.ref.loc13: @ForwardTuple.%tuple.type.loc10_69.2 (%tuple.type.e97d0c.2) = name_ref t, %t
// CHECK:STDOUT:     %Copy.facet.loc13_12.1: %Copy.type = facet_value constants.%tuple.type.e97d0c.2, (constants.%Copy.lookup_impl_witness.dc6) [symbolic = %Copy.facet.loc13_12.3 (constants.%Copy.facet.246)]
// CHECK:STDOUT:     %.loc13_12.1: %Copy.type = converted constants.%tuple.type.e97d0c.2, %Copy.facet.loc13_12.1 [symbolic = %Copy.facet.loc13_12.3 (constants.%Copy.facet.246)]
// CHECK:STDOUT:     %Copy.facet.loc13_12.2: %Copy.type = facet_value constants.%tuple.type.e97d0c.2, (constants.%Copy.lookup_impl_witness.dc6) [symbolic = %Copy.facet.loc13_12.3 (constants.%Copy.facet.246)]
// CHECK:STDOUT:     %.loc13_12.2: %Copy.type = converted constants.%tuple.type.e97d0c.2, %Copy.facet.loc13_12.2 [symbolic = %Copy.facet.loc13_12.3 (constants.%Copy.facet.246)]
// CHECK:STDOUT:     %TakeOne.specific_fn.loc13_3.1: <specific function> = specific_function %TakeOne.ref, @TakeOne(constants.%Copy.facet.246) [symbolic = %TakeOne.specific_fn.loc13_3.2 (constants.%TakeOne.specific_fn.b36)]
// CHECK:STDOUT:     %TakeOne.call: init %empty_tuple.type = call %TakeOne.specific_fn.loc13_3.1(%t.ref.loc13)
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @ForwardPack(%arity.loc16_16.2: Core.IntLiteral, %T.loc16_26.2: @ForwardPack.%pack_type.loc16_26 (%pack_type.dee276.2)) {
// CHECK:STDOUT:   %arity.patt.loc16_16.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc16_16.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc16_16.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc16_16.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc16_26: type = pack_type constants.%facet_type.bd0, %arity.loc16_16.1 [symbolic = %pack_type.loc16_26 (constants.%pack_type.dee276.2)]
// CHECK:STDOUT:   %pattern_type.loc16_26: type = pattern_type %pack_type.loc16_26 [symbolic = %pattern_type.loc16_26 (constants.%pattern_type.f66aac.2)]
// CHECK:STDOUT:   %T.patt.loc16_26.2: @ForwardPack.%pattern_type.loc16_26 (%pattern_type.f66aac.2) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc16_26.2 (constants.%T.patt.fcff5e.1)]
// CHECK:STDOUT:   %T.loc16_26.1: @ForwardPack.%pack_type.loc16_26 (%pack_type.dee276.2) = symbolic_binding T, 1 [symbolic = %T.loc16_26.1 (constants.%T.49b384.1)]
// CHECK:STDOUT:   %.loc16_16.2: @ForwardPack.%pattern_type.loc16_26 (%pattern_type.f66aac.2) = pack_expansion_pattern %T.patt.loc16_26.2, %arity.patt.loc16_16.2 [symbolic = %.loc16_16.2 (constants.%.c7260c.2)]
// CHECK:STDOUT:   %.loc16_66.1: Core.IntLiteral = pack_index [symbolic = %.loc16_66.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc16_66.2: %facet_type.bd0 = pack_element %T.loc16_26.1, %.loc16_66.1 [symbolic = %.loc16_66.2 (constants.%.375b6f.2)]
// CHECK:STDOUT:   %as_type.loc16_66.1: type = facet_access_type %.loc16_66.2 [symbolic = %as_type.loc16_66.1 (constants.%as_type.bf997a.2)]
// CHECK:STDOUT:   %pack_type.loc16_64: type = pack_type %T.loc16_26.1, %arity.loc16_16.1 [symbolic = %pack_type.loc16_64 (constants.%pack_type.8fe525.2)]
// CHECK:STDOUT:   %pattern_type.loc16_64: type = pattern_type %pack_type.loc16_64 [symbolic = %pattern_type.loc16_64 (constants.%pattern_type.550da3.3)]
// CHECK:STDOUT:   %x.param_patt.loc16_64.2: @ForwardPack.%pattern_type.loc16_64 (%pattern_type.550da3.3) = value_param_pattern [symbolic = %x.param_patt.loc16_64.2 (constants.%x.param_patt.da7)]
// CHECK:STDOUT:   %x.patt.loc16_64.2: @ForwardPack.%pattern_type.loc16_64 (%pattern_type.550da3.3) = wrapper_binding_pattern x, %x.param_patt.loc16_64.2 [symbolic = %x.patt.loc16_64.2 (constants.%x.patt.c61)]
// CHECK:STDOUT:   %.loc16_54.2: @ForwardPack.%pattern_type.loc16_64 (%pattern_type.550da3.3) = pack_expansion_pattern %x.patt.loc16_64.2, invalid [symbolic = %.loc16_54.2 (constants.%.c31)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc16: <witness> = require_complete_type %pack_type.loc16_64 [symbolic = %require_complete.loc16 (constants.%require_complete.6607ff.3)]
// CHECK:STDOUT:   %pack_type.loc17: type = pack_type constants.%Copy.type, %arity.loc16_16.1 [symbolic = %pack_type.loc17 (constants.%pack_type.dee276.1)]
// CHECK:STDOUT:   %require_complete.loc17: <witness> = require_complete_type %pack_type.loc17 [symbolic = %require_complete.loc17 (constants.%require_complete.769)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %.loc16_66.2, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.5fe2c7.2)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %as_type.loc16_66.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet.630)]
// CHECK:STDOUT:   %.loc17_22.3: @ForwardPack.%pack_type.loc17 (%pack_type.dee276.1) = pack_facet_value %T.loc16_26.1 [symbolic = %.loc17_22.3 (constants.%.e43)]
// CHECK:STDOUT:   %TakePack.specific_fn.loc17_3.2: <specific function> = specific_function constants.%TakePack, @TakePack(%arity.loc16_16.1, %.loc17_22.3) [symbolic = %TakePack.specific_fn.loc17_3.2 (constants.%TakePack.specific_fn.5cf)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @ForwardPack.%pack_type.loc16_64 (%pack_type.8fe525.2)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %TakePack.ref: %TakePack.type = name_ref TakePack, file.%TakePack.decl [concrete = constants.%TakePack]
// CHECK:STDOUT:     %.loc17_12: @ForwardPack.%pack_type.loc16_64 (%pack_type.8fe525.2) = pack_expansion_expr %.loc17_16.5 {
// CHECK:STDOUT:       %x.ref: @ForwardPack.%pack_type.loc16_64 (%pack_type.8fe525.2) = name_ref x, %x
// CHECK:STDOUT:       %.loc17_16.1: Core.IntLiteral = pack_index [symbolic = %.loc16_66.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc17_16.2: Core.IntLiteral = pack_index [symbolic = %.loc16_66.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc17_16.3: %facet_type.bd0 = pack_element constants.%T.49b384.1, %.loc17_16.2 [symbolic = %.loc16_66.2 (constants.%.375b6f.2)]
// CHECK:STDOUT:       %as_type.loc17: type = facet_access_type %.loc17_16.3 [symbolic = %as_type.loc16_66.1 (constants.%as_type.bf997a.2)]
// CHECK:STDOUT:       %.loc17_16.4: type = converted %.loc17_16.3, %as_type.loc17 [symbolic = %as_type.loc16_66.1 (constants.%as_type.bf997a.2)]
// CHECK:STDOUT:       %.loc17_16.5: @ForwardPack.%as_type.loc16_66.1 (%as_type.bf997a.2) = pack_element %x.ref, %.loc17_16.1
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc17_22.1: @ForwardPack.%pack_type.loc17 (%pack_type.dee276.1) = pack_facet_value constants.%T.49b384.1 [symbolic = %.loc17_22.3 (constants.%.e43)]
// CHECK:STDOUT:     %.loc17_22.2: @ForwardPack.%pack_type.loc17 (%pack_type.dee276.1) = converted constants.%T.49b384.1, %.loc17_22.1 [symbolic = %.loc17_22.3 (constants.%.e43)]
// CHECK:STDOUT:     %TakePack.specific_fn.loc17_3.1: <specific function> = specific_function %TakePack.ref, @TakePack(constants.%arity, constants.%.e43) [symbolic = %TakePack.specific_fn.loc17_3.2 (constants.%TakePack.specific_fn.5cf)]
// CHECK:STDOUT:     %TakePack.call: init %empty_tuple.type = call %TakePack.specific_fn.loc17_3.1(%.loc17_12)
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TakePack(constants.%arity, constants.%U.49b) {
// CHECK:STDOUT:   %arity.patt.loc8_13.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc8_13.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc8_23 => constants.%pack_type.dee276.1
// CHECK:STDOUT:   %pattern_type.loc8_23 => constants.%pattern_type.f66aac.1
// CHECK:STDOUT:   %U.patt.loc8_23.2 => constants.%U.patt.fcf
// CHECK:STDOUT:   %U.loc8_23.1 => constants.%U.49b
// CHECK:STDOUT:   %.loc8_13.2 => constants.%.c7260c.1
// CHECK:STDOUT:   %.loc8_55.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc8_55.2 => constants.%.375b6f.1
// CHECK:STDOUT:   %as_type.loc8_55.1 => constants.%as_type.bf997a.1
// CHECK:STDOUT:   %pack_type.loc8_53 => constants.%pack_type.8fe525.1
// CHECK:STDOUT:   %pattern_type.loc8_53 => constants.%pattern_type.550da3.1
// CHECK:STDOUT:   %u.param_patt.loc8_53.2 => constants.%u.param_patt.0459bf.1
// CHECK:STDOUT:   %u.patt.loc8_53.2 => constants.%u.patt.17f2e6.2
// CHECK:STDOUT:   %.loc8_36.2 => constants.%.a57364.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ForwardTuple(constants.%arity, constants.%T.49b384.1) {
// CHECK:STDOUT:   %arity.patt.loc10_17.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc10_17.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc10_27 => constants.%pack_type.dee276.2
// CHECK:STDOUT:   %pattern_type.loc10_27 => constants.%pattern_type.f66aac.2
// CHECK:STDOUT:   %T.patt.loc10_27.2 => constants.%T.patt.fcff5e.1
// CHECK:STDOUT:   %T.loc10_27.1 => constants.%T.49b384.1
// CHECK:STDOUT:   %.loc10_17.2 => constants.%.c7260c.2
// CHECK:STDOUT:   %.loc10_63.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc10_63.2 => constants.%.375b6f.2
// CHECK:STDOUT:   %tuple.type.loc10_69.1 => constants.%tuple.type.7dbd9d.2
// CHECK:STDOUT:   %tuple => constants.%tuple.8465a0.2
// CHECK:STDOUT:   %pack_type.loc10_69 => constants.%pack_type.8fe525.2
// CHECK:STDOUT:   %tuple.type.loc10_69.2 => constants.%tuple.type.e97d0c.2
// CHECK:STDOUT:   %pattern_type.loc10_56 => constants.%pattern_type.605822.2
// CHECK:STDOUT:   %t.param_patt.loc10_56.2 => constants.%t.param_patt.288
// CHECK:STDOUT:   %t.patt.loc10_56.2 => constants.%t.patt.2ac
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ForwardPack(constants.%arity, constants.%T.49b384.1) {
// CHECK:STDOUT:   %arity.patt.loc16_16.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc16_16.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc16_26 => constants.%pack_type.dee276.2
// CHECK:STDOUT:   %pattern_type.loc16_26 => constants.%pattern_type.f66aac.2
// CHECK:STDOUT:   %T.patt.loc16_26.2 => constants.%T.patt.fcff5e.1
// CHECK:STDOUT:   %T.loc16_26.1 => constants.%T.49b384.1
// CHECK:STDOUT:   %.loc16_16.2 => constants.%.c7260c.2
// CHECK:STDOUT:   %.loc16_66.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc16_66.2 => constants.%.375b6f.2
// CHECK:STDOUT:   %as_type.loc16_66.1 => constants.%as_type.bf997a.2
// CHECK:STDOUT:   %pack_type.loc16_64 => constants.%pack_type.8fe525.2
// CHECK:STDOUT:   %pattern_type.loc16_64 => constants.%pattern_type.550da3.3
// CHECK:STDOUT:   %x.param_patt.loc16_64.2 => constants.%x.param_patt.da7
// CHECK:STDOUT:   %x.patt.loc16_64.2 => constants.%x.patt.c61
// CHECK:STDOUT:   %.loc16_54.2 => constants.%.c31
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TakePack(constants.%arity, constants.%.e43) {
// CHECK:STDOUT:   %arity.patt.loc8_13.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc8_13.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc8_23 => constants.%pack_type.dee276.1
// CHECK:STDOUT:   %pattern_type.loc8_23 => constants.%pattern_type.f66aac.1
// CHECK:STDOUT:   %U.patt.loc8_23.2 => constants.%U.patt.fcf
// CHECK:STDOUT:   %U.loc8_23.1 => constants.%.e43
// CHECK:STDOUT:   %.loc8_13.2 => constants.%.c7260c.1
// CHECK:STDOUT:   %.loc8_55.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc8_55.2 => constants.%Copy.facet.630
// CHECK:STDOUT:   %as_type.loc8_55.1 => constants.%as_type.bf997a.2
// CHECK:STDOUT:   %pack_type.loc8_53 => constants.%pack_type.8fe525.2
// CHECK:STDOUT:   %pattern_type.loc8_53 => constants.%pattern_type.550da3.3
// CHECK:STDOUT:   %u.param_patt.loc8_53.2 => constants.%u.param_patt.0459bf.2
// CHECK:STDOUT:   %u.patt.loc8_53.2 => constants.%u.patt.17f2e6.3
// CHECK:STDOUT:   %.loc8_36.2 => constants.%.a57364.3
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%require_complete.6607ff.3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ForwardTuple(constants.%int_2.ecc, constants.%.a59) {
// CHECK:STDOUT:   %arity.patt.loc10_17.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc10_17.1 => constants.%int_2.ecc
// CHECK:STDOUT:   %pack_type.loc10_27 => constants.%pack_type.8ea137.1
// CHECK:STDOUT:   %pattern_type.loc10_27 => constants.%pattern_type.4881c5.1
// CHECK:STDOUT:   %T.patt.loc10_27.2 => constants.%T.patt.31fb4b.1
// CHECK:STDOUT:   %T.loc10_27.1 => constants.%.a59
// CHECK:STDOUT:   %.loc10_17.2 => constants.%.586726.1
// CHECK:STDOUT:   %.loc10_63.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc10_63.2 => constants.%.9f0b
// CHECK:STDOUT:   %tuple.type.loc10_69.1 => constants.%tuple.type.24a5ba.1
// CHECK:STDOUT:   %tuple => constants.%tuple.960
// CHECK:STDOUT:   %pack_type.loc10_69 => constants.%pack_type.054
// CHECK:STDOUT:   %tuple.type.loc10_69.2 => constants.%tuple.type.2e0
// CHECK:STDOUT:   %pattern_type.loc10_56 => constants.%pattern_type.e6a
// CHECK:STDOUT:   %t.param_patt.loc10_56.2 => constants.%t.param_patt.a08
// CHECK:STDOUT:   %t.patt.loc10_56.2 => constants.%t.patt.15b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc10 => constants.%complete_type.7cb
// CHECK:STDOUT:   %pack_type.loc11 => constants.%pack_type.8ea137.2
// CHECK:STDOUT:   %require_complete.loc11 => constants.%complete_type.08d
// CHECK:STDOUT:   %as_type => constants.%as_type.47e
// CHECK:STDOUT:   %Copy.lookup_impl_witness.loc11 => constants.%Copy.lookup_impl_witness.182
// CHECK:STDOUT:   %Copy.facet.loc11 => constants.%Copy.facet.133
// CHECK:STDOUT:   %.loc11_14.3 => constants.%.ed0
// CHECK:STDOUT:   %TakeTuple.specific_fn.loc11_3.2 => constants.%TakeTuple.specific_fn.5f4
// CHECK:STDOUT:   %pack_type.loc12 => constants.%pack_type.8f6
// CHECK:STDOUT:   %require_complete.loc12 => constants.%complete_type.907
// CHECK:STDOUT:   %.loc12_14.3 => constants.%.0c3
// CHECK:STDOUT:   %TakeTypes.specific_fn.loc12_3.2 => constants.%TakeTypes.specific_fn.7f1
// CHECK:STDOUT:   %Copy.lookup_impl_witness.loc13 => constants.%Copy.impl_witness.a16
// CHECK:STDOUT:   %Copy.facet.loc13_12.3 => constants.%Copy.facet.8d1
// CHECK:STDOUT:   %TakeOne.specific_fn.loc13_3.2 => constants.%TakeOne.specific_fn.ddf
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ForwardPack(constants.%int_2.ecc, constants.%.a59) {
// CHECK:STDOUT:   %arity.patt.loc16_16.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc16_16.1 => constants.%int_2.ecc
// CHECK:STDOUT:   %pack_type.loc16_26 => constants.%pack_type.8ea137.1
// CHECK:STDOUT:   %pattern_type.loc16_26 => constants.%pattern_type.4881c5.1
// CHECK:STDOUT:   %T.patt.loc16_26.2 => constants.%T.patt.31fb4b.1
// CHECK:STDOUT:   %T.loc16_26.1 => constants.%.a59
// CHECK:STDOUT:   %.loc16_16.2 => constants.%.586726.1
// CHECK:STDOUT:   %.loc16_66.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc16_66.2 => constants.%.9f0b
// CHECK:STDOUT:   %as_type.loc16_66.1 => constants.%as_type.47e
// CHECK:STDOUT:   %pack_type.loc16_64 => constants.%pack_type.054
// CHECK:STDOUT:   %pattern_type.loc16_64 => constants.%pattern_type.889
// CHECK:STDOUT:   %x.param_patt.loc16_64.2 => constants.%x.param_patt.579
// CHECK:STDOUT:   %x.patt.loc16_64.2 => constants.%x.patt.ee3
// CHECK:STDOUT:   %.loc16_54.2 => constants.%.d6c
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc16 => constants.%complete_type.0d7
// CHECK:STDOUT:   %pack_type.loc17 => constants.%pack_type.8ea137.2
// CHECK:STDOUT:   %require_complete.loc17 => constants.%complete_type.08d
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.lookup_impl_witness.182
// CHECK:STDOUT:   %Copy.facet => constants.%Copy.facet.133
// CHECK:STDOUT:   %.loc17_22.3 => constants.%.ed0
// CHECK:STDOUT:   %TakePack.specific_fn.loc17_3.2 => constants.%TakePack.specific_fn.830
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TakePack(constants.%int_2.ecc, constants.%.ed0) {
// CHECK:STDOUT:   %arity.patt.loc8_13.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc8_13.1 => constants.%int_2.ecc
// CHECK:STDOUT:   %pack_type.loc8_23 => constants.%pack_type.8ea137.2
// CHECK:STDOUT:   %pattern_type.loc8_23 => constants.%pattern_type.4881c5.2
// CHECK:STDOUT:   %U.patt.loc8_23.2 => constants.%U.patt.31f
// CHECK:STDOUT:   %U.loc8_23.1 => constants.%.ed0
// CHECK:STDOUT:   %.loc8_13.2 => constants.%.586726.2
// CHECK:STDOUT:   %.loc8_55.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc8_55.2 => constants.%.e33
// CHECK:STDOUT:   %as_type.loc8_55.1 => constants.%as_type.b9d
// CHECK:STDOUT:   %pack_type.loc8_53 => constants.%pack_type.d50
// CHECK:STDOUT:   %pattern_type.loc8_53 => constants.%pattern_type.917
// CHECK:STDOUT:   %u.param_patt.loc8_53.2 => constants.%u.param_patt.00e
// CHECK:STDOUT:   %u.patt.loc8_53.2 => constants.%u.patt.f55
// CHECK:STDOUT:   %.loc8_36.2 => constants.%.74e
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.c51
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- import_forward_wider_facet.carbon = $import_forward_wider_facet
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.693: type = tuple_type (type, type) [concrete]
// CHECK:STDOUT:   %tuple.3bd: %tuple.type.693 = tuple_value (%i32, bool) [concrete]
// CHECK:STDOUT:   %tuple.type.2e0: type = tuple_type (%i32, bool) [concrete]
// CHECK:STDOUT:   %.25c: Core.Form = init_form %tuple.type.2e0 [concrete]
// CHECK:STDOUT:   %pattern_type.e6a: type = pattern_type %tuple.type.2e0 [concrete]
// CHECK:STDOUT:   %return.param_patt.4f0: %pattern_type.e6a = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.001: %pattern_type.e6a = return_slot_pattern %return.param_patt.4f0, %tuple.type.2e0 [concrete]
// CHECK:STDOUT:   %Concrete.type: type = fn_type @Concrete [concrete]
// CHECK:STDOUT:   %Concrete: %Concrete.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %facet_type.bd0e00.1: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %pack_type.dee276.1: type = pack_type %facet_type.bd0e00.1, %arity [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %As.type.116: type = generic_interface_type @As [concrete]
// CHECK:STDOUT:   %As.generic: %As.type.116 = struct_value () [concrete]
// CHECK:STDOUT:   %As.type.b93: type = facet_type <@As, @As(%i32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.396: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.753(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.84a: %Core.IntLiteral.as.As.impl.Convert.type.396 = struct_value () [symbolic]
// CHECK:STDOUT:   %As.impl_witness.e09: <witness> = impl_witness imports.%As.impl_witness_table.1c2, @Core.IntLiteral.as.As.impl.753(%int_32) [concrete]
// CHECK:STDOUT:   %As.facet: %As.type.b93 = facet_value Core.IntLiteral, (%As.impl_witness.e09) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.2be: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%i32, %As.facet) [concrete]
// CHECK:STDOUT:   %.979: type = fn_type_with_self_type %As.WithSelf.Convert.type.2be, %As.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.2b0: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.753(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.94f: %Core.IntLiteral.as.As.impl.Convert.type.2b0 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.As.impl.Convert.94f [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.As.impl.Convert.94f, @Core.IntLiteral.as.As.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %tuple.afa: %tuple.type.2e0 = tuple_value (%int_1.68a, %true) [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.8f6: type = pack_type type, %int_2 [concrete]
// CHECK:STDOUT:   %.0c3: %pack_type.8f6 = pack_value (%i32, bool) [concrete]
// CHECK:STDOUT:   %pack_type.8ea137.1: type = pack_type %facet_type.bd0e00.1, %int_2 [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc7_28.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.521: %facet_type.bd0e00.1 = facet_value %i32, (%custom_witness.b80ef6.2, %DestroyImpl.impl_witness.077, %Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc7_28.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a87: %SubobjectDestroy.type = facet_value bool, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.778: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a87) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.5e1: <witness> = impl_witness imports.%Copy.impl_witness_table.bda [concrete]
// CHECK:STDOUT:   %facet_value.0aa: %facet_type.bd0e00.1 = facet_value bool, (%custom_witness.b80ef6.3, %DestroyImpl.impl_witness.778, %Copy.impl_witness.5e1) [concrete]
// CHECK:STDOUT:   %.af9: %pack_type.8ea137.1 = pack_value (%facet_value.521, %facet_value.0aa) [concrete]
// CHECK:STDOUT:   %F.specific_fn.8ca: <specific function> = specific_function %F, @F(%int_2, %.af9) [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %BitAndWith.type.a06: type = generic_interface_type @BitAndWith [concrete]
// CHECK:STDOUT:   %BitAndWith.generic: %BitAndWith.type.a06 = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndWith.type.7f7: type = facet_type <@BitAndWith, @BitAndWith(type)> [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness: <witness> = impl_witness imports.%BitAndWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %BitAndWith.facet: %BitAndWith.type.7f7 = facet_value type, (%BitAndWith.impl_witness) [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.1a6: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(type, %BitAndWith.facet) [concrete]
// CHECK:STDOUT:   %.b4e: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.1a6, %BitAndWith.facet [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.type: type = fn_type @type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op: %type.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound.e6a833.1: <bound method> = bound_method %Copy.type, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %Eq.type: type = facet_type <@Eq> [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound.e6a833.2: <bound method> = bound_method %facet_type.bd0e00.1, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type.bd0e00.2: type = facet_type <@Copy & @Destroy & @Eq> [concrete]
// CHECK:STDOUT:   %pack_type.dee276.3: type = pack_type %facet_type.bd0e00.2, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.f66aac.3: type = pattern_type %pack_type.dee276.3 [symbolic]
// CHECK:STDOUT:   %T.patt.fcff5e.3: %pattern_type.f66aac.3 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.49b384.3: %pack_type.dee276.3 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.c7260c.4: %pattern_type.f66aac.3 = pack_expansion_pattern %T.patt.fcff5e.3, %arity.patt [symbolic]
// CHECK:STDOUT:   %.375b6f.4: %facet_type.bd0e00.2 = pack_element %T.49b384.3, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.7dbd9d.3: type = tuple_type (%pack_type.dee276.3) [symbolic]
// CHECK:STDOUT:   %tuple.8465a0.4: %tuple.type.7dbd9d.3 = tuple_value (%T.49b384.3) [symbolic]
// CHECK:STDOUT:   %pack_type.8fe525.4: type = pack_type %T.49b384.3, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.e97d0c.4: type = tuple_type (%pack_type.8fe525.4) [symbolic]
// CHECK:STDOUT:   %pattern_type.605822.4: type = pattern_type %tuple.type.e97d0c.4 [symbolic]
// CHECK:STDOUT:   %t.param_patt.288620.2: %pattern_type.605822.4 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt.2ac251.2: %pattern_type.605822.4 = wrapper_binding_pattern t, %t.param_patt.288620.2 [symbolic]
// CHECK:STDOUT:   %.4a2f68.4: Core.Form = init_form %tuple.type.e97d0c.4 [symbolic]
// CHECK:STDOUT:   %return.param_patt.9691eb.4: %pattern_type.605822.4 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.1e6: %pattern_type.605822.4 = return_slot_pattern %return.param_patt.9691eb.4, %tuple.type.e97d0c.4 [symbolic]
// CHECK:STDOUT:   %Generic.type: type = fn_type @Generic [concrete]
// CHECK:STDOUT:   %Generic: %Generic.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.b74760.4: <witness> = require_complete_type %tuple.type.e97d0c.4 [symbolic]
// CHECK:STDOUT:   %require_complete.76946c.2: <witness> = require_complete_type %pack_type.dee276.1 [symbolic]
// CHECK:STDOUT:   %as_type.bf997a.4: type = facet_access_type %.375b6f.4 [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %.375b6f.4, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %.375b6f.4, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.5fe2c7.4: <witness> = lookup_impl_witness %.375b6f.4, @Copy [symbolic]
// CHECK:STDOUT:   %facet_value.01b: %facet_type.bd0e00.1 = facet_value %as_type.bf997a.4, (%SubobjectDestroy.lookup_impl_witness, %DestroyImpl.lookup_impl_witness, %Copy.lookup_impl_witness.5fe2c7.4) [symbolic]
// CHECK:STDOUT:   %.e43c14.2: %pack_type.dee276.1 = pack_facet_value %T.49b384.3 [symbolic]
// CHECK:STDOUT:   %F.specific_fn.91f: <specific function> = specific_function %F, @F(%arity, %.e43c14.2) [symbolic]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.F: %F.type = import_ref Main//import_forward_wider_facet_lib, F, loaded [concrete = constants.%F]
// CHECK:STDOUT:   %Core.048aa3.1: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     .As = %Core.As
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .BitAndWith = %Core.BitAndWith
// CHECK:STDOUT:     .Eq = %Core.Eq
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.As: %As.type.116 = import_ref Core//prelude/operators/as, As, loaded [concrete = constants.%As.generic]
// CHECK:STDOUT:   %Core.import_ref.9e0: @Core.IntLiteral.as.As.impl.753.%Core.IntLiteral.as.As.impl.Convert.type (%Core.IntLiteral.as.As.impl.Convert.type.396) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.As.impl.753.%Core.IntLiteral.as.As.impl.Convert (constants.%Core.IntLiteral.as.As.impl.Convert.84a)]
// CHECK:STDOUT:   %As.impl_witness_table.1c2 = impl_witness_table (%Core.import_ref.9e0), @Core.IntLiteral.as.As.impl.753 [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.9c3475.1: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.bda = impl_witness_table (%Core.import_ref.9c3475.1), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.BitAndWith: %BitAndWith.type.a06 = import_ref Core//prelude/operators/bitwise, BitAndWith, loaded [concrete = constants.%BitAndWith.generic]
// CHECK:STDOUT:   %Core.import_ref.05b = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9c3475.2: %type.as.BitAndWith.impl.Op.type = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table = impl_witness_table (%Core.import_ref.05b, %Core.import_ref.9c3475.2), @type.as.BitAndWith.impl [concrete]
// CHECK:STDOUT:   %Core.Eq: type = import_ref Core//prelude/operators/comparison, Eq, loaded [concrete = constants.%Eq.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Concrete.decl: %Concrete.type = fn_decl @Concrete [concrete = constants.%Concrete] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.e6a = out_param_pattern [concrete = constants.%return.param_patt.4f0]
// CHECK:STDOUT:     %return.patt: %pattern_type.e6a = return_slot_pattern %return.param_patt, %.loc6_28.3 [concrete = constants.%return.patt.001]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc6: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc6_24: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc6_28.2: %tuple.type.693 = tuple_literal (%i32.loc6, %.loc6_24) [concrete = constants.%tuple.3bd]
// CHECK:STDOUT:     %.loc6_28.3: type = converted %.loc6_28.2, constants.%tuple.type.2e0 [concrete = constants.%tuple.type.2e0]
// CHECK:STDOUT:     %.loc6_28.4: Core.Form = init_form %.loc6_28.3 [concrete = constants.%.25c]
// CHECK:STDOUT:     %return.param: ref %tuple.type.2e0 = out_param call_param0
// CHECK:STDOUT:     %return: ref %tuple.type.2e0 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Generic.decl: %Generic.type = fn_decl @Generic [concrete = constants.%Generic] {
// CHECK:STDOUT:     %arity.patt.loc10_12.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc10_12.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc10_22.1: @Generic.%pattern_type.loc10_22 (%pattern_type.f66aac.3) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc10_22.2 (constants.%T.patt.fcff5e.3)]
// CHECK:STDOUT:     %.loc10_12.1: @Generic.%pattern_type.loc10_22 (%pattern_type.f66aac.3) = pack_expansion_pattern %T.patt.loc10_22.1, %arity.patt.loc10_12.1 [symbolic = %.loc10_12.2 (constants.%.c7260c.4)]
// CHECK:STDOUT:     %t.param_patt.loc10_61.1: @Generic.%pattern_type.loc10_61 (%pattern_type.605822.4) = value_param_pattern [symbolic = %t.param_patt.loc10_61.2 (constants.%t.param_patt.288620.2)]
// CHECK:STDOUT:     %t.patt.loc10_61.1: @Generic.%pattern_type.loc10_61 (%pattern_type.605822.4) = wrapper_binding_pattern t, %t.param_patt.loc10_61.1 [symbolic = %t.patt.loc10_61.2 (constants.%t.patt.2ac251.2)]
// CHECK:STDOUT:     %return.param_patt.loc11_19.1: @Generic.%pattern_type.loc10_61 (%pattern_type.605822.4) = out_param_pattern [symbolic = %return.param_patt.loc11_19.2 (constants.%return.param_patt.9691eb.4)]
// CHECK:STDOUT:     %return.patt.loc11_5.1: @Generic.%pattern_type.loc10_61 (%pattern_type.605822.4) = return_slot_pattern %return.param_patt.loc11_19.1, %.loc11_19.4 [symbolic = %return.patt.loc11_5.2 (constants.%return.patt.1e6)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc11_19.3: @Generic.%tuple.type.loc10_74.1 (%tuple.type.7dbd9d.3) = tuple_literal (constants.%T.49b384.3) [symbolic = %tuple (constants.%tuple.8465a0.4)]
// CHECK:STDOUT:     %.loc11_19.4: type = converted %.loc11_19.3, constants.%tuple.type.e97d0c.4 [symbolic = %tuple.type.loc10_74.2 (constants.%tuple.type.e97d0c.4)]
// CHECK:STDOUT:     %.loc11_19.5: Core.Form = init_form %.loc11_19.4 [symbolic = %.loc11_19.2 (constants.%.4a2f68.4)]
// CHECK:STDOUT:     %arity.loc10_12.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc10_12.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc10_49.1: type = splice_block %.loc10_49.3 [concrete = constants.%facet_type.bd0e00.2] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref.loc10_24: <namespace> = name_ref Core, imports.%Core.048aa3.1 [concrete = imports.%Core.048aa3.1]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:       %Core.ref.loc10_36: <namespace> = name_ref Core, imports.%Core.048aa3.1 [concrete = imports.%Core.048aa3.1]
// CHECK:STDOUT:       %Destroy.ref: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:       %impl.elem1.loc10_34: %.b4e = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method.loc10_34: <bound method> = bound_method %Copy.ref, %impl.elem1.loc10_34 [concrete = constants.%type.as.BitAndWith.impl.Op.bound.e6a833.1]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call.loc10_34: init type = call %bound_method.loc10_34(%Copy.ref, %Destroy.ref) [concrete = constants.%facet_type.bd0e00.1]
// CHECK:STDOUT:       %Core.ref.loc10_51: <namespace> = name_ref Core, imports.%Core.048aa3.1 [concrete = imports.%Core.048aa3.1]
// CHECK:STDOUT:       %Eq.ref: type = name_ref Eq, imports.%Core.Eq [concrete = constants.%Eq.type]
// CHECK:STDOUT:       %impl.elem1.loc10_49: %.b4e = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method.loc10_49: <bound method> = bound_method %type.as.BitAndWith.impl.Op.call.loc10_34, %impl.elem1.loc10_49 [concrete = constants.%type.as.BitAndWith.impl.Op.bound.e6a833.2]
// CHECK:STDOUT:       %.loc10_34.1: type = value_of_initializer %type.as.BitAndWith.impl.Op.call.loc10_34 [concrete = constants.%facet_type.bd0e00.1]
// CHECK:STDOUT:       %.loc10_34.2: type = converted %type.as.BitAndWith.impl.Op.call.loc10_34, %.loc10_34.1 [concrete = constants.%facet_type.bd0e00.1]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call.loc10_49: init type = call %bound_method.loc10_49(%.loc10_34.2, %Eq.ref) [concrete = constants.%facet_type.bd0e00.2]
// CHECK:STDOUT:       %.loc10_49.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call.loc10_49 [concrete = constants.%facet_type.bd0e00.2]
// CHECK:STDOUT:       %.loc10_49.3: type = converted %type.as.BitAndWith.impl.Op.call.loc10_49, %.loc10_49.2 [concrete = constants.%facet_type.bd0e00.2]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc10_22.2: @Generic.%pack_type.loc10_22 (%pack_type.dee276.3) = symbolic_binding T, 1 [symbolic = %T.loc10_22.1 (constants.%T.49b384.3)]
// CHECK:STDOUT:     %t.param: @Generic.%tuple.type.loc10_74.2 (%tuple.type.e97d0c.4) = value_param call_param0
// CHECK:STDOUT:     %.loc10_74.1: type = splice_block %.loc10_74.3 [symbolic = %tuple.type.loc10_74.2 (constants.%tuple.type.e97d0c.4)] {
// CHECK:STDOUT:       %.loc10_74.2: @Generic.%tuple.type.loc10_74.1 (%tuple.type.7dbd9d.3) = tuple_literal (constants.%T.49b384.3) [symbolic = %tuple (constants.%tuple.8465a0.4)]
// CHECK:STDOUT:       %.loc10_74.3: type = converted %.loc10_74.2, constants.%tuple.type.e97d0c.4 [symbolic = %tuple.type.loc10_74.2 (constants.%tuple.type.e97d0c.4)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %t: @Generic.%tuple.type.loc10_74.2 (%tuple.type.e97d0c.4) = wrapper_binding t, %t.param
// CHECK:STDOUT:     %return.param: ref @Generic.%tuple.type.loc10_74.2 (%tuple.type.e97d0c.4) = out_param call_param1
// CHECK:STDOUT:     %return: ref @Generic.%tuple.type.loc10_74.2 (%tuple.type.e97d0c.4) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Concrete() -> out %return.param: %tuple.type.2e0 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %F.type = name_ref F, imports.%Main.F [concrete = constants.%F]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %i32.loc7: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %impl.elem0: %.979 = impl_witness_access constants.%As.impl_witness.e09, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.94f]
// CHECK:STDOUT:   %bound_method.loc7_15.1: <bound method> = bound_method %int_1, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.As.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_15.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call: init %i32 = call %bound_method.loc7_15.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc7_15.1: %i32 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc7_15.2: %i32 = converted %int_1, %.loc7_15.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %.loc7_27.1: %tuple.type.2e0 = tuple_literal (%.loc7_15.2, %true) [concrete = constants.%tuple.afa]
// CHECK:STDOUT:   %int_2.loc7_28.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc7_28.1: %pack_type.8f6 = pack_value (constants.%i32, bool) [concrete = constants.%.0c3]
// CHECK:STDOUT:   %int_2.loc7_28.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc7_28.2: %pack_type.8f6 = pack_value (constants.%i32, bool) [concrete = constants.%.0c3]
// CHECK:STDOUT:   %facet_value.loc7_28.1: %facet_type.bd0e00.1 = facet_value constants.%i32, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.077, constants.%Copy.impl_witness.8af) [concrete = constants.%facet_value.521]
// CHECK:STDOUT:   %.loc7_28.3: %facet_type.bd0e00.1 = converted constants.%i32, %facet_value.loc7_28.1 [concrete = constants.%facet_value.521]
// CHECK:STDOUT:   %facet_value.loc7_28.2: %facet_type.bd0e00.1 = facet_value bool, (constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.778, constants.%Copy.impl_witness.5e1) [concrete = constants.%facet_value.0aa]
// CHECK:STDOUT:   %.loc7_28.4: %facet_type.bd0e00.1 = converted bool, %facet_value.loc7_28.2 [concrete = constants.%facet_value.0aa]
// CHECK:STDOUT:   %.loc7_28.5: %pack_type.8ea137.1 = pack_value (%.loc7_28.3, %.loc7_28.4) [concrete = constants.%.af9]
// CHECK:STDOUT:   %.loc7_28.6: %pack_type.8ea137.1 = converted constants.%.0c3, %.loc7_28.5 [concrete = constants.%.af9]
// CHECK:STDOUT:   %F.specific_fn: <specific function> = specific_function %F.ref, @F(constants.%int_2, constants.%.af9) [concrete = constants.%F.specific_fn.8ca]
// CHECK:STDOUT:   %.loc6_28.1: ref %tuple.type.2e0 = splice_block %return.param {}
// CHECK:STDOUT:   %tuple: %tuple.type.2e0 = tuple_value (%.loc7_15.2, %true) [concrete = constants.%tuple.afa]
// CHECK:STDOUT:   %.loc7_27.2: %tuple.type.2e0 = converted %.loc7_27.1, %tuple [concrete = constants.%tuple.afa]
// CHECK:STDOUT:   %F.call: init %tuple.type.2e0 to %.loc6_28.1 = call %F.specific_fn(%.loc7_27.2)
// CHECK:STDOUT:   return %F.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_28.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_28.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_28.3(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Generic(%arity.loc10_12.2: Core.IntLiteral, %T.loc10_22.2: @Generic.%pack_type.loc10_22 (%pack_type.dee276.3)) {
// CHECK:STDOUT:   %arity.patt.loc10_12.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc10_12.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc10_12.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc10_12.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc10_22: type = pack_type constants.%facet_type.bd0e00.2, %arity.loc10_12.1 [symbolic = %pack_type.loc10_22 (constants.%pack_type.dee276.3)]
// CHECK:STDOUT:   %pattern_type.loc10_22: type = pattern_type %pack_type.loc10_22 [symbolic = %pattern_type.loc10_22 (constants.%pattern_type.f66aac.3)]
// CHECK:STDOUT:   %T.patt.loc10_22.2: @Generic.%pattern_type.loc10_22 (%pattern_type.f66aac.3) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc10_22.2 (constants.%T.patt.fcff5e.3)]
// CHECK:STDOUT:   %T.loc10_22.1: @Generic.%pack_type.loc10_22 (%pack_type.dee276.3) = symbolic_binding T, 1 [symbolic = %T.loc10_22.1 (constants.%T.49b384.3)]
// CHECK:STDOUT:   %.loc10_12.2: @Generic.%pattern_type.loc10_22 (%pattern_type.f66aac.3) = pack_expansion_pattern %T.patt.loc10_22.2, %arity.patt.loc10_12.2 [symbolic = %.loc10_12.2 (constants.%.c7260c.4)]
// CHECK:STDOUT:   %.loc10_68.1: Core.IntLiteral = pack_index [symbolic = %.loc10_68.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc10_68.2: %facet_type.bd0e00.2 = pack_element %T.loc10_22.1, %.loc10_68.1 [symbolic = %.loc10_68.2 (constants.%.375b6f.4)]
// CHECK:STDOUT:   %tuple.type.loc10_74.1: type = tuple_type (%pack_type.loc10_22) [symbolic = %tuple.type.loc10_74.1 (constants.%tuple.type.7dbd9d.3)]
// CHECK:STDOUT:   %tuple: @Generic.%tuple.type.loc10_74.1 (%tuple.type.7dbd9d.3) = tuple_value (%T.loc10_22.1) [symbolic = %tuple (constants.%tuple.8465a0.4)]
// CHECK:STDOUT:   %pack_type.loc10_74: type = pack_type %T.loc10_22.1, %arity.loc10_12.1 [symbolic = %pack_type.loc10_74 (constants.%pack_type.8fe525.4)]
// CHECK:STDOUT:   %tuple.type.loc10_74.2: type = tuple_type (%pack_type.loc10_74) [symbolic = %tuple.type.loc10_74.2 (constants.%tuple.type.e97d0c.4)]
// CHECK:STDOUT:   %pattern_type.loc10_61: type = pattern_type %tuple.type.loc10_74.2 [symbolic = %pattern_type.loc10_61 (constants.%pattern_type.605822.4)]
// CHECK:STDOUT:   %t.param_patt.loc10_61.2: @Generic.%pattern_type.loc10_61 (%pattern_type.605822.4) = value_param_pattern [symbolic = %t.param_patt.loc10_61.2 (constants.%t.param_patt.288620.2)]
// CHECK:STDOUT:   %t.patt.loc10_61.2: @Generic.%pattern_type.loc10_61 (%pattern_type.605822.4) = wrapper_binding_pattern t, %t.param_patt.loc10_61.2 [symbolic = %t.patt.loc10_61.2 (constants.%t.patt.2ac251.2)]
// CHECK:STDOUT:   %.loc11_19.2: Core.Form = init_form %tuple.type.loc10_74.2 [symbolic = %.loc11_19.2 (constants.%.4a2f68.4)]
// CHECK:STDOUT:   %return.param_patt.loc11_19.2: @Generic.%pattern_type.loc10_61 (%pattern_type.605822.4) = out_param_pattern [symbolic = %return.param_patt.loc11_19.2 (constants.%return.param_patt.9691eb.4)]
// CHECK:STDOUT:   %return.patt.loc11_5.2: @Generic.%pattern_type.loc10_61 (%pattern_type.605822.4) = return_slot_pattern %return.param_patt.loc11_19.2, %tuple.type.loc10_74.2 [symbolic = %return.patt.loc11_5.2 (constants.%return.patt.1e6)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc10: <witness> = require_complete_type %tuple.type.loc10_74.2 [symbolic = %require_complete.loc10 (constants.%require_complete.b74760.4)]
// CHECK:STDOUT:   %pack_type.loc12: type = pack_type constants.%facet_type.bd0e00.1, %arity.loc10_12.1 [symbolic = %pack_type.loc12 (constants.%pack_type.dee276.1)]
// CHECK:STDOUT:   %require_complete.loc12: <witness> = require_complete_type %pack_type.loc12 [symbolic = %require_complete.loc12 (constants.%require_complete.76946c.2)]
// CHECK:STDOUT:   %as_type: type = facet_access_type %.loc10_68.2 [symbolic = %as_type (constants.%as_type.bf997a.4)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %.loc10_68.2, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %.loc10_68.2, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %.loc10_68.2, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.5fe2c7.4)]
// CHECK:STDOUT:   %facet_value: %facet_type.bd0e00.1 = facet_value %as_type, (%SubobjectDestroy.lookup_impl_witness, %DestroyImpl.lookup_impl_witness, %Copy.lookup_impl_witness) [symbolic = %facet_value (constants.%facet_value.01b)]
// CHECK:STDOUT:   %.loc12_13.3: @Generic.%pack_type.loc12 (%pack_type.dee276.1) = pack_facet_value %T.loc10_22.1 [symbolic = %.loc12_13.3 (constants.%.e43c14.2)]
// CHECK:STDOUT:   %F.specific_fn.loc12_10.2: <specific function> = specific_function constants.%F, @F(%arity.loc10_12.1, %.loc12_13.3) [symbolic = %F.specific_fn.loc12_10.2 (constants.%F.specific_fn.91f)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @Generic.%tuple.type.loc10_74.2 (%tuple.type.e97d0c.4)) -> out %return.param: @Generic.%tuple.type.loc10_74.2 (%tuple.type.e97d0c.4) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %F.ref: %F.type = name_ref F, imports.%Main.F [concrete = constants.%F]
// CHECK:STDOUT:     %t.ref: @Generic.%tuple.type.loc10_74.2 (%tuple.type.e97d0c.4) = name_ref t, %t
// CHECK:STDOUT:     %.loc12_13.1: @Generic.%pack_type.loc12 (%pack_type.dee276.1) = pack_facet_value constants.%T.49b384.3 [symbolic = %.loc12_13.3 (constants.%.e43c14.2)]
// CHECK:STDOUT:     %.loc12_13.2: @Generic.%pack_type.loc12 (%pack_type.dee276.1) = converted constants.%T.49b384.3, %.loc12_13.1 [symbolic = %.loc12_13.3 (constants.%.e43c14.2)]
// CHECK:STDOUT:     %F.specific_fn.loc12_10.1: <specific function> = specific_function %F.ref, @F(constants.%arity, constants.%.e43c14.2) [symbolic = %F.specific_fn.loc12_10.2 (constants.%F.specific_fn.91f)]
// CHECK:STDOUT:     %.loc11_19.1: ref @Generic.%tuple.type.loc10_74.2 (%tuple.type.e97d0c.4) = splice_block %return.param {}
// CHECK:STDOUT:     %F.call: init @Generic.%tuple.type.loc10_74.2 (%tuple.type.e97d0c.4) to %.loc11_19.1 = call %F.specific_fn.loc12_10.1(%t.ref)
// CHECK:STDOUT:     return %F.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Generic(constants.%arity, constants.%T.49b384.3) {
// CHECK:STDOUT:   %arity.patt.loc10_12.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc10_12.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc10_22 => constants.%pack_type.dee276.3
// CHECK:STDOUT:   %pattern_type.loc10_22 => constants.%pattern_type.f66aac.3
// CHECK:STDOUT:   %T.patt.loc10_22.2 => constants.%T.patt.fcff5e.3
// CHECK:STDOUT:   %T.loc10_22.1 => constants.%T.49b384.3
// CHECK:STDOUT:   %.loc10_12.2 => constants.%.c7260c.4
// CHECK:STDOUT:   %.loc10_68.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc10_68.2 => constants.%.375b6f.4
// CHECK:STDOUT:   %tuple.type.loc10_74.1 => constants.%tuple.type.7dbd9d.3
// CHECK:STDOUT:   %tuple => constants.%tuple.8465a0.4
// CHECK:STDOUT:   %pack_type.loc10_74 => constants.%pack_type.8fe525.4
// CHECK:STDOUT:   %tuple.type.loc10_74.2 => constants.%tuple.type.e97d0c.4
// CHECK:STDOUT:   %pattern_type.loc10_61 => constants.%pattern_type.605822.4
// CHECK:STDOUT:   %t.param_patt.loc10_61.2 => constants.%t.param_patt.288620.2
// CHECK:STDOUT:   %t.patt.loc10_61.2 => constants.%t.patt.2ac251.2
// CHECK:STDOUT:   %.loc11_19.2 => constants.%.4a2f68.4
// CHECK:STDOUT:   %return.param_patt.loc11_19.2 => constants.%return.param_patt.9691eb.4
// CHECK:STDOUT:   %return.patt.loc11_5.2 => constants.%return.patt.1e6
// CHECK:STDOUT: }
// CHECK:STDOUT:
