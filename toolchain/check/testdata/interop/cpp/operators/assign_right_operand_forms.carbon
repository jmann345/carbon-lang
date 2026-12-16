// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/assign_right_operand_forms.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/assign_right_operand_forms.carbon

// ============================================================================
// What reaches C++ as the right operand of an assignment to a C++ class
// decides whether a Carbon impl of `Core.AssignWith` can be called. Each split
// has an impl that matches the operands exactly.
// ============================================================================

// --- fail_todo_unmapped_right_operand_does_not_reach_carbon_impl.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct N {
  int n;
};
''';

impl Cpp.N as Core.AssignWith((i32, i32)*) {
  fn Op(ref self, unused other: (i32, i32)*) { self.n = 1; }
}

// TODO: Call the impl. A pointer to a tuple is not decomposed and has no C++
// type, so building the arguments for the C++ lookup of `operator=` fails
// before any candidate is considered, and the impl is not reached.
fn F(ref a: Cpp.N, p: (i32, i32)*) {
  // CHECK:STDERR:        ╭─┤ fail_todo_unmapped_right_operand_does_not_reach_carbon_impl.carbon:[[@LINE+7]]:7
  // CHECK:STDERR: ->     │   a = p;
  // CHECK:STDERR:        ·       ┳
  // CHECK:STDERR:        ·       ┗━━┫ error: call argument of type `(i32, i32)*` is not supported
  // CHECK:STDERR:        ·          ┃        [CppCallArgTypeNotSupported]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  a = p;
}

// --- tuple_object_selects_cpp_operator_over_carbon_impl.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Pt {
  Pt(int x, int y);
  auto operator=(const Pt&) -> Pt&;
  int first;
};
''';

impl Cpp.Pt as Core.AssignWith((i32, i32)) {
  fn Op(ref self, other: (i32, i32)) { self.first = other.0; }
}

// A tuple object is offered to C++ as a braced list of its elements, as a tuple
// literal is. `Pt(int, int)` makes `operator=(const Pt&)` viable, so it is
// called on a temporary built from `t`, and the impl is not called.
fn F(ref p: Cpp.Pt, t: (i32, i32)) {
  //@dump-sem-ir-begin
  p = t;
  //@dump-sem-ir-end
}

// --- fail_todo_tuple_object_selects_cpp_aggregate_over_carbon_impl.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
// CHECK:STDERR:        ╭─┤ fail_todo_tuple_object_selects_cpp_aggregate_over_carbon_impl.carbon:[[@LINE+16]]:8
// CHECK:STDERR: ->     │ struct P {
// CHECK:STDERR:        ·        ┳
// CHECK:STDERR:        ·        ┗━━┫ error: cannot implicitly convert expression of type `(i32, i32)` to
// CHECK:STDERR:        ·        │  ┃        `Cpp.P`
// CHECK:STDERR:        ·        │  ┃        [ConversionFailure]
// CHECK:STDERR:        ·        ╰────┤ initializing function parameter [InCallToFunctionParam]
// CHECK:STDERR:        ·        ╰──────┤ type `(i32, i32)` does not implement interface
// CHECK:STDERR:        ·               │ `Core.ImplicitAs(Cpp.P)`
// CHECK:STDERR:        ·               │ [MissingImplInMemberAccessInContext]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   a = t;
// CHECK:STDERR:        ·       ┬
// CHECK:STDERR:        ·       ╰──┤ argument passed here [InCallArgForVarParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
struct P {
  int x;
  int y;
};
''';

impl Cpp.P as Core.AssignWith((i32, i32)) {
  fn Op(ref self, other: (i32, i32)) {
    self.x = other.0;
    self.y = other.1;
  }
}

// TODO: C++ accepts the braced list of the elements of `t` for the implicit
// `operator=` of the aggregate `P`, so that operator is selected and the impl
// is not reached. Carbon cannot build the `P` temporary from a tuple yet. The
// error is at the C++ class, the location of that operator's `var` parameter,
// and a note marks the right operand.
fn F(ref a: Cpp.P, t: (i32, i32)) {
  a = t;
}

// CHECK:STDOUT: --- tuple_object_selects_cpp_operator_over_carbon_impl.carbon = $tuple_object_selects_cpp_operator_over_carbon_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Pt: type = class_type @Pt [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %const: type = const_type %Pt [concrete]
// CHECK:STDOUT:   %ptr.11c: type = ptr_type %const [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type: type = fn_type @operator_Equal__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk: %operator_Equal__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.bf0: type = ptr_type %Pt [concrete]
// CHECK:STDOUT:   %Pt__carbon_thunk.type: type = fn_type @Pt__carbon_thunk [concrete]
// CHECK:STDOUT:   %Pt__carbon_thunk: %Pt__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %Pt.cpp_destructor.type: type = fn_type @Pt.cpp_destructor [concrete]
// CHECK:STDOUT:   %Pt.cpp_destructor: %Pt.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.fe1: <witness> = custom_witness (%Pt.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.eaa: %SubobjectDestroy.type = facet_value %Pt, (%custom_witness.fe1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.72d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.eaa) [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %Pt, (%DestroyImpl.impl_witness.72d, %custom_witness.fe1) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl: %operator_Equal__carbon_thunk.type = fn_decl @operator_Equal__carbon_thunk [concrete = constants.%operator_Equal__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Pt__carbon_thunk.decl: %Pt__carbon_thunk.type = fn_decl @Pt__carbon_thunk [concrete = constants.%Pt__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%p.param: ref %Pt, %t.param: %tuple.type.35f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: ref %Pt = name_ref p, %p
// CHECK:STDOUT:   %t.ref: %tuple.type.35f = name_ref t, %t
// CHECK:STDOUT:   %.loc21_7.1: ref %Pt = temporary_storage
// CHECK:STDOUT:   %tuple.elem0: %i32 = tuple_access %t.ref, element0
// CHECK:STDOUT:   %tuple.elem1: %i32 = tuple_access %t.ref, element1
// CHECK:STDOUT:   %addr.loc21_7: %ptr.bf0 = addr_of %.loc21_7.1
// CHECK:STDOUT:   %Pt__carbon_thunk.call: init %empty_tuple.type = call imports.%Pt__carbon_thunk.decl(%tuple.elem0, %tuple.elem1, %addr.loc21_7)
// CHECK:STDOUT:   %.loc21_7.2: init %Pt to %.loc21_7.1 = mark_in_place_init %Pt__carbon_thunk.call
// CHECK:STDOUT:   %.loc21_7.3: init %Pt = converted %t.ref, %.loc21_7.2
// CHECK:STDOUT:   %.loc21_7.4: ref %Pt = temporary %.loc21_7.1, %.loc21_7.3
// CHECK:STDOUT:   %.loc21_7.5: %Pt = acquire_value %.loc21_7.4
// CHECK:STDOUT:   %.loc21_7.6: ref %Pt = value_as_ref %.loc21_7.5
// CHECK:STDOUT:   %addr.loc21_5: %ptr.bf0 = addr_of %.loc21_7.6
// CHECK:STDOUT:   %.loc21_5.1: %ptr.11c = as_compatible %addr.loc21_5
// CHECK:STDOUT:   %.loc21_5.2: %ptr.11c = converted %addr.loc21_5, %.loc21_5.1
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call: ref %Pt = call imports.%operator_Equal__carbon_thunk.decl(%p.ref, %.loc21_5.2)
// CHECK:STDOUT:   %Destroy.facet.loc21_7.1: %Destroy.type = facet_value constants.%Pt, (constants.%DestroyImpl.impl_witness.72d, constants.%custom_witness.fe1) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc21_7.7: %Destroy.type = converted constants.%Pt, %Destroy.facet.loc21_7.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc21_7.2: %Destroy.type = facet_value constants.%Pt, (constants.%DestroyImpl.impl_witness.72d, constants.%custom_witness.fe1) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc21_7.8: %Destroy.type = converted constants.%Pt, %Destroy.facet.loc21_7.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc21_7.4)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
