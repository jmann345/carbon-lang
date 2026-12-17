// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/destroy_temporaries.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/destroy_temporaries.carbon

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
  //@dump-sem-ir-begin
  return T.Make().Get();
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C) -> i32 {
  return Template(ref c);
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
  //@dump-sem-ir-begin
  let x: T = T.Make();
  if (b) {
    return x.Ok();
  }
  return false;
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C, b: bool) -> bool {
  return Template(ref c, b);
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
  //@dump-sem-ir-begin
  return b and T.Make().Ok();
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C, b: bool) -> bool {
  return Template(ref c, b);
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
  //@dump-sem-ir-begin
  return if b then T.Make().Get() else 0;
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C, b: bool) -> i32 {
  return Template(ref c, b);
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
  //@dump-sem-ir-begin
  while (T.Make().Ok()) {
    if (T.Make().Ok()) {
      break;
    }
  }
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C) {
  Template(ref c);
}

// --- check_action_not_named.carbon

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

template constraint HasGet {
  fn Get(self) -> i32;
}

fn CallGet[template T: HasGet](x: T) -> i32 { return x.Get(); }

// Converting the template-dependent argument to `HasGet` adds an action that
// only checks the conversion again in the specific. It has no splice in the
// body, so the statement's destroy does not name it.
fn Template[template T: type](unused ref a: T) -> i32 {
  //@dump-sem-ir-begin
  return CallGet(T.Make());
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C) -> i32 {
  return Template(ref c);
}

// --- fail_todo_conditional_arm_not_copied.carbon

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

// A value of `T` is not a copy in the specific for `Cpp.C`, so the operand's
// value could refer into its temporaries. Concrete code reports the same
// `TODO` at the operand.
fn Template[template T: type](unused ref a: T, b: bool) -> bool {
  //@dump-sem-ir-begin
  return (if b then T.Make() else T.Make()).Ok();
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C, b: bool) -> bool {
  return Template(ref c, b);
}

// --- todo_pack_expansion_not_destroyed.carbon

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

interface HasV {
  fn V(self) -> i32;
}

impl i32 as HasV {
  fn V(self) -> i32 { return self; }
}

fn Consume(n: i32, v: i32);

// TODO: Destroy the temporary that `U.Make()` makes for each element. An action
// in a pack expansion is performed once per element, and is not destroyed.
fn Pack[template U: type, ... each T: HasV](ref u: U, ... each x: each T) -> auto {
  //@dump-sem-ir-begin
  ... Consume(U.Make().Get(), each x.V());
  return u.Get();
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C) -> i32 {
  let n: i32 = Pack(ref c, 1 as i32, 2 as i32);
  return n;
}
