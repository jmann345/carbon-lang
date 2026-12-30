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

// `src` is a value, a `const` prvalue to C++, so copy assignment is selected.
// The lowering test shows which function is called.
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
  //@dump-sem-ir-begin
  AssignFrom(ref a, true);
  //@dump-sem-ir-end
}

// --- pointer_to_cpp_class.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// The left operand is a pointer, not a C++ class, so no C++ witness is built
// and the prelude's impl for pointers is used, in the generic and directly.
fn F(ref p: Cpp.Copyable*, q: Cpp.Copyable*) {
  //@dump-sem-ir-begin
  AssignSame(ref p, q);
  p = q;
  //@dump-sem-ir-end
}

// --- member_template.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// For a `const MemberTemplate` prvalue the template deduces
// `T = const MemberTemplate`, so its parameter is `const MemberTemplate&&`,
// which binds the rvalue better than the implicit copy assignment's
// `const MemberTemplate&` does, and the template is selected. The lowering test
// shows which function is called.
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

// A C++ enum gets no C++ witness, and its assignment stays direct.
fn F() {
  AssertNotAssignableFrom(Cpp.E, Cpp.E);
}

// --- fail_deleted.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

fn F(ref a: Cpp.Deleted, b: Cpp.Deleted) {
  // CHECK:STDERR:        ╭─┤ fail_deleted.carbon:[[@LINE+19]]:22
  // CHECK:STDERR: ->     │   AssignSame(ref a, b);
  // CHECK:STDERR:        ·                      ┳
  // CHECK:STDERR:        ·                      ┗━━┫ error: overload resolution selected deleted operator
  // CHECK:STDERR:        ·                         ┃        '='
  // CHECK:STDERR:        ·                         ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./types.h
  // CHECK:STDERR:        │   auto operator=(const Deleted&) -> Deleted& = delete;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function has been explicitly deleted [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ generic.carbon
  // CHECK:STDERR:        │ fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  // CHECK:STDERR:        ·    ─────┬────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  AssignSame(ref a, b);
}

// --- fail_move_only.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// The implicitly deleted copy assignment is selected for a `const MoveOnly`
// prvalue, as in the concrete `fail_move_only_from_variable`.
fn F(ref a: Cpp.MoveOnly, ref b: Cpp.MoveOnly) {
  // CHECK:STDERR:        ╭─┤ fail_move_only.carbon:[[@LINE+28]]:22
  // CHECK:STDERR: ->     │   AssignSame(ref a, b);
  // CHECK:STDERR:        ·                      ┳
  // CHECK:STDERR:        ·                      ┗━━┫ error: overload resolution selected deleted operator
  // CHECK:STDERR:        ·                         ┃        '='
  // CHECK:STDERR:        ·                         ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./types.h
  // CHECK:STDERR:        │ struct MoveOnly {
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function (the implicit copy assignment operator) has been
  // CHECK:STDERR:        ·           │ implicitly deleted
  // CHECK:STDERR:        ·           │ [CppInteropParseNote]
  // CHECK:STDERR:        │   MoveOnly(MoveOnly&&);
  // CHECK:STDERR:        │   auto operator=(MoveOnly&&) -> MoveOnly&;
  // CHECK:STDERR:        ·        ┬         ┬─────────
  // CHECK:STDERR:        ·        ╰────────────┤ candidate function not viable [CppInteropParseNote]
  // CHECK:STDERR:        ·                  ╰────┤ 1st argument ('const MoveOnly') would lose const
  // CHECK:STDERR:        ·                       │ qualifier
  // CHECK:STDERR:        ·                       │ [CppInteropParseNoteReason]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ generic.carbon
  // CHECK:STDERR:        │ fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  // CHECK:STDERR:        ·    ─────┬────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  AssignSame(ref a, b);
}

// --- fail_ambiguous.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

fn F(ref a: Cpp.Ambiguous, n: i32) {
  // CHECK:STDERR:        ╭─┤ fail_ambiguous.carbon:[[@LINE+22]]:22
  // CHECK:STDERR: ->     │   AssignFrom(ref a, n);
  // CHECK:STDERR:        ·                      ┳
  // CHECK:STDERR:        ·                      ┗━━┫ error: use of overloaded operator '=' is ambiguous
  // CHECK:STDERR:        ·                         ┃        (with operand types 'Ambiguous' and 'int')
  // CHECK:STDERR:        ·                         ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./types.h
  // CHECK:STDERR:        │   auto operator=(long) -> Ambiguous&;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   auto operator=(unsigned) -> Ambiguous&;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ generic.carbon
  // CHECK:STDERR:        │ fn AssignFrom[U: type, T: Core.AssignWith(U)](ref dst: T, src: U) {
  // CHECK:STDERR:        ·    ─────┬────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  AssignFrom(ref a, n);
}

// --- fail_private.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// Access is checked from the scope of the first query, as for the compound
// assignments.
fn F(ref a: Cpp.Private, b: Cpp.Private) {
  // CHECK:STDERR:        ╭─┤ fail_private.carbon:[[@LINE+19]]:3
  // CHECK:STDERR: ->     │   AssignSame(ref a, b);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot access private member `<C++ operator>` of type
  // CHECK:STDERR:        ·      ┃        `Cpp.Private`
  // CHECK:STDERR:        ·      ┃        [ClassInvalidMemberAccess]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./types.h
  // CHECK:STDERR:        │   auto operator=(const Private&) -> Private&;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ declared here [ClassMemberDeclaration]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ generic.carbon
  // CHECK:STDERR:        │ fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  // CHECK:STDERR:        ·    ─────┬────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  AssignSame(ref a, b);
}

// --- fail_speculative_deleted.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// The query only asks whether the impl exists, and still reports the deleted
// `operator=`, where C++'s `std::is_copy_assignable` would answer `false`.
fn F() {
  // CHECK:STDERR:        ╭─┤ fail_speculative_deleted.carbon:[[@LINE+21]]:51
  // CHECK:STDERR: ->     │   AssertNotAssignableFrom(Cpp.Deleted, Cpp.Deleted);
  // CHECK:STDERR:        ·                                                   ┳
  // CHECK:STDERR:        ·                                                   ┗━━┫ error: overload
  // CHECK:STDERR:        ·                                                      ┃        resolution
  // CHECK:STDERR:        ·                                                      ┃        selected deleted
  // CHECK:STDERR:        ·                                                      ┃        operator '='
  // CHECK:STDERR:        ·                                                      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./types.h
  // CHECK:STDERR:        │   auto operator=(const Deleted&) -> Deleted& = delete;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function has been explicitly deleted [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ generic.carbon
  // CHECK:STDERR:        │ fn AssertNotAssignableFrom(generic U: type,
  // CHECK:STDERR:        ·    ───────────┬───────────
  // CHECK:STDERR:        ·               ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                  │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  AssertNotAssignableFrom(Cpp.Deleted, Cpp.Deleted);
}

// CHECK:STDOUT: --- assign_same.carbon = $assign_same
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Copyable: type = class_type @Copyable [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %AssignSame.type: type = fn_type @AssignSame [concrete]
// CHECK:STDOUT:   %AssignSame: %AssignSame.type = struct_value () [concrete]
// CHECK:STDOUT:   %Assign.type: type = facet_type <@Assign> [concrete]
// CHECK:STDOUT:   %Copyable.Op.type: type = fn_type @Copyable.Op [concrete]
// CHECK:STDOUT:   %Copyable.Op: %Copyable.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bef: <witness> = custom_witness (%Copyable.Op), @AssignWith, @AssignWith(%Copyable) [concrete]
// CHECK:STDOUT:   %Assign.facet: %Assign.type = facet_value %Copyable, (%custom_witness.bef) [concrete]
// CHECK:STDOUT:   %AssignSame.specific_fn: <specific function> = specific_function %AssignSame, @AssignSame(%Assign.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.AssignSame: %AssignSame.type = import_ref Main//generic, AssignSame, loaded [concrete = constants.%AssignSame]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: ref %Copyable, %b.param: %Copyable) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %AssignSame.ref: %AssignSame.type = name_ref AssignSame, imports.%Main.AssignSame [concrete = constants.%AssignSame]
// CHECK:STDOUT:   %a.ref: ref %Copyable = name_ref a, %a
// CHECK:STDOUT:   %.loc11_14: %Copyable = ref_tag %a.ref
// CHECK:STDOUT:   %b.ref: %Copyable = name_ref b, %b
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Assign.facet.loc11_22.1: %Assign.type = facet_value constants.%Copyable, (constants.%custom_witness.bef) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc11_22.1: %Assign.type = converted constants.%Copyable, %Assign.facet.loc11_22.1 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc11_22.2: %Assign.type = facet_value constants.%Copyable, (constants.%custom_witness.bef) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc11_22.2: %Assign.type = converted constants.%Copyable, %Assign.facet.loc11_22.2 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc11_22.3: %Assign.type = facet_value constants.%Copyable, (constants.%custom_witness.bef) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc11_22.3: %Assign.type = converted constants.%Copyable, %Assign.facet.loc11_22.3 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc11_22.4: %Assign.type = facet_value constants.%Copyable, (constants.%custom_witness.bef) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc11_22.4: %Assign.type = converted constants.%Copyable, %Assign.facet.loc11_22.4 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %AssignSame.specific_fn: <specific function> = specific_function %AssignSame.ref, @AssignSame(constants.%Assign.facet) [concrete = constants.%AssignSame.specific_fn]
// CHECK:STDOUT:   %AssignSame.call: init %empty_tuple.type = call %AssignSame.specific_fn(%a.ref, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- copy_and_move.carbon = $copy_and_move
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %CopyAndMove: type = class_type @CopyAndMove [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %AssignSame.type: type = fn_type @AssignSame [concrete]
// CHECK:STDOUT:   %AssignSame: %AssignSame.type = struct_value () [concrete]
// CHECK:STDOUT:   %Assign.type: type = facet_type <@Assign> [concrete]
// CHECK:STDOUT:   %CopyAndMove.Op.type: type = fn_type @CopyAndMove.Op [concrete]
// CHECK:STDOUT:   %CopyAndMove.Op: %CopyAndMove.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d18: <witness> = custom_witness (%CopyAndMove.Op), @AssignWith, @AssignWith(%CopyAndMove) [concrete]
// CHECK:STDOUT:   %Assign.facet: %Assign.type = facet_value %CopyAndMove, (%custom_witness.d18) [concrete]
// CHECK:STDOUT:   %AssignSame.specific_fn: <specific function> = specific_function %AssignSame, @AssignSame(%Assign.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.AssignSame: %AssignSame.type = import_ref Main//generic, AssignSame, loaded [concrete = constants.%AssignSame]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: ref %CopyAndMove, %b.param: %CopyAndMove) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %AssignSame.ref: %AssignSame.type = name_ref AssignSame, imports.%Main.AssignSame [concrete = constants.%AssignSame]
// CHECK:STDOUT:   %a.ref: ref %CopyAndMove = name_ref a, %a
// CHECK:STDOUT:   %.loc11_14: %CopyAndMove = ref_tag %a.ref
// CHECK:STDOUT:   %b.ref: %CopyAndMove = name_ref b, %b
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Assign.facet.loc11_22.1: %Assign.type = facet_value constants.%CopyAndMove, (constants.%custom_witness.d18) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc11_22.1: %Assign.type = converted constants.%CopyAndMove, %Assign.facet.loc11_22.1 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc11_22.2: %Assign.type = facet_value constants.%CopyAndMove, (constants.%custom_witness.d18) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc11_22.2: %Assign.type = converted constants.%CopyAndMove, %Assign.facet.loc11_22.2 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc11_22.3: %Assign.type = facet_value constants.%CopyAndMove, (constants.%custom_witness.d18) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc11_22.3: %Assign.type = converted constants.%CopyAndMove, %Assign.facet.loc11_22.3 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc11_22.4: %Assign.type = facet_value constants.%CopyAndMove, (constants.%custom_witness.d18) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc11_22.4: %Assign.type = converted constants.%CopyAndMove, %Assign.facet.loc11_22.4 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %AssignSame.specific_fn: <specific function> = specific_function %AssignSame.ref, @AssignSame(constants.%Assign.facet) [concrete = constants.%AssignSame.specific_fn]
// CHECK:STDOUT:   %AssignSame.call: init %empty_tuple.type = call %AssignSame.specific_fn(%a.ref, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- carbon_impl_kept.carbon = $carbon_impl_kept
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %NoBool: type = class_type @NoBool [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %AssignWith.type.bc5: type = facet_type <@AssignWith, @AssignWith(bool)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.b25: <witness> = impl_witness @NoBool.as.AssignWith.impl.%AssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %AssignWith.facet.4ea: %AssignWith.type.bc5 = facet_value %NoBool, (%AssignWith.impl_witness.b25) [concrete]
// CHECK:STDOUT:   %AssignFrom.type: type = fn_type @AssignFrom [concrete]
// CHECK:STDOUT:   %AssignFrom: %AssignFrom.type = struct_value () [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %AssignFrom.specific_fn: <specific function> = specific_function %AssignFrom, @AssignFrom(bool, %AssignWith.facet.4ea) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.AssignFrom: %AssignFrom.type = import_ref Main//generic, AssignFrom, loaded [concrete = constants.%AssignFrom]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: ref %NoBool) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %AssignFrom.ref: %AssignFrom.type = name_ref AssignFrom, imports.%Main.AssignFrom [concrete = constants.%AssignFrom]
// CHECK:STDOUT:   %a.ref: ref %NoBool = name_ref a, %a
// CHECK:STDOUT:   %.loc15_14: %NoBool = ref_tag %a.ref
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %AssignWith.facet: %AssignWith.type.bc5 = facet_value constants.%NoBool, (constants.%AssignWith.impl_witness.b25) [concrete = constants.%AssignWith.facet.4ea]
// CHECK:STDOUT:   %.loc15_25: %AssignWith.type.bc5 = converted constants.%NoBool, %AssignWith.facet [concrete = constants.%AssignWith.facet.4ea]
// CHECK:STDOUT:   %AssignFrom.specific_fn: <specific function> = specific_function %AssignFrom.ref, @AssignFrom(bool, constants.%AssignWith.facet.4ea) [concrete = constants.%AssignFrom.specific_fn]
// CHECK:STDOUT:   %AssignFrom.call: init %empty_tuple.type = call %AssignFrom.specific_fn(%a.ref, %true)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- pointer_to_cpp_class.carbon = $pointer_to_cpp_class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Copyable: type = class_type @Copyable [concrete]
// CHECK:STDOUT:   %ptr.6cb: type = ptr_type %Copyable [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %AssignSame.type: type = fn_type @AssignSame [concrete]
// CHECK:STDOUT:   %AssignSame: %AssignSame.type = struct_value () [concrete]
// CHECK:STDOUT:   %Assign.type: type = facet_type <@Assign> [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.as.AssignWith.impl.Op.type.973: type = fn_type @ptr.as.AssignWith.impl.Op.1, @ptr.as.AssignWith.impl.d1b(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.AssignWith.impl.Op.87c: %ptr.as.AssignWith.impl.Op.type.973 = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.type.1c6: type = facet_type <@AssignWith, @AssignWith(%ptr.6cb)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.f1c: <witness> = impl_witness imports.%AssignWith.impl_witness_table.291, @ptr.as.AssignWith.impl.d1b(%Copyable) [concrete]
// CHECK:STDOUT:   %Assign.facet: %Assign.type = facet_value %ptr.6cb, (%AssignWith.impl_witness.f1c) [concrete]
// CHECK:STDOUT:   %AssignSame.specific_fn: <specific function> = specific_function %AssignSame, @AssignSame(%Assign.facet) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.5c4: %AssignWith.type.1c6 = facet_value %ptr.6cb, (%AssignWith.impl_witness.f1c) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.fe5: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%ptr.6cb, %AssignWith.facet.5c4) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.fe5, %AssignWith.facet.5c4 [concrete]
// CHECK:STDOUT:   %ptr.as.AssignWith.impl.Op.type.d2c: type = fn_type @ptr.as.AssignWith.impl.Op.1, @ptr.as.AssignWith.impl.d1b(%Copyable) [concrete]
// CHECK:STDOUT:   %ptr.as.AssignWith.impl.Op.29e: %ptr.as.AssignWith.impl.Op.type.d2c = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.AssignWith.impl.Op.specific_fn.ba4: <specific function> = specific_function %ptr.as.AssignWith.impl.Op.29e, @ptr.as.AssignWith.impl.Op.1(%Copyable) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.AssignSame: %AssignSame.type = import_ref Main//generic, AssignSame, loaded [concrete = constants.%AssignSame]
// CHECK:STDOUT:   %Core.import_ref.9ee: @ptr.as.AssignWith.impl.d1b.%ptr.as.AssignWith.impl.Op.type (%ptr.as.AssignWith.impl.Op.type.973) = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.AssignWith.impl.d1b.%ptr.as.AssignWith.impl.Op (constants.%ptr.as.AssignWith.impl.Op.87c)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.291 = impl_witness_table (%Core.import_ref.9ee), @ptr.as.AssignWith.impl.d1b [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%p.param: ref %ptr.6cb, %q.param: %ptr.6cb) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %AssignSame.ref: %AssignSame.type = name_ref AssignSame, imports.%Main.AssignSame [concrete = constants.%AssignSame]
// CHECK:STDOUT:   %p.ref.loc11: ref %ptr.6cb = name_ref p, %p
// CHECK:STDOUT:   %.loc11_14: %ptr.6cb = ref_tag %p.ref.loc11
// CHECK:STDOUT:   %q.ref.loc11: %ptr.6cb = name_ref q, %q
// CHECK:STDOUT:   %Assign.facet.loc11_22.1: %Assign.type = facet_value constants.%ptr.6cb, (constants.%AssignWith.impl_witness.f1c) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc11_22.1: %Assign.type = converted constants.%ptr.6cb, %Assign.facet.loc11_22.1 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc11_22.2: %Assign.type = facet_value constants.%ptr.6cb, (constants.%AssignWith.impl_witness.f1c) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc11_22.2: %Assign.type = converted constants.%ptr.6cb, %Assign.facet.loc11_22.2 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc11_22.3: %Assign.type = facet_value constants.%ptr.6cb, (constants.%AssignWith.impl_witness.f1c) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc11_22.3: %Assign.type = converted constants.%ptr.6cb, %Assign.facet.loc11_22.3 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc11_22.4: %Assign.type = facet_value constants.%ptr.6cb, (constants.%AssignWith.impl_witness.f1c) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc11_22.4: %Assign.type = converted constants.%ptr.6cb, %Assign.facet.loc11_22.4 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %AssignSame.specific_fn: <specific function> = specific_function %AssignSame.ref, @AssignSame(constants.%Assign.facet) [concrete = constants.%AssignSame.specific_fn]
// CHECK:STDOUT:   %AssignSame.call: init %empty_tuple.type = call %AssignSame.specific_fn(%p.ref.loc11, %q.ref.loc11)
// CHECK:STDOUT:   %p.ref.loc12: ref %ptr.6cb = name_ref p, %p
// CHECK:STDOUT:   %q.ref.loc12: %ptr.6cb = name_ref q, %q
// CHECK:STDOUT:   %impl.elem0: %.8f2 = impl_witness_access constants.%AssignWith.impl_witness.f1c, element0 [concrete = constants.%ptr.as.AssignWith.impl.Op.29e]
// CHECK:STDOUT:   %bound_method.loc12_5.1: <bound method> = bound_method %p.ref.loc12, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.AssignWith.impl.Op.1(constants.%Copyable) [concrete = constants.%ptr.as.AssignWith.impl.Op.specific_fn.ba4]
// CHECK:STDOUT:   %bound_method.loc12_5.2: <bound method> = bound_method %p.ref.loc12, %specific_fn
// CHECK:STDOUT:   %ptr.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc12_5.2(%p.ref.loc12, %q.ref.loc12)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- member_template.carbon = $member_template
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %MemberTemplate: type = class_type @MemberTemplate [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %AssignSame.type: type = fn_type @AssignSame [concrete]
// CHECK:STDOUT:   %AssignSame: %AssignSame.type = struct_value () [concrete]
// CHECK:STDOUT:   %Assign.type: type = facet_type <@Assign> [concrete]
// CHECK:STDOUT:   %MemberTemplate.Op.type: type = fn_type @MemberTemplate.Op [concrete]
// CHECK:STDOUT:   %MemberTemplate.Op: %MemberTemplate.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.dcf: <witness> = custom_witness (%MemberTemplate.Op), @AssignWith, @AssignWith(%MemberTemplate) [concrete]
// CHECK:STDOUT:   %Assign.facet: %Assign.type = facet_value %MemberTemplate, (%custom_witness.dcf) [concrete]
// CHECK:STDOUT:   %AssignSame.specific_fn: <specific function> = specific_function %AssignSame, @AssignSame(%Assign.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.AssignSame: %AssignSame.type = import_ref Main//generic, AssignSame, loaded [concrete = constants.%AssignSame]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: ref %MemberTemplate, %b.param: %MemberTemplate) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %AssignSame.ref: %AssignSame.type = name_ref AssignSame, imports.%Main.AssignSame [concrete = constants.%AssignSame]
// CHECK:STDOUT:   %a.ref: ref %MemberTemplate = name_ref a, %a
// CHECK:STDOUT:   %.loc14_14: %MemberTemplate = ref_tag %a.ref
// CHECK:STDOUT:   %b.ref: %MemberTemplate = name_ref b, %b
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Assign.facet.loc14_22.1: %Assign.type = facet_value constants.%MemberTemplate, (constants.%custom_witness.dcf) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc14_22.1: %Assign.type = converted constants.%MemberTemplate, %Assign.facet.loc14_22.1 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc14_22.2: %Assign.type = facet_value constants.%MemberTemplate, (constants.%custom_witness.dcf) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc14_22.2: %Assign.type = converted constants.%MemberTemplate, %Assign.facet.loc14_22.2 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc14_22.3: %Assign.type = facet_value constants.%MemberTemplate, (constants.%custom_witness.dcf) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc14_22.3: %Assign.type = converted constants.%MemberTemplate, %Assign.facet.loc14_22.3 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc14_22.4: %Assign.type = facet_value constants.%MemberTemplate, (constants.%custom_witness.dcf) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc14_22.4: %Assign.type = converted constants.%MemberTemplate, %Assign.facet.loc14_22.4 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %AssignSame.specific_fn: <specific function> = specific_function %AssignSame.ref, @AssignSame(constants.%Assign.facet) [concrete = constants.%AssignSame.specific_fn]
// CHECK:STDOUT:   %AssignSame.call: init %empty_tuple.type = call %AssignSame.specific_fn(%a.ref, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
