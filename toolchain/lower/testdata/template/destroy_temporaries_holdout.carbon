// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/destroy_temporaries_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/destroy_temporaries_holdout.carbon

// --- scope_end_and_break.carbon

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

fn Template[template T: type](unused ref a: T, b: bool) {
  while (b) {
    let x: T = T.Make();
    if (x.Ok()) {
      break;
    }
  }
}

fn Concrete(b: bool) {
  while (b) {
    let x: Cpp.C = Cpp.C.Make();
    if (x.Ok()) {
      break;
    }
  }
}

fn F(ref c: Cpp.C, b: bool) {
  Template(ref c, b);
  Concrete(b);
}

// --- continue_path.carbon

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

fn Template[template T: type](unused ref a: T, b: bool) {
  while (b) {
    let x: T = T.Make();
    if (x.Ok()) {
      continue;
    }
    x.Get();
  }
}

fn Concrete(b: bool) {
  while (b) {
    let x: Cpp.C = Cpp.C.Make();
    if (x.Ok()) {
      continue;
    }
    x.Get();
  }
}

fn F(ref c: Cpp.C, b: bool) {
  Template(ref c, b);
  Concrete(b);
}

// --- nested_specific.carbon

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

fn Inner[template T: type](unused ref a: T) -> auto {
  return T.Make().Get();
}

fn Outer[template T: type](ref a: T) -> i32 {
  return Inner(ref a) + T.Make().Get();
}

fn Concrete() -> i32 {
  return Cpp.C.Make().Get() + Cpp.C.Make().Get();
}

fn F(ref c: Cpp.C) {
  Outer(ref c);
  Concrete();
}
