// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/eval/musteval_temporary.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/eval/musteval_temporary.carbon

// --- calls.carbon

library "[[@TEST_NAME]]";

class Item {
  var n: i32;

  musteval fn Address(ref self) -> Item* { return &self; }

  musteval fn Select(ref self, other: Item*, first: bool) -> Item* {
    if (first) { return &self; }
    return other;
  }

  musteval fn Pair(ref self) -> (Item*, i32) { return (&self, 7); }
}

fn Use(unused selected: Item*, unused pair: (Item*, i32)) {}

fn Test() {
  // The temporaries have equal values. Select uses the second object's
  // address, and Pair combines the third object's address with a constant.
  //@dump-sem-ir-begin
  Use(({.n = 5} as Item).Select(({.n = 5} as Item).Address(), false),
      ({.n = 5} as Item).Pair());
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- calls.carbon = $calls
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Item: type = class_type @Item [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %ptr.3c5: type = ptr_type %Item [concrete]
// CHECK:STDOUT:   %Item.Address.type: type = fn_type @Item.Address [concrete]
// CHECK:STDOUT:   %Item.Address: %Item.Address.type = struct_value () [concrete]
// CHECK:STDOUT:   %Item.Select.type: type = fn_type @Item.Select [concrete]
// CHECK:STDOUT:   %Item.Select: %Item.Select.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.ebe: type = tuple_type (%ptr.3c5, %i32) [concrete]
// CHECK:STDOUT:   %Item.Pair.type: type = fn_type @Item.Pair [concrete]
// CHECK:STDOUT:   %Item.Pair: %Item.Pair.type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.n.4d4: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.5fb: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%Item) [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.5e6: %ptr.as.Copy.impl.Op.type.5fb = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %ptr.as.Copy.impl.Op.5e6, @ptr.as.Copy.impl.Op(%Item) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %int_7.a13: %i32 = int_value 7 [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_5.64b: Core.IntLiteral = int_value 5 [concrete]
// CHECK:STDOUT:   %struct_type.n.44a: type = struct_type {.n: Core.IntLiteral} [concrete]
// CHECK:STDOUT:   %struct: %struct_type.n.44a = struct_value (%int_5.64b) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.fad: <bound method> = bound_method %int_5.64b, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %bound_method.bc2: <bound method> = bound_method %int_5.64b, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_5.708: %i32 = int_value 5 [concrete]
// CHECK:STDOUT:   %Item.val: %Item = struct_value (%int_5.708) [concrete]
// CHECK:STDOUT:   %.111: ref %Item = temporary invalid, %Item.val [concrete]
// CHECK:STDOUT:   %Item.Select.bound: <bound method> = bound_method %.111, %Item.Select [concrete]
// CHECK:STDOUT:   %Item.Address.bound: <bound method> = bound_method %.111, %Item.Address [concrete]
// CHECK:STDOUT:   %addr: %ptr.3c5 = addr_of %.111 [concrete]
// CHECK:STDOUT:   %bound_method.3ee: <bound method> = bound_method %addr, %ptr.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %Item.Pair.bound: <bound method> = bound_method %.111, %Item.Pair [concrete]
// CHECK:STDOUT:   %tuple.848: %tuple.type.ebe = tuple_value (%addr, %int_7.a13) [concrete]
// CHECK:STDOUT:   %.45e: ref %tuple.type.ebe = temporary invalid, %tuple.848 [concrete]
// CHECK:STDOUT:   %tuple.elem0.e0b: ref %ptr.3c5 = tuple_access %.45e, element0 [concrete]
// CHECK:STDOUT:   %tuple.elem1.e97: ref %i32 = tuple_access %.45e, element1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Use.ref: %Use.type = name_ref Use, file.%Use.decl [concrete = constants.%Use]
// CHECK:STDOUT:   %int_5.loc23_14: Core.IntLiteral = int_value 5 [concrete = constants.%int_5.64b]
// CHECK:STDOUT:   %.loc23_15.1: %struct_type.n.44a = struct_literal (%int_5.loc23_14) [concrete = constants.%struct]
// CHECK:STDOUT:   %Item.ref.loc23_20: type = name_ref Item, file.%Item.decl [concrete = constants.%Item]
// CHECK:STDOUT:   %impl.elem0.loc23_15: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc23_15.1: <bound method> = bound_method %int_5.loc23_14, %impl.elem0.loc23_15 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.fad]
// CHECK:STDOUT:   %specific_fn.loc23_15: <specific function> = specific_function %impl.elem0.loc23_15, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc23_15.2: <bound method> = bound_method %int_5.loc23_14, %specific_fn.loc23_15 [concrete = constants.%bound_method.bc2]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_15: init %i32 = call %bound_method.loc23_15.2(%int_5.loc23_14) [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc23_15.2: init %i32 = converted %int_5.loc23_14, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_15 [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc23_15.3: ref %Item = temporary_storage
// CHECK:STDOUT:   %.loc23_15.4: ref %i32 = class_element_access %.loc23_15.3, element0
// CHECK:STDOUT:   %.loc23_15.5: init %i32 to %.loc23_15.4 = in_place_init %.loc23_15.2 [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc23_15.6: init %Item to %.loc23_15.3 = class_init (%.loc23_15.5) [concrete = constants.%Item.val]
// CHECK:STDOUT:   %.loc23_17.1: init %Item = converted %.loc23_15.1, %.loc23_15.6 [concrete = constants.%Item.val]
// CHECK:STDOUT:   %Select.ref: %Item.Select.type = name_ref Select, @Item.%Item.Select.decl [concrete = constants.%Item.Select]
// CHECK:STDOUT:   %.loc23_17.2: ref %Item = temporary %.loc23_15.3, %.loc23_17.1 [concrete = constants.%.111]
// CHECK:STDOUT:   %Item.Select.bound: <bound method> = bound_method %.loc23_17.2, %Select.ref [concrete = constants.%Item.Select.bound]
// CHECK:STDOUT:   %int_5.loc23_40: Core.IntLiteral = int_value 5 [concrete = constants.%int_5.64b]
// CHECK:STDOUT:   %.loc23_41.1: %struct_type.n.44a = struct_literal (%int_5.loc23_40) [concrete = constants.%struct]
// CHECK:STDOUT:   %Item.ref.loc23_46: type = name_ref Item, file.%Item.decl [concrete = constants.%Item]
// CHECK:STDOUT:   %impl.elem0.loc23_41: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc23_41.1: <bound method> = bound_method %int_5.loc23_40, %impl.elem0.loc23_41 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.fad]
// CHECK:STDOUT:   %specific_fn.loc23_41: <specific function> = specific_function %impl.elem0.loc23_41, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc23_41.2: <bound method> = bound_method %int_5.loc23_40, %specific_fn.loc23_41 [concrete = constants.%bound_method.bc2]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_41: init %i32 = call %bound_method.loc23_41.2(%int_5.loc23_40) [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc23_41.2: init %i32 = converted %int_5.loc23_40, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_41 [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc23_41.3: ref %Item = temporary_storage
// CHECK:STDOUT:   %.loc23_41.4: ref %i32 = class_element_access %.loc23_41.3, element0
// CHECK:STDOUT:   %.loc23_41.5: init %i32 to %.loc23_41.4 = in_place_init %.loc23_41.2 [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc23_41.6: init %Item to %.loc23_41.3 = class_init (%.loc23_41.5) [concrete = constants.%Item.val]
// CHECK:STDOUT:   %.loc23_43.1: init %Item = converted %.loc23_41.1, %.loc23_41.6 [concrete = constants.%Item.val]
// CHECK:STDOUT:   %Address.ref: %Item.Address.type = name_ref Address, @Item.%Item.Address.decl [concrete = constants.%Item.Address]
// CHECK:STDOUT:   %.loc23_43.2: ref %Item = temporary %.loc23_41.3, %.loc23_43.1 [concrete = constants.%.111]
// CHECK:STDOUT:   %Item.Address.bound: <bound method> = bound_method %.loc23_43.2, %Address.ref [concrete = constants.%Item.Address.bound]
// CHECK:STDOUT:   %.loc23_60.1: init %ptr.3c5 = splice_block %ptr.as.Copy.impl.Op.call.loc23_60 [concrete = constants.%addr] {
// CHECK:STDOUT:     %addr.loc23: %ptr.3c5 = addr_of %.loc23_43.2 [concrete = constants.%addr]
// CHECK:STDOUT:     %bound_method.loc23_60: <bound method> = bound_method %addr.loc23, constants.%ptr.as.Copy.impl.Op.specific_fn [concrete = constants.%bound_method.3ee]
// CHECK:STDOUT:     %ptr.as.Copy.impl.Op.call.loc23_60: init %ptr.3c5 = call %bound_method.loc23_60(%addr.loc23) [concrete = constants.%addr]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   %.loc23_60.2: %ptr.3c5 = value_of_initializer %.loc23_60.1 [concrete = constants.%addr]
// CHECK:STDOUT:   %.loc23_60.3: %ptr.3c5 = converted %.loc23_60.1, %.loc23_60.2 [concrete = constants.%addr]
// CHECK:STDOUT:   %.loc23_68.1: init %ptr.3c5 = splice_block %ptr.as.Copy.impl.Op.call.loc23_68 [concrete = constants.%addr] {
// CHECK:STDOUT:     %bound_method.loc23_68: <bound method> = bound_method %.loc23_60.3, constants.%ptr.as.Copy.impl.Op.specific_fn [concrete = constants.%bound_method.3ee]
// CHECK:STDOUT:     %ptr.as.Copy.impl.Op.call.loc23_68: init %ptr.3c5 = call %bound_method.loc23_68(%.loc23_60.3) [concrete = constants.%addr]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_5.loc24: Core.IntLiteral = int_value 5 [concrete = constants.%int_5.64b]
// CHECK:STDOUT:   %.loc24_15.1: %struct_type.n.44a = struct_literal (%int_5.loc24) [concrete = constants.%struct]
// CHECK:STDOUT:   %Item.ref.loc24: type = name_ref Item, file.%Item.decl [concrete = constants.%Item]
// CHECK:STDOUT:   %impl.elem0.loc24: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc24_15.1: <bound method> = bound_method %int_5.loc24, %impl.elem0.loc24 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.fad]
// CHECK:STDOUT:   %specific_fn.loc24: <specific function> = specific_function %impl.elem0.loc24, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc24_15.2: <bound method> = bound_method %int_5.loc24, %specific_fn.loc24 [concrete = constants.%bound_method.bc2]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24: init %i32 = call %bound_method.loc24_15.2(%int_5.loc24) [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc24_15.2: init %i32 = converted %int_5.loc24, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24 [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc24_15.3: ref %Item = temporary_storage
// CHECK:STDOUT:   %.loc24_15.4: ref %i32 = class_element_access %.loc24_15.3, element0
// CHECK:STDOUT:   %.loc24_15.5: init %i32 to %.loc24_15.4 = in_place_init %.loc24_15.2 [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc24_15.6: init %Item to %.loc24_15.3 = class_init (%.loc24_15.5) [concrete = constants.%Item.val]
// CHECK:STDOUT:   %.loc24_17.1: init %Item = converted %.loc24_15.1, %.loc24_15.6 [concrete = constants.%Item.val]
// CHECK:STDOUT:   %Pair.ref: %Item.Pair.type = name_ref Pair, @Item.%Item.Pair.decl [concrete = constants.%Item.Pair]
// CHECK:STDOUT:   %.loc24_17.2: ref %Item = temporary %.loc24_15.3, %.loc24_17.1 [concrete = constants.%.111]
// CHECK:STDOUT:   %Item.Pair.bound: <bound method> = bound_method %.loc24_17.2, %Pair.ref [concrete = constants.%Item.Pair.bound]
// CHECK:STDOUT:   %.loc24_31.1: ref %tuple.type.ebe = temporary_storage
// CHECK:STDOUT:   %.loc24_31.2: init %tuple.type.ebe = splice_block %.loc24_31.9 [concrete = constants.%tuple.848] {
// CHECK:STDOUT:     %addr.loc24: %ptr.3c5 = addr_of %.loc24_17.2 [concrete = constants.%addr]
// CHECK:STDOUT:     %bound_method.loc24_31: <bound method> = bound_method %addr.loc24, constants.%ptr.as.Copy.impl.Op.specific_fn [concrete = constants.%bound_method.3ee]
// CHECK:STDOUT:     %ptr.as.Copy.impl.Op.call.loc24: init %ptr.3c5 = call %bound_method.loc24_31(%addr.loc24) [concrete = constants.%addr]
// CHECK:STDOUT:     %tuple.elem0.loc24_31.2: ref %ptr.3c5 = tuple_access %.loc24_31.1, element0
// CHECK:STDOUT:     %.loc24_31.7: init %ptr.3c5 to %tuple.elem0.loc24_31.2 = in_place_init %ptr.as.Copy.impl.Op.call.loc24 [concrete = constants.%addr]
// CHECK:STDOUT:     %tuple.elem1.loc24_31.2: ref %i32 = tuple_access %.loc24_31.1, element1
// CHECK:STDOUT:     %.loc24_31.8: init %i32 to %tuple.elem1.loc24_31.2 = in_place_init constants.%int_7.a13 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:     %.loc24_31.9: init %tuple.type.ebe to %.loc24_31.1 = tuple_init (%.loc24_31.7, %.loc24_31.8) [concrete = constants.%tuple.848]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc23_68.2: %ptr.3c5 = value_of_initializer %.loc23_68.1 [concrete = constants.%addr]
// CHECK:STDOUT:   %.loc23_68.3: %ptr.3c5 = converted %.loc23_68.1, %.loc23_68.2 [concrete = constants.%addr]
// CHECK:STDOUT:   %.loc24_31.3: ref %tuple.type.ebe = temporary %.loc24_31.1, %.loc24_31.2 [concrete = constants.%.45e]
// CHECK:STDOUT:   %tuple.elem0.loc24_31.1: ref %ptr.3c5 = tuple_access %.loc24_31.3, element0 [concrete = constants.%tuple.elem0.e0b]
// CHECK:STDOUT:   %.loc24_31.4: %ptr.3c5 = acquire_value %tuple.elem0.loc24_31.1 [concrete = constants.%addr]
// CHECK:STDOUT:   %tuple.elem1.loc24_31.1: ref %i32 = tuple_access %.loc24_31.3, element1 [concrete = constants.%tuple.elem1.e97]
// CHECK:STDOUT:   %.loc24_31.5: %i32 = acquire_value %tuple.elem1.loc24_31.1 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %tuple: %tuple.type.ebe = tuple_value (%.loc24_31.4, %.loc24_31.5) [concrete = constants.%tuple.848]
// CHECK:STDOUT:   %.loc24_31.6: %tuple.type.ebe = converted %.loc24_31.2, %tuple [concrete = constants.%tuple.848]
// CHECK:STDOUT:   %Use.call: init %empty_tuple.type = call %Use.ref(%.loc23_68.3, %.loc24_31.6)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_31.1(%self.param: ref %ptr.3c5) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_31.2(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_31.3(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_31.4(%self.param: ref %tuple.type.ebe) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_17.1(%self.param: ref %struct_type.n.4d4) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_17.2(%self.param: ref %Item) = "no_op";
// CHECK:STDOUT:
