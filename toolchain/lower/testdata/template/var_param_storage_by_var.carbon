// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/var_param_storage_by_var.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/var_param_storage_by_var.carbon

// --- by_var_ctor.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct A { A(A&&); A(const A&) = delete; ~A(); static auto Make() -> A; };
struct B { B(A); ~B(); };
''';

fn UseConcrete() {
  var unused b: Cpp.B = Cpp.A.Make();
}

fn F(template T: type) {
  var unused b: T = Cpp.A.Make();
}

fn UseTemplate() {
  F(Cpp.B);
}

// --- by_var_ctor_tuple.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct A { A(A&&); A(const A&) = delete; ~A(); static auto Make() -> A; };
struct B { B(A); ~B(); };
''';

fn UseConcrete() {
  var unused t: (Cpp.B, Cpp.B) = (Cpp.A.Make(), Cpp.A.Make());
}

fn F(template T: type) {
  var unused t: T = (Cpp.A.Make(), Cpp.A.Make());
}

fn UseTemplate() {
  F((Cpp.B, Cpp.B));
}

// --- fail_by_var_converted_arg.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct A { A(A&&); A(const A&) = delete; ~A(); static auto Make() -> A; };
struct C { C(A); C(C&&); ~C(); };
struct D { D(C); ~D(); };
''';

fn UseConcrete() {
  // CHECK:STDERR:        ╭─┤ fail_by_var_converted_arg.carbon:[[@LINE+20]]:3
  // CHECK:STDERR:        │ struct A { A(A&&); A(const A&) = delete; ~A(); static auto Make() -> A; };
  // CHECK:STDERR:        ·                    ┬
  // CHECK:STDERR:        ·                    ╰──┤ 'A' has been explicitly marked deleted here
  // CHECK:STDERR:        ·                       │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var unused d: Cpp.D = Cpp.A.Make();
  // CHECK:STDERR:        ·   ┳
  // CHECK:STDERR:        ·   ┗━━┫ error: attempt to use a deleted function [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_by_var_converted_arg.carbon:[[@LINE+9]]:3
  // CHECK:STDERR: ->     │   var unused d: Cpp.D = Cpp.A.Make();
  // CHECK:STDERR:        ·   ━━━┳━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·      ┗━━┫ error: cannot implicitly convert expression of type `Cpp.A` to `Cpp.D`
  // CHECK:STDERR:        ·      │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·      ╰────┤ type `Cpp.A` does not implement interface `Core.ImplicitAs(Cpp.D)`
  // CHECK:STDERR:        ·           │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused d: Cpp.D = Cpp.A.Make();
}

fn F(template T: type) {
  var unused d: T = Cpp.A.Make();
}

fn UseTemplate() {
  // CHECK:STDERR:        ╭─┤ fail_by_var_converted_arg.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │   var unused d: T = Cpp.A.Make();
  // CHECK:STDERR:        ·   ─────┬─────────
  // CHECK:STDERR:        ·        ╰──┤ cannot implicitly convert expression of type `Cpp.A` to `Cpp.D`
  // CHECK:STDERR:        ·        │  │ [ConversionFailure]
  // CHECK:STDERR:        ·        ╰────┤ type `Cpp.A` does not implement interface `Core.ImplicitAs(Cpp.D)`
  // CHECK:STDERR:        ·             │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F(Cpp.D);
  // CHECK:STDERR:        ·   ┳
  // CHECK:STDERR:        ·   ┗━━┫ error: unable to monomorphize specific `F(Cpp.D)` [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(Cpp.D);
}
