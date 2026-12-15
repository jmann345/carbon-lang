// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/bool.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/builtins/pointer/eq.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/builtins/pointer/eq.carbon

// --- call_exact.carbon

library "[[@TEST_NAME]]";

class C {}

fn EqC(a: C*, b: C*) -> bool = "pointer.eq";
fn NeqC(a: C*, b: C*) -> bool = "pointer.neq";

//@dump-sem-ir-begin
fn TestC(a: C*, b: C*) -> bool {
  return EqC(a, b);
}

fn TestNeqC(a: C*, b: C*) -> bool {
  return NeqC(a, b);
}
//@dump-sem-ir-end

// --- call_generic.carbon

library "[[@TEST_NAME]]";

fn Eq[T: type](a: T*, b: T*) -> bool = "pointer.eq";
fn Neq[T: type](a: T*, b: T*) -> bool = "pointer.neq";

class C {}

//@dump-sem-ir-begin
fn TestGeneric(a: C*, b: C*) -> bool {
  return Eq(a, b);
}

fn TestGenericNeq(a: const C*, b: const C*) -> bool {
  return Neq(a, b);
}
//@dump-sem-ir-end

// --- fail_bad_decl.carbon

library "[[@TEST_NAME]]";

class A {}
class B {}

fn OneParam(a: A*) -> bool = "pointer.eq";
fn MismatchedPointee(a: A*, b: B*) -> bool = "pointer.eq";
fn WrongRet(a: A*, b: A*) -> {} = "pointer.neq";
fn NotPointers(a: A, b: A) -> bool = "pointer.neq";
fn MixedConst(a: A*, b: const A*) -> bool = "pointer.eq";
