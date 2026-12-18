// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/choice/generic_copy_destroy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/choice/generic_copy_destroy.carbon

// Copy and destruction of a generic choice whose self is symbolic: the copy and
// destroy witnesses are built per specific, not in the generic, and the payload
// rule that makes that safe is checked per specific.

// --- symbolic_var.carbon
library "[[@TEST_NAME]]";

choice Opt(T: type) {
  Some(value: T),
  None
}

//@dump-sem-ir-begin
fn Keep[T: type](o: Opt(T)) -> Opt(T) {
  var local: Opt(T) = o;
  return local;
}

fn Outer[U: type](o: Opt(U)) -> Opt(U) {
  return Keep(o);
}

fn Run() -> i32 {
  var a: Opt(i32) = Outer(Opt(i32).Some(7));
  match (a) {
    case .Some(v: i32) => { return v - 7; }
    case .None => { return 1; }
  }
  return 2;
}
//@dump-sem-ir-end

// --- adapter_payload.carbon
library "[[@TEST_NAME]]";

class A {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

choice Opt(T: type) {
  Some(value: T),
  None
}

fn Keep[T: type](o: Opt(T)) -> Opt(T) {
  var local: Opt(T) = o;
  return local;
}

//@dump-sem-ir-begin
fn Concrete() -> Opt(A) {
  var c: Opt(A) = Opt(A).None;
  return c;
}

fn ThroughGeneric(o: Opt(A)) -> Opt(A) {
  return Keep(o);
}
//@dump-sem-ir-end

// --- fail_nontrivial_through_generic.carbon
library "[[@TEST_NAME]]";

class C {}

choice Opt(T: type) {
  Some(value: T),
  None
}

fn Keep[T: type](o: Opt(T)) -> Opt(T) {
  var local: Opt(T) = o;
  return local;
}

fn F(o: Opt(C)) -> Opt(C) {
  return Keep(o);
}
