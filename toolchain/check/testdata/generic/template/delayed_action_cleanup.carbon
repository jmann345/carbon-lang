// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/delayed_action_cleanup.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/delayed_action_cleanup.carbon

// --- deduced_return_formed_in_caller.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

// The specific is formed while `F`'s call is checked, because its return type
// is deduced. The temporary that `T.Make()` makes must not be cleaned up by
// `F`'s statement.
fn Deduced[template T: type](ref a: T) -> auto {
  //@dump-sem-ir-begin
  T.Make().Get();
  //@dump-sem-ir-end
  return a.Get();
}

fn F(ref c: Cpp.C) -> i32 {
  //@dump-sem-ir-begin
  let n: i32 = Deduced(ref c);
  //@dump-sem-ir-end
  return n;
}

// --- deduced_return_formed_in_condition.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

fn Deduced[template T: type](ref a: T) -> auto {
  T.Make().Get();
  return a.Get();
}

fn F(ref c: Cpp.C) -> i32 {
  //@dump-sem-ir-begin
  if (Deduced(ref c) == 1) {
    return 1;
  }
  //@dump-sem-ir-end
  return 0;
}

// --- nested_deduced_return.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

fn Inner[template T: type](ref a: T) -> auto {
  T.Make().Get();
  return a.Get();
}

// Forming `Outer`'s specific forms `Inner`'s specific too.
fn Outer[template T: type](ref a: T) -> auto {
  T.Make().Get();
  return Inner(ref a);
}

fn F(ref c: Cpp.C) -> i32 {
  //@dump-sem-ir-begin
  let n: i32 = Outer(ref c);
  //@dump-sem-ir-end
  return n;
}

// --- deduced_return_with_assignment.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

// The assignment destroys its own temporary inside the specific.
fn AssignDeduced[template T: type](ref a: T) -> auto {
  //@dump-sem-ir-begin
  a = T.Make();
  //@dump-sem-ir-end
  return a.Get();
}

fn F(ref c: Cpp.C) -> i32 {
  //@dump-sem-ir-begin
  let n: i32 = AssignDeduced(ref c);
  //@dump-sem-ir-end
  return n;
}

// --- caller_temporary_in_same_statement.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

fn Deduced[template T: type](ref a: T) -> auto {
  T.Make().Get();
  return a.Get();
}

// `F`'s statement makes a temporary of its own before it forms the specific,
// and still destroys it.
fn F(ref c: Cpp.C) -> i32 {
  //@dump-sem-ir-begin
  let n: i32 = Cpp.C.Make().Get() + Deduced(ref c);
  //@dump-sem-ir-end
  return n;
}

// --- deduced_return_with_temporary_in_return.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

fn Deduced[template T: type](unused ref a: T) -> auto {
  //@dump-sem-ir-begin
  return T.Make().Get();
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C) -> i32 {
  //@dump-sem-ir-begin
  let n: i32 = Deduced(ref c);
  //@dump-sem-ir-end
  return n;
}

// --- todo_discarded_temporary_not_destroyed.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

fn Concrete() {
  //@dump-sem-ir-begin
  Cpp.C.Make();
  //@dump-sem-ir-end
}

// TODO: Destroy the temporaries that `T.Make()` makes, as `Concrete` does.
fn Discard[template T: type](unused ref a: T) {
  //@dump-sem-ir-begin
  T.Make();
  //@dump-sem-ir-end
}

fn MemberOfTemporary[template T: type](unused ref a: T) {
  //@dump-sem-ir-begin
  T.Make().Get();
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C) {
  Discard(ref c);
  MemberOfTemporary(ref c);
}
