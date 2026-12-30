// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/destroy.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/declared_before_definition.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/declared_before_definition.carbon

// --- base.carbon

library "[[@TEST_NAME]]";

class B;
//@dump-sem-ir-begin
base class B {}
//@dump-sem-ir-end

class D { extend base: B; }

// --- fail_abstract.carbon

library "[[@TEST_NAME]]";

class A;
abstract class A {}

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_abstract.carbon:[[@LINE+12]]:17
  // CHECK:STDERR:        │ abstract class A {}
  // CHECK:STDERR:        · ─────────┬────────
  // CHECK:STDERR:        ·          ╰──┤ class was declared abstract here [ClassAbstractHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var unused a: A = {};
  // CHECK:STDERR:        ·                 ┳
  // CHECK:STDERR:        ·                 ┗━━┫ error: binding pattern has abstract type `A` in `var`
  // CHECK:STDERR:        ·                    ┃        pattern
  // CHECK:STDERR:        ·                    ┃        [AbstractTypeInVarPattern]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused a: A = {};
}

// --- declared_in_api.carbon

library "[[@TEST_NAME]]";

class B;

// --- declared_in_api.impl.carbon

impl library "[[@TEST_NAME]]";

base class B {}

class D { extend base: B; }

// CHECK:STDOUT: --- base.carbon = $base
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %B: type = class_type @B [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %B.decl.loc6: type = class_decl @B [concrete = constants.%B] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @B {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%B
// CHECK:STDOUT: }
// CHECK:STDOUT:
