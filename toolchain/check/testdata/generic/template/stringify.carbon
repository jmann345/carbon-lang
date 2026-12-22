// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/stringify.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/stringify.carbon

// --- fail_member_access.carbon

library "[[@TEST_NAME]]";

interface I {}

fn Member(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_member_access.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn Member(template T: type) -> ();
// CHECK:STDERR:        · ─────────────────┬────────────────
// CHECK:STDERR:        ·                  ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                     │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Member(template T: type) -> T.U;
// CHECK:STDERR:        · ━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: function redeclaration differs because return type is `T.U`
// CHECK:STDERR:        ·             ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Member(template T: type) -> T.U;

fn ChainedMember(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_member_access.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn ChainedMember(template T: type) -> ();
// CHECK:STDERR:        · ────────────────────┬────────────────────
// CHECK:STDERR:        ·                     ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                        │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn ChainedMember(template T: type) -> T.U.V;
// CHECK:STDERR:        · ━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·        ┗━━┫ error: function redeclaration differs because return type is `T.U.V`
// CHECK:STDERR:        ·           ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn ChainedMember(template T: type) -> T.U.V;

fn ConstMember(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_member_access.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn ConstMember(template T: type) -> ();
// CHECK:STDERR:        · ───────────────────┬───────────────────
// CHECK:STDERR:        ·                    ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                       │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn ConstMember(template T: type) -> (const T).U;
// CHECK:STDERR:        · ━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·  ┗━━┫ error: function redeclaration differs because return type is `(const T).U`
// CHECK:STDERR:        ·     ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn ConstMember(template T: type) -> (const T).U;

fn PtrMember(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_member_access.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn PtrMember(template T: type) -> ();
// CHECK:STDERR:        · ──────────────────┬──────────────────
// CHECK:STDERR:        ·                   ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                      │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn PtrMember(template T: type) -> (T*).U;
// CHECK:STDERR:        · ━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·       ┗━━┫ error: function redeclaration differs because return type is `(T*).U`
// CHECK:STDERR:        ·          ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn PtrMember(template T: type) -> (T*).U;

fn AsMember(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_member_access.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn AsMember(template T: type) -> ();
// CHECK:STDERR:        · ──────────────────┬─────────────────
// CHECK:STDERR:        ·                   ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                      │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn AsMember(template T: type) -> (T.V as I).U;
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because return type is `(T.V as I).U`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn AsMember(template T: type) -> (T.V as I).U;

fn UnsafeAsMember(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_member_access.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │ fn UnsafeAsMember(template T: type) -> ();
// CHECK:STDERR:        · ─────────────────────┬────────────────────
// CHECK:STDERR:        ·                      ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                         │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn UnsafeAsMember(template T: type) -> (T.V unsafe as I).U;
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because return type is
// CHECK:STDERR:        ·    ┃        `(T.V unsafe as I).U`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn UnsafeAsMember(template T: type) -> (T.V unsafe as I).U;

// --- fail_compound_member_access.carbon

library "[[@TEST_NAME]]";

interface I {
  let U: type;
}

interface G(T: type) {
  let U: type;
}

base class B {}

class C {
  extend base: B;
  var n: i32;
}

fn CompoundMember(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_compound_member_access.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn CompoundMember(template T: type) -> ();
// CHECK:STDERR:        · ─────────────────────┬────────────────────
// CHECK:STDERR:        ·                      ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                         │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn CompoundMember(template T: type) -> T.(I.U);
// CHECK:STDERR:        · ━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·      ┗━━┫ error: function redeclaration differs because return type is `T.(I.U)`
// CHECK:STDERR:        ·         ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn CompoundMember(template T: type) -> T.(I.U);

fn GenericCompoundMember(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_compound_member_access.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn GenericCompoundMember(template T: type) -> ();
// CHECK:STDERR:        · ────────────────────────┬────────────────────────
// CHECK:STDERR:        ·                         ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                            │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn GenericCompoundMember(template T: type) -> T.(G(i32).U);
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because return type is `T.(G(i32).U)`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn GenericCompoundMember(template T: type) -> T.(G(i32).U);

fn ConstCompoundMember(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_compound_member_access.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │ fn ConstCompoundMember(template T: type) -> ();
// CHECK:STDERR:        · ───────────────────────┬───────────────────────
// CHECK:STDERR:        ·                        ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                           │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn ConstCompoundMember(template T: type) -> (const T).(I.U);
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because return type is
// CHECK:STDERR:        ·    ┃        `(const T).(I.U)`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn ConstCompoundMember(template T: type) -> (const T).(I.U);

// Two different deduced return types are an error, which prints the type of
// each returned expression.
fn FieldCompoundMember[template T: type](x: T) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_compound_member_access.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │   return ();
  // CHECK:STDERR:        ·          ─┬
  // CHECK:STDERR:        ·           ╰──┤ return type previously deduced as `()` here
  // CHECK:STDERR:        ·              │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return x.(C.n);
  // CHECK:STDERR:        ·          ┳━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: deduced return type `typeof(x.(C.n))` does not match return
  // CHECK:STDERR:        ·             ┃        type deduced earlier
  // CHECK:STDERR:        ·             ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return x.(C.n);
}

fn BaseCompoundMember[template T: type](x: T) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_compound_member_access.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │   return ();
  // CHECK:STDERR:        ·          ─┬
  // CHECK:STDERR:        ·           ╰──┤ return type previously deduced as `()` here
  // CHECK:STDERR:        ·              │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return x.(C.base);
  // CHECK:STDERR:        ·          ┳━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: deduced return type `typeof(x.(C.base))` does not match
  // CHECK:STDERR:        ·             ┃        return type deduced earlier
  // CHECK:STDERR:        ·             ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return x.(C.base);
}

// --- fail_call.carbon

library "[[@TEST_NAME]]";

class A(template X: type) {}
interface I(template X: type) {}
constraint K(template X: type) {}
interface J {}

fn MakeType(template X: type) -> type;

class HasMethod {
  fn Method(self, template X: type) -> X;
}

fn ZeroArgCall(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_call.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn ZeroArgCall(template T: type) -> ();
// CHECK:STDERR:        · ───────────────────┬───────────────────
// CHECK:STDERR:        ·                    ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                       │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn ZeroArgCall(template T: type) -> T.F();
// CHECK:STDERR:        · ━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·        ┗━━┫ error: function redeclaration differs because return type is `T.F()`
// CHECK:STDERR:        ·           ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn ZeroArgCall(template T: type) -> T.F();

fn MultiArgCall(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_call.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn MultiArgCall(template T: type) -> ();
// CHECK:STDERR:        · ────────────────────┬───────────────────
// CHECK:STDERR:        ·                     ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                        │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn MultiArgCall(template T: type) -> T.F(i32, T);
// CHECK:STDERR:        · ━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·  ┗━━┫ error: function redeclaration differs because return type is `T.F(i32, T)`
// CHECK:STDERR:        ·     ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn MultiArgCall(template T: type) -> T.F(i32, T);

fn GenericClassCall(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_call.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn GenericClassCall(template T: type) -> ();
// CHECK:STDERR:        · ──────────────────────┬─────────────────────
// CHECK:STDERR:        ·                       ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                          │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn GenericClassCall(template T: type) -> A(T);
// CHECK:STDERR:        · ━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·         ┗━━┫ error: function redeclaration differs because return type is `A(T)`
// CHECK:STDERR:        ·            ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn GenericClassCall(template T: type) -> A(T);

fn GenericInterfaceCall(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_call.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn GenericInterfaceCall(template T: type) -> ();
// CHECK:STDERR:        · ────────────────────────┬───────────────────────
// CHECK:STDERR:        ·                         ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                            │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn GenericInterfaceCall(template T: type) -> I(T);
// CHECK:STDERR:        · ━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·         ┗━━┫ error: function redeclaration differs because return type is `I(T)`
// CHECK:STDERR:        ·            ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn GenericInterfaceCall(template T: type) -> I(T);

fn GenericConstraintCall(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_call.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn GenericConstraintCall(template T: type) -> ();
// CHECK:STDERR:        · ────────────────────────┬────────────────────────
// CHECK:STDERR:        ·                         ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                            │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn GenericConstraintCall(template T: type) -> K(T);
// CHECK:STDERR:        · ━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·         ┗━━┫ error: function redeclaration differs because return type is `K(T)`
// CHECK:STDERR:        ·            ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn GenericConstraintCall(template T: type) -> K(T);

fn GenericFnCall(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_call.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn GenericFnCall(template T: type) -> ();
// CHECK:STDERR:        · ────────────────────┬────────────────────
// CHECK:STDERR:        ·                     ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                        │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn GenericFnCall(template T: type) -> MakeType(T);
// CHECK:STDERR:        · ━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·  ┗━━┫ error: function redeclaration differs because return type is `MakeType(T)`
// CHECK:STDERR:        ·     ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn GenericFnCall(template T: type) -> MakeType(T);

fn ArrayCall(template N: i32) -> ();
// CHECK:STDERR:        ╭─┤ fail_call.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │ fn ArrayCall(template N: i32) -> ();
// CHECK:STDERR:        · ──────────────────┬─────────────────
// CHECK:STDERR:        ·                   ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                      │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn ArrayCall(template N: i32) -> array(i32, N);
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because return type is
// CHECK:STDERR:        ·    ┃        `Core.Array(i32, N)`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn ArrayCall(template N: i32) -> array(i32, N);

fn CalleePrecedence(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_call.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │ fn CalleePrecedence(template T: type) -> ();
// CHECK:STDERR:        · ──────────────────────┬─────────────────────
// CHECK:STDERR:        ·                       ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                          │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn CalleePrecedence(template T: type) -> (T.F as J)(i32);
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because return type is
// CHECK:STDERR:        ·    ┃        `(T.F as J)(i32)`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn CalleePrecedence(template T: type) -> (T.F as J)(i32);

// Two different deduced return types are an error, which prints the type of
// each returned expression.
fn BoundMethodCall(template T: type, c: HasMethod) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_call.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │   return ();
  // CHECK:STDERR:        ·          ─┬
  // CHECK:STDERR:        ·           ╰──┤ return type previously deduced as `()` here
  // CHECK:STDERR:        ·              │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return c.Method(T);
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: deduced return type `typeof(c.Method(T))` does not match
  // CHECK:STDERR:        ·             ┃        return type deduced earlier
  // CHECK:STDERR:        ·             ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return c.Method(T);
}

// --- fail_convert.carbon

library "[[@TEST_NAME]]";

interface I {
  let U: type;
}

interface J {}

fn ExplicitAs(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_convert.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn ExplicitAs(template T: type) -> ();
// CHECK:STDERR:        · ───────────────────┬──────────────────
// CHECK:STDERR:        ·                    ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                       │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn ExplicitAs(template T: type) -> T.U as type;
// CHECK:STDERR:        · ━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·  ┗━━┫ error: function redeclaration differs because return type is `T.U as type`
// CHECK:STDERR:        ·     ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn ExplicitAs(template T: type) -> T.U as type;

fn ExplicitUnsafeAs(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_convert.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │ fn ExplicitUnsafeAs(template T: type) -> ();
// CHECK:STDERR:        · ──────────────────────┬─────────────────────
// CHECK:STDERR:        ·                       ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                          │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn ExplicitUnsafeAs(template T: type) -> T.U unsafe as type;
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because return type is
// CHECK:STDERR:        ·    ┃        `T.U unsafe as type`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn ExplicitUnsafeAs(template T: type) -> T.U unsafe as type;

fn PointerToAs(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_convert.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │ fn PointerToAs(template T: type) -> ();
// CHECK:STDERR:        · ───────────────────┬───────────────────
// CHECK:STDERR:        ·                    ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                       │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn PointerToAs(template T: type) -> (T.U as type)*;
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because return type is
// CHECK:STDERR:        ·    ┃        `(T.U as type)*`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn PointerToAs(template T: type) -> (T.U as type)*;

fn ConstOfAs(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_convert.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │ fn ConstOfAs(template T: type) -> ();
// CHECK:STDERR:        · ──────────────────┬──────────────────
// CHECK:STDERR:        ·                   ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                      │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn ConstOfAs(template T: type) -> const (T.U as type);
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because return type is
// CHECK:STDERR:        ·    ┃        `const (T.U as type)`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn ConstOfAs(template T: type) -> const (T.U as type);

fn PartialOfAs(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_convert.carbon:[[@LINE+21]]:37
// CHECK:STDERR: ->     │ fn PartialOfAs(template T: type) -> partial (T.U as type);
// CHECK:STDERR:        ·                                     ┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                     ┗━━┫ error: `partial` applied to final type
// CHECK:STDERR:        ·                                        ┃        `T.U as type`
// CHECK:STDERR:        ·                                        ┃        [PartialOnFinal]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_convert.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │ fn PartialOfAs(template T: type) -> ();
// CHECK:STDERR:        · ───────────────────┬───────────────────
// CHECK:STDERR:        ·                    ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                       │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn PartialOfAs(template T: type) -> partial (T.U as type);
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because return type is
// CHECK:STDERR:        ·    ┃        `partial (T.U as type)`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn PartialOfAs(template T: type) -> partial (T.U as type);

fn NestedAs(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_convert.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │ fn NestedAs(template T: type) -> ();
// CHECK:STDERR:        · ──────────────────┬─────────────────
// CHECK:STDERR:        ·                   ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                      │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn NestedAs(template T: type) -> (T.U as T.I) as type;
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because return type is
// CHECK:STDERR:        ·    ┃        `(T.U as T.I) as type`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn NestedAs(template T: type) -> (T.U as T.I) as type;

fn AsBitwiseAnd(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_convert.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │ fn AsBitwiseAnd(template T: type) -> ();
// CHECK:STDERR:        · ────────────────────┬───────────────────
// CHECK:STDERR:        ·                     ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                        │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn AsBitwiseAnd(template T: type) -> T.U as (I & J);
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because return type is
// CHECK:STDERR:        ·    ┃        `T.U as (I & J)`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn AsBitwiseAnd(template T: type) -> T.U as (I & J);

fn AsWhere(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_convert.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │ fn AsWhere(template T: type) -> ();
// CHECK:STDERR:        · ─────────────────┬─────────────────
// CHECK:STDERR:        ·                  ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                     │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn AsWhere(template T: type) -> T.U as (I where .U = i32);
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because return type is
// CHECK:STDERR:        ·    ┃        `T.U as (I where .(I.U) = i32)`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn AsWhere(template T: type) -> T.U as (I where .U = i32);

fn NestedUnsafeAs(template T: type) -> ();
// CHECK:STDERR:        ╭─┤ fail_convert.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │ fn NestedUnsafeAs(template T: type) -> ();
// CHECK:STDERR:        · ─────────────────────┬────────────────────
// CHECK:STDERR:        ·                      ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                         │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn NestedUnsafeAs(template T: type) -> (T.U unsafe as T.I) unsafe as type;
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because return type is
// CHECK:STDERR:        ·    ┃        `(T.U unsafe as T.I) unsafe as type`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn NestedUnsafeAs(template T: type) -> (T.U unsafe as T.I) unsafe as type;

// --- fail_typeof.carbon

library "[[@TEST_NAME]]";

import Core library "prelude/types/form";

class Box(template T: type) {
  var f: T;
}

// Two different deduced return types are an error, which prints the type of
// each returned expression.
fn DerefMember[template T: type](p: T*) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_typeof.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │   return ();
  // CHECK:STDERR:        ·          ─┬
  // CHECK:STDERR:        ·           ╰──┤ return type previously deduced as `()` here
  // CHECK:STDERR:        ·              │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return (*p).n;
  // CHECK:STDERR:        ·          ┳━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: deduced return type `typeof((*p).n)` does not match return
  // CHECK:STDERR:        ·             ┃        type deduced earlier
  // CHECK:STDERR:        ·             ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return (*p).n;
}

fn AddrOfMember[template T: type](ref x: T) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_typeof.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │   return ();
  // CHECK:STDERR:        ·          ─┬
  // CHECK:STDERR:        ·           ╰──┤ return type previously deduced as `()` here
  // CHECK:STDERR:        ·              │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return (&x.n).m;
  // CHECK:STDERR:        ·          ┳━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: deduced return type `typeof((&x.n).m)` does not match
  // CHECK:STDERR:        ·             ┃        return type deduced earlier
  // CHECK:STDERR:        ·             ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return (&x.n).m;
}

fn CallWithArgs[template T: type](x: T, y: i32) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_typeof.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │   return ();
  // CHECK:STDERR:        ·          ─┬
  // CHECK:STDERR:        ·           ╰──┤ return type previously deduced as `()` here
  // CHECK:STDERR:        ·              │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return x.F(y, 1);
  // CHECK:STDERR:        ·          ┳━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: deduced return type `typeof(x.F(y, 1))` does not match
  // CHECK:STDERR:        ·             ┃        return type deduced earlier
  // CHECK:STDERR:        ·             ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return x.F(y, 1);
}

fn ArrayIndexMember[template T: type](a: array(T, 2)) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_typeof.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │   return ();
  // CHECK:STDERR:        ·          ─┬
  // CHECK:STDERR:        ·           ╰──┤ return type previously deduced as `()` here
  // CHECK:STDERR:        ·              │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return a[0].n;
  // CHECK:STDERR:        ·          ┳━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: deduced return type `typeof(a[0].n)` does not match return
  // CHECK:STDERR:        ·             ┃        type deduced earlier
  // CHECK:STDERR:        ·             ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return a[0].n;
}

fn TupleAccessMember[template T: type](t: (T, i32)) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_typeof.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │   return ();
  // CHECK:STDERR:        ·          ─┬
  // CHECK:STDERR:        ·           ╰──┤ return type previously deduced as `()` here
  // CHECK:STDERR:        ·              │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return t.0.n;
  // CHECK:STDERR:        ·          ┳━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: deduced return type `typeof(t.0.n)` does not match return
  // CHECK:STDERR:        ·             ┃        type deduced earlier
  // CHECK:STDERR:        ·             ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return t.0.n;
}

fn StructAccessMember[template T: type](s: {.a: T}) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_typeof.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │   return ();
  // CHECK:STDERR:        ·          ─┬
  // CHECK:STDERR:        ·           ╰──┤ return type previously deduced as `()` here
  // CHECK:STDERR:        ·              │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return s.a.n;
  // CHECK:STDERR:        ·          ┳━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: deduced return type `typeof(s.a.n)` does not match return
  // CHECK:STDERR:        ·             ┃        type deduced earlier
  // CHECK:STDERR:        ·             ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return s.a.n;
}

fn ClassElementMember[template T: type](c: Box(T)) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_typeof.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │   return ();
  // CHECK:STDERR:        ·          ─┬
  // CHECK:STDERR:        ·           ╰──┤ return type previously deduced as `()` here
  // CHECK:STDERR:        ·              │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return c.f.n;
  // CHECK:STDERR:        ·          ┳━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: deduced return type `typeof(c.f.n)` does not match return
  // CHECK:STDERR:        ·             ┃        type deduced earlier
  // CHECK:STDERR:        ·             ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return c.f.n;
}

fn NotArg[template T: type](b: bool, x: T) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_typeof.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │   return ();
  // CHECK:STDERR:        ·          ─┬
  // CHECK:STDERR:        ·           ╰──┤ return type previously deduced as `()` here
  // CHECK:STDERR:        ·              │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return x.F(not b);
  // CHECK:STDERR:        ·          ┳━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: deduced return type `typeof(x.F(not b))` does not match
  // CHECK:STDERR:        ·             ┃        return type deduced earlier
  // CHECK:STDERR:        ·             ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return x.F(not b);
}

fn NotAsArg[template T: type](b: bool, x: T) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_typeof.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │   return ();
  // CHECK:STDERR:        ·          ─┬
  // CHECK:STDERR:        ·           ╰──┤ return type previously deduced as `()` here
  // CHECK:STDERR:        ·              │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return x.F((not b) as T);
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: deduced return type `typeof(x.F((not b) as T))` does not
  // CHECK:STDERR:        ·             ┃        match return type deduced earlier
  // CHECK:STDERR:        ·             ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return x.F((not b) as T);
}

fn RefAndLiteralArgs[template T: type](x: T, ref y: i32) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_typeof.carbon:[[@LINE+15]]:10
  // CHECK:STDERR:        │   return ();
  // CHECK:STDERR:        ·          ─┬
  // CHECK:STDERR:        ·           ╰──┤ return type previously deduced as `()` here
  // CHECK:STDERR:        ·              │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return x.F(ref y, 1.5, "a\nb", true, (1, 2), {.a = 3});
  // CHECK:STDERR:        ·          ━━━━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: deduced return type
  // CHECK:STDERR:        · ┃        `typeof(x.F(ref y, 1.5, {.ptr = "a\nb", .size = 3}, true, (1, 2), {.a = 3}))`
  // CHECK:STDERR:        · ┃        does not match return type deduced earlier
  // CHECK:STDERR:        · ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return x.F(ref y, 1.5, "a\nb", true, (1, 2), {.a = 3});
}

fn RealLiteralArgs[template T: type](x: T) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_typeof.carbon:[[@LINE+14]]:10
  // CHECK:STDERR:        │   return ();
  // CHECK:STDERR:        ·          ─┬
  // CHECK:STDERR:        ·           ╰──┤ return type previously deduced as `()` here
  // CHECK:STDERR:        ·              │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return x.F(12.34e10, 0x1.8, 0x1.8p3, 0x1.8p20);
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: deduced return type
  // CHECK:STDERR:        ·             ┃        `typeof(x.F(1.234e11, 0x1.8, 0xC.0, 0x1.8p20))` does not
  // CHECK:STDERR:        ·             ┃        match return type deduced earlier
  // CHECK:STDERR:        ·             ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return x.F(12.34e10, 0x1.8, 0x1.8p3, 0x1.8p20);
}

fn FormParamMember[template F: Core.Form](x:? F) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_typeof.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │   return ();
  // CHECK:STDERR:        ·          ─┬
  // CHECK:STDERR:        ·           ╰──┤ return type previously deduced as `()` here
  // CHECK:STDERR:        ·              │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return x.n;
  // CHECK:STDERR:        ·          ┳━━
  // CHECK:STDERR:        ·          ┗━━┫ error: deduced return type `typeof(x.n)` does not match return
  // CHECK:STDERR:        ·             ┃        type deduced earlier
  // CHECK:STDERR:        ·             ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return x.n;
}
