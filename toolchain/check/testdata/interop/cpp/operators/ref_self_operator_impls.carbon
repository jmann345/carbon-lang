// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/ref_self_operator_impls.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/ref_self_operator_impls.carbon

// ============================================================================
// A C++ class, struct or union implements `Core.Inc`, `Core.Dec` and the
// compound-assignment interfaces, whose `Op` takes `ref self`, by the operator
// that C++ overload resolution selects for a non-const lvalue object.
// ============================================================================

// --- fallback_object_is_ref.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct U {};
struct C {
  C& operator+=(const U&&);
};
''';

// `u` names a variable, so C++ finds no viable `operator+=` for the operands as
// written, and the C++ impl of `Core.AddAssignWith(Cpp.U)` is called. Its
// object is `c` itself, not a value of it.
fn F(ref c: Cpp.C, ref u: Cpp.U) {
  //@dump-sem-ir-begin
  c += u;
  //@dump-sem-ir-end
}

// --- generic_nonmember_lvalue.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct U {};
struct N {};
N& operator+=(N& n, U u);
N& operator++(N& n);
''';

fn AddAssign[U: type, T: Core.AddAssignWith(U)](ref x: T, y: U) {
  x += y;
}

fn Inc[T: Core.Inc](ref x: T) {
  ++x;
}

// A non-member operator that takes `N&` is viable for the object.
fn F(ref n: Cpp.N, u: Cpp.U) {
  //@dump-sem-ir-begin
  AddAssign(ref n, u);
  Inc(ref n);
  //@dump-sem-ir-end
}

// --- generic_ref_qualified_pair.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct P {
  P& operator+=(int) &;
  P& operator+=(int) &&;
  P& operator++() &;
  P& operator++() &&;
};
''';

fn AddAssign[U: type, T: Core.AddAssignWith(U)](ref x: T, y: U) {
  x += y;
}

fn Inc[T: Core.Inc](ref x: T) {
  ++x;
}

// The overloads declared `&` are selected, with the object by reference;
// lower/testdata/interop/cpp/operator_ref_self_impls.carbon shows both.
fn F(ref p: Cpp.P, n: i32) {
  //@dump-sem-ir-begin
  AddAssign(ref p, n);
  Inc(ref p);
  //@dump-sem-ir-end
}

// --- fail_generic_rvalue_qualified.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct R {
  R& operator+=(int) &&;
};
''';

fn AddAssign[U: type, T: Core.AddAssignWith(U)](ref x: T, y: U) {
  x += y;
}

// An operator declared `&&` is not viable for an lvalue object, so `Cpp.R`
// does not implement `Core.AddAssignWith(i32)`.
fn F(ref r: Cpp.R, n: i32) {
  // CHECK:STDERR:        ╭─┤ fail_generic_rvalue_qualified.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn AddAssign[U: type, T: Core.AddAssignWith(U)](ref x: T, y: U) {
  // CHECK:STDERR:        · ─────────────────────────┬───────────────────────────────────────
  // CHECK:STDERR:        ·                          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                             │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   AddAssign(ref r, n);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.R` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.AddAssignWith(i32)`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  AddAssign(ref r, n);
}

// --- fail_carbon_self_nonmember_lvalue.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct U {};
int& operator+=(int& i, U u);
''';

fn AddAssign[U: type, T: Core.AddAssignWith(U)](ref x: T, y: U) {
  x += y;
}

// A `Self` that is not imported from C++ keeps the prvalue object model, so the
// non-member above is not viable for `i32` and no C++ impl is built.
fn F(ref i: i32, u: Cpp.U) {
  // CHECK:STDERR:        ╭─┤ fail_carbon_self_nonmember_lvalue.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn AddAssign[U: type, T: Core.AddAssignWith(U)](ref x: T, y: U) {
  // CHECK:STDERR:        · ─────────────────────────┬───────────────────────────────────────
  // CHECK:STDERR:        ·                          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                             │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   AddAssign(ref i, u);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `i32` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.AddAssignWith(Cpp.U)`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  AddAssign(ref i, u);
}

// CHECK:STDOUT: --- fallback_object_is_ref.carbon = $fallback_object_is_ref
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %U: type = class_type @U [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.7c3: type = facet_type <@AddAssignWith, @AddAssignWith(%U)> [concrete]
// CHECK:STDOUT:   %C.cpp_operator.type: type = fn_type @C.cpp_operator [concrete]
// CHECK:STDOUT:   %C.cpp_operator: %C.cpp_operator.type = struct_value () [concrete]
// CHECK:STDOUT:   %const: type = const_type %U [concrete]
// CHECK:STDOUT:   %ptr.d99: type = ptr_type %const [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.type: type = fn_type @operator_PlusEqual__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk: %operator_PlusEqual__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %C.Op.type: type = fn_type @C.Op [concrete]
// CHECK:STDOUT:   %C.Op: %C.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.2fe: type = ptr_type %U [concrete]
// CHECK:STDOUT:   %custom_witness.ca9: <witness> = custom_witness (%C.Op), @AddAssignWith, @AddAssignWith(%U) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.a26: %AddAssignWith.type.7c3 = facet_value %C, (%custom_witness.ca9) [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.795: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%U, %AddAssignWith.facet.a26) [concrete]
// CHECK:STDOUT:   %.ad4: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.795, %AddAssignWith.facet.a26 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %C.cpp_operator.decl: %C.cpp_operator.type = fn_decl @C.cpp_operator [concrete = constants.%C.cpp_operator] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.decl: %operator_PlusEqual__carbon_thunk.type = fn_decl @operator_PlusEqual__carbon_thunk [concrete = constants.%operator_PlusEqual__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%c.param: ref %C, %u.param: ref %U) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %u.ref: ref %U = name_ref u, %u
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.ad4 = impl_witness_access constants.%custom_witness.ca9, element0 [concrete = constants.%C.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %c.ref, %impl.elem0
// CHECK:STDOUT:   %.loc16_8.1: %U = acquire_value %u.ref
// CHECK:STDOUT:   %Op.ref: %C.cpp_operator.type = name_ref Op, imports.%C.cpp_operator.decl [concrete = constants.%C.cpp_operator]
// CHECK:STDOUT:   %C.cpp_operator.bound: <bound method> = bound_method %c.ref, %Op.ref
// CHECK:STDOUT:   %.loc16_8.2: ref %U = value_as_ref %.loc16_8.1
// CHECK:STDOUT:   %addr: %ptr.2fe = addr_of %.loc16_8.2
// CHECK:STDOUT:   %.loc16_5.1: %ptr.d99 = as_compatible %addr
// CHECK:STDOUT:   %.loc16_5.2: %ptr.d99 = converted %addr, %.loc16_5.1
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.call: ref %C = call imports.%operator_PlusEqual__carbon_thunk.decl(%c.ref, %.loc16_5.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_nonmember_lvalue.carbon = $generic_nonmember_lvalue
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %AddAssign.type: type = fn_type @AddAssign [concrete]
// CHECK:STDOUT:   %AddAssign: %AddAssign.type = struct_value () [concrete]
// CHECK:STDOUT:   %Inc.type.3ec: type = facet_type <@Inc.1> [concrete]
// CHECK:STDOUT:   %Inc.type.a28: type = fn_type @Inc.loc15 [concrete]
// CHECK:STDOUT:   %Inc: %Inc.type.a28 = struct_value () [concrete]
// CHECK:STDOUT:   %N: type = class_type @N [concrete]
// CHECK:STDOUT:   %U.316: type = class_type @U [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.7c3: type = facet_type <@AddAssignWith, @AddAssignWith(%U.316)> [concrete]
// CHECK:STDOUT:   %Op.type.442b68.1: type = fn_type @Op.1 [concrete]
// CHECK:STDOUT:   %Op.72717c.1: %Op.type.442b68.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.dd7: <witness> = custom_witness (%Op.72717c.1), @AddAssignWith, @AddAssignWith(%U.316) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.2df: %AddAssignWith.type.7c3 = facet_value %N, (%custom_witness.dd7) [concrete]
// CHECK:STDOUT:   %AddAssign.specific_fn: <specific function> = specific_function %AddAssign, @AddAssign(%U.316, %AddAssignWith.facet.2df) [concrete]
// CHECK:STDOUT:   %Op.type.442b68.2: type = fn_type @Op.2 [concrete]
// CHECK:STDOUT:   %Op.72717c.2: %Op.type.442b68.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.25a: <witness> = custom_witness (%Op.72717c.2), @Inc.1 [concrete]
// CHECK:STDOUT:   %Inc.facet.38b: %Inc.type.3ec = facet_value %N, (%custom_witness.25a) [concrete]
// CHECK:STDOUT:   %Inc.specific_fn: <specific function> = specific_function %Inc, @Inc.loc15(%Inc.facet.38b) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%n.param: ref %N, %u.param: %U.316) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %AddAssign.ref: %AddAssign.type = name_ref AddAssign, file.%AddAssign.decl [concrete = constants.%AddAssign]
// CHECK:STDOUT:   %n.ref.loc22: ref %N = name_ref n, %n
// CHECK:STDOUT:   %.loc22_13: %N = ref_tag %n.ref.loc22
// CHECK:STDOUT:   %u.ref: %U.316 = name_ref u, %u
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AddAssignWith.facet: %AddAssignWith.type.7c3 = facet_value constants.%N, (constants.%custom_witness.dd7) [concrete = constants.%AddAssignWith.facet.2df]
// CHECK:STDOUT:   %.loc22_21: %AddAssignWith.type.7c3 = converted constants.%N, %AddAssignWith.facet [concrete = constants.%AddAssignWith.facet.2df]
// CHECK:STDOUT:   %AddAssign.specific_fn: <specific function> = specific_function %AddAssign.ref, @AddAssign(constants.%U.316, constants.%AddAssignWith.facet.2df) [concrete = constants.%AddAssign.specific_fn]
// CHECK:STDOUT:   %AddAssign.call: init %empty_tuple.type = call %AddAssign.specific_fn(%n.ref.loc22, %u.ref)
// CHECK:STDOUT:   %Inc.ref: %Inc.type.a28 = name_ref Inc, file.%Inc.decl [concrete = constants.%Inc]
// CHECK:STDOUT:   %n.ref.loc23: ref %N = name_ref n, %n
// CHECK:STDOUT:   %.loc23_7: %N = ref_tag %n.ref.loc23
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Inc.facet.loc23_12.1: %Inc.type.3ec = facet_value constants.%N, (constants.%custom_witness.25a) [concrete = constants.%Inc.facet.38b]
// CHECK:STDOUT:   %.loc23_12.1: %Inc.type.3ec = converted constants.%N, %Inc.facet.loc23_12.1 [concrete = constants.%Inc.facet.38b]
// CHECK:STDOUT:   %Inc.facet.loc23_12.2: %Inc.type.3ec = facet_value constants.%N, (constants.%custom_witness.25a) [concrete = constants.%Inc.facet.38b]
// CHECK:STDOUT:   %.loc23_12.2: %Inc.type.3ec = converted constants.%N, %Inc.facet.loc23_12.2 [concrete = constants.%Inc.facet.38b]
// CHECK:STDOUT:   %Inc.specific_fn: <specific function> = specific_function %Inc.ref, @Inc.loc15(constants.%Inc.facet.38b) [concrete = constants.%Inc.specific_fn]
// CHECK:STDOUT:   %Inc.call: init %empty_tuple.type = call %Inc.specific_fn(%n.ref.loc23)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_ref_qualified_pair.carbon = $generic_ref_qualified_pair
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %AddAssign.type: type = fn_type @AddAssign [concrete]
// CHECK:STDOUT:   %AddAssign: %AddAssign.type = struct_value () [concrete]
// CHECK:STDOUT:   %Inc.type.3ec: type = facet_type <@Inc.1> [concrete]
// CHECK:STDOUT:   %Inc.type.a28: type = fn_type @Inc.loc17 [concrete]
// CHECK:STDOUT:   %Inc: %Inc.type.a28 = struct_value () [concrete]
// CHECK:STDOUT:   %P: type = class_type @P [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.1ad: type = facet_type <@AddAssignWith, @AddAssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %P.Op.type.83af6e.1: type = fn_type @P.Op.1 [concrete]
// CHECK:STDOUT:   %P.Op.4dca31.1: %P.Op.type.83af6e.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.63c: <witness> = custom_witness (%P.Op.4dca31.1), @AddAssignWith, @AddAssignWith(%i32) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.5dd: %AddAssignWith.type.1ad = facet_value %P, (%custom_witness.63c) [concrete]
// CHECK:STDOUT:   %AddAssign.specific_fn: <specific function> = specific_function %AddAssign, @AddAssign(%i32, %AddAssignWith.facet.5dd) [concrete]
// CHECK:STDOUT:   %P.Op.type.83af6e.2: type = fn_type @P.Op.2 [concrete]
// CHECK:STDOUT:   %P.Op.4dca31.2: %P.Op.type.83af6e.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.f3f: <witness> = custom_witness (%P.Op.4dca31.2), @Inc.1 [concrete]
// CHECK:STDOUT:   %Inc.facet.9fa: %Inc.type.3ec = facet_value %P, (%custom_witness.f3f) [concrete]
// CHECK:STDOUT:   %Inc.specific_fn: <specific function> = specific_function %Inc, @Inc.loc17(%Inc.facet.9fa) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%p.param: ref %P, %n.param: %i32) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %AddAssign.ref: %AddAssign.type = name_ref AddAssign, file.%AddAssign.decl [concrete = constants.%AddAssign]
// CHECK:STDOUT:   %p.ref.loc25: ref %P = name_ref p, %p
// CHECK:STDOUT:   %.loc25_13: %P = ref_tag %p.ref.loc25
// CHECK:STDOUT:   %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AddAssignWith.facet: %AddAssignWith.type.1ad = facet_value constants.%P, (constants.%custom_witness.63c) [concrete = constants.%AddAssignWith.facet.5dd]
// CHECK:STDOUT:   %.loc25_21: %AddAssignWith.type.1ad = converted constants.%P, %AddAssignWith.facet [concrete = constants.%AddAssignWith.facet.5dd]
// CHECK:STDOUT:   %AddAssign.specific_fn: <specific function> = specific_function %AddAssign.ref, @AddAssign(constants.%i32, constants.%AddAssignWith.facet.5dd) [concrete = constants.%AddAssign.specific_fn]
// CHECK:STDOUT:   %AddAssign.call: init %empty_tuple.type = call %AddAssign.specific_fn(%p.ref.loc25, %n.ref)
// CHECK:STDOUT:   %Inc.ref: %Inc.type.a28 = name_ref Inc, file.%Inc.decl [concrete = constants.%Inc]
// CHECK:STDOUT:   %p.ref.loc26: ref %P = name_ref p, %p
// CHECK:STDOUT:   %.loc26_7: %P = ref_tag %p.ref.loc26
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Inc.facet.loc26_12.1: %Inc.type.3ec = facet_value constants.%P, (constants.%custom_witness.f3f) [concrete = constants.%Inc.facet.9fa]
// CHECK:STDOUT:   %.loc26_12.1: %Inc.type.3ec = converted constants.%P, %Inc.facet.loc26_12.1 [concrete = constants.%Inc.facet.9fa]
// CHECK:STDOUT:   %Inc.facet.loc26_12.2: %Inc.type.3ec = facet_value constants.%P, (constants.%custom_witness.f3f) [concrete = constants.%Inc.facet.9fa]
// CHECK:STDOUT:   %.loc26_12.2: %Inc.type.3ec = converted constants.%P, %Inc.facet.loc26_12.2 [concrete = constants.%Inc.facet.9fa]
// CHECK:STDOUT:   %Inc.specific_fn: <specific function> = specific_function %Inc.ref, @Inc.loc17(constants.%Inc.facet.9fa) [concrete = constants.%Inc.specific_fn]
// CHECK:STDOUT:   %Inc.call: init %empty_tuple.type = call %Inc.specific_fn(%p.ref.loc26)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
