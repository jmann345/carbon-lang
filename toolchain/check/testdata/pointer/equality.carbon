// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/pointer/equality.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/pointer/equality.carbon

// `==` and `!=` on two pointers of one type use the prelude's impl of
// `Core.EqWith` for every pointer type, which compares the addresses.

// --- builtin_pointee.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Same(p: i32*, q: i32*) -> bool { return p == q; }
fn Different(p: i32*, q: i32*) -> bool { return p != q; }
//@dump-sem-ir-end

// --- const_pointee.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Same(p: const i32*, q: const i32*) -> bool { return p == q; }
//@dump-sem-ir-end

// --- class_pointee.carbon

library "[[@TEST_NAME]]";

class C {
  var v: i32;
}

//@dump-sem-ir-begin
fn Same(p: C*, q: C*) -> bool { return p == q; }
fn Different(p: C*, q: C*) -> bool { return p != q; }
//@dump-sem-ir-end

// --- incomplete_pointee.carbon

library "[[@TEST_NAME]]";

class Incomplete;

// The comparison reads neither pointee, so the pointee type can be incomplete.
//@dump-sem-ir-begin
fn Same(p: Incomplete*, q: Incomplete*) -> bool { return p == q; }
//@dump-sem-ir-end

// --- pointer_pointee.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Same(p: i32**, q: i32**) -> bool { return p == q; }
//@dump-sem-ir-end

// --- cpp_class_pointee.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct S {
  int x;
};
''';

//@dump-sem-ir-begin
fn Same(p: Cpp.S*, q: Cpp.S*) -> bool { return p == q; }
//@dump-sem-ir-end

// --- generic.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Same[T: type](p: T*, q: T*) -> bool { return p == q; }

fn SameI32(p: i32*, q: i32*) -> bool { return Same(p, q); }
//@dump-sem-ir-end

// --- library_impl.carbon

library "[[@TEST_NAME]]";

class C {
  var v: i32;
}

// This impl is more specific than the prelude's impl for every pointer type,
// so `==` on two `C*` selects it.
//@dump-sem-ir-begin
impl C* as Core.EqWith(C*) {
  fn Equal(self, other: C*) -> bool { return self->v == other->v; }
  fn NotEqual(self, other: C*) -> bool { return self->v != other->v; }
}

fn Same(p: C*, q: C*) -> bool { return p == q; }
//@dump-sem-ir-end

// --- generic_library_impl.carbon

library "[[@TEST_NAME]]";

class C {
  var v: i32;
}

impl C* as Core.EqWith(C*) {
  fn Equal(self, other: C*) -> bool { return self->v == other->v; }
  fn NotEqual(self, other: C*) -> bool { return self->v != other->v; }
}

// The prelude's impl is not `final`, so `p == q` in the generic is resolved
// for each specific: for `C` it is the impl above.
//@dump-sem-ir-begin
fn Same[T: type](p: T*, q: T*) -> bool { return p == q; }

fn SameC(p: C*, q: C*) -> bool { return Same(p, q); }
//@dump-sem-ir-end

// --- fail_todo_mixed_const.carbon

library "[[@TEST_NAME]]";

class C {}

// TODO: A `C*` should compare with a `const C*`. `EqWith` is selected without
// implicit conversions and the prelude's impl has one pointer type on both
// sides, so each direction needs an impl of its own.
// CHECK:STDERR:        ╭─┤ fail_todo_mixed_const.carbon:[[@LINE+9]]:58
// CHECK:STDERR: ->     │ fn MutableWithConst(p: C*, q: const C*) -> bool { return p == q; }
// CHECK:STDERR:        ·                                                          ━━━┳━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: cannot access member of interface `Core.EqWith(const C*)` in type `C*`
// CHECK:STDERR:        · ┃        that does not implement that interface
// CHECK:STDERR:        · ┃        [MissingImplInMemberAccess]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn MutableWithConst(p: C*, q: const C*) -> bool { return p == q; }
// CHECK:STDERR:        ╭─┤ fail_todo_mixed_const.carbon:[[@LINE+9]]:58
// CHECK:STDERR: ->     │ fn ConstWithMutable(p: const C*, q: C*) -> bool { return p == q; }
// CHECK:STDERR:        ·                                                          ━━━┳━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: cannot access member of interface `Core.EqWith(C*)` in type `const C*`
// CHECK:STDERR:        · ┃        that does not implement that interface
// CHECK:STDERR:        · ┃        [MissingImplInMemberAccess]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn ConstWithMutable(p: const C*, q: C*) -> bool { return p == q; }

// --- fail_different_pointees.carbon

library "[[@TEST_NAME]]";

class A {}
class B {}

// CHECK:STDERR:        ╭─┤ fail_different_pointees.carbon:[[@LINE+10]]:37
// CHECK:STDERR: ->     │ fn F(p: A*, q: B*) -> bool { return p == q; }
// CHECK:STDERR:        ·                                     ┳━━━━━
// CHECK:STDERR:        ·                                     ┗━━┫ error: cannot access member of
// CHECK:STDERR:        ·                                        ┃        interface `Core.EqWith(B*)` in
// CHECK:STDERR:        ·                                        ┃        type `A*` that does not
// CHECK:STDERR:        ·                                        ┃        implement that interface
// CHECK:STDERR:        ·                                        ┃        [MissingImplInMemberAccess]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(p: A*, q: B*) -> bool { return p == q; }

// --- fail_library_impl_after_use.carbon

library "[[@TEST_NAME]]";

class C {
  var v: i32;
}

// `==` on two `C*` before the library's impl is declared selects the prelude's
// impl for every pointer type. The impl declared after it would have changed
// that answer, so the use is diagnosed, with notes at both impls.
// CHECK:STDERR:        ╭─┤ fail_library_impl_after_use.carbon:[[@LINE+21]]:40
// CHECK:STDERR: ->     │ fn Same(p: C*, q: C*) -> bool { return p == q; }
// CHECK:STDERR:        ·                                        ┳━━━━━
// CHECK:STDERR:        ·                                        ┗━━┫ error: found `impl` that would
// CHECK:STDERR:        ·                                           ┃        change the result of an
// CHECK:STDERR:        ·                                           ┃        earlier use of
// CHECK:STDERR:        ·                                           ┃        `C* as Core.EqWith(C*)`
// CHECK:STDERR:        ·                                           ┃        [PoisonedImplLookupConcreteResult]
// CHECK:STDERR:        │
// CHECK:STDERR:        │ impl C* as Core.EqWith(C*) {
// CHECK:STDERR:        · ──────────────┬─────────────
// CHECK:STDERR:        ·               ╰──┤ the use would select the `impl` here but it was not found yet
// CHECK:STDERR:        ·                  │ [PoisonedImplLookupConcreteResultNoteBadImpl]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/comparison.carbon
// CHECK:STDERR:        │ impl forall [T: type] T* as EqWith(Self) {
// CHECK:STDERR:        · ─────────────────────┬────────────────────
// CHECK:STDERR:        ·                      ╰──┤ the use had selected the `impl` here
// CHECK:STDERR:        ·                         │ [PoisonedImplLookupConcreteResultNotePreviousImpl]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Same(p: C*, q: C*) -> bool { return p == q; }

impl C* as Core.EqWith(C*) {
  fn Equal(self, other: C*) -> bool { return self->v == other->v; }
  fn NotEqual(self, other: C*) -> bool { return self->v != other->v; }
}

// --- fail_ordering.carbon

library "[[@TEST_NAME]]";

class C {}

// Pointers have an equality and no ordering.
// CHECK:STDERR:        ╭─┤ fail_ordering.carbon:[[@LINE+10]]:37
// CHECK:STDERR: ->     │ fn F(p: C*, q: C*) -> bool { return p < q; }
// CHECK:STDERR:        ·                                     ┳━━━━
// CHECK:STDERR:        ·                                     ┗━━┫ error: cannot access member of
// CHECK:STDERR:        ·                                        ┃        interface `Core.OrderedWith(C*)`
// CHECK:STDERR:        ·                                        ┃        in type `C*` that does not
// CHECK:STDERR:        ·                                        ┃        implement that interface
// CHECK:STDERR:        ·                                        ┃        [MissingImplInMemberAccess]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(p: C*, q: C*) -> bool { return p < q; }

// CHECK:STDOUT: --- builtin_pointee.carbon = $builtin_pointee
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.7dc: type = pattern_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.7dc = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.7dc = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %q.param_patt: %pattern_type.7dc = value_param_pattern [concrete]
// CHECK:STDOUT:   %q.patt: %pattern_type.7dc = wrapper_binding_pattern q, %q.param_patt [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Same.type: type = fn_type @Same [concrete]
// CHECK:STDOUT:   %Same: %Same.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.094: type = facet_type <@EqWith, @EqWith(%ptr.a17)> [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.NotEqual.type.0f8: type = fn_type @ptr.as.EqWith.impl.NotEqual, @ptr.as.EqWith.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.NotEqual.51c: %ptr.as.EqWith.impl.NotEqual.type.0f8 = struct_value () [symbolic]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.type.db3: type = fn_type @ptr.as.EqWith.impl.Equal, @ptr.as.EqWith.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.c9e: %ptr.as.EqWith.impl.Equal.type.db3 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.2b4: <witness> = impl_witness imports.%EqWith.impl_witness_table.937, @ptr.as.EqWith.impl(%i32) [concrete]
// CHECK:STDOUT:   %EqWith.facet.92c: %EqWith.type.094 = facet_value %ptr.a17, (%EqWith.impl_witness.2b4) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.b57: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%ptr.a17, %EqWith.facet.92c) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.2ea: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%ptr.a17, %EqWith.facet.92c) [concrete]
// CHECK:STDOUT:   %.8db: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.b57, %EqWith.facet.92c [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.type.7ce: type = fn_type @ptr.as.EqWith.impl.Equal, @ptr.as.EqWith.impl(%i32) [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.ed4: %ptr.as.EqWith.impl.Equal.type.7ce = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.NotEqual.type.1d8: type = fn_type @ptr.as.EqWith.impl.NotEqual, @ptr.as.EqWith.impl(%i32) [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.NotEqual.079: %ptr.as.EqWith.impl.NotEqual.type.1d8 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %ptr.as.EqWith.impl.Equal.ed4, @ptr.as.EqWith.impl.Equal(%i32) [concrete]
// CHECK:STDOUT:   %Different.type: type = fn_type @Different [concrete]
// CHECK:STDOUT:   %Different: %Different.type = struct_value () [concrete]
// CHECK:STDOUT:   %.24e: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.2ea, %EqWith.facet.92c [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.NotEqual.specific_fn: <specific function> = specific_function %ptr.as.EqWith.impl.NotEqual.079, @ptr.as.EqWith.impl.NotEqual(%i32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.024: @ptr.as.EqWith.impl.%ptr.as.EqWith.impl.Equal.type (%ptr.as.EqWith.impl.Equal.type.db3) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.EqWith.impl.%ptr.as.EqWith.impl.Equal (constants.%ptr.as.EqWith.impl.Equal.c9e)]
// CHECK:STDOUT:   %Core.import_ref.d32: @ptr.as.EqWith.impl.%ptr.as.EqWith.impl.NotEqual.type (%ptr.as.EqWith.impl.NotEqual.type.0f8) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.EqWith.impl.%ptr.as.EqWith.impl.NotEqual (constants.%ptr.as.EqWith.impl.NotEqual.51c)]
// CHECK:STDOUT:   %EqWith.impl_witness_table.937 = impl_witness_table (%Core.import_ref.024, %Core.import_ref.d32), @ptr.as.EqWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Same.decl: %Same.type = fn_decl @Same [concrete = constants.%Same] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.7dc = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.7dc = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %q.param_patt: %pattern_type.7dc = value_param_pattern [concrete = constants.%q.param_patt]
// CHECK:STDOUT:     %q.patt: %pattern_type.7dc = wrapper_binding_pattern q, %q.param_patt [concrete = constants.%q.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc5_30.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc5_30.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc5_30.2: Core.Form = init_form %.loc5_30.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %p.param: %ptr.a17 = value_param call_param0
// CHECK:STDOUT:     %.loc5_15: type = splice_block %ptr.loc5_15 [concrete = constants.%ptr.a17] {
// CHECK:STDOUT:       %i32.loc5_12: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %ptr.loc5_15: type = ptr_type %i32.loc5_12 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.a17 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %q.param: %ptr.a17 = value_param call_param1
// CHECK:STDOUT:     %.loc5_24: type = splice_block %ptr.loc5_24 [concrete = constants.%ptr.a17] {
// CHECK:STDOUT:       %i32.loc5_21: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %ptr.loc5_24: type = ptr_type %i32.loc5_21 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %q: %ptr.a17 = wrapper_binding q, %q.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Different.decl: %Different.type = fn_decl @Different [concrete = constants.%Different] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.7dc = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.7dc = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %q.param_patt: %pattern_type.7dc = value_param_pattern [concrete = constants.%q.param_patt]
// CHECK:STDOUT:     %q.patt: %pattern_type.7dc = wrapper_binding_pattern q, %q.param_patt [concrete = constants.%q.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc6_35.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc6_35.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc6_35.2: Core.Form = init_form %.loc6_35.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %p.param: %ptr.a17 = value_param call_param0
// CHECK:STDOUT:     %.loc6_20: type = splice_block %ptr.loc6_20 [concrete = constants.%ptr.a17] {
// CHECK:STDOUT:       %i32.loc6_17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %ptr.loc6_20: type = ptr_type %i32.loc6_17 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.a17 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %q.param: %ptr.a17 = value_param call_param1
// CHECK:STDOUT:     %.loc6_29: type = splice_block %ptr.loc6_29 [concrete = constants.%ptr.a17] {
// CHECK:STDOUT:       %i32.loc6_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %ptr.loc6_29: type = ptr_type %i32.loc6_26 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %q: %ptr.a17 = wrapper_binding q, %q.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Same(%p.param: %ptr.a17, %q.param: %ptr.a17) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %ptr.a17 = name_ref p, %p
// CHECK:STDOUT:   %q.ref: %ptr.a17 = name_ref q, %q
// CHECK:STDOUT:   %impl.elem0: %.8db = impl_witness_access constants.%EqWith.impl_witness.2b4, element0 [concrete = constants.%ptr.as.EqWith.impl.Equal.ed4]
// CHECK:STDOUT:   %bound_method.loc5_46.1: <bound method> = bound_method %p.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.EqWith.impl.Equal(constants.%i32) [concrete = constants.%ptr.as.EqWith.impl.Equal.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_46.2: <bound method> = bound_method %p.ref, %specific_fn
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc5_46.2(%p.ref, %q.ref)
// CHECK:STDOUT:   return %ptr.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Different(%p.param: %ptr.a17, %q.param: %ptr.a17) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %ptr.a17 = name_ref p, %p
// CHECK:STDOUT:   %q.ref: %ptr.a17 = name_ref q, %q
// CHECK:STDOUT:   %impl.elem1: %.24e = impl_witness_access constants.%EqWith.impl_witness.2b4, element1 [concrete = constants.%ptr.as.EqWith.impl.NotEqual.079]
// CHECK:STDOUT:   %bound_method.loc6_51.1: <bound method> = bound_method %p.ref, %impl.elem1
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem1, @ptr.as.EqWith.impl.NotEqual(constants.%i32) [concrete = constants.%ptr.as.EqWith.impl.NotEqual.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_51.2: <bound method> = bound_method %p.ref, %specific_fn
// CHECK:STDOUT:   %ptr.as.EqWith.impl.NotEqual.call: init bool = call %bound_method.loc6_51.2(%p.ref, %q.ref)
// CHECK:STDOUT:   return %ptr.as.EqWith.impl.NotEqual.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- const_pointee.carbon = $const_pointee
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %const: type = const_type %i32 [concrete]
// CHECK:STDOUT:   %ptr.75b: type = ptr_type %const [concrete]
// CHECK:STDOUT:   %pattern_type.6f6: type = pattern_type %ptr.75b [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.6f6 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.6f6 = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %q.param_patt: %pattern_type.6f6 = value_param_pattern [concrete]
// CHECK:STDOUT:   %q.patt: %pattern_type.6f6 = wrapper_binding_pattern q, %q.param_patt [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Same.type: type = fn_type @Same [concrete]
// CHECK:STDOUT:   %Same: %Same.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.233: type = facet_type <@EqWith, @EqWith(%ptr.75b)> [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.type.db3: type = fn_type @ptr.as.EqWith.impl.Equal, @ptr.as.EqWith.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.c9e: %ptr.as.EqWith.impl.Equal.type.db3 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.0f8: <witness> = impl_witness imports.%EqWith.impl_witness_table.937, @ptr.as.EqWith.impl(%const) [concrete]
// CHECK:STDOUT:   %EqWith.facet.ee6: %EqWith.type.233 = facet_value %ptr.75b, (%EqWith.impl_witness.0f8) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.200: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%ptr.75b, %EqWith.facet.ee6) [concrete]
// CHECK:STDOUT:   %.b89: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.200, %EqWith.facet.ee6 [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.type.acb: type = fn_type @ptr.as.EqWith.impl.Equal, @ptr.as.EqWith.impl(%const) [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.d42: %ptr.as.EqWith.impl.Equal.type.acb = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %ptr.as.EqWith.impl.Equal.d42, @ptr.as.EqWith.impl.Equal(%const) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.024: @ptr.as.EqWith.impl.%ptr.as.EqWith.impl.Equal.type (%ptr.as.EqWith.impl.Equal.type.db3) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.EqWith.impl.%ptr.as.EqWith.impl.Equal (constants.%ptr.as.EqWith.impl.Equal.c9e)]
// CHECK:STDOUT:   %Core.import_ref.598 = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.937 = impl_witness_table (%Core.import_ref.024, %Core.import_ref.598), @ptr.as.EqWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Same.decl: %Same.type = fn_decl @Same [concrete = constants.%Same] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.6f6 = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.6f6 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %q.param_patt: %pattern_type.6f6 = value_param_pattern [concrete = constants.%q.param_patt]
// CHECK:STDOUT:     %q.patt: %pattern_type.6f6 = wrapper_binding_pattern q, %q.param_patt [concrete = constants.%q.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc5_42.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc5_42.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc5_42.2: Core.Form = init_form %.loc5_42.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %p.param: %ptr.75b = value_param call_param0
// CHECK:STDOUT:     %.loc5_21: type = splice_block %ptr.loc5_21 [concrete = constants.%ptr.75b] {
// CHECK:STDOUT:       %i32.loc5_18: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %const.loc5_12: type = const_type %i32.loc5_18 [concrete = constants.%const]
// CHECK:STDOUT:       %ptr.loc5_21: type = ptr_type %const.loc5_12 [concrete = constants.%ptr.75b]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.75b = wrapper_binding p, %p.param
// CHECK:STDOUT:     %q.param: %ptr.75b = value_param call_param1
// CHECK:STDOUT:     %.loc5_36: type = splice_block %ptr.loc5_36 [concrete = constants.%ptr.75b] {
// CHECK:STDOUT:       %i32.loc5_33: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %const.loc5_27: type = const_type %i32.loc5_33 [concrete = constants.%const]
// CHECK:STDOUT:       %ptr.loc5_36: type = ptr_type %const.loc5_27 [concrete = constants.%ptr.75b]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %q: %ptr.75b = wrapper_binding q, %q.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Same(%p.param: %ptr.75b, %q.param: %ptr.75b) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %ptr.75b = name_ref p, %p
// CHECK:STDOUT:   %q.ref: %ptr.75b = name_ref q, %q
// CHECK:STDOUT:   %impl.elem0: %.b89 = impl_witness_access constants.%EqWith.impl_witness.0f8, element0 [concrete = constants.%ptr.as.EqWith.impl.Equal.d42]
// CHECK:STDOUT:   %bound_method.loc5_58.1: <bound method> = bound_method %p.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.EqWith.impl.Equal(constants.%const) [concrete = constants.%ptr.as.EqWith.impl.Equal.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_58.2: <bound method> = bound_method %p.ref, %specific_fn
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc5_58.2(%p.ref, %q.ref)
// CHECK:STDOUT:   return %ptr.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- class_pointee.carbon = $class_pointee
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %ptr.6b6: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %pattern_type.fcb: type = pattern_type %ptr.6b6 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.fcb = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.fcb = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %q.param_patt: %pattern_type.fcb = value_param_pattern [concrete]
// CHECK:STDOUT:   %q.patt: %pattern_type.fcb = wrapper_binding_pattern q, %q.param_patt [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt, bool [concrete]
// CHECK:STDOUT:   %Same.type: type = fn_type @Same [concrete]
// CHECK:STDOUT:   %Same: %Same.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.00a: type = facet_type <@EqWith, @EqWith(%ptr.6b6)> [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.NotEqual.type.0f8: type = fn_type @ptr.as.EqWith.impl.NotEqual, @ptr.as.EqWith.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.NotEqual.51c: %ptr.as.EqWith.impl.NotEqual.type.0f8 = struct_value () [symbolic]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.type.db3: type = fn_type @ptr.as.EqWith.impl.Equal, @ptr.as.EqWith.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.c9e: %ptr.as.EqWith.impl.Equal.type.db3 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.23e: <witness> = impl_witness imports.%EqWith.impl_witness_table.937, @ptr.as.EqWith.impl(%C) [concrete]
// CHECK:STDOUT:   %EqWith.facet.d04: %EqWith.type.00a = facet_value %ptr.6b6, (%EqWith.impl_witness.23e) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.07c: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%ptr.6b6, %EqWith.facet.d04) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.e8f: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%ptr.6b6, %EqWith.facet.d04) [concrete]
// CHECK:STDOUT:   %.7c3: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.07c, %EqWith.facet.d04 [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.type.3d4: type = fn_type @ptr.as.EqWith.impl.Equal, @ptr.as.EqWith.impl(%C) [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.ff1: %ptr.as.EqWith.impl.Equal.type.3d4 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.NotEqual.type.084: type = fn_type @ptr.as.EqWith.impl.NotEqual, @ptr.as.EqWith.impl(%C) [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.NotEqual.6ba: %ptr.as.EqWith.impl.NotEqual.type.084 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %ptr.as.EqWith.impl.Equal.ff1, @ptr.as.EqWith.impl.Equal(%C) [concrete]
// CHECK:STDOUT:   %Different.type: type = fn_type @Different [concrete]
// CHECK:STDOUT:   %Different: %Different.type = struct_value () [concrete]
// CHECK:STDOUT:   %.273: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.e8f, %EqWith.facet.d04 [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.NotEqual.specific_fn: <specific function> = specific_function %ptr.as.EqWith.impl.NotEqual.6ba, @ptr.as.EqWith.impl.NotEqual(%C) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.024: @ptr.as.EqWith.impl.%ptr.as.EqWith.impl.Equal.type (%ptr.as.EqWith.impl.Equal.type.db3) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.EqWith.impl.%ptr.as.EqWith.impl.Equal (constants.%ptr.as.EqWith.impl.Equal.c9e)]
// CHECK:STDOUT:   %Core.import_ref.d32: @ptr.as.EqWith.impl.%ptr.as.EqWith.impl.NotEqual.type (%ptr.as.EqWith.impl.NotEqual.type.0f8) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.EqWith.impl.%ptr.as.EqWith.impl.NotEqual (constants.%ptr.as.EqWith.impl.NotEqual.51c)]
// CHECK:STDOUT:   %EqWith.impl_witness_table.937 = impl_witness_table (%Core.import_ref.024, %Core.import_ref.d32), @ptr.as.EqWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Same.decl: %Same.type = fn_decl @Same [concrete = constants.%Same] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.fcb = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %q.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%q.param_patt]
// CHECK:STDOUT:     %q.patt: %pattern_type.fcb = wrapper_binding_pattern q, %q.param_patt [concrete = constants.%q.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc9_26.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc9_26.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc9_26.2: Core.Form = init_form %.loc9_26.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %p.param: %ptr.6b6 = value_param call_param0
// CHECK:STDOUT:     %.loc9_13: type = splice_block %ptr.loc9_13 [concrete = constants.%ptr.6b6] {
// CHECK:STDOUT:       %C.ref.loc9_12: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc9_13: type = ptr_type %C.ref.loc9_12 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.6b6 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %q.param: %ptr.6b6 = value_param call_param1
// CHECK:STDOUT:     %.loc9_20: type = splice_block %ptr.loc9_20 [concrete = constants.%ptr.6b6] {
// CHECK:STDOUT:       %C.ref.loc9_19: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc9_20: type = ptr_type %C.ref.loc9_19 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %q: %ptr.6b6 = wrapper_binding q, %q.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Different.decl: %Different.type = fn_decl @Different [concrete = constants.%Different] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.fcb = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %q.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%q.param_patt]
// CHECK:STDOUT:     %q.patt: %pattern_type.fcb = wrapper_binding_pattern q, %q.param_patt [concrete = constants.%q.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc10_31.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_31.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc10_31.2: Core.Form = init_form %.loc10_31.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %p.param: %ptr.6b6 = value_param call_param0
// CHECK:STDOUT:     %.loc10_18: type = splice_block %ptr.loc10_18 [concrete = constants.%ptr.6b6] {
// CHECK:STDOUT:       %C.ref.loc10_17: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc10_18: type = ptr_type %C.ref.loc10_17 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.6b6 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %q.param: %ptr.6b6 = value_param call_param1
// CHECK:STDOUT:     %.loc10_25: type = splice_block %ptr.loc10_25 [concrete = constants.%ptr.6b6] {
// CHECK:STDOUT:       %C.ref.loc10_24: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc10_25: type = ptr_type %C.ref.loc10_24 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %q: %ptr.6b6 = wrapper_binding q, %q.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Same(%p.param: %ptr.6b6, %q.param: %ptr.6b6) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %ptr.6b6 = name_ref p, %p
// CHECK:STDOUT:   %q.ref: %ptr.6b6 = name_ref q, %q
// CHECK:STDOUT:   %impl.elem0: %.7c3 = impl_witness_access constants.%EqWith.impl_witness.23e, element0 [concrete = constants.%ptr.as.EqWith.impl.Equal.ff1]
// CHECK:STDOUT:   %bound_method.loc9_42.1: <bound method> = bound_method %p.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.EqWith.impl.Equal(constants.%C) [concrete = constants.%ptr.as.EqWith.impl.Equal.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_42.2: <bound method> = bound_method %p.ref, %specific_fn
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc9_42.2(%p.ref, %q.ref)
// CHECK:STDOUT:   return %ptr.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Different(%p.param: %ptr.6b6, %q.param: %ptr.6b6) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %ptr.6b6 = name_ref p, %p
// CHECK:STDOUT:   %q.ref: %ptr.6b6 = name_ref q, %q
// CHECK:STDOUT:   %impl.elem1: %.273 = impl_witness_access constants.%EqWith.impl_witness.23e, element1 [concrete = constants.%ptr.as.EqWith.impl.NotEqual.6ba]
// CHECK:STDOUT:   %bound_method.loc10_47.1: <bound method> = bound_method %p.ref, %impl.elem1
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem1, @ptr.as.EqWith.impl.NotEqual(constants.%C) [concrete = constants.%ptr.as.EqWith.impl.NotEqual.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_47.2: <bound method> = bound_method %p.ref, %specific_fn
// CHECK:STDOUT:   %ptr.as.EqWith.impl.NotEqual.call: init bool = call %bound_method.loc10_47.2(%p.ref, %q.ref)
// CHECK:STDOUT:   return %ptr.as.EqWith.impl.NotEqual.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- incomplete_pointee.carbon = $incomplete_pointee
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Incomplete: type = class_type @Incomplete [concrete]
// CHECK:STDOUT:   %ptr.06d: type = ptr_type %Incomplete [concrete]
// CHECK:STDOUT:   %pattern_type.bae: type = pattern_type %ptr.06d [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.bae = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.bae = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %q.param_patt: %pattern_type.bae = value_param_pattern [concrete]
// CHECK:STDOUT:   %q.patt: %pattern_type.bae = wrapper_binding_pattern q, %q.param_patt [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt, bool [concrete]
// CHECK:STDOUT:   %Same.type: type = fn_type @Same [concrete]
// CHECK:STDOUT:   %Same: %Same.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.63a: type = facet_type <@EqWith, @EqWith(%ptr.06d)> [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.type.db3: type = fn_type @ptr.as.EqWith.impl.Equal, @ptr.as.EqWith.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.c9e: %ptr.as.EqWith.impl.Equal.type.db3 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.7b3: <witness> = impl_witness imports.%EqWith.impl_witness_table.937, @ptr.as.EqWith.impl(%Incomplete) [concrete]
// CHECK:STDOUT:   %EqWith.facet.9b9: %EqWith.type.63a = facet_value %ptr.06d, (%EqWith.impl_witness.7b3) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.f98: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%ptr.06d, %EqWith.facet.9b9) [concrete]
// CHECK:STDOUT:   %.079: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.f98, %EqWith.facet.9b9 [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.type.066: type = fn_type @ptr.as.EqWith.impl.Equal, @ptr.as.EqWith.impl(%Incomplete) [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.d8b: %ptr.as.EqWith.impl.Equal.type.066 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %ptr.as.EqWith.impl.Equal.d8b, @ptr.as.EqWith.impl.Equal(%Incomplete) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.024: @ptr.as.EqWith.impl.%ptr.as.EqWith.impl.Equal.type (%ptr.as.EqWith.impl.Equal.type.db3) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.EqWith.impl.%ptr.as.EqWith.impl.Equal (constants.%ptr.as.EqWith.impl.Equal.c9e)]
// CHECK:STDOUT:   %Core.import_ref.598 = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.937 = impl_witness_table (%Core.import_ref.024, %Core.import_ref.598), @ptr.as.EqWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Same.decl: %Same.type = fn_decl @Same [concrete = constants.%Same] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.bae = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.bae = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %q.param_patt: %pattern_type.bae = value_param_pattern [concrete = constants.%q.param_patt]
// CHECK:STDOUT:     %q.patt: %pattern_type.bae = wrapper_binding_pattern q, %q.param_patt [concrete = constants.%q.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc8_44.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc8_44.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc8_44.2: Core.Form = init_form %.loc8_44.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %p.param: %ptr.06d = value_param call_param0
// CHECK:STDOUT:     %.loc8_22: type = splice_block %ptr.loc8_22 [concrete = constants.%ptr.06d] {
// CHECK:STDOUT:       %Incomplete.ref.loc8_12: type = name_ref Incomplete, file.%Incomplete.decl [concrete = constants.%Incomplete]
// CHECK:STDOUT:       %ptr.loc8_22: type = ptr_type %Incomplete.ref.loc8_12 [concrete = constants.%ptr.06d]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.06d = wrapper_binding p, %p.param
// CHECK:STDOUT:     %q.param: %ptr.06d = value_param call_param1
// CHECK:STDOUT:     %.loc8_38: type = splice_block %ptr.loc8_38 [concrete = constants.%ptr.06d] {
// CHECK:STDOUT:       %Incomplete.ref.loc8_28: type = name_ref Incomplete, file.%Incomplete.decl [concrete = constants.%Incomplete]
// CHECK:STDOUT:       %ptr.loc8_38: type = ptr_type %Incomplete.ref.loc8_28 [concrete = constants.%ptr.06d]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %q: %ptr.06d = wrapper_binding q, %q.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Same(%p.param: %ptr.06d, %q.param: %ptr.06d) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %ptr.06d = name_ref p, %p
// CHECK:STDOUT:   %q.ref: %ptr.06d = name_ref q, %q
// CHECK:STDOUT:   %impl.elem0: %.079 = impl_witness_access constants.%EqWith.impl_witness.7b3, element0 [concrete = constants.%ptr.as.EqWith.impl.Equal.d8b]
// CHECK:STDOUT:   %bound_method.loc8_60.1: <bound method> = bound_method %p.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.EqWith.impl.Equal(constants.%Incomplete) [concrete = constants.%ptr.as.EqWith.impl.Equal.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_60.2: <bound method> = bound_method %p.ref, %specific_fn
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc8_60.2(%p.ref, %q.ref)
// CHECK:STDOUT:   return %ptr.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- pointer_pointee.carbon = $pointer_pointee
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %ptr.860: type = ptr_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %pattern_type.bab: type = pattern_type %ptr.860 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.bab = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.bab = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %q.param_patt: %pattern_type.bab = value_param_pattern [concrete]
// CHECK:STDOUT:   %q.patt: %pattern_type.bab = wrapper_binding_pattern q, %q.param_patt [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Same.type: type = fn_type @Same [concrete]
// CHECK:STDOUT:   %Same: %Same.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.77f: type = facet_type <@EqWith, @EqWith(%ptr.860)> [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.type.db3: type = fn_type @ptr.as.EqWith.impl.Equal, @ptr.as.EqWith.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.c9e: %ptr.as.EqWith.impl.Equal.type.db3 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.eed: <witness> = impl_witness imports.%EqWith.impl_witness_table.937, @ptr.as.EqWith.impl(%ptr.a17) [concrete]
// CHECK:STDOUT:   %EqWith.facet.18c: %EqWith.type.77f = facet_value %ptr.860, (%EqWith.impl_witness.eed) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.699: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%ptr.860, %EqWith.facet.18c) [concrete]
// CHECK:STDOUT:   %.7bc: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.699, %EqWith.facet.18c [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.type.f56: type = fn_type @ptr.as.EqWith.impl.Equal, @ptr.as.EqWith.impl(%ptr.a17) [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.4bd: %ptr.as.EqWith.impl.Equal.type.f56 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %ptr.as.EqWith.impl.Equal.4bd, @ptr.as.EqWith.impl.Equal(%ptr.a17) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.024: @ptr.as.EqWith.impl.%ptr.as.EqWith.impl.Equal.type (%ptr.as.EqWith.impl.Equal.type.db3) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.EqWith.impl.%ptr.as.EqWith.impl.Equal (constants.%ptr.as.EqWith.impl.Equal.c9e)]
// CHECK:STDOUT:   %Core.import_ref.598 = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.937 = impl_witness_table (%Core.import_ref.024, %Core.import_ref.598), @ptr.as.EqWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Same.decl: %Same.type = fn_decl @Same [concrete = constants.%Same] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.bab = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.bab = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %q.param_patt: %pattern_type.bab = value_param_pattern [concrete = constants.%q.param_patt]
// CHECK:STDOUT:     %q.patt: %pattern_type.bab = wrapper_binding_pattern q, %q.param_patt [concrete = constants.%q.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc5_32.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc5_32.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc5_32.2: Core.Form = init_form %.loc5_32.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %p.param: %ptr.860 = value_param call_param0
// CHECK:STDOUT:     %.loc5_16: type = splice_block %ptr.loc5_16 [concrete = constants.%ptr.860] {
// CHECK:STDOUT:       %i32.loc5_12: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %ptr.loc5_15: type = ptr_type %i32.loc5_12 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:       %ptr.loc5_16: type = ptr_type %ptr.loc5_15 [concrete = constants.%ptr.860]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.860 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %q.param: %ptr.860 = value_param call_param1
// CHECK:STDOUT:     %.loc5_26: type = splice_block %ptr.loc5_26 [concrete = constants.%ptr.860] {
// CHECK:STDOUT:       %i32.loc5_22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %ptr.loc5_25: type = ptr_type %i32.loc5_22 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:       %ptr.loc5_26: type = ptr_type %ptr.loc5_25 [concrete = constants.%ptr.860]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %q: %ptr.860 = wrapper_binding q, %q.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Same(%p.param: %ptr.860, %q.param: %ptr.860) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %ptr.860 = name_ref p, %p
// CHECK:STDOUT:   %q.ref: %ptr.860 = name_ref q, %q
// CHECK:STDOUT:   %impl.elem0: %.7bc = impl_witness_access constants.%EqWith.impl_witness.eed, element0 [concrete = constants.%ptr.as.EqWith.impl.Equal.4bd]
// CHECK:STDOUT:   %bound_method.loc5_48.1: <bound method> = bound_method %p.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.EqWith.impl.Equal(constants.%ptr.a17) [concrete = constants.%ptr.as.EqWith.impl.Equal.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_48.2: <bound method> = bound_method %p.ref, %specific_fn
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc5_48.2(%p.ref, %q.ref)
// CHECK:STDOUT:   return %ptr.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- cpp_class_pointee.carbon = $cpp_class_pointee
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %S: type = class_type @S [concrete]
// CHECK:STDOUT:   %ptr.037: type = ptr_type %S [concrete]
// CHECK:STDOUT:   %pattern_type.de6: type = pattern_type %ptr.037 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.de6 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.de6 = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %q.param_patt: %pattern_type.de6 = value_param_pattern [concrete]
// CHECK:STDOUT:   %q.patt: %pattern_type.de6 = wrapper_binding_pattern q, %q.param_patt [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt, bool [concrete]
// CHECK:STDOUT:   %Same.type: type = fn_type @Same [concrete]
// CHECK:STDOUT:   %Same: %Same.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.be6: type = facet_type <@EqWith, @EqWith(%ptr.037)> [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.type.db3: type = fn_type @ptr.as.EqWith.impl.Equal, @ptr.as.EqWith.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.c9e: %ptr.as.EqWith.impl.Equal.type.db3 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.0e2: <witness> = impl_witness imports.%EqWith.impl_witness_table.937, @ptr.as.EqWith.impl(%S) [concrete]
// CHECK:STDOUT:   %EqWith.facet.857: %EqWith.type.be6 = facet_value %ptr.037, (%EqWith.impl_witness.0e2) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.995: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%ptr.037, %EqWith.facet.857) [concrete]
// CHECK:STDOUT:   %.54c: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.995, %EqWith.facet.857 [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.type.f85: type = fn_type @ptr.as.EqWith.impl.Equal, @ptr.as.EqWith.impl(%S) [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.ad0: %ptr.as.EqWith.impl.Equal.type.f85 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %ptr.as.EqWith.impl.Equal.ad0, @ptr.as.EqWith.impl.Equal(%S) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .S = %S.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %S.decl: type = class_decl @S [concrete = constants.%S] {} {}
// CHECK:STDOUT:   %Core.import_ref.024: @ptr.as.EqWith.impl.%ptr.as.EqWith.impl.Equal.type (%ptr.as.EqWith.impl.Equal.type.db3) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.EqWith.impl.%ptr.as.EqWith.impl.Equal (constants.%ptr.as.EqWith.impl.Equal.c9e)]
// CHECK:STDOUT:   %Core.import_ref.598 = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.937 = impl_witness_table (%Core.import_ref.024, %Core.import_ref.598), @ptr.as.EqWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Same.decl: %Same.type = fn_decl @Same [concrete = constants.%Same] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.de6 = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.de6 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %q.param_patt: %pattern_type.de6 = value_param_pattern [concrete = constants.%q.param_patt]
// CHECK:STDOUT:     %q.patt: %pattern_type.de6 = wrapper_binding_pattern q, %q.param_patt [concrete = constants.%q.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc11_34.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc11_34.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc11_34.2: Core.Form = init_form %.loc11_34.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %p.param: %ptr.037 = value_param call_param0
// CHECK:STDOUT:     %.loc11_17: type = splice_block %ptr.loc11_17 [concrete = constants.%ptr.037] {
// CHECK:STDOUT:       %Cpp.ref.loc11_12: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %S.ref.loc11_15: type = name_ref S, imports.%S.decl [concrete = constants.%S]
// CHECK:STDOUT:       %ptr.loc11_17: type = ptr_type %S.ref.loc11_15 [concrete = constants.%ptr.037]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.037 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %q.param: %ptr.037 = value_param call_param1
// CHECK:STDOUT:     %.loc11_28: type = splice_block %ptr.loc11_28 [concrete = constants.%ptr.037] {
// CHECK:STDOUT:       %Cpp.ref.loc11_23: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %S.ref.loc11_26: type = name_ref S, imports.%S.decl [concrete = constants.%S]
// CHECK:STDOUT:       %ptr.loc11_28: type = ptr_type %S.ref.loc11_26 [concrete = constants.%ptr.037]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %q: %ptr.037 = wrapper_binding q, %q.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Same(%p.param: %ptr.037, %q.param: %ptr.037) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %ptr.037 = name_ref p, %p
// CHECK:STDOUT:   %q.ref: %ptr.037 = name_ref q, %q
// CHECK:STDOUT:   %impl.elem0: %.54c = impl_witness_access constants.%EqWith.impl_witness.0e2, element0 [concrete = constants.%ptr.as.EqWith.impl.Equal.ad0]
// CHECK:STDOUT:   %bound_method.loc11_50.1: <bound method> = bound_method %p.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.EqWith.impl.Equal(constants.%S) [concrete = constants.%ptr.as.EqWith.impl.Equal.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_50.2: <bound method> = bound_method %p.ref, %specific_fn
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc11_50.2(%p.ref, %q.ref)
// CHECK:STDOUT:   return %ptr.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic.carbon = $generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.9a5: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0: %pattern_type.9a5 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.e8f: type = ptr_type %T.67d [symbolic]
// CHECK:STDOUT:   %pattern_type.4f4: type = pattern_type %ptr.e8f [symbolic]
// CHECK:STDOUT:   %p.param_patt.a12: %pattern_type.4f4 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %p.patt.b16: %pattern_type.4f4 = wrapper_binding_pattern p, %p.param_patt.a12 [symbolic]
// CHECK:STDOUT:   %q.param_patt.30f: %pattern_type.4f4 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %q.patt.453: %pattern_type.4f4 = wrapper_binding_pattern q, %q.param_patt.30f [symbolic]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Same.type: type = fn_type @Same [concrete]
// CHECK:STDOUT:   %Same: %Same.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.ef1: <witness> = require_complete_type %ptr.e8f [symbolic]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %EqWith.type.686: type = facet_type <@EqWith, @EqWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.bd1: %EqWith.type.686 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.92e: type = assoc_entity_type @EqWith, @EqWith(%Other) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.4e5: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Other, %Self.bd1) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.74d: %EqWith.WithSelf.Equal.type.4e5 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.type.15f: type = facet_type <@EqWith, @EqWith(%ptr.e8f)> [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.2ad: type = assoc_entity_type @EqWith, @EqWith(%ptr.e8f) [symbolic]
// CHECK:STDOUT:   %assoc0.0c0: %EqWith.assoc_type.2ad = assoc_entity element0, imports.%Core.import_ref.def [symbolic]
// CHECK:STDOUT:   %require_complete.934: <witness> = require_complete_type %EqWith.type.15f [symbolic]
// CHECK:STDOUT:   %assoc0.485f43.3: %EqWith.assoc_type.92e = assoc_entity element0, imports.%Core.import_ref.a05e82.3 [symbolic]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.type.db3: type = fn_type @ptr.as.EqWith.impl.Equal, @ptr.as.EqWith.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.c9e: %ptr.as.EqWith.impl.Equal.type.db3 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness.c58: <witness> = lookup_impl_witness %ptr.e8f, @EqWith, @EqWith(%ptr.e8f) [symbolic]
// CHECK:STDOUT:   %EqWith.facet.65e: %EqWith.type.15f = facet_value %ptr.e8f, (%EqWith.lookup_impl_witness.c58) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.2ba: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%ptr.e8f, %EqWith.facet.65e) [symbolic]
// CHECK:STDOUT:   %.2b8: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.2ba, %EqWith.facet.65e [symbolic]
// CHECK:STDOUT:   %impl.elem0.c30: %.2b8 = impl_witness_access %EqWith.lookup_impl_witness.c58, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.a69: <specific function> = specific_impl_function %impl.elem0.c30, @EqWith.WithSelf.Equal(%ptr.e8f, %EqWith.facet.65e) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.7dc: type = pattern_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %p.param_patt.3c8: %pattern_type.7dc = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt.09a: %pattern_type.7dc = wrapper_binding_pattern p, %p.param_patt.3c8 [concrete]
// CHECK:STDOUT:   %q.param_patt.251: %pattern_type.7dc = value_param_pattern [concrete]
// CHECK:STDOUT:   %q.patt.a95: %pattern_type.7dc = wrapper_binding_pattern q, %q.param_patt.251 [concrete]
// CHECK:STDOUT:   %SameI32.type: type = fn_type @SameI32 [concrete]
// CHECK:STDOUT:   %SameI32: %SameI32.type = struct_value () [concrete]
// CHECK:STDOUT:   %Same.specific_fn: <specific function> = specific_function %Same, @Same(%i32) [concrete]
// CHECK:STDOUT:   %complete_type.1b1: <witness> = complete_type_witness %ptr.a17 [concrete]
// CHECK:STDOUT:   %EqWith.type.094: type = facet_type <@EqWith, @EqWith(%ptr.a17)> [concrete]
// CHECK:STDOUT:   %EqWith.assoc_type.5eb: type = assoc_entity_type @EqWith, @EqWith(%ptr.a17) [concrete]
// CHECK:STDOUT:   %assoc0.afc: %EqWith.assoc_type.5eb = assoc_entity element0, imports.%Core.import_ref.def [concrete]
// CHECK:STDOUT:   %complete_type.8fd: <witness> = complete_type_witness %EqWith.type.094 [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.2b4: <witness> = impl_witness imports.%EqWith.impl_witness_table.937, @ptr.as.EqWith.impl(%i32) [concrete]
// CHECK:STDOUT:   %EqWith.facet.92c: %EqWith.type.094 = facet_value %ptr.a17, (%EqWith.impl_witness.2b4) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.b57: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%ptr.a17, %EqWith.facet.92c) [concrete]
// CHECK:STDOUT:   %.8db: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.b57, %EqWith.facet.92c [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.type.7ce: type = fn_type @ptr.as.EqWith.impl.Equal, @ptr.as.EqWith.impl(%i32) [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.ed4: %ptr.as.EqWith.impl.Equal.type.7ce = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %ptr.as.EqWith.impl.Equal.ed4, @ptr.as.EqWith.impl.Equal(%i32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.f86: @EqWith.WithSelf.%EqWith.assoc_type (%EqWith.assoc_type.92e) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%assoc0 (constants.%assoc0.485f43.3)]
// CHECK:STDOUT:   %Core.import_ref.def: @EqWith.WithSelf.%EqWith.WithSelf.Equal.type (%EqWith.WithSelf.Equal.type.4e5) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%EqWith.WithSelf.Equal (constants.%EqWith.WithSelf.Equal.74d)]
// CHECK:STDOUT:   %Core.import_ref.a05e82.3 = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.024: @ptr.as.EqWith.impl.%ptr.as.EqWith.impl.Equal.type (%ptr.as.EqWith.impl.Equal.type.db3) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.EqWith.impl.%ptr.as.EqWith.impl.Equal (constants.%ptr.as.EqWith.impl.Equal.c9e)]
// CHECK:STDOUT:   %Core.import_ref.598 = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.937 = impl_witness_table (%Core.import_ref.024, %Core.import_ref.598), @ptr.as.EqWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Same.decl: %Same.type = fn_decl @Same [concrete = constants.%Same] {
// CHECK:STDOUT:     %T.patt.loc5_10.1: %pattern_type.9a5 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_10.2 (constants.%T.patt.3a0)]
// CHECK:STDOUT:     %p.param_patt.loc5_19.1: @Same.%pattern_type (%pattern_type.4f4) = value_param_pattern [symbolic = %p.param_patt.loc5_19.2 (constants.%p.param_patt.a12)]
// CHECK:STDOUT:     %p.patt.loc5_19.1: @Same.%pattern_type (%pattern_type.4f4) = wrapper_binding_pattern p, %p.param_patt.loc5_19.1 [symbolic = %p.patt.loc5_19.2 (constants.%p.patt.b16)]
// CHECK:STDOUT:     %q.param_patt.loc5_26.1: @Same.%pattern_type (%pattern_type.4f4) = value_param_pattern [symbolic = %q.param_patt.loc5_26.2 (constants.%q.param_patt.30f)]
// CHECK:STDOUT:     %q.patt.loc5_26.1: @Same.%pattern_type (%pattern_type.4f4) = wrapper_binding_pattern q, %q.param_patt.loc5_26.1 [symbolic = %q.patt.loc5_26.2 (constants.%q.patt.453)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc5_35.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc5_35.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc5_35.2: Core.Form = init_form %.loc5_35.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %.loc5_12.1: type = splice_block %.loc5_12.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc5_12.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc5_10.2: type = symbolic_binding T, 0 [symbolic = %T.loc5_10.1 (constants.%T.67d)]
// CHECK:STDOUT:     %p.param: @Same.%ptr.loc5_22.1 (%ptr.e8f) = value_param call_param0
// CHECK:STDOUT:     %.loc5_22: type = splice_block %ptr.loc5_22.2 [symbolic = %ptr.loc5_22.1 (constants.%ptr.e8f)] {
// CHECK:STDOUT:       %T.ref.loc5_21: type = name_ref T, %T.loc5_10.2 [symbolic = %T.loc5_10.1 (constants.%T.67d)]
// CHECK:STDOUT:       %ptr.loc5_22.2: type = ptr_type %T.ref.loc5_21 [symbolic = %ptr.loc5_22.1 (constants.%ptr.e8f)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: @Same.%ptr.loc5_22.1 (%ptr.e8f) = wrapper_binding p, %p.param
// CHECK:STDOUT:     %q.param: @Same.%ptr.loc5_22.1 (%ptr.e8f) = value_param call_param1
// CHECK:STDOUT:     %.loc5_29: type = splice_block %ptr.loc5_29 [symbolic = %ptr.loc5_22.1 (constants.%ptr.e8f)] {
// CHECK:STDOUT:       %T.ref.loc5_28: type = name_ref T, %T.loc5_10.2 [symbolic = %T.loc5_10.1 (constants.%T.67d)]
// CHECK:STDOUT:       %ptr.loc5_29: type = ptr_type %T.ref.loc5_28 [symbolic = %ptr.loc5_22.1 (constants.%ptr.e8f)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %q: @Same.%ptr.loc5_22.1 (%ptr.e8f) = wrapper_binding q, %q.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %SameI32.decl: %SameI32.type = fn_decl @SameI32 [concrete = constants.%SameI32] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.7dc = value_param_pattern [concrete = constants.%p.param_patt.3c8]
// CHECK:STDOUT:     %p.patt: %pattern_type.7dc = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt.09a]
// CHECK:STDOUT:     %q.param_patt: %pattern_type.7dc = value_param_pattern [concrete = constants.%q.param_patt.251]
// CHECK:STDOUT:     %q.patt: %pattern_type.7dc = wrapper_binding_pattern q, %q.param_patt [concrete = constants.%q.patt.a95]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc7_33.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc7_33.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc7_33.2: Core.Form = init_form %.loc7_33.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %p.param: %ptr.a17 = value_param call_param0
// CHECK:STDOUT:     %.loc7_18: type = splice_block %ptr.loc7_18 [concrete = constants.%ptr.a17] {
// CHECK:STDOUT:       %i32.loc7_15: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %ptr.loc7_18: type = ptr_type %i32.loc7_15 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.a17 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %q.param: %ptr.a17 = value_param call_param1
// CHECK:STDOUT:     %.loc7_27: type = splice_block %ptr.loc7_27 [concrete = constants.%ptr.a17] {
// CHECK:STDOUT:       %i32.loc7_24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %ptr.loc7_27: type = ptr_type %i32.loc7_24 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %q: %ptr.a17 = wrapper_binding q, %q.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Same(%T.loc5_10.2: type) {
// CHECK:STDOUT:   %T.patt.loc5_10.2: %pattern_type.9a5 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_10.2 (constants.%T.patt.3a0)]
// CHECK:STDOUT:   %T.loc5_10.1: type = symbolic_binding T, 0 [symbolic = %T.loc5_10.1 (constants.%T.67d)]
// CHECK:STDOUT:   %ptr.loc5_22.1: type = ptr_type %T.loc5_10.1 [symbolic = %ptr.loc5_22.1 (constants.%ptr.e8f)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %ptr.loc5_22.1 [symbolic = %pattern_type (constants.%pattern_type.4f4)]
// CHECK:STDOUT:   %p.param_patt.loc5_19.2: @Same.%pattern_type (%pattern_type.4f4) = value_param_pattern [symbolic = %p.param_patt.loc5_19.2 (constants.%p.param_patt.a12)]
// CHECK:STDOUT:   %p.patt.loc5_19.2: @Same.%pattern_type (%pattern_type.4f4) = wrapper_binding_pattern p, %p.param_patt.loc5_19.2 [symbolic = %p.patt.loc5_19.2 (constants.%p.patt.b16)]
// CHECK:STDOUT:   %q.param_patt.loc5_26.2: @Same.%pattern_type (%pattern_type.4f4) = value_param_pattern [symbolic = %q.param_patt.loc5_26.2 (constants.%q.param_patt.30f)]
// CHECK:STDOUT:   %q.patt.loc5_26.2: @Same.%pattern_type (%pattern_type.4f4) = wrapper_binding_pattern q, %q.param_patt.loc5_26.2 [symbolic = %q.patt.loc5_26.2 (constants.%q.patt.453)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5_19: <witness> = require_complete_type %ptr.loc5_22.1 [symbolic = %require_complete.loc5_19 (constants.%require_complete.ef1)]
// CHECK:STDOUT:   %EqWith.type.loc5_51.2: type = facet_type <@EqWith, @EqWith(%ptr.loc5_22.1)> [symbolic = %EqWith.type.loc5_51.2 (constants.%EqWith.type.15f)]
// CHECK:STDOUT:   %require_complete.loc5_51: <witness> = require_complete_type %EqWith.type.loc5_51.2 [symbolic = %require_complete.loc5_51 (constants.%require_complete.934)]
// CHECK:STDOUT:   %EqWith.assoc_type: type = assoc_entity_type @EqWith, @EqWith(%ptr.loc5_22.1) [symbolic = %EqWith.assoc_type (constants.%EqWith.assoc_type.2ad)]
// CHECK:STDOUT:   %assoc0: @Same.%EqWith.assoc_type (%EqWith.assoc_type.2ad) = assoc_entity element0, imports.%Core.import_ref.def [symbolic = %assoc0 (constants.%assoc0.0c0)]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness: <witness> = lookup_impl_witness %ptr.loc5_22.1, @EqWith, @EqWith(%ptr.loc5_22.1) [symbolic = %EqWith.lookup_impl_witness (constants.%EqWith.lookup_impl_witness.c58)]
// CHECK:STDOUT:   %EqWith.facet: @Same.%EqWith.type.loc5_51.2 (%EqWith.type.15f) = facet_value %ptr.loc5_22.1, (%EqWith.lookup_impl_witness) [symbolic = %EqWith.facet (constants.%EqWith.facet.65e)]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%ptr.loc5_22.1, %EqWith.facet) [symbolic = %EqWith.WithSelf.Equal.type (constants.%EqWith.WithSelf.Equal.type.2ba)]
// CHECK:STDOUT:   %.loc5_51.2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type, %EqWith.facet [symbolic = %.loc5_51.2 (constants.%.2b8)]
// CHECK:STDOUT:   %impl.elem0.loc5_51.2: @Same.%.loc5_51.2 (%.2b8) = impl_witness_access %EqWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc5_51.2 (constants.%impl.elem0.c30)]
// CHECK:STDOUT:   %specific_impl_fn.loc5_51.2: <specific function> = specific_impl_function %impl.elem0.loc5_51.2, @EqWith.WithSelf.Equal(%ptr.loc5_22.1, %EqWith.facet) [symbolic = %specific_impl_fn.loc5_51.2 (constants.%specific_impl_fn.a69)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%p.param: @Same.%ptr.loc5_22.1 (%ptr.e8f), %q.param: @Same.%ptr.loc5_22.1 (%ptr.e8f)) -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %p.ref: @Same.%ptr.loc5_22.1 (%ptr.e8f) = name_ref p, %p
// CHECK:STDOUT:     %q.ref: @Same.%ptr.loc5_22.1 (%ptr.e8f) = name_ref q, %q
// CHECK:STDOUT:     %EqWith.type.loc5_51.1: type = facet_type <@EqWith, @EqWith(constants.%ptr.e8f)> [symbolic = %EqWith.type.loc5_51.2 (constants.%EqWith.type.15f)]
// CHECK:STDOUT:     %.loc5_51.1: @Same.%EqWith.assoc_type (%EqWith.assoc_type.2ad) = specific_constant imports.%Core.import_ref.f86, @EqWith.WithSelf(constants.%ptr.e8f, constants.%Self.bd1) [symbolic = %assoc0 (constants.%assoc0.0c0)]
// CHECK:STDOUT:     %Equal.ref: @Same.%EqWith.assoc_type (%EqWith.assoc_type.2ad) = name_ref Equal, %.loc5_51.1 [symbolic = %assoc0 (constants.%assoc0.0c0)]
// CHECK:STDOUT:     %impl.elem0.loc5_51.1: @Same.%.loc5_51.2 (%.2b8) = impl_witness_access constants.%EqWith.lookup_impl_witness.c58, element0 [symbolic = %impl.elem0.loc5_51.2 (constants.%impl.elem0.c30)]
// CHECK:STDOUT:     %bound_method.loc5_51.1: <bound method> = bound_method %p.ref, %impl.elem0.loc5_51.1
// CHECK:STDOUT:     %specific_impl_fn.loc5_51.1: <specific function> = specific_impl_function %impl.elem0.loc5_51.1, @EqWith.WithSelf.Equal(constants.%ptr.e8f, constants.%EqWith.facet.65e) [symbolic = %specific_impl_fn.loc5_51.2 (constants.%specific_impl_fn.a69)]
// CHECK:STDOUT:     %bound_method.loc5_51.2: <bound method> = bound_method %p.ref, %specific_impl_fn.loc5_51.1
// CHECK:STDOUT:     %EqWith.WithSelf.Equal.call: init bool = call %bound_method.loc5_51.2(%p.ref, %q.ref)
// CHECK:STDOUT:     return %EqWith.WithSelf.Equal.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SameI32(%p.param: %ptr.a17, %q.param: %ptr.a17) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Same.ref: %Same.type = name_ref Same, file.%Same.decl [concrete = constants.%Same]
// CHECK:STDOUT:   %p.ref: %ptr.a17 = name_ref p, %p
// CHECK:STDOUT:   %q.ref: %ptr.a17 = name_ref q, %q
// CHECK:STDOUT:   %Same.specific_fn: <specific function> = specific_function %Same.ref, @Same(constants.%i32) [concrete = constants.%Same.specific_fn]
// CHECK:STDOUT:   %Same.call: init bool = call %Same.specific_fn(%p.ref, %q.ref)
// CHECK:STDOUT:   return %Same.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Same(constants.%T.67d) {
// CHECK:STDOUT:   %T.patt.loc5_10.2 => constants.%T.patt.3a0
// CHECK:STDOUT:   %T.loc5_10.1 => constants.%T.67d
// CHECK:STDOUT:   %ptr.loc5_22.1 => constants.%ptr.e8f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.4f4
// CHECK:STDOUT:   %p.param_patt.loc5_19.2 => constants.%p.param_patt.a12
// CHECK:STDOUT:   %p.patt.loc5_19.2 => constants.%p.patt.b16
// CHECK:STDOUT:   %q.param_patt.loc5_26.2 => constants.%q.param_patt.30f
// CHECK:STDOUT:   %q.patt.loc5_26.2 => constants.%q.patt.453
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Same(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc5_10.2 => constants.%T.patt.3a0
// CHECK:STDOUT:   %T.loc5_10.1 => constants.%i32
// CHECK:STDOUT:   %ptr.loc5_22.1 => constants.%ptr.a17
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.7dc
// CHECK:STDOUT:   %p.param_patt.loc5_19.2 => constants.%p.param_patt.3c8
// CHECK:STDOUT:   %p.patt.loc5_19.2 => constants.%p.patt.09a
// CHECK:STDOUT:   %q.param_patt.loc5_26.2 => constants.%q.param_patt.251
// CHECK:STDOUT:   %q.patt.loc5_26.2 => constants.%q.patt.a95
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5_19 => constants.%complete_type.1b1
// CHECK:STDOUT:   %EqWith.type.loc5_51.2 => constants.%EqWith.type.094
// CHECK:STDOUT:   %require_complete.loc5_51 => constants.%complete_type.8fd
// CHECK:STDOUT:   %EqWith.assoc_type => constants.%EqWith.assoc_type.5eb
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.afc
// CHECK:STDOUT:   %EqWith.lookup_impl_witness => constants.%EqWith.impl_witness.2b4
// CHECK:STDOUT:   %EqWith.facet => constants.%EqWith.facet.92c
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type => constants.%EqWith.WithSelf.Equal.type.b57
// CHECK:STDOUT:   %.loc5_51.2 => constants.%.8db
// CHECK:STDOUT:   %impl.elem0.loc5_51.2 => constants.%ptr.as.EqWith.impl.Equal.ed4
// CHECK:STDOUT:   %specific_impl_fn.loc5_51.2 => constants.%ptr.as.EqWith.impl.Equal.specific_fn
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- library_impl.carbon = $library_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %C.elem: type = unbound_element_type %C, %i32 [concrete]
// CHECK:STDOUT:   %ptr.6b6: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %EqWith.type.00a: type = facet_type <@EqWith, @EqWith(%ptr.6b6)> [concrete]
// CHECK:STDOUT:   %.ca5: <witness> = impl_self_witness %ptr.6b6, @EqWith, @EqWith(%ptr.6b6) [symbolic_self]
// CHECK:STDOUT:   %EqWith.impl_witness.55e: <witness> = impl_witness @ptr.as.EqWith.impl.2b3.%EqWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.fcb: type = pattern_type %ptr.6b6 [concrete]
// CHECK:STDOUT:   %self.param_patt.f80: %pattern_type.fcb = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.262: %pattern_type.fcb = wrapper_binding_pattern self, %self.param_patt.f80 [concrete]
// CHECK:STDOUT:   %other.param_patt.325: %pattern_type.fcb = value_param_pattern [concrete]
// CHECK:STDOUT:   %other.patt.b45: %pattern_type.fcb = wrapper_binding_pattern other, %other.param_patt.325 [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.type.3ee: type = fn_type @ptr.as.EqWith.impl.Equal.loc12 [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.572: %ptr.as.EqWith.impl.Equal.type.3ee = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.NotEqual.type.ee2: type = fn_type @ptr.as.EqWith.impl.NotEqual.loc13 [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.NotEqual.e56: %ptr.as.EqWith.impl.NotEqual.type.ee2 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.facet.d9a: %EqWith.type.00a = facet_value %ptr.6b6, (%EqWith.impl_witness.55e) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.e13: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%ptr.6b6, %EqWith.facet.d9a) [concrete]
// CHECK:STDOUT:   %EqWith.type.2bc: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.b6f: type = fn_type @Int.as.EqWith.impl.NotEqual.1, @Int.as.EqWith.impl.add(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.b50: %Int.as.EqWith.impl.NotEqual.type.b6f = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.802: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.c0a: %Int.as.EqWith.impl.Equal.type.802 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.9a0: <witness> = impl_witness imports.%EqWith.impl_witness_table.b09, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %EqWith.facet.552: %EqWith.type.2bc = facet_value %i32, (%EqWith.impl_witness.9a0) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ebc: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.552) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.114: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%i32, %EqWith.facet.552) [concrete]
// CHECK:STDOUT:   %.d01: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ebc, %EqWith.facet.552 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.973: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.42c: %Int.as.EqWith.impl.Equal.type.973 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.dae: type = fn_type @Int.as.EqWith.impl.NotEqual.1, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.4b9: %Int.as.EqWith.impl.NotEqual.type.dae = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.eb0: <specific function> = specific_function %Int.as.EqWith.impl.Equal.42c, @Int.as.EqWith.impl.Equal.1(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %.33f: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.114, %EqWith.facet.552 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.specific_fn.9c6: <specific function> = specific_function %Int.as.EqWith.impl.NotEqual.4b9, @Int.as.EqWith.impl.NotEqual.1(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.fcb = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.fcb = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %q.param_patt: %pattern_type.fcb = value_param_pattern [concrete]
// CHECK:STDOUT:   %q.patt: %pattern_type.fcb = wrapper_binding_pattern q, %q.param_patt [concrete]
// CHECK:STDOUT:   %Same.type: type = fn_type @Same [concrete]
// CHECK:STDOUT:   %Same: %Same.type = struct_value () [concrete]
// CHECK:STDOUT:   %.6ed: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.e13, %EqWith.facet.d9a [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.import_ref.35a: @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.802) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.c0a)]
// CHECK:STDOUT:   %Core.import_ref.3cf: @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.NotEqual.type (%Int.as.EqWith.impl.NotEqual.type.b6f) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.NotEqual (constants.%Int.as.EqWith.impl.NotEqual.b50)]
// CHECK:STDOUT:   %EqWith.impl_witness_table.b09 = impl_witness_table (%Core.import_ref.35a, %Core.import_ref.3cf), @Int.as.EqWith.impl.add [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @ptr.as.EqWith.impl.2b3 [concrete] {} {
// CHECK:STDOUT:     %C.ref.loc11_6: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %ptr.loc11_7: type = ptr_type %C.ref.loc11_6 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %EqWith.ref: %EqWith.type.f77 = name_ref EqWith, imports.%Core.EqWith [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:     %C.ref.loc11_24: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %ptr.loc11_25: type = ptr_type %C.ref.loc11_24 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     %EqWith.type: type = facet_type <@EqWith, @EqWith(constants.%ptr.6b6)> [concrete = constants.%EqWith.type.00a]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc11: <witness> = impl_self_witness @ptr.as.EqWith.impl.2b3.%ptr.loc11_7, @EqWith, @EqWith(constants.%ptr.6b6) [symbolic_self = constants.%.ca5]
// CHECK:STDOUT:   %Same.decl: %Same.type = fn_decl @Same [concrete = constants.%Same] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.fcb = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %q.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%q.param_patt]
// CHECK:STDOUT:     %q.patt: %pattern_type.fcb = wrapper_binding_pattern q, %q.param_patt [concrete = constants.%q.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc16_26.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc16_26.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc16_26.2: Core.Form = init_form %.loc16_26.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %p.param: %ptr.6b6 = value_param call_param0
// CHECK:STDOUT:     %.loc16_13: type = splice_block %ptr.loc16_13 [concrete = constants.%ptr.6b6] {
// CHECK:STDOUT:       %C.ref.loc16_12: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc16_13: type = ptr_type %C.ref.loc16_12 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.6b6 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %q.param: %ptr.6b6 = value_param call_param1
// CHECK:STDOUT:     %.loc16_20: type = splice_block %ptr.loc16_20 [concrete = constants.%ptr.6b6] {
// CHECK:STDOUT:       %C.ref.loc16_19: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc16_20: type = ptr_type %C.ref.loc16_19 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %q: %ptr.6b6 = wrapper_binding q, %q.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @ptr.as.EqWith.impl.2b3: %ptr.loc11_7 as %EqWith.type {
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.decl: %ptr.as.EqWith.impl.Equal.type.3ee = fn_decl @ptr.as.EqWith.impl.Equal.loc12 [concrete = constants.%ptr.as.EqWith.impl.Equal.572] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%self.param_patt.f80]
// CHECK:STDOUT:     %self.patt: %pattern_type.fcb = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.262]
// CHECK:STDOUT:     %other.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%other.param_patt.325]
// CHECK:STDOUT:     %other.patt: %pattern_type.fcb = wrapper_binding_pattern other, %other.param_patt [concrete = constants.%other.patt.b45]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc12_32.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc12_32.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc12_32.2: Core.Form = init_form %.loc12_32.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %self.param: %ptr.6b6 = value_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, @ptr.as.EqWith.impl.2b3.%ptr.loc11_7 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     %self: %ptr.6b6 = wrapper_binding self, %self.param
// CHECK:STDOUT:     %other.param: %ptr.6b6 = value_param call_param1
// CHECK:STDOUT:     %.loc12_26: type = splice_block %ptr [concrete = constants.%ptr.6b6] {
// CHECK:STDOUT:       %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr: type = ptr_type %C.ref [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %other: %ptr.6b6 = wrapper_binding other, %other.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ptr.as.EqWith.impl.NotEqual.decl: %ptr.as.EqWith.impl.NotEqual.type.ee2 = fn_decl @ptr.as.EqWith.impl.NotEqual.loc13 [concrete = constants.%ptr.as.EqWith.impl.NotEqual.e56] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%self.param_patt.f80]
// CHECK:STDOUT:     %self.patt: %pattern_type.fcb = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.262]
// CHECK:STDOUT:     %other.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%other.param_patt.325]
// CHECK:STDOUT:     %other.patt: %pattern_type.fcb = wrapper_binding_pattern other, %other.param_patt [concrete = constants.%other.patt.b45]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc13_35.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc13_35.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc13_35.2: Core.Form = init_form %.loc13_35.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %self.param: %ptr.6b6 = value_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, @ptr.as.EqWith.impl.2b3.%ptr.loc11_7 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     %self: %ptr.6b6 = wrapper_binding self, %self.param
// CHECK:STDOUT:     %other.param: %ptr.6b6 = value_param call_param1
// CHECK:STDOUT:     %.loc13_29: type = splice_block %ptr [concrete = constants.%ptr.6b6] {
// CHECK:STDOUT:       %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr: type = ptr_type %C.ref [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %other: %ptr.6b6 = wrapper_binding other, %other.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %EqWith.impl_witness_table = impl_witness_table (%ptr.as.EqWith.impl.Equal.decl, %ptr.as.EqWith.impl.NotEqual.decl), @ptr.as.EqWith.impl.2b3 [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness: <witness> = impl_witness %EqWith.impl_witness_table [concrete = constants.%EqWith.impl_witness.55e]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .C = <poisoned>
// CHECK:STDOUT:   .Equal = %ptr.as.EqWith.impl.Equal.decl
// CHECK:STDOUT:   .NotEqual = %ptr.as.EqWith.impl.NotEqual.decl
// CHECK:STDOUT:   extend %EqWith.type
// CHECK:STDOUT:   witness = %EqWith.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @ptr.as.EqWith.impl.Equal.loc12(%self.param: %ptr.6b6, %other.param: %ptr.6b6) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %self.ref: %ptr.6b6 = name_ref self, %self
// CHECK:STDOUT:   %.loc12_50.1: ref %C = deref %self.ref
// CHECK:STDOUT:   %v.ref.loc12_50: %C.elem = name_ref v, @C.%field_decl [concrete = @C.%field_decl]
// CHECK:STDOUT:   %.loc12_50.2: ref %i32 = class_element_access %.loc12_50.1, element0
// CHECK:STDOUT:   %other.ref: %ptr.6b6 = name_ref other, %other
// CHECK:STDOUT:   %.loc12_62.1: ref %C = deref %other.ref
// CHECK:STDOUT:   %v.ref.loc12_62: %C.elem = name_ref v, @C.%field_decl [concrete = @C.%field_decl]
// CHECK:STDOUT:   %.loc12_62.2: ref %i32 = class_element_access %.loc12_62.1, element0
// CHECK:STDOUT:   %impl.elem0: %.d01 = impl_witness_access constants.%EqWith.impl_witness.9a0, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.42c]
// CHECK:STDOUT:   %bound_method.loc12_54.1: <bound method> = bound_method %.loc12_50.2, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.EqWith.impl.Equal.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.eb0]
// CHECK:STDOUT:   %bound_method.loc12_54.2: <bound method> = bound_method %.loc12_50.2, %specific_fn
// CHECK:STDOUT:   %.loc12_50.3: %i32 = acquire_value %.loc12_50.2
// CHECK:STDOUT:   %.loc12_62.3: %i32 = acquire_value %.loc12_62.2
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc12_54.2(%.loc12_50.3, %.loc12_62.3)
// CHECK:STDOUT:   return %Int.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @ptr.as.EqWith.impl.NotEqual.loc13(%self.param: %ptr.6b6, %other.param: %ptr.6b6) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %self.ref: %ptr.6b6 = name_ref self, %self
// CHECK:STDOUT:   %.loc13_53.1: ref %C = deref %self.ref
// CHECK:STDOUT:   %v.ref.loc13_53: %C.elem = name_ref v, @C.%field_decl [concrete = @C.%field_decl]
// CHECK:STDOUT:   %.loc13_53.2: ref %i32 = class_element_access %.loc13_53.1, element0
// CHECK:STDOUT:   %other.ref: %ptr.6b6 = name_ref other, %other
// CHECK:STDOUT:   %.loc13_65.1: ref %C = deref %other.ref
// CHECK:STDOUT:   %v.ref.loc13_65: %C.elem = name_ref v, @C.%field_decl [concrete = @C.%field_decl]
// CHECK:STDOUT:   %.loc13_65.2: ref %i32 = class_element_access %.loc13_65.1, element0
// CHECK:STDOUT:   %impl.elem1: %.33f = impl_witness_access constants.%EqWith.impl_witness.9a0, element1 [concrete = constants.%Int.as.EqWith.impl.NotEqual.4b9]
// CHECK:STDOUT:   %bound_method.loc13_57.1: <bound method> = bound_method %.loc13_53.2, %impl.elem1
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem1, @Int.as.EqWith.impl.NotEqual.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.NotEqual.specific_fn.9c6]
// CHECK:STDOUT:   %bound_method.loc13_57.2: <bound method> = bound_method %.loc13_53.2, %specific_fn
// CHECK:STDOUT:   %.loc13_53.3: %i32 = acquire_value %.loc13_53.2
// CHECK:STDOUT:   %.loc13_65.3: %i32 = acquire_value %.loc13_65.2
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.call: init bool = call %bound_method.loc13_57.2(%.loc13_53.3, %.loc13_65.3)
// CHECK:STDOUT:   return %Int.as.EqWith.impl.NotEqual.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Same(%p.param: %ptr.6b6, %q.param: %ptr.6b6) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %ptr.6b6 = name_ref p, %p
// CHECK:STDOUT:   %q.ref: %ptr.6b6 = name_ref q, %q
// CHECK:STDOUT:   %impl.elem0: %.6ed = impl_witness_access constants.%EqWith.impl_witness.55e, element0 [concrete = constants.%ptr.as.EqWith.impl.Equal.572]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %p.ref, %impl.elem0
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.call: init bool = call %bound_method(%p.ref, %q.ref)
// CHECK:STDOUT:   return %ptr.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_library_impl.carbon = $generic_library_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %ptr.6b6: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %EqWith.type.686: type = facet_type <@EqWith, @EqWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.bd1: %EqWith.type.686 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %pattern_type.9a5: type = pattern_type type [concrete]
// CHECK:STDOUT:   %EqWith.assoc_type.92e: type = assoc_entity_type @EqWith, @EqWith(%Other) [symbolic]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.4e5: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Other, %Self.bd1) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.74d: %EqWith.WithSelf.Equal.type.4e5 = struct_value () [symbolic]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %EqWith.type.00a: type = facet_type <@EqWith, @EqWith(%ptr.6b6)> [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.55e: <witness> = impl_witness @ptr.as.EqWith.impl.2b3.%EqWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %EqWith.assoc_type.b33: type = assoc_entity_type @EqWith, @EqWith(%ptr.6b6) [concrete]
// CHECK:STDOUT:   %assoc0.dd7: %EqWith.assoc_type.b33 = assoc_entity element0, imports.%Core.import_ref.def [concrete]
// CHECK:STDOUT:   %pattern_type.fcb: type = pattern_type %ptr.6b6 [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.type.3ee: type = fn_type @ptr.as.EqWith.impl.Equal.loc9 [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.572: %ptr.as.EqWith.impl.Equal.type.3ee = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.facet.d9a: %EqWith.type.00a = facet_value %ptr.6b6, (%EqWith.impl_witness.55e) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.e13: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%ptr.6b6, %EqWith.facet.d9a) [concrete]
// CHECK:STDOUT:   %assoc0.485f43.3: %EqWith.assoc_type.92e = assoc_entity element0, imports.%Core.import_ref.a05e82.3 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.e8f: type = ptr_type %T.67d [symbolic]
// CHECK:STDOUT:   %EqWith.type.15f: type = facet_type <@EqWith, @EqWith(%ptr.e8f)> [symbolic]
// CHECK:STDOUT:   %T.patt.3a0: %pattern_type.9a5 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.4f4: type = pattern_type %ptr.e8f [symbolic]
// CHECK:STDOUT:   %require_complete.ef1: <witness> = require_complete_type %ptr.e8f [symbolic]
// CHECK:STDOUT:   %require_complete.934: <witness> = require_complete_type %EqWith.type.15f [symbolic]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %p.param_patt.a12: %pattern_type.4f4 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %p.patt.b16: %pattern_type.4f4 = wrapper_binding_pattern p, %p.param_patt.a12 [symbolic]
// CHECK:STDOUT:   %q.param_patt.30f: %pattern_type.4f4 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %q.patt.453: %pattern_type.4f4 = wrapper_binding_pattern q, %q.param_patt.30f [symbolic]
// CHECK:STDOUT:   %Same.type: type = fn_type @Same [concrete]
// CHECK:STDOUT:   %Same: %Same.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.assoc_type.2ad: type = assoc_entity_type @EqWith, @EqWith(%ptr.e8f) [symbolic]
// CHECK:STDOUT:   %assoc0.0c0: %EqWith.assoc_type.2ad = assoc_entity element0, imports.%Core.import_ref.def [symbolic]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness.c58: <witness> = lookup_impl_witness %ptr.e8f, @EqWith, @EqWith(%ptr.e8f) [symbolic]
// CHECK:STDOUT:   %EqWith.facet.65e: %EqWith.type.15f = facet_value %ptr.e8f, (%EqWith.lookup_impl_witness.c58) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.2ba: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%ptr.e8f, %EqWith.facet.65e) [symbolic]
// CHECK:STDOUT:   %.2b8: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.2ba, %EqWith.facet.65e [symbolic]
// CHECK:STDOUT:   %impl.elem0.c30: %.2b8 = impl_witness_access %EqWith.lookup_impl_witness.c58, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.a69: <specific function> = specific_impl_function %impl.elem0.c30, @EqWith.WithSelf.Equal(%ptr.e8f, %EqWith.facet.65e) [symbolic]
// CHECK:STDOUT:   %p.param_patt.9b8: %pattern_type.fcb = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt.ffd: %pattern_type.fcb = wrapper_binding_pattern p, %p.param_patt.9b8 [concrete]
// CHECK:STDOUT:   %q.param_patt.1a6: %pattern_type.fcb = value_param_pattern [concrete]
// CHECK:STDOUT:   %q.patt.855: %pattern_type.fcb = wrapper_binding_pattern q, %q.param_patt.1a6 [concrete]
// CHECK:STDOUT:   %SameC.type: type = fn_type @SameC [concrete]
// CHECK:STDOUT:   %SameC: %SameC.type = struct_value () [concrete]
// CHECK:STDOUT:   %Same.specific_fn: <specific function> = specific_function %Same, @Same(%C) [concrete]
// CHECK:STDOUT:   %complete_type.bf9: <witness> = complete_type_witness %ptr.6b6 [concrete]
// CHECK:STDOUT:   %complete_type.d84: <witness> = complete_type_witness %EqWith.type.00a [concrete]
// CHECK:STDOUT:   %.6ed: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.e13, %EqWith.facet.d9a [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.f86: @EqWith.WithSelf.%EqWith.assoc_type (%EqWith.assoc_type.92e) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%assoc0 (constants.%assoc0.485f43.3)]
// CHECK:STDOUT:   %Core.import_ref.def: @EqWith.WithSelf.%EqWith.WithSelf.Equal.type (%EqWith.WithSelf.Equal.type.4e5) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%EqWith.WithSelf.Equal (constants.%EqWith.WithSelf.Equal.74d)]
// CHECK:STDOUT:   %Core.import_ref.a05e82.3 = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Same.decl: %Same.type = fn_decl @Same [concrete = constants.%Same] {
// CHECK:STDOUT:     %T.patt.loc16_10.1: %pattern_type.9a5 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc16_10.2 (constants.%T.patt.3a0)]
// CHECK:STDOUT:     %p.param_patt.loc16_19.1: @Same.%pattern_type (%pattern_type.4f4) = value_param_pattern [symbolic = %p.param_patt.loc16_19.2 (constants.%p.param_patt.a12)]
// CHECK:STDOUT:     %p.patt.loc16_19.1: @Same.%pattern_type (%pattern_type.4f4) = wrapper_binding_pattern p, %p.param_patt.loc16_19.1 [symbolic = %p.patt.loc16_19.2 (constants.%p.patt.b16)]
// CHECK:STDOUT:     %q.param_patt.loc16_26.1: @Same.%pattern_type (%pattern_type.4f4) = value_param_pattern [symbolic = %q.param_patt.loc16_26.2 (constants.%q.param_patt.30f)]
// CHECK:STDOUT:     %q.patt.loc16_26.1: @Same.%pattern_type (%pattern_type.4f4) = wrapper_binding_pattern q, %q.param_patt.loc16_26.1 [symbolic = %q.patt.loc16_26.2 (constants.%q.patt.453)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc16_35.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc16_35.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc16_35.2: Core.Form = init_form %.loc16_35.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %.loc16_12.1: type = splice_block %.loc16_12.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc16_12.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc16_10.2: type = symbolic_binding T, 0 [symbolic = %T.loc16_10.1 (constants.%T.67d)]
// CHECK:STDOUT:     %p.param: @Same.%ptr.loc16_22.1 (%ptr.e8f) = value_param call_param0
// CHECK:STDOUT:     %.loc16_22: type = splice_block %ptr.loc16_22.2 [symbolic = %ptr.loc16_22.1 (constants.%ptr.e8f)] {
// CHECK:STDOUT:       %T.ref.loc16_21: type = name_ref T, %T.loc16_10.2 [symbolic = %T.loc16_10.1 (constants.%T.67d)]
// CHECK:STDOUT:       %ptr.loc16_22.2: type = ptr_type %T.ref.loc16_21 [symbolic = %ptr.loc16_22.1 (constants.%ptr.e8f)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: @Same.%ptr.loc16_22.1 (%ptr.e8f) = wrapper_binding p, %p.param
// CHECK:STDOUT:     %q.param: @Same.%ptr.loc16_22.1 (%ptr.e8f) = value_param call_param1
// CHECK:STDOUT:     %.loc16_29: type = splice_block %ptr.loc16_29 [symbolic = %ptr.loc16_22.1 (constants.%ptr.e8f)] {
// CHECK:STDOUT:       %T.ref.loc16_28: type = name_ref T, %T.loc16_10.2 [symbolic = %T.loc16_10.1 (constants.%T.67d)]
// CHECK:STDOUT:       %ptr.loc16_29: type = ptr_type %T.ref.loc16_28 [symbolic = %ptr.loc16_22.1 (constants.%ptr.e8f)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %q: @Same.%ptr.loc16_22.1 (%ptr.e8f) = wrapper_binding q, %q.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %SameC.decl: %SameC.type = fn_decl @SameC [concrete = constants.%SameC] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%p.param_patt.9b8]
// CHECK:STDOUT:     %p.patt: %pattern_type.fcb = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt.ffd]
// CHECK:STDOUT:     %q.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%q.param_patt.1a6]
// CHECK:STDOUT:     %q.patt: %pattern_type.fcb = wrapper_binding_pattern q, %q.param_patt [concrete = constants.%q.patt.855]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc18_27.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc18_27.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc18_27.2: Core.Form = init_form %.loc18_27.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %p.param: %ptr.6b6 = value_param call_param0
// CHECK:STDOUT:     %.loc18_14: type = splice_block %ptr.loc18_14 [concrete = constants.%ptr.6b6] {
// CHECK:STDOUT:       %C.ref.loc18_13: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc18_14: type = ptr_type %C.ref.loc18_13 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.6b6 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %q.param: %ptr.6b6 = value_param call_param1
// CHECK:STDOUT:     %.loc18_21: type = splice_block %ptr.loc18_21 [concrete = constants.%ptr.6b6] {
// CHECK:STDOUT:       %C.ref.loc18_20: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc18_21: type = ptr_type %C.ref.loc18_20 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %q: %ptr.6b6 = wrapper_binding q, %q.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Same(%T.loc16_10.2: type) {
// CHECK:STDOUT:   %T.patt.loc16_10.2: %pattern_type.9a5 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc16_10.2 (constants.%T.patt.3a0)]
// CHECK:STDOUT:   %T.loc16_10.1: type = symbolic_binding T, 0 [symbolic = %T.loc16_10.1 (constants.%T.67d)]
// CHECK:STDOUT:   %ptr.loc16_22.1: type = ptr_type %T.loc16_10.1 [symbolic = %ptr.loc16_22.1 (constants.%ptr.e8f)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %ptr.loc16_22.1 [symbolic = %pattern_type (constants.%pattern_type.4f4)]
// CHECK:STDOUT:   %p.param_patt.loc16_19.2: @Same.%pattern_type (%pattern_type.4f4) = value_param_pattern [symbolic = %p.param_patt.loc16_19.2 (constants.%p.param_patt.a12)]
// CHECK:STDOUT:   %p.patt.loc16_19.2: @Same.%pattern_type (%pattern_type.4f4) = wrapper_binding_pattern p, %p.param_patt.loc16_19.2 [symbolic = %p.patt.loc16_19.2 (constants.%p.patt.b16)]
// CHECK:STDOUT:   %q.param_patt.loc16_26.2: @Same.%pattern_type (%pattern_type.4f4) = value_param_pattern [symbolic = %q.param_patt.loc16_26.2 (constants.%q.param_patt.30f)]
// CHECK:STDOUT:   %q.patt.loc16_26.2: @Same.%pattern_type (%pattern_type.4f4) = wrapper_binding_pattern q, %q.param_patt.loc16_26.2 [symbolic = %q.patt.loc16_26.2 (constants.%q.patt.453)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc16_19: <witness> = require_complete_type %ptr.loc16_22.1 [symbolic = %require_complete.loc16_19 (constants.%require_complete.ef1)]
// CHECK:STDOUT:   %EqWith.type.loc16_51.2: type = facet_type <@EqWith, @EqWith(%ptr.loc16_22.1)> [symbolic = %EqWith.type.loc16_51.2 (constants.%EqWith.type.15f)]
// CHECK:STDOUT:   %require_complete.loc16_51: <witness> = require_complete_type %EqWith.type.loc16_51.2 [symbolic = %require_complete.loc16_51 (constants.%require_complete.934)]
// CHECK:STDOUT:   %EqWith.assoc_type: type = assoc_entity_type @EqWith, @EqWith(%ptr.loc16_22.1) [symbolic = %EqWith.assoc_type (constants.%EqWith.assoc_type.2ad)]
// CHECK:STDOUT:   %assoc0: @Same.%EqWith.assoc_type (%EqWith.assoc_type.2ad) = assoc_entity element0, imports.%Core.import_ref.def [symbolic = %assoc0 (constants.%assoc0.0c0)]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness: <witness> = lookup_impl_witness %ptr.loc16_22.1, @EqWith, @EqWith(%ptr.loc16_22.1) [symbolic = %EqWith.lookup_impl_witness (constants.%EqWith.lookup_impl_witness.c58)]
// CHECK:STDOUT:   %EqWith.facet: @Same.%EqWith.type.loc16_51.2 (%EqWith.type.15f) = facet_value %ptr.loc16_22.1, (%EqWith.lookup_impl_witness) [symbolic = %EqWith.facet (constants.%EqWith.facet.65e)]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%ptr.loc16_22.1, %EqWith.facet) [symbolic = %EqWith.WithSelf.Equal.type (constants.%EqWith.WithSelf.Equal.type.2ba)]
// CHECK:STDOUT:   %.loc16_51.2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type, %EqWith.facet [symbolic = %.loc16_51.2 (constants.%.2b8)]
// CHECK:STDOUT:   %impl.elem0.loc16_51.2: @Same.%.loc16_51.2 (%.2b8) = impl_witness_access %EqWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc16_51.2 (constants.%impl.elem0.c30)]
// CHECK:STDOUT:   %specific_impl_fn.loc16_51.2: <specific function> = specific_impl_function %impl.elem0.loc16_51.2, @EqWith.WithSelf.Equal(%ptr.loc16_22.1, %EqWith.facet) [symbolic = %specific_impl_fn.loc16_51.2 (constants.%specific_impl_fn.a69)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%p.param: @Same.%ptr.loc16_22.1 (%ptr.e8f), %q.param: @Same.%ptr.loc16_22.1 (%ptr.e8f)) -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %p.ref: @Same.%ptr.loc16_22.1 (%ptr.e8f) = name_ref p, %p
// CHECK:STDOUT:     %q.ref: @Same.%ptr.loc16_22.1 (%ptr.e8f) = name_ref q, %q
// CHECK:STDOUT:     %EqWith.type.loc16_51.1: type = facet_type <@EqWith, @EqWith(constants.%ptr.e8f)> [symbolic = %EqWith.type.loc16_51.2 (constants.%EqWith.type.15f)]
// CHECK:STDOUT:     %.loc16_51.1: @Same.%EqWith.assoc_type (%EqWith.assoc_type.2ad) = specific_constant imports.%Core.import_ref.f86, @EqWith.WithSelf(constants.%ptr.e8f, constants.%Self.bd1) [symbolic = %assoc0 (constants.%assoc0.0c0)]
// CHECK:STDOUT:     %Equal.ref: @Same.%EqWith.assoc_type (%EqWith.assoc_type.2ad) = name_ref Equal, %.loc16_51.1 [symbolic = %assoc0 (constants.%assoc0.0c0)]
// CHECK:STDOUT:     %impl.elem0.loc16_51.1: @Same.%.loc16_51.2 (%.2b8) = impl_witness_access constants.%EqWith.lookup_impl_witness.c58, element0 [symbolic = %impl.elem0.loc16_51.2 (constants.%impl.elem0.c30)]
// CHECK:STDOUT:     %bound_method.loc16_51.1: <bound method> = bound_method %p.ref, %impl.elem0.loc16_51.1
// CHECK:STDOUT:     %specific_impl_fn.loc16_51.1: <specific function> = specific_impl_function %impl.elem0.loc16_51.1, @EqWith.WithSelf.Equal(constants.%ptr.e8f, constants.%EqWith.facet.65e) [symbolic = %specific_impl_fn.loc16_51.2 (constants.%specific_impl_fn.a69)]
// CHECK:STDOUT:     %bound_method.loc16_51.2: <bound method> = bound_method %p.ref, %specific_impl_fn.loc16_51.1
// CHECK:STDOUT:     %EqWith.WithSelf.Equal.call: init bool = call %bound_method.loc16_51.2(%p.ref, %q.ref)
// CHECK:STDOUT:     return %EqWith.WithSelf.Equal.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SameC(%p.param: %ptr.6b6, %q.param: %ptr.6b6) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Same.ref: %Same.type = name_ref Same, file.%Same.decl [concrete = constants.%Same]
// CHECK:STDOUT:   %p.ref: %ptr.6b6 = name_ref p, %p
// CHECK:STDOUT:   %q.ref: %ptr.6b6 = name_ref q, %q
// CHECK:STDOUT:   %Same.specific_fn: <specific function> = specific_function %Same.ref, @Same(constants.%C) [concrete = constants.%Same.specific_fn]
// CHECK:STDOUT:   %Same.call: init bool = call %Same.specific_fn(%p.ref, %q.ref)
// CHECK:STDOUT:   return %Same.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Same(constants.%T.67d) {
// CHECK:STDOUT:   %T.patt.loc16_10.2 => constants.%T.patt.3a0
// CHECK:STDOUT:   %T.loc16_10.1 => constants.%T.67d
// CHECK:STDOUT:   %ptr.loc16_22.1 => constants.%ptr.e8f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.4f4
// CHECK:STDOUT:   %p.param_patt.loc16_19.2 => constants.%p.param_patt.a12
// CHECK:STDOUT:   %p.patt.loc16_19.2 => constants.%p.patt.b16
// CHECK:STDOUT:   %q.param_patt.loc16_26.2 => constants.%q.param_patt.30f
// CHECK:STDOUT:   %q.patt.loc16_26.2 => constants.%q.patt.453
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Same(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc16_10.2 => constants.%T.patt.3a0
// CHECK:STDOUT:   %T.loc16_10.1 => constants.%C
// CHECK:STDOUT:   %ptr.loc16_22.1 => constants.%ptr.6b6
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.fcb
// CHECK:STDOUT:   %p.param_patt.loc16_19.2 => constants.%p.param_patt.9b8
// CHECK:STDOUT:   %p.patt.loc16_19.2 => constants.%p.patt.ffd
// CHECK:STDOUT:   %q.param_patt.loc16_26.2 => constants.%q.param_patt.1a6
// CHECK:STDOUT:   %q.patt.loc16_26.2 => constants.%q.patt.855
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc16_19 => constants.%complete_type.bf9
// CHECK:STDOUT:   %EqWith.type.loc16_51.2 => constants.%EqWith.type.00a
// CHECK:STDOUT:   %require_complete.loc16_51 => constants.%complete_type.d84
// CHECK:STDOUT:   %EqWith.assoc_type => constants.%EqWith.assoc_type.b33
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.dd7
// CHECK:STDOUT:   %EqWith.lookup_impl_witness => constants.%EqWith.impl_witness.55e
// CHECK:STDOUT:   %EqWith.facet => constants.%EqWith.facet.d9a
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type => constants.%EqWith.WithSelf.Equal.type.e13
// CHECK:STDOUT:   %.loc16_51.2 => constants.%.6ed
// CHECK:STDOUT:   %impl.elem0.loc16_51.2 => constants.%ptr.as.EqWith.impl.Equal.572
// CHECK:STDOUT:   %specific_impl_fn.loc16_51.2 => constants.%ptr.as.EqWith.impl.Equal.572
// CHECK:STDOUT: }
// CHECK:STDOUT:
