// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/assign_with_carbon_impl.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/assign_with_carbon_impl.carbon

// --- carbon_impl_for_cpp_right_operand.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct X {
  int n;
};
''';

class C {
  var n: i32;
}

impl C as Core.AssignWith(Cpp.X) {
  fn Op(ref self, other: Cpp.X) { self.n = other.n; }
}

// The right operand is a C++ class, so a C++ `operator=` is looked for first.
// There is none that takes these operands, and the Carbon impl is called.
fn F(ref c: C, x: Cpp.X) {
  //@dump-sem-ir-begin
  c = x;
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- carbon_impl_for_cpp_right_operand.carbon = $carbon_impl_for_cpp_right_operand
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT:   %AssignWith.type.fa3: type = facet_type <@AssignWith, @AssignWith(%X)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.ac8: <witness> = impl_witness @C.as.AssignWith.impl.%AssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op.type: type = fn_type @C.as.AssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op: %C.as.AssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.facet.b4b: %AssignWith.type.fa3 = facet_value %C, (%AssignWith.impl_witness.ac8) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.f3e: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%X, %AssignWith.facet.b4b) [concrete]
// CHECK:STDOUT:   %.82a: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.f3e, %AssignWith.facet.b4b [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%c.param: ref %C, %x.param: %X) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %x.ref: %X = name_ref x, %x
// CHECK:STDOUT:   %impl.elem0: %.82a = impl_witness_access constants.%AssignWith.impl_witness.ac8, element0 [concrete = constants.%C.as.AssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %c.ref, %impl.elem0
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%c.ref, %x.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
