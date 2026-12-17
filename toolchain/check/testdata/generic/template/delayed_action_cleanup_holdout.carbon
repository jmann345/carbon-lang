// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/delayed_action_cleanup_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/delayed_action_cleanup_holdout.carbon

// --- class_completed_in_statement.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

// Completing `Box(Cpp.C)` inside `F`'s statement evaluates the class's
// definition block there, with no deduced return type involved. The temporary
// that `T.Make()` makes in the field's type must not be cleaned up by `F`.
class Box(template T: type) {
  var n: typeof(T.Make().Get());
}

fn F() -> i32 {
  //@dump-sem-ir-begin
  let b: Box(Cpp.C) = {.n = 1};
  //@dump-sem-ir-end
  return b.n;
}

// --- fail_error_in_specific_formed_in_caller.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

// The specific fails after its first action made a temporary, while `F`'s
// statement holds a temporary of its own.
fn Bad[template T: type](ref a: T) -> auto {
  T.Make().Missing();
  return a.Get();
}

fn F(ref c: Cpp.C) -> i32 {
  //@dump-sem-ir-begin
  let n: i32 = Cpp.C.Make().Get() + Bad(ref c);
  //@dump-sem-ir-end
  return n;
}

// --- pack_iterations_formed_in_caller.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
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

// Forming the specific inside `F`'s statement evaluates the definition block
// again for each element of the pack (`TryEvalPackIterationsForSpecific`), so
// `U.Make()` makes a temporary per element there.
fn Pack[template U: type, ... each T: HasV](ref u: U, ... each x: each T) -> auto {
  ... Consume(U.Make().Get(), each x.V());
  return u.Get();
}

fn F(ref c: Cpp.C) -> i32 {
  //@dump-sem-ir-begin
  let n: i32 = Pack(ref c, 1 as i32, 2 as i32);
  //@dump-sem-ir-end
  return n;
}
