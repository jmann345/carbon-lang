// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/assign_value_operand_fallback.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/assign_value_operand_fallback.carbon

// ============================================================================
// When C++ overload resolution finds no viable `operator=` for the operands as
// written, an assignment looks up `Core.AssignWith(U)`. Impl lookup builds the
// C++ impl for a value right operand and selects it ahead of a Carbon impl.
// ============================================================================

// --- const_rvalue_only.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct U {};
struct C {
  C& operator=(const U&&);
};
''';

// `u` names a variable, so C++ finds no viable `operator=` for it. The C++
// impl of `Core.AssignWith(Cpp.U)` treats `u` as a value, which binds to
// `const U&&`, and its `Op` is called. C++ rejects `c = u`.
fn RefRightOperand(ref c: Cpp.C, ref u: Cpp.U) {
  //@dump-sem-ir-begin
  c = u;
  //@dump-sem-ir-end
}

// A value right operand selects `operator=` in the lookup for the operands as
// written, and no impl is looked up.
fn ValueRightOperand(ref c: Cpp.C, u: Cpp.U) {
  //@dump-sem-ir-begin
  c = u;
  //@dump-sem-ir-end
}

// --- cpp_impl_over_carbon_impl.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct V {};
struct D {
  D& operator=(const V&&);
  int n;
};
''';

impl Cpp.D as Core.AssignWith(Cpp.V) {
  fn Op(ref self, _: Cpp.V) { self.n = 1; }
}

// The C++ impl is selected, not the Carbon impl above. This pins the current
// default: impl lookup lets any C++ impl replace a Carbon one, and whether a
// Carbon impl should win instead is open upstream.
fn F(ref d: Cpp.D, ref v: Cpp.V) {
  //@dump-sem-ir-begin
  d = v;
  //@dump-sem-ir-end
}

// --- generic_calls_the_same_operator.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Y {};
// `g = y` with `y` naming a variable finds no viable `operator=` as written.
struct G {
  G& operator=(const Y&&);
};
''';

fn AssignGeneric[T: Core.AssignWith(Cpp.Y)](ref t: T, ref y: Cpp.Y) {
  t = y;
}

// The generic is given the same C++ impl that `g = y` selects.
fn F(ref g: Cpp.G, ref y: Cpp.Y) {
  //@dump-sem-ir-begin
  AssignGeneric(ref g, ref y);
  g = y;
  //@dump-sem-ir-end
}

// --- fail_deleted_for_value.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct X {};
struct F {
  F& operator=(const X&&) = delete;
};
''';

fn G(ref f: Cpp.F, ref x: Cpp.X) {
  //@dump-sem-ir-begin
  // CHECK:STDERR:        ╭─┤ fail_deleted_for_value.carbon:[[@LINE+20]]:5
  // CHECK:STDERR:        │ struct F {
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function (the implicit copy assignment operator) not
  // CHECK:STDERR:        ·        │  │ viable: no known conversion from 'const X' to 'const F' for 1st
  // CHECK:STDERR:        ·        │  │ argument
  // CHECK:STDERR:        ·        │  │ [CppInteropParseNote]
  // CHECK:STDERR:        ·        ╰────┤ candidate function (the implicit move assignment operator) not
  // CHECK:STDERR:        ·             │ viable: no known conversion from 'const X' to 'F' for 1st argument
  // CHECK:STDERR:        ·             │ [CppInteropParseNote]
  // CHECK:STDERR:        │   F& operator=(const X&&) = delete;
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function has been explicitly deleted [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   f = x;
  // CHECK:STDERR:        ·     ┳
  // CHECK:STDERR:        ·     ┗━━┫ error: overload resolution selected deleted operator '='
  // CHECK:STDERR:        ·        ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  f = x;
  //@dump-sem-ir-end
}

// --- fail_deleted_for_value_with_carbon_impl.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct X {};
struct H {
  H& operator=(const X&&) = delete;
  int n;
};
''';

impl Cpp.H as Core.AssignWith(Cpp.X) {
  fn Op(ref self, _: Cpp.X) { self.n = 1; }
}

// C++ finds no viable `operator=` for `x` as written. For a value it selects
// the deleted `operator=`, and that selection, not the Carbon impl above,
// decides the statement.
fn F(ref h: Cpp.H, ref x: Cpp.X) {
  //@dump-sem-ir-begin
  // CHECK:STDERR:        ╭─┤ fail_deleted_for_value_with_carbon_impl.carbon:[[@LINE+20]]:5
  // CHECK:STDERR:        │ struct H {
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function (the implicit copy assignment operator) not
  // CHECK:STDERR:        ·        │  │ viable: no known conversion from 'const X' to 'const H' for 1st
  // CHECK:STDERR:        ·        │  │ argument
  // CHECK:STDERR:        ·        │  │ [CppInteropParseNote]
  // CHECK:STDERR:        ·        ╰────┤ candidate function (the implicit move assignment operator) not
  // CHECK:STDERR:        ·             │ viable: no known conversion from 'const X' to 'H' for 1st argument
  // CHECK:STDERR:        ·             │ [CppInteropParseNote]
  // CHECK:STDERR:        │   H& operator=(const X&&) = delete;
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function has been explicitly deleted [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   h = x;
  // CHECK:STDERR:        ·     ┳
  // CHECK:STDERR:        ·     ┗━━┫ error: overload resolution selected deleted operator '='
  // CHECK:STDERR:        ·        ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  h = x;
  //@dump-sem-ir-end
}

// --- fail_deleted_for_value_generic_with_carbon_impl.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct X {};
struct H {
  H& operator=(const X&&) = delete;
  int n;
};
''';

impl Cpp.H as Core.AssignWith(Cpp.X) {
  fn Op(ref self, _: Cpp.X) { self.n = 1; }
}

fn AssignGeneric[T: Core.AssignWith(Cpp.X)](ref t: T, ref x: Cpp.X) {
  t = x;
}

// The generic is not given the Carbon impl: the C++ selection for a value is
// the deleted `operator=`, as it is for `h = x`.
fn F(ref h: Cpp.H, ref x: Cpp.X) {
  //@dump-sem-ir-begin
  // CHECK:STDERR:        ╭─┤ fail_deleted_for_value_generic_with_carbon_impl.carbon:[[@LINE+26]]:29
  // CHECK:STDERR:        │ struct H {
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function (the implicit copy assignment operator) not
  // CHECK:STDERR:        ·        │  │ viable: no known conversion from 'const X' to 'const H' for 1st
  // CHECK:STDERR:        ·        │  │ argument
  // CHECK:STDERR:        ·        │  │ [CppInteropParseNote]
  // CHECK:STDERR:        ·        ╰────┤ candidate function (the implicit move assignment operator) not
  // CHECK:STDERR:        ·             │ viable: no known conversion from 'const X' to 'H' for 1st argument
  // CHECK:STDERR:        ·             │ [CppInteropParseNote]
  // CHECK:STDERR:        │   H& operator=(const X&&) = delete;
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function has been explicitly deleted [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn AssignGeneric[T: Core.AssignWith(Cpp.X)](ref t: T, ref x: Cpp.X) {
  // CHECK:STDERR:        · ─────────────────────────┬───────────────────────────────────────────
  // CHECK:STDERR:        ·                          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                             │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   AssignGeneric(ref h, ref x);
  // CHECK:STDERR:        ·                             ┳
  // CHECK:STDERR:        ·                             ┗━━┫ error: overload resolution selected deleted
  // CHECK:STDERR:        ·                                ┃        operator '='
  // CHECK:STDERR:        ·                                ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  AssignGeneric(ref h, ref x);
  //@dump-sem-ir-end
}

// --- fail_ambiguous_for_value_with_carbon_impl.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct P {};
struct Q {};
struct U {
  operator P() const&&;
  operator Q() const&&;
};
struct A {
  A& operator=(P);
  A& operator=(Q);
  int n;
};
''';

impl Cpp.A as Core.AssignWith(Cpp.U) {
  fn Op(ref self, _: Cpp.U) { self.n = 1; }
}

// The conversions of `U` need an rvalue, so C++ finds no viable `operator=`
// for `u` as written. For a value both conversions apply, the selection is
// ambiguous, and the Carbon impl above is not reached.
fn F(ref a: Cpp.A, ref u: Cpp.U) {
  //@dump-sem-ir-begin
  // CHECK:STDERR:        ╭─┤ fail_ambiguous_for_value_with_carbon_impl.carbon:[[@LINE+15]]:5
  // CHECK:STDERR:        │   A& operator=(P);
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   A& operator=(Q);
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   a = u;
  // CHECK:STDERR:        ·     ┳
  // CHECK:STDERR:        ·     ┗━━┫ error: use of overloaded operator '=' is ambiguous (with operand types
  // CHECK:STDERR:        ·        ┃        'A' and 'const U')
  // CHECK:STDERR:        ·        ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  a = u;
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- const_rvalue_only.carbon = $const_rvalue_only
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %U.316: type = class_type @U [concrete]
// CHECK:STDOUT:   %AssignWith.type.421: type = facet_type <@AssignWith, @AssignWith(%U.316)> [concrete]
// CHECK:STDOUT:   %C.cpp_operator.type: type = fn_type @C.cpp_operator [concrete]
// CHECK:STDOUT:   %C.cpp_operator: %C.cpp_operator.type = struct_value () [concrete]
// CHECK:STDOUT:   %const: type = const_type %U.316 [concrete]
// CHECK:STDOUT:   %ptr.d99: type = ptr_type %const [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type: type = fn_type @operator_Equal__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk: %operator_Equal__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %C.Op.type: type = fn_type @C.Op [concrete]
// CHECK:STDOUT:   %C.Op: %C.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.2fe: type = ptr_type %U.316 [concrete]
// CHECK:STDOUT:   %custom_witness.5f6: <witness> = custom_witness (%C.Op), @AssignWith, @AssignWith(%U.316) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.e04: %AssignWith.type.421 = facet_value %C, (%custom_witness.5f6) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.247: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%U.316, %AssignWith.facet.e04) [concrete]
// CHECK:STDOUT:   %.b18: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.247, %AssignWith.facet.e04 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %C.cpp_operator.decl: %C.cpp_operator.type = fn_decl @C.cpp_operator [concrete = constants.%C.cpp_operator] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl: %operator_Equal__carbon_thunk.type = fn_decl @operator_Equal__carbon_thunk [concrete = constants.%operator_Equal__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @RefRightOperand(%c.param: ref %C, %u.param: ref %U.316) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %u.ref: ref %U.316 = name_ref u, %u
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.b18 = impl_witness_access constants.%custom_witness.5f6, element0 [concrete = constants.%C.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %c.ref, %impl.elem0
// CHECK:STDOUT:   %.loc16_7.1: %U.316 = acquire_value %u.ref
// CHECK:STDOUT:   %Op.ref: %C.cpp_operator.type = name_ref Op, imports.%C.cpp_operator.decl [concrete = constants.%C.cpp_operator]
// CHECK:STDOUT:   %C.cpp_operator.bound: <bound method> = bound_method %c.ref, %Op.ref
// CHECK:STDOUT:   %.loc16_7.2: ref %U.316 = value_as_ref %.loc16_7.1
// CHECK:STDOUT:   %addr: %ptr.2fe = addr_of %.loc16_7.2
// CHECK:STDOUT:   %.loc16_5.1: %ptr.d99 = as_compatible %addr
// CHECK:STDOUT:   %.loc16_5.2: %ptr.d99 = converted %addr, %.loc16_5.1
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call: ref %C = call imports.%operator_Equal__carbon_thunk.decl(%c.ref, %.loc16_5.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @ValueRightOperand(%c.param: ref %C, %u.param: %U.316) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %u.ref: %U.316 = name_ref u, %u
// CHECK:STDOUT:   %.loc24_7: ref %U.316 = value_as_ref %u.ref
// CHECK:STDOUT:   %addr: %ptr.2fe = addr_of %.loc24_7
// CHECK:STDOUT:   %.loc24_5.1: %ptr.d99 = as_compatible %addr
// CHECK:STDOUT:   %.loc24_5.2: %ptr.d99 = converted %addr, %.loc24_5.1
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call: ref %C = call imports.%operator_Equal__carbon_thunk.decl(%c.ref, %.loc24_5.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- cpp_impl_over_carbon_impl.carbon = $cpp_impl_over_carbon_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %V: type = class_type @V [concrete]
// CHECK:STDOUT:   %AssignWith.type.d34: type = facet_type <@AssignWith, @AssignWith(%V)> [concrete]
// CHECK:STDOUT:   %D.cpp_operator.type: type = fn_type @D.cpp_operator [concrete]
// CHECK:STDOUT:   %D.cpp_operator: %D.cpp_operator.type = struct_value () [concrete]
// CHECK:STDOUT:   %const.03d: type = const_type %V [concrete]
// CHECK:STDOUT:   %ptr.c13: type = ptr_type %const.03d [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type: type = fn_type @operator_Equal__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk: %operator_Equal__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %D.Op.type: type = fn_type @D.Op [concrete]
// CHECK:STDOUT:   %D.Op: %D.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.136: type = ptr_type %V [concrete]
// CHECK:STDOUT:   %custom_witness.b28: <witness> = custom_witness (%D.Op), @AssignWith, @AssignWith(%V) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.868: %AssignWith.type.d34 = facet_value %D, (%custom_witness.b28) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.5fd: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%V, %AssignWith.facet.868) [concrete]
// CHECK:STDOUT:   %.b02: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.5fd, %AssignWith.facet.868 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %D.cpp_operator.decl: %D.cpp_operator.type = fn_decl @D.cpp_operator [concrete = constants.%D.cpp_operator] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl: %operator_Equal__carbon_thunk.type = fn_decl @operator_Equal__carbon_thunk [concrete = constants.%operator_Equal__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%d.param: ref %D, %v.param: ref %V) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %d.ref: ref %D = name_ref d, %d
// CHECK:STDOUT:   %v.ref: ref %V = name_ref v, %v
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.b02 = impl_witness_access constants.%custom_witness.b28, element0 [concrete = constants.%D.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %d.ref, %impl.elem0
// CHECK:STDOUT:   %.loc21_7.1: %V = acquire_value %v.ref
// CHECK:STDOUT:   %Op.ref: %D.cpp_operator.type = name_ref Op, imports.%D.cpp_operator.decl [concrete = constants.%D.cpp_operator]
// CHECK:STDOUT:   %D.cpp_operator.bound: <bound method> = bound_method %d.ref, %Op.ref
// CHECK:STDOUT:   %.loc21_7.2: ref %V = value_as_ref %.loc21_7.1
// CHECK:STDOUT:   %addr: %ptr.136 = addr_of %.loc21_7.2
// CHECK:STDOUT:   %.loc21_5.1: %ptr.c13 = as_compatible %addr
// CHECK:STDOUT:   %.loc21_5.2: %ptr.c13 = converted %addr, %.loc21_5.1
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call: ref %D = call imports.%operator_Equal__carbon_thunk.decl(%d.ref, %.loc21_5.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_calls_the_same_operator.carbon = $generic_calls_the_same_operator
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Y: type = class_type @Y [concrete]
// CHECK:STDOUT:   %AssignWith.type.86e: type = facet_type <@AssignWith, @AssignWith(%Y)> [concrete]
// CHECK:STDOUT:   %AssignGeneric.type: type = fn_type @AssignGeneric [concrete]
// CHECK:STDOUT:   %AssignGeneric: %AssignGeneric.type = struct_value () [concrete]
// CHECK:STDOUT:   %G: type = class_type @G [concrete]
// CHECK:STDOUT:   %G.cpp_operator.type: type = fn_type @G.cpp_operator [concrete]
// CHECK:STDOUT:   %G.cpp_operator: %G.cpp_operator.type = struct_value () [concrete]
// CHECK:STDOUT:   %const: type = const_type %Y [concrete]
// CHECK:STDOUT:   %ptr.33e: type = ptr_type %const [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type: type = fn_type @operator_Equal__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk: %operator_Equal__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %G.Op.type: type = fn_type @G.Op [concrete]
// CHECK:STDOUT:   %G.Op: %G.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.d13: type = ptr_type %Y [concrete]
// CHECK:STDOUT:   %custom_witness.5da: <witness> = custom_witness (%G.Op), @AssignWith, @AssignWith(%Y) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.cb7: %AssignWith.type.86e = facet_value %G, (%custom_witness.5da) [concrete]
// CHECK:STDOUT:   %AssignGeneric.specific_fn: <specific function> = specific_function %AssignGeneric, @AssignGeneric(%AssignWith.facet.cb7) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.423: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Y, %AssignWith.facet.cb7) [concrete]
// CHECK:STDOUT:   %.660: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.423, %AssignWith.facet.cb7 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %G.cpp_operator.decl: %G.cpp_operator.type = fn_decl @G.cpp_operator [concrete = constants.%G.cpp_operator] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl: %operator_Equal__carbon_thunk.type = fn_decl @operator_Equal__carbon_thunk [concrete = constants.%operator_Equal__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%g.param: ref %G, %y.param: ref %Y) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %AssignGeneric.ref: %AssignGeneric.type = name_ref AssignGeneric, file.%AssignGeneric.decl [concrete = constants.%AssignGeneric]
// CHECK:STDOUT:   %g.ref.loc19: ref %G = name_ref g, %g
// CHECK:STDOUT:   %.loc19_17: %G = ref_tag %g.ref.loc19
// CHECK:STDOUT:   %y.ref.loc19: ref %Y = name_ref y, %y
// CHECK:STDOUT:   %.loc19_24: %Y = ref_tag %y.ref.loc19
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AssignWith.facet.loc19_29.1: %AssignWith.type.86e = facet_value constants.%G, (constants.%custom_witness.5da) [concrete = constants.%AssignWith.facet.cb7]
// CHECK:STDOUT:   %.loc19_29.1: %AssignWith.type.86e = converted constants.%G, %AssignWith.facet.loc19_29.1 [concrete = constants.%AssignWith.facet.cb7]
// CHECK:STDOUT:   %AssignWith.facet.loc19_29.2: %AssignWith.type.86e = facet_value constants.%G, (constants.%custom_witness.5da) [concrete = constants.%AssignWith.facet.cb7]
// CHECK:STDOUT:   %.loc19_29.2: %AssignWith.type.86e = converted constants.%G, %AssignWith.facet.loc19_29.2 [concrete = constants.%AssignWith.facet.cb7]
// CHECK:STDOUT:   %AssignGeneric.specific_fn: <specific function> = specific_function %AssignGeneric.ref, @AssignGeneric(constants.%AssignWith.facet.cb7) [concrete = constants.%AssignGeneric.specific_fn]
// CHECK:STDOUT:   %AssignGeneric.call: init %empty_tuple.type = call %AssignGeneric.specific_fn(%g.ref.loc19, %y.ref.loc19)
// CHECK:STDOUT:   %g.ref.loc20: ref %G = name_ref g, %g
// CHECK:STDOUT:   %y.ref.loc20: ref %Y = name_ref y, %y
// CHECK:STDOUT:   %impl.elem0: %.660 = impl_witness_access constants.%custom_witness.5da, element0 [concrete = constants.%G.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %g.ref.loc20, %impl.elem0
// CHECK:STDOUT:   %.loc20_7.1: %Y = acquire_value %y.ref.loc20
// CHECK:STDOUT:   %Op.ref: %G.cpp_operator.type = name_ref Op, imports.%G.cpp_operator.decl [concrete = constants.%G.cpp_operator]
// CHECK:STDOUT:   %G.cpp_operator.bound: <bound method> = bound_method %g.ref.loc20, %Op.ref
// CHECK:STDOUT:   %.loc20_7.2: ref %Y = value_as_ref %.loc20_7.1
// CHECK:STDOUT:   %addr: %ptr.d13 = addr_of %.loc20_7.2
// CHECK:STDOUT:   %.loc20_5.1: %ptr.33e = as_compatible %addr
// CHECK:STDOUT:   %.loc20_5.2: %ptr.33e = converted %addr, %.loc20_5.1
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call: ref %G = call imports.%operator_Equal__carbon_thunk.decl(%g.ref.loc20, %.loc20_5.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_deleted_for_value.carbon = $fail_deleted_for_value
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %F: type = class_type @F [concrete]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G(%f.param: ref %F, %x.param: ref %X) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %f.ref: ref %F = name_ref f, %f
// CHECK:STDOUT:   %x.ref: ref %X = name_ref x, %x
// CHECK:STDOUT:   %impl.elem0: <error> = impl_witness_access <error>, element0 [concrete = <error>]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_deleted_for_value_with_carbon_impl.carbon = $fail_deleted_for_value_with_carbon_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %H: type = class_type @H [concrete]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%h.param: ref %H, %x.param: ref %X) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %h.ref: ref %H = name_ref h, %h
// CHECK:STDOUT:   %x.ref: ref %X = name_ref x, %x
// CHECK:STDOUT:   %impl.elem0: <error> = impl_witness_access <error>, element0 [concrete = <error>]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_deleted_for_value_generic_with_carbon_impl.carbon = $fail_deleted_for_value_generic_with_carbon_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %H: type = class_type @H [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT:   %AssignWith.type.b1a: type = facet_type <@AssignWith, @AssignWith(%X)> [concrete]
// CHECK:STDOUT:   %AssignGeneric.type: type = fn_type @AssignGeneric [concrete]
// CHECK:STDOUT:   %AssignGeneric: %AssignGeneric.type = struct_value () [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%h.param: ref %H, %x.param: ref %X) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %AssignGeneric.ref: %AssignGeneric.type = name_ref AssignGeneric, file.%AssignGeneric.decl [concrete = constants.%AssignGeneric]
// CHECK:STDOUT:   %h.ref: ref %H = name_ref h, %h
// CHECK:STDOUT:   %.loc50_17: %H = ref_tag %h.ref
// CHECK:STDOUT:   %x.ref: ref %X = name_ref x, %x
// CHECK:STDOUT:   %.loc50_24: %X = ref_tag %x.ref
// CHECK:STDOUT:   %AssignWith.facet.loc50_29.1: %AssignWith.type.b1a = facet_value constants.%H, (<error>) [concrete = <error>]
// CHECK:STDOUT:   %.loc50_29.1: %AssignWith.type.b1a = converted constants.%H, %AssignWith.facet.loc50_29.1 [concrete = <error>]
// CHECK:STDOUT:   %AssignWith.facet.loc50_29.2: %AssignWith.type.b1a = facet_value constants.%H, (<error>) [concrete = <error>]
// CHECK:STDOUT:   %.loc50_29.2: %AssignWith.type.b1a = converted constants.%H, %AssignWith.facet.loc50_29.2 [concrete = <error>]
// CHECK:STDOUT:   %AssignGeneric.specific_fn: <specific function> = specific_function %AssignGeneric.ref, @AssignGeneric(<error>) [concrete = <error>]
// CHECK:STDOUT:   %.loc50_29.3: %empty_tuple.type = call %AssignGeneric.specific_fn(<error>, %x.ref)
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc50_29.4: %empty_tuple.type = converted %.loc50_29.3, %empty_tuple [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_ambiguous_for_value_with_carbon_impl.carbon = $fail_ambiguous_for_value_with_carbon_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %A: type = class_type @A [concrete]
// CHECK:STDOUT:   %U.316: type = class_type @U [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: ref %A, %u.param: ref %U.316) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: ref %A = name_ref a, %a
// CHECK:STDOUT:   %u.ref: ref %U.316 = name_ref u, %u
// CHECK:STDOUT:   %impl.elem0: <error> = impl_witness_access <error>, element0 [concrete = <error>]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
