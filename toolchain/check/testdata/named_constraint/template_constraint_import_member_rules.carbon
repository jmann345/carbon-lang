// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/named_constraint/template_constraint_import_member_rules.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/named_constraint/template_constraint_import_member_rules.carbon

// The member rules of docs/design/generics/template_constraints.md, "Member
// requirements" and "Definition-time checking", with the constraint (and, in
// `generic_self`, the satisfying generic class) imported from another library.
// Each requirement is an import-ref that is loaded before it is compared, and
// each note on a requirement points into the library that declares it.

// --- a.carbon
library "[[@TEST_NAME]]";

template constraint HasGet {
  fn Get(self) -> i32;
}

template constraint HasMake {
  fn Make(x: Self) -> i32;
}

class Box(T: type) {
  fn Get(unused self) -> i32 { return 2; }
}

// --- generic_self.carbon
library "[[@TEST_NAME]]";

import library "a";

fn CallGet[template T: HasGet](x: T) -> i32 { return x.Get(); }

fn Test(b: Box(i32)) -> i32 { return CallGet(b); }

// --- method_for_no_self.carbon
library "[[@TEST_NAME]]";

import library "a";

class C {
  fn Make(unused self) -> i32 { return 1; }
}

fn CallMake[template T: HasMake](x: T) -> i32 { return T.Make(x); }

fn Test(c: C) -> i32 { return CallMake(c); }

// --- fail_private.carbon
library "[[@TEST_NAME]]";

import library "a";

class P {
  private fn Get(unused self) -> i32 { return 1; }
}

fn CallGet[template T: HasGet](x: T) -> i32 { return x.Get(); }

// CHECK:STDERR:        ╭─┤ fail_private.carbon:[[@LINE+22]]:31
// CHECK:STDERR:        │ fn CallGet[template T: HasGet](x: T) -> i32 { return x.Get(); }
// CHECK:STDERR:        · ──────────────────────┬──────────────────────
// CHECK:STDERR:        ·                       ╰──┤ while deducing parameters of generic declared here
// CHECK:STDERR:        ·                          │ [DeductionGenericHere]
// CHECK:STDERR:        │
// CHECK:STDERR: ->     │ fn Test(p: P) -> i32 { return CallGet(p); }
// CHECK:STDERR:        ·                               ┳━━━━━━━━━
// CHECK:STDERR:        ·                               ┗━━┫ error: cannot convert type `P` into type
// CHECK:STDERR:        ·                               │  ┃        implementing `HasGet`
// CHECK:STDERR:        ·                               │  ┃        [ConversionFailureTypeToFacet]
// CHECK:STDERR:        ·                               ╰────┤ member `Get` of type `P` is private here
// CHECK:STDERR:        ·                                    │ and cannot satisfy template constraint
// CHECK:STDERR:        ·                                    │ `HasGet`
// CHECK:STDERR:        ·                                    │ [StructuralMemberInaccessible]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ a.carbon
// CHECK:STDERR:        │   fn Get(self) -> i32;
// CHECK:STDERR:        ·   ──────────┬─────────
// CHECK:STDERR:        ·             ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Test(p: P) -> i32 { return CallGet(p); }

// --- fail_alias_of_requirement.carbon
library "[[@TEST_NAME]]";

import library "a";

class R {
  alias Get = HasGet.Get;
}

fn CallGet[template T: HasGet](x: T) -> i32 { return x.Get(); }

// CHECK:STDERR:        ╭─┤ fail_alias_of_requirement.carbon:[[@LINE+22]]:31
// CHECK:STDERR:        │ fn CallGet[template T: HasGet](x: T) -> i32 { return x.Get(); }
// CHECK:STDERR:        · ──────────────────────┬──────────────────────
// CHECK:STDERR:        ·                       ╰──┤ while deducing parameters of generic declared here
// CHECK:STDERR:        ·                          │ [DeductionGenericHere]
// CHECK:STDERR:        │
// CHECK:STDERR: ->     │ fn Test(r: R) -> i32 { return CallGet(r); }
// CHECK:STDERR:        ·                               ┳━━━━━━━━━
// CHECK:STDERR:        ·                               ┗━━┫ error: cannot convert type `R` into type
// CHECK:STDERR:        ·                               │  ┃        implementing `HasGet`
// CHECK:STDERR:        ·                               │  ┃        [ConversionFailureTypeToFacet]
// CHECK:STDERR:        ·                               ╰────┤ name `Get` in type `R` refers to a
// CHECK:STDERR:        ·                                    │ requirement of template constraint
// CHECK:STDERR:        ·                                    │ `HasGet`, not to a member of the type
// CHECK:STDERR:        ·                                    │ [StructuralMemberIsRequirement]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ a.carbon
// CHECK:STDERR:        │   fn Get(self) -> i32;
// CHECK:STDERR:        ·   ──────────┬─────────
// CHECK:STDERR:        ·             ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Test(r: R) -> i32 { return CallGet(r); }

// --- fail_member_signature_error.carbon
library "[[@TEST_NAME]]";

import library "a";

class E {
  // CHECK:STDERR:        ╭─┤ fail_member_signature_error.carbon:[[@LINE+7]]:26
  // CHECK:STDERR: ->     │   fn Get(unused self) -> Undefined { return 1; }
  // CHECK:STDERR:        ·                          ━━━━┳━━━━
  // CHECK:STDERR:        ·                              ┗━━┫ error: name `Undefined` not found
  // CHECK:STDERR:        ·                                 ┃        [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Get(unused self) -> Undefined { return 1; }
}

fn CallGet[template T: HasGet](x: T) -> i32 { return x.Get(); }

fn Test(e: E) -> i32 { return CallGet(e); }
