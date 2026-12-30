// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/const/aggregate_initialization.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/const/aggregate_initialization.carbon

// An outer const does not make a literal copy its fresh elements.
// Unique does not have a Copy implementation.
library "[[@TEST_NAME]]";

class Unique { var n: i32; }
fn Make() -> Unique { return {.n = 42}; }

fn F() {
  //@dump-sem-ir-begin
  var unused pair: const (Unique, Unique) = (Make(), Make());
  var unused row: const {.item: Unique} = {.item = Make()};
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- aggregate_initialization.carbon = $aggregate_initialization
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Unique: type = class_type @Unique [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.315: type = tuple_type (type, type) [concrete]
// CHECK:STDOUT:   %tuple: %tuple.type.315 = tuple_value (%Unique, %Unique) [concrete]
// CHECK:STDOUT:   %tuple.type.d42: type = tuple_type (%Unique, %Unique) [concrete]
// CHECK:STDOUT:   %const.390: type = const_type %tuple.type.d42 [concrete]
// CHECK:STDOUT:   %pattern_type.0fb: type = pattern_type %const.390 [concrete]
// CHECK:STDOUT:   %pair.patt: %pattern_type.0fb = ref_binding_pattern pair [concrete]
// CHECK:STDOUT:   %pair.var_patt: %pattern_type.0fb = var_pattern %pair.patt [concrete]
// CHECK:STDOUT:   %struct_type.item.e3f: type = struct_type {.item: %Unique} [concrete]
// CHECK:STDOUT:   %const.b45: type = const_type %struct_type.item.e3f [concrete]
// CHECK:STDOUT:   %pattern_type.3da: type = pattern_type %const.b45 [concrete]
// CHECK:STDOUT:   %row.patt: %pattern_type.3da = ref_binding_pattern row [concrete]
// CHECK:STDOUT:   %row.var_patt: %pattern_type.3da = var_pattern %row.patt [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %pair.var: ref %const.390 = var_storage %pair.var_patt
// CHECK:STDOUT:   %Make.ref.loc22_46: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %.loc22_60.1: ref %Unique = splice_block %tuple.elem0 {
// CHECK:STDOUT:     %.loc22_3.3: ref %tuple.type.d42 = as_compatible %pair.var
// CHECK:STDOUT:     %tuple.elem0: ref %Unique = tuple_access %.loc22_3.3, element0
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Make.call.loc22_51: init %Unique to %.loc22_60.1 = call %Make.ref.loc22_46()
// CHECK:STDOUT:   %Make.ref.loc22_54: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %tuple.elem1: ref %Unique = tuple_access %.loc22_3.3, element1
// CHECK:STDOUT:   %Make.call.loc22_59: init %Unique to %tuple.elem1 = call %Make.ref.loc22_54()
// CHECK:STDOUT:   %.loc22_60.2: %tuple.type.d42 = tuple_literal (%Make.call.loc22_51, %Make.call.loc22_59)
// CHECK:STDOUT:   %.loc22_60.3: init %tuple.type.d42 to %.loc22_3.3 = tuple_init (%Make.call.loc22_51, %Make.call.loc22_59)
// CHECK:STDOUT:   %.loc22_3.1: init %const.390 = as_compatible %.loc22_60.3
// CHECK:STDOUT:   %.loc22_3.2: init %const.390 = converted %.loc22_60.2, %.loc22_3.1
// CHECK:STDOUT:   assign %pair.var, %.loc22_3.2
// CHECK:STDOUT:   %.loc22_20.1: type = splice_block %const.loc22 [concrete = constants.%const.390] {
// CHECK:STDOUT:     %Unique.ref.loc22_27: type = name_ref Unique, file.%Unique.decl [concrete = constants.%Unique]
// CHECK:STDOUT:     %Unique.ref.loc22_35: type = name_ref Unique, file.%Unique.decl [concrete = constants.%Unique]
// CHECK:STDOUT:     %.loc22_41: %tuple.type.315 = tuple_literal (%Unique.ref.loc22_27, %Unique.ref.loc22_35) [concrete = constants.%tuple]
// CHECK:STDOUT:     %.loc22_20.2: type = converted %.loc22_41, constants.%tuple.type.d42 [concrete = constants.%tuple.type.d42]
// CHECK:STDOUT:     %const.loc22: type = const_type %.loc22_20.2 [concrete = constants.%const.390]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %pair: ref %const.390 = wrapper_binding pair, %pair.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %pair.patt: %pattern_type.0fb = ref_binding_pattern pair [concrete = constants.%pair.patt]
// CHECK:STDOUT:     %pair.var_patt: %pattern_type.0fb = var_pattern %pair.patt [concrete = constants.%pair.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %row.var: ref %const.b45 = var_storage %row.var_patt
// CHECK:STDOUT:   %Make.ref.loc23: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %.loc23_58.1: ref %Unique = splice_block %.loc23_58.4 {
// CHECK:STDOUT:     %.loc23_3.3: ref %struct_type.item.e3f = as_compatible %row.var
// CHECK:STDOUT:     %.loc23_58.4: ref %Unique = struct_access %.loc23_3.3, element0
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Make.call.loc23: init %Unique to %.loc23_58.1 = call %Make.ref.loc23()
// CHECK:STDOUT:   %.loc23_58.2: %struct_type.item.e3f = struct_literal (%Make.call.loc23)
// CHECK:STDOUT:   %.loc23_58.3: init %struct_type.item.e3f to %.loc23_3.3 = struct_init (%Make.call.loc23)
// CHECK:STDOUT:   %.loc23_3.1: init %const.b45 = as_compatible %.loc23_58.3
// CHECK:STDOUT:   %.loc23_3.2: init %const.b45 = converted %.loc23_58.2, %.loc23_3.1
// CHECK:STDOUT:   assign %row.var, %.loc23_3.2
// CHECK:STDOUT:   %.loc23_19: type = splice_block %const.loc23 [concrete = constants.%const.b45] {
// CHECK:STDOUT:     %Unique.ref.loc23: type = name_ref Unique, file.%Unique.decl [concrete = constants.%Unique]
// CHECK:STDOUT:     %struct_type.item: type = struct_type {.item: %Unique} [concrete = constants.%struct_type.item.e3f]
// CHECK:STDOUT:     %const.loc23: type = const_type %struct_type.item [concrete = constants.%const.b45]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %row: ref %const.b45 = wrapper_binding row, %row.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %row.patt: %pattern_type.3da = ref_binding_pattern row [concrete = constants.%row.patt]
// CHECK:STDOUT:     %row.var_patt: %pattern_type.3da = var_pattern %row.patt [concrete = constants.%row.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc23_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc23_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_3.3(%self.param: ref %Unique) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc23_3.3(%self.param: ref %Unique) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_3.4(%self.param: ref %struct_type.item.e3f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc23_3.4(%self.param: ref %struct_type.item.e3f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_3.5(%self.param: ref %const.b45) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.1(%self.param: ref %tuple.type.d42) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc22(%self.param: ref %tuple.type.d42) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.2(%self.param: ref %const.390) = "no_op";
// CHECK:STDOUT:
