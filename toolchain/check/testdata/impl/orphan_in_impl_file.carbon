// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/destroy.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/orphan_in_impl_file.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/orphan_in_impl_file.carbon

// --- names.carbon
library "[[@TEST_NAME]]";

interface Z {}
interface Y(T: type) {}
constraint N {
  extend require impls Z;
}

class C {}
class D(T: type) {}
class AnyParam[T: type](X: T) {}
class HasReq(T: Z) {}

// Defined in an impl file.
class Opaque;
class OpaqueInClass;
class OpaqueExtend;
class OpaqueFinal;
class OpaqueParam(T: type);
fn F();
fn G();

private class PrivateInApi {}

// Every `impl` that uses only names of this file is declared here.
impl C as Z {}
impl PrivateInApi as Z {}
impl Opaque as Y(()) {}

// --- names_of_impl_file.impl.carbon
impl library "names";

// The class or the interface is declared in this file.
class L {}
impl L as Z {}
interface J {}
impl C as J {}
private class P {}
impl P as Z {}
impl (L, L) as N {}

// --- names_in_arguments.impl.carbon
impl library "names";

class L {
  impl as Z {}
}
class Param(T: type) {}
interface J {}
interface JParam(T: type) {}
constraint M {}
constraint MParam(T: type) {}
fn H() {}

impl D(L) as Z {}
impl C as Y(L) {}
impl (C, L*) as Z {}
impl {.c: C, .l: const L} as Z {}
impl HasReq(L) as Z {}
impl AnyParam(Param) as Z {}
impl forall [T: type] Param(T) as Z {}

// An interface or a named constraint as an argument.
impl D(J) as Z {}
impl D(JParam(C)) as Z {}
impl AnyParam(JParam) as Z {}
impl D(M) as Z {}
impl D(MParam(C)) as Z {}
impl AnyParam(MParam) as Z {}

// The type of a function is declared by the function.
impl AnyParam(H) as Z {}

// --- names_in_scopes.impl.carbon
impl library "names";

class L {
  class Nested {}
  impl as Z {}
  impl C as Y(L) {}
}
impl L.Nested as Z {}

// The function is declared in the api file, and the class is not.
fn F() {
  class InF {}
  impl InF as Z {}
}

alias A = L;
impl A as Y(C) {}

// --- fail_names_of_api_file.impl.carbon
impl library "names";

// CHECK:STDERR:        ╭─┤ fail_names_of_api_file.impl.carbon:[[@LINE+14]]:1
// CHECK:STDERR: ->     │ impl D(C) as Z {}
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: orphan `impl` found; something in the self-type or constraint must
// CHECK:STDERR:        ·    ┃        be defined in the same file
// CHECK:STDERR:        ·    ┃        [ImplIsOrphan]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ names.carbon
// CHECK:STDERR:        │ class D(T: type) {}
// CHECK:STDERR:        · ─────────┬────────
// CHECK:STDERR:        ·          ╰──┤ declared in the API file, so the `impl` must be declared there
// CHECK:STDERR:        ·             │ [ImplIsOrphanDeclaredInApiFile]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl D(C) as Z {}

// CHECK:STDERR:        ╭─┤ fail_names_of_api_file.impl.carbon:[[@LINE+14]]:1
// CHECK:STDERR: ->     │ impl D(Z) as Z {}
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: orphan `impl` found; something in the self-type or constraint must
// CHECK:STDERR:        ·    ┃        be defined in the same file
// CHECK:STDERR:        ·    ┃        [ImplIsOrphan]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ names.carbon
// CHECK:STDERR:        │ class D(T: type) {}
// CHECK:STDERR:        · ─────────┬────────
// CHECK:STDERR:        ·          ╰──┤ declared in the API file, so the `impl` must be declared there
// CHECK:STDERR:        ·             │ [ImplIsOrphanDeclaredInApiFile]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl D(Z) as Z {}

// CHECK:STDERR:        ╭─┤ fail_names_of_api_file.impl.carbon:[[@LINE+14]]:1
// CHECK:STDERR: ->     │ impl () as Z {}
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: orphan `impl` found; something in the self-type or constraint must
// CHECK:STDERR:        ·    ┃        be defined in the same file
// CHECK:STDERR:        ·    ┃        [ImplIsOrphan]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ names.carbon
// CHECK:STDERR:        │ interface Z {}
// CHECK:STDERR:        · ──────┬──────
// CHECK:STDERR:        ·       ╰──┤ declared in the API file, so the `impl` must be declared there
// CHECK:STDERR:        ·          │ [ImplIsOrphanDeclaredInApiFile]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl () as Z {}

// CHECK:STDERR:        ╭─┤ fail_names_of_api_file.impl.carbon:[[@LINE+14]]:1
// CHECK:STDERR: ->     │ impl forall [T: type] D(T*) as Z {}
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: orphan `impl` found; something in the self-type or constraint must
// CHECK:STDERR:        ·    ┃        be defined in the same file
// CHECK:STDERR:        ·    ┃        [ImplIsOrphan]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ names.carbon
// CHECK:STDERR:        │ class D(T: type) {}
// CHECK:STDERR:        · ─────────┬────────
// CHECK:STDERR:        ·          ╰──┤ declared in the API file, so the `impl` must be declared there
// CHECK:STDERR:        ·             │ [ImplIsOrphanDeclaredInApiFile]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl forall [T: type] D(T*) as Z {}

// CHECK:STDERR:        ╭─┤ fail_names_of_api_file.impl.carbon:[[@LINE+14]]:1
// CHECK:STDERR: ->     │ impl C as Y(C) {}
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: orphan `impl` found; something in the self-type or constraint must
// CHECK:STDERR:        ·    ┃        be defined in the same file
// CHECK:STDERR:        ·    ┃        [ImplIsOrphan]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ names.carbon
// CHECK:STDERR:        │ class C {}
// CHECK:STDERR:        · ────┬────
// CHECK:STDERR:        ·     ╰──┤ declared in the API file, so the `impl` must be declared there
// CHECK:STDERR:        ·        │ [ImplIsOrphanDeclaredInApiFile]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl C as Y(C) {}

// The alias is declared here, but it names a class of the api file.
alias A = C;
// CHECK:STDERR:        ╭─┤ fail_names_of_api_file.impl.carbon:[[@LINE+14]]:1
// CHECK:STDERR: ->     │ impl A as Y(D(A)) {}
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: orphan `impl` found; something in the self-type or constraint must
// CHECK:STDERR:        ·    ┃        be defined in the same file
// CHECK:STDERR:        ·    ┃        [ImplIsOrphan]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ names.carbon
// CHECK:STDERR:        │ class C {}
// CHECK:STDERR:        · ────┬────
// CHECK:STDERR:        ·     ╰──┤ declared in the API file, so the `impl` must be declared there
// CHECK:STDERR:        ·        │ [ImplIsOrphanDeclaredInApiFile]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl A as Y(D(A)) {}

// All files of the library can see a `private` name of the api file.
// CHECK:STDERR:        ╭─┤ fail_names_of_api_file.impl.carbon:[[@LINE+14]]:1
// CHECK:STDERR: ->     │ impl PrivateInApi as Y(C) {}
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: orphan `impl` found; something in the self-type or constraint must
// CHECK:STDERR:        ·    ┃        be defined in the same file
// CHECK:STDERR:        ·    ┃        [ImplIsOrphan]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ names.carbon
// CHECK:STDERR:        │ private class PrivateInApi {}
// CHECK:STDERR:        · ─────────────┬──────────────
// CHECK:STDERR:        ·              ╰──┤ declared in the API file, so the `impl` must be declared there
// CHECK:STDERR:        ·                 │ [ImplIsOrphanDeclaredInApiFile]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl PrivateInApi as Y(C) {}

// --- class_defined_in_impl_file.impl.carbon
impl library "names";

// The api file only declares these classes, so it can't define the impl.
// TODO: It should have to declare the impl.
class Opaque {}
impl Opaque as Z {}

class OpaqueInClass {
  impl as Z {}
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

class OpaqueExtend {
  extend impl as Z {}
}

class OpaqueFinal {}
final impl OpaqueFinal as Z {}

class OpaqueParam(T: type) {}
impl forall [T: type] OpaqueParam(T) as Z {}

// --- fail_use_class_defined_in_impl_file.impl.carbon
impl library "names";

class Opaque {}

// Other files can use these types, although `Opaque` is incomplete there.
// CHECK:STDERR:        ╭─┤ fail_use_class_defined_in_impl_file.impl.carbon:[[@LINE+14]]:1
// CHECK:STDERR: ->     │ impl D(Opaque) as Z {}
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: orphan `impl` found; something in the self-type or constraint must
// CHECK:STDERR:        ·    ┃        be defined in the same file
// CHECK:STDERR:        ·    ┃        [ImplIsOrphan]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ names.carbon
// CHECK:STDERR:        │ class D(T: type) {}
// CHECK:STDERR:        · ─────────┬────────
// CHECK:STDERR:        ·          ╰──┤ declared in the API file, so the `impl` must be declared there
// CHECK:STDERR:        ·             │ [ImplIsOrphanDeclaredInApiFile]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl D(Opaque) as Z {}

// CHECK:STDERR:        ╭─┤ fail_use_class_defined_in_impl_file.impl.carbon:[[@LINE+14]]:1
// CHECK:STDERR: ->     │ impl Opaque* as Z {}
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: orphan `impl` found; something in the self-type or constraint must
// CHECK:STDERR:        ·    ┃        be defined in the same file
// CHECK:STDERR:        ·    ┃        [ImplIsOrphan]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ names.carbon
// CHECK:STDERR:        │ class Opaque;
// CHECK:STDERR:        · ──────┬──────
// CHECK:STDERR:        ·       ╰──┤ declared in the API file, so the `impl` must be declared there
// CHECK:STDERR:        ·          │ [ImplIsOrphanDeclaredInApiFile]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl Opaque* as Z {}

// CHECK:STDERR:        ╭─┤ fail_use_class_defined_in_impl_file.impl.carbon:[[@LINE+14]]:1
// CHECK:STDERR: ->     │ impl C as Y(Opaque) {}
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: orphan `impl` found; something in the self-type or constraint must
// CHECK:STDERR:        ·    ┃        be defined in the same file
// CHECK:STDERR:        ·    ┃        [ImplIsOrphan]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ names.carbon
// CHECK:STDERR:        │ class C {}
// CHECK:STDERR:        · ────┬────
// CHECK:STDERR:        ·     ╰──┤ declared in the API file, so the `impl` must be declared there
// CHECK:STDERR:        ·        │ [ImplIsOrphanDeclaredInApiFile]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl C as Y(Opaque) {}

// --- fail_scope_in_impl_file.impl.carbon
impl library "names";

fn G() {
  // CHECK:STDERR:        ╭─┤ fail_scope_in_impl_file.impl.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   impl D(C) as Z {}
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: orphan `impl` found; something in the self-type or constraint must
  // CHECK:STDERR:        ·      ┃        be defined in the same file
  // CHECK:STDERR:        ·      ┃        [ImplIsOrphan]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ names.carbon
  // CHECK:STDERR:        │ class D(T: type) {}
  // CHECK:STDERR:        · ─────────┬────────
  // CHECK:STDERR:        ·          ╰──┤ declared in the API file, so the `impl` must be declared there
  // CHECK:STDERR:        ·             │ [ImplIsOrphanDeclaredInApiFile]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  impl D(C) as Z {}
}

class L {
  // CHECK:STDERR:        ╭─┤ fail_scope_in_impl_file.impl.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   impl D((C, C)) as Z {}
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: orphan `impl` found; something in the self-type or constraint must
  // CHECK:STDERR:        ·      ┃        be defined in the same file
  // CHECK:STDERR:        ·      ┃        [ImplIsOrphan]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ names.carbon
  // CHECK:STDERR:        │ class D(T: type) {}
  // CHECK:STDERR:        · ─────────┬────────
  // CHECK:STDERR:        ·          ╰──┤ declared in the API file, so the `impl` must be declared there
  // CHECK:STDERR:        ·             │ [ImplIsOrphanDeclaredInApiFile]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  impl D((C, C)) as Z {}
}

// --- fail_name_in_constraint.impl.carbon
impl library "names";

interface J {}

// Other files see the types and `Y`, but not this `impl`, so a name in a
// constraint is not enough.
// CHECK:STDERR:        ╭─┤ fail_name_in_constraint.impl.carbon:[[@LINE+14]]:1
// CHECK:STDERR: ->     │ impl forall [T: J] T as Y(T) {}
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: orphan `impl` found; something in the self-type or constraint must
// CHECK:STDERR:        ·    ┃        be defined in the same file
// CHECK:STDERR:        ·    ┃        [ImplIsOrphan]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ names.carbon
// CHECK:STDERR:        │ interface Y(T: type) {}
// CHECK:STDERR:        · ───────────┬──────────
// CHECK:STDERR:        ·            ╰──┤ declared in the API file, so the `impl` must be declared there
// CHECK:STDERR:        ·               │ [ImplIsOrphanDeclaredInApiFile]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl forall [T: J] T as Y(T) {}

// --- fail_destroy.impl.carbon
impl library "names";

// Other files would destroy a `C` in another way.
// CHECK:STDERR:        ╭─┤ fail_destroy.impl.carbon:[[@LINE+14]]:1
// CHECK:STDERR: ->     │ impl C as Core.DestroyImpl {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: orphan `impl` found; something in the self-type or constraint must
// CHECK:STDERR:        ·    ┃        be defined in the same file
// CHECK:STDERR:        ·    ┃        [ImplIsOrphan]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ names.carbon
// CHECK:STDERR:        │ class C {}
// CHECK:STDERR:        · ────┬────
// CHECK:STDERR:        ·     ╰──┤ declared in the API file, so the `impl` must be declared there
// CHECK:STDERR:        ·        │ [ImplIsOrphanDeclaredInApiFile]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl C as Core.DestroyImpl {
  fn Op(unused ref self) {}
}

// --- interface_argument.carbon
library "[[@TEST_NAME]]";

import library "names";

interface J {}
impl D(J) as Z {}

// --- use_interface_argument.carbon
library "[[@TEST_NAME]]";

import library "names";
import library "interface_argument";

fn Use(unused T: Z) {}

fn Run() {
  Use(D(J));
}

// --- constraint_argument.carbon
library "[[@TEST_NAME]]";

import library "names";

constraint M {}
impl D(M) as Z {}

// --- use_constraint_argument.carbon
library "[[@TEST_NAME]]";

import library "names";
import library "constraint_argument";

fn Use(unused T: Z) {}

fn Run() {
  Use(D(M));
}

// --- generic_constraint_argument.carbon
library "[[@TEST_NAME]]";

import library "names";

constraint M(T: type) {}
impl AnyParam(M) as Z {}

// --- use_generic_constraint_argument.carbon
library "[[@TEST_NAME]]";

import library "names";
import library "generic_constraint_argument";

fn Use(unused T: Z) {}

fn Run() {
  Use(AnyParam(M));
}

// --- function_argument.carbon
library "[[@TEST_NAME]]";

import library "names";

fn H() {}
impl AnyParam(H) as Z {}

// --- use_function_argument.carbon
library "[[@TEST_NAME]]";

import library "names";
import library "function_argument";

fn Use(unused T: Z) {}

fn Run() {
  Use(AnyParam(H));
}

// --- fail_names_from_import.carbon
library "[[@TEST_NAME]]";

import library "names";

impl D(Z) as Y(N) {}

// CHECK:STDERR:        ╭─┤ fail_names_from_import.carbon:[[@LINE+16]]:1
// CHECK:STDERR: ->     │ impl AnyParam(F) as Z {}
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: orphan `impl` found; something in the self-type or constraint must
// CHECK:STDERR:        ·    ┃        be defined in the same file
// CHECK:STDERR:        ·    ┃        [ImplIsOrphan]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_names_from_import.carbon:[[@LINE-10]]:1
// CHECK:STDERR: ->     │ impl D(Z) as Y(N) {}
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: orphan `impl` found; something in the self-type or constraint must
// CHECK:STDERR:        ·    ┃        be defined in the same file
// CHECK:STDERR:        ·    ┃        [ImplIsOrphan]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl AnyParam(F) as Z {}
