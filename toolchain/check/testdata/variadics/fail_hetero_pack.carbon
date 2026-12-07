// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/variadics/fail_hetero_pack.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/variadics/fail_hetero_pack.carbon

// --- fail_missing_impl.carbon
library "[[@TEST_NAME]]";

interface Code {
  fn Get(self) -> i64;
}

class A {}
impl A as Code {
  fn Get(unused self) -> i64 { return 1; }
}

class C {}

fn ForEach[... each T: Code](... each x: each T);

fn Call(a: A, c: C) {
  // CHECK:STDERR:        ╭─┤ fail_missing_impl.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │ fn ForEach[... each T: Code](... each x: each T);
  // CHECK:STDERR:        · ────────────────────────┬────────────────────────
  // CHECK:STDERR:        ·                         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   ForEach(a, c);
  // CHECK:STDERR:        ·   ━━━━━━┳━━━━━━
  // CHECK:STDERR:        ·         ┗━━┫ error: cannot convert type `C` into type implementing `Code`
  // CHECK:STDERR:        ·            ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ForEach(a, c);
}

// --- fail_missing_member.carbon
library "[[@TEST_NAME]]";

interface Code {
  fn Get(self) -> i64;
}

fn ForEach[... each T: Code](... each x: each T) {
  // CHECK:STDERR:        ╭─┤ fail_missing_member.carbon:[[@LINE+7]]:7
  // CHECK:STDERR: ->     │   ... each x.Missing();
  // CHECK:STDERR:        ·       ━━━━━━━┳━━━━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: member name `Missing` not found in `Code`
  // CHECK:STDERR:        ·                 ┃        [MemberNameNotFoundInSpecificScope]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ... each x.Missing();
}

// --- fail_convert_element.carbon
library "[[@TEST_NAME]]";

fn Consume(x: i64);

fn ForEach[... each T: type](... each x: each T) {
  // CHECK:STDERR:        ╭─┤ fail_convert_element.carbon:[[@LINE+15]]:15
  // CHECK:STDERR:        │ fn Consume(x: i64);
  // CHECK:STDERR:        ·            ───┬──
  // CHECK:STDERR:        ·               ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   ... Consume(each x);
  // CHECK:STDERR:        ·               ┳━━━━━
  // CHECK:STDERR:        ·               ┗━━┫ error: cannot implicitly convert expression of type `each T`
  // CHECK:STDERR:        ·               │  ┃        to `i64`
  // CHECK:STDERR:        ·               │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·               ╰────┤ type `each T` does not implement interface
  // CHECK:STDERR:        ·                    │ `Core.ImplicitAs(i64)`
  // CHECK:STDERR:        ·                    │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ... Consume(each x);
}

// --- fail_each_type_not_pack.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_each_type_not_pack.carbon:[[@LINE+7]]:27
// CHECK:STDERR: ->     │ fn F[T: type](... each x: each T);
// CHECK:STDERR:        ·                           ━━━┳━━
// CHECK:STDERR:        ·                              ┗━━┫ error: `each T` does not name a pack
// CHECK:STDERR:        ·                                 ┃        [EachNameNotPack]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F[T: type](... each x: each T);

// --- fail_two_explicit_packs.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_two_explicit_packs.carbon:[[@LINE+12]]:44
// CHECK:STDERR: ->     │ fn F[... each T: type](... each x: each T, ... each y: each T);
// CHECK:STDERR:        ·                        ─────────┬────────  ┳━━
// CHECK:STDERR:        ·                                 │          ┗━━┫ error: parameter list can
// CHECK:STDERR:        ·                                 │             ┃        contain at most one pack
// CHECK:STDERR:        ·                                 │             ┃        expansion pattern
// CHECK:STDERR:        ·                                 │             ┃        [MultiplePackExpansionPatterns]
// CHECK:STDERR:        ·                                 ╰───────────────┤ previous pack expansion
// CHECK:STDERR:        ·                                                 │ pattern is here
// CHECK:STDERR:        ·                                                 │ [PreviousPackExpansionPattern]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F[... each T: type](... each x: each T, ... each y: each T);

// --- fail_binding_type_error.carbon
library "[[@TEST_NAME]]";

interface Code {}
interface Other {}

class Box(unused T: Other) {}

// CHECK:STDERR:        ╭─┤ fail_binding_type_error.carbon:[[@LINE+15]]:43
// CHECK:STDERR:        │ class Box(unused T: Other) {}
// CHECK:STDERR:        ·                  ────┬───
// CHECK:STDERR:        ·                      ╰──┤ initializing generic parameter `T` declared here
// CHECK:STDERR:        ·                         │ [InitializingGenericParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn F[... each T: Code](... unused each x: Box(each T)) {}
// CHECK:STDERR:        ·                                           ┳━━━━━━━━━━
// CHECK:STDERR:        ·                                           ┗━━┫ error: cannot convert type
// CHECK:STDERR:        ·                                              ┃        `each T` that implements
// CHECK:STDERR:        ·                                              ┃        `Code` into type
// CHECK:STDERR:        ·                                              ┃        implementing `Other`
// CHECK:STDERR:        ·                                              ┃        [ConversionFailureFacetToFacet]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F[... each T: Code](... unused each x: Box(each T)) {}

// --- fail_binding_type_name_error.carbon
library "[[@TEST_NAME]]";

interface Code {}

// CHECK:STDERR:        ╭─┤ fail_binding_type_name_error.carbon:[[@LINE+7]]:43
// CHECK:STDERR: ->     │ fn F[... each T: Code](... unused each x: Missing(each T)) {}
// CHECK:STDERR:        ·                                           ━━┳━━━━
// CHECK:STDERR:        ·                                             ┗━━┫ error: name `Missing` not found
// CHECK:STDERR:        ·                                                ┃        [NameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F[... each T: Code](... unused each x: Missing(each T)) {}

// --- fail_let_binding_type_error.carbon
library "[[@TEST_NAME]]";

interface Code {}

fn F[... each T: Code](t: (... each T)) {
  // CHECK:STDERR:        ╭─┤ fail_let_binding_type_error.carbon:[[@LINE+6]]:27
  // CHECK:STDERR: ->     │   let (... unused each y: Missing(each T)) = t;
  // CHECK:STDERR:        ·                           ━━━┳━━━
  // CHECK:STDERR:        ·                              ┗━━┫ error: name `Missing` not found [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let (... unused each y: Missing(each T)) = t;
}

// --- fail_let_file_scope_binding_type_error.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_let_file_scope_binding_type_error.carbon:[[@LINE+6]]:25
// CHECK:STDERR: ->     │ let (... unused each y: Missing) = ();
// CHECK:STDERR:        ·                         ━━━┳━━━
// CHECK:STDERR:        ·                            ┗━━┫ error: name `Missing` not found [NameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
let (... unused each y: Missing) = ();
