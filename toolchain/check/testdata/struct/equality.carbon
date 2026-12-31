// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/struct/equality.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/struct/equality.carbon

// Two struct values are compared field by field when both struct types have
// the same field names, in any order, and each pair of fields with the same
// name can be compared (docs/design/classes.md, "Operations performed
// field-wise"). The generated `Equal` returns `false` at the first field that
// differs, and `NotEqual` returns `true` at the first field that differs.

// --- same_type.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Same(a: {.x: i32, .y: bool}, b: {.x: i32, .y: bool}) -> bool {
  return a == b;
}

fn Differ(a: {.x: i32, .y: bool}, b: {.x: i32, .y: bool}) -> bool {
  return a != b;
}
//@dump-sem-ir-end

// --- reordered.carbon
library "[[@TEST_NAME]]";

fn Reordered(a: {.x: i32, .y: i64}, b: {.y: i64, .x: i32}) -> bool {
  return a == b;
}

// --- with_literal.carbon
library "[[@TEST_NAME]]";

// The struct literal is converted to the type of the other operand, so its
// integer literal fields are converted where they are constants.
//@dump-sem-ir-begin
fn WithLiteral(p: {.x: i32, .y: i32}) -> bool {
  return p == {.x = 2, .y = 3};
}
//@dump-sem-ir-end

fn LiteralFirst(p: {.x: i32, .y: i32}) -> bool {
  return {.y = 3, .x = 2} != p;
}

// --- fail_todo_both_literals.carbon
library "[[@TEST_NAME]]";

// TODO: Two struct literals have the same type with integer literal fields,
// and the generated comparison takes them at run time.
fn BothLiterals() -> bool {
  // CHECK:STDERR:        ╭─┤ fail_todo_both_literals.carbon:[[@LINE+50]]:10
  // CHECK:STDERR: ->     │   return {.x = 2, .y = 4} != {.x = 5, .y = 3};
  // CHECK:STDERR:        ·          ━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                      ┗━━┫ error: non-constant call to compile-time-only function
  // CHECK:STDERR:        ·                         ┃        [NonConstantCallToCompTimeOnlyFunction]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/comparison.carbon
  // CHECK:STDERR:        │   fn Equal(self, other: Self) -> bool = "int.eq";
  // CHECK:STDERR:        ·      ──┬──
  // CHECK:STDERR:        ·        ╰──┤ compile-time-only function declared here [CompTimeOnlyFunctionHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_todo_both_literals.carbon:[[@LINE+38]]:10
  // CHECK:STDERR: ->     │   return {.x = 2, .y = 4} != {.x = 5, .y = 3};
  // CHECK:STDERR:        ·          ━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                      ┗━━┫ error: non-constant call to compile-time-only function
  // CHECK:STDERR:        ·                         ┃        [NonConstantCallToCompTimeOnlyFunction]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/comparison.carbon
  // CHECK:STDERR:        │   fn Equal(self, other: Self) -> bool = "int.eq";
  // CHECK:STDERR:        ·      ──┬──
  // CHECK:STDERR:        ·        ╰──┤ compile-time-only function declared here [CompTimeOnlyFunctionHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_todo_both_literals.carbon:[[@LINE+26]]:10
  // CHECK:STDERR: ->     │   return {.x = 2, .y = 4} != {.x = 5, .y = 3};
  // CHECK:STDERR:        ·          ━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                      ┗━━┫ error: non-constant call to compile-time-only function
  // CHECK:STDERR:        ·                         ┃        [NonConstantCallToCompTimeOnlyFunction]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/comparison.carbon
  // CHECK:STDERR:        │   fn NotEqual(self, other: Self) -> bool = "int.neq";
  // CHECK:STDERR:        ·      ────┬───
  // CHECK:STDERR:        ·          ╰──┤ compile-time-only function declared here
  // CHECK:STDERR:        ·             │ [CompTimeOnlyFunctionHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_todo_both_literals.carbon:[[@LINE+13]]:10
  // CHECK:STDERR: ->     │   return {.x = 2, .y = 4} != {.x = 5, .y = 3};
  // CHECK:STDERR:        ·          ━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                      ┗━━┫ error: non-constant call to compile-time-only function
  // CHECK:STDERR:        ·                         ┃        [NonConstantCallToCompTimeOnlyFunction]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/comparison.carbon
  // CHECK:STDERR:        │   fn NotEqual(self, other: Self) -> bool = "int.neq";
  // CHECK:STDERR:        ·      ────┬───
  // CHECK:STDERR:        ·          ╰──┤ compile-time-only function declared here
  // CHECK:STDERR:        ·             │ [CompTimeOnlyFunctionHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return {.x = 2, .y = 4} != {.x = 5, .y = 3};
}

// --- user_impl.carbon
library "[[@TEST_NAME]]";

// A user's `impl` for one struct type is more specific than the field-wise
// comparison, so it is used in its place.
class C {}

impl {.c: C*} as Core.EqWith({.c: C*}) {
  fn Equal(self, other: {.c: C*}) -> bool { return self.c == other.c; }
}

//@dump-sem-ir-begin
fn UsesImpl(a: {.c: C*}, b: {.c: C*}) -> bool {
  return a == b;
}
//@dump-sem-ir-end

// --- fail_user_impl_after_use.carbon
library "[[@TEST_NAME]]";

class C {}

// CHECK:STDERR:        ╭─┤ fail_user_impl_after_use.carbon:[[@LINE+15]]:71
// CHECK:STDERR: ->     │ fn Early(a: {.k: i32, .c: C*}, b: {.k: i32, .c: C*}) -> bool { return a == b; }
// CHECK:STDERR:        ·                                                                       ━━━┳━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: found `impl` that would change the result of an earlier use of
// CHECK:STDERR:        · ┃        `{.k: i32, .c: C*} as Core.EqWith({.k: i32, .c: C*})`, which used the
// CHECK:STDERR:        · ┃        language's own implementation
// CHECK:STDERR:        · ┃        [PoisonedImplLookupFallbackResult]
// CHECK:STDERR:        │
// CHECK:STDERR:        │ impl {.k: i32, .c: C*} as Core.EqWith({.k: i32, .c: C*}) {
// CHECK:STDERR:        · ──────────────┬───────────────────────────────────────────
// CHECK:STDERR:        ·               ╰──┤ the use would select the `impl` here but it was not found yet
// CHECK:STDERR:        ·                  │ [PoisonedImplLookupFallbackResultNoteBadImpl]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Early(a: {.k: i32, .c: C*}, b: {.k: i32, .c: C*}) -> bool { return a == b; }

impl {.k: i32, .c: C*} as Core.EqWith({.k: i32, .c: C*}) {
  fn Equal(self, other: {.k: i32, .c: C*}) -> bool { return self.k == other.k; }
}

// --- fail_field_not_comparable.carbon
library "[[@TEST_NAME]]";

class NoEq {}

fn F(a: {.n: NoEq}, b: {.n: NoEq}) -> bool {
  // CHECK:STDERR:        ╭─┤ fail_field_not_comparable.carbon:[[@LINE+8]]:10
  // CHECK:STDERR: ->     │   return a == b;
  // CHECK:STDERR:        ·          ┳━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot access member of interface `Core.EqWith({.n: NoEq})`
  // CHECK:STDERR:        ·             ┃        in type `{.n: NoEq}` that does not implement that interface
  // CHECK:STDERR:        ·             ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return a == b;
}

// --- fail_different_names.carbon
library "[[@TEST_NAME]]";

fn F(a: {.x: i32}, b: {.y: i32}) -> bool {
  // CHECK:STDERR:        ╭─┤ fail_different_names.carbon:[[@LINE+8]]:10
  // CHECK:STDERR: ->     │   return a == b;
  // CHECK:STDERR:        ·          ┳━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot access member of interface `Core.EqWith({.y: i32})`
  // CHECK:STDERR:        ·             ┃        in type `{.x: i32}` that does not implement that interface
  // CHECK:STDERR:        ·             ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return a == b;
}

// CHECK:STDOUT: --- same_type.carbon = $same_type
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %struct_type.x.y: type = struct_type {.x: %i32, .y: bool} [concrete]
// CHECK:STDOUT:   %pattern_type.7f9: type = pattern_type %struct_type.x.y [concrete]
// CHECK:STDOUT:   %a.param_patt: %pattern_type.7f9 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.99f: %pattern_type.7f9 = wrapper_binding_pattern a, %a.param_patt [concrete]
// CHECK:STDOUT:   %b.param_patt: %pattern_type.7f9 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.2e7: %pattern_type.7f9 = wrapper_binding_pattern b, %b.param_patt [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Same.type: type = fn_type @Same [concrete]
// CHECK:STDOUT:   %Same: %Same.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.48d: type = facet_type <@EqWith, @EqWith(%struct_type.x.y)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.185: type = fn_type @Int.as.EqWith.impl.NotEqual.1, @Int.as.EqWith.impl.da0(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.66d: %Int.as.EqWith.impl.NotEqual.type.185 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.777: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.da0(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.7d0: %Int.as.EqWith.impl.Equal.type.777 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.type.289: type = facet_type <@EqWith, @EqWith(bool)> [concrete]
// CHECK:STDOUT:   %EqWith.type.4ba: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.027: <witness> = impl_witness imports.%EqWith.impl_witness_table.6ce, @Int.as.EqWith.impl.da0(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.da9: <witness> = impl_witness imports.%EqWith.impl_witness_table.4f9 [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.4ca: type = fn_type @EqWith.WithSelf.Equal.loc5 [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.f06: %EqWith.WithSelf.Equal.type.4ca = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.facet.210: %EqWith.type.4ba = facet_value %i32, (%EqWith.impl_witness.027) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.3d9: type = fn_type @EqWith.WithSelf.Equal.1, @EqWith.WithSelf(%i32, %EqWith.facet.210) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.0f6: type = fn_type @EqWith.WithSelf.NotEqual.1, @EqWith.WithSelf(%i32, %EqWith.facet.210) [concrete]
// CHECK:STDOUT:   %.431: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.3d9, %EqWith.facet.210 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.95a: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.da0(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.3a6: %Int.as.EqWith.impl.Equal.type.95a = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.1b5: type = fn_type @Int.as.EqWith.impl.NotEqual.1, @Int.as.EqWith.impl.da0(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.fe7: %Int.as.EqWith.impl.NotEqual.type.1b5 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.ae2: <specific function> = specific_function %Int.as.EqWith.impl.Equal.3a6, @Int.as.EqWith.impl.Equal.1(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.d17: <witness> = impl_witness imports.%Copy.impl_witness_table.99c [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value bool, (%Copy.impl_witness.d17) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.8ad: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.690: type = fn_type_with_self_type %Copy.WithSelf.Op.type.8ad, %Copy.facet [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.bound.69d: <bound method> = bound_method %false, %bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %EqWith.facet.2d8: %EqWith.type.289 = facet_value bool, (%EqWith.impl_witness.da9) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.316: type = fn_type @EqWith.WithSelf.Equal.1, @EqWith.WithSelf(bool, %EqWith.facet.2d8) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.f85: type = fn_type @EqWith.WithSelf.NotEqual.1, @EqWith.WithSelf(bool, %EqWith.facet.2d8) [concrete]
// CHECK:STDOUT:   %.bd3: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.316, %EqWith.facet.2d8 [concrete]
// CHECK:STDOUT:   %bool.as.EqWith.impl.Equal.type: type = fn_type @bool.as.EqWith.impl.Equal [concrete]
// CHECK:STDOUT:   %bool.as.EqWith.impl.Equal: %bool.as.EqWith.impl.Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.bound.139: <bound method> = bound_method %true, %bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.b06: type = fn_type @EqWith.WithSelf.NotEqual.loc5 [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.bef: %EqWith.WithSelf.NotEqual.type.b06 = struct_value () [concrete]
// CHECK:STDOUT:   %.a4b: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.0f6, %EqWith.facet.210 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.specific_fn.4f4: <specific function> = specific_function %Int.as.EqWith.impl.NotEqual.fe7, @Int.as.EqWith.impl.NotEqual.1(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %.9ec: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.f85, %EqWith.facet.2d8 [concrete]
// CHECK:STDOUT:   %bool.as.EqWith.impl.NotEqual.type: type = fn_type @bool.as.EqWith.impl.NotEqual [concrete]
// CHECK:STDOUT:   %bool.as.EqWith.impl.NotEqual: %bool.as.EqWith.impl.NotEqual.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.968: <witness> = custom_witness (%EqWith.WithSelf.Equal.f06, %EqWith.WithSelf.NotEqual.bef), @EqWith, @EqWith(%struct_type.x.y) [concrete]
// CHECK:STDOUT:   %EqWith.facet.940: %EqWith.type.48d = facet_value %struct_type.x.y, (%custom_witness.968) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.84e: type = fn_type @EqWith.WithSelf.Equal.1, @EqWith.WithSelf(%struct_type.x.y, %EqWith.facet.940) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.9f3: type = fn_type @EqWith.WithSelf.NotEqual.1, @EqWith.WithSelf(%struct_type.x.y, %EqWith.facet.940) [concrete]
// CHECK:STDOUT:   %.e07: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.84e, %EqWith.facet.940 [concrete]
// CHECK:STDOUT:   %Differ.type: type = fn_type @Differ [concrete]
// CHECK:STDOUT:   %Differ: %Differ.type = struct_value () [concrete]
// CHECK:STDOUT:   %.e8b: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.9f3, %EqWith.facet.940 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.760: @Int.as.EqWith.impl.da0.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.777) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.da0.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.7d0)]
// CHECK:STDOUT:   %Core.import_ref.eb4: @Int.as.EqWith.impl.da0.%Int.as.EqWith.impl.NotEqual.type (%Int.as.EqWith.impl.NotEqual.type.185) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.da0.%Int.as.EqWith.impl.NotEqual (constants.%Int.as.EqWith.impl.NotEqual.66d)]
// CHECK:STDOUT:   %EqWith.impl_witness_table.6ce = impl_witness_table (%Core.import_ref.760, %Core.import_ref.eb4), @Int.as.EqWith.impl.da0 [concrete]
// CHECK:STDOUT:   %Core.import_ref.a4d: %bool.as.EqWith.impl.Equal.type = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.EqWith.impl.Equal]
// CHECK:STDOUT:   %Core.import_ref.d1b: %bool.as.EqWith.impl.NotEqual.type = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.EqWith.impl.NotEqual]
// CHECK:STDOUT:   %EqWith.impl_witness_table.4f9 = impl_witness_table (%Core.import_ref.a4d, %Core.import_ref.d1b), @bool.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.613: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.99c = impl_witness_table (%Core.import_ref.613), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Same.decl: %Same.type = fn_decl @Same [concrete = constants.%Same] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.7f9 = value_param_pattern [concrete = constants.%a.param_patt]
// CHECK:STDOUT:     %a.patt: %pattern_type.7f9 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.99f]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.7f9 = value_param_pattern [concrete = constants.%b.param_patt]
// CHECK:STDOUT:     %b.patt: %pattern_type.7f9 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.2e7]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc4_60.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc4_60.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc4_60.2: Core.Form = init_form %.loc4_60.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %struct_type.x.y = value_param call_param0
// CHECK:STDOUT:     %.loc4_30: type = splice_block %struct_type.x.y.loc4_30 [concrete = constants.%struct_type.x.y] {
// CHECK:STDOUT:       %i32.loc4_17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %.loc4_26: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:       %struct_type.x.y.loc4_30: type = struct_type {.x: %i32, .y: bool} [concrete = constants.%struct_type.x.y]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %struct_type.x.y = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %struct_type.x.y = value_param call_param1
// CHECK:STDOUT:     %.loc4_54: type = splice_block %struct_type.x.y.loc4_54 [concrete = constants.%struct_type.x.y] {
// CHECK:STDOUT:       %i32.loc4_41: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %.loc4_50: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:       %struct_type.x.y.loc4_54: type = struct_type {.x: %i32, .y: bool} [concrete = constants.%struct_type.x.y]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %struct_type.x.y = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Differ.decl: %Differ.type = fn_decl @Differ [concrete = constants.%Differ] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.7f9 = value_param_pattern [concrete = constants.%a.param_patt]
// CHECK:STDOUT:     %a.patt: %pattern_type.7f9 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.99f]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.7f9 = value_param_pattern [concrete = constants.%b.param_patt]
// CHECK:STDOUT:     %b.patt: %pattern_type.7f9 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.2e7]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc8_62.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc8_62.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc8_62.2: Core.Form = init_form %.loc8_62.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %struct_type.x.y = value_param call_param0
// CHECK:STDOUT:     %.loc8_32: type = splice_block %struct_type.x.y.loc8_32 [concrete = constants.%struct_type.x.y] {
// CHECK:STDOUT:       %i32.loc8_19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %.loc8_28: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:       %struct_type.x.y.loc8_32: type = struct_type {.x: %i32, .y: bool} [concrete = constants.%struct_type.x.y]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %struct_type.x.y = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %struct_type.x.y = value_param call_param1
// CHECK:STDOUT:     %.loc8_56: type = splice_block %struct_type.x.y.loc8_56 [concrete = constants.%struct_type.x.y] {
// CHECK:STDOUT:       %i32.loc8_43: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %.loc8_52: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:       %struct_type.x.y.loc8_56: type = struct_type {.x: %i32, .y: bool} [concrete = constants.%struct_type.x.y]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %struct_type.x.y = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Same(%a.param: %struct_type.x.y, %b.param: %struct_type.x.y) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %struct_type.x.y = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %struct_type.x.y = name_ref b, %b
// CHECK:STDOUT:   %.loc5_12.1: Core.Form = init_form bool [concrete = constants.%.f34]
// CHECK:STDOUT:   %.loc5_12.2: Core.Form = init_form bool [concrete = constants.%.f34]
// CHECK:STDOUT:   %impl.elem0: %.e07 = impl_witness_access constants.%custom_witness.968, element0 [concrete = constants.%EqWith.WithSelf.Equal.f06]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.call: init bool = call %bound_method(%a.ref, %b.ref)
// CHECK:STDOUT:   return %EqWith.WithSelf.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @EqWith.WithSelf.Equal.loc5(%self.param: %struct_type.x.y, %_.param: %struct_type.x.y) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc5_12.1: %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %.loc5_12.2: %i32 = struct_access %_.param, element0
// CHECK:STDOUT:   %impl.elem0.loc5_12.1: %.431 = impl_witness_access constants.%EqWith.impl_witness.027, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.3a6]
// CHECK:STDOUT:   %bound_method.loc5_12.1: <bound method> = bound_method %.loc5_12.1, %impl.elem0.loc5_12.1
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0.loc5_12.1, @Int.as.EqWith.impl.Equal.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.ae2]
// CHECK:STDOUT:   %bound_method.loc5_12.2: <bound method> = bound_method %.loc5_12.1, %specific_fn
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc5_12.2(%.loc5_12.1, %.loc5_12.2)
// CHECK:STDOUT:   %.loc5_12.3: bool = value_of_initializer %Int.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc5_12.4: bool = converted %Int.as.EqWith.impl.Equal.call, %.loc5_12.3
// CHECK:STDOUT:   if %.loc5_12.4 br !.loc5_12.1 else br !.loc5_12.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc5_12.2:
// CHECK:STDOUT:   %false.loc5_12.1: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   %impl.elem0.loc5_12.2: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc5_12.3: <bound method> = bound_method constants.%false, %impl.elem0.loc5_12.2 [concrete = constants.%bool.as.Copy.impl.Op.bound.69d]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call.loc5_12.1: init bool = call %bound_method.loc5_12.3(constants.%false) [concrete = constants.%false]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call.loc5_12.1
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc5_12.1:
// CHECK:STDOUT:   %.loc5_12.5: bool = struct_access %self.param, element1
// CHECK:STDOUT:   %.loc5_12.6: bool = struct_access %_.param, element1
// CHECK:STDOUT:   %impl.elem0.loc5_12.3: %.bd3 = impl_witness_access constants.%EqWith.impl_witness.da9, element0 [concrete = constants.%bool.as.EqWith.impl.Equal]
// CHECK:STDOUT:   %bound_method.loc5_12.4: <bound method> = bound_method %.loc5_12.5, %impl.elem0.loc5_12.3
// CHECK:STDOUT:   %bool.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc5_12.4(%.loc5_12.5, %.loc5_12.6)
// CHECK:STDOUT:   %.loc5_12.7: bool = value_of_initializer %bool.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc5_12.8: bool = converted %bool.as.EqWith.impl.Equal.call, %.loc5_12.7
// CHECK:STDOUT:   if %.loc5_12.8 br !.loc5_12.3 else br !.loc5_12.4
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc5_12.4:
// CHECK:STDOUT:   %false.loc5_12.2: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   %impl.elem0.loc5_12.4: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc5_12.5: <bound method> = bound_method constants.%false, %impl.elem0.loc5_12.4 [concrete = constants.%bool.as.Copy.impl.Op.bound.69d]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call.loc5_12.2: init bool = call %bound_method.loc5_12.5(constants.%false) [concrete = constants.%false]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call.loc5_12.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc5_12.3:
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %impl.elem0.loc5_12.5: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc5_12.6: <bound method> = bound_method constants.%true, %impl.elem0.loc5_12.5 [concrete = constants.%bool.as.Copy.impl.Op.bound.139]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call.loc5_12.3: init bool = call %bound_method.loc5_12.6(constants.%true) [concrete = constants.%true]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call.loc5_12.3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @EqWith.WithSelf.NotEqual.loc5(%self.param: %struct_type.x.y, %_.param: %struct_type.x.y) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc5_12.1: %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %.loc5_12.2: %i32 = struct_access %_.param, element0
// CHECK:STDOUT:   %impl.elem1.loc5_12.1: %.a4b = impl_witness_access constants.%EqWith.impl_witness.027, element1 [concrete = constants.%Int.as.EqWith.impl.NotEqual.fe7]
// CHECK:STDOUT:   %bound_method.loc5_12.1: <bound method> = bound_method %.loc5_12.1, %impl.elem1.loc5_12.1
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem1.loc5_12.1, @Int.as.EqWith.impl.NotEqual.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.NotEqual.specific_fn.4f4]
// CHECK:STDOUT:   %bound_method.loc5_12.2: <bound method> = bound_method %.loc5_12.1, %specific_fn
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.call: init bool = call %bound_method.loc5_12.2(%.loc5_12.1, %.loc5_12.2)
// CHECK:STDOUT:   %.loc5_12.3: bool = value_of_initializer %Int.as.EqWith.impl.NotEqual.call
// CHECK:STDOUT:   %.loc5_12.4: bool = converted %Int.as.EqWith.impl.NotEqual.call, %.loc5_12.3
// CHECK:STDOUT:   if %.loc5_12.4 br !.loc5_12.1 else br !.loc5_12.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc5_12.1:
// CHECK:STDOUT:   %true.loc5_12.1: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %impl.elem0.loc5_12.1: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc5_12.3: <bound method> = bound_method constants.%true, %impl.elem0.loc5_12.1 [concrete = constants.%bool.as.Copy.impl.Op.bound.139]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call.loc5_12.1: init bool = call %bound_method.loc5_12.3(constants.%true) [concrete = constants.%true]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call.loc5_12.1
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc5_12.2:
// CHECK:STDOUT:   %.loc5_12.5: bool = struct_access %self.param, element1
// CHECK:STDOUT:   %.loc5_12.6: bool = struct_access %_.param, element1
// CHECK:STDOUT:   %impl.elem1.loc5_12.2: %.9ec = impl_witness_access constants.%EqWith.impl_witness.da9, element1 [concrete = constants.%bool.as.EqWith.impl.NotEqual]
// CHECK:STDOUT:   %bound_method.loc5_12.4: <bound method> = bound_method %.loc5_12.5, %impl.elem1.loc5_12.2
// CHECK:STDOUT:   %bool.as.EqWith.impl.NotEqual.call: init bool = call %bound_method.loc5_12.4(%.loc5_12.5, %.loc5_12.6)
// CHECK:STDOUT:   %.loc5_12.7: bool = value_of_initializer %bool.as.EqWith.impl.NotEqual.call
// CHECK:STDOUT:   %.loc5_12.8: bool = converted %bool.as.EqWith.impl.NotEqual.call, %.loc5_12.7
// CHECK:STDOUT:   if %.loc5_12.8 br !.loc5_12.3 else br !.loc5_12.4
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc5_12.3:
// CHECK:STDOUT:   %true.loc5_12.2: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %impl.elem0.loc5_12.2: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc5_12.5: <bound method> = bound_method constants.%true, %impl.elem0.loc5_12.2 [concrete = constants.%bool.as.Copy.impl.Op.bound.139]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call.loc5_12.2: init bool = call %bound_method.loc5_12.5(constants.%true) [concrete = constants.%true]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call.loc5_12.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc5_12.4:
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   %impl.elem0.loc5_12.3: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc5_12.6: <bound method> = bound_method constants.%false, %impl.elem0.loc5_12.3 [concrete = constants.%bool.as.Copy.impl.Op.bound.69d]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call.loc5_12.3: init bool = call %bound_method.loc5_12.6(constants.%false) [concrete = constants.%false]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call.loc5_12.3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Differ(%a.param: %struct_type.x.y, %b.param: %struct_type.x.y) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %struct_type.x.y = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %struct_type.x.y = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1: %.e8b = impl_witness_access constants.%custom_witness.968, element1 [concrete = constants.%EqWith.WithSelf.NotEqual.bef]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.call: init bool = call %bound_method(%a.ref, %b.ref)
// CHECK:STDOUT:   return %EqWith.WithSelf.NotEqual.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- with_literal.carbon = $with_literal
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %struct_type.x.y.d8c: type = struct_type {.x: %i32, .y: %i32} [concrete]
// CHECK:STDOUT:   %pattern_type.0d2: type = pattern_type %struct_type.x.y.d8c [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.0d2 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.0d2 = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %WithLiteral.type: type = fn_type @WithLiteral [concrete]
// CHECK:STDOUT:   %WithLiteral: %WithLiteral.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %struct_type.x.y.4cf: type = struct_type {.x: Core.IntLiteral, .y: Core.IntLiteral} [concrete]
// CHECK:STDOUT:   %struct.b68: %struct_type.x.y.4cf = struct_value (%int_2.ecc, %int_3.1ba) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.7df: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.345: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.09c: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT:   %struct.2ea: %struct_type.x.y.d8c = struct_value (%int_2.2e0, %int_3.9f3) [concrete]
// CHECK:STDOUT:   %EqWith.type.5ee: type = facet_type <@EqWith, @EqWith(%struct_type.x.y.d8c)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.185: type = fn_type @Int.as.EqWith.impl.NotEqual.1, @Int.as.EqWith.impl.da0(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.66d: %Int.as.EqWith.impl.NotEqual.type.185 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.777: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.da0(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.7d0: %Int.as.EqWith.impl.Equal.type.777 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.type.4ba: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.027: <witness> = impl_witness imports.%EqWith.impl_witness_table.6ce, @Int.as.EqWith.impl.da0(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.4ca: type = fn_type @EqWith.WithSelf.Equal.loc7 [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.f06: %EqWith.WithSelf.Equal.type.4ca = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.facet.210: %EqWith.type.4ba = facet_value %i32, (%EqWith.impl_witness.027) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.3d9: type = fn_type @EqWith.WithSelf.Equal.1, @EqWith.WithSelf(%i32, %EqWith.facet.210) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.0f6: type = fn_type @EqWith.WithSelf.NotEqual.1, @EqWith.WithSelf(%i32, %EqWith.facet.210) [concrete]
// CHECK:STDOUT:   %.431: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.3d9, %EqWith.facet.210 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.95a: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.da0(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.3a6: %Int.as.EqWith.impl.Equal.type.95a = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.1b5: type = fn_type @Int.as.EqWith.impl.NotEqual.1, @Int.as.EqWith.impl.da0(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.fe7: %Int.as.EqWith.impl.NotEqual.type.1b5 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.ae2: <specific function> = specific_function %Int.as.EqWith.impl.Equal.3a6, @Int.as.EqWith.impl.Equal.1(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.d17: <witness> = impl_witness imports.%Copy.impl_witness_table.99c [concrete]
// CHECK:STDOUT:   %Copy.facet.ed3: %Copy.type = facet_value bool, (%Copy.impl_witness.d17) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.8ad: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.ed3) [concrete]
// CHECK:STDOUT:   %.690: type = fn_type_with_self_type %Copy.WithSelf.Op.type.8ad, %Copy.facet.ed3 [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.bound.69d: <bound method> = bound_method %false, %bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.bound.139: <bound method> = bound_method %true, %bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.b06: type = fn_type @EqWith.WithSelf.NotEqual.loc7 [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.bef: %EqWith.WithSelf.NotEqual.type.b06 = struct_value () [concrete]
// CHECK:STDOUT:   %.a4b: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.0f6, %EqWith.facet.210 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.specific_fn.4f4: <specific function> = specific_function %Int.as.EqWith.impl.NotEqual.fe7, @Int.as.EqWith.impl.NotEqual.1(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %custom_witness.00b: <witness> = custom_witness (%EqWith.WithSelf.Equal.f06, %EqWith.WithSelf.NotEqual.bef), @EqWith, @EqWith(%struct_type.x.y.d8c) [concrete]
// CHECK:STDOUT:   %EqWith.facet.b99: %EqWith.type.5ee = facet_value %struct_type.x.y.d8c, (%custom_witness.00b) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.e7a: type = fn_type @EqWith.WithSelf.Equal.1, @EqWith.WithSelf(%struct_type.x.y.d8c, %EqWith.facet.b99) [concrete]
// CHECK:STDOUT:   %.11d: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.e7a, %EqWith.facet.b99 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.760: @Int.as.EqWith.impl.da0.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.777) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.da0.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.7d0)]
// CHECK:STDOUT:   %Core.import_ref.eb4: @Int.as.EqWith.impl.da0.%Int.as.EqWith.impl.NotEqual.type (%Int.as.EqWith.impl.NotEqual.type.185) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.da0.%Int.as.EqWith.impl.NotEqual (constants.%Int.as.EqWith.impl.NotEqual.66d)]
// CHECK:STDOUT:   %EqWith.impl_witness_table.6ce = impl_witness_table (%Core.import_ref.760, %Core.import_ref.eb4), @Int.as.EqWith.impl.da0 [concrete]
// CHECK:STDOUT:   %Core.import_ref.613: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.99c = impl_witness_table (%Core.import_ref.613), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %WithLiteral.decl: %WithLiteral.type = fn_decl @WithLiteral [concrete = constants.%WithLiteral] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.0d2 = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.0d2 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc6_42.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc6_42.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc6_42.2: Core.Form = init_form %.loc6_42.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %p.param: %struct_type.x.y.d8c = value_param call_param0
// CHECK:STDOUT:     %.loc6_36: type = splice_block %struct_type.x.y [concrete = constants.%struct_type.x.y.d8c] {
// CHECK:STDOUT:       %i32.loc6_24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %i32.loc6_33: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %struct_type.x.y: type = struct_type {.x: %i32, .y: %i32} [concrete = constants.%struct_type.x.y.d8c]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %struct_type.x.y.d8c = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param1
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @WithLiteral(%p.param: %struct_type.x.y.d8c) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %struct_type.x.y.d8c = name_ref p, %p
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %.loc7_30.1: %struct_type.x.y.4cf = struct_literal (%int_2, %int_3) [concrete = constants.%struct.b68]
// CHECK:STDOUT:   %impl.elem0.loc7_30.1: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc7_30.1: <bound method> = bound_method %int_2, %impl.elem0.loc7_30.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f]
// CHECK:STDOUT:   %specific_fn.loc7_30.1: <specific function> = specific_function %impl.elem0.loc7_30.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_30.2: <bound method> = bound_method %int_2, %specific_fn.loc7_30.1 [concrete = constants.%bound_method.7df]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc7_30.1: init %i32 = call %bound_method.loc7_30.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc7_30.2: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc7_30.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc7_30.3: %i32 = converted %int_2, %.loc7_30.2 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %impl.elem0.loc7_30.2: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc7_30.3: <bound method> = bound_method %int_3, %impl.elem0.loc7_30.2 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.345]
// CHECK:STDOUT:   %specific_fn.loc7_30.2: <specific function> = specific_function %impl.elem0.loc7_30.2, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_30.4: <bound method> = bound_method %int_3, %specific_fn.loc7_30.2 [concrete = constants.%bound_method.09c]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc7_30.2: init %i32 = call %bound_method.loc7_30.4(%int_3) [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc7_30.4: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc7_30.2 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc7_30.5: %i32 = converted %int_3, %.loc7_30.4 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %struct: %struct_type.x.y.d8c = struct_value (%.loc7_30.3, %.loc7_30.5) [concrete = constants.%struct.2ea]
// CHECK:STDOUT:   %.loc7_12.1: %struct_type.x.y.d8c = converted %.loc7_30.1, %struct [concrete = constants.%struct.2ea]
// CHECK:STDOUT:   %.loc7_12.2: Core.Form = init_form bool [concrete = constants.%.f34]
// CHECK:STDOUT:   %.loc7_12.3: Core.Form = init_form bool [concrete = constants.%.f34]
// CHECK:STDOUT:   %impl.elem0.loc7_12: %.11d = impl_witness_access constants.%custom_witness.00b, element0 [concrete = constants.%EqWith.WithSelf.Equal.f06]
// CHECK:STDOUT:   %bound_method.loc7_12: <bound method> = bound_method %p.ref, %impl.elem0.loc7_12
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.call: init bool = call %bound_method.loc7_12(%p.ref, %.loc7_12.1)
// CHECK:STDOUT:   return %EqWith.WithSelf.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @EqWith.WithSelf.Equal.loc7(%self.param: %struct_type.x.y.d8c, %_.param: %struct_type.x.y.d8c) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc7_12.1: %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %.loc7_12.2: %i32 = struct_access %_.param, element0
// CHECK:STDOUT:   %impl.elem0.loc7_12.1: %.431 = impl_witness_access constants.%EqWith.impl_witness.027, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.3a6]
// CHECK:STDOUT:   %bound_method.loc7_12.1: <bound method> = bound_method %.loc7_12.1, %impl.elem0.loc7_12.1
// CHECK:STDOUT:   %specific_fn.loc7_12.1: <specific function> = specific_function %impl.elem0.loc7_12.1, @Int.as.EqWith.impl.Equal.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.ae2]
// CHECK:STDOUT:   %bound_method.loc7_12.2: <bound method> = bound_method %.loc7_12.1, %specific_fn.loc7_12.1
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call.loc7_12.1: init bool = call %bound_method.loc7_12.2(%.loc7_12.1, %.loc7_12.2)
// CHECK:STDOUT:   %.loc7_12.3: bool = value_of_initializer %Int.as.EqWith.impl.Equal.call.loc7_12.1
// CHECK:STDOUT:   %.loc7_12.4: bool = converted %Int.as.EqWith.impl.Equal.call.loc7_12.1, %.loc7_12.3
// CHECK:STDOUT:   if %.loc7_12.4 br !.loc7_12.1 else br !.loc7_12.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc7_12.2:
// CHECK:STDOUT:   %false.loc7_12.1: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   %impl.elem0.loc7_12.2: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc7_12.3: <bound method> = bound_method constants.%false, %impl.elem0.loc7_12.2 [concrete = constants.%bool.as.Copy.impl.Op.bound.69d]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call.loc7_12.1: init bool = call %bound_method.loc7_12.3(constants.%false) [concrete = constants.%false]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call.loc7_12.1
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc7_12.1:
// CHECK:STDOUT:   %.loc7_12.5: %i32 = struct_access %self.param, element1
// CHECK:STDOUT:   %.loc7_12.6: %i32 = struct_access %_.param, element1
// CHECK:STDOUT:   %impl.elem0.loc7_12.3: %.431 = impl_witness_access constants.%EqWith.impl_witness.027, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.3a6]
// CHECK:STDOUT:   %bound_method.loc7_12.4: <bound method> = bound_method %.loc7_12.5, %impl.elem0.loc7_12.3
// CHECK:STDOUT:   %specific_fn.loc7_12.2: <specific function> = specific_function %impl.elem0.loc7_12.3, @Int.as.EqWith.impl.Equal.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.ae2]
// CHECK:STDOUT:   %bound_method.loc7_12.5: <bound method> = bound_method %.loc7_12.5, %specific_fn.loc7_12.2
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call.loc7_12.2: init bool = call %bound_method.loc7_12.5(%.loc7_12.5, %.loc7_12.6)
// CHECK:STDOUT:   %.loc7_12.7: bool = value_of_initializer %Int.as.EqWith.impl.Equal.call.loc7_12.2
// CHECK:STDOUT:   %.loc7_12.8: bool = converted %Int.as.EqWith.impl.Equal.call.loc7_12.2, %.loc7_12.7
// CHECK:STDOUT:   if %.loc7_12.8 br !.loc7_12.3 else br !.loc7_12.4
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc7_12.4:
// CHECK:STDOUT:   %false.loc7_12.2: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   %impl.elem0.loc7_12.4: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc7_12.6: <bound method> = bound_method constants.%false, %impl.elem0.loc7_12.4 [concrete = constants.%bool.as.Copy.impl.Op.bound.69d]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call.loc7_12.2: init bool = call %bound_method.loc7_12.6(constants.%false) [concrete = constants.%false]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call.loc7_12.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc7_12.3:
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %impl.elem0.loc7_12.5: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc7_12.7: <bound method> = bound_method constants.%true, %impl.elem0.loc7_12.5 [concrete = constants.%bool.as.Copy.impl.Op.bound.139]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call.loc7_12.3: init bool = call %bound_method.loc7_12.7(constants.%true) [concrete = constants.%true]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call.loc7_12.3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @EqWith.WithSelf.NotEqual.loc7(%self.param: %struct_type.x.y.d8c, %_.param: %struct_type.x.y.d8c) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc7_12.1: %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %.loc7_12.2: %i32 = struct_access %_.param, element0
// CHECK:STDOUT:   %impl.elem1.loc7_12.1: %.a4b = impl_witness_access constants.%EqWith.impl_witness.027, element1 [concrete = constants.%Int.as.EqWith.impl.NotEqual.fe7]
// CHECK:STDOUT:   %bound_method.loc7_12.1: <bound method> = bound_method %.loc7_12.1, %impl.elem1.loc7_12.1
// CHECK:STDOUT:   %specific_fn.loc7_12.1: <specific function> = specific_function %impl.elem1.loc7_12.1, @Int.as.EqWith.impl.NotEqual.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.NotEqual.specific_fn.4f4]
// CHECK:STDOUT:   %bound_method.loc7_12.2: <bound method> = bound_method %.loc7_12.1, %specific_fn.loc7_12.1
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.call.loc7_12.1: init bool = call %bound_method.loc7_12.2(%.loc7_12.1, %.loc7_12.2)
// CHECK:STDOUT:   %.loc7_12.3: bool = value_of_initializer %Int.as.EqWith.impl.NotEqual.call.loc7_12.1
// CHECK:STDOUT:   %.loc7_12.4: bool = converted %Int.as.EqWith.impl.NotEqual.call.loc7_12.1, %.loc7_12.3
// CHECK:STDOUT:   if %.loc7_12.4 br !.loc7_12.1 else br !.loc7_12.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc7_12.1:
// CHECK:STDOUT:   %true.loc7_12.1: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %impl.elem0.loc7_12.1: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc7_12.3: <bound method> = bound_method constants.%true, %impl.elem0.loc7_12.1 [concrete = constants.%bool.as.Copy.impl.Op.bound.139]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call.loc7_12.1: init bool = call %bound_method.loc7_12.3(constants.%true) [concrete = constants.%true]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call.loc7_12.1
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc7_12.2:
// CHECK:STDOUT:   %.loc7_12.5: %i32 = struct_access %self.param, element1
// CHECK:STDOUT:   %.loc7_12.6: %i32 = struct_access %_.param, element1
// CHECK:STDOUT:   %impl.elem1.loc7_12.2: %.a4b = impl_witness_access constants.%EqWith.impl_witness.027, element1 [concrete = constants.%Int.as.EqWith.impl.NotEqual.fe7]
// CHECK:STDOUT:   %bound_method.loc7_12.4: <bound method> = bound_method %.loc7_12.5, %impl.elem1.loc7_12.2
// CHECK:STDOUT:   %specific_fn.loc7_12.2: <specific function> = specific_function %impl.elem1.loc7_12.2, @Int.as.EqWith.impl.NotEqual.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.NotEqual.specific_fn.4f4]
// CHECK:STDOUT:   %bound_method.loc7_12.5: <bound method> = bound_method %.loc7_12.5, %specific_fn.loc7_12.2
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.call.loc7_12.2: init bool = call %bound_method.loc7_12.5(%.loc7_12.5, %.loc7_12.6)
// CHECK:STDOUT:   %.loc7_12.7: bool = value_of_initializer %Int.as.EqWith.impl.NotEqual.call.loc7_12.2
// CHECK:STDOUT:   %.loc7_12.8: bool = converted %Int.as.EqWith.impl.NotEqual.call.loc7_12.2, %.loc7_12.7
// CHECK:STDOUT:   if %.loc7_12.8 br !.loc7_12.3 else br !.loc7_12.4
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc7_12.3:
// CHECK:STDOUT:   %true.loc7_12.2: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %impl.elem0.loc7_12.2: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc7_12.6: <bound method> = bound_method constants.%true, %impl.elem0.loc7_12.2 [concrete = constants.%bool.as.Copy.impl.Op.bound.139]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call.loc7_12.2: init bool = call %bound_method.loc7_12.6(constants.%true) [concrete = constants.%true]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call.loc7_12.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc7_12.4:
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   %impl.elem0.loc7_12.3: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc7_12.7: <bound method> = bound_method constants.%false, %impl.elem0.loc7_12.3 [concrete = constants.%bool.as.Copy.impl.Op.bound.69d]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call.loc7_12.3: init bool = call %bound_method.loc7_12.7(constants.%false) [concrete = constants.%false]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call.loc7_12.3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- user_impl.carbon = $user_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %ptr.6b6: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %struct_type.c: type = struct_type {.c: %ptr.6b6} [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %EqWith.type.5a2: type = facet_type <@EqWith, @EqWith(%struct_type.c)> [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.540: <witness> = impl_witness @struct_type.c.as.EqWith.impl.%EqWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.815: type = pattern_type %struct_type.c [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt, bool [concrete]
// CHECK:STDOUT:   %struct_type.c.as.EqWith.impl.Equal.type: type = fn_type @struct_type.c.as.EqWith.impl.Equal [concrete]
// CHECK:STDOUT:   %struct_type.c.as.EqWith.impl.Equal: %struct_type.c.as.EqWith.impl.Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.facet.e85: %EqWith.type.5a2 = facet_value %struct_type.c, (%EqWith.impl_witness.540) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.2e2: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%struct_type.c, %EqWith.facet.e85) [concrete]
// CHECK:STDOUT:   %a.param_patt: %pattern_type.815 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.c65: %pattern_type.815 = wrapper_binding_pattern a, %a.param_patt [concrete]
// CHECK:STDOUT:   %b.param_patt: %pattern_type.815 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.ee2: %pattern_type.815 = wrapper_binding_pattern b, %b.param_patt [concrete]
// CHECK:STDOUT:   %UsesImpl.type: type = fn_type @UsesImpl [concrete]
// CHECK:STDOUT:   %UsesImpl: %UsesImpl.type = struct_value () [concrete]
// CHECK:STDOUT:   %.109: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.2e2, %EqWith.facet.e85 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %UsesImpl.decl: %UsesImpl.type = fn_decl @UsesImpl [concrete = constants.%UsesImpl] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.815 = value_param_pattern [concrete = constants.%a.param_patt]
// CHECK:STDOUT:     %a.patt: %pattern_type.815 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.c65]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.815 = value_param_pattern [concrete = constants.%b.param_patt]
// CHECK:STDOUT:     %b.patt: %pattern_type.815 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.ee2]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc12_42.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc12_42.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc12_42.2: Core.Form = init_form %.loc12_42.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %struct_type.c = value_param call_param0
// CHECK:STDOUT:     %.loc12_23: type = splice_block %struct_type.c.loc12_23 [concrete = constants.%struct_type.c] {
// CHECK:STDOUT:       %C.ref.loc12_21: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc12_22: type = ptr_type %C.ref.loc12_21 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:       %struct_type.c.loc12_23: type = struct_type {.c: %ptr.6b6} [concrete = constants.%struct_type.c]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %struct_type.c = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %struct_type.c = value_param call_param1
// CHECK:STDOUT:     %.loc12_36: type = splice_block %struct_type.c.loc12_36 [concrete = constants.%struct_type.c] {
// CHECK:STDOUT:       %C.ref.loc12_34: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc12_35: type = ptr_type %C.ref.loc12_34 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:       %struct_type.c.loc12_36: type = struct_type {.c: %ptr.6b6} [concrete = constants.%struct_type.c]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %struct_type.c = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @UsesImpl(%a.param: %struct_type.c, %b.param: %struct_type.c) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %struct_type.c = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %struct_type.c = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.109 = impl_witness_access constants.%EqWith.impl_witness.540, element0 [concrete = constants.%struct_type.c.as.EqWith.impl.Equal]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %struct_type.c.as.EqWith.impl.Equal.call: init bool = call %bound_method(%a.ref, %b.ref)
// CHECK:STDOUT:   return %struct_type.c.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
