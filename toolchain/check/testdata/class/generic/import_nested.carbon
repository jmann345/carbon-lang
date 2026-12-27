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

fn F(n: i32*, m: i32*) -> i32* {
  //@dump-sem-ir-begin
  return Outer(i32).Inner(i32).Second(n, m).1;
  //@dump-sem-ir-end
}

fn G(n: i32*) -> i32* {
  //@dump-sem-ir-begin
  return Deep(i32).Mid(i32).Leaf(i32).Get(n);
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- use.carbon = $use
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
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
// CHECK:STDOUT:   %Inner.792: type = class_type @Inner, @Inner(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Inner.Second.type.419: type = fn_type @Inner.Second, @Inner(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Inner.Second.bfa: %Inner.Second.type.419 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.80e: type = tuple_type (%ptr.a17, %ptr.a17) [concrete]
// CHECK:STDOUT:   %Inner.Second.specific_fn: <specific function> = specific_function %Inner.Second.bfa, @Inner.Second(%i32, %i32) [concrete]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.00a: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.229: %ptr.as.Copy.impl.Op.type.00a = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.6db: <witness> = impl_witness imports.%Copy.impl_witness_table.39f, @ptr.as.Copy.impl(%i32) [concrete]
// CHECK:STDOUT:   %Copy.facet.048: %Copy.type = facet_value %ptr.a17, (%Copy.impl_witness.6db) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.771: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.048) [concrete]
// CHECK:STDOUT:   %.d02: type = fn_type_with_self_type %Copy.WithSelf.Op.type.771, %Copy.facet.048 [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.453: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%i32) [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.474: %ptr.as.Copy.impl.Op.type.453 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %ptr.as.Copy.impl.Op.474, @ptr.as.Copy.impl.Op(%i32) [concrete]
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
// CHECK:STDOUT:   %Mid.553: type = class_type @Mid, @Mid(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Leaf.type.c36: type = parameterized_class_name_type @Leaf, @Mid(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Leaf.generic.3b0: %Leaf.type.c36 = struct_value () [concrete]
// CHECK:STDOUT:   %Leaf.b12: type = class_type @Leaf, @Leaf(%i32, %i32, %i32) [concrete]
// CHECK:STDOUT:   %Leaf.Get.type.398: type = fn_type @Leaf.Get, @Leaf(%i32, %i32, %i32) [concrete]
// CHECK:STDOUT:   %Leaf.Get.e43: %Leaf.Get.type.398 = struct_value () [concrete]
// CHECK:STDOUT:   %Leaf.Get.specific_fn: <specific function> = specific_function %Leaf.Get.e43, @Leaf.Get(%i32, %i32, %i32) [concrete]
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
// CHECK:STDOUT: fn @F(%n.param: %ptr.a17, %m.param: %ptr.a17) -> out %return.param: %ptr.a17 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Outer.ref: %Outer.type = name_ref Outer, imports.%Main.Outer [concrete = constants.%Outer.generic]
// CHECK:STDOUT:   %i32.loc8_16: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Outer: type = class_type @Outer, @Outer(constants.%i32) [concrete = constants.%Outer.7d3]
// CHECK:STDOUT:   %.loc8_20: %Inner.type.719 = specific_constant imports.%Main.import_ref.692, @Outer(constants.%i32) [concrete = constants.%Inner.generic.834]
// CHECK:STDOUT:   %Inner.ref: %Inner.type.719 = name_ref Inner, %.loc8_20 [concrete = constants.%Inner.generic.834]
// CHECK:STDOUT:   %i32.loc8_27: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Inner: type = class_type @Inner, @Inner(constants.%i32, constants.%i32) [concrete = constants.%Inner.792]
// CHECK:STDOUT:   %.loc8_31: %Inner.Second.type.419 = specific_constant imports.%Main.import_ref.72b, @Inner(constants.%i32, constants.%i32) [concrete = constants.%Inner.Second.bfa]
// CHECK:STDOUT:   %Second.ref: %Inner.Second.type.419 = name_ref Second, %.loc8_31 [concrete = constants.%Inner.Second.bfa]
// CHECK:STDOUT:   %n.ref: %ptr.a17 = name_ref n, %n
// CHECK:STDOUT:   %m.ref: %ptr.a17 = name_ref m, %m
// CHECK:STDOUT:   %Inner.Second.specific_fn: <specific function> = specific_function %Second.ref, @Inner.Second(constants.%i32, constants.%i32) [concrete = constants.%Inner.Second.specific_fn]
// CHECK:STDOUT:   %.loc8_43.1: ref %tuple.type.80e = temporary_storage
// CHECK:STDOUT:   %Inner.Second.call: init %tuple.type.80e to %.loc8_43.1 = call %Inner.Second.specific_fn(%n.ref, %m.ref)
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1]
// CHECK:STDOUT:   %.loc8_43.2: ref %tuple.type.80e = temporary %.loc8_43.1, %Inner.Second.call
// CHECK:STDOUT:   %tuple.elem1: ref %ptr.a17 = tuple_access %.loc8_43.2, element1
// CHECK:STDOUT:   %.loc8_44: %ptr.a17 = acquire_value %tuple.elem1
// CHECK:STDOUT:   %impl.elem0: %.d02 = impl_witness_access constants.%Copy.impl_witness.6db, element0 [concrete = constants.%ptr.as.Copy.impl.Op.474]
// CHECK:STDOUT:   %bound_method.loc8_44.1: <bound method> = bound_method %.loc8_44, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.Copy.impl.Op(constants.%i32) [concrete = constants.%ptr.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_44.2: <bound method> = bound_method %.loc8_44, %specific_fn
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.call: init %ptr.a17 = call %bound_method.loc8_44.2(%.loc8_44)
// CHECK:STDOUT:   return %ptr.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_43.1(%self.param: ref %ptr.a17) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_43.2(%self.param: ref %tuple.type.80e) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G(%n.param: %ptr.a17) -> out %return.param: %ptr.a17 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Deep.ref: %Deep.type = name_ref Deep, imports.%Main.Deep [concrete = constants.%Deep.generic]
// CHECK:STDOUT:   %i32.loc14_15: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Deep: type = class_type @Deep, @Deep(constants.%i32) [concrete = constants.%Deep.10c]
// CHECK:STDOUT:   %.loc14_19: %Mid.type.58d = specific_constant imports.%Main.import_ref.bb71, @Deep(constants.%i32) [concrete = constants.%Mid.generic.2f0]
// CHECK:STDOUT:   %Mid.ref: %Mid.type.58d = name_ref Mid, %.loc14_19 [concrete = constants.%Mid.generic.2f0]
// CHECK:STDOUT:   %i32.loc14_24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Mid: type = class_type @Mid, @Mid(constants.%i32, constants.%i32) [concrete = constants.%Mid.553]
// CHECK:STDOUT:   %.loc14_28: %Leaf.type.c36 = specific_constant imports.%Main.import_ref.c0c, @Mid(constants.%i32, constants.%i32) [concrete = constants.%Leaf.generic.3b0]
// CHECK:STDOUT:   %Leaf.ref: %Leaf.type.c36 = name_ref Leaf, %.loc14_28 [concrete = constants.%Leaf.generic.3b0]
// CHECK:STDOUT:   %i32.loc14_34: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Leaf: type = class_type @Leaf, @Leaf(constants.%i32, constants.%i32, constants.%i32) [concrete = constants.%Leaf.b12]
// CHECK:STDOUT:   %.loc14_38: %Leaf.Get.type.398 = specific_constant imports.%Main.import_ref.7cb, @Leaf(constants.%i32, constants.%i32, constants.%i32) [concrete = constants.%Leaf.Get.e43]
// CHECK:STDOUT:   %Get.ref: %Leaf.Get.type.398 = name_ref Get, %.loc14_38 [concrete = constants.%Leaf.Get.e43]
// CHECK:STDOUT:   %n.ref: %ptr.a17 = name_ref n, %n
// CHECK:STDOUT:   %Leaf.Get.specific_fn: <specific function> = specific_function %Get.ref, @Leaf.Get(constants.%i32, constants.%i32, constants.%i32) [concrete = constants.%Leaf.Get.specific_fn]
// CHECK:STDOUT:   %Leaf.Get.call: init %ptr.a17 = call %Leaf.Get.specific_fn(%n.ref)
// CHECK:STDOUT:   return %Leaf.Get.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
