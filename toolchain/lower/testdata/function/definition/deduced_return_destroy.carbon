// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/function/definition/deduced_return_destroy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/function/definition/deduced_return_destroy.carbon

// --- return_then_returned_var.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

// The return type is deduced at the `returned var`, which converts the earlier
// `return`. The `return`'s temporary is destroyed once, before it returns.
fn F() -> auto {
  return Cpp.C.Make().Get();
  returned var r: i32 = 0;
  return var;
}

fn Use() -> i32 {
  return F();
}

// --- let_before_return.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

// The `let`'s temporary is destroyed once on each path. The return type is
// deduced at the end of the function, from both `return`s.
fn F(b: bool) -> auto {
  let x: Cpp.C = Cpp.C.Make();
  if (b) {
    return x.Get();
  }
  return 0 as i32;
}

fn Use() -> i32 {
  return F(true);
}

// --- let_before_returned_var.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

// The `let`'s temporary is destroyed once on each path. The return type is
// deduced at the `returned var`, which converts the earlier `return`.
fn F(b: bool) -> auto {
  let x: Cpp.C = Cpp.C.Make();
  if (b) {
    return x.Get();
  }
  returned var r: i32 = 0;
  return var;
}

fn Use() -> i32 {
  return F(true);
}

// --- two_returns_temporary_last.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

// The return type is deduced at the end of the function, from both `return`s.
// Only the second `return` makes a temporary, and it is destroyed once, on its
// own path.
fn F(b: bool) -> auto {
  if (b) {
    return 1 as i32;
  }
  return Cpp.C.Make().Get();
}

fn Use() -> i32 {
  return F(true);
}

// --- template_two_returns.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

// Each `return` makes its own temporary in the specific. Each is destroyed
// once, on its own path.
fn Template[template T: type](unused ref a: T, b: bool) -> auto {
  if (b) {
    return T.Make().Get();
  }
  // CHECK:STDERR:        ╭─┤ template_two_returns.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │     return T.Make().Get();
  // CHECK:STDERR:        ·            ───────┬──────
  // CHECK:STDERR:        ·                   ╰──┤ return type previously deduced as `<dependent type>` here
  // CHECK:STDERR:        ·                      │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        │   }
  // CHECK:STDERR: ->     │   return T.Make().Get();
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: deduced return type `<dependent type>` does not match
  // CHECK:STDERR:        ·             ┃        return type deduced earlier
  // CHECK:STDERR:        ·             ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return T.Make().Get();
}

fn Use(ref c: Cpp.C) -> i32 {
  return Template(ref c, true);
}

