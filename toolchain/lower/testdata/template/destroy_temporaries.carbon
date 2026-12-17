// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/destroy_temporaries.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/destroy_temporaries.carbon

// --- in_return.carbon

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

fn Template[template T: type](unused ref a: T) -> i32 {
  return T.Make().Get();
}

fn Concrete() -> i32 {
  return Cpp.C.Make().Get();
}

fn F(ref c: Cpp.C) {
  Template(ref c);
  Concrete();
}

// --- let_extended.carbon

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

fn Template[template T: type](unused ref a: T, b: bool) -> bool {
  let x: T = T.Make();
  if (b) {
    return x.Ok();
  }
  return false;
}

fn Concrete(b: bool) -> bool {
  let x: Cpp.C = Cpp.C.Make();
  if (b) {
    return x.Ok();
  }
  return false;
}

fn F(ref c: Cpp.C, b: bool) {
  Template(ref c, b);
  Concrete(b);
}

// --- and_operand.carbon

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

fn Template[template T: type](unused ref a: T, b: bool) -> bool {
  return b and T.Make().Ok();
}

fn Concrete(b: bool) -> bool {
  return b and Cpp.C.Make().Ok();
}

fn F(ref c: Cpp.C, b: bool) {
  Template(ref c, b);
  Concrete(b);
}

// --- if_expr_operand.carbon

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

fn Template[template T: type](unused ref a: T, b: bool) -> i32 {
  return if b then T.Make().Get() else 0;
}

fn Concrete(b: bool) -> i32 {
  return if b then Cpp.C.Make().Get() else 0;
}

fn F(ref c: Cpp.C, b: bool) {
  Template(ref c, b);
  Concrete(b);
}

// --- loop_with_break.carbon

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

fn Template[template T: type](unused ref a: T) {
  while (T.Make().Ok()) {
    if (T.Make().Ok()) {
      break;
    }
  }
}

fn Concrete() {
  while (Cpp.C.Make().Ok()) {
    if (Cpp.C.Make().Ok()) {
      break;
    }
  }
}

fn F(ref c: Cpp.C) {
  Template(ref c);
  Concrete();
}
