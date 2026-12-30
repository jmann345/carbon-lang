// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/impls/implicit_as_converted_result.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/impls/implicit_as_converted_result.carbon

// --- conversions.h

struct First { int first; };
struct Base { int base; };
struct Derived : First, Base {};
struct PrivateVirtualDerived : First, private virtual Base {};

struct ToInt { operator int() const; };
struct ToFloat { operator double() const; };
struct ToPointer { operator Derived* _Nullable() const; };
struct ToNonnull { operator Derived* _Nonnull() const; };
struct ToRef { operator Derived&() const; };
struct ToValue { operator Derived() const; };

struct ToExplicitFloat { explicit operator double() const; };
struct ToPrivateValue { operator PrivateVirtualDerived() const; };

// --- scalar.carbon

library "[[@TEST_NAME]]";

import Cpp library "conversions.h";

// Each target type has its own thunk, which converts the result.
fn Scalar(i: Cpp.ToInt, f: Cpp.ToFloat) {
  //@dump-sem-ir-begin
  let _: i32 = i;
  let _: i64 = i;
  let _: bool = i;
  let _: i32 = f;
  var _: i32 = f as i32;
  //@dump-sem-ir-end
}

// --- pointer.carbon

library "[[@TEST_NAME]]";

import Cpp library "conversions.h";

// The thunk converts the pointer. After the call, only whether it can be null can
// differ from the target.
fn Pointer(p: Cpp.ToPointer, n: Cpp.ToNonnull) {
  //@dump-sem-ir-begin
  let _: Core.Optional(Cpp.Base*) = p;
  let _: Cpp.Base* = n;
  let _: Core.Optional(Cpp.Derived*) = n;
  //@dump-sem-ir-end
}

// --- class.carbon

library "[[@TEST_NAME]]";

import Cpp library "conversions.h";

// The object that the conversion function returns is converted to its base.
fn Class(r: Cpp.ToRef, v: Cpp.ToValue) {
  //@dump-sem-ir-begin
  let _: Cpp.Base = r;
  let _: Cpp.Base = v;
  var _: Cpp.Base = v;
  //@dump-sem-ir-end
}

// --- fail_rejected_by_cpp.carbon

library "[[@TEST_NAME]]";

import Cpp library "conversions.h";
inline Cpp '''
struct PrivateDerived : First, private Base {};
struct ToPrivatePointer {
  operator PrivateDerived* _Nullable() const;
};
''';

fn Explicit(f: Cpp.ToExplicitFloat) {
  let _: i32 = f as i32;
}

fn PrivatePointer(p: Cpp.ToPrivatePointer) {
  let _: Core.Optional(Cpp.Base*) = p;
}

fn PrivateValue(v: Cpp.ToPrivateValue) {
  let _: Cpp.Base = v;
}
