// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/none.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/custom_witness/destruction/discarded_op_result.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/custom_witness/destruction/discarded_op_result.carbon

// --- late_default.carbon
package Core library "[[@TEST_NAME]]";

interface SubobjectDestroy { fn Op(ref self); }
interface DestroyImpl { fn Op(ref self); }
interface TrivialDestroyImpl {}

constraint Destroy {
  extend require impls DestroyImpl;
  require impls SubobjectDestroy;
}

// Both calls produce (). Their destruction depends on the default below.
fn SelfDestruct[T: Destroy](ref t: T) {
  t.(DestroyImpl.Op)();
  t.(SubobjectDestroy.Op)();
}

impl forall [T: SubobjectDestroy] T as DestroyImpl {
  fn Op(ref self) = "no_op";
}

// --- explicit_no_op.carbon
package Core library "[[@TEST_NAME]]";

interface SubobjectDestroy { fn Op(ref self); }
interface DestroyImpl { fn Op(ref self); }
interface TrivialDestroyImpl {}

fn SelfDestruct[T: DestroyImpl](ref t: T) {
  t.(DestroyImpl.Op)();
}

// An explicit implementation can select the same builtin as the default.
alias Unit = ();
impl Unit as DestroyImpl {
  fn Op(ref self) = "no_op";
}

// --- fail_recursive_result.carbon
package Core library "[[@TEST_NAME]]";

interface SubobjectDestroy { fn Op(ref self); }
interface DestroyImpl { fn Op(ref self); }
interface TrivialDestroyImpl {}

fn SelfDestruct[T: DestroyImpl](ref t: T) {
  // Cleaning up this result would enter SelfDestruct(()) again.
  // CHECK:STDERR:        ╭─┤ fail_recursive_result.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   t.(DestroyImpl.Op)();
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: discarding this result in `Core.SelfDestruct` requires `()` to be
  // CHECK:STDERR:        ·      ┃        trivially destructible
  // CHECK:STDERR:        ·      ┃        [NontrivialDestroyOpResult]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  t.(DestroyImpl.Op)();
}

// A user function with an empty body still requires a call.
alias Unit = ();
impl Unit as DestroyImpl {
  fn Op(unused ref self) {}
}
