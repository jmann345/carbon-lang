// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/assign_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/assign_holdout.carbon

// --- non_dependent_struct_literal_two_specifics.carbon
library "[[@TEST_NAME]]";

class Part {
  var n: i32;
  fn Make(n: i32) -> Self { return {.n = n}; }
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n}; }
  }
}

class HolderA { var p: {.a: Part, .b: Part}; var pad: i32; }
class HolderB { var pad: i32; var p: {.a: Part, .b: Part}; }

//@dump-sem-ir-begin
fn SetP[template T: type](ref t: T) {
  t.p = {.a = Part.Make(1), .b = Part.Make(2)};
}
//@dump-sem-ir-end

fn Use(ref a: HolderA, ref b: HolderB) {
  SetP(ref a);
  SetP(ref b);
}

// --- fail_deleted_with_non_dependent_initializer.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct D {
  D(const D&);
  D(D&&);
  auto operator=(const D&) -> D& = delete;
  auto operator=(D&&) -> D& = delete;
  ~D();
  static auto Make() -> D;
};
''';

class Holder {
  var pad: i32;
  var d: Cpp.D;
}

fn SetD[template T: type](ref t: T) {
  t.d = Cpp.D.Make();
}

fn UseConcrete(ref h: Holder) {
  h.d = Cpp.D.Make();
}

fn UseTemplate(ref h: Holder) {
  SetD(ref h);
}
