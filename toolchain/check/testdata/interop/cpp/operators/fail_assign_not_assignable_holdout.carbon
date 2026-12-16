// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/fail_assign_not_assignable_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/fail_assign_not_assignable_holdout.carbon

// --- fail_template_right_operand.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Cell {
  ~Cell();
  auto operator=(const Cell& other) -> Cell&;
};
''';

// The left operand is known to be `const` when the template is checked; only
// the right operand is template-dependent, and in neither specific does it
// convert to `const Cpp.Cell`.
fn F[template U: type](c: const Cpp.Cell*, src: U) {
  //@dump-sem-ir-begin
  *c = src;
  //@dump-sem-ir-end
}

fn G(c: const Cpp.Cell*) {
  F(c, true);
  F(c, 1);
}

// --- fail_template_left_operand_initializing_right.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Cell {
  ~Cell();
  auto operator=(const Cell& other) -> Cell&;
};
auto MakeCell() -> Cell;
''';

// The left operand's type is template-dependent, so the assignment is decided
// per specific. The right operand initializes a temporary with a destructor.
fn F[template T: type](p: T*) {
  *p = Cpp.MakeCell();
}

fn G(c: const Cpp.Cell*, d: Cpp.Cell*) {
  F(c);
  F(d);
}

// --- fail_recovery_next_statement.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Cell {
  ~Cell();
  auto operator=(const Cell& other) -> Cell&;
};
auto MakeCell() -> Cell;
''';

// After the rejected first assignment, the second one is checked as usual.
fn F(c: const Cpp.Cell*, d: Cpp.Cell*) {
  //@dump-sem-ir-begin
  *c = Cpp.MakeCell();
  *d = Cpp.MakeCell();
  //@dump-sem-ir-end
}
