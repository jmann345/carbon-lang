// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/probe_destroy_lane.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/probe_destroy_lane.carbon

// --- cases.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  auto Ok() const -> bool;
  static auto Make() -> C;
};
''';

fn Concrete(b: bool) -> bool {
  let x: Cpp.C = Cpp.C.Make();
  if (b and Cpp.C.Make().Ok()) {
    return x.Ok();
  }
  return Cpp.C.Make().Get() == 1;
}

fn InReturn[template T: type](unused ref a: T) -> i32 {
  return T.Make().Get();
}

fn LetExtended[template T: type](unused ref a: T, b: bool) -> bool {
  let x: T = T.Make();
  if (b) {
    return x.Ok();
  }
  return false;
}

fn AndOperand[template T: type](unused ref a: T, b: bool) -> bool {
  return b and T.Make().Ok();
}

fn IfArms[template T: type](unused ref a: T, b: bool) -> i32 {
  return if b then T.Make().Get() else 0;
}

fn LoopCondition[template T: type](unused ref a: T) {
  while (T.Make().Ok()) {
    if (T.Make().Ok()) {
      break;
    }
  }
}

fn F(ref c: Cpp.C, b: bool) {
  Concrete(b);
  InReturn(ref c);
  LetExtended(ref c, b);
  AndOperand(ref c, b);
  IfArms(ref c, b);
  LoopCondition(ref c);
}
