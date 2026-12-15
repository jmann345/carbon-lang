// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/pointer/equality_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/pointer/equality_holdout.carbon

// --- generic.carbon

library "[[@TEST_NAME]]";

fn Same[T: type](p: T*, q: T*) -> bool { return p == q; }

// --- owner.carbon

library "[[@TEST_NAME]]";

class C {
  var v: i32;
}

impl C* as Core.EqWith(C*) {
  fn Equal(self, other: C*) -> bool { return self->v == other->v; }
  fn NotEqual(self, other: C*) -> bool { return self->v != other->v; }
}

class D {
  var v: i32;
}

// --- use.carbon

library "[[@TEST_NAME]]";

import library "generic";
import library "owner";

//@dump-sem-ir-begin
fn DirectC(p: C*, q: C*) -> bool { return p == q; }
fn DirectD(p: D*, q: D*) -> bool { return p == q; }
fn GenericC(p: C*, q: C*) -> bool { return Same(p, q); }
fn GenericD(p: D*, q: D*) -> bool { return Same(p, q); }
fn OptionalC(a: Core.Optional(C*), b: Core.Optional(C*)) -> bool {
  return a == b;
}
fn TupleOfPointers(a: (i32*, D*), b: (i32*, D*)) -> bool { return a == b; }
//@dump-sem-ir-end

// --- fail_error_operand.carbon

library "[[@TEST_NAME]]";

fn F(p: Undeclared*, q: Undeclared*) -> bool { return p == q; }
fn G(p: i32*) -> bool { return p == Undeclared; }

// --- fail_pointer_with_optional.carbon

library "[[@TEST_NAME]]";

fn H(p: i32*, o: Core.Optional(i32*)) -> bool { return p == o; }
