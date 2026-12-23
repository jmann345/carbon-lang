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
interface W { let X: type; }
constraint N {
  extend require impls Z;
}

class C {}
class D(T: type) {
  fn F() {}
}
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
interface J { let A: type; }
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

// In the constraints of a facet type.
impl D(W & J) as Z {}
impl D(W where .Self impls J) as Z {}
impl D(W where .X impls J) as Z {}
impl D(W where .X impls MParam(C)) as Z {}
impl D(W where .X = L) as Z {}
impl D(W where .X = (C, L*)) as Z {}

// The type of a function is declared by the function.
impl AnyParam(H) as Z {}
impl AnyParam(D(L).F) as Z {}

// In other values.
impl AnyParam((L, C)) as Z {}
impl AnyParam({.l = L}) as Z {}
impl AnyParam(J.A) as Z {}
impl AnyParam({} as L) as Z {}

// --- names_not_seen.impl.carbon
impl library "names";

// The check doesn't look into all parts of a type structure. If it can't know
// that there is no name of this file, a name of the api file is enough.
class L {}
interface J { let A: type; }
impl forall [T: type] T as J where .A = () {}

impl D(W where .X = .Self.(J.A)) as Z {}
impl D(W where .X = (.Self.(J.A), C)) as Z {}
impl D(W where .X == L) as Z {}

// TODO: This is an orphan.
impl D(W where .X == C) as Y(()) {}

// --- names_of_cpp.impl.carbon
impl library "names";

import Cpp inline '''
struct Widget { void Method(); };
enum Color { Red };
template <typename T> struct Box {};
using Callback = void (*)(int);
void Function();
''';

// A C++ name belongs to no Carbon file.
impl D(Cpp.Widget) as Z {}
impl D(Cpp.Color) as Z {}
impl D(Cpp.Box(Cpp.Widget)) as Z {}
impl D(Cpp.Callback) as Z {}
impl AnyParam(Cpp.Box) as Z {}
impl AnyParam(Cpp.Function) as Z {}
impl AnyParam(Cpp.Widget.Method) as Z {}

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
// CHECK:STDERR:        │ class D(T: type) {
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
// CHECK:STDERR:        │ class D(T: type) {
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
// CHECK:STDERR:        │ class D(T: type) {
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
// CHECK:STDERR:        │ class D(T: type) {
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
  // CHECK:STDERR:        │ class D(T: type) {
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
  // CHECK:STDERR:        │ class D(T: type) {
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

// --- lookup_names.carbon
library "[[@TEST_NAME]]";

interface Z { let R: type; }
interface W { let X: type; }
class C {}
class D(T: type) {
  fn F() {}
}
class AnyParam[T: type](X: T) {}

impl forall [T: type] T as Z where .R = {} {}

// --- lookup_impls.carbon
library "[[@TEST_NAME]]";

import library "lookup_names";

class L {}
interface J { let A: type; }
interface JParam(T: type) {}
constraint M {}
constraint MParam(T: type) {}
fn H() {}

impl D(W where .X impls J) as Z where .R = () {}
impl D(W where .X impls M) as Z where .R = () {}
impl D(W where .X impls JParam(C)) as Z where .R = () {}
impl D(W where .Self impls J) as Z where .R = () {}
impl D(W & M) as Z where .R = () {}
impl D(W where .X = L) as Z where .R = () {}
impl D(J) as Z where .R = () {}
impl AnyParam(MParam) as Z where .R = () {}
impl {.a: L} as Z where .R = () {}
impl AnyParam((L, C)) as Z where .R = () {}
impl AnyParam({.a = L}) as Z where .R = () {}
impl AnyParam(J.A) as Z where .R = () {}
impl AnyParam(H) as Z where .R = () {}
impl AnyParam(D(L).F) as Z where .R = () {}

// --- lookup_impls_interface.carbon
library "[[@TEST_NAME]]";

// From here on, each file makes only one lookup, and has to find the `impl` of
// `lookup_impls` with it, and not the one of `lookup_names`.

import library "lookup_names";
import library "lookup_impls";

fn F() { let unused r: (D(W where .X impls J) as Z).R = (); }

// --- lookup_impls_constraint.carbon
library "[[@TEST_NAME]]";

import library "lookup_names";
import library "lookup_impls";

fn F() { let unused r: (D(W where .X impls M) as Z).R = (); }

// --- lookup_impls_generic.carbon
library "[[@TEST_NAME]]";

import library "lookup_names";
import library "lookup_impls";

fn F() { let unused r: (D(W where .X impls JParam(C)) as Z).R = (); }

// --- lookup_self_impls.carbon
library "[[@TEST_NAME]]";

import library "lookup_names";
import library "lookup_impls";

fn F() { let unused r: (D(W where .Self impls J) as Z).R = (); }

// --- lookup_extend.carbon
library "[[@TEST_NAME]]";

import library "lookup_names";
import library "lookup_impls";

fn F() { let unused r: (D(W & M) as Z).R = (); }

// --- lookup_rewrite.carbon
library "[[@TEST_NAME]]";

import library "lookup_names";
import library "lookup_impls";

fn F() { let unused r: (D(W where .X = L) as Z).R = (); }

// --- lookup_interface.carbon
library "[[@TEST_NAME]]";

import library "lookup_names";
import library "lookup_impls";

fn F() { let unused r: (D(J) as Z).R = (); }

// --- lookup_generic_constraint.carbon
library "[[@TEST_NAME]]";

import library "lookup_names";
import library "lookup_impls";

fn F() { let unused r: (AnyParam(MParam) as Z).R = (); }

// --- lookup_struct_type.carbon
library "[[@TEST_NAME]]";

import library "lookup_names";
import library "lookup_impls";

fn F() { let unused r: ({.a: L} as Z).R = (); }

// --- lookup_tuple_value.carbon
library "[[@TEST_NAME]]";

import library "lookup_names";
import library "lookup_impls";

fn F() { let unused r: (AnyParam((L, C)) as Z).R = (); }

// --- lookup_struct_value.carbon
library "[[@TEST_NAME]]";

import library "lookup_names";
import library "lookup_impls";

fn F() { let unused r: (AnyParam({.a = L}) as Z).R = (); }

// --- lookup_associated_constant.carbon
library "[[@TEST_NAME]]";

import library "lookup_names";
import library "lookup_impls";

fn F() { let unused r: (AnyParam(J.A) as Z).R = (); }

// --- lookup_function.carbon
library "[[@TEST_NAME]]";

import library "lookup_names";
import library "lookup_impls";

fn F() { let unused r: (AnyParam(H) as Z).R = (); }

// --- lookup_function_of_specific.carbon
library "[[@TEST_NAME]]";

import library "lookup_names";
import library "lookup_impls";

fn F() { let unused r: (AnyParam(D(L).F) as Z).R = (); }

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

// --- fail_impl_with_error.carbon
library "[[@TEST_NAME]]";

class C {}
// CHECK:STDERR:        ╭─┤ fail_impl_with_error.carbon:[[@LINE+6]]:11
// CHECK:STDERR: ->     │ impl C as Undeclared {}
// CHECK:STDERR:        ·           ━━━━━┳━━━━
// CHECK:STDERR:        ·                ┗━━┫ error: name `Undeclared` not found [NameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl C as Undeclared {}

// --- impl_with_error.impl.carbon
impl library "[[@TEST_NAME]]";

// The error was given for the api file.
class L {}
