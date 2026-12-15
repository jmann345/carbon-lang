// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/impls/assign_with.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/impls/assign_with.carbon

// --- types.h

struct Copyable {
  auto operator=(const Copyable&) -> Copyable&;
};

struct FromInt {
  auto operator=(int) -> FromInt&;
};

struct Aggregate {
  int a;
  int b;
};

union Union {
  int i;
  float f;
};

struct RefQualified {
  auto operator=(const RefQualified&) & -> RefQualified&;
};

struct CopyAndMove {
  auto operator=(const CopyAndMove&) -> CopyAndMove&;
  auto operator=(CopyAndMove&&) -> CopyAndMove&;
};

struct NoBool {};

struct Deleted {
  auto operator=(const Deleted&) -> Deleted& = delete;
};

struct MoveOnly {
  MoveOnly(MoveOnly&&);
  auto operator=(MoveOnly&&) -> MoveOnly&;
};

struct Ambiguous {
  auto operator=(long) -> Ambiguous&;
  auto operator=(unsigned) -> Ambiguous&;
};

class Private {
  auto operator=(const Private&) -> Private&;
};

// Nothing instantiates `R<int>` or `R<char>` before the queries below.
template <typename T>
struct R {
  auto operator=(const R&) -> R&;
};
using RInt = R<int>;
using RChar = R<char>;

struct MemberTemplate {
  template <typename T>
  auto operator=(T&& other) -> MemberTemplate&;
};

struct Incomplete;

enum class E { A, B };

// --- generic.carbon

library "[[@TEST_NAME]]";

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  dst = src;
}

fn AssignFrom[U: type, T: Core.AssignWith(U)](ref dst: T, src: U) {
  dst = src;
}

// Answers whether `Self impls Core.AssignWith(U)` without a failed deduction.
interface IsAssignableFrom(U: type) {
  let Result: bool;
}

final impl forall [U: type, T: Core.AssignWith(U)] T as IsAssignableFrom(U)
    where .Result = true {}
impl forall [U: type, T: type] T as IsAssignableFrom(U)
    where .Result = false {}

fn AssertAssignableFrom(generic U: type,
                        unused generic T: IsAssignableFrom(U)
                            where .Result = true) {}
fn AssertNotAssignableFrom(generic U: type,
                           unused generic T: IsAssignableFrom(U)
                               where .Result = false) {}

// --- assign_same.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// The specific's `Core.AssignWith(Cpp.Copyable)` witness is a custom witness of
// `Copyable::operator=(const Copyable&)`.
fn F(ref a: Cpp.Copyable, b: Cpp.Copyable) {
  //@dump-sem-ir-begin
  AssignSame(ref a, b);
  //@dump-sem-ir-end
}

// --- assign_from_int.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

fn F(ref a: Cpp.FromInt, n: i32) {
  AssignFrom(ref a, n);
}

// --- implicit_operator.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// The implicit copy assignment of an aggregate and of a union.
fn F(ref a: Cpp.Aggregate, b: Cpp.Aggregate, ref u: Cpp.Union, v: Cpp.Union) {
  AssignSame(ref a, b);
  AssignSame(ref u, v);
}

// --- ref_qualified.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// The left operand is an lvalue, so `operator=(...) &` is viable.
fn F(ref a: Cpp.RefQualified, b: Cpp.RefQualified) {
  AssignSame(ref a, b);
}

// --- copy_and_move.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// `src` is a value, a `const` prvalue to C++, so copy assignment is selected,
// also when the argument is a temporary.
fn F(ref a: Cpp.CopyAndMove, b: Cpp.CopyAndMove) {
  //@dump-sem-ir-begin
  AssignSame(ref a, b);
  //@dump-sem-ir-end
}

// --- carbon_impl_kept.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

impl Cpp.NoBool as Core.AssignWith(bool) {
  fn Op(unused ref self, unused other: bool) {}
}

// C++ has no viable `operator=` for a `bool` right operand, so the Carbon impl
// is used.
fn F(ref a: Cpp.NoBool) {
  AssignFrom(ref a, true);
}

// --- pointer_to_cpp_class.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// The left operand is a pointer, not a C++ class, so no C++ witness is built
// and the prelude's impl for pointers is used, in the generic and directly.
fn F(ref p: Cpp.Copyable*, q: Cpp.Copyable*) {
  AssignSame(ref p, q);
  p = q;
}

// --- member_template.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// For a `const MemberTemplate` prvalue the template deduces
// `T = const MemberTemplate`, so its parameter is `const MemberTemplate&&`,
// which binds the rvalue better than the implicit copy assignment's
// `const MemberTemplate&` does, and the template is selected.
fn F(ref a: Cpp.MemberTemplate, b: Cpp.MemberTemplate) {
  //@dump-sem-ir-begin
  AssignSame(ref a, b);
  //@dump-sem-ir-end
}

// --- uninstantiated_specialization.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// The query is the first use of each specialization, which is completed, and so
// instantiated, before `operator=` is looked up in it.
fn F() {
  AssertAssignableFrom(Cpp.RInt, Cpp.RInt);
}

fn G(ref a: Cpp.RChar, b: Cpp.RChar) {
  AssignSame(ref a, b);
}

// --- import_generic.carbon

library "[[@TEST_NAME]]";

import library "generic";

// A generic that passes its `Core.Assign` witness on to another generic.
fn Wrap[T: Core.Assign](ref a: T, b: T) {
  AssignSame(ref a, b);
}

// --- use_import_generic.carbon

library "[[@TEST_NAME]]";

import library "import_generic";
import Cpp library "types.h";

// The specific for `Cpp.Copyable` is formed here, for a generic declared in an
// imported library that calls a generic declared in another.
fn F(ref a: Cpp.Copyable, b: Cpp.Copyable) {
  Wrap(ref a, b);
}

// --- incomplete_not_assign.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// An incomplete class implements no `Core.AssignWith(U)`, and no class
// implements `Core.AssignWith(U)` for an incomplete class `U`. Neither is
// diagnosed.
fn F() {
  AssertNotAssignableFrom(Cpp.Incomplete, Cpp.Incomplete);
  AssertNotAssignableFrom(Cpp.Incomplete, Cpp.Copyable);
}

// --- enum_not_assign.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// A C++ enum gets no C++ witness; its assignment stays direct (F-023).
fn F() {
  AssertNotAssignableFrom(Cpp.E, Cpp.E);
}

// --- fail_deleted.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

fn F(ref a: Cpp.Deleted, b: Cpp.Deleted) {
  AssignSame(ref a, b);
}

// --- fail_move_only.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// The implicitly deleted copy assignment is selected for a `const MoveOnly`
// prvalue, as in the concrete `fail_move_only_from_variable`.
fn F(ref a: Cpp.MoveOnly, ref b: Cpp.MoveOnly) {
  AssignSame(ref a, b);
}

// --- fail_ambiguous.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

fn F(ref a: Cpp.Ambiguous, n: i32) {
  AssignFrom(ref a, n);
}

// --- fail_private.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// Access is checked from the scope of the first query, as for the compound
// assignments.
fn F(ref a: Cpp.Private, b: Cpp.Private) {
  AssignSame(ref a, b);
}

// --- fail_speculative_deleted.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// The query only asks whether the impl exists, and still reports the deleted
// `operator=`, where C++'s `std::is_copy_assignable` would answer `false`.
fn F() {
  AssertNotAssignableFrom(Cpp.Deleted, Cpp.Deleted);
}
