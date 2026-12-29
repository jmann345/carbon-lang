// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/struct/field_named_base.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/struct/field_named_base.carbon

base class Shape {
  virtual fn Get(unused self) -> i32 { return 1; }
  fn Make() -> partial Self { return {}; }
}

// The field `base` of a struct is an object of its own, as every other field,
// so it gets the vtable pointer of its class.
fn Convert() {
  //@dump-sem-ir-begin
  var unused s: {.base: Shape, .other: Shape} =
      {.base = Shape.Make(), .other = Shape.Make()};
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- field_named_base.carbon = $field_named_base
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Shape: type = class_type @Shape [concrete]
// CHECK:STDOUT:   %.53f: type = partial_type %Shape [concrete]
// CHECK:STDOUT:   %Shape.Make.type: type = fn_type @Shape.Make [concrete]
// CHECK:STDOUT:   %Shape.Make: %Shape.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %struct_type.vptr: type = struct_type {.<vptr>: %ptr.454} [concrete]
// CHECK:STDOUT:   %struct_type.base.other.f0c: type = struct_type {.base: %Shape, .other: %Shape} [concrete]
// CHECK:STDOUT:   %pattern_type.5a7: type = pattern_type %struct_type.base.other.f0c [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.5a7 = ref_binding_pattern s [concrete]
// CHECK:STDOUT:   %s.var_patt: %pattern_type.5a7 = var_pattern %s.patt [concrete]
// CHECK:STDOUT:   %struct_type.base.other.843: type = struct_type {.base: %.53f, .other: %.53f} [concrete]
// CHECK:STDOUT:   %Shape.vtable_ptr: ref %ptr.454 = vtable_ptr @Shape.vtable [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Shape.vtable {
// CHECK:STDOUT:   @Shape.%Shape.Get.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Convert() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %s.var: ref %struct_type.base.other.f0c = var_storage %s.var_patt
// CHECK:STDOUT:   %Shape.ref.loc23_16: type = name_ref Shape, file.%Shape.decl [concrete = constants.%Shape]
// CHECK:STDOUT:   %Make.ref.loc23_21: %Shape.Make.type = name_ref Make, @Shape.%Shape.Make.decl [concrete = constants.%Shape.Make]
// CHECK:STDOUT:   %.loc23_51.1: ref %Shape = struct_access %s.var, element0
// CHECK:STDOUT:   %Shape.Make.call.loc23_27: init %.53f to %.loc23_51.1 = call %Make.ref.loc23_21()
// CHECK:STDOUT:   %Shape.ref.loc23_39: type = name_ref Shape, file.%Shape.decl [concrete = constants.%Shape]
// CHECK:STDOUT:   %Make.ref.loc23_44: %Shape.Make.type = name_ref Make, @Shape.%Shape.Make.decl [concrete = constants.%Shape.Make]
// CHECK:STDOUT:   %.loc23_51.2: ref %Shape = struct_access %s.var, element1
// CHECK:STDOUT:   %Shape.Make.call.loc23_50: init %.53f to %.loc23_51.2 = call %Make.ref.loc23_44()
// CHECK:STDOUT:   %.loc23_51.3: %struct_type.base.other.843 = struct_literal (%Shape.Make.call.loc23_27, %Shape.Make.call.loc23_50)
// CHECK:STDOUT:   %Shape.vtable_ptr.loc23_27: ref %ptr.454 = vtable_ptr @Shape.vtable [concrete = constants.%Shape.vtable_ptr]
// CHECK:STDOUT:   %.loc23_27.1: ref %ptr.454 = class_element_access %.loc23_51.1, element0
// CHECK:STDOUT:   %.loc23_27.2: init %ptr.454 to %.loc23_27.1 = in_place_init %Shape.vtable_ptr.loc23_27 [concrete = constants.%Shape.vtable_ptr]
// CHECK:STDOUT:   %.loc23_27.3: init %Shape = update_init %Shape.Make.call.loc23_27, %.loc23_27.2
// CHECK:STDOUT:   %.loc23_51.4: init %Shape = converted %Shape.Make.call.loc23_27, %.loc23_27.3
// CHECK:STDOUT:   %Shape.vtable_ptr.loc23_50: ref %ptr.454 = vtable_ptr @Shape.vtable [concrete = constants.%Shape.vtable_ptr]
// CHECK:STDOUT:   %.loc23_50.1: ref %ptr.454 = class_element_access %.loc23_51.2, element0
// CHECK:STDOUT:   %.loc23_50.2: init %ptr.454 to %.loc23_50.1 = in_place_init %Shape.vtable_ptr.loc23_50 [concrete = constants.%Shape.vtable_ptr]
// CHECK:STDOUT:   %.loc23_50.3: init %Shape = update_init %Shape.Make.call.loc23_50, %.loc23_50.2
// CHECK:STDOUT:   %.loc23_51.5: init %Shape = converted %Shape.Make.call.loc23_50, %.loc23_50.3
// CHECK:STDOUT:   %.loc23_51.6: init %struct_type.base.other.f0c to %s.var = struct_init (%.loc23_51.4, %.loc23_51.5)
// CHECK:STDOUT:   %.loc22_3: init %struct_type.base.other.f0c = converted %.loc23_51.3, %.loc23_51.6
// CHECK:STDOUT:   assign %s.var, %.loc22_3
// CHECK:STDOUT:   %.loc22_45: type = splice_block %struct_type.base.other [concrete = constants.%struct_type.base.other.f0c] {
// CHECK:STDOUT:     %Shape.ref.loc22_25: type = name_ref Shape, file.%Shape.decl [concrete = constants.%Shape]
// CHECK:STDOUT:     %Shape.ref.loc22_40: type = name_ref Shape, file.%Shape.decl [concrete = constants.%Shape]
// CHECK:STDOUT:     %struct_type.base.other: type = struct_type {.base: %Shape, .other: %Shape} [concrete = constants.%struct_type.base.other.f0c]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %s: ref %struct_type.base.other.f0c = wrapper_binding s, %s.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %s.patt: %pattern_type.5a7 = ref_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:     %s.var_patt: %pattern_type.5a7 = var_pattern %s.patt [concrete = constants.%s.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.1(%self.param: ref %ptr.454) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.2(%self.param: ref %struct_type.vptr) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.3(%self.param: ref %Shape) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.4(%self.param: ref %struct_type.base.other.f0c) = "no_op";
// CHECK:STDOUT:
