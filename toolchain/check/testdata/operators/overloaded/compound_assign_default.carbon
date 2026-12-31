// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/overloaded/compound_assign_default.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/overloaded/compound_assign_default.carbon

// When a type provides both an assignment and a binary operator `$`, so that
// `a = a $ b;` is valid, `a $= b;` is valid too (docs/design/assignment.md,
// "Defaults").

// --- default_from_op_and_assign.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
  impl as Core.AssignWith(Self) { fn Op(ref self, c: Self) { self.n = c.n; } }
  impl as Core.AddWith(i32) where .Result = Self {
    fn Op(self, k: i32) -> Self { return {.n = self.n + k}; }
  }
  impl as Core.SubWith(Self) where .Result = Self {
    fn Op(self, c: Self) -> Self { return {.n = self.n - c.n}; }
  }
  impl as Core.MulWith(Self) where .Result = Self {
    fn Op(self, c: Self) -> Self { return {.n = self.n * c.n}; }
  }
  impl as Core.DivWith(Self) where .Result = Self {
    fn Op(self, c: Self) -> Self { return {.n = self.n / c.n}; }
  }
  impl as Core.ModWith(Self) where .Result = Self {
    fn Op(self, c: Self) -> Self { return {.n = self.n % c.n}; }
  }
}

fn F(ref a: C, b: C, k: i32) {
  a += k;
  a -= b;
  a *= b;
  a /= b;
  a %= b;
}

// The default is a constraint like any other `impl`.
fn G[T: Core.AddAssignWith(i32)](ref a: T, k: i32) { a += k; }

fn CallG(ref a: C, k: i32) { G(ref a, k); }

// --- bitwise_default_from_op_and_assign.carbon

library "[[@TEST_NAME]]";

class M {
  var n: i32;
  impl as Core.AssignWith(Self) { fn Op(ref self, m: Self) { self.n = m.n; } }
  impl as Core.BitAndWith(Self) where .Result = Self {
    fn Op(self, m: Self) -> Self { return {.n = self.n & m.n}; }
  }
  impl as Core.BitOrWith(Self) where .Result = Self {
    fn Op(self, m: Self) -> Self { return {.n = self.n | m.n}; }
  }
  impl as Core.BitXorWith(Self) where .Result = Self {
    fn Op(self, m: Self) -> Self { return {.n = self.n ^ m.n}; }
  }
  impl as Core.LeftShiftWith(i32) where .Result = Self {
    fn Op(self, k: i32) -> Self { return {.n = self.n << k}; }
  }
  impl as Core.RightShiftWith(i32) where .Result = Self {
    fn Op(self, k: i32) -> Self { return {.n = self.n >> k}; }
  }
}

fn F(ref a: M, b: M, k: i32) {
  a &= b;
  a |= b;
  a ^= b;
  a <<= k;
  a >>= k;
}

fn G[T: Core.BitXorAssignWith(i32)](ref a: T, k: i32) { a ^= k; }

class X {
  var n: i32;
  impl as Core.AssignWith(Self) { fn Op(ref self, x: Self) { self.n = x.n; } }
  impl as Core.BitXorWith(i32) where .Result = Self {
    fn Op(self, k: i32) -> Self { return {.n = self.n ^ k}; }
  }
}

fn CallG(ref a: X, k: i32) { G(ref a, k); }

// --- own_impl_takes_precedence.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
  impl as Core.AssignWith(Self) { fn Op(ref self, c: Self) { self.n = c.n; } }
  impl as Core.AddWith(Self) where .Result = Self {
    fn Op(self, c: Self) -> Self { return {.n = self.n + c.n}; }
  }
  impl as Core.AddAssignWith(Self) { fn Op(ref self, c: Self) { self.n += c.n; } }
}

fn F(ref a: C, b: C) { a += b; }

// --- fail_no_assignment.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
  impl as Core.AddWith(Self) where .Result = Self {
    fn Op(self, c: Self) -> Self { return {.n = self.n + c.n}; }
  }
}

fn F(ref a: C, b: C) {
  // CHECK:STDERR:        ╭─┤ fail_no_assignment.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   a += b;
  // CHECK:STDERR:        ·   ┳━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot access member of interface `Core.AddAssignWith(C)` in type
  // CHECK:STDERR:        ·      ┃        `C` that does not implement that interface
  // CHECK:STDERR:        ·      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  a += b;
}

// --- fail_result_not_assignable.carbon

library "[[@TEST_NAME]]";

class D {}

class C {
  var n: i32;
  impl as Core.AssignWith(Self) { fn Op(ref self, c: Self) { self.n = c.n; } }
  impl as Core.AddWith(Self) where .Result = D {
    fn Op(unused self, unused c: Self) -> D { return {}; }
  }
}

fn F(ref a: C, b: C) {
  // CHECK:STDERR:        ╭─┤ fail_result_not_assignable.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   a += b;
  // CHECK:STDERR:        ·   ┳━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot access member of interface `Core.AddAssignWith(C)` in type
  // CHECK:STDERR:        ·      ┃        `C` that does not implement that interface
  // CHECK:STDERR:        ·      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  a += b;
}
