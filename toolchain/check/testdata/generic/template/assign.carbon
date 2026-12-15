// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/assign.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/assign.carbon

// --- non_dependent_initializer_two_specifics.carbon
library "[[@TEST_NAME]]";

class Copyable {
  var n: i32;
  fn Make() -> Self { return {.n = 7}; }
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n}; }
  }
}

class HolderA { var c: Copyable; var pad: i32; }
class HolderB { var pad: i32; var c: Copyable; }

// `Make`'s return slot is an instruction of the template's body. Each specific
// passes its own `t.c` there, and the body is not changed.
//@dump-sem-ir-begin
fn SetC[template T: type](ref t: T) {
  t.c = Copyable.Make();
}
//@dump-sem-ir-end

fn Use(ref a: HolderA, ref b: HolderB) {
  SetC(ref a);
  SetC(ref b);
}

// --- fail_right_operand_error_on_instantiation.carbon
library "[[@TEST_NAME]]";

class Copyable {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n}; }
  }
}

// The failed lookup of `Missing` is the only error; the assignment adds none.
fn F[template T: type](ref dst: T) {
  dst = T.Missing();
}

fn G(ref c: Copyable) {
  F(ref c);
}
