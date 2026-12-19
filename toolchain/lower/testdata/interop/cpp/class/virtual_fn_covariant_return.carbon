// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_fn_covariant_return.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_fn_covariant_return.carbon

// --- covariant.h

struct R1 { int a; };
struct R2 { int b; };
struct R : R1, R2 {};

struct B {
  virtual auto f() -> R2* _Nonnull;
};

// `R2` is at a non-zero offset in `R`, so `C::f` needs a return adjustment
// from `B::f`, and C++ gives it a second slot in `C`'s primary vtable.
struct C : B {
  auto f() -> R* _Nonnull override;
};

// --- new_virtual.carbon

library "[[@TEST_NAME]]";

import Cpp library "covariant.h";

base class D {
  extend base: Cpp.C;
  virtual fn H(unused self) -> i32 { return 5; }
}

fn CallH(d: D*) -> i32 {
  return d->H();
}

fn CallF(c: Cpp.C*) -> Cpp.R* {
  return c->f();
}

// --- override.carbon

library "[[@TEST_NAME]]";

import Cpp library "covariant.h";

class E {
  extend base: Cpp.C;
  // CHECK:STDERR:        ╭─┤ override.carbon:[[@LINE+7]]:24
  // CHECK:STDERR: ->     │   override fn f(unused ref self) -> Cpp.R*;
  // CHECK:STDERR:        ·                        ━━━━┳━━━
  // CHECK:STDERR:        ·                            ┗━━┫ error: `unused` modifier without a definition
  // CHECK:STDERR:        ·                               ┃        [UnusedModifierWithoutDefinition]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn f(unused ref self) -> Cpp.R*;
}

fn CallF(e: E*) -> Cpp.R* {
  return e->f();
}
