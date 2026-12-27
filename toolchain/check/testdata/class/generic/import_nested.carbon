// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/generic/import_nested.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/generic/import_nested.carbon

// A class with parameters nested in another generic class. Its type has the
// enclosing class's specific, which belongs to the enclosing generic, so the
// import must not take it for a specific of the nested class's own generic.
// Each level has a different argument, so the specifics show their order.

// --- lib.carbon

library "[[@TEST_NAME]]";

class Outer(T: type) {
  class Inner(U: type) {
    fn Second(a: T*, b: U*) -> (T*, U*);
  }
}

fn Outer(T: type).Inner(U: type).Second(a: T*, b: U*) -> (T*, U*) {
  return (a, b);
}

class Deep(A: type) {
  class Mid(B: type) {
    class Leaf(C: type) {
      fn Get(c: C*) -> C* { return c; }
    }
  }
}

// --- use.carbon

library "[[@TEST_NAME]]";

import library "lib";

fn F(n: i32*, m: bool*) -> bool* {
  //@dump-sem-ir-begin
  return Outer(i32).Inner(bool).Second(n, m).1;
  //@dump-sem-ir-end
}

fn G(n: bool*) -> bool* {
  //@dump-sem-ir-begin
  return Deep(i32).Mid(i64).Leaf(bool).Get(n);
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- use.carbon = $use
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %ptr.bb2: type = ptr_type bool [concrete]
// CHECK:STDOUT:   %Outer.type: type = parameterized_class_name_type @Outer [concrete]
// CHECK:STDOUT:   %Outer.generic: %Outer.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Inner.type.19b: type = parameterized_class_name_type @Inner, @Outer(%T.67d) [symbolic]
// CHECK:STDOUT:   %Inner.generic.282: %Inner.type.19b = struct_value () [symbolic]
// CHECK:STDOUT:   %U.091: type = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Inner.Second.type.234: type = fn_type @Inner.Second, @Inner(%T.67d, %U.091) [symbolic]
// CHECK:STDOUT:   %Inner.Second.618: %Inner.Second.type.234 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Outer.7d3: type = class_type @Outer, @Outer(%i32) [concrete]
// CHECK:STDOUT:   %Inner.type.719: type = parameterized_class_name_type @Inner, @Outer(%i32) [concrete]
// CHECK:STDOUT:   %Inner.generic.834: %Inner.type.719 = struct_value () [concrete]
// CHECK:STDOUT:   %Inner.4a1: type = class_type @Inner, @Inner(%i32, bool) [concrete]
// CHECK:STDOUT:   %Inner.Second.type.b49: type = fn_type @Inner.Second, @Inner(%i32, bool) [concrete]
// CHECK:STDOUT:   %Inner.Second.f4a: %Inner.Second.type.b49 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.c99: type = tuple_type (%ptr.a17, %ptr.bb2) [concrete]
// CHECK:STDOUT:   %Inner.Second.specific_fn: <specific function> = specific_function %Inner.Second.f4a, @Inner.Second(%i32, bool) [concrete]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.00a: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.229: %ptr.as.Copy.impl.Op.type.00a = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a5c: <witness> = impl_witness imports.%Copy.impl_witness_table.39f, @ptr.as.Copy.impl(bool) [concrete]
// CHECK:STDOUT:   %Copy.facet.eed: %Copy.type = facet_value %ptr.bb2, (%Copy.impl_witness.a5c) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.608: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.eed) [concrete]
// CHECK:STDOUT:   %.e23: type = fn_type_with_self_type %Copy.WithSelf.Op.type.608, %Copy.facet.eed [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.9d7: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(bool) [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.ba1: %ptr.as.Copy.impl.Op.type.9d7 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.specific_fn.de0: <specific function> = specific_function %ptr.as.Copy.impl.Op.ba1, @ptr.as.Copy.impl.Op(bool) [concrete]
// CHECK:STDOUT:   %Deep.type: type = parameterized_class_name_type @Deep [concrete]
// CHECK:STDOUT:   %Deep.generic: %Deep.type = struct_value () [concrete]
// CHECK:STDOUT:   %A: type = symbolic_binding A, 0 [symbolic]
// CHECK:STDOUT:   %Mid.type.d78: type = parameterized_class_name_type @Mid, @Deep(%A) [symbolic]
// CHECK:STDOUT:   %Mid.generic.8c9: %Mid.type.d78 = struct_value () [symbolic]
// CHECK:STDOUT:   %B: type = symbolic_binding B, 1 [symbolic]
// CHECK:STDOUT:   %Leaf.type.808: type = parameterized_class_name_type @Leaf, @Mid(%A, %B) [symbolic]
// CHECK:STDOUT:   %Leaf.generic.d4f: %Leaf.type.808 = struct_value () [symbolic]
// CHECK:STDOUT:   %C: type = symbolic_binding C, 2 [symbolic]
// CHECK:STDOUT:   %Leaf.Get.type.4c1: type = fn_type @Leaf.Get, @Leaf(%A, %B, %C) [symbolic]
// CHECK:STDOUT:   %Leaf.Get.05a: %Leaf.Get.type.4c1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Deep.10c: type = class_type @Deep, @Deep(%i32) [concrete]
// CHECK:STDOUT:   %Mid.type.58d: type = parameterized_class_name_type @Mid, @Deep(%i32) [concrete]
// CHECK:STDOUT:   %Mid.generic.2f0: %Mid.type.58d = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Mid.b33: type = class_type @Mid, @Mid(%i32, %i64) [concrete]
// CHECK:STDOUT:   %Leaf.type.bf2: type = parameterized_class_name_type @Leaf, @Mid(%i32, %i64) [concrete]
// CHECK:STDOUT:   %Leaf.generic.646: %Leaf.type.bf2 = struct_value () [concrete]
// CHECK:STDOUT:   %Leaf.2ac: type = class_type @Leaf, @Leaf(%i32, %i64, bool) [concrete]
// CHECK:STDOUT:   %Leaf.Get.type.c4a: type = fn_type @Leaf.Get, @Leaf(%i32, %i64, bool) [concrete]
// CHECK:STDOUT:   %Leaf.Get.2bd: %Leaf.Get.type.c4a = struct_value () [concrete]
// CHECK:STDOUT:   %Leaf.Get.specific_fn: <specific function> = specific_function %Leaf.Get.2bd, @Leaf.Get(%i32, %i64, bool) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Outer: %Outer.type = import_ref Main//lib, Outer, loaded [concrete = constants.%Outer.generic]
// CHECK:STDOUT:   %Main.Deep: %Deep.type = import_ref Main//lib, Deep, loaded [concrete = constants.%Deep.generic]
// CHECK:STDOUT:   %Main.import_ref.72b: @Inner.%Inner.Second.type (%Inner.Second.type.234) = import_ref Main//lib, loc6_40, loaded [symbolic = @Inner.%Inner.Second (constants.%Inner.Second.618)]
// CHECK:STDOUT:   %Main.import_ref.692: @Outer.%Inner.type (%Inner.type.19b) = import_ref Main//lib, loc5_24, loaded [symbolic = @Outer.%Inner.generic (constants.%Inner.generic.282)]
// CHECK:STDOUT:   %Core.import_ref.3180: @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op.type (%ptr.as.Copy.impl.Op.type.00a) = import_ref Core//prelude/parts/copy, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op (constants.%ptr.as.Copy.impl.Op.229)]
// CHECK:STDOUT:   %Copy.impl_witness_table.39f = impl_witness_table (%Core.import_ref.3180), @ptr.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.7cb: @Leaf.%Leaf.Get.type (%Leaf.Get.type.4c1) = import_ref Main//lib, loc17_27, loaded [symbolic = @Leaf.%Leaf.Get (constants.%Leaf.Get.05a)]
// CHECK:STDOUT:   %Main.import_ref.c0c: @Mid.%Leaf.type (%Leaf.type.808) = import_ref Main//lib, loc16_25, loaded [symbolic = @Mid.%Leaf.generic (constants.%Leaf.generic.d4f)]
// CHECK:STDOUT:   %Main.import_ref.bb71: @Deep.%Mid.type (%Mid.type.d78) = import_ref Main//lib, loc15_22, loaded [symbolic = @Deep.%Mid.generic (constants.%Mid.generic.8c9)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%n.param: %ptr.a17, %m.param: %ptr.bb2) -> out %return.param: %ptr.bb2 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Outer.ref: %Outer.type = name_ref Outer, imports.%Main.Outer [concrete = constants.%Outer.generic]
// CHECK:STDOUT:   %i32.loc8: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Outer: type = class_type @Outer, @Outer(constants.%i32) [concrete = constants.%Outer.7d3]
// CHECK:STDOUT:   %.loc8_20: %Inner.type.719 = specific_constant imports.%Main.import_ref.692, @Outer(constants.%i32) [concrete = constants.%Inner.generic.834]
// CHECK:STDOUT:   %Inner.ref: %Inner.type.719 = name_ref Inner, %.loc8_20 [concrete = constants.%Inner.generic.834]
// CHECK:STDOUT:   %.loc8_27: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:   %Inner: type = class_type @Inner, @Inner(constants.%i32, bool) [concrete = constants.%Inner.4a1]
// CHECK:STDOUT:   %.loc8_32: %Inner.Second.type.b49 = specific_constant imports.%Main.import_ref.72b, @Inner(constants.%i32, bool) [concrete = constants.%Inner.Second.f4a]
// CHECK:STDOUT:   %Second.ref: %Inner.Second.type.b49 = name_ref Second, %.loc8_32 [concrete = constants.%Inner.Second.f4a]
// CHECK:STDOUT:   %n.ref: %ptr.a17 = name_ref n, %n
// CHECK:STDOUT:   %m.ref: %ptr.bb2 = name_ref m, %m
// CHECK:STDOUT:   %Inner.Second.specific_fn: <specific function> = specific_function %Second.ref, @Inner.Second(constants.%i32, bool) [concrete = constants.%Inner.Second.specific_fn]
// CHECK:STDOUT:   %.loc8_44.1: ref %tuple.type.c99 = temporary_storage
// CHECK:STDOUT:   %Inner.Second.call: init %tuple.type.c99 to %.loc8_44.1 = call %Inner.Second.specific_fn(%n.ref, %m.ref)
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1]
// CHECK:STDOUT:   %.loc8_44.2: ref %tuple.type.c99 = temporary %.loc8_44.1, %Inner.Second.call
// CHECK:STDOUT:   %tuple.elem1: ref %ptr.bb2 = tuple_access %.loc8_44.2, element1
// CHECK:STDOUT:   %.loc8_45: %ptr.bb2 = acquire_value %tuple.elem1
// CHECK:STDOUT:   %impl.elem0: %.e23 = impl_witness_access constants.%Copy.impl_witness.a5c, element0 [concrete = constants.%ptr.as.Copy.impl.Op.ba1]
// CHECK:STDOUT:   %bound_method.loc8_45.1: <bound method> = bound_method %.loc8_45, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.Copy.impl.Op(bool) [concrete = constants.%ptr.as.Copy.impl.Op.specific_fn.de0]
// CHECK:STDOUT:   %bound_method.loc8_45.2: <bound method> = bound_method %.loc8_45, %specific_fn
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.call: init %ptr.bb2 = call %bound_method.loc8_45.2(%.loc8_45)
// CHECK:STDOUT:   return %ptr.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_44.1(%self.param: ref %ptr.a17) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_44.2(%self.param: ref %ptr.bb2) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_44.3(%self.param: ref %tuple.type.c99) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G(%n.param: %ptr.bb2) -> out %return.param: %ptr.bb2 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Deep.ref: %Deep.type = name_ref Deep, imports.%Main.Deep [concrete = constants.%Deep.generic]
// CHECK:STDOUT:   %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Deep: type = class_type @Deep, @Deep(constants.%i32) [concrete = constants.%Deep.10c]
// CHECK:STDOUT:   %.loc14_19: %Mid.type.58d = specific_constant imports.%Main.import_ref.bb71, @Deep(constants.%i32) [concrete = constants.%Mid.generic.2f0]
// CHECK:STDOUT:   %Mid.ref: %Mid.type.58d = name_ref Mid, %.loc14_19 [concrete = constants.%Mid.generic.2f0]
// CHECK:STDOUT:   %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %Mid: type = class_type @Mid, @Mid(constants.%i32, constants.%i64) [concrete = constants.%Mid.b33]
// CHECK:STDOUT:   %.loc14_28: %Leaf.type.bf2 = specific_constant imports.%Main.import_ref.c0c, @Mid(constants.%i32, constants.%i64) [concrete = constants.%Leaf.generic.646]
// CHECK:STDOUT:   %Leaf.ref: %Leaf.type.bf2 = name_ref Leaf, %.loc14_28 [concrete = constants.%Leaf.generic.646]
// CHECK:STDOUT:   %.loc14_34: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:   %Leaf: type = class_type @Leaf, @Leaf(constants.%i32, constants.%i64, bool) [concrete = constants.%Leaf.2ac]
// CHECK:STDOUT:   %.loc14_39: %Leaf.Get.type.c4a = specific_constant imports.%Main.import_ref.7cb, @Leaf(constants.%i32, constants.%i64, bool) [concrete = constants.%Leaf.Get.2bd]
// CHECK:STDOUT:   %Get.ref: %Leaf.Get.type.c4a = name_ref Get, %.loc14_39 [concrete = constants.%Leaf.Get.2bd]
// CHECK:STDOUT:   %n.ref: %ptr.bb2 = name_ref n, %n
// CHECK:STDOUT:   %Leaf.Get.specific_fn: <specific function> = specific_function %Get.ref, @Leaf.Get(constants.%i32, constants.%i64, bool) [concrete = constants.%Leaf.Get.specific_fn]
// CHECK:STDOUT:   %Leaf.Get.call: init %ptr.bb2 = call %Leaf.Get.specific_fn(%n.ref)
// CHECK:STDOUT:   return %Leaf.Get.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
