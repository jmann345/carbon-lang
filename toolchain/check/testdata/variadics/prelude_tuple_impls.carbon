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
// CHECK:STDOUT:   %pack_type.508: type = pack_type %Copy.type, %arity [symbolic]
// CHECK:STDOUT:   %T.209: %pack_type.508 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Copy.impl.Op.type.e95: type = fn_type @tuple.type.as.Copy.impl.Op, @tuple.type.as.Copy.impl(%arity, %T.209) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Copy.impl.Op.99e: %tuple.type.as.Copy.impl.Op.type.e95 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.022: type = tuple_type (%i32, %i32, %i32, %i32) [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %As.type.f78: type = facet_type <@As, @As(%i32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.1b5: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.ec1(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.8e1: %Core.IntLiteral.as.As.impl.Convert.type.1b5 = struct_value () [symbolic]
// CHECK:STDOUT:   %As.impl_witness.020: <witness> = impl_witness imports.%As.impl_witness_table.e55, @Core.IntLiteral.as.As.impl.ec1(%int_32) [concrete]
// CHECK:STDOUT:   %As.facet: %As.type.f78 = facet_value Core.IntLiteral, (%As.impl_witness.020) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.a3a: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%i32, %As.facet) [concrete]
// CHECK:STDOUT:   %.bbe: type = fn_type_with_self_type %As.WithSelf.Convert.type.a3a, %As.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.5e0: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.ec1(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.b77: %Core.IntLiteral.as.As.impl.Convert.type.5e0 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound.c2f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.As.impl.Convert.b77 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.As.impl.Convert.b77, @Core.IntLiteral.as.As.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.9de: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound.755: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.As.impl.Convert.b77 [concrete]
// CHECK:STDOUT:   %bound_method.87a: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound.708: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.As.impl.Convert.b77 [concrete]
// CHECK:STDOUT:   %bound_method.662: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT:   %int_4.0c1: Core.IntLiteral = int_value 4 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound.4a8: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.As.impl.Convert.b77 [concrete]
// CHECK:STDOUT:   %bound_method.9eb: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_4.6bf: %i32 = int_value 4 [concrete]
// CHECK:STDOUT:   %tuple.cd8: %tuple.type.022 = tuple_value (%int_1.68a, %int_2.2e0, %int_3.9f3, %int_4.6bf) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %pack_type.404: type = pack_type %Copy.type, %int_4.0c1 [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %.10f6: %pack_type.404 = pack_value (%Copy.facet.b1b, %Copy.facet.b1b, %Copy.facet.b1b, %Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.6c1: <witness> = impl_witness imports.%Copy.impl_witness_table.46f, @tuple.type.as.Copy.impl(%int_4.0c1, %.10f6) [concrete]
// CHECK:STDOUT:   %Copy.facet.c83: %Copy.type = facet_value %tuple.type.022, (%Copy.impl_witness.6c1) [concrete]
// CHECK:STDOUT:   %Dup.specific_fn: <specific function> = specific_function %Dup, @Dup(%Copy.facet.c83) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dc3: @tuple.type.as.Copy.impl.%tuple.type.as.Copy.impl.Op.type (%tuple.type.as.Copy.impl.Op.type.e95) = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [symbolic = @tuple.type.as.Copy.impl.%tuple.type.as.Copy.impl.Op (constants.%tuple.type.as.Copy.impl.Op.99e)]
// CHECK:STDOUT:   %Copy.impl_witness_table.46f = impl_witness_table (%Core.import_ref.dc3), @tuple.type.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.4bf: @Core.IntLiteral.as.As.impl.ec1.%Core.IntLiteral.as.As.impl.Convert.type (%Core.IntLiteral.as.As.impl.Convert.type.1b5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.As.impl.ec1.%Core.IntLiteral.as.As.impl.Convert (constants.%Core.IntLiteral.as.As.impl.Convert.8e1)]
// CHECK:STDOUT:   %As.impl_witness_table.e55 = impl_witness_table (%Core.import_ref.4bf), @Core.IntLiteral.as.As.impl.ec1 [concrete]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call() -> out %return.param: %tuple.type.022 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Dup.ref: %Dup.type = name_ref Dup, file.%Dup.decl [concrete = constants.%Dup]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %i32.loc7_20: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %impl.elem0.loc7_17: %.bbe = impl_witness_access constants.%As.impl_witness.020, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.b77]
// CHECK:STDOUT:   %bound_method.loc7_17.1: <bound method> = bound_method %int_1, %impl.elem0.loc7_17 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound.c2f]
// CHECK:STDOUT:   %specific_fn.loc7_17: <specific function> = specific_function %impl.elem0.loc7_17, @Core.IntLiteral.as.As.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_17.2: <bound method> = bound_method %int_1, %specific_fn.loc7_17 [concrete = constants.%bound_method.9de]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call.loc7_17: init %i32 = call %bound_method.loc7_17.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc7_17.1: %i32 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call.loc7_17 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc7_17.2: %i32 = converted %int_1, %.loc7_17.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %i32.loc7_30: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %impl.elem0.loc7_27: %.bbe = impl_witness_access constants.%As.impl_witness.020, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.b77]
// CHECK:STDOUT:   %bound_method.loc7_27.1: <bound method> = bound_method %int_2, %impl.elem0.loc7_27 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound.755]
// CHECK:STDOUT:   %specific_fn.loc7_27: <specific function> = specific_function %impl.elem0.loc7_27, @Core.IntLiteral.as.As.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_27.2: <bound method> = bound_method %int_2, %specific_fn.loc7_27 [concrete = constants.%bound_method.87a]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call.loc7_27: init %i32 = call %bound_method.loc7_27.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc7_27.1: %i32 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call.loc7_27 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc7_27.2: %i32 = converted %int_2, %.loc7_27.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %i32.loc7_40: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %impl.elem0.loc7_37: %.bbe = impl_witness_access constants.%As.impl_witness.020, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.b77]
// CHECK:STDOUT:   %bound_method.loc7_37.1: <bound method> = bound_method %int_3, %impl.elem0.loc7_37 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound.708]
// CHECK:STDOUT:   %specific_fn.loc7_37: <specific function> = specific_function %impl.elem0.loc7_37, @Core.IntLiteral.as.As.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_37.2: <bound method> = bound_method %int_3, %specific_fn.loc7_37 [concrete = constants.%bound_method.662]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call.loc7_37: init %i32 = call %bound_method.loc7_37.2(%int_3) [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc7_37.1: %i32 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call.loc7_37 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc7_37.2: %i32 = converted %int_3, %.loc7_37.1 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %int_4: Core.IntLiteral = int_value 4 [concrete = constants.%int_4.0c1]
// CHECK:STDOUT:   %i32.loc7_50: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %impl.elem0.loc7_47: %.bbe = impl_witness_access constants.%As.impl_witness.020, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.b77]
// CHECK:STDOUT:   %bound_method.loc7_47.1: <bound method> = bound_method %int_4, %impl.elem0.loc7_47 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound.4a8]
// CHECK:STDOUT:   %specific_fn.loc7_47: <specific function> = specific_function %impl.elem0.loc7_47, @Core.IntLiteral.as.As.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_47.2: <bound method> = bound_method %int_4, %specific_fn.loc7_47 [concrete = constants.%bound_method.9eb]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call.loc7_47: init %i32 = call %bound_method.loc7_47.2(%int_4) [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc7_47.1: %i32 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call.loc7_47 [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc7_47.2: %i32 = converted %int_4, %.loc7_47.1 [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc7_53.1: %tuple.type.022 = tuple_literal (%.loc7_17.2, %.loc7_27.2, %.loc7_37.2, %.loc7_47.2) [concrete = constants.%tuple.cd8]
// CHECK:STDOUT:   %Copy.facet.loc7_54.1: %Copy.type = facet_value constants.%tuple.type.022, (constants.%Copy.impl_witness.6c1) [concrete = constants.%Copy.facet.c83]
// CHECK:STDOUT:   %.loc7_54.1: %Copy.type = converted constants.%tuple.type.022, %Copy.facet.loc7_54.1 [concrete = constants.%Copy.facet.c83]
// CHECK:STDOUT:   %Copy.facet.loc7_54.2: %Copy.type = facet_value constants.%tuple.type.022, (constants.%Copy.impl_witness.6c1) [concrete = constants.%Copy.facet.c83]
// CHECK:STDOUT:   %.loc7_54.2: %Copy.type = converted constants.%tuple.type.022, %Copy.facet.loc7_54.2 [concrete = constants.%Copy.facet.c83]
// CHECK:STDOUT:   %Dup.specific_fn: <specific function> = specific_function %Dup.ref, @Dup(constants.%Copy.facet.c83) [concrete = constants.%Dup.specific_fn]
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
// CHECK:STDOUT:   %EqWith.type.c2b: type = facet_type <@EqWith, @EqWith(%tuple.type.8a6)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.1cb: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.6da(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.4d5: %Int.as.EqWith.impl.Equal.type.1cb = struct_value () [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %Eq.type: type = facet_type <@Eq> [concrete]
// CHECK:STDOUT:   %pack_type.c26: type = pack_type %Eq.type, %arity [symbolic]
// CHECK:STDOUT:   %T.ab6: %pack_type.c26 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.type.b17: type = fn_type @tuple.type.as.EqWith.impl.Equal, @tuple.type.as.EqWith.impl(%arity, %T.ab6) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.5a4: %tuple.type.as.EqWith.impl.Equal.type.b17 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.b7f: type = pack_type type, %int_2 [concrete]
// CHECK:STDOUT:   %.62a: %pack_type.b7f = pack_value (%i32, %i64) [concrete]
// CHECK:STDOUT:   %pack_type.10a: type = pack_type %Eq.type, %int_2 [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.5b6: <witness> = impl_witness imports.%EqWith.impl_witness_table.a10, @Int.as.EqWith.impl.6da(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Eq.facet.c3a: %Eq.type = facet_value %i32, (%EqWith.impl_witness.5b6) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.3c5: <witness> = impl_witness imports.%EqWith.impl_witness_table.a10, @Int.as.EqWith.impl.6da(%int_64, %int_64) [concrete]
// CHECK:STDOUT:   %Eq.facet.98f: %Eq.type = facet_value %i64, (%EqWith.impl_witness.3c5) [concrete]
// CHECK:STDOUT:   %.c2c: %pack_type.10a = pack_value (%Eq.facet.c3a, %Eq.facet.98f) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.2b5: <witness> = impl_witness imports.%EqWith.impl_witness_table.575, @tuple.type.as.EqWith.impl(%int_2, %.c2c) [concrete]
// CHECK:STDOUT:   %EqWith.facet.377: %EqWith.type.c2b = facet_value %tuple.type.8a6, (%EqWith.impl_witness.2b5) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.851: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%tuple.type.8a6, %EqWith.facet.377) [concrete]
// CHECK:STDOUT:   %.52d: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.851, %EqWith.facet.377 [concrete]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.type.00c: type = fn_type @tuple.type.as.EqWith.impl.Equal, @tuple.type.as.EqWith.impl(%int_2, %.c2c) [concrete]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.574: %tuple.type.as.EqWith.impl.Equal.type.00c = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %tuple.type.as.EqWith.impl.Equal.574, @tuple.type.as.EqWith.impl.Equal(%int_2, %.c2c) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.b6c: @Int.as.EqWith.impl.6da.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.1cb) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.6da.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.4d5)]
// CHECK:STDOUT:   %Core.import_ref.07d = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a10 = impl_witness_table (%Core.import_ref.b6c, %Core.import_ref.07d), @Int.as.EqWith.impl.6da [concrete]
// CHECK:STDOUT:   %Core.import_ref.4a2: @tuple.type.as.EqWith.impl.%tuple.type.as.EqWith.impl.Equal.type (%tuple.type.as.EqWith.impl.Equal.type.b17) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @tuple.type.as.EqWith.impl.%tuple.type.as.EqWith.impl.Equal (constants.%tuple.type.as.EqWith.impl.Equal.5a4)]
// CHECK:STDOUT:   %Core.import_ref.071 = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.575 = impl_witness_table (%Core.import_ref.4a2, %Core.import_ref.071), @tuple.type.as.EqWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%a.param: %tuple.type.8a6, %b.param: %tuple.type.8a6) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %tuple.type.8a6 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %tuple.type.8a6 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.52d = impl_witness_access constants.%EqWith.impl_witness.2b5, element0 [concrete = constants.%tuple.type.as.EqWith.impl.Equal.574]
// CHECK:STDOUT:   %bound_method.loc5_12.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %int_2.loc5_12.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc5_12.1: %pack_type.b7f = pack_value (constants.%i32, constants.%i64) [concrete = constants.%.62a]
// CHECK:STDOUT:   %int_2.loc5_12.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc5_12.2: %pack_type.b7f = pack_value (constants.%i32, constants.%i64) [concrete = constants.%.62a]
// CHECK:STDOUT:   %int_2.loc5_12.3: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc5_12.3: %pack_type.b7f = pack_value (constants.%i32, constants.%i64) [concrete = constants.%.62a]
// CHECK:STDOUT:   %int_2.loc5_12.4: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc5_12.4: %pack_type.b7f = pack_value (constants.%i32, constants.%i64) [concrete = constants.%.62a]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @tuple.type.as.EqWith.impl.Equal(constants.%int_2, constants.%.c2c) [concrete = constants.%tuple.type.as.EqWith.impl.Equal.specific_fn]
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
// CHECK:STDOUT:   %OrderedWith.type.a9c: type = facet_type <@OrderedWith, @OrderedWith(%tuple.type.8a6)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.type.5a5: type = fn_type @Int.as.OrderedWith.impl.Less.1, @Int.as.OrderedWith.impl.e5c(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.24b: %Int.as.OrderedWith.impl.Less.type.5a5 = struct_value () [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %Ordered.type: type = facet_type <@Ordered> [concrete]
// CHECK:STDOUT:   %pack_type.382: type = pack_type %Ordered.type, %arity [symbolic]
// CHECK:STDOUT:   %T.db0: %pack_type.382 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.OrderedWith.impl.Less.type.547: type = fn_type @tuple.type.as.OrderedWith.impl.Less, @tuple.type.as.OrderedWith.impl(%arity, %T.db0) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.OrderedWith.impl.Less.db7: %tuple.type.as.OrderedWith.impl.Less.type.547 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.b7f: type = pack_type type, %int_2 [concrete]
// CHECK:STDOUT:   %.62a: %pack_type.b7f = pack_value (%i32, %i64) [concrete]
// CHECK:STDOUT:   %pack_type.bb7: type = pack_type %Ordered.type, %int_2 [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.51a: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.bca, @Int.as.OrderedWith.impl.e5c(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Ordered.facet.63d: %Ordered.type = facet_value %i32, (%OrderedWith.impl_witness.51a) [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.ca2: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.bca, @Int.as.OrderedWith.impl.e5c(%int_64, %int_64) [concrete]
// CHECK:STDOUT:   %Ordered.facet.1dc: %Ordered.type = facet_value %i64, (%OrderedWith.impl_witness.ca2) [concrete]
// CHECK:STDOUT:   %.a18: %pack_type.bb7 = pack_value (%Ordered.facet.63d, %Ordered.facet.1dc) [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.7ef: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.229, @tuple.type.as.OrderedWith.impl(%int_2, %.a18) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.3a2: %OrderedWith.type.a9c = facet_value %tuple.type.8a6, (%OrderedWith.impl_witness.7ef) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.06b: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%tuple.type.8a6, %OrderedWith.facet.3a2) [concrete]
// CHECK:STDOUT:   %.482: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.06b, %OrderedWith.facet.3a2 [concrete]
// CHECK:STDOUT:   %tuple.type.as.OrderedWith.impl.Less.type.f18: type = fn_type @tuple.type.as.OrderedWith.impl.Less, @tuple.type.as.OrderedWith.impl(%int_2, %.a18) [concrete]
// CHECK:STDOUT:   %tuple.type.as.OrderedWith.impl.Less.c0a: %tuple.type.as.OrderedWith.impl.Less.type.f18 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.OrderedWith.impl.Less.specific_fn: <specific function> = specific_function %tuple.type.as.OrderedWith.impl.Less.c0a, @tuple.type.as.OrderedWith.impl.Less(%int_2, %.a18) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.792: @Int.as.OrderedWith.impl.e5c.%Int.as.OrderedWith.impl.Less.type (%Int.as.OrderedWith.impl.Less.type.5a5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.e5c.%Int.as.OrderedWith.impl.Less (constants.%Int.as.OrderedWith.impl.Less.24b)]
// CHECK:STDOUT:   %Core.import_ref.603 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.68d = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.98b = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.bca = impl_witness_table (%Core.import_ref.792, %Core.import_ref.603, %Core.import_ref.68d, %Core.import_ref.98b), @Int.as.OrderedWith.impl.e5c [concrete]
// CHECK:STDOUT:   %Core.import_ref.2f6: @tuple.type.as.OrderedWith.impl.%tuple.type.as.OrderedWith.impl.Less.type (%tuple.type.as.OrderedWith.impl.Less.type.547) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @tuple.type.as.OrderedWith.impl.%tuple.type.as.OrderedWith.impl.Less (constants.%tuple.type.as.OrderedWith.impl.Less.db7)]
// CHECK:STDOUT:   %Core.import_ref.54b = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.8da = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.80a = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.229 = impl_witness_table (%Core.import_ref.2f6, %Core.import_ref.54b, %Core.import_ref.8da, %Core.import_ref.80a), @tuple.type.as.OrderedWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%a.param: %tuple.type.8a6, %b.param: %tuple.type.8a6) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %tuple.type.8a6 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %tuple.type.8a6 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.482 = impl_witness_access constants.%OrderedWith.impl_witness.7ef, element0 [concrete = constants.%tuple.type.as.OrderedWith.impl.Less.c0a]
// CHECK:STDOUT:   %bound_method.loc5_12.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %int_2.loc5_12.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc5_12.1: %pack_type.b7f = pack_value (constants.%i32, constants.%i64) [concrete = constants.%.62a]
// CHECK:STDOUT:   %int_2.loc5_12.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc5_12.2: %pack_type.b7f = pack_value (constants.%i32, constants.%i64) [concrete = constants.%.62a]
// CHECK:STDOUT:   %int_2.loc5_12.3: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc5_12.3: %pack_type.b7f = pack_value (constants.%i32, constants.%i64) [concrete = constants.%.62a]
// CHECK:STDOUT:   %int_2.loc5_12.4: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc5_12.4: %pack_type.b7f = pack_value (constants.%i32, constants.%i64) [concrete = constants.%.62a]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @tuple.type.as.OrderedWith.impl.Less(constants.%int_2, constants.%.a18) [concrete = constants.%tuple.type.as.OrderedWith.impl.Less.specific_fn]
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
// CHECK:STDOUT:   %Self.dd2: %Copy.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0c13a8.1: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Self.dd2) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.d3dbbd.1: %Copy.WithSelf.Op.type.0c13a8.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %pattern_type.966: type = pattern_type %Copy.type [concrete]
// CHECK:STDOUT:   %T.patt.b0b: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.dd2: %Copy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.39d: type = facet_access_type %T.dd2 [symbolic]
// CHECK:STDOUT:   %pattern_type.4af751.2: type = pattern_type %T.as_type.39d [symbolic]
// CHECK:STDOUT:   %x.param_patt: %pattern_type.4af751.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.422: %pattern_type.4af751.2 = wrapper_binding_pattern x, %x.param_patt [symbolic]
// CHECK:STDOUT:   %tuple.type.319: type = tuple_type (%Copy.type, %Copy.type) [concrete]
// CHECK:STDOUT:   %tuple.b47: %tuple.type.319 = tuple_value (%T.dd2, %T.dd2) [symbolic]
// CHECK:STDOUT:   %tuple.type.c96: type = tuple_type (%T.as_type.39d, %T.as_type.39d) [symbolic]
// CHECK:STDOUT:   %.363: Core.Form = init_form %tuple.type.c96 [symbolic]
// CHECK:STDOUT:   %pattern_type.b60: type = pattern_type %tuple.type.c96 [symbolic]
// CHECK:STDOUT:   %return.param_patt.ad1: %pattern_type.b60 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.daa: %pattern_type.b60 = return_slot_pattern %return.param_patt.ad1, %tuple.type.c96 [symbolic]
// CHECK:STDOUT:   %Dup.type: type = fn_type @Dup [concrete]
// CHECK:STDOUT:   %Dup: %Dup.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.c97: <witness> = require_complete_type %T.as_type.39d [symbolic]
// CHECK:STDOUT:   %require_complete.125: <witness> = require_complete_type %tuple.type.c96 [symbolic]
// CHECK:STDOUT:   %p.patt: %pattern_type.b60 = value_binding_pattern p [symbolic]
// CHECK:STDOUT:   %Copy.assoc_type: type = assoc_entity_type @Copy [concrete]
// CHECK:STDOUT:   %assoc0.89f: %Copy.assoc_type = assoc_entity element0, imports.%Core.import_ref.d23 [concrete]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.334: <witness> = lookup_impl_witness %tuple.type.c96, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %tuple.type.c96, (%Copy.lookup_impl_witness.334) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.269: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %.731: type = fn_type_with_self_type %Copy.WithSelf.Op.type.269, %Copy.facet [symbolic]
// CHECK:STDOUT:   %impl.elem0.636: %.731 = impl_witness_access %Copy.lookup_impl_witness.334, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.fa2: <specific function> = specific_impl_function %impl.elem0.636, @Copy.WithSelf.Op(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %Eq.type: type = facet_type <@Eq> [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %EqWith.type.c96: type = facet_type <@EqWith, @EqWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.98a: %EqWith.type.c96 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.92e: type = assoc_entity_type @EqWith, @EqWith(%Other) [symbolic]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.740: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Other, %Self.98a) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.c66: %EqWith.WithSelf.Equal.type.740 = struct_value () [symbolic]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %pattern_type.597: type = pattern_type %Eq.type [concrete]
// CHECK:STDOUT:   %T.patt.adc: %pattern_type.597 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.0c8: %Eq.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %tuple.type.524: type = tuple_type (%Eq.type, %Eq.type) [concrete]
// CHECK:STDOUT:   %tuple.243: %tuple.type.524 = tuple_value (%T.0c8, %T.0c8) [symbolic]
// CHECK:STDOUT:   %T.as_type.fde: type = facet_access_type %T.0c8 [symbolic]
// CHECK:STDOUT:   %tuple.type.5e5: type = tuple_type (%T.as_type.fde, %T.as_type.fde) [symbolic]
// CHECK:STDOUT:   %pattern_type.379: type = pattern_type %tuple.type.5e5 [symbolic]
// CHECK:STDOUT:   %a.param_patt.6dd: %pattern_type.379 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.e7b: %pattern_type.379 = wrapper_binding_pattern a, %a.param_patt.6dd [symbolic]
// CHECK:STDOUT:   %b.param_patt.8e8: %pattern_type.379 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.fb2: %pattern_type.379 = wrapper_binding_pattern b, %b.param_patt.8e8 [symbolic]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Same.type: type = fn_type @Same [concrete]
// CHECK:STDOUT:   %Same: %Same.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.0f2: <witness> = require_complete_type %tuple.type.5e5 [symbolic]
// CHECK:STDOUT:   %EqWith.type.edc: type = facet_type <@EqWith, @EqWith(%tuple.type.5e5)> [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.2fb: type = assoc_entity_type @EqWith, @EqWith(%tuple.type.5e5) [symbolic]
// CHECK:STDOUT:   %assoc0.302: %EqWith.assoc_type.2fb = assoc_entity element0, imports.%Core.import_ref.73d [symbolic]
// CHECK:STDOUT:   %require_complete.c8e: <witness> = require_complete_type %EqWith.type.edc [symbolic]
// CHECK:STDOUT:   %assoc0.1aa893.3: %EqWith.assoc_type.92e = assoc_entity element0, imports.%Core.import_ref.743162.3 [symbolic]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness.7c8: <witness> = lookup_impl_witness %tuple.type.5e5, @EqWith, @EqWith(%tuple.type.5e5) [symbolic]
// CHECK:STDOUT:   %EqWith.facet.566: %EqWith.type.edc = facet_value %tuple.type.5e5, (%EqWith.lookup_impl_witness.7c8) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.983: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%tuple.type.5e5, %EqWith.facet.566) [symbolic]
// CHECK:STDOUT:   %.5c8: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.983, %EqWith.facet.566 [symbolic]
// CHECK:STDOUT:   %impl.elem0.325: %.5c8 = impl_witness_access %EqWith.lookup_impl_witness.7c8, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.7c8: <specific function> = specific_impl_function %impl.elem0.325, @EqWith.WithSelf.Equal(%tuple.type.5e5, %EqWith.facet.566) [symbolic]
// CHECK:STDOUT:   %Ordered.type: type = facet_type <@Ordered> [concrete]
// CHECK:STDOUT:   %OrderedWith.type.ad8: type = generic_interface_type @OrderedWith [concrete]
// CHECK:STDOUT:   %OrderedWith.generic: %OrderedWith.type.ad8 = struct_value () [concrete]
// CHECK:STDOUT:   %OrderedWith.type.c69: type = facet_type <@OrderedWith, @OrderedWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.ef2: %OrderedWith.type.c69 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %OrderedWith.assoc_type.06a: type = assoc_entity_type @OrderedWith, @OrderedWith(%Other) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.419: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%Other, %Self.ef2) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.08c: %OrderedWith.WithSelf.Less.type.419 = struct_value () [symbolic]
// CHECK:STDOUT:   %pattern_type.1b9: type = pattern_type %Ordered.type [concrete]
// CHECK:STDOUT:   %T.patt.554: %pattern_type.1b9 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.590: %Ordered.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %U.patt: %pattern_type.1b9 = symbolic_binding_pattern U, 1 [symbolic]
// CHECK:STDOUT:   %U: %Ordered.type = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %tuple.type.aa1: type = tuple_type (%Ordered.type, %Ordered.type) [concrete]
// CHECK:STDOUT:   %tuple.fd2: %tuple.type.aa1 = tuple_value (%T.590, %U) [symbolic]
// CHECK:STDOUT:   %T.as_type.36a: type = facet_access_type %T.590 [symbolic]
// CHECK:STDOUT:   %U.as_type: type = facet_access_type %U [symbolic]
// CHECK:STDOUT:   %tuple.type.194: type = tuple_type (%T.as_type.36a, %U.as_type) [symbolic]
// CHECK:STDOUT:   %pattern_type.181: type = pattern_type %tuple.type.194 [symbolic]
// CHECK:STDOUT:   %a.param_patt.9f1: %pattern_type.181 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.c21: %pattern_type.181 = wrapper_binding_pattern a, %a.param_patt.9f1 [symbolic]
// CHECK:STDOUT:   %b.param_patt.0a1: %pattern_type.181 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.83a: %pattern_type.181 = wrapper_binding_pattern b, %b.param_patt.0a1 [symbolic]
// CHECK:STDOUT:   %Before.type: type = fn_type @Before [concrete]
// CHECK:STDOUT:   %Before: %Before.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.a29: <witness> = require_complete_type %tuple.type.194 [symbolic]
// CHECK:STDOUT:   %OrderedWith.type.91a: type = facet_type <@OrderedWith, @OrderedWith(%tuple.type.194)> [symbolic]
// CHECK:STDOUT:   %OrderedWith.assoc_type.44e: type = assoc_entity_type @OrderedWith, @OrderedWith(%tuple.type.194) [symbolic]
// CHECK:STDOUT:   %assoc0.334: %OrderedWith.assoc_type.44e = assoc_entity element0, imports.%Core.import_ref.608 [symbolic]
// CHECK:STDOUT:   %require_complete.eca: <witness> = require_complete_type %OrderedWith.type.91a [symbolic]
// CHECK:STDOUT:   %assoc0.211: %OrderedWith.assoc_type.06a = assoc_entity element0, imports.%Core.import_ref.0c9b4e.1 [symbolic]
// CHECK:STDOUT:   %OrderedWith.lookup_impl_witness.a88: <witness> = lookup_impl_witness %tuple.type.194, @OrderedWith, @OrderedWith(%tuple.type.194) [symbolic]
// CHECK:STDOUT:   %OrderedWith.facet.8cd: %OrderedWith.type.91a = facet_value %tuple.type.194, (%OrderedWith.lookup_impl_witness.a88) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.84f: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%tuple.type.194, %OrderedWith.facet.8cd) [symbolic]
// CHECK:STDOUT:   %.a9e: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.84f, %OrderedWith.facet.8cd [symbolic]
// CHECK:STDOUT:   %impl.elem0.950: %.a9e = impl_witness_access %OrderedWith.lookup_impl_witness.a88, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.a29: <specific function> = specific_impl_function %impl.elem0.950, @OrderedWith.WithSelf.Less(%tuple.type.194, %OrderedWith.facet.8cd) [symbolic]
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
// CHECK:STDOUT:   %Core.import_ref.d40: %Copy.assoc_type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc0.89f]
// CHECK:STDOUT:   %Core.import_ref.d23: @Copy.WithSelf.%Copy.WithSelf.Op.type (%Copy.WithSelf.Op.type.0c13a8.1) = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [symbolic = @Copy.WithSelf.%Copy.WithSelf.Op (constants.%Copy.WithSelf.Op.d3dbbd.1)]
// CHECK:STDOUT:   %Core.Eq: type = import_ref Core//prelude/operators/comparison, Eq, loaded [concrete = constants.%Eq.type]
// CHECK:STDOUT:   %Core.import_ref.fc7: @EqWith.WithSelf.%EqWith.assoc_type (%EqWith.assoc_type.92e) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%assoc0 (constants.%assoc0.1aa893.3)]
// CHECK:STDOUT:   %Core.import_ref.73d: @EqWith.WithSelf.%EqWith.WithSelf.Equal.type (%EqWith.WithSelf.Equal.type.740) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%EqWith.WithSelf.Equal (constants.%EqWith.WithSelf.Equal.c66)]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.743162.3 = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.Ordered: type = import_ref Core//prelude/operators/comparison, Ordered, loaded [concrete = constants.%Ordered.type]
// CHECK:STDOUT:   %Core.import_ref.a90: @OrderedWith.WithSelf.%OrderedWith.assoc_type (%OrderedWith.assoc_type.06a) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @OrderedWith.WithSelf.%assoc0 (constants.%assoc0.211)]
// CHECK:STDOUT:   %Core.import_ref.608: @OrderedWith.WithSelf.%OrderedWith.WithSelf.Less.type (%OrderedWith.WithSelf.Less.type.419) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @OrderedWith.WithSelf.%OrderedWith.WithSelf.Less (constants.%OrderedWith.WithSelf.Less.08c)]
// CHECK:STDOUT:   %Core.OrderedWith: %OrderedWith.type.ad8 = import_ref Core//prelude/operators/comparison, OrderedWith, loaded [concrete = constants.%OrderedWith.generic]
// CHECK:STDOUT:   %Core.import_ref.0c9b4e.1 = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Dup.decl: %Dup.type = fn_decl @Dup [concrete = constants.%Dup] {
// CHECK:STDOUT:     %T.patt.loc4_9.1: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc4_9.2 (constants.%T.patt.b0b)]
// CHECK:STDOUT:     %x.param_patt.loc4_23.1: @Dup.%pattern_type.loc4_23 (%pattern_type.4af751.2) = value_param_pattern [symbolic = %x.param_patt.loc4_23.2 (constants.%x.param_patt)]
// CHECK:STDOUT:     %x.patt.loc4_23.1: @Dup.%pattern_type.loc4_23 (%pattern_type.4af751.2) = wrapper_binding_pattern x, %x.param_patt.loc4_23.1 [symbolic = %x.patt.loc4_23.2 (constants.%x.patt.422)]
// CHECK:STDOUT:     %return.param_patt.loc4_36.1: @Dup.%pattern_type.loc4_36 (%pattern_type.b60) = out_param_pattern [symbolic = %return.param_patt.loc4_36.2 (constants.%return.param_patt.ad1)]
// CHECK:STDOUT:     %return.patt.loc4_28.1: @Dup.%pattern_type.loc4_36 (%pattern_type.b60) = return_slot_pattern %return.param_patt.loc4_36.1, %.loc4_36.6 [symbolic = %return.patt.loc4_28.2 (constants.%return.patt.daa)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref.loc4_32: %Copy.type = name_ref T, %T.loc4_9.2 [symbolic = %T.loc4_9.1 (constants.%T.dd2)]
// CHECK:STDOUT:     %T.ref.loc4_35: %Copy.type = name_ref T, %T.loc4_9.2 [symbolic = %T.loc4_9.1 (constants.%T.dd2)]
// CHECK:STDOUT:     %.loc4_36.3: %tuple.type.319 = tuple_literal (%T.ref.loc4_32, %T.ref.loc4_35) [symbolic = %tuple.loc4 (constants.%tuple.b47)]
// CHECK:STDOUT:     %T.as_type.loc4_36.1: type = facet_access_type constants.%T.dd2 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.39d)]
// CHECK:STDOUT:     %.loc4_36.4: type = converted constants.%T.dd2, %T.as_type.loc4_36.1 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.39d)]
// CHECK:STDOUT:     %T.as_type.loc4_36.2: type = facet_access_type constants.%T.dd2 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.39d)]
// CHECK:STDOUT:     %.loc4_36.5: type = converted constants.%T.dd2, %T.as_type.loc4_36.2 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.39d)]
// CHECK:STDOUT:     %.loc4_36.6: type = converted %.loc4_36.3, constants.%tuple.type.c96 [symbolic = %tuple.type (constants.%tuple.type.c96)]
// CHECK:STDOUT:     %.loc4_36.7: Core.Form = init_form %.loc4_36.6 [symbolic = %.loc4_36.2 (constants.%.363)]
// CHECK:STDOUT:     %.loc4_15: type = splice_block %Copy.ref.loc4 [concrete = constants.%Copy.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref.loc4: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref.loc4: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc4_9.2: %Copy.type = symbolic_binding T, 0 [symbolic = %T.loc4_9.1 (constants.%T.dd2)]
// CHECK:STDOUT:     %x.param: @Dup.%T.as_type.loc4_25.1 (%T.as_type.39d) = value_param call_param0
// CHECK:STDOUT:     %.loc4_25.1: type = splice_block %.loc4_25.2 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.39d)] {
// CHECK:STDOUT:       %T.ref.loc4_25: %Copy.type = name_ref T, %T.loc4_9.2 [symbolic = %T.loc4_9.1 (constants.%T.dd2)]
// CHECK:STDOUT:       %T.as_type.loc4_25.2: type = facet_access_type %T.ref.loc4_25 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.39d)]
// CHECK:STDOUT:       %.loc4_25.2: type = converted %T.ref.loc4_25, %T.as_type.loc4_25.2 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.39d)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @Dup.%T.as_type.loc4_25.1 (%T.as_type.39d) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref @Dup.%tuple.type (%tuple.type.c96) = out_param call_param1
// CHECK:STDOUT:     %return: ref @Dup.%tuple.type (%tuple.type.c96) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Same.decl: %Same.type = fn_decl @Same [concrete = constants.%Same] {
// CHECK:STDOUT:     %T.patt.loc9_10.1: %pattern_type.597 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc9_10.2 (constants.%T.patt.adc)]
// CHECK:STDOUT:     %a.param_patt.loc9_22.1: @Same.%pattern_type (%pattern_type.379) = value_param_pattern [symbolic = %a.param_patt.loc9_22.2 (constants.%a.param_patt.6dd)]
// CHECK:STDOUT:     %a.patt.loc9_22.1: @Same.%pattern_type (%pattern_type.379) = wrapper_binding_pattern a, %a.param_patt.loc9_22.1 [symbolic = %a.patt.loc9_22.2 (constants.%a.patt.e7b)]
// CHECK:STDOUT:     %b.param_patt.loc9_33.1: @Same.%pattern_type (%pattern_type.379) = value_param_pattern [symbolic = %b.param_patt.loc9_33.2 (constants.%b.param_patt.8e8)]
// CHECK:STDOUT:     %b.patt.loc9_33.1: @Same.%pattern_type (%pattern_type.379) = wrapper_binding_pattern b, %b.param_patt.loc9_33.1 [symbolic = %b.patt.loc9_33.2 (constants.%b.patt.fb2)]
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
// CHECK:STDOUT:     %T.loc9_10.2: %Eq.type = symbolic_binding T, 0 [symbolic = %T.loc9_10.1 (constants.%T.0c8)]
// CHECK:STDOUT:     %a.param: @Same.%tuple.type (%tuple.type.5e5) = value_param call_param0
// CHECK:STDOUT:     %.loc9_29.1: type = splice_block %.loc9_29.5 [symbolic = %tuple.type (constants.%tuple.type.5e5)] {
// CHECK:STDOUT:       %T.ref.loc9_25: %Eq.type = name_ref T, %T.loc9_10.2 [symbolic = %T.loc9_10.1 (constants.%T.0c8)]
// CHECK:STDOUT:       %T.ref.loc9_28: %Eq.type = name_ref T, %T.loc9_10.2 [symbolic = %T.loc9_10.1 (constants.%T.0c8)]
// CHECK:STDOUT:       %.loc9_29.2: %tuple.type.524 = tuple_literal (%T.ref.loc9_25, %T.ref.loc9_28) [symbolic = %tuple (constants.%tuple.243)]
// CHECK:STDOUT:       %T.as_type.loc9_29.2: type = facet_access_type constants.%T.0c8 [symbolic = %T.as_type.loc9_29.1 (constants.%T.as_type.fde)]
// CHECK:STDOUT:       %.loc9_29.3: type = converted constants.%T.0c8, %T.as_type.loc9_29.2 [symbolic = %T.as_type.loc9_29.1 (constants.%T.as_type.fde)]
// CHECK:STDOUT:       %T.as_type.loc9_29.3: type = facet_access_type constants.%T.0c8 [symbolic = %T.as_type.loc9_29.1 (constants.%T.as_type.fde)]
// CHECK:STDOUT:       %.loc9_29.4: type = converted constants.%T.0c8, %T.as_type.loc9_29.3 [symbolic = %T.as_type.loc9_29.1 (constants.%T.as_type.fde)]
// CHECK:STDOUT:       %.loc9_29.5: type = converted %.loc9_29.2, constants.%tuple.type.5e5 [symbolic = %tuple.type (constants.%tuple.type.5e5)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: @Same.%tuple.type (%tuple.type.5e5) = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: @Same.%tuple.type (%tuple.type.5e5) = value_param call_param1
// CHECK:STDOUT:     %.loc9_40.1: type = splice_block %.loc9_40.5 [symbolic = %tuple.type (constants.%tuple.type.5e5)] {
// CHECK:STDOUT:       %T.ref.loc9_36: %Eq.type = name_ref T, %T.loc9_10.2 [symbolic = %T.loc9_10.1 (constants.%T.0c8)]
// CHECK:STDOUT:       %T.ref.loc9_39: %Eq.type = name_ref T, %T.loc9_10.2 [symbolic = %T.loc9_10.1 (constants.%T.0c8)]
// CHECK:STDOUT:       %.loc9_40.2: %tuple.type.524 = tuple_literal (%T.ref.loc9_36, %T.ref.loc9_39) [symbolic = %tuple (constants.%tuple.243)]
// CHECK:STDOUT:       %T.as_type.loc9_40.1: type = facet_access_type constants.%T.0c8 [symbolic = %T.as_type.loc9_29.1 (constants.%T.as_type.fde)]
// CHECK:STDOUT:       %.loc9_40.3: type = converted constants.%T.0c8, %T.as_type.loc9_40.1 [symbolic = %T.as_type.loc9_29.1 (constants.%T.as_type.fde)]
// CHECK:STDOUT:       %T.as_type.loc9_40.2: type = facet_access_type constants.%T.0c8 [symbolic = %T.as_type.loc9_29.1 (constants.%T.as_type.fde)]
// CHECK:STDOUT:       %.loc9_40.4: type = converted constants.%T.0c8, %T.as_type.loc9_40.2 [symbolic = %T.as_type.loc9_29.1 (constants.%T.as_type.fde)]
// CHECK:STDOUT:       %.loc9_40.5: type = converted %.loc9_40.2, constants.%tuple.type.5e5 [symbolic = %tuple.type (constants.%tuple.type.5e5)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: @Same.%tuple.type (%tuple.type.5e5) = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Before.decl: %Before.type = fn_decl @Before [concrete = constants.%Before] {
// CHECK:STDOUT:     %T.patt.loc13_12.1: %pattern_type.1b9 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc13_12.2 (constants.%T.patt.554)]
// CHECK:STDOUT:     %U.patt.loc13_29.1: %pattern_type.1b9 = symbolic_binding_pattern U, 1 [symbolic = %U.patt.loc13_29.2 (constants.%U.patt)]
// CHECK:STDOUT:     %a.param_patt.loc13_46.1: @Before.%pattern_type (%pattern_type.181) = value_param_pattern [symbolic = %a.param_patt.loc13_46.2 (constants.%a.param_patt.9f1)]
// CHECK:STDOUT:     %a.patt.loc13_46.1: @Before.%pattern_type (%pattern_type.181) = wrapper_binding_pattern a, %a.param_patt.loc13_46.1 [symbolic = %a.patt.loc13_46.2 (constants.%a.patt.c21)]
// CHECK:STDOUT:     %b.param_patt.loc13_57.1: @Before.%pattern_type (%pattern_type.181) = value_param_pattern [symbolic = %b.param_patt.loc13_57.2 (constants.%b.param_patt.0a1)]
// CHECK:STDOUT:     %b.patt.loc13_57.1: @Before.%pattern_type (%pattern_type.181) = wrapper_binding_pattern b, %b.param_patt.loc13_57.1 [symbolic = %b.patt.loc13_57.2 (constants.%b.patt.83a)]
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
// CHECK:STDOUT:     %T.loc13_12.2: %Ordered.type = symbolic_binding T, 0 [symbolic = %T.loc13_12.1 (constants.%T.590)]
// CHECK:STDOUT:     %.loc13_35: type = splice_block %Ordered.ref.loc13_35 [concrete = constants.%Ordered.type] {
// CHECK:STDOUT:       %.Self.frozen.loc13_29: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref.loc13_31: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Ordered.ref.loc13_35: type = name_ref Ordered, imports.%Core.Ordered [concrete = constants.%Ordered.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc13_29.2: %Ordered.type = symbolic_binding U, 1 [symbolic = %U.loc13_29.1 (constants.%U)]
// CHECK:STDOUT:     %a.param: @Before.%tuple.type (%tuple.type.194) = value_param call_param0
// CHECK:STDOUT:     %.loc13_53.1: type = splice_block %.loc13_53.5 [symbolic = %tuple.type (constants.%tuple.type.194)] {
// CHECK:STDOUT:       %T.ref.loc13_49: %Ordered.type = name_ref T, %T.loc13_12.2 [symbolic = %T.loc13_12.1 (constants.%T.590)]
// CHECK:STDOUT:       %U.ref.loc13_52: %Ordered.type = name_ref U, %U.loc13_29.2 [symbolic = %U.loc13_29.1 (constants.%U)]
// CHECK:STDOUT:       %.loc13_53.2: %tuple.type.aa1 = tuple_literal (%T.ref.loc13_49, %U.ref.loc13_52) [symbolic = %tuple (constants.%tuple.fd2)]
// CHECK:STDOUT:       %T.as_type.loc13_53.2: type = facet_access_type constants.%T.590 [symbolic = %T.as_type.loc13_53.1 (constants.%T.as_type.36a)]
// CHECK:STDOUT:       %.loc13_53.3: type = converted constants.%T.590, %T.as_type.loc13_53.2 [symbolic = %T.as_type.loc13_53.1 (constants.%T.as_type.36a)]
// CHECK:STDOUT:       %U.as_type.loc13_53.2: type = facet_access_type constants.%U [symbolic = %U.as_type.loc13_53.1 (constants.%U.as_type)]
// CHECK:STDOUT:       %.loc13_53.4: type = converted constants.%U, %U.as_type.loc13_53.2 [symbolic = %U.as_type.loc13_53.1 (constants.%U.as_type)]
// CHECK:STDOUT:       %.loc13_53.5: type = converted %.loc13_53.2, constants.%tuple.type.194 [symbolic = %tuple.type (constants.%tuple.type.194)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: @Before.%tuple.type (%tuple.type.194) = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: @Before.%tuple.type (%tuple.type.194) = value_param call_param1
// CHECK:STDOUT:     %.loc13_64.1: type = splice_block %.loc13_64.5 [symbolic = %tuple.type (constants.%tuple.type.194)] {
// CHECK:STDOUT:       %T.ref.loc13_60: %Ordered.type = name_ref T, %T.loc13_12.2 [symbolic = %T.loc13_12.1 (constants.%T.590)]
// CHECK:STDOUT:       %U.ref.loc13_63: %Ordered.type = name_ref U, %U.loc13_29.2 [symbolic = %U.loc13_29.1 (constants.%U)]
// CHECK:STDOUT:       %.loc13_64.2: %tuple.type.aa1 = tuple_literal (%T.ref.loc13_60, %U.ref.loc13_63) [symbolic = %tuple (constants.%tuple.fd2)]
// CHECK:STDOUT:       %T.as_type.loc13_64: type = facet_access_type constants.%T.590 [symbolic = %T.as_type.loc13_53.1 (constants.%T.as_type.36a)]
// CHECK:STDOUT:       %.loc13_64.3: type = converted constants.%T.590, %T.as_type.loc13_64 [symbolic = %T.as_type.loc13_53.1 (constants.%T.as_type.36a)]
// CHECK:STDOUT:       %U.as_type.loc13_64: type = facet_access_type constants.%U [symbolic = %U.as_type.loc13_53.1 (constants.%U.as_type)]
// CHECK:STDOUT:       %.loc13_64.4: type = converted constants.%U, %U.as_type.loc13_64 [symbolic = %U.as_type.loc13_53.1 (constants.%U.as_type)]
// CHECK:STDOUT:       %.loc13_64.5: type = converted %.loc13_64.2, constants.%tuple.type.194 [symbolic = %tuple.type (constants.%tuple.type.194)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: @Before.%tuple.type (%tuple.type.194) = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Dup(%T.loc4_9.2: %Copy.type) {
// CHECK:STDOUT:   %T.patt.loc4_9.2: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc4_9.2 (constants.%T.patt.b0b)]
// CHECK:STDOUT:   %T.loc4_9.1: %Copy.type = symbolic_binding T, 0 [symbolic = %T.loc4_9.1 (constants.%T.dd2)]
// CHECK:STDOUT:   %T.as_type.loc4_25.1: type = facet_access_type %T.loc4_9.1 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.39d)]
// CHECK:STDOUT:   %pattern_type.loc4_23: type = pattern_type %T.as_type.loc4_25.1 [symbolic = %pattern_type.loc4_23 (constants.%pattern_type.4af751.2)]
// CHECK:STDOUT:   %x.param_patt.loc4_23.2: @Dup.%pattern_type.loc4_23 (%pattern_type.4af751.2) = value_param_pattern [symbolic = %x.param_patt.loc4_23.2 (constants.%x.param_patt)]
// CHECK:STDOUT:   %x.patt.loc4_23.2: @Dup.%pattern_type.loc4_23 (%pattern_type.4af751.2) = wrapper_binding_pattern x, %x.param_patt.loc4_23.2 [symbolic = %x.patt.loc4_23.2 (constants.%x.patt.422)]
// CHECK:STDOUT:   %tuple.loc4: %tuple.type.319 = tuple_value (%T.loc4_9.1, %T.loc4_9.1) [symbolic = %tuple.loc4 (constants.%tuple.b47)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.as_type.loc4_25.1, %T.as_type.loc4_25.1) [symbolic = %tuple.type (constants.%tuple.type.c96)]
// CHECK:STDOUT:   %.loc4_36.2: Core.Form = init_form %tuple.type [symbolic = %.loc4_36.2 (constants.%.363)]
// CHECK:STDOUT:   %pattern_type.loc4_36: type = pattern_type %tuple.type [symbolic = %pattern_type.loc4_36 (constants.%pattern_type.b60)]
// CHECK:STDOUT:   %return.param_patt.loc4_36.2: @Dup.%pattern_type.loc4_36 (%pattern_type.b60) = out_param_pattern [symbolic = %return.param_patt.loc4_36.2 (constants.%return.param_patt.ad1)]
// CHECK:STDOUT:   %return.patt.loc4_28.2: @Dup.%pattern_type.loc4_36 (%pattern_type.b60) = return_slot_pattern %return.param_patt.loc4_36.2, %tuple.type [symbolic = %return.patt.loc4_28.2 (constants.%return.patt.daa)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc4_23: <witness> = require_complete_type %T.as_type.loc4_25.1 [symbolic = %require_complete.loc4_23 (constants.%require_complete.c97)]
// CHECK:STDOUT:   %require_complete.loc4_28: <witness> = require_complete_type %tuple.type [symbolic = %require_complete.loc4_28 (constants.%require_complete.125)]
// CHECK:STDOUT:   %p.patt.loc5_8.2: @Dup.%pattern_type.loc4_36 (%pattern_type.b60) = value_binding_pattern p [symbolic = %p.patt.loc5_8.2 (constants.%p.patt)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.334)]
// CHECK:STDOUT:   %Copy.facet.loc6_11: %Copy.type = facet_value %tuple.type, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet.loc6_11 (constants.%Copy.facet)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.loc6_11) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.269)]
// CHECK:STDOUT:   %.loc6_11: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet.loc6_11 [symbolic = %.loc6_11 (constants.%.731)]
// CHECK:STDOUT:   %impl.elem0.loc6_11.2: @Dup.%.loc6_11 (%.731) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc6_11.2 (constants.%impl.elem0.636)]
// CHECK:STDOUT:   %specific_impl_fn.loc6_11.2: <specific function> = specific_impl_function %impl.elem0.loc6_11.2, @Copy.WithSelf.Op(%Copy.facet.loc6_11) [symbolic = %specific_impl_fn.loc6_11.2 (constants.%specific_impl_fn.fa2)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @Dup.%T.as_type.loc4_25.1 (%T.as_type.39d)) -> out %return.param: @Dup.%tuple.type (%tuple.type.c96) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref.loc5_20: @Dup.%T.as_type.loc4_25.1 (%T.as_type.39d) = name_ref x, %x
// CHECK:STDOUT:     %x.ref.loc5_23: @Dup.%T.as_type.loc4_25.1 (%T.as_type.39d) = name_ref x, %x
// CHECK:STDOUT:     %.loc5_24.1: @Dup.%tuple.type (%tuple.type.c96) = tuple_literal (%x.ref.loc5_20, %x.ref.loc5_23)
// CHECK:STDOUT:     %tuple.loc5: @Dup.%tuple.type (%tuple.type.c96) = tuple_value (%x.ref.loc5_20, %x.ref.loc5_23)
// CHECK:STDOUT:     %.loc5_24.2: @Dup.%tuple.type (%tuple.type.c96) = converted %.loc5_24.1, %tuple.loc5
// CHECK:STDOUT:     %.loc5_15.1: type = splice_block %.loc5_15.5 [symbolic = %tuple.type (constants.%tuple.type.c96)] {
// CHECK:STDOUT:       %T.ref.loc5_11: %Copy.type = name_ref T, %T.loc4_9.2 [symbolic = %T.loc4_9.1 (constants.%T.dd2)]
// CHECK:STDOUT:       %T.ref.loc5_14: %Copy.type = name_ref T, %T.loc4_9.2 [symbolic = %T.loc4_9.1 (constants.%T.dd2)]
// CHECK:STDOUT:       %.loc5_15.2: %tuple.type.319 = tuple_literal (%T.ref.loc5_11, %T.ref.loc5_14) [symbolic = %tuple.loc4 (constants.%tuple.b47)]
// CHECK:STDOUT:       %T.as_type.loc5_15.1: type = facet_access_type constants.%T.dd2 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.39d)]
// CHECK:STDOUT:       %.loc5_15.3: type = converted constants.%T.dd2, %T.as_type.loc5_15.1 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.39d)]
// CHECK:STDOUT:       %T.as_type.loc5_15.2: type = facet_access_type constants.%T.dd2 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.39d)]
// CHECK:STDOUT:       %.loc5_15.4: type = converted constants.%T.dd2, %T.as_type.loc5_15.2 [symbolic = %T.as_type.loc4_25.1 (constants.%T.as_type.39d)]
// CHECK:STDOUT:       %.loc5_15.5: type = converted %.loc5_15.2, constants.%tuple.type.c96 [symbolic = %tuple.type (constants.%tuple.type.c96)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: @Dup.%tuple.type (%tuple.type.c96) = wrapper_binding p, %.loc5_24.2
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %p.patt.loc5_8.1: @Dup.%pattern_type.loc4_36 (%pattern_type.b60) = value_binding_pattern p [symbolic = %p.patt.loc5_8.2 (constants.%p.patt)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p.ref: @Dup.%tuple.type (%tuple.type.c96) = name_ref p, %p
// CHECK:STDOUT:     %Core.ref.loc6: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Copy.ref.loc6: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:     %Op.ref: %Copy.assoc_type = name_ref Op, imports.%Core.import_ref.d40 [concrete = constants.%assoc0.89f]
// CHECK:STDOUT:     %impl.elem0.loc6_11.1: @Dup.%.loc6_11 (%.731) = impl_witness_access constants.%Copy.lookup_impl_witness.334, element0 [symbolic = %impl.elem0.loc6_11.2 (constants.%impl.elem0.636)]
// CHECK:STDOUT:     %bound_method.loc6_11: <bound method> = bound_method %p.ref, %impl.elem0.loc6_11.1
// CHECK:STDOUT:     %Copy.facet.loc6_27.1: %Copy.type = facet_value constants.%tuple.type.c96, (constants.%Copy.lookup_impl_witness.334) [symbolic = %Copy.facet.loc6_11 (constants.%Copy.facet)]
// CHECK:STDOUT:     %.loc6_27.1: %Copy.type = converted constants.%tuple.type.c96, %Copy.facet.loc6_27.1 [symbolic = %Copy.facet.loc6_11 (constants.%Copy.facet)]
// CHECK:STDOUT:     %Copy.facet.loc6_27.2: %Copy.type = facet_value constants.%tuple.type.c96, (constants.%Copy.lookup_impl_witness.334) [symbolic = %Copy.facet.loc6_11 (constants.%Copy.facet)]
// CHECK:STDOUT:     %.loc6_27.2: %Copy.type = converted constants.%tuple.type.c96, %Copy.facet.loc6_27.2 [symbolic = %Copy.facet.loc6_11 (constants.%Copy.facet)]
// CHECK:STDOUT:     %specific_impl_fn.loc6_11.1: <specific function> = specific_impl_function %impl.elem0.loc6_11.1, @Copy.WithSelf.Op(constants.%Copy.facet) [symbolic = %specific_impl_fn.loc6_11.2 (constants.%specific_impl_fn.fa2)]
// CHECK:STDOUT:     %bound_method.loc6_27: <bound method> = bound_method %p.ref, %specific_impl_fn.loc6_11.1
// CHECK:STDOUT:     %.loc4_36.1: ref @Dup.%tuple.type (%tuple.type.c96) = splice_block %return.param {}
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @Dup.%tuple.type (%tuple.type.c96) to %.loc4_36.1 = call %bound_method.loc6_27(%p.ref)
// CHECK:STDOUT:     return %Copy.WithSelf.Op.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Same(%T.loc9_10.2: %Eq.type) {
// CHECK:STDOUT:   %T.patt.loc9_10.2: %pattern_type.597 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc9_10.2 (constants.%T.patt.adc)]
// CHECK:STDOUT:   %T.loc9_10.1: %Eq.type = symbolic_binding T, 0 [symbolic = %T.loc9_10.1 (constants.%T.0c8)]
// CHECK:STDOUT:   %tuple: %tuple.type.524 = tuple_value (%T.loc9_10.1, %T.loc9_10.1) [symbolic = %tuple (constants.%tuple.243)]
// CHECK:STDOUT:   %T.as_type.loc9_29.1: type = facet_access_type %T.loc9_10.1 [symbolic = %T.as_type.loc9_29.1 (constants.%T.as_type.fde)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.as_type.loc9_29.1, %T.as_type.loc9_29.1) [symbolic = %tuple.type (constants.%tuple.type.5e5)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %tuple.type [symbolic = %pattern_type (constants.%pattern_type.379)]
// CHECK:STDOUT:   %a.param_patt.loc9_22.2: @Same.%pattern_type (%pattern_type.379) = value_param_pattern [symbolic = %a.param_patt.loc9_22.2 (constants.%a.param_patt.6dd)]
// CHECK:STDOUT:   %a.patt.loc9_22.2: @Same.%pattern_type (%pattern_type.379) = wrapper_binding_pattern a, %a.param_patt.loc9_22.2 [symbolic = %a.patt.loc9_22.2 (constants.%a.patt.e7b)]
// CHECK:STDOUT:   %b.param_patt.loc9_33.2: @Same.%pattern_type (%pattern_type.379) = value_param_pattern [symbolic = %b.param_patt.loc9_33.2 (constants.%b.param_patt.8e8)]
// CHECK:STDOUT:   %b.patt.loc9_33.2: @Same.%pattern_type (%pattern_type.379) = wrapper_binding_pattern b, %b.param_patt.loc9_33.2 [symbolic = %b.patt.loc9_33.2 (constants.%b.patt.fb2)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc9: <witness> = require_complete_type %tuple.type [symbolic = %require_complete.loc9 (constants.%require_complete.0f2)]
// CHECK:STDOUT:   %EqWith.type.loc10_12.2: type = facet_type <@EqWith, @EqWith(%tuple.type)> [symbolic = %EqWith.type.loc10_12.2 (constants.%EqWith.type.edc)]
// CHECK:STDOUT:   %require_complete.loc10: <witness> = require_complete_type %EqWith.type.loc10_12.2 [symbolic = %require_complete.loc10 (constants.%require_complete.c8e)]
// CHECK:STDOUT:   %EqWith.assoc_type: type = assoc_entity_type @EqWith, @EqWith(%tuple.type) [symbolic = %EqWith.assoc_type (constants.%EqWith.assoc_type.2fb)]
// CHECK:STDOUT:   %assoc0: @Same.%EqWith.assoc_type (%EqWith.assoc_type.2fb) = assoc_entity element0, imports.%Core.import_ref.73d [symbolic = %assoc0 (constants.%assoc0.302)]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type, @EqWith, @EqWith(%tuple.type) [symbolic = %EqWith.lookup_impl_witness (constants.%EqWith.lookup_impl_witness.7c8)]
// CHECK:STDOUT:   %EqWith.facet: @Same.%EqWith.type.loc10_12.2 (%EqWith.type.edc) = facet_value %tuple.type, (%EqWith.lookup_impl_witness) [symbolic = %EqWith.facet (constants.%EqWith.facet.566)]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%tuple.type, %EqWith.facet) [symbolic = %EqWith.WithSelf.Equal.type (constants.%EqWith.WithSelf.Equal.type.983)]
// CHECK:STDOUT:   %.loc10_12.2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type, %EqWith.facet [symbolic = %.loc10_12.2 (constants.%.5c8)]
// CHECK:STDOUT:   %impl.elem0.loc10_12.2: @Same.%.loc10_12.2 (%.5c8) = impl_witness_access %EqWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc10_12.2 (constants.%impl.elem0.325)]
// CHECK:STDOUT:   %specific_impl_fn.loc10_12.2: <specific function> = specific_impl_function %impl.elem0.loc10_12.2, @EqWith.WithSelf.Equal(%tuple.type, %EqWith.facet) [symbolic = %specific_impl_fn.loc10_12.2 (constants.%specific_impl_fn.7c8)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @Same.%tuple.type (%tuple.type.5e5), %b.param: @Same.%tuple.type (%tuple.type.5e5)) -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @Same.%tuple.type (%tuple.type.5e5) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @Same.%tuple.type (%tuple.type.5e5) = name_ref b, %b
// CHECK:STDOUT:     %EqWith.type.loc10_12.1: type = facet_type <@EqWith, @EqWith(constants.%tuple.type.5e5)> [symbolic = %EqWith.type.loc10_12.2 (constants.%EqWith.type.edc)]
// CHECK:STDOUT:     %.loc10_12.1: @Same.%EqWith.assoc_type (%EqWith.assoc_type.2fb) = specific_constant imports.%Core.import_ref.fc7, @EqWith.WithSelf(constants.%tuple.type.5e5, constants.%Self.98a) [symbolic = %assoc0 (constants.%assoc0.302)]
// CHECK:STDOUT:     %Equal.ref: @Same.%EqWith.assoc_type (%EqWith.assoc_type.2fb) = name_ref Equal, %.loc10_12.1 [symbolic = %assoc0 (constants.%assoc0.302)]
// CHECK:STDOUT:     %impl.elem0.loc10_12.1: @Same.%.loc10_12.2 (%.5c8) = impl_witness_access constants.%EqWith.lookup_impl_witness.7c8, element0 [symbolic = %impl.elem0.loc10_12.2 (constants.%impl.elem0.325)]
// CHECK:STDOUT:     %bound_method.loc10_12.1: <bound method> = bound_method %a.ref, %impl.elem0.loc10_12.1
// CHECK:STDOUT:     %specific_impl_fn.loc10_12.1: <specific function> = specific_impl_function %impl.elem0.loc10_12.1, @EqWith.WithSelf.Equal(constants.%tuple.type.5e5, constants.%EqWith.facet.566) [symbolic = %specific_impl_fn.loc10_12.2 (constants.%specific_impl_fn.7c8)]
// CHECK:STDOUT:     %bound_method.loc10_12.2: <bound method> = bound_method %a.ref, %specific_impl_fn.loc10_12.1
// CHECK:STDOUT:     %EqWith.WithSelf.Equal.call: init bool = call %bound_method.loc10_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:     return %EqWith.WithSelf.Equal.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Before(%T.loc13_12.2: %Ordered.type, %U.loc13_29.2: %Ordered.type) {
// CHECK:STDOUT:   %T.patt.loc13_12.2: %pattern_type.1b9 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc13_12.2 (constants.%T.patt.554)]
// CHECK:STDOUT:   %T.loc13_12.1: %Ordered.type = symbolic_binding T, 0 [symbolic = %T.loc13_12.1 (constants.%T.590)]
// CHECK:STDOUT:   %U.patt.loc13_29.2: %pattern_type.1b9 = symbolic_binding_pattern U, 1 [symbolic = %U.patt.loc13_29.2 (constants.%U.patt)]
// CHECK:STDOUT:   %U.loc13_29.1: %Ordered.type = symbolic_binding U, 1 [symbolic = %U.loc13_29.1 (constants.%U)]
// CHECK:STDOUT:   %tuple: %tuple.type.aa1 = tuple_value (%T.loc13_12.1, %U.loc13_29.1) [symbolic = %tuple (constants.%tuple.fd2)]
// CHECK:STDOUT:   %T.as_type.loc13_53.1: type = facet_access_type %T.loc13_12.1 [symbolic = %T.as_type.loc13_53.1 (constants.%T.as_type.36a)]
// CHECK:STDOUT:   %U.as_type.loc13_53.1: type = facet_access_type %U.loc13_29.1 [symbolic = %U.as_type.loc13_53.1 (constants.%U.as_type)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.as_type.loc13_53.1, %U.as_type.loc13_53.1) [symbolic = %tuple.type (constants.%tuple.type.194)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %tuple.type [symbolic = %pattern_type (constants.%pattern_type.181)]
// CHECK:STDOUT:   %a.param_patt.loc13_46.2: @Before.%pattern_type (%pattern_type.181) = value_param_pattern [symbolic = %a.param_patt.loc13_46.2 (constants.%a.param_patt.9f1)]
// CHECK:STDOUT:   %a.patt.loc13_46.2: @Before.%pattern_type (%pattern_type.181) = wrapper_binding_pattern a, %a.param_patt.loc13_46.2 [symbolic = %a.patt.loc13_46.2 (constants.%a.patt.c21)]
// CHECK:STDOUT:   %b.param_patt.loc13_57.2: @Before.%pattern_type (%pattern_type.181) = value_param_pattern [symbolic = %b.param_patt.loc13_57.2 (constants.%b.param_patt.0a1)]
// CHECK:STDOUT:   %b.patt.loc13_57.2: @Before.%pattern_type (%pattern_type.181) = wrapper_binding_pattern b, %b.param_patt.loc13_57.2 [symbolic = %b.patt.loc13_57.2 (constants.%b.patt.83a)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc13: <witness> = require_complete_type %tuple.type [symbolic = %require_complete.loc13 (constants.%require_complete.a29)]
// CHECK:STDOUT:   %OrderedWith.type.loc14_12.2: type = facet_type <@OrderedWith, @OrderedWith(%tuple.type)> [symbolic = %OrderedWith.type.loc14_12.2 (constants.%OrderedWith.type.91a)]
// CHECK:STDOUT:   %require_complete.loc14: <witness> = require_complete_type %OrderedWith.type.loc14_12.2 [symbolic = %require_complete.loc14 (constants.%require_complete.eca)]
// CHECK:STDOUT:   %OrderedWith.assoc_type: type = assoc_entity_type @OrderedWith, @OrderedWith(%tuple.type) [symbolic = %OrderedWith.assoc_type (constants.%OrderedWith.assoc_type.44e)]
// CHECK:STDOUT:   %assoc0: @Before.%OrderedWith.assoc_type (%OrderedWith.assoc_type.44e) = assoc_entity element0, imports.%Core.import_ref.608 [symbolic = %assoc0 (constants.%assoc0.334)]
// CHECK:STDOUT:   %OrderedWith.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type, @OrderedWith, @OrderedWith(%tuple.type) [symbolic = %OrderedWith.lookup_impl_witness (constants.%OrderedWith.lookup_impl_witness.a88)]
// CHECK:STDOUT:   %OrderedWith.facet: @Before.%OrderedWith.type.loc14_12.2 (%OrderedWith.type.91a) = facet_value %tuple.type, (%OrderedWith.lookup_impl_witness) [symbolic = %OrderedWith.facet (constants.%OrderedWith.facet.8cd)]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%tuple.type, %OrderedWith.facet) [symbolic = %OrderedWith.WithSelf.Less.type (constants.%OrderedWith.WithSelf.Less.type.84f)]
// CHECK:STDOUT:   %.loc14_12.2: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type, %OrderedWith.facet [symbolic = %.loc14_12.2 (constants.%.a9e)]
// CHECK:STDOUT:   %impl.elem0.loc14_12.2: @Before.%.loc14_12.2 (%.a9e) = impl_witness_access %OrderedWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc14_12.2 (constants.%impl.elem0.950)]
// CHECK:STDOUT:   %specific_impl_fn.loc14_12.2: <specific function> = specific_impl_function %impl.elem0.loc14_12.2, @OrderedWith.WithSelf.Less(%tuple.type, %OrderedWith.facet) [symbolic = %specific_impl_fn.loc14_12.2 (constants.%specific_impl_fn.a29)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @Before.%tuple.type (%tuple.type.194), %b.param: @Before.%tuple.type (%tuple.type.194)) -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @Before.%tuple.type (%tuple.type.194) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @Before.%tuple.type (%tuple.type.194) = name_ref b, %b
// CHECK:STDOUT:     %OrderedWith.type.loc14_12.1: type = facet_type <@OrderedWith, @OrderedWith(constants.%tuple.type.194)> [symbolic = %OrderedWith.type.loc14_12.2 (constants.%OrderedWith.type.91a)]
// CHECK:STDOUT:     %.loc14_12.1: @Before.%OrderedWith.assoc_type (%OrderedWith.assoc_type.44e) = specific_constant imports.%Core.import_ref.a90, @OrderedWith.WithSelf(constants.%tuple.type.194, constants.%Self.ef2) [symbolic = %assoc0 (constants.%assoc0.334)]
// CHECK:STDOUT:     %Less.ref: @Before.%OrderedWith.assoc_type (%OrderedWith.assoc_type.44e) = name_ref Less, %.loc14_12.1 [symbolic = %assoc0 (constants.%assoc0.334)]
// CHECK:STDOUT:     %impl.elem0.loc14_12.1: @Before.%.loc14_12.2 (%.a9e) = impl_witness_access constants.%OrderedWith.lookup_impl_witness.a88, element0 [symbolic = %impl.elem0.loc14_12.2 (constants.%impl.elem0.950)]
// CHECK:STDOUT:     %bound_method.loc14_12.1: <bound method> = bound_method %a.ref, %impl.elem0.loc14_12.1
// CHECK:STDOUT:     %specific_impl_fn.loc14_12.1: <specific function> = specific_impl_function %impl.elem0.loc14_12.1, @OrderedWith.WithSelf.Less(constants.%tuple.type.194, constants.%OrderedWith.facet.8cd) [symbolic = %specific_impl_fn.loc14_12.2 (constants.%specific_impl_fn.a29)]
// CHECK:STDOUT:     %bound_method.loc14_12.2: <bound method> = bound_method %a.ref, %specific_impl_fn.loc14_12.1
// CHECK:STDOUT:     %OrderedWith.WithSelf.Less.call: init bool = call %bound_method.loc14_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:     return %OrderedWith.WithSelf.Less.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Dup(constants.%T.dd2) {
// CHECK:STDOUT:   %T.patt.loc4_9.2 => constants.%T.patt.b0b
// CHECK:STDOUT:   %T.loc4_9.1 => constants.%T.dd2
// CHECK:STDOUT:   %T.as_type.loc4_25.1 => constants.%T.as_type.39d
// CHECK:STDOUT:   %pattern_type.loc4_23 => constants.%pattern_type.4af751.2
// CHECK:STDOUT:   %x.param_patt.loc4_23.2 => constants.%x.param_patt
// CHECK:STDOUT:   %x.patt.loc4_23.2 => constants.%x.patt.422
// CHECK:STDOUT:   %tuple.loc4 => constants.%tuple.b47
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.c96
// CHECK:STDOUT:   %.loc4_36.2 => constants.%.363
// CHECK:STDOUT:   %pattern_type.loc4_36 => constants.%pattern_type.b60
// CHECK:STDOUT:   %return.param_patt.loc4_36.2 => constants.%return.param_patt.ad1
// CHECK:STDOUT:   %return.patt.loc4_28.2 => constants.%return.patt.daa
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Same(constants.%T.0c8) {
// CHECK:STDOUT:   %T.patt.loc9_10.2 => constants.%T.patt.adc
// CHECK:STDOUT:   %T.loc9_10.1 => constants.%T.0c8
// CHECK:STDOUT:   %tuple => constants.%tuple.243
// CHECK:STDOUT:   %T.as_type.loc9_29.1 => constants.%T.as_type.fde
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.5e5
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.379
// CHECK:STDOUT:   %a.param_patt.loc9_22.2 => constants.%a.param_patt.6dd
// CHECK:STDOUT:   %a.patt.loc9_22.2 => constants.%a.patt.e7b
// CHECK:STDOUT:   %b.param_patt.loc9_33.2 => constants.%b.param_patt.8e8
// CHECK:STDOUT:   %b.patt.loc9_33.2 => constants.%b.patt.fb2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Before(constants.%T.590, constants.%U) {
// CHECK:STDOUT:   %T.patt.loc13_12.2 => constants.%T.patt.554
// CHECK:STDOUT:   %T.loc13_12.1 => constants.%T.590
// CHECK:STDOUT:   %U.patt.loc13_29.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc13_29.1 => constants.%U
// CHECK:STDOUT:   %tuple => constants.%tuple.fd2
// CHECK:STDOUT:   %T.as_type.loc13_53.1 => constants.%T.as_type.36a
// CHECK:STDOUT:   %U.as_type.loc13_53.1 => constants.%U.as_type
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.194
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.181
// CHECK:STDOUT:   %a.param_patt.loc13_46.2 => constants.%a.param_patt.9f1
// CHECK:STDOUT:   %a.patt.loc13_46.2 => constants.%a.patt.c21
// CHECK:STDOUT:   %b.param_patt.loc13_57.2 => constants.%b.param_patt.0a1
// CHECK:STDOUT:   %b.patt.loc13_57.2 => constants.%b.patt.83a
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
// CHECK:STDOUT:   %EqWith.type.c96: type = facet_type <@EqWith, @EqWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.98a: %EqWith.type.c96 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.92e: type = assoc_entity_type @EqWith, @EqWith(%Other) [symbolic]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.740: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Other, %Self.98a) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.c66: %EqWith.WithSelf.Equal.type.740 = struct_value () [symbolic]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %BitAndWith.type.a06: type = generic_interface_type @BitAndWith [concrete]
// CHECK:STDOUT:   %BitAndWith.generic: %BitAndWith.type.a06 = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndWith.type.968: type = facet_type <@BitAndWith, @BitAndWith(type)> [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness: <witness> = impl_witness imports.%BitAndWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %BitAndWith.facet: %BitAndWith.type.968 = facet_value type, (%BitAndWith.impl_witness) [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.d49: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(type, %BitAndWith.facet) [concrete]
// CHECK:STDOUT:   %.c76: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.d49, %BitAndWith.facet [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.type: type = fn_type @type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op: %type.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound: <bound method> = bound_method %Eq.type, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type: type = facet_type <@Copy & @Eq> [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.dec: type = pack_type %facet_type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.102: type = pattern_type %pack_type.dec [symbolic]
// CHECK:STDOUT:   %T.patt.7df: %pattern_type.102 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.b3e: %pack_type.dec = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.284: %pattern_type.102 = pack_expansion_pattern %T.patt.7df, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.02e: %facet_type = pack_element %T.b3e, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.dcf: type = tuple_type (%pack_type.dec) [symbolic]
// CHECK:STDOUT:   %tuple.2b3: %tuple.type.dcf = tuple_value (%T.b3e) [symbolic]
// CHECK:STDOUT:   %pack_type.688: type = pack_type %T.b3e, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.ec5: type = tuple_type (%pack_type.688) [symbolic]
// CHECK:STDOUT:   %pattern_type.93a: type = pattern_type %tuple.type.ec5 [symbolic]
// CHECK:STDOUT:   %a.param_patt.7fc: %pattern_type.93a = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.72c: %pattern_type.93a = wrapper_binding_pattern a, %a.param_patt.7fc [symbolic]
// CHECK:STDOUT:   %b.param_patt.8ae: %pattern_type.93a = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.7bd: %pattern_type.93a = wrapper_binding_pattern b, %b.param_patt.8ae [symbolic]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Same.type: type = fn_type @Same [concrete]
// CHECK:STDOUT:   %Same: %Same.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.1e3: <witness> = require_complete_type %tuple.type.ec5 [symbolic]
// CHECK:STDOUT:   %EqWith.type.a63: type = facet_type <@EqWith, @EqWith(%tuple.type.ec5)> [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.ad7: type = assoc_entity_type @EqWith, @EqWith(%tuple.type.ec5) [symbolic]
// CHECK:STDOUT:   %assoc0.3f9: %EqWith.assoc_type.ad7 = assoc_entity element0, imports.%Core.import_ref.73d [symbolic]
// CHECK:STDOUT:   %require_complete.831: <witness> = require_complete_type %EqWith.type.a63 [symbolic]
// CHECK:STDOUT:   %assoc0.1aa893.3: %EqWith.assoc_type.92e = assoc_entity element0, imports.%Core.import_ref.743162.3 [symbolic]
// CHECK:STDOUT:   %pack_type.c26: type = pack_type %Eq.type, %arity [symbolic]
// CHECK:STDOUT:   %T.ab6: %pack_type.c26 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.type.b17: type = fn_type @tuple.type.as.EqWith.impl.Equal, @tuple.type.as.EqWith.impl(%arity, %T.ab6) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.5a4: %tuple.type.as.EqWith.impl.Equal.type.b17 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness.a84: <witness> = lookup_impl_witness %tuple.type.ec5, @EqWith, @EqWith(%tuple.type.ec5) [symbolic]
// CHECK:STDOUT:   %EqWith.facet.227: %EqWith.type.a63 = facet_value %tuple.type.ec5, (%EqWith.lookup_impl_witness.a84) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.4cf: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%tuple.type.ec5, %EqWith.facet.227) [symbolic]
// CHECK:STDOUT:   %.ad6: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.4cf, %EqWith.facet.227 [symbolic]
// CHECK:STDOUT:   %impl.elem0.629: %.ad6 = impl_witness_access %EqWith.lookup_impl_witness.a84, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.d89: <specific function> = specific_impl_function %impl.elem0.629, @EqWith.WithSelf.Equal(%tuple.type.ec5, %EqWith.facet.227) [symbolic]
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
// CHECK:STDOUT:   %pack_type.449: type = pack_type %facet_type, %int_2 [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.1cb: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.6da(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.4d5: %Int.as.EqWith.impl.Equal.type.1cb = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.5b6: <witness> = impl_witness imports.%EqWith.impl_witness_table.a10, @Int.as.EqWith.impl.6da(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.6f8: %facet_type = facet_value %i32, (%EqWith.impl_witness.5b6, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.fd7: <witness> = impl_witness imports.%EqWith.impl_witness_table.569 [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.9c1: <witness> = impl_witness imports.%Copy.impl_witness_table.296 [concrete]
// CHECK:STDOUT:   %facet_value.b78: %facet_type = facet_value bool, (%EqWith.impl_witness.fd7, %Copy.impl_witness.9c1) [concrete]
// CHECK:STDOUT:   %.d69: %pack_type.449 = pack_value (%facet_value.6f8, %facet_value.b78) [concrete]
// CHECK:STDOUT:   %pattern_type.12c: type = pattern_type %pack_type.449 [concrete]
// CHECK:STDOUT:   %T.patt.ae3: %pattern_type.12c = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.476: %pattern_type.12c = pack_expansion_pattern %T.patt.ae3, %arity.patt [symbolic]
// CHECK:STDOUT:   %.cca: %facet_type = pack_element %.d69, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.554: type = tuple_type (%facet_type, %facet_type) [concrete]
// CHECK:STDOUT:   %tuple.ebc: %tuple.type.554 = tuple_value (%facet_value.6f8, %facet_value.b78) [concrete]
// CHECK:STDOUT:   %pack_type.2c1: type = pack_type %.d69, %int_2 [concrete]
// CHECK:STDOUT:   %complete_type.7cb: <witness> = complete_type_witness %tuple.type.2e0 [concrete]
// CHECK:STDOUT:   %EqWith.type.9ff: type = facet_type <@EqWith, @EqWith(%tuple.type.2e0)> [concrete]
// CHECK:STDOUT:   %EqWith.assoc_type.042: type = assoc_entity_type @EqWith, @EqWith(%tuple.type.2e0) [concrete]
// CHECK:STDOUT:   %assoc0.0b5: %EqWith.assoc_type.042 = assoc_entity element0, imports.%Core.import_ref.73d [concrete]
// CHECK:STDOUT:   %complete_type.cdc: <witness> = complete_type_witness %EqWith.type.9ff [concrete]
// CHECK:STDOUT:   %pack_type.10a: type = pack_type %Eq.type, %int_2 [concrete]
// CHECK:STDOUT:   %Eq.facet.c3a: %Eq.type = facet_value %i32, (%EqWith.impl_witness.5b6) [concrete]
// CHECK:STDOUT:   %Eq.facet.168: %Eq.type = facet_value bool, (%EqWith.impl_witness.fd7) [concrete]
// CHECK:STDOUT:   %.520: %pack_type.10a = pack_value (%Eq.facet.c3a, %Eq.facet.168) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.622: <witness> = impl_witness imports.%EqWith.impl_witness_table.575, @tuple.type.as.EqWith.impl(%int_2, %.520) [concrete]
// CHECK:STDOUT:   %EqWith.facet.350: %EqWith.type.9ff = facet_value %tuple.type.2e0, (%EqWith.impl_witness.622) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.f5f: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%tuple.type.2e0, %EqWith.facet.350) [concrete]
// CHECK:STDOUT:   %.72f: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.f5f, %EqWith.facet.350 [concrete]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.type.46a: type = fn_type @tuple.type.as.EqWith.impl.Equal, @tuple.type.as.EqWith.impl(%int_2, %.520) [concrete]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.ebb: %tuple.type.as.EqWith.impl.Equal.type.46a = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %tuple.type.as.EqWith.impl.Equal.ebb, @tuple.type.as.EqWith.impl.Equal(%int_2, %.520) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.fc7: @EqWith.WithSelf.%EqWith.assoc_type (%EqWith.assoc_type.92e) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%assoc0 (constants.%assoc0.1aa893.3)]
// CHECK:STDOUT:   %Core.import_ref.73d: @EqWith.WithSelf.%EqWith.WithSelf.Equal.type (%EqWith.WithSelf.Equal.type.740) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%EqWith.WithSelf.Equal (constants.%EqWith.WithSelf.Equal.c66)]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.BitAndWith: %BitAndWith.type.a06 = import_ref Core//prelude/operators/bitwise, BitAndWith, loaded [concrete = constants.%BitAndWith.generic]
// CHECK:STDOUT:   %Core.import_ref.992 = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9c3: %type.as.BitAndWith.impl.Op.type = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table = impl_witness_table (%Core.import_ref.992, %Core.import_ref.9c3), @type.as.BitAndWith.impl [concrete]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.743162.3 = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.4a2: @tuple.type.as.EqWith.impl.%tuple.type.as.EqWith.impl.Equal.type (%tuple.type.as.EqWith.impl.Equal.type.b17) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @tuple.type.as.EqWith.impl.%tuple.type.as.EqWith.impl.Equal (constants.%tuple.type.as.EqWith.impl.Equal.5a4)]
// CHECK:STDOUT:   %Core.import_ref.071 = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.575 = impl_witness_table (%Core.import_ref.4a2, %Core.import_ref.071), @tuple.type.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.import_ref.b6c: @Int.as.EqWith.impl.6da.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.1cb) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.6da.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.4d5)]
// CHECK:STDOUT:   %Core.import_ref.07d = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a10 = impl_witness_table (%Core.import_ref.b6c, %Core.import_ref.07d), @Int.as.EqWith.impl.6da [concrete]
// CHECK:STDOUT:   %Core.import_ref.56a = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.56a), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.a87: %bool.as.EqWith.impl.Equal.type = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.EqWith.impl.Equal]
// CHECK:STDOUT:   %Core.import_ref.e3a = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.569 = impl_witness_table (%Core.import_ref.a87, %Core.import_ref.e3a), @bool.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.bbf = import_ref Core//prelude/copy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.296 = impl_witness_table (%Core.import_ref.bbf), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Same.decl: %Same.type = fn_decl @Same [concrete = constants.%Same] {
// CHECK:STDOUT:     %arity.patt.loc4_9.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc4_9.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc4_19.1: @Same.%pattern_type.loc4_19 (%pattern_type.102) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc4_19.2 (constants.%T.patt.7df)]
// CHECK:STDOUT:     %.loc4_9.1: @Same.%pattern_type.loc4_19 (%pattern_type.102) = pack_expansion_pattern %T.patt.loc4_19.1, %arity.patt.loc4_9.1 [symbolic = %.loc4_9.2 (constants.%.284)]
// CHECK:STDOUT:     %a.param_patt.loc4_43.1: @Same.%pattern_type.loc4_43 (%pattern_type.93a) = value_param_pattern [symbolic = %a.param_patt.loc4_43.2 (constants.%a.param_patt.7fc)]
// CHECK:STDOUT:     %a.patt.loc4_43.1: @Same.%pattern_type.loc4_43 (%pattern_type.93a) = wrapper_binding_pattern a, %a.param_patt.loc4_43.1 [symbolic = %a.patt.loc4_43.2 (constants.%a.patt.72c)]
// CHECK:STDOUT:     %b.param_patt.loc4_60.1: @Same.%pattern_type.loc4_43 (%pattern_type.93a) = value_param_pattern [symbolic = %b.param_patt.loc4_60.2 (constants.%b.param_patt.8ae)]
// CHECK:STDOUT:     %b.patt.loc4_60.1: @Same.%pattern_type.loc4_43 (%pattern_type.93a) = wrapper_binding_pattern b, %b.param_patt.loc4_60.1 [symbolic = %b.patt.loc4_60.2 (constants.%b.patt.7bd)]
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
// CHECK:STDOUT:       %impl.elem1: %.c76 = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method.loc4: <bound method> = bound_method %Eq.ref, %impl.elem1 [concrete = constants.%type.as.BitAndWith.impl.Op.bound]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call: init type = call %bound_method.loc4(%Eq.ref, %Copy.ref) [concrete = constants.%facet_type]
// CHECK:STDOUT:       %.loc4_29.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call [concrete = constants.%facet_type]
// CHECK:STDOUT:       %.loc4_29.3: type = converted %type.as.BitAndWith.impl.Op.call, %.loc4_29.2 [concrete = constants.%facet_type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc4_19.2: @Same.%pack_type.loc4_19 (%pack_type.dec) = symbolic_binding T, 1 [symbolic = %T.loc4_19.1 (constants.%T.b3e)]
// CHECK:STDOUT:     %a.param: @Same.%tuple.type.loc4_56.2 (%tuple.type.ec5) = value_param call_param0
// CHECK:STDOUT:     %.loc4_56.1: type = splice_block %.loc4_56.3 [symbolic = %tuple.type.loc4_56.2 (constants.%tuple.type.ec5)] {
// CHECK:STDOUT:       %.loc4_56.2: @Same.%tuple.type.loc4_56.1 (%tuple.type.dcf) = tuple_literal (constants.%T.b3e) [symbolic = %tuple (constants.%tuple.2b3)]
// CHECK:STDOUT:       %.loc4_56.3: type = converted %.loc4_56.2, constants.%tuple.type.ec5 [symbolic = %tuple.type.loc4_56.2 (constants.%tuple.type.ec5)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: @Same.%tuple.type.loc4_56.2 (%tuple.type.ec5) = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: @Same.%tuple.type.loc4_56.2 (%tuple.type.ec5) = value_param call_param1
// CHECK:STDOUT:     %.loc4_73.1: type = splice_block %.loc4_73.3 [symbolic = %tuple.type.loc4_56.2 (constants.%tuple.type.ec5)] {
// CHECK:STDOUT:       %.loc4_73.2: @Same.%tuple.type.loc4_56.1 (%tuple.type.dcf) = tuple_literal (constants.%T.b3e) [symbolic = %tuple (constants.%tuple.2b3)]
// CHECK:STDOUT:       %.loc4_73.3: type = converted %.loc4_73.2, constants.%tuple.type.ec5 [symbolic = %tuple.type.loc4_56.2 (constants.%tuple.type.ec5)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: @Same.%tuple.type.loc4_56.2 (%tuple.type.ec5) = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Same(%arity.loc4_9.2: Core.IntLiteral, %T.loc4_19.2: @Same.%pack_type.loc4_19 (%pack_type.dec)) {
// CHECK:STDOUT:   %arity.patt.loc4_9.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc4_9.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc4_9.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc4_9.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc4_19: type = pack_type constants.%facet_type, %arity.loc4_9.1 [symbolic = %pack_type.loc4_19 (constants.%pack_type.dec)]
// CHECK:STDOUT:   %pattern_type.loc4_19: type = pattern_type %pack_type.loc4_19 [symbolic = %pattern_type.loc4_19 (constants.%pattern_type.102)]
// CHECK:STDOUT:   %T.patt.loc4_19.2: @Same.%pattern_type.loc4_19 (%pattern_type.102) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc4_19.2 (constants.%T.patt.7df)]
// CHECK:STDOUT:   %T.loc4_19.1: @Same.%pack_type.loc4_19 (%pack_type.dec) = symbolic_binding T, 1 [symbolic = %T.loc4_19.1 (constants.%T.b3e)]
// CHECK:STDOUT:   %.loc4_9.2: @Same.%pattern_type.loc4_19 (%pattern_type.102) = pack_expansion_pattern %T.patt.loc4_19.2, %arity.patt.loc4_9.2 [symbolic = %.loc4_9.2 (constants.%.284)]
// CHECK:STDOUT:   %.loc4_50.1: Core.IntLiteral = pack_index [symbolic = %.loc4_50.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc4_50.2: %facet_type = pack_element %T.loc4_19.1, %.loc4_50.1 [symbolic = %.loc4_50.2 (constants.%.02e)]
// CHECK:STDOUT:   %tuple.type.loc4_56.1: type = tuple_type (%pack_type.loc4_19) [symbolic = %tuple.type.loc4_56.1 (constants.%tuple.type.dcf)]
// CHECK:STDOUT:   %tuple: @Same.%tuple.type.loc4_56.1 (%tuple.type.dcf) = tuple_value (%T.loc4_19.1) [symbolic = %tuple (constants.%tuple.2b3)]
// CHECK:STDOUT:   %pack_type.loc4_56: type = pack_type %T.loc4_19.1, %arity.loc4_9.1 [symbolic = %pack_type.loc4_56 (constants.%pack_type.688)]
// CHECK:STDOUT:   %tuple.type.loc4_56.2: type = tuple_type (%pack_type.loc4_56) [symbolic = %tuple.type.loc4_56.2 (constants.%tuple.type.ec5)]
// CHECK:STDOUT:   %pattern_type.loc4_43: type = pattern_type %tuple.type.loc4_56.2 [symbolic = %pattern_type.loc4_43 (constants.%pattern_type.93a)]
// CHECK:STDOUT:   %a.param_patt.loc4_43.2: @Same.%pattern_type.loc4_43 (%pattern_type.93a) = value_param_pattern [symbolic = %a.param_patt.loc4_43.2 (constants.%a.param_patt.7fc)]
// CHECK:STDOUT:   %a.patt.loc4_43.2: @Same.%pattern_type.loc4_43 (%pattern_type.93a) = wrapper_binding_pattern a, %a.param_patt.loc4_43.2 [symbolic = %a.patt.loc4_43.2 (constants.%a.patt.72c)]
// CHECK:STDOUT:   %b.param_patt.loc4_60.2: @Same.%pattern_type.loc4_43 (%pattern_type.93a) = value_param_pattern [symbolic = %b.param_patt.loc4_60.2 (constants.%b.param_patt.8ae)]
// CHECK:STDOUT:   %b.patt.loc4_60.2: @Same.%pattern_type.loc4_43 (%pattern_type.93a) = wrapper_binding_pattern b, %b.param_patt.loc4_60.2 [symbolic = %b.patt.loc4_60.2 (constants.%b.patt.7bd)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc4: <witness> = require_complete_type %tuple.type.loc4_56.2 [symbolic = %require_complete.loc4 (constants.%require_complete.1e3)]
// CHECK:STDOUT:   %EqWith.type.loc6_12.2: type = facet_type <@EqWith, @EqWith(%tuple.type.loc4_56.2)> [symbolic = %EqWith.type.loc6_12.2 (constants.%EqWith.type.a63)]
// CHECK:STDOUT:   %require_complete.loc6: <witness> = require_complete_type %EqWith.type.loc6_12.2 [symbolic = %require_complete.loc6 (constants.%require_complete.831)]
// CHECK:STDOUT:   %EqWith.assoc_type: type = assoc_entity_type @EqWith, @EqWith(%tuple.type.loc4_56.2) [symbolic = %EqWith.assoc_type (constants.%EqWith.assoc_type.ad7)]
// CHECK:STDOUT:   %assoc0: @Same.%EqWith.assoc_type (%EqWith.assoc_type.ad7) = assoc_entity element0, imports.%Core.import_ref.73d [symbolic = %assoc0 (constants.%assoc0.3f9)]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type.loc4_56.2, @EqWith, @EqWith(%tuple.type.loc4_56.2) [symbolic = %EqWith.lookup_impl_witness (constants.%EqWith.lookup_impl_witness.a84)]
// CHECK:STDOUT:   %EqWith.facet: @Same.%EqWith.type.loc6_12.2 (%EqWith.type.a63) = facet_value %tuple.type.loc4_56.2, (%EqWith.lookup_impl_witness) [symbolic = %EqWith.facet (constants.%EqWith.facet.227)]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%tuple.type.loc4_56.2, %EqWith.facet) [symbolic = %EqWith.WithSelf.Equal.type (constants.%EqWith.WithSelf.Equal.type.4cf)]
// CHECK:STDOUT:   %.loc6_12.2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type, %EqWith.facet [symbolic = %.loc6_12.2 (constants.%.ad6)]
// CHECK:STDOUT:   %impl.elem0.loc6_12.2: @Same.%.loc6_12.2 (%.ad6) = impl_witness_access %EqWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc6_12.2 (constants.%impl.elem0.629)]
// CHECK:STDOUT:   %specific_impl_fn.loc6_12.2: <specific function> = specific_impl_function %impl.elem0.loc6_12.2, @EqWith.WithSelf.Equal(%tuple.type.loc4_56.2, %EqWith.facet) [symbolic = %specific_impl_fn.loc6_12.2 (constants.%specific_impl_fn.d89)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @Same.%tuple.type.loc4_56.2 (%tuple.type.ec5), %b.param: @Same.%tuple.type.loc4_56.2 (%tuple.type.ec5)) -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @Same.%tuple.type.loc4_56.2 (%tuple.type.ec5) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @Same.%tuple.type.loc4_56.2 (%tuple.type.ec5) = name_ref b, %b
// CHECK:STDOUT:     %EqWith.type.loc6_12.1: type = facet_type <@EqWith, @EqWith(constants.%tuple.type.ec5)> [symbolic = %EqWith.type.loc6_12.2 (constants.%EqWith.type.a63)]
// CHECK:STDOUT:     %.loc6_12.1: @Same.%EqWith.assoc_type (%EqWith.assoc_type.ad7) = specific_constant imports.%Core.import_ref.fc7, @EqWith.WithSelf(constants.%tuple.type.ec5, constants.%Self.98a) [symbolic = %assoc0 (constants.%assoc0.3f9)]
// CHECK:STDOUT:     %Equal.ref: @Same.%EqWith.assoc_type (%EqWith.assoc_type.ad7) = name_ref Equal, %.loc6_12.1 [symbolic = %assoc0 (constants.%assoc0.3f9)]
// CHECK:STDOUT:     %impl.elem0.loc6_12.1: @Same.%.loc6_12.2 (%.ad6) = impl_witness_access constants.%EqWith.lookup_impl_witness.a84, element0 [symbolic = %impl.elem0.loc6_12.2 (constants.%impl.elem0.629)]
// CHECK:STDOUT:     %bound_method.loc6_12.1: <bound method> = bound_method %a.ref, %impl.elem0.loc6_12.1
// CHECK:STDOUT:     %specific_impl_fn.loc6_12.1: <specific function> = specific_impl_function %impl.elem0.loc6_12.1, @EqWith.WithSelf.Equal(constants.%tuple.type.ec5, constants.%EqWith.facet.227) [symbolic = %specific_impl_fn.loc6_12.2 (constants.%specific_impl_fn.d89)]
// CHECK:STDOUT:     %bound_method.loc6_12.2: <bound method> = bound_method %a.ref, %specific_impl_fn.loc6_12.1
// CHECK:STDOUT:     %EqWith.WithSelf.Equal.call: init bool = call %bound_method.loc6_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:     return %EqWith.WithSelf.Equal.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Same(constants.%arity, constants.%T.b3e) {
// CHECK:STDOUT:   %arity.patt.loc4_9.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc4_9.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc4_19 => constants.%pack_type.dec
// CHECK:STDOUT:   %pattern_type.loc4_19 => constants.%pattern_type.102
// CHECK:STDOUT:   %T.patt.loc4_19.2 => constants.%T.patt.7df
// CHECK:STDOUT:   %T.loc4_19.1 => constants.%T.b3e
// CHECK:STDOUT:   %.loc4_9.2 => constants.%.284
// CHECK:STDOUT:   %.loc4_50.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc4_50.2 => constants.%.02e
// CHECK:STDOUT:   %tuple.type.loc4_56.1 => constants.%tuple.type.dcf
// CHECK:STDOUT:   %tuple => constants.%tuple.2b3
// CHECK:STDOUT:   %pack_type.loc4_56 => constants.%pack_type.688
// CHECK:STDOUT:   %tuple.type.loc4_56.2 => constants.%tuple.type.ec5
// CHECK:STDOUT:   %pattern_type.loc4_43 => constants.%pattern_type.93a
// CHECK:STDOUT:   %a.param_patt.loc4_43.2 => constants.%a.param_patt.7fc
// CHECK:STDOUT:   %a.patt.loc4_43.2 => constants.%a.patt.72c
// CHECK:STDOUT:   %b.param_patt.loc4_60.2 => constants.%b.param_patt.8ae
// CHECK:STDOUT:   %b.patt.loc4_60.2 => constants.%b.patt.7bd
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Same(constants.%int_2, constants.%.d69) {
// CHECK:STDOUT:   %arity.patt.loc4_9.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc4_9.1 => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc4_19 => constants.%pack_type.449
// CHECK:STDOUT:   %pattern_type.loc4_19 => constants.%pattern_type.12c
// CHECK:STDOUT:   %T.patt.loc4_19.2 => constants.%T.patt.ae3
// CHECK:STDOUT:   %T.loc4_19.1 => constants.%.d69
// CHECK:STDOUT:   %.loc4_9.2 => constants.%.476
// CHECK:STDOUT:   %.loc4_50.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc4_50.2 => constants.%.cca
// CHECK:STDOUT:   %tuple.type.loc4_56.1 => constants.%tuple.type.554
// CHECK:STDOUT:   %tuple => constants.%tuple.ebc
// CHECK:STDOUT:   %pack_type.loc4_56 => constants.%pack_type.2c1
// CHECK:STDOUT:   %tuple.type.loc4_56.2 => constants.%tuple.type.2e0
// CHECK:STDOUT:   %pattern_type.loc4_43 => constants.%pattern_type.e6a
// CHECK:STDOUT:   %a.param_patt.loc4_43.2 => constants.%a.param_patt.10f
// CHECK:STDOUT:   %a.patt.loc4_43.2 => constants.%a.patt.018
// CHECK:STDOUT:   %b.param_patt.loc4_60.2 => constants.%b.param_patt.e5c
// CHECK:STDOUT:   %b.patt.loc4_60.2 => constants.%b.patt.192
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc4 => constants.%complete_type.7cb
// CHECK:STDOUT:   %EqWith.type.loc6_12.2 => constants.%EqWith.type.9ff
// CHECK:STDOUT:   %require_complete.loc6 => constants.%complete_type.cdc
// CHECK:STDOUT:   %EqWith.assoc_type => constants.%EqWith.assoc_type.042
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.0b5
// CHECK:STDOUT:   %EqWith.lookup_impl_witness => constants.%EqWith.impl_witness.622
// CHECK:STDOUT:   %EqWith.facet => constants.%EqWith.facet.350
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type => constants.%EqWith.WithSelf.Equal.type.f5f
// CHECK:STDOUT:   %.loc6_12.2 => constants.%.72f
// CHECK:STDOUT:   %impl.elem0.loc6_12.2 => constants.%tuple.type.as.EqWith.impl.Equal.ebb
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
// CHECK:STDOUT:   %pack_type.508: type = pack_type %Copy.type, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.2d2: type = pattern_type %pack_type.508 [symbolic]
// CHECK:STDOUT:   %U.patt.a54: %pattern_type.2d2 = symbolic_binding_pattern U, 1 [symbolic]
// CHECK:STDOUT:   %U.209: %pack_type.508 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %.8c2e83.1: %pattern_type.2d2 = pack_expansion_pattern %U.patt.a54, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.ab2a46.1: %Copy.type = pack_element %U.209, %.4ee [symbolic]
// CHECK:STDOUT:   %pack_type.857476.1: type = pack_type %U.209, %arity [symbolic]
// CHECK:STDOUT:   %TakeTuple.type: type = fn_type @TakeTuple [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %TakeTuple: %TakeTuple.type = struct_value () [concrete]
// CHECK:STDOUT:   %pack_type.c59: type = pack_type type, %arity [symbolic]
// CHECK:STDOUT:   %TakeTypes.type: type = fn_type @TakeTypes [concrete]
// CHECK:STDOUT:   %TakeTypes: %TakeTypes.type = struct_value () [concrete]
// CHECK:STDOUT:   %TakeOne.type: type = fn_type @TakeOne [concrete]
// CHECK:STDOUT:   %TakeOne: %TakeOne.type = struct_value () [concrete]
// CHECK:STDOUT:   %as_type.0e6cd5.1: type = facet_access_type %.ab2a46.1 [symbolic]
// CHECK:STDOUT:   %pattern_type.46a0ba.1: type = pattern_type %pack_type.857476.1 [symbolic]
// CHECK:STDOUT:   %u.param_patt.6d1: %pattern_type.46a0ba.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %u.patt.8e4120.1: %pattern_type.46a0ba.1 = wrapper_binding_pattern u, %u.param_patt.6d1 [symbolic]
// CHECK:STDOUT:   %.2cca4e.1: %pattern_type.46a0ba.1 = pack_expansion_pattern %u.patt.8e4120.1, invalid [symbolic]
// CHECK:STDOUT:   %u.patt.8e4120.2: %pattern_type.46a0ba.1 = wrapper_binding_pattern u, %u.param_patt.6d1 [symbolic]
// CHECK:STDOUT:   %.2cca4e.2: %pattern_type.46a0ba.1 = pack_expansion_pattern %u.patt.8e4120.2, invalid [symbolic]
// CHECK:STDOUT:   %TakePack.type: type = fn_type @TakePack [concrete]
// CHECK:STDOUT:   %TakePack: %TakePack.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.094898.1: <witness> = require_complete_type %pack_type.857476.1 [symbolic]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %BitAndWith.type.a06: type = generic_interface_type @BitAndWith [concrete]
// CHECK:STDOUT:   %BitAndWith.generic: %BitAndWith.type.a06 = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndWith.type.968: type = facet_type <@BitAndWith, @BitAndWith(type)> [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness: <witness> = impl_witness imports.%BitAndWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %BitAndWith.facet: %BitAndWith.type.968 = facet_value type, (%BitAndWith.impl_witness) [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.d49: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(type, %BitAndWith.facet) [concrete]
// CHECK:STDOUT:   %.c76: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.d49, %BitAndWith.facet [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.type: type = fn_type @type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op: %type.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound: <bound method> = bound_method %Copy.type, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %pack_type.3c7: type = pack_type %facet_type.130, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.f1e: type = pattern_type %pack_type.3c7 [symbolic]
// CHECK:STDOUT:   %T.patt.7af: %pattern_type.f1e = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.117: %pack_type.3c7 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.aca: %pattern_type.f1e = pack_expansion_pattern %T.patt.7af, %arity.patt [symbolic]
// CHECK:STDOUT:   %.af6: %facet_type.130 = pack_element %T.117, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.637: type = tuple_type (%pack_type.3c7) [symbolic]
// CHECK:STDOUT:   %tuple.fe9: %tuple.type.637 = tuple_value (%T.117) [symbolic]
// CHECK:STDOUT:   %pack_type.82c: type = pack_type %T.117, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.fa8: type = tuple_type (%pack_type.82c) [symbolic]
// CHECK:STDOUT:   %pattern_type.6df: type = pattern_type %tuple.type.fa8 [symbolic]
// CHECK:STDOUT:   %t.param_patt.006: %pattern_type.6df = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt.e3a: %pattern_type.6df = wrapper_binding_pattern t, %t.param_patt.006 [symbolic]
// CHECK:STDOUT:   %ForwardTuple.type: type = fn_type @ForwardTuple [concrete]
// CHECK:STDOUT:   %ForwardTuple: %ForwardTuple.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.ec4: <witness> = require_complete_type %tuple.type.fa8 [symbolic]
// CHECK:STDOUT:   %require_complete.87e: <witness> = require_complete_type %pack_type.508 [symbolic]
// CHECK:STDOUT:   %as_type.ab0: type = facet_access_type %.af6 [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.0f3: <witness> = lookup_impl_witness %.af6, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.2b9: %Copy.type = facet_value %as_type.ab0, (%Copy.lookup_impl_witness.0f3) [symbolic]
// CHECK:STDOUT:   %.137: %pack_type.508 = pack_facet_value %T.117 [symbolic]
// CHECK:STDOUT:   %TakeTuple.specific_fn.336: <specific function> = specific_function %TakeTuple, @TakeTuple(%arity, %.137) [symbolic]
// CHECK:STDOUT:   %require_complete.d6a: <witness> = require_complete_type %pack_type.c59 [symbolic]
// CHECK:STDOUT:   %.e6c: %pack_type.c59 = pack_facet_value %T.117 [symbolic]
// CHECK:STDOUT:   %TakeTypes.specific_fn.bfd: <specific function> = specific_function %TakeTypes, @TakeTypes(%arity, %.e6c) [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.fac: <witness> = lookup_impl_witness %tuple.type.fa8, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.3f1: %Copy.type = facet_value %tuple.type.fa8, (%Copy.lookup_impl_witness.fac) [symbolic]
// CHECK:STDOUT:   %TakeOne.specific_fn.b1c: <specific function> = specific_function %TakeOne, @TakeOne(%Copy.facet.3f1) [symbolic]
// CHECK:STDOUT:   %pattern_type.7be: type = pattern_type %pack_type.82c [symbolic]
// CHECK:STDOUT:   %x.param_patt.a9b: %pattern_type.7be = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.346: %pattern_type.7be = wrapper_binding_pattern x, %x.param_patt.a9b [symbolic]
// CHECK:STDOUT:   %.888: %pattern_type.7be = pack_expansion_pattern %x.patt.346, invalid [symbolic]
// CHECK:STDOUT:   %ForwardPack.type: type = fn_type @ForwardPack [concrete]
// CHECK:STDOUT:   %ForwardPack: %ForwardPack.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.344: <witness> = require_complete_type %pack_type.82c [symbolic]
// CHECK:STDOUT:   %u.param_patt.d2d: %pattern_type.7be = value_param_pattern [symbolic]
// CHECK:STDOUT:   %u.patt.d8f: %pattern_type.7be = wrapper_binding_pattern u, %u.param_patt.d2d [symbolic]
// CHECK:STDOUT:   %.88b: %pattern_type.7be = pack_expansion_pattern %u.patt.d8f, invalid [symbolic]
// CHECK:STDOUT:   %TakePack.specific_fn.581: <specific function> = specific_function %TakePack, @TakePack(%arity, %.137) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %As.type.116: type = generic_interface_type @As [concrete]
// CHECK:STDOUT:   %As.generic: %As.type.116 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.2e0: type = tuple_type (%i32, bool) [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.b7f: type = pack_type type, %int_2.ecc [concrete]
// CHECK:STDOUT:   %.c87: %pack_type.b7f = pack_value (%i32, bool) [concrete]
// CHECK:STDOUT:   %pack_type.c46: type = pack_type %facet_type.130, %int_2.ecc [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_32.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %facet_value.7e2: %facet_type.130 = facet_value %i32, (%Copy.impl_witness.a09, %DestroyImpl.impl_witness.6dc, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.9c1: <witness> = impl_witness imports.%Copy.impl_witness_table.296 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_32.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b4b: %SubobjectDestroy.type = facet_value bool, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.198: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b4b) [concrete]
// CHECK:STDOUT:   %facet_value.b18: %facet_type.130 = facet_value bool, (%Copy.impl_witness.9c1, %DestroyImpl.impl_witness.198, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %.a58: %pack_type.c46 = pack_value (%facet_value.7e2, %facet_value.b18) [concrete]
// CHECK:STDOUT:   %pattern_type.f86: type = pattern_type %pack_type.c46 [concrete]
// CHECK:STDOUT:   %T.patt.e63: %pattern_type.f86 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.c4a: %pattern_type.f86 = pack_expansion_pattern %T.patt.e63, %arity.patt [symbolic]
// CHECK:STDOUT:   %.399: %facet_type.130 = pack_element %.a58, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.ac5: type = tuple_type (%facet_type.130, %facet_type.130) [concrete]
// CHECK:STDOUT:   %tuple.c15: %tuple.type.ac5 = tuple_value (%facet_value.7e2, %facet_value.b18) [concrete]
// CHECK:STDOUT:   %pack_type.49c: type = pack_type %.a58, %int_2.ecc [concrete]
// CHECK:STDOUT:   %pattern_type.e6a: type = pattern_type %tuple.type.2e0 [concrete]
// CHECK:STDOUT:   %t.param_patt.a08: %pattern_type.e6a = value_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.15b: %pattern_type.e6a = wrapper_binding_pattern t, %t.param_patt.a08 [concrete]
// CHECK:STDOUT:   %as_type.f50: type = facet_access_type %.399 [symbolic]
// CHECK:STDOUT:   %pattern_type.9e4: type = pattern_type %pack_type.49c [concrete]
// CHECK:STDOUT:   %x.param_patt.5b4: %pattern_type.9e4 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.129: %pattern_type.9e4 = wrapper_binding_pattern x, %x.param_patt.5b4 [concrete]
// CHECK:STDOUT:   %.015: %pattern_type.9e4 = pack_expansion_pattern %x.patt.129, invalid [concrete]
// CHECK:STDOUT:   %complete_type.7cb: <witness> = complete_type_witness %tuple.type.2e0 [concrete]
// CHECK:STDOUT:   %pack_type.6fe: type = pack_type %Copy.type, %int_2.ecc [concrete]
// CHECK:STDOUT:   %complete_type.820: <witness> = complete_type_witness %pack_type.6fe [concrete]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.884: <witness> = lookup_impl_witness %.399, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.b3b: %Copy.type = facet_value %as_type.f50, (%Copy.lookup_impl_witness.884) [symbolic]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.facet.767: %Copy.type = facet_value bool, (%Copy.impl_witness.9c1) [concrete]
// CHECK:STDOUT:   %.f3f3: %pack_type.6fe = pack_value (%Copy.facet.b1b, %Copy.facet.767) [concrete]
// CHECK:STDOUT:   %pattern_type.a57: type = pattern_type %pack_type.6fe [concrete]
// CHECK:STDOUT:   %U.patt.592: %pattern_type.a57 = symbolic_binding_pattern U, 1 [symbolic]
// CHECK:STDOUT:   %.6b5b3a.1: %pattern_type.a57 = pack_expansion_pattern %U.patt.592, %arity.patt [symbolic]
// CHECK:STDOUT:   %.6c4: %Copy.type = pack_element %.f3f3, %.4ee [symbolic]
// CHECK:STDOUT:   %pack_type.eb4: type = pack_type %.f3f3, %int_2.ecc [concrete]
// CHECK:STDOUT:   %TakeTuple.specific_fn.716: <specific function> = specific_function %TakeTuple, @TakeTuple(%int_2.ecc, %.f3f3) [concrete]
// CHECK:STDOUT:   %complete_type.68a: <witness> = complete_type_witness %pack_type.b7f [concrete]
// CHECK:STDOUT:   %TakeTypes.specific_fn.7d9: <specific function> = specific_function %TakeTypes, @TakeTypes(%int_2.ecc, %.c87) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.ae7: <witness> = impl_witness imports.%Copy.impl_witness_table.46f, @tuple.type.as.Copy.impl(%int_2.ecc, %.f3f3) [concrete]
// CHECK:STDOUT:   %Copy.facet.ad9: %Copy.type = facet_value %tuple.type.2e0, (%Copy.impl_witness.ae7) [concrete]
// CHECK:STDOUT:   %TakeOne.specific_fn.8da: <specific function> = specific_function %TakeOne, @TakeOne(%Copy.facet.ad9) [concrete]
// CHECK:STDOUT:   %complete_type.daa: <witness> = complete_type_witness %pack_type.49c [concrete]
// CHECK:STDOUT:   %as_type.67a: type = facet_access_type %.6c4 [symbolic]
// CHECK:STDOUT:   %pattern_type.017: type = pattern_type %pack_type.eb4 [concrete]
// CHECK:STDOUT:   %u.param_patt.d20: %pattern_type.017 = value_param_pattern [concrete]
// CHECK:STDOUT:   %u.patt.2a7: %pattern_type.017 = wrapper_binding_pattern u, %u.param_patt.d20 [concrete]
// CHECK:STDOUT:   %.cde: %pattern_type.017 = pack_expansion_pattern %u.patt.2a7, invalid [concrete]
// CHECK:STDOUT:   %TakePack.specific_fn.b61: <specific function> = specific_function %TakePack, @TakePack(%int_2.ecc, %.f3f3) [concrete]
// CHECK:STDOUT:   %complete_type.365: <witness> = complete_type_witness %pack_type.eb4 [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.992 = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9c34: %type.as.BitAndWith.impl.Op.type = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table = impl_witness_table (%Core.import_ref.992, %Core.import_ref.9c34), @type.as.BitAndWith.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.9da = import_ref Core//prelude/copy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.46f = impl_witness_table (%Core.import_ref.9da), @tuple.type.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.As: %As.type.116 = import_ref Core//prelude/operators/as, As, loaded [concrete = constants.%As.generic]
// CHECK:STDOUT:   %Core.import_ref.56a = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.56a), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.bbf = import_ref Core//prelude/copy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.296 = impl_witness_table (%Core.import_ref.bbf), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %TakePack.decl: %TakePack.type = fn_decl @TakePack [concrete = constants.%TakePack] {
// CHECK:STDOUT:     %arity.patt.loc8_13.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc8_13.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %U.patt.loc8_23.1: @TakePack.%pattern_type.loc8_23 (%pattern_type.2d2) = symbolic_binding_pattern U, 1 [symbolic = %U.patt.loc8_23.2 (constants.%U.patt.a54)]
// CHECK:STDOUT:     %.loc8_13.1: @TakePack.%pattern_type.loc8_23 (%pattern_type.2d2) = pack_expansion_pattern %U.patt.loc8_23.1, %arity.patt.loc8_13.1 [symbolic = %.loc8_13.2 (constants.%.8c2e83.1)]
// CHECK:STDOUT:     %u.param_patt.loc8_53.1: @TakePack.%pattern_type.loc8_53 (%pattern_type.46a0ba.1) = value_param_pattern [symbolic = %u.param_patt.loc8_53.2 (constants.%u.param_patt.6d1)]
// CHECK:STDOUT:     %u.patt.loc8_53.1: @TakePack.%pattern_type.loc8_53 (%pattern_type.46a0ba.1) = wrapper_binding_pattern u, %u.param_patt.loc8_53.1 [symbolic = %u.patt.loc8_53.2 (constants.%u.patt.8e4120.1)]
// CHECK:STDOUT:     %.loc8_36.1: @TakePack.%pattern_type.loc8_53 (%pattern_type.46a0ba.1) = pack_expansion_pattern %u.patt.loc8_53.1, invalid [symbolic = %.loc8_36.2 (constants.%.2cca4e.1)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %arity.loc8_13.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc8_13.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc8_29: type = splice_block %Copy.ref [concrete = constants.%Copy.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc8_23.2: @TakePack.%pack_type.loc8_23 (%pack_type.508) = symbolic_binding U, 1 [symbolic = %U.loc8_23.1 (constants.%U.209)]
// CHECK:STDOUT:     %u.param: @TakePack.%pack_type.loc8_53 (%pack_type.857476.1) = value_param call_param0
// CHECK:STDOUT:     %.loc8_55.3: type = splice_block %.loc8_55.6 [symbolic = %as_type.loc8_55.1 (constants.%as_type.0e6cd5.1)] {
// CHECK:STDOUT:       %U.ref: @TakePack.%pack_type.loc8_23 (%pack_type.508) = name_ref U, %U.loc8_23.2 [symbolic = %U.loc8_23.1 (constants.%U.209)]
// CHECK:STDOUT:       %.loc8_55.4: Core.IntLiteral = pack_index [symbolic = %.loc8_55.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc8_55.5: %Copy.type = pack_element %U.ref, %.loc8_55.4 [symbolic = %.loc8_55.2 (constants.%.ab2a46.1)]
// CHECK:STDOUT:       %as_type.loc8_55.2: type = facet_access_type %.loc8_55.5 [symbolic = %as_type.loc8_55.1 (constants.%as_type.0e6cd5.1)]
// CHECK:STDOUT:       %.loc8_55.6: type = converted %.loc8_55.5, %as_type.loc8_55.2 [symbolic = %as_type.loc8_55.1 (constants.%as_type.0e6cd5.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %u: @TakePack.%pack_type.loc8_53 (%pack_type.857476.1) = wrapper_binding u, %u.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ForwardTuple.decl: %ForwardTuple.type = fn_decl @ForwardTuple [concrete = constants.%ForwardTuple] {
// CHECK:STDOUT:     %arity.patt.loc10_17.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc10_17.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc10_27.1: @ForwardTuple.%pattern_type.loc10_27 (%pattern_type.f1e) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc10_27.2 (constants.%T.patt.7af)]
// CHECK:STDOUT:     %.loc10_17.1: @ForwardTuple.%pattern_type.loc10_27 (%pattern_type.f1e) = pack_expansion_pattern %T.patt.loc10_27.1, %arity.patt.loc10_17.1 [symbolic = %.loc10_17.2 (constants.%.aca)]
// CHECK:STDOUT:     %t.param_patt.loc10_56.1: @ForwardTuple.%pattern_type.loc10_56 (%pattern_type.6df) = value_param_pattern [symbolic = %t.param_patt.loc10_56.2 (constants.%t.param_patt.006)]
// CHECK:STDOUT:     %t.patt.loc10_56.1: @ForwardTuple.%pattern_type.loc10_56 (%pattern_type.6df) = wrapper_binding_pattern t, %t.param_patt.loc10_56.1 [symbolic = %t.patt.loc10_56.2 (constants.%t.patt.e3a)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %arity.loc10_17.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc10_17.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc10_39.1: type = splice_block %.loc10_39.3 [concrete = constants.%facet_type.130] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref.loc10_29: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:       %Core.ref.loc10_41: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Destroy.ref: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:       %impl.elem1: %.c76 = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %Copy.ref, %impl.elem1 [concrete = constants.%type.as.BitAndWith.impl.Op.bound]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call: init type = call %bound_method(%Copy.ref, %Destroy.ref) [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc10_39.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc10_39.3: type = converted %type.as.BitAndWith.impl.Op.call, %.loc10_39.2 [concrete = constants.%facet_type.130]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc10_27.2: @ForwardTuple.%pack_type.loc10_27 (%pack_type.3c7) = symbolic_binding T, 1 [symbolic = %T.loc10_27.1 (constants.%T.117)]
// CHECK:STDOUT:     %t.param: @ForwardTuple.%tuple.type.loc10_69.2 (%tuple.type.fa8) = value_param call_param0
// CHECK:STDOUT:     %.loc10_69.1: type = splice_block %.loc10_69.3 [symbolic = %tuple.type.loc10_69.2 (constants.%tuple.type.fa8)] {
// CHECK:STDOUT:       %.loc10_69.2: @ForwardTuple.%tuple.type.loc10_69.1 (%tuple.type.637) = tuple_literal (constants.%T.117) [symbolic = %tuple (constants.%tuple.fe9)]
// CHECK:STDOUT:       %.loc10_69.3: type = converted %.loc10_69.2, constants.%tuple.type.fa8 [symbolic = %tuple.type.loc10_69.2 (constants.%tuple.type.fa8)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %t: @ForwardTuple.%tuple.type.loc10_69.2 (%tuple.type.fa8) = wrapper_binding t, %t.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ForwardPack.decl: %ForwardPack.type = fn_decl @ForwardPack [concrete = constants.%ForwardPack] {
// CHECK:STDOUT:     %arity.patt.loc16_16.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc16_16.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc16_26.1: @ForwardPack.%pattern_type.loc16_26 (%pattern_type.f1e) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc16_26.2 (constants.%T.patt.7af)]
// CHECK:STDOUT:     %.loc16_16.1: @ForwardPack.%pattern_type.loc16_26 (%pattern_type.f1e) = pack_expansion_pattern %T.patt.loc16_26.1, %arity.patt.loc16_16.1 [symbolic = %.loc16_16.2 (constants.%.aca)]
// CHECK:STDOUT:     %x.param_patt.loc16_64.1: @ForwardPack.%pattern_type.loc16_64 (%pattern_type.7be) = value_param_pattern [symbolic = %x.param_patt.loc16_64.2 (constants.%x.param_patt.a9b)]
// CHECK:STDOUT:     %x.patt.loc16_64.1: @ForwardPack.%pattern_type.loc16_64 (%pattern_type.7be) = wrapper_binding_pattern x, %x.param_patt.loc16_64.1 [symbolic = %x.patt.loc16_64.2 (constants.%x.patt.346)]
// CHECK:STDOUT:     %.loc16_54.1: @ForwardPack.%pattern_type.loc16_64 (%pattern_type.7be) = pack_expansion_pattern %x.patt.loc16_64.1, invalid [symbolic = %.loc16_54.2 (constants.%.888)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %arity.loc16_16.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc16_16.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc16_38.1: type = splice_block %.loc16_38.3 [concrete = constants.%facet_type.130] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref.loc16_28: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:       %Core.ref.loc16_40: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Destroy.ref: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:       %impl.elem1: %.c76 = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %Copy.ref, %impl.elem1 [concrete = constants.%type.as.BitAndWith.impl.Op.bound]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call: init type = call %bound_method(%Copy.ref, %Destroy.ref) [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc16_38.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc16_38.3: type = converted %type.as.BitAndWith.impl.Op.call, %.loc16_38.2 [concrete = constants.%facet_type.130]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc16_26.2: @ForwardPack.%pack_type.loc16_26 (%pack_type.3c7) = symbolic_binding T, 1 [symbolic = %T.loc16_26.1 (constants.%T.117)]
// CHECK:STDOUT:     %x.param: @ForwardPack.%pack_type.loc16_64 (%pack_type.82c) = value_param call_param0
// CHECK:STDOUT:     %.loc16_66.3: type = splice_block %.loc16_66.6 [symbolic = %as_type.loc16_66.1 (constants.%as_type.ab0)] {
// CHECK:STDOUT:       %T.ref: @ForwardPack.%pack_type.loc16_26 (%pack_type.3c7) = name_ref T, %T.loc16_26.2 [symbolic = %T.loc16_26.1 (constants.%T.117)]
// CHECK:STDOUT:       %.loc16_66.4: Core.IntLiteral = pack_index [symbolic = %.loc16_66.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc16_66.5: %facet_type.130 = pack_element %T.ref, %.loc16_66.4 [symbolic = %.loc16_66.2 (constants.%.af6)]
// CHECK:STDOUT:       %as_type.loc16_66.2: type = facet_access_type %.loc16_66.5 [symbolic = %as_type.loc16_66.1 (constants.%as_type.ab0)]
// CHECK:STDOUT:       %.loc16_66.6: type = converted %.loc16_66.5, %as_type.loc16_66.2 [symbolic = %as_type.loc16_66.1 (constants.%as_type.ab0)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @ForwardPack.%pack_type.loc16_64 (%pack_type.82c) = wrapper_binding x, %x.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TakePack(%arity.loc8_13.2: Core.IntLiteral, %U.loc8_23.2: @TakePack.%pack_type.loc8_23 (%pack_type.508)) {
// CHECK:STDOUT:   %arity.patt.loc8_13.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc8_13.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc8_13.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc8_13.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc8_23: type = pack_type constants.%Copy.type, %arity.loc8_13.1 [symbolic = %pack_type.loc8_23 (constants.%pack_type.508)]
// CHECK:STDOUT:   %pattern_type.loc8_23: type = pattern_type %pack_type.loc8_23 [symbolic = %pattern_type.loc8_23 (constants.%pattern_type.2d2)]
// CHECK:STDOUT:   %U.patt.loc8_23.2: @TakePack.%pattern_type.loc8_23 (%pattern_type.2d2) = symbolic_binding_pattern U, 1 [symbolic = %U.patt.loc8_23.2 (constants.%U.patt.a54)]
// CHECK:STDOUT:   %U.loc8_23.1: @TakePack.%pack_type.loc8_23 (%pack_type.508) = symbolic_binding U, 1 [symbolic = %U.loc8_23.1 (constants.%U.209)]
// CHECK:STDOUT:   %.loc8_13.2: @TakePack.%pattern_type.loc8_23 (%pattern_type.2d2) = pack_expansion_pattern %U.patt.loc8_23.2, %arity.patt.loc8_13.2 [symbolic = %.loc8_13.2 (constants.%.8c2e83.1)]
// CHECK:STDOUT:   %.loc8_55.1: Core.IntLiteral = pack_index [symbolic = %.loc8_55.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc8_55.2: %Copy.type = pack_element %U.loc8_23.1, %.loc8_55.1 [symbolic = %.loc8_55.2 (constants.%.ab2a46.1)]
// CHECK:STDOUT:   %as_type.loc8_55.1: type = facet_access_type %.loc8_55.2 [symbolic = %as_type.loc8_55.1 (constants.%as_type.0e6cd5.1)]
// CHECK:STDOUT:   %pack_type.loc8_53: type = pack_type %U.loc8_23.1, %arity.loc8_13.1 [symbolic = %pack_type.loc8_53 (constants.%pack_type.857476.1)]
// CHECK:STDOUT:   %pattern_type.loc8_53: type = pattern_type %pack_type.loc8_53 [symbolic = %pattern_type.loc8_53 (constants.%pattern_type.46a0ba.1)]
// CHECK:STDOUT:   %u.param_patt.loc8_53.2: @TakePack.%pattern_type.loc8_53 (%pattern_type.46a0ba.1) = value_param_pattern [symbolic = %u.param_patt.loc8_53.2 (constants.%u.param_patt.6d1)]
// CHECK:STDOUT:   %u.patt.loc8_53.2: @TakePack.%pattern_type.loc8_53 (%pattern_type.46a0ba.1) = wrapper_binding_pattern u, %u.param_patt.loc8_53.2 [symbolic = %u.patt.loc8_53.2 (constants.%u.patt.8e4120.1)]
// CHECK:STDOUT:   %.loc8_36.2: @TakePack.%pattern_type.loc8_53 (%pattern_type.46a0ba.1) = pack_expansion_pattern %u.patt.loc8_53.2, invalid [symbolic = %.loc8_36.2 (constants.%.2cca4e.1)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %pack_type.loc8_53 [symbolic = %require_complete (constants.%require_complete.094898.1)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%u.param: @TakePack.%pack_type.loc8_53 (%pack_type.857476.1)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @ForwardTuple(%arity.loc10_17.2: Core.IntLiteral, %T.loc10_27.2: @ForwardTuple.%pack_type.loc10_27 (%pack_type.3c7)) {
// CHECK:STDOUT:   %arity.patt.loc10_17.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc10_17.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc10_17.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc10_17.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc10_27: type = pack_type constants.%facet_type.130, %arity.loc10_17.1 [symbolic = %pack_type.loc10_27 (constants.%pack_type.3c7)]
// CHECK:STDOUT:   %pattern_type.loc10_27: type = pattern_type %pack_type.loc10_27 [symbolic = %pattern_type.loc10_27 (constants.%pattern_type.f1e)]
// CHECK:STDOUT:   %T.patt.loc10_27.2: @ForwardTuple.%pattern_type.loc10_27 (%pattern_type.f1e) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc10_27.2 (constants.%T.patt.7af)]
// CHECK:STDOUT:   %T.loc10_27.1: @ForwardTuple.%pack_type.loc10_27 (%pack_type.3c7) = symbolic_binding T, 1 [symbolic = %T.loc10_27.1 (constants.%T.117)]
// CHECK:STDOUT:   %.loc10_17.2: @ForwardTuple.%pattern_type.loc10_27 (%pattern_type.f1e) = pack_expansion_pattern %T.patt.loc10_27.2, %arity.patt.loc10_17.2 [symbolic = %.loc10_17.2 (constants.%.aca)]
// CHECK:STDOUT:   %.loc10_63.1: Core.IntLiteral = pack_index [symbolic = %.loc10_63.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc10_63.2: %facet_type.130 = pack_element %T.loc10_27.1, %.loc10_63.1 [symbolic = %.loc10_63.2 (constants.%.af6)]
// CHECK:STDOUT:   %tuple.type.loc10_69.1: type = tuple_type (%pack_type.loc10_27) [symbolic = %tuple.type.loc10_69.1 (constants.%tuple.type.637)]
// CHECK:STDOUT:   %tuple: @ForwardTuple.%tuple.type.loc10_69.1 (%tuple.type.637) = tuple_value (%T.loc10_27.1) [symbolic = %tuple (constants.%tuple.fe9)]
// CHECK:STDOUT:   %pack_type.loc10_69: type = pack_type %T.loc10_27.1, %arity.loc10_17.1 [symbolic = %pack_type.loc10_69 (constants.%pack_type.82c)]
// CHECK:STDOUT:   %tuple.type.loc10_69.2: type = tuple_type (%pack_type.loc10_69) [symbolic = %tuple.type.loc10_69.2 (constants.%tuple.type.fa8)]
// CHECK:STDOUT:   %pattern_type.loc10_56: type = pattern_type %tuple.type.loc10_69.2 [symbolic = %pattern_type.loc10_56 (constants.%pattern_type.6df)]
// CHECK:STDOUT:   %t.param_patt.loc10_56.2: @ForwardTuple.%pattern_type.loc10_56 (%pattern_type.6df) = value_param_pattern [symbolic = %t.param_patt.loc10_56.2 (constants.%t.param_patt.006)]
// CHECK:STDOUT:   %t.patt.loc10_56.2: @ForwardTuple.%pattern_type.loc10_56 (%pattern_type.6df) = wrapper_binding_pattern t, %t.param_patt.loc10_56.2 [symbolic = %t.patt.loc10_56.2 (constants.%t.patt.e3a)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc10: <witness> = require_complete_type %tuple.type.loc10_69.2 [symbolic = %require_complete.loc10 (constants.%require_complete.ec4)]
// CHECK:STDOUT:   %pack_type.loc11: type = pack_type constants.%Copy.type, %arity.loc10_17.1 [symbolic = %pack_type.loc11 (constants.%pack_type.508)]
// CHECK:STDOUT:   %require_complete.loc11: <witness> = require_complete_type %pack_type.loc11 [symbolic = %require_complete.loc11 (constants.%require_complete.87e)]
// CHECK:STDOUT:   %as_type: type = facet_access_type %.loc10_63.2 [symbolic = %as_type (constants.%as_type.ab0)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.loc11: <witness> = lookup_impl_witness %.loc10_63.2, @Copy [symbolic = %Copy.lookup_impl_witness.loc11 (constants.%Copy.lookup_impl_witness.0f3)]
// CHECK:STDOUT:   %Copy.facet.loc11: %Copy.type = facet_value %as_type, (%Copy.lookup_impl_witness.loc11) [symbolic = %Copy.facet.loc11 (constants.%Copy.facet.2b9)]
// CHECK:STDOUT:   %.loc11_14.3: @ForwardTuple.%pack_type.loc11 (%pack_type.508) = pack_facet_value %T.loc10_27.1 [symbolic = %.loc11_14.3 (constants.%.137)]
// CHECK:STDOUT:   %TakeTuple.specific_fn.loc11_3.2: <specific function> = specific_function constants.%TakeTuple, @TakeTuple(%arity.loc10_17.1, %.loc11_14.3) [symbolic = %TakeTuple.specific_fn.loc11_3.2 (constants.%TakeTuple.specific_fn.336)]
// CHECK:STDOUT:   %pack_type.loc12: type = pack_type type, %arity.loc10_17.1 [symbolic = %pack_type.loc12 (constants.%pack_type.c59)]
// CHECK:STDOUT:   %require_complete.loc12: <witness> = require_complete_type %pack_type.loc12 [symbolic = %require_complete.loc12 (constants.%require_complete.d6a)]
// CHECK:STDOUT:   %.loc12_14.3: @ForwardTuple.%pack_type.loc12 (%pack_type.c59) = pack_facet_value %T.loc10_27.1 [symbolic = %.loc12_14.3 (constants.%.e6c)]
// CHECK:STDOUT:   %TakeTypes.specific_fn.loc12_3.2: <specific function> = specific_function constants.%TakeTypes, @TakeTypes(%arity.loc10_17.1, %.loc12_14.3) [symbolic = %TakeTypes.specific_fn.loc12_3.2 (constants.%TakeTypes.specific_fn.bfd)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.loc13: <witness> = lookup_impl_witness %tuple.type.loc10_69.2, @Copy [symbolic = %Copy.lookup_impl_witness.loc13 (constants.%Copy.lookup_impl_witness.fac)]
// CHECK:STDOUT:   %Copy.facet.loc13_12.3: %Copy.type = facet_value %tuple.type.loc10_69.2, (%Copy.lookup_impl_witness.loc13) [symbolic = %Copy.facet.loc13_12.3 (constants.%Copy.facet.3f1)]
// CHECK:STDOUT:   %TakeOne.specific_fn.loc13_3.2: <specific function> = specific_function constants.%TakeOne, @TakeOne(%Copy.facet.loc13_12.3) [symbolic = %TakeOne.specific_fn.loc13_3.2 (constants.%TakeOne.specific_fn.b1c)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @ForwardTuple.%tuple.type.loc10_69.2 (%tuple.type.fa8)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %TakeTuple.ref: %TakeTuple.type = name_ref TakeTuple, file.%TakeTuple.decl [concrete = constants.%TakeTuple]
// CHECK:STDOUT:     %t.ref.loc11: @ForwardTuple.%tuple.type.loc10_69.2 (%tuple.type.fa8) = name_ref t, %t
// CHECK:STDOUT:     %.loc11_14.1: @ForwardTuple.%pack_type.loc11 (%pack_type.508) = pack_facet_value constants.%T.117 [symbolic = %.loc11_14.3 (constants.%.137)]
// CHECK:STDOUT:     %.loc11_14.2: @ForwardTuple.%pack_type.loc11 (%pack_type.508) = converted constants.%T.117, %.loc11_14.1 [symbolic = %.loc11_14.3 (constants.%.137)]
// CHECK:STDOUT:     %TakeTuple.specific_fn.loc11_3.1: <specific function> = specific_function %TakeTuple.ref, @TakeTuple(constants.%arity, constants.%.137) [symbolic = %TakeTuple.specific_fn.loc11_3.2 (constants.%TakeTuple.specific_fn.336)]
// CHECK:STDOUT:     %TakeTuple.call: init %empty_tuple.type = call %TakeTuple.specific_fn.loc11_3.1(%t.ref.loc11)
// CHECK:STDOUT:     %TakeTypes.ref: %TakeTypes.type = name_ref TakeTypes, file.%TakeTypes.decl [concrete = constants.%TakeTypes]
// CHECK:STDOUT:     %t.ref.loc12: @ForwardTuple.%tuple.type.loc10_69.2 (%tuple.type.fa8) = name_ref t, %t
// CHECK:STDOUT:     %.loc12_14.1: @ForwardTuple.%pack_type.loc12 (%pack_type.c59) = pack_facet_value constants.%T.117 [symbolic = %.loc12_14.3 (constants.%.e6c)]
// CHECK:STDOUT:     %.loc12_14.2: @ForwardTuple.%pack_type.loc12 (%pack_type.c59) = converted constants.%T.117, %.loc12_14.1 [symbolic = %.loc12_14.3 (constants.%.e6c)]
// CHECK:STDOUT:     %TakeTypes.specific_fn.loc12_3.1: <specific function> = specific_function %TakeTypes.ref, @TakeTypes(constants.%arity, constants.%.e6c) [symbolic = %TakeTypes.specific_fn.loc12_3.2 (constants.%TakeTypes.specific_fn.bfd)]
// CHECK:STDOUT:     %TakeTypes.call: init %empty_tuple.type = call %TakeTypes.specific_fn.loc12_3.1(%t.ref.loc12)
// CHECK:STDOUT:     %TakeOne.ref: %TakeOne.type = name_ref TakeOne, file.%TakeOne.decl [concrete = constants.%TakeOne]
// CHECK:STDOUT:     %t.ref.loc13: @ForwardTuple.%tuple.type.loc10_69.2 (%tuple.type.fa8) = name_ref t, %t
// CHECK:STDOUT:     %Copy.facet.loc13_12.1: %Copy.type = facet_value constants.%tuple.type.fa8, (constants.%Copy.lookup_impl_witness.fac) [symbolic = %Copy.facet.loc13_12.3 (constants.%Copy.facet.3f1)]
// CHECK:STDOUT:     %.loc13_12.1: %Copy.type = converted constants.%tuple.type.fa8, %Copy.facet.loc13_12.1 [symbolic = %Copy.facet.loc13_12.3 (constants.%Copy.facet.3f1)]
// CHECK:STDOUT:     %Copy.facet.loc13_12.2: %Copy.type = facet_value constants.%tuple.type.fa8, (constants.%Copy.lookup_impl_witness.fac) [symbolic = %Copy.facet.loc13_12.3 (constants.%Copy.facet.3f1)]
// CHECK:STDOUT:     %.loc13_12.2: %Copy.type = converted constants.%tuple.type.fa8, %Copy.facet.loc13_12.2 [symbolic = %Copy.facet.loc13_12.3 (constants.%Copy.facet.3f1)]
// CHECK:STDOUT:     %TakeOne.specific_fn.loc13_3.1: <specific function> = specific_function %TakeOne.ref, @TakeOne(constants.%Copy.facet.3f1) [symbolic = %TakeOne.specific_fn.loc13_3.2 (constants.%TakeOne.specific_fn.b1c)]
// CHECK:STDOUT:     %TakeOne.call: init %empty_tuple.type = call %TakeOne.specific_fn.loc13_3.1(%t.ref.loc13)
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @ForwardPack(%arity.loc16_16.2: Core.IntLiteral, %T.loc16_26.2: @ForwardPack.%pack_type.loc16_26 (%pack_type.3c7)) {
// CHECK:STDOUT:   %arity.patt.loc16_16.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc16_16.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc16_16.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc16_16.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc16_26: type = pack_type constants.%facet_type.130, %arity.loc16_16.1 [symbolic = %pack_type.loc16_26 (constants.%pack_type.3c7)]
// CHECK:STDOUT:   %pattern_type.loc16_26: type = pattern_type %pack_type.loc16_26 [symbolic = %pattern_type.loc16_26 (constants.%pattern_type.f1e)]
// CHECK:STDOUT:   %T.patt.loc16_26.2: @ForwardPack.%pattern_type.loc16_26 (%pattern_type.f1e) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc16_26.2 (constants.%T.patt.7af)]
// CHECK:STDOUT:   %T.loc16_26.1: @ForwardPack.%pack_type.loc16_26 (%pack_type.3c7) = symbolic_binding T, 1 [symbolic = %T.loc16_26.1 (constants.%T.117)]
// CHECK:STDOUT:   %.loc16_16.2: @ForwardPack.%pattern_type.loc16_26 (%pattern_type.f1e) = pack_expansion_pattern %T.patt.loc16_26.2, %arity.patt.loc16_16.2 [symbolic = %.loc16_16.2 (constants.%.aca)]
// CHECK:STDOUT:   %.loc16_66.1: Core.IntLiteral = pack_index [symbolic = %.loc16_66.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc16_66.2: %facet_type.130 = pack_element %T.loc16_26.1, %.loc16_66.1 [symbolic = %.loc16_66.2 (constants.%.af6)]
// CHECK:STDOUT:   %as_type.loc16_66.1: type = facet_access_type %.loc16_66.2 [symbolic = %as_type.loc16_66.1 (constants.%as_type.ab0)]
// CHECK:STDOUT:   %pack_type.loc16_64: type = pack_type %T.loc16_26.1, %arity.loc16_16.1 [symbolic = %pack_type.loc16_64 (constants.%pack_type.82c)]
// CHECK:STDOUT:   %pattern_type.loc16_64: type = pattern_type %pack_type.loc16_64 [symbolic = %pattern_type.loc16_64 (constants.%pattern_type.7be)]
// CHECK:STDOUT:   %x.param_patt.loc16_64.2: @ForwardPack.%pattern_type.loc16_64 (%pattern_type.7be) = value_param_pattern [symbolic = %x.param_patt.loc16_64.2 (constants.%x.param_patt.a9b)]
// CHECK:STDOUT:   %x.patt.loc16_64.2: @ForwardPack.%pattern_type.loc16_64 (%pattern_type.7be) = wrapper_binding_pattern x, %x.param_patt.loc16_64.2 [symbolic = %x.patt.loc16_64.2 (constants.%x.patt.346)]
// CHECK:STDOUT:   %.loc16_54.2: @ForwardPack.%pattern_type.loc16_64 (%pattern_type.7be) = pack_expansion_pattern %x.patt.loc16_64.2, invalid [symbolic = %.loc16_54.2 (constants.%.888)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc16: <witness> = require_complete_type %pack_type.loc16_64 [symbolic = %require_complete.loc16 (constants.%require_complete.344)]
// CHECK:STDOUT:   %pack_type.loc17: type = pack_type constants.%Copy.type, %arity.loc16_16.1 [symbolic = %pack_type.loc17 (constants.%pack_type.508)]
// CHECK:STDOUT:   %require_complete.loc17: <witness> = require_complete_type %pack_type.loc17 [symbolic = %require_complete.loc17 (constants.%require_complete.87e)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %.loc16_66.2, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.0f3)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %as_type.loc16_66.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet.2b9)]
// CHECK:STDOUT:   %.loc17_22.3: @ForwardPack.%pack_type.loc17 (%pack_type.508) = pack_facet_value %T.loc16_26.1 [symbolic = %.loc17_22.3 (constants.%.137)]
// CHECK:STDOUT:   %TakePack.specific_fn.loc17_3.2: <specific function> = specific_function constants.%TakePack, @TakePack(%arity.loc16_16.1, %.loc17_22.3) [symbolic = %TakePack.specific_fn.loc17_3.2 (constants.%TakePack.specific_fn.581)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @ForwardPack.%pack_type.loc16_64 (%pack_type.82c)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %TakePack.ref: %TakePack.type = name_ref TakePack, file.%TakePack.decl [concrete = constants.%TakePack]
// CHECK:STDOUT:     %.loc17_12: @ForwardPack.%pack_type.loc16_64 (%pack_type.82c) = pack_expansion_expr %.loc17_16.5 {
// CHECK:STDOUT:       %x.ref: @ForwardPack.%pack_type.loc16_64 (%pack_type.82c) = name_ref x, %x
// CHECK:STDOUT:       %.loc17_16.1: Core.IntLiteral = pack_index [symbolic = %.loc16_66.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc17_16.2: Core.IntLiteral = pack_index [symbolic = %.loc16_66.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc17_16.3: %facet_type.130 = pack_element constants.%T.117, %.loc17_16.2 [symbolic = %.loc16_66.2 (constants.%.af6)]
// CHECK:STDOUT:       %as_type.loc17: type = facet_access_type %.loc17_16.3 [symbolic = %as_type.loc16_66.1 (constants.%as_type.ab0)]
// CHECK:STDOUT:       %.loc17_16.4: type = converted %.loc17_16.3, %as_type.loc17 [symbolic = %as_type.loc16_66.1 (constants.%as_type.ab0)]
// CHECK:STDOUT:       %.loc17_16.5: @ForwardPack.%as_type.loc16_66.1 (%as_type.ab0) = pack_element %x.ref, %.loc17_16.1
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc17_22.1: @ForwardPack.%pack_type.loc17 (%pack_type.508) = pack_facet_value constants.%T.117 [symbolic = %.loc17_22.3 (constants.%.137)]
// CHECK:STDOUT:     %.loc17_22.2: @ForwardPack.%pack_type.loc17 (%pack_type.508) = converted constants.%T.117, %.loc17_22.1 [symbolic = %.loc17_22.3 (constants.%.137)]
// CHECK:STDOUT:     %TakePack.specific_fn.loc17_3.1: <specific function> = specific_function %TakePack.ref, @TakePack(constants.%arity, constants.%.137) [symbolic = %TakePack.specific_fn.loc17_3.2 (constants.%TakePack.specific_fn.581)]
// CHECK:STDOUT:     %TakePack.call: init %empty_tuple.type = call %TakePack.specific_fn.loc17_3.1(%.loc17_12)
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TakePack(constants.%arity, constants.%U.209) {
// CHECK:STDOUT:   %arity.patt.loc8_13.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc8_13.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc8_23 => constants.%pack_type.508
// CHECK:STDOUT:   %pattern_type.loc8_23 => constants.%pattern_type.2d2
// CHECK:STDOUT:   %U.patt.loc8_23.2 => constants.%U.patt.a54
// CHECK:STDOUT:   %U.loc8_23.1 => constants.%U.209
// CHECK:STDOUT:   %.loc8_13.2 => constants.%.8c2e83.1
// CHECK:STDOUT:   %.loc8_55.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc8_55.2 => constants.%.ab2a46.1
// CHECK:STDOUT:   %as_type.loc8_55.1 => constants.%as_type.0e6cd5.1
// CHECK:STDOUT:   %pack_type.loc8_53 => constants.%pack_type.857476.1
// CHECK:STDOUT:   %pattern_type.loc8_53 => constants.%pattern_type.46a0ba.1
// CHECK:STDOUT:   %u.param_patt.loc8_53.2 => constants.%u.param_patt.6d1
// CHECK:STDOUT:   %u.patt.loc8_53.2 => constants.%u.patt.8e4120.2
// CHECK:STDOUT:   %.loc8_36.2 => constants.%.2cca4e.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ForwardTuple(constants.%arity, constants.%T.117) {
// CHECK:STDOUT:   %arity.patt.loc10_17.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc10_17.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc10_27 => constants.%pack_type.3c7
// CHECK:STDOUT:   %pattern_type.loc10_27 => constants.%pattern_type.f1e
// CHECK:STDOUT:   %T.patt.loc10_27.2 => constants.%T.patt.7af
// CHECK:STDOUT:   %T.loc10_27.1 => constants.%T.117
// CHECK:STDOUT:   %.loc10_17.2 => constants.%.aca
// CHECK:STDOUT:   %.loc10_63.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc10_63.2 => constants.%.af6
// CHECK:STDOUT:   %tuple.type.loc10_69.1 => constants.%tuple.type.637
// CHECK:STDOUT:   %tuple => constants.%tuple.fe9
// CHECK:STDOUT:   %pack_type.loc10_69 => constants.%pack_type.82c
// CHECK:STDOUT:   %tuple.type.loc10_69.2 => constants.%tuple.type.fa8
// CHECK:STDOUT:   %pattern_type.loc10_56 => constants.%pattern_type.6df
// CHECK:STDOUT:   %t.param_patt.loc10_56.2 => constants.%t.param_patt.006
// CHECK:STDOUT:   %t.patt.loc10_56.2 => constants.%t.patt.e3a
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ForwardPack(constants.%arity, constants.%T.117) {
// CHECK:STDOUT:   %arity.patt.loc16_16.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc16_16.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc16_26 => constants.%pack_type.3c7
// CHECK:STDOUT:   %pattern_type.loc16_26 => constants.%pattern_type.f1e
// CHECK:STDOUT:   %T.patt.loc16_26.2 => constants.%T.patt.7af
// CHECK:STDOUT:   %T.loc16_26.1 => constants.%T.117
// CHECK:STDOUT:   %.loc16_16.2 => constants.%.aca
// CHECK:STDOUT:   %.loc16_66.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc16_66.2 => constants.%.af6
// CHECK:STDOUT:   %as_type.loc16_66.1 => constants.%as_type.ab0
// CHECK:STDOUT:   %pack_type.loc16_64 => constants.%pack_type.82c
// CHECK:STDOUT:   %pattern_type.loc16_64 => constants.%pattern_type.7be
// CHECK:STDOUT:   %x.param_patt.loc16_64.2 => constants.%x.param_patt.a9b
// CHECK:STDOUT:   %x.patt.loc16_64.2 => constants.%x.patt.346
// CHECK:STDOUT:   %.loc16_54.2 => constants.%.888
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TakePack(constants.%arity, constants.%.137) {
// CHECK:STDOUT:   %arity.patt.loc8_13.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc8_13.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc8_23 => constants.%pack_type.508
// CHECK:STDOUT:   %pattern_type.loc8_23 => constants.%pattern_type.2d2
// CHECK:STDOUT:   %U.patt.loc8_23.2 => constants.%U.patt.a54
// CHECK:STDOUT:   %U.loc8_23.1 => constants.%.137
// CHECK:STDOUT:   %.loc8_13.2 => constants.%.8c2e83.1
// CHECK:STDOUT:   %.loc8_55.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc8_55.2 => constants.%Copy.facet.2b9
// CHECK:STDOUT:   %as_type.loc8_55.1 => constants.%as_type.ab0
// CHECK:STDOUT:   %pack_type.loc8_53 => constants.%pack_type.82c
// CHECK:STDOUT:   %pattern_type.loc8_53 => constants.%pattern_type.7be
// CHECK:STDOUT:   %u.param_patt.loc8_53.2 => constants.%u.param_patt.d2d
// CHECK:STDOUT:   %u.patt.loc8_53.2 => constants.%u.patt.d8f
// CHECK:STDOUT:   %.loc8_36.2 => constants.%.88b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%require_complete.344
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ForwardTuple(constants.%int_2.ecc, constants.%.a58) {
// CHECK:STDOUT:   %arity.patt.loc10_17.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc10_17.1 => constants.%int_2.ecc
// CHECK:STDOUT:   %pack_type.loc10_27 => constants.%pack_type.c46
// CHECK:STDOUT:   %pattern_type.loc10_27 => constants.%pattern_type.f86
// CHECK:STDOUT:   %T.patt.loc10_27.2 => constants.%T.patt.e63
// CHECK:STDOUT:   %T.loc10_27.1 => constants.%.a58
// CHECK:STDOUT:   %.loc10_17.2 => constants.%.c4a
// CHECK:STDOUT:   %.loc10_63.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc10_63.2 => constants.%.399
// CHECK:STDOUT:   %tuple.type.loc10_69.1 => constants.%tuple.type.ac5
// CHECK:STDOUT:   %tuple => constants.%tuple.c15
// CHECK:STDOUT:   %pack_type.loc10_69 => constants.%pack_type.49c
// CHECK:STDOUT:   %tuple.type.loc10_69.2 => constants.%tuple.type.2e0
// CHECK:STDOUT:   %pattern_type.loc10_56 => constants.%pattern_type.e6a
// CHECK:STDOUT:   %t.param_patt.loc10_56.2 => constants.%t.param_patt.a08
// CHECK:STDOUT:   %t.patt.loc10_56.2 => constants.%t.patt.15b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc10 => constants.%complete_type.7cb
// CHECK:STDOUT:   %pack_type.loc11 => constants.%pack_type.6fe
// CHECK:STDOUT:   %require_complete.loc11 => constants.%complete_type.820
// CHECK:STDOUT:   %as_type => constants.%as_type.f50
// CHECK:STDOUT:   %Copy.lookup_impl_witness.loc11 => constants.%Copy.lookup_impl_witness.884
// CHECK:STDOUT:   %Copy.facet.loc11 => constants.%Copy.facet.b3b
// CHECK:STDOUT:   %.loc11_14.3 => constants.%.f3f3
// CHECK:STDOUT:   %TakeTuple.specific_fn.loc11_3.2 => constants.%TakeTuple.specific_fn.716
// CHECK:STDOUT:   %pack_type.loc12 => constants.%pack_type.b7f
// CHECK:STDOUT:   %require_complete.loc12 => constants.%complete_type.68a
// CHECK:STDOUT:   %.loc12_14.3 => constants.%.c87
// CHECK:STDOUT:   %TakeTypes.specific_fn.loc12_3.2 => constants.%TakeTypes.specific_fn.7d9
// CHECK:STDOUT:   %Copy.lookup_impl_witness.loc13 => constants.%Copy.impl_witness.ae7
// CHECK:STDOUT:   %Copy.facet.loc13_12.3 => constants.%Copy.facet.ad9
// CHECK:STDOUT:   %TakeOne.specific_fn.loc13_3.2 => constants.%TakeOne.specific_fn.8da
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ForwardPack(constants.%int_2.ecc, constants.%.a58) {
// CHECK:STDOUT:   %arity.patt.loc16_16.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc16_16.1 => constants.%int_2.ecc
// CHECK:STDOUT:   %pack_type.loc16_26 => constants.%pack_type.c46
// CHECK:STDOUT:   %pattern_type.loc16_26 => constants.%pattern_type.f86
// CHECK:STDOUT:   %T.patt.loc16_26.2 => constants.%T.patt.e63
// CHECK:STDOUT:   %T.loc16_26.1 => constants.%.a58
// CHECK:STDOUT:   %.loc16_16.2 => constants.%.c4a
// CHECK:STDOUT:   %.loc16_66.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc16_66.2 => constants.%.399
// CHECK:STDOUT:   %as_type.loc16_66.1 => constants.%as_type.f50
// CHECK:STDOUT:   %pack_type.loc16_64 => constants.%pack_type.49c
// CHECK:STDOUT:   %pattern_type.loc16_64 => constants.%pattern_type.9e4
// CHECK:STDOUT:   %x.param_patt.loc16_64.2 => constants.%x.param_patt.5b4
// CHECK:STDOUT:   %x.patt.loc16_64.2 => constants.%x.patt.129
// CHECK:STDOUT:   %.loc16_54.2 => constants.%.015
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc16 => constants.%complete_type.daa
// CHECK:STDOUT:   %pack_type.loc17 => constants.%pack_type.6fe
// CHECK:STDOUT:   %require_complete.loc17 => constants.%complete_type.820
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.lookup_impl_witness.884
// CHECK:STDOUT:   %Copy.facet => constants.%Copy.facet.b3b
// CHECK:STDOUT:   %.loc17_22.3 => constants.%.f3f3
// CHECK:STDOUT:   %TakePack.specific_fn.loc17_3.2 => constants.%TakePack.specific_fn.b61
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TakePack(constants.%int_2.ecc, constants.%.f3f3) {
// CHECK:STDOUT:   %arity.patt.loc8_13.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc8_13.1 => constants.%int_2.ecc
// CHECK:STDOUT:   %pack_type.loc8_23 => constants.%pack_type.6fe
// CHECK:STDOUT:   %pattern_type.loc8_23 => constants.%pattern_type.a57
// CHECK:STDOUT:   %U.patt.loc8_23.2 => constants.%U.patt.592
// CHECK:STDOUT:   %U.loc8_23.1 => constants.%.f3f3
// CHECK:STDOUT:   %.loc8_13.2 => constants.%.6b5b3a.1
// CHECK:STDOUT:   %.loc8_55.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc8_55.2 => constants.%.6c4
// CHECK:STDOUT:   %as_type.loc8_55.1 => constants.%as_type.67a
// CHECK:STDOUT:   %pack_type.loc8_53 => constants.%pack_type.eb4
// CHECK:STDOUT:   %pattern_type.loc8_53 => constants.%pattern_type.017
// CHECK:STDOUT:   %u.param_patt.loc8_53.2 => constants.%u.param_patt.d20
// CHECK:STDOUT:   %u.patt.loc8_53.2 => constants.%u.patt.2a7
// CHECK:STDOUT:   %.loc8_36.2 => constants.%.cde
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.365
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
// CHECK:STDOUT:   %tuple.type.315: type = tuple_type (type, type) [concrete]
// CHECK:STDOUT:   %tuple.11f: %tuple.type.315 = tuple_value (%i32, bool) [concrete]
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
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %pack_type.3c7: type = pack_type %facet_type.130, %arity [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %As.type.116: type = generic_interface_type @As [concrete]
// CHECK:STDOUT:   %As.generic: %As.type.116 = struct_value () [concrete]
// CHECK:STDOUT:   %As.type.f78: type = facet_type <@As, @As(%i32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.1b5: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.ec1(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.8e1: %Core.IntLiteral.as.As.impl.Convert.type.1b5 = struct_value () [symbolic]
// CHECK:STDOUT:   %As.impl_witness.020: <witness> = impl_witness imports.%As.impl_witness_table.e55, @Core.IntLiteral.as.As.impl.ec1(%int_32) [concrete]
// CHECK:STDOUT:   %As.facet: %As.type.f78 = facet_value Core.IntLiteral, (%As.impl_witness.020) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.a3a: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%i32, %As.facet) [concrete]
// CHECK:STDOUT:   %.bbe: type = fn_type_with_self_type %As.WithSelf.Convert.type.a3a, %As.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.5e0: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.ec1(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.b77: %Core.IntLiteral.as.As.impl.Convert.type.5e0 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.As.impl.Convert.b77 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.As.impl.Convert.b77, @Core.IntLiteral.as.As.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %tuple.afa: %tuple.type.2e0 = tuple_value (%int_1.68a, %true) [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.b7f: type = pack_type type, %int_2 [concrete]
// CHECK:STDOUT:   %.c87: %pack_type.b7f = pack_value (%i32, bool) [concrete]
// CHECK:STDOUT:   %pack_type.c46: type = pack_type %facet_type.130, %int_2 [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc7_28.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.57f: %facet_type.130 = facet_value %i32, (%custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc7_28.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b4b: %SubobjectDestroy.type = facet_value bool, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.198: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b4b) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.9c1: <witness> = impl_witness imports.%Copy.impl_witness_table.296 [concrete]
// CHECK:STDOUT:   %facet_value.6de: %facet_type.130 = facet_value bool, (%custom_witness.b80ef6.3, %DestroyImpl.impl_witness.198, %Copy.impl_witness.9c1) [concrete]
// CHECK:STDOUT:   %.2d8: %pack_type.c46 = pack_value (%facet_value.57f, %facet_value.6de) [concrete]
// CHECK:STDOUT:   %F.specific_fn.c98: <specific function> = specific_function %F, @F(%int_2, %.2d8) [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %BitAndWith.type.a06: type = generic_interface_type @BitAndWith [concrete]
// CHECK:STDOUT:   %BitAndWith.generic: %BitAndWith.type.a06 = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndWith.type.968: type = facet_type <@BitAndWith, @BitAndWith(type)> [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness: <witness> = impl_witness imports.%BitAndWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %BitAndWith.facet: %BitAndWith.type.968 = facet_value type, (%BitAndWith.impl_witness) [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.d49: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(type, %BitAndWith.facet) [concrete]
// CHECK:STDOUT:   %.c76: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.d49, %BitAndWith.facet [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.type: type = fn_type @type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op: %type.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound.cb6: <bound method> = bound_method %Copy.type, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %Eq.type: type = facet_type <@Eq> [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound.fb0: <bound method> = bound_method %facet_type.130, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type.4ad: type = facet_type <@Copy & @Destroy & @Eq> [concrete]
// CHECK:STDOUT:   %pack_type.9a4: type = pack_type %facet_type.4ad, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.b0d: type = pattern_type %pack_type.9a4 [symbolic]
// CHECK:STDOUT:   %T.patt.ca3: %pattern_type.b0d = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.a09: %pack_type.9a4 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.eff: %pattern_type.b0d = pack_expansion_pattern %T.patt.ca3, %arity.patt [symbolic]
// CHECK:STDOUT:   %.668: %facet_type.4ad = pack_element %T.a09, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.78b: type = tuple_type (%pack_type.9a4) [symbolic]
// CHECK:STDOUT:   %tuple.f4c: %tuple.type.78b = tuple_value (%T.a09) [symbolic]
// CHECK:STDOUT:   %pack_type.5da: type = pack_type %T.a09, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.421: type = tuple_type (%pack_type.5da) [symbolic]
// CHECK:STDOUT:   %pattern_type.b64: type = pattern_type %tuple.type.421 [symbolic]
// CHECK:STDOUT:   %t.param_patt.f1f: %pattern_type.b64 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt.958: %pattern_type.b64 = wrapper_binding_pattern t, %t.param_patt.f1f [symbolic]
// CHECK:STDOUT:   %.8b5: Core.Form = init_form %tuple.type.421 [symbolic]
// CHECK:STDOUT:   %return.param_patt.49a: %pattern_type.b64 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.92b: %pattern_type.b64 = return_slot_pattern %return.param_patt.49a, %tuple.type.421 [symbolic]
// CHECK:STDOUT:   %Generic.type: type = fn_type @Generic [concrete]
// CHECK:STDOUT:   %Generic: %Generic.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.fba: <witness> = require_complete_type %tuple.type.421 [symbolic]
// CHECK:STDOUT:   %require_complete.0c8: <witness> = require_complete_type %pack_type.3c7 [symbolic]
// CHECK:STDOUT:   %as_type.cc5: type = facet_access_type %.668 [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %.668, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %.668, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.324: <witness> = lookup_impl_witness %.668, @Copy [symbolic]
// CHECK:STDOUT:   %facet_value.547: %facet_type.130 = facet_value %as_type.cc5, (%SubobjectDestroy.lookup_impl_witness, %DestroyImpl.lookup_impl_witness, %Copy.lookup_impl_witness.324) [symbolic]
// CHECK:STDOUT:   %.9e5: %pack_type.3c7 = pack_facet_value %T.a09 [symbolic]
// CHECK:STDOUT:   %F.specific_fn.17b: <specific function> = specific_function %F, @F(%arity, %.9e5) [symbolic]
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
// CHECK:STDOUT:   %Core.import_ref.4bf: @Core.IntLiteral.as.As.impl.ec1.%Core.IntLiteral.as.As.impl.Convert.type (%Core.IntLiteral.as.As.impl.Convert.type.1b5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.As.impl.ec1.%Core.IntLiteral.as.As.impl.Convert (constants.%Core.IntLiteral.as.As.impl.Convert.8e1)]
// CHECK:STDOUT:   %As.impl_witness_table.e55 = impl_witness_table (%Core.import_ref.4bf), @Core.IntLiteral.as.As.impl.ec1 [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.9c3475.1: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.296 = impl_witness_table (%Core.import_ref.9c3475.1), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.BitAndWith: %BitAndWith.type.a06 = import_ref Core//prelude/operators/bitwise, BitAndWith, loaded [concrete = constants.%BitAndWith.generic]
// CHECK:STDOUT:   %Core.import_ref.992 = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9c3475.2: %type.as.BitAndWith.impl.Op.type = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table = impl_witness_table (%Core.import_ref.992, %Core.import_ref.9c3475.2), @type.as.BitAndWith.impl [concrete]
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
// CHECK:STDOUT:     %.loc6_28.2: %tuple.type.315 = tuple_literal (%i32.loc6, %.loc6_24) [concrete = constants.%tuple.11f]
// CHECK:STDOUT:     %.loc6_28.3: type = converted %.loc6_28.2, constants.%tuple.type.2e0 [concrete = constants.%tuple.type.2e0]
// CHECK:STDOUT:     %.loc6_28.4: Core.Form = init_form %.loc6_28.3 [concrete = constants.%.25c]
// CHECK:STDOUT:     %return.param: ref %tuple.type.2e0 = out_param call_param0
// CHECK:STDOUT:     %return: ref %tuple.type.2e0 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Generic.decl: %Generic.type = fn_decl @Generic [concrete = constants.%Generic] {
// CHECK:STDOUT:     %arity.patt.loc10_12.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc10_12.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc10_22.1: @Generic.%pattern_type.loc10_22 (%pattern_type.b0d) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc10_22.2 (constants.%T.patt.ca3)]
// CHECK:STDOUT:     %.loc10_12.1: @Generic.%pattern_type.loc10_22 (%pattern_type.b0d) = pack_expansion_pattern %T.patt.loc10_22.1, %arity.patt.loc10_12.1 [symbolic = %.loc10_12.2 (constants.%.eff)]
// CHECK:STDOUT:     %t.param_patt.loc10_61.1: @Generic.%pattern_type.loc10_61 (%pattern_type.b64) = value_param_pattern [symbolic = %t.param_patt.loc10_61.2 (constants.%t.param_patt.f1f)]
// CHECK:STDOUT:     %t.patt.loc10_61.1: @Generic.%pattern_type.loc10_61 (%pattern_type.b64) = wrapper_binding_pattern t, %t.param_patt.loc10_61.1 [symbolic = %t.patt.loc10_61.2 (constants.%t.patt.958)]
// CHECK:STDOUT:     %return.param_patt.loc11_19.1: @Generic.%pattern_type.loc10_61 (%pattern_type.b64) = out_param_pattern [symbolic = %return.param_patt.loc11_19.2 (constants.%return.param_patt.49a)]
// CHECK:STDOUT:     %return.patt.loc11_5.1: @Generic.%pattern_type.loc10_61 (%pattern_type.b64) = return_slot_pattern %return.param_patt.loc11_19.1, %.loc11_19.4 [symbolic = %return.patt.loc11_5.2 (constants.%return.patt.92b)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc11_19.3: @Generic.%tuple.type.loc10_74.1 (%tuple.type.78b) = tuple_literal (constants.%T.a09) [symbolic = %tuple (constants.%tuple.f4c)]
// CHECK:STDOUT:     %.loc11_19.4: type = converted %.loc11_19.3, constants.%tuple.type.421 [symbolic = %tuple.type.loc10_74.2 (constants.%tuple.type.421)]
// CHECK:STDOUT:     %.loc11_19.5: Core.Form = init_form %.loc11_19.4 [symbolic = %.loc11_19.2 (constants.%.8b5)]
// CHECK:STDOUT:     %arity.loc10_12.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc10_12.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc10_49.1: type = splice_block %.loc10_49.3 [concrete = constants.%facet_type.4ad] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref.loc10_24: <namespace> = name_ref Core, imports.%Core.048aa3.1 [concrete = imports.%Core.048aa3.1]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:       %Core.ref.loc10_36: <namespace> = name_ref Core, imports.%Core.048aa3.1 [concrete = imports.%Core.048aa3.1]
// CHECK:STDOUT:       %Destroy.ref: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:       %impl.elem1.loc10_34: %.c76 = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method.loc10_34: <bound method> = bound_method %Copy.ref, %impl.elem1.loc10_34 [concrete = constants.%type.as.BitAndWith.impl.Op.bound.cb6]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call.loc10_34: init type = call %bound_method.loc10_34(%Copy.ref, %Destroy.ref) [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %Core.ref.loc10_51: <namespace> = name_ref Core, imports.%Core.048aa3.1 [concrete = imports.%Core.048aa3.1]
// CHECK:STDOUT:       %Eq.ref: type = name_ref Eq, imports.%Core.Eq [concrete = constants.%Eq.type]
// CHECK:STDOUT:       %impl.elem1.loc10_49: %.c76 = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method.loc10_49: <bound method> = bound_method %type.as.BitAndWith.impl.Op.call.loc10_34, %impl.elem1.loc10_49 [concrete = constants.%type.as.BitAndWith.impl.Op.bound.fb0]
// CHECK:STDOUT:       %.loc10_34.1: type = value_of_initializer %type.as.BitAndWith.impl.Op.call.loc10_34 [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc10_34.2: type = converted %type.as.BitAndWith.impl.Op.call.loc10_34, %.loc10_34.1 [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call.loc10_49: init type = call %bound_method.loc10_49(%.loc10_34.2, %Eq.ref) [concrete = constants.%facet_type.4ad]
// CHECK:STDOUT:       %.loc10_49.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call.loc10_49 [concrete = constants.%facet_type.4ad]
// CHECK:STDOUT:       %.loc10_49.3: type = converted %type.as.BitAndWith.impl.Op.call.loc10_49, %.loc10_49.2 [concrete = constants.%facet_type.4ad]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc10_22.2: @Generic.%pack_type.loc10_22 (%pack_type.9a4) = symbolic_binding T, 1 [symbolic = %T.loc10_22.1 (constants.%T.a09)]
// CHECK:STDOUT:     %t.param: @Generic.%tuple.type.loc10_74.2 (%tuple.type.421) = value_param call_param0
// CHECK:STDOUT:     %.loc10_74.1: type = splice_block %.loc10_74.3 [symbolic = %tuple.type.loc10_74.2 (constants.%tuple.type.421)] {
// CHECK:STDOUT:       %.loc10_74.2: @Generic.%tuple.type.loc10_74.1 (%tuple.type.78b) = tuple_literal (constants.%T.a09) [symbolic = %tuple (constants.%tuple.f4c)]
// CHECK:STDOUT:       %.loc10_74.3: type = converted %.loc10_74.2, constants.%tuple.type.421 [symbolic = %tuple.type.loc10_74.2 (constants.%tuple.type.421)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %t: @Generic.%tuple.type.loc10_74.2 (%tuple.type.421) = wrapper_binding t, %t.param
// CHECK:STDOUT:     %return.param: ref @Generic.%tuple.type.loc10_74.2 (%tuple.type.421) = out_param call_param1
// CHECK:STDOUT:     %return: ref @Generic.%tuple.type.loc10_74.2 (%tuple.type.421) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Concrete() -> out %return.param: %tuple.type.2e0 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %F.type = name_ref F, imports.%Main.F [concrete = constants.%F]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %i32.loc7: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %impl.elem0: %.bbe = impl_witness_access constants.%As.impl_witness.020, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.b77]
// CHECK:STDOUT:   %bound_method.loc7_15.1: <bound method> = bound_method %int_1, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.As.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_15.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call: init %i32 = call %bound_method.loc7_15.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc7_15.1: %i32 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc7_15.2: %i32 = converted %int_1, %.loc7_15.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %.loc7_27.1: %tuple.type.2e0 = tuple_literal (%.loc7_15.2, %true) [concrete = constants.%tuple.afa]
// CHECK:STDOUT:   %int_2.loc7_28.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc7_28.1: %pack_type.b7f = pack_value (constants.%i32, bool) [concrete = constants.%.c87]
// CHECK:STDOUT:   %int_2.loc7_28.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc7_28.2: %pack_type.b7f = pack_value (constants.%i32, bool) [concrete = constants.%.c87]
// CHECK:STDOUT:   %facet_value.loc7_28.1: %facet_type.130 = facet_value constants.%i32, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%Copy.impl_witness.a09) [concrete = constants.%facet_value.57f]
// CHECK:STDOUT:   %.loc7_28.3: %facet_type.130 = converted constants.%i32, %facet_value.loc7_28.1 [concrete = constants.%facet_value.57f]
// CHECK:STDOUT:   %facet_value.loc7_28.2: %facet_type.130 = facet_value bool, (constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.198, constants.%Copy.impl_witness.9c1) [concrete = constants.%facet_value.6de]
// CHECK:STDOUT:   %.loc7_28.4: %facet_type.130 = converted bool, %facet_value.loc7_28.2 [concrete = constants.%facet_value.6de]
// CHECK:STDOUT:   %.loc7_28.5: %pack_type.c46 = pack_value (%.loc7_28.3, %.loc7_28.4) [concrete = constants.%.2d8]
// CHECK:STDOUT:   %.loc7_28.6: %pack_type.c46 = converted constants.%.c87, %.loc7_28.5 [concrete = constants.%.2d8]
// CHECK:STDOUT:   %F.specific_fn: <specific function> = specific_function %F.ref, @F(constants.%int_2, constants.%.2d8) [concrete = constants.%F.specific_fn.c98]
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
// CHECK:STDOUT: generic fn @Generic(%arity.loc10_12.2: Core.IntLiteral, %T.loc10_22.2: @Generic.%pack_type.loc10_22 (%pack_type.9a4)) {
// CHECK:STDOUT:   %arity.patt.loc10_12.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc10_12.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc10_12.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc10_12.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc10_22: type = pack_type constants.%facet_type.4ad, %arity.loc10_12.1 [symbolic = %pack_type.loc10_22 (constants.%pack_type.9a4)]
// CHECK:STDOUT:   %pattern_type.loc10_22: type = pattern_type %pack_type.loc10_22 [symbolic = %pattern_type.loc10_22 (constants.%pattern_type.b0d)]
// CHECK:STDOUT:   %T.patt.loc10_22.2: @Generic.%pattern_type.loc10_22 (%pattern_type.b0d) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc10_22.2 (constants.%T.patt.ca3)]
// CHECK:STDOUT:   %T.loc10_22.1: @Generic.%pack_type.loc10_22 (%pack_type.9a4) = symbolic_binding T, 1 [symbolic = %T.loc10_22.1 (constants.%T.a09)]
// CHECK:STDOUT:   %.loc10_12.2: @Generic.%pattern_type.loc10_22 (%pattern_type.b0d) = pack_expansion_pattern %T.patt.loc10_22.2, %arity.patt.loc10_12.2 [symbolic = %.loc10_12.2 (constants.%.eff)]
// CHECK:STDOUT:   %.loc10_68.1: Core.IntLiteral = pack_index [symbolic = %.loc10_68.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc10_68.2: %facet_type.4ad = pack_element %T.loc10_22.1, %.loc10_68.1 [symbolic = %.loc10_68.2 (constants.%.668)]
// CHECK:STDOUT:   %tuple.type.loc10_74.1: type = tuple_type (%pack_type.loc10_22) [symbolic = %tuple.type.loc10_74.1 (constants.%tuple.type.78b)]
// CHECK:STDOUT:   %tuple: @Generic.%tuple.type.loc10_74.1 (%tuple.type.78b) = tuple_value (%T.loc10_22.1) [symbolic = %tuple (constants.%tuple.f4c)]
// CHECK:STDOUT:   %pack_type.loc10_74: type = pack_type %T.loc10_22.1, %arity.loc10_12.1 [symbolic = %pack_type.loc10_74 (constants.%pack_type.5da)]
// CHECK:STDOUT:   %tuple.type.loc10_74.2: type = tuple_type (%pack_type.loc10_74) [symbolic = %tuple.type.loc10_74.2 (constants.%tuple.type.421)]
// CHECK:STDOUT:   %pattern_type.loc10_61: type = pattern_type %tuple.type.loc10_74.2 [symbolic = %pattern_type.loc10_61 (constants.%pattern_type.b64)]
// CHECK:STDOUT:   %t.param_patt.loc10_61.2: @Generic.%pattern_type.loc10_61 (%pattern_type.b64) = value_param_pattern [symbolic = %t.param_patt.loc10_61.2 (constants.%t.param_patt.f1f)]
// CHECK:STDOUT:   %t.patt.loc10_61.2: @Generic.%pattern_type.loc10_61 (%pattern_type.b64) = wrapper_binding_pattern t, %t.param_patt.loc10_61.2 [symbolic = %t.patt.loc10_61.2 (constants.%t.patt.958)]
// CHECK:STDOUT:   %.loc11_19.2: Core.Form = init_form %tuple.type.loc10_74.2 [symbolic = %.loc11_19.2 (constants.%.8b5)]
// CHECK:STDOUT:   %return.param_patt.loc11_19.2: @Generic.%pattern_type.loc10_61 (%pattern_type.b64) = out_param_pattern [symbolic = %return.param_patt.loc11_19.2 (constants.%return.param_patt.49a)]
// CHECK:STDOUT:   %return.patt.loc11_5.2: @Generic.%pattern_type.loc10_61 (%pattern_type.b64) = return_slot_pattern %return.param_patt.loc11_19.2, %tuple.type.loc10_74.2 [symbolic = %return.patt.loc11_5.2 (constants.%return.patt.92b)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc10: <witness> = require_complete_type %tuple.type.loc10_74.2 [symbolic = %require_complete.loc10 (constants.%require_complete.fba)]
// CHECK:STDOUT:   %pack_type.loc12: type = pack_type constants.%facet_type.130, %arity.loc10_12.1 [symbolic = %pack_type.loc12 (constants.%pack_type.3c7)]
// CHECK:STDOUT:   %require_complete.loc12: <witness> = require_complete_type %pack_type.loc12 [symbolic = %require_complete.loc12 (constants.%require_complete.0c8)]
// CHECK:STDOUT:   %as_type: type = facet_access_type %.loc10_68.2 [symbolic = %as_type (constants.%as_type.cc5)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %.loc10_68.2, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %.loc10_68.2, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %.loc10_68.2, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.324)]
// CHECK:STDOUT:   %facet_value: %facet_type.130 = facet_value %as_type, (%SubobjectDestroy.lookup_impl_witness, %DestroyImpl.lookup_impl_witness, %Copy.lookup_impl_witness) [symbolic = %facet_value (constants.%facet_value.547)]
// CHECK:STDOUT:   %.loc12_13.3: @Generic.%pack_type.loc12 (%pack_type.3c7) = pack_facet_value %T.loc10_22.1 [symbolic = %.loc12_13.3 (constants.%.9e5)]
// CHECK:STDOUT:   %F.specific_fn.loc12_10.2: <specific function> = specific_function constants.%F, @F(%arity.loc10_12.1, %.loc12_13.3) [symbolic = %F.specific_fn.loc12_10.2 (constants.%F.specific_fn.17b)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @Generic.%tuple.type.loc10_74.2 (%tuple.type.421)) -> out %return.param: @Generic.%tuple.type.loc10_74.2 (%tuple.type.421) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %F.ref: %F.type = name_ref F, imports.%Main.F [concrete = constants.%F]
// CHECK:STDOUT:     %t.ref: @Generic.%tuple.type.loc10_74.2 (%tuple.type.421) = name_ref t, %t
// CHECK:STDOUT:     %.loc12_13.1: @Generic.%pack_type.loc12 (%pack_type.3c7) = pack_facet_value constants.%T.a09 [symbolic = %.loc12_13.3 (constants.%.9e5)]
// CHECK:STDOUT:     %.loc12_13.2: @Generic.%pack_type.loc12 (%pack_type.3c7) = converted constants.%T.a09, %.loc12_13.1 [symbolic = %.loc12_13.3 (constants.%.9e5)]
// CHECK:STDOUT:     %F.specific_fn.loc12_10.1: <specific function> = specific_function %F.ref, @F(constants.%arity, constants.%.9e5) [symbolic = %F.specific_fn.loc12_10.2 (constants.%F.specific_fn.17b)]
// CHECK:STDOUT:     %.loc11_19.1: ref @Generic.%tuple.type.loc10_74.2 (%tuple.type.421) = splice_block %return.param {}
// CHECK:STDOUT:     %F.call: init @Generic.%tuple.type.loc10_74.2 (%tuple.type.421) to %.loc11_19.1 = call %F.specific_fn.loc12_10.1(%t.ref)
// CHECK:STDOUT:     return %F.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Generic(constants.%arity, constants.%T.a09) {
// CHECK:STDOUT:   %arity.patt.loc10_12.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc10_12.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc10_22 => constants.%pack_type.9a4
// CHECK:STDOUT:   %pattern_type.loc10_22 => constants.%pattern_type.b0d
// CHECK:STDOUT:   %T.patt.loc10_22.2 => constants.%T.patt.ca3
// CHECK:STDOUT:   %T.loc10_22.1 => constants.%T.a09
// CHECK:STDOUT:   %.loc10_12.2 => constants.%.eff
// CHECK:STDOUT:   %.loc10_68.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc10_68.2 => constants.%.668
// CHECK:STDOUT:   %tuple.type.loc10_74.1 => constants.%tuple.type.78b
// CHECK:STDOUT:   %tuple => constants.%tuple.f4c
// CHECK:STDOUT:   %pack_type.loc10_74 => constants.%pack_type.5da
// CHECK:STDOUT:   %tuple.type.loc10_74.2 => constants.%tuple.type.421
// CHECK:STDOUT:   %pattern_type.loc10_61 => constants.%pattern_type.b64
// CHECK:STDOUT:   %t.param_patt.loc10_61.2 => constants.%t.param_patt.f1f
// CHECK:STDOUT:   %t.patt.loc10_61.2 => constants.%t.patt.958
// CHECK:STDOUT:   %.loc11_19.2 => constants.%.8b5
// CHECK:STDOUT:   %return.param_patt.loc11_19.2 => constants.%return.param_patt.49a
// CHECK:STDOUT:   %return.patt.loc11_5.2 => constants.%return.patt.92b
// CHECK:STDOUT: }
// CHECK:STDOUT:
