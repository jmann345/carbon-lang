// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/destroy.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/custom_witness/destruction/self_pointer.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/custom_witness/destruction/self_pointer.carbon

// The lookups that build a destroy witness for a class aren't compared, by the
// termination rule, with the lookup that asked for the witness. So a class
// that reaches itself through a pointer can be destroyed.

// --- self_pointer.carbon
library "[[@TEST_NAME]]";

class N { var next: N*; }

fn F() { N as Core.Destroy; }

// --- mutual_pointers.carbon
library "[[@TEST_NAME]]";

class B;
class A { var b: B*; }
class B { var a: A*; }

fn F() {
  A as Core.Destroy;
  B as Core.Destroy;
}

// --- pointer_with_destroyed_field.carbon
library "[[@TEST_NAME]]";

class Loud {
  var v: ();
  // CHECK:STDERR:        ╭─┤ pointer_with_destroyed_field.carbon:[[@LINE+7]]:36
  // CHECK:STDERR: ->     │   impl as Core.DestroyImpl { fn Op(ref self) {} }
  // CHECK:STDERR:        ·                                    ━━━━┳━━━
  // CHECK:STDERR:        ·                                        ┗━━┫ warning: binding `self` unused
  // CHECK:STDERR:        ·                                           ┃          [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  impl as Core.DestroyImpl { fn Op(ref self) {} }
}
class Q { var next: Q*; var l: Loud; }

fn F() { Q as Core.Destroy; }

// --- pointer_in_aggregates.carbon
library "[[@TEST_NAME]]";

class T { var next: (T*, ()); }
class S { var s: {.p: S*}; }
class C { var next: const (C*); }

fn F() {
  T as Core.Destroy;
  S as Core.Destroy;
  C as Core.Destroy;
}

// --- pointer_in_generic_class.carbon
library "[[@TEST_NAME]]";

class Link(T: type) { var value: T*; }
class Node { var next: Link(Node); }

fn F() { Node as Core.Destroy; }
