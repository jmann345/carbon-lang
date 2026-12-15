// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/optional/fail_compare.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/optional/fail_compare.carbon

// Fork: what `Core.Optional(T)` comparison does not accept; a built-in pointer
// payload, which it accepts; two subsumed specializations, diagnosed where
// used; and one unused subsumed specialization that compiles although p5337
// makes it an error.

// --- fail_not_eq.carbon

library "[[@TEST_NAME]]";

class NoEq {
  var v: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.v = self.v}; }
  }
}

fn F(a: Core.Optional(NoEq), b: Core.Optional(NoEq)) -> bool {
  // CHECK:STDERR:        ╭─┤ fail_not_eq.carbon:[[@LINE+10]]:10
  // CHECK:STDERR: ->     │   return a == b;
  // CHECK:STDERR:        ·          ┳━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot access member of interface
  // CHECK:STDERR:        ·             ┃        `Core.EqWith(Core.Optional(NoEq as Core.OptionalStorage))`
  // CHECK:STDERR:        ·             ┃        in type `Core.Optional(NoEq as Core.OptionalStorage)` that
  // CHECK:STDERR:        ·             ┃        does not implement that interface
  // CHECK:STDERR:        ·             ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return a == b;
}

// --- pointer.carbon

library "[[@TEST_NAME]]";

fn F(a: Core.Optional(i32*), b: Core.Optional(i32*)) -> bool {
  return a == b;
}

// --- fail_value_operand.carbon

library "[[@TEST_NAME]]";

fn F(a: Core.Optional(i32), b: i32) -> bool {
  // CHECK:STDERR:        ╭─┤ fail_value_operand.carbon:[[@LINE+9]]:10
  // CHECK:STDERR: ->     │   return a == b;
  // CHECK:STDERR:        ·          ┳━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot access member of interface `Core.EqWith(i32)` in
  // CHECK:STDERR:        ·             ┃        type `Core.Optional(i32 as Core.OptionalStorage)` that does
  // CHECK:STDERR:        ·             ┃        not implement that interface
  // CHECK:STDERR:        ·             ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return a == b;
}

// --- fail_different_payloads.carbon

library "[[@TEST_NAME]]";

fn F(a: Core.Optional(i32), b: Core.Optional(i64)) -> bool {
  // CHECK:STDERR:        ╭─┤ fail_different_payloads.carbon:[[@LINE+10]]:10
  // CHECK:STDERR: ->     │   return a == b;
  // CHECK:STDERR:        ·          ┳━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot access member of interface
  // CHECK:STDERR:        ·             ┃        `Core.EqWith(Core.Optional(i64 as Core.OptionalStorage))`
  // CHECK:STDERR:        ·             ┃        in type `Core.Optional(i32 as Core.OptionalStorage)` that
  // CHECK:STDERR:        ·             ┃        does not implement that interface
  // CHECK:STDERR:        ·             ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return a == b;
}

// --- fail_generic_without_copy.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_generic_without_copy.carbon:[[@LINE+31]]:21
// CHECK:STDERR: ->     │ fn F[T: Core.Eq](a: Core.Optional(T), b: Core.Optional(T)) -> bool {
// CHECK:STDERR:        ·                     ┳━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                     ┗━━┫ error: cannot convert type `T` that implements
// CHECK:STDERR:        ·                        ┃        `Core.Eq` into type implementing
// CHECK:STDERR:        ·                        ┃        `Core.OptionalStorage`
// CHECK:STDERR:        ·                        ┃        [ConversionFailureFacetToFacet]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/optional.carbon
// CHECK:STDERR:        │ class Optional(T: OptionalStorage) {
// CHECK:STDERR:        ·                ─────────┬────────
// CHECK:STDERR:        ·                         ╰──┤ initializing generic parameter `T` declared here
// CHECK:STDERR:        ·                            │ [InitializingGenericParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_generic_without_copy.carbon:[[@LINE+16]]:42
// CHECK:STDERR: ->     │ fn F[T: Core.Eq](a: Core.Optional(T), b: Core.Optional(T)) -> bool {
// CHECK:STDERR:        ·                                          ┳━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                          ┗━━┫ error: cannot convert type `T`
// CHECK:STDERR:        ·                                             ┃        that implements `Core.Eq`
// CHECK:STDERR:        ·                                             ┃        into type implementing
// CHECK:STDERR:        ·                                             ┃        `Core.OptionalStorage`
// CHECK:STDERR:        ·                                             ┃        [ConversionFailureFacetToFacet]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/optional.carbon
// CHECK:STDERR:        │ class Optional(T: OptionalStorage) {
// CHECK:STDERR:        ·                ─────────┬────────
// CHECK:STDERR:        ·                         ╰──┤ initializing generic parameter `T` declared here
// CHECK:STDERR:        ·                            │ [InitializingGenericParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F[T: Core.Eq](a: Core.Optional(T), b: Core.Optional(T)) -> bool {
  return a == b;
}

// --- fail_specialize.carbon

library "[[@TEST_NAME]]";

class Q {
  var v: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.v = self.v}; }
  }
}

impl Q as Core.EqWith(Q) {
  fn Equal(self, other: Q) -> bool { return self.v == other.v; }
  fn NotEqual(self, other: Q) -> bool { return self.v != other.v; }
}

// CHECK:STDERR:        ╭─┤ fail_specialize.carbon:[[@LINE+13]]:1
// CHECK:STDERR: ->     │ impl Core.Optional(Q) as Core.EqWith(Core.Optional(Q)) {
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                             ┗━━┫ error: `impl` will never be used
// CHECK:STDERR:        ·                                ┃        [ImplFinalOverlapsNonFinal]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/optional.carbon
// CHECK:STDERR:        │ final impl forall [T: Destroy & OptionalStorage & Eq]
// CHECK:STDERR:        · ────────────────────┬────────────────────────────────
// CHECK:STDERR:        ·                     ╰──┤ `final impl` declared here would always be used instead
// CHECK:STDERR:        ·                        │ [ImplFinalOverlapsNonFinalNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl Core.Optional(Q) as Core.EqWith(Core.Optional(Q)) {
  fn Equal(self, unused other: Core.Optional(Q)) -> bool {
    return self.HasValue();
  }
  fn NotEqual(self, unused other: Core.Optional(Q)) -> bool {
    return not self.HasValue();
  }
}

fn F(a: Core.Optional(Q), b: Core.Optional(Q)) -> bool {
  return a == b;
}

// --- fail_specialize_pointer_payload.carbon

library "[[@TEST_NAME]]";

class C {
  var v: i32;
}

// `C*` is `Core.Eq` through the prelude's impl for every pointer type, so the
// prelude's `final` impl for `Core.Optional(T)` matches `Core.Optional(C*)` and
// the impl below is never selected. A library changes `==` on
// `Core.Optional(C*)` with `impl C* as Core.EqWith(C*)`.
// CHECK:STDERR:        ╭─┤ fail_specialize_pointer_payload.carbon:[[@LINE+13]]:1
// CHECK:STDERR: ->     │ impl Core.Optional(C*) as Core.EqWith(Core.Optional(C*)) {
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                              ┗━━┫ error: `impl` will never be used
// CHECK:STDERR:        ·                                 ┃        [ImplFinalOverlapsNonFinal]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/optional.carbon
// CHECK:STDERR:        │ final impl forall [T: Destroy & OptionalStorage & Eq]
// CHECK:STDERR:        · ────────────────────┬────────────────────────────────
// CHECK:STDERR:        ·                     ╰──┤ `final impl` declared here would always be used instead
// CHECK:STDERR:        ·                        │ [ImplFinalOverlapsNonFinalNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl Core.Optional(C*) as Core.EqWith(Core.Optional(C*)) {
  fn Equal(self, unused other: Core.Optional(C*)) -> bool {
    return self.HasValue();
  }
  fn NotEqual(self, unused other: Core.Optional(C*)) -> bool {
    return not self.HasValue();
  }
}

fn F(a: Core.Optional(C*), b: Core.Optional(C*)) -> bool {
  return a == b;
}

// --- todo_fail_specialize_unused.carbon

library "[[@TEST_NAME]]";

// TODO: p5337 makes a non-final impl that a `final` impl subsumes an error at
// its declaration; the toolchain diagnoses it only where it is used
// (`fail_specialize` above), so this declaration alone compiles (W-179).

class R {
  var v: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.v = self.v}; }
  }
}

impl R as Core.EqWith(R) {
  fn Equal(self, other: R) -> bool { return self.v == other.v; }
  fn NotEqual(self, other: R) -> bool { return self.v != other.v; }
}

impl Core.Optional(R) as Core.EqWith(Core.Optional(R)) {
  fn Equal(self, unused other: Core.Optional(R)) -> bool {
    return self.HasValue();
  }
  fn NotEqual(self, unused other: Core.Optional(R)) -> bool {
    return not self.HasValue();
  }
}
