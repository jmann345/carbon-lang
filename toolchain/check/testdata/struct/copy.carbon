// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/struct/copy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/struct/copy.carbon

// A struct type implements `Core.Copy` when the type of each of its fields
// does (docs/design/classes.md, "Operations performed field-wise"). The
// witness's `Copy.Op` returns `self`, which copies field by field.

// --- concrete.carbon
library "[[@TEST_NAME]]";

fn Dup[T: Core.Copy](x: T) -> T { return x; }

//@dump-sem-ir-begin
fn Call(s: {.a: i32, .b: bool}) -> {.a: i32, .b: bool} {
  return Dup(s);
}
//@dump-sem-ir-end

// --- symbolic.carbon
library "[[@TEST_NAME]]";

fn Dup[T: Core.Copy](x: T) -> T { return x; }

//@dump-sem-ir-begin
fn Wrap[T: Core.Copy](x: T) -> {.a: T, .k: i32} {
  let s: {.a: T, .k: i32} = {.a = x, .k = 1};
  return Dup(s);
}

fn CallWrap() -> {.a: bool, .k: i32} {
  return Wrap(true);
}
//@dump-sem-ir-end

// --- empty.carbon
library "[[@TEST_NAME]]";

fn Dup[T: Core.Copy](x: T) -> T { return x; }

fn CallEmpty() -> {} {
  return Dup({});
}

// --- user_impl.carbon
library "[[@TEST_NAME]]";

// A user's `impl` for one struct type is more specific than the field-wise
// copy, so it is used in its place (docs/design/generics/details.md, "Lookup
// resolution and specialization").
class C {}

impl {.c: C*} as Core.Copy {
  fn Op(self) -> {.c: C*} { return {.c = self.c}; }
}

fn Dup[T: Core.Copy](x: T) -> T { return x; }

//@dump-sem-ir-begin
fn UsesImpl(s: {.c: C*}) -> {.c: C*} {
  return Dup(s);
}
//@dump-sem-ir-end

// --- nested_user_impl.carbon
library "[[@TEST_NAME]]";

// A field of struct or tuple type is copied by that type's own `Core.Copy`, so
// a user's `impl` for the field's type is used for the field.
class C {}

impl {.c: C*} as Core.Copy {
  fn Op(self) -> {.c: C*} { return {.c = self.c}; }
}

impl (C*,) as Core.Copy {
  fn Op(self) -> (C*,) { return (self.0,); }
}

fn Dup[T: Core.Copy](x: T) -> T { return x; }

//@dump-sem-ir-begin
fn Nested(s: {.o: {.c: C*}, .t: (C*,)}) -> {.o: {.c: C*}, .t: (C*,)} {
  return Dup(s);
}
//@dump-sem-ir-end

// --- init_from_value_user_impl.carbon
library "[[@TEST_NAME]]";

// A variable that starts from a value of a struct type with its own `impl` of
// `Core.Copy` is copied by that impl, not field by field.
class C {}

impl {.c: C*} as Core.Copy {
  fn Op(self) -> {.c: C*} { return {.c = self.c}; }
}

//@dump-sem-ir-begin
fn InitFromValue(s: {.c: C*}) -> C* {
  var t: {.c: C*} = s;
  return t.c;
}
//@dump-sem-ir-end

// --- generic_init_from_value_user_impl.carbon
library "[[@TEST_NAME]]";

// In a generic function, `t` is initialized by a call of `Core.Copy.Op`, whose
// `impl` is chosen for each specific: the one below for `{.a: C, .g: Tag}`,
// and the field-wise copy for a struct type that it doesn't match.
class Tag {}

impl Tag as Core.Copy {
  fn Op(unused self) -> Tag { return {}; }
}

impl forall [T: Core.Copy] {.a: T, .g: Tag} as Core.Copy {
  fn Op(self) -> {.a: T, .g: Tag} { return {.a = self.a, .g = {}}; }
}

//@dump-sem-ir-begin
fn G[T: Core.Copy & Core.Destroy](s: {.a: T, .g: Tag}) {
  var unused t: {.a: T, .g: Tag} = s;
}
//@dump-sem-ir-end

// --- todo_user_impl_after_value_copy.carbon
library "[[@TEST_NAME]]";

// TODO: `Early` copies `{.c: C*}` field by field, and the `impl` declared
// after it would change that copy, so the `impl` should be diagnosed as in
// `fail_user_impl_after_use`. When the program declares no earlier `impl` of
// `Core.Copy` for a struct type, the copy does no impl lookup and nothing is
// diagnosed, while `Late` uses the `impl`.
class C {}

fn Early(s: {.c: C*}) -> C* {
  var t: {.c: C*} = s;
  return t.c;
}

impl {.c: C*} as Core.Copy {
  fn Op(self) -> {.c: C*} { return {.c = self.c}; }
}

fn Late(s: {.c: C*}) -> C* {
  var t: {.c: C*} = s;
  return t.c;
}

// --- todo_user_impl_after_generic_use.carbon
library "[[@TEST_NAME]]";

// TODO: `Late` forms the specific `G(i32)`, which copies `{.a: i32, .g: Tag}`
// by the `impl` declared after it, while `Early` copies the same type field by
// field. The `impl` matches a query made before it, so it should be diagnosed
// as in `fail_user_impl_after_use`.
class Tag {}

impl Tag as Core.Copy {
  fn Op(unused self) -> Tag { return {}; }
}

fn G[T: Core.Copy & Core.Destroy](s: {.a: T, .g: Tag}) {
  var unused t: {.a: T, .g: Tag} = s;
}

fn Early(s: {.a: i32, .g: Tag}) {
  var unused t: {.a: i32, .g: Tag} = s;
}

fn Late(s: {.a: i32, .g: Tag}) { G(s); }

impl forall [T: Core.Copy] {.a: T, .g: Tag} as Core.Copy {
  fn Op(self) -> {.a: T, .g: Tag} { return {.a = self.a, .g = {}}; }
}

// --- fail_user_impl_after_use.carbon
library "[[@TEST_NAME]]";

// This copy uses the field-wise copy. The `impl` below would change that
// result, so it is diagnosed.
class C {}

fn Dup[T: Core.Copy](x: T) -> T { return x; }

// CHECK:STDERR:        ╭─┤ fail_user_impl_after_use.carbon:[[@LINE+15]]:62
// CHECK:STDERR: ->     │ fn Early(s: {.k: i32, .c: C*}) -> {.k: i32, .c: C*} { return Dup(s); }
// CHECK:STDERR:        ·                                                              ━━━┳━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: found `impl` that would change the result of an earlier use of
// CHECK:STDERR:        · ┃        `{.k: i32, .c: C*} as Copy`, which used the language's own
// CHECK:STDERR:        · ┃        implementation
// CHECK:STDERR:        · ┃        [PoisonedImplLookupFallbackResult]
// CHECK:STDERR:        │
// CHECK:STDERR:        │ impl {.k: i32, .c: C*} as Core.Copy {
// CHECK:STDERR:        · ──────────────┬──────────────────────
// CHECK:STDERR:        ·               ╰──┤ the use would select the `impl` here but it was not found yet
// CHECK:STDERR:        ·                  │ [PoisonedImplLookupFallbackResultNoteBadImpl]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Early(s: {.k: i32, .c: C*}) -> {.k: i32, .c: C*} { return Dup(s); }

impl {.k: i32, .c: C*} as Core.Copy {
  fn Op(self) -> {.k: i32, .c: C*} { return {.k = 0, .c = self.c}; }
}

// --- fail_field_not_copyable.carbon
library "[[@TEST_NAME]]";

class NoCopy {}

fn Dup[T: Core.Copy](x: T) -> T { return x; }

fn F(s: {.n: NoCopy, .k: i32}) {
  // CHECK:STDERR:        ╭─┤ fail_field_not_copyable.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn Dup[T: Core.Copy](x: T) -> T { return x; }
  // CHECK:STDERR:        ·    ─┬─
  // CHECK:STDERR:        ·     ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·        │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Dup(s);
  // CHECK:STDERR:        ·   ┳━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `{.n: NoCopy, .k: i32}` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Copy`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Dup(s);
}

// CHECK:STDOUT: --- concrete.carbon = $concrete
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Dup.type: type = fn_type @Dup [concrete]
// CHECK:STDOUT:   %Dup: %Dup.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %struct_type.a.b: type = struct_type {.a: %i32, .b: bool} [concrete]
// CHECK:STDOUT:   %pattern_type.269: type = pattern_type %struct_type.a.b [concrete]
// CHECK:STDOUT:   %s.param_patt: %pattern_type.269 = value_param_pattern [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.269 = wrapper_binding_pattern s, %s.param_patt [concrete]
// CHECK:STDOUT:   %.b6b: Core.Form = init_form %struct_type.a.b [concrete]
// CHECK:STDOUT:   %return.param_patt.93a: %pattern_type.269 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.595: %pattern_type.269 = return_slot_pattern %return.param_patt.93a, %struct_type.a.b [concrete]
// CHECK:STDOUT:   %Call.type: type = fn_type @Call [concrete]
// CHECK:STDOUT:   %Call: %Call.type = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.d17: <witness> = impl_witness imports.%Copy.impl_witness_table.99c [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.2ae: type = fn_type @Copy.WithSelf.Op.loc7 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.5ce: %Copy.WithSelf.Op.type.2ae = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.ed3: %Copy.type = facet_value bool, (%Copy.impl_witness.d17) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.8ad: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.ed3) [concrete]
// CHECK:STDOUT:   %.690: type = fn_type_with_self_type %Copy.WithSelf.Op.type.8ad, %Copy.facet.ed3 [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.579: <witness> = custom_witness (%Copy.WithSelf.Op.5ce), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.4e2: %Copy.type = facet_value %struct_type.a.b, (%custom_witness.579) [concrete]
// CHECK:STDOUT:   %Dup.specific_fn: <specific function> = specific_function %Dup, @Dup(%Copy.facet.4e2) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.613: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.99c = impl_witness_table (%Core.import_ref.613), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Call.decl: %Call.type = fn_decl @Call [concrete = constants.%Call] {
// CHECK:STDOUT:     %s.param_patt: %pattern_type.269 = value_param_pattern [concrete = constants.%s.param_patt]
// CHECK:STDOUT:     %s.patt: %pattern_type.269 = wrapper_binding_pattern s, %s.param_patt [concrete = constants.%s.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.269 = out_param_pattern [concrete = constants.%return.param_patt.93a]
// CHECK:STDOUT:     %return.patt: %pattern_type.269 = return_slot_pattern %return.param_patt, %struct_type.a.b.loc6_54 [concrete = constants.%return.patt.595]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc6_41: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc6_50: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %struct_type.a.b.loc6_54: type = struct_type {.a: %i32, .b: bool} [concrete = constants.%struct_type.a.b]
// CHECK:STDOUT:     %.loc6_54.2: Core.Form = init_form %struct_type.a.b.loc6_54 [concrete = constants.%.b6b]
// CHECK:STDOUT:     %s.param: %struct_type.a.b = value_param call_param0
// CHECK:STDOUT:     %.loc6_30: type = splice_block %struct_type.a.b.loc6_30 [concrete = constants.%struct_type.a.b] {
// CHECK:STDOUT:       %i32.loc6_17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %.loc6_26: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:       %struct_type.a.b.loc6_30: type = struct_type {.a: %i32, .b: bool} [concrete = constants.%struct_type.a.b]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %s: %struct_type.a.b = wrapper_binding s, %s.param
// CHECK:STDOUT:     %return.param: ref %struct_type.a.b = out_param call_param1
// CHECK:STDOUT:     %return: ref %struct_type.a.b = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%s.param: %struct_type.a.b) -> out %return.param: %struct_type.a.b {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Dup.ref: %Dup.type = name_ref Dup, file.%Dup.decl [concrete = constants.%Dup]
// CHECK:STDOUT:   %s.ref: %struct_type.a.b = name_ref s, %s
// CHECK:STDOUT:   %.loc7_15.1: Core.Form = init_form constants.%struct_type.a.b [concrete = constants.%.b6b]
// CHECK:STDOUT:   %Copy.facet.loc7_15.1: %Copy.type = facet_value constants.%struct_type.a.b, (constants.%custom_witness.579) [concrete = constants.%Copy.facet.4e2]
// CHECK:STDOUT:   %.loc7_15.2: %Copy.type = converted constants.%struct_type.a.b, %Copy.facet.loc7_15.1 [concrete = constants.%Copy.facet.4e2]
// CHECK:STDOUT:   %Copy.facet.loc7_15.2: %Copy.type = facet_value constants.%struct_type.a.b, (constants.%custom_witness.579) [concrete = constants.%Copy.facet.4e2]
// CHECK:STDOUT:   %.loc7_15.3: %Copy.type = converted constants.%struct_type.a.b, %Copy.facet.loc7_15.2 [concrete = constants.%Copy.facet.4e2]
// CHECK:STDOUT:   %Dup.specific_fn: <specific function> = specific_function %Dup.ref, @Dup(constants.%Copy.facet.4e2) [concrete = constants.%Dup.specific_fn]
// CHECK:STDOUT:   %.loc6_54.1: ref %struct_type.a.b = splice_block %return.param {}
// CHECK:STDOUT:   %Dup.call: init %struct_type.a.b to %.loc6_54.1 = call %Dup.specific_fn(%s.ref)
// CHECK:STDOUT:   return %Dup.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Copy.WithSelf.Op.loc7(%self.param: %struct_type.a.b) -> out %return.param: %struct_type.a.b {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc7_15.1: %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %impl.elem0.loc7_15.1: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc7_15.1: <bound method> = bound_method %.loc7_15.1, %impl.elem0.loc7_15.1
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0.loc7_15.1, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_15.2: <bound method> = bound_method %.loc7_15.1, %specific_fn
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc7_15.2(%.loc7_15.1)
// CHECK:STDOUT:   %.loc7_15.2: bool = struct_access %self.param, element1
// CHECK:STDOUT:   %impl.elem0.loc7_15.2: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc7_15.3: <bound method> = bound_method %.loc7_15.2, %impl.elem0.loc7_15.2
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call: init bool = call %bound_method.loc7_15.3(%.loc7_15.2)
// CHECK:STDOUT:   %.loc7_15.3: %struct_type.a.b = struct_literal (%Int.as.Copy.impl.Op.call, %bool.as.Copy.impl.Op.call)
// CHECK:STDOUT:   %.loc7_15.4: ref %i32 = struct_access %return.param, element0
// CHECK:STDOUT:   %.loc7_15.5: init %i32 to %.loc7_15.4 = in_place_init %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %.loc7_15.6: ref bool = struct_access %return.param, element1
// CHECK:STDOUT:   %.loc7_15.7: init bool to %.loc7_15.6 = in_place_init %bool.as.Copy.impl.Op.call
// CHECK:STDOUT:   %.loc7_15.8: init %struct_type.a.b to %return.param = struct_init (%.loc7_15.5, %.loc7_15.7)
// CHECK:STDOUT:   %.loc7_15.9: init %struct_type.a.b = converted %.loc7_15.3, %.loc7_15.8
// CHECK:STDOUT:   return %.loc7_15.9 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- symbolic.carbon = $symbolic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %pattern_type.966: type = pattern_type %Copy.type [concrete]
// CHECK:STDOUT:   %T.patt.d0f: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.ceb: %Copy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.501: type = facet_access_type %T.ceb [symbolic]
// CHECK:STDOUT:   %pattern_type.e86ed7.2: type = pattern_type %T.as_type.501 [symbolic]
// CHECK:STDOUT:   %x.param_patt.749: %pattern_type.e86ed7.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.e3b: %pattern_type.e86ed7.2 = wrapper_binding_pattern x, %x.param_patt.749 [symbolic]
// CHECK:STDOUT:   %Dup.type: type = fn_type @Dup [concrete]
// CHECK:STDOUT:   %Dup: %Dup.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.19d: <witness> = require_complete_type %T.as_type.501 [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %struct_type.a.k.090: type = struct_type {.a: %T.as_type.501, .k: %i32} [symbolic]
// CHECK:STDOUT:   %.e27: Core.Form = init_form %struct_type.a.k.090 [symbolic]
// CHECK:STDOUT:   %pattern_type.898: type = pattern_type %struct_type.a.k.090 [symbolic]
// CHECK:STDOUT:   %return.param_patt.da3: %pattern_type.898 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.950: %pattern_type.898 = return_slot_pattern %return.param_patt.da3, %struct_type.a.k.090 [symbolic]
// CHECK:STDOUT:   %Wrap.type: type = fn_type @Wrap [concrete]
// CHECK:STDOUT:   %Wrap: %Wrap.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %require_complete.814: <witness> = require_complete_type %struct_type.a.k.090 [symbolic]
// CHECK:STDOUT:   %s.patt.30e: %pattern_type.898 = value_binding_pattern s [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %struct_type.a.k.c4b: type = struct_type {.a: %T.as_type.501, .k: Core.IntLiteral} [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.c81: <witness> = lookup_impl_witness %struct_type.a.k.090, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.31c: %Copy.type = facet_value %struct_type.a.k.090, (%Copy.lookup_impl_witness.c81) [symbolic]
// CHECK:STDOUT:   %Dup.specific_fn.b8f: <specific function> = specific_function %Dup, @Dup(%Copy.facet.31c) [symbolic]
// CHECK:STDOUT:   %struct_type.a.k.970: type = struct_type {.a: bool, .k: %i32} [concrete]
// CHECK:STDOUT:   %.0c0: Core.Form = init_form %struct_type.a.k.970 [concrete]
// CHECK:STDOUT:   %pattern_type.388: type = pattern_type %struct_type.a.k.970 [concrete]
// CHECK:STDOUT:   %return.param_patt.052: %pattern_type.388 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.93a: %pattern_type.388 = return_slot_pattern %return.param_patt.052, %struct_type.a.k.970 [concrete]
// CHECK:STDOUT:   %CallWrap.type: type = fn_type @CallWrap [concrete]
// CHECK:STDOUT:   %CallWrap: %CallWrap.type = struct_value () [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.d17: <witness> = impl_witness imports.%Copy.impl_witness_table.99c [concrete]
// CHECK:STDOUT:   %Copy.facet.ed3: %Copy.type = facet_value bool, (%Copy.impl_witness.d17) [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %x.param_patt.37d: %pattern_type.831 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.e47: %pattern_type.831 = wrapper_binding_pattern x, %x.param_patt.37d [concrete]
// CHECK:STDOUT:   %Wrap.specific_fn: <specific function> = specific_function %Wrap, @Wrap(%Copy.facet.ed3) [concrete]
// CHECK:STDOUT:   %complete_type.127: <witness> = complete_type_witness bool [concrete]
// CHECK:STDOUT:   %complete_type.844: <witness> = complete_type_witness %struct_type.a.k.970 [concrete]
// CHECK:STDOUT:   %s.patt.d47: %pattern_type.388 = value_binding_pattern s [concrete]
// CHECK:STDOUT:   %struct_type.a.k.50c: type = struct_type {.a: bool, .k: Core.IntLiteral} [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.2ae: type = fn_type @Copy.WithSelf.Op.loc8 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.5ce: %Copy.WithSelf.Op.type.2ae = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.8ad: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.ed3) [concrete]
// CHECK:STDOUT:   %.690: type = fn_type_with_self_type %Copy.WithSelf.Op.type.8ad, %Copy.facet.ed3 [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %custom_witness.579: <witness> = custom_witness (%Copy.WithSelf.Op.5ce), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.ebc: %Copy.type = facet_value %struct_type.a.k.970, (%custom_witness.579) [concrete]
// CHECK:STDOUT:   %Dup.specific_fn.542: <specific function> = specific_function %Dup, @Dup(%Copy.facet.ebc) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.import_ref.613: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.99c = impl_witness_table (%Core.import_ref.613), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Wrap.decl: %Wrap.type = fn_decl @Wrap [concrete = constants.%Wrap] {
// CHECK:STDOUT:     %T.patt.loc6_10.1: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc6_10.2 (constants.%T.patt.d0f)]
// CHECK:STDOUT:     %x.param_patt.loc6_24.1: @Wrap.%pattern_type.loc6_24 (%pattern_type.e86ed7.2) = value_param_pattern [symbolic = %x.param_patt.loc6_24.2 (constants.%x.param_patt.749)]
// CHECK:STDOUT:     %x.patt.loc6_24.1: @Wrap.%pattern_type.loc6_24 (%pattern_type.e86ed7.2) = wrapper_binding_pattern x, %x.param_patt.loc6_24.1 [symbolic = %x.patt.loc6_24.2 (constants.%x.patt.e3b)]
// CHECK:STDOUT:     %return.param_patt.loc6_47.1: @Wrap.%pattern_type.loc6_47 (%pattern_type.898) = out_param_pattern [symbolic = %return.param_patt.loc6_47.2 (constants.%return.param_patt.da3)]
// CHECK:STDOUT:     %return.patt.loc6_29.1: @Wrap.%pattern_type.loc6_47 (%pattern_type.898) = return_slot_pattern %return.param_patt.loc6_47.1, %struct_type.a.k.loc6_47.2 [symbolic = %return.patt.loc6_29.2 (constants.%return.patt.950)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref.loc6_37: %Copy.type = name_ref T, %T.loc6_10.2 [symbolic = %T.loc6_10.1 (constants.%T.ceb)]
// CHECK:STDOUT:     %T.as_type.loc6_37: type = facet_access_type %T.ref.loc6_37 [symbolic = %T.as_type.loc6_26.1 (constants.%T.as_type.501)]
// CHECK:STDOUT:     %.loc6_37: type = converted %T.ref.loc6_37, %T.as_type.loc6_37 [symbolic = %T.as_type.loc6_26.1 (constants.%T.as_type.501)]
// CHECK:STDOUT:     %i32.loc6: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %struct_type.a.k.loc6_47.2: type = struct_type {.a: @Wrap.%T.as_type.loc6_26.1 (%T.as_type.501), .k: %i32} [symbolic = %struct_type.a.k.loc6_47.1 (constants.%struct_type.a.k.090)]
// CHECK:STDOUT:     %.loc6_47.3: Core.Form = init_form %struct_type.a.k.loc6_47.2 [symbolic = %.loc6_47.2 (constants.%.e27)]
// CHECK:STDOUT:     %.loc6_16: type = splice_block %Copy.ref [concrete = constants.%Copy.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc6_10.2: %Copy.type = symbolic_binding T, 0 [symbolic = %T.loc6_10.1 (constants.%T.ceb)]
// CHECK:STDOUT:     %x.param: @Wrap.%T.as_type.loc6_26.1 (%T.as_type.501) = value_param call_param0
// CHECK:STDOUT:     %.loc6_26.1: type = splice_block %.loc6_26.2 [symbolic = %T.as_type.loc6_26.1 (constants.%T.as_type.501)] {
// CHECK:STDOUT:       %T.ref.loc6_26: %Copy.type = name_ref T, %T.loc6_10.2 [symbolic = %T.loc6_10.1 (constants.%T.ceb)]
// CHECK:STDOUT:       %T.as_type.loc6_26.2: type = facet_access_type %T.ref.loc6_26 [symbolic = %T.as_type.loc6_26.1 (constants.%T.as_type.501)]
// CHECK:STDOUT:       %.loc6_26.2: type = converted %T.ref.loc6_26, %T.as_type.loc6_26.2 [symbolic = %T.as_type.loc6_26.1 (constants.%T.as_type.501)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @Wrap.%T.as_type.loc6_26.1 (%T.as_type.501) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref @Wrap.%struct_type.a.k.loc6_47.1 (%struct_type.a.k.090) = out_param call_param1
// CHECK:STDOUT:     %return: ref @Wrap.%struct_type.a.k.loc6_47.1 (%struct_type.a.k.090) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %CallWrap.decl: %CallWrap.type = fn_decl @CallWrap [concrete = constants.%CallWrap] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.388 = out_param_pattern [concrete = constants.%return.param_patt.052]
// CHECK:STDOUT:     %return.patt: %pattern_type.388 = return_slot_pattern %return.param_patt, %struct_type.a.k [concrete = constants.%return.patt.93a]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc11_23: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %struct_type.a.k: type = struct_type {.a: bool, .k: %i32} [concrete = constants.%struct_type.a.k.970]
// CHECK:STDOUT:     %.loc11_36.2: Core.Form = init_form %struct_type.a.k [concrete = constants.%.0c0]
// CHECK:STDOUT:     %return.param: ref %struct_type.a.k.970 = out_param call_param0
// CHECK:STDOUT:     %return: ref %struct_type.a.k.970 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc8: Core.Form = init_form constants.%struct_type.a.k.970 [concrete = constants.%.0c0]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Wrap(%T.loc6_10.2: %Copy.type) {
// CHECK:STDOUT:   %T.patt.loc6_10.2: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc6_10.2 (constants.%T.patt.d0f)]
// CHECK:STDOUT:   %T.loc6_10.1: %Copy.type = symbolic_binding T, 0 [symbolic = %T.loc6_10.1 (constants.%T.ceb)]
// CHECK:STDOUT:   %T.as_type.loc6_26.1: type = facet_access_type %T.loc6_10.1 [symbolic = %T.as_type.loc6_26.1 (constants.%T.as_type.501)]
// CHECK:STDOUT:   %pattern_type.loc6_24: type = pattern_type %T.as_type.loc6_26.1 [symbolic = %pattern_type.loc6_24 (constants.%pattern_type.e86ed7.2)]
// CHECK:STDOUT:   %x.param_patt.loc6_24.2: @Wrap.%pattern_type.loc6_24 (%pattern_type.e86ed7.2) = value_param_pattern [symbolic = %x.param_patt.loc6_24.2 (constants.%x.param_patt.749)]
// CHECK:STDOUT:   %x.patt.loc6_24.2: @Wrap.%pattern_type.loc6_24 (%pattern_type.e86ed7.2) = wrapper_binding_pattern x, %x.param_patt.loc6_24.2 [symbolic = %x.patt.loc6_24.2 (constants.%x.patt.e3b)]
// CHECK:STDOUT:   %struct_type.a.k.loc6_47.1: type = struct_type {.a: @Wrap.%T.as_type.loc6_26.1 (%T.as_type.501), .k: %i32} [symbolic = %struct_type.a.k.loc6_47.1 (constants.%struct_type.a.k.090)]
// CHECK:STDOUT:   %.loc6_47.2: Core.Form = init_form %struct_type.a.k.loc6_47.1 [symbolic = %.loc6_47.2 (constants.%.e27)]
// CHECK:STDOUT:   %pattern_type.loc6_47: type = pattern_type %struct_type.a.k.loc6_47.1 [symbolic = %pattern_type.loc6_47 (constants.%pattern_type.898)]
// CHECK:STDOUT:   %return.param_patt.loc6_47.2: @Wrap.%pattern_type.loc6_47 (%pattern_type.898) = out_param_pattern [symbolic = %return.param_patt.loc6_47.2 (constants.%return.param_patt.da3)]
// CHECK:STDOUT:   %return.patt.loc6_29.2: @Wrap.%pattern_type.loc6_47 (%pattern_type.898) = return_slot_pattern %return.param_patt.loc6_47.2, %struct_type.a.k.loc6_47.1 [symbolic = %return.patt.loc6_29.2 (constants.%return.patt.950)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc6_24: <witness> = require_complete_type %T.as_type.loc6_26.1 [symbolic = %require_complete.loc6_24 (constants.%require_complete.19d)]
// CHECK:STDOUT:   %require_complete.loc6_29: <witness> = require_complete_type %struct_type.a.k.loc6_47.1 [symbolic = %require_complete.loc6_29 (constants.%require_complete.814)]
// CHECK:STDOUT:   %s.patt.loc7_8.2: @Wrap.%pattern_type.loc6_47 (%pattern_type.898) = value_binding_pattern s [symbolic = %s.patt.loc7_8.2 (constants.%s.patt.30e)]
// CHECK:STDOUT:   %struct_type.a.k.loc7_44: type = struct_type {.a: @Wrap.%T.as_type.loc6_26.1 (%T.as_type.501), .k: Core.IntLiteral} [symbolic = %struct_type.a.k.loc7_44 (constants.%struct_type.a.k.c4b)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %struct_type.a.k.loc6_47.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.c81)]
// CHECK:STDOUT:   %Copy.facet.loc8_15.3: %Copy.type = facet_value %struct_type.a.k.loc6_47.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet.loc8_15.3 (constants.%Copy.facet.31c)]
// CHECK:STDOUT:   %Dup.specific_fn.loc8_10.2: <specific function> = specific_function constants.%Dup, @Dup(%Copy.facet.loc8_15.3) [symbolic = %Dup.specific_fn.loc8_10.2 (constants.%Dup.specific_fn.b8f)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @Wrap.%T.as_type.loc6_26.1 (%T.as_type.501)) -> out %return.param: @Wrap.%struct_type.a.k.loc6_47.1 (%struct_type.a.k.090) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: @Wrap.%T.as_type.loc6_26.1 (%T.as_type.501) = name_ref x, %x
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %.loc7_44.1: @Wrap.%struct_type.a.k.loc7_44 (%struct_type.a.k.c4b) = struct_literal (%x.ref, %int_1)
// CHECK:STDOUT:     %impl.elem0: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:     %bound_method.loc7_44.1: <bound method> = bound_method %int_1, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc7_44.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc7_44.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:     %.loc7_44.2: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:     %.loc7_44.3: %i32 = converted %int_1, %.loc7_44.2 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:     %struct: @Wrap.%struct_type.a.k.loc6_47.1 (%struct_type.a.k.090) = struct_value (%x.ref, %.loc7_44.3)
// CHECK:STDOUT:     %.loc7_44.4: @Wrap.%struct_type.a.k.loc6_47.1 (%struct_type.a.k.090) = converted %.loc7_44.1, %struct
// CHECK:STDOUT:     %.loc7_25: type = splice_block %struct_type.a.k.loc7_25 [symbolic = %struct_type.a.k.loc6_47.1 (constants.%struct_type.a.k.090)] {
// CHECK:STDOUT:       %T.ref.loc7: %Copy.type = name_ref T, %T.loc6_10.2 [symbolic = %T.loc6_10.1 (constants.%T.ceb)]
// CHECK:STDOUT:       %T.as_type.loc7: type = facet_access_type %T.ref.loc7 [symbolic = %T.as_type.loc6_26.1 (constants.%T.as_type.501)]
// CHECK:STDOUT:       %.loc7_15: type = converted %T.ref.loc7, %T.as_type.loc7 [symbolic = %T.as_type.loc6_26.1 (constants.%T.as_type.501)]
// CHECK:STDOUT:       %i32.loc7: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %struct_type.a.k.loc7_25: type = struct_type {.a: @Wrap.%T.as_type.loc6_26.1 (%T.as_type.501), .k: %i32} [symbolic = %struct_type.a.k.loc6_47.1 (constants.%struct_type.a.k.090)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %s: @Wrap.%struct_type.a.k.loc6_47.1 (%struct_type.a.k.090) = wrapper_binding s, %.loc7_44.4
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %s.patt.loc7_8.1: @Wrap.%pattern_type.loc6_47 (%pattern_type.898) = value_binding_pattern s [symbolic = %s.patt.loc7_8.2 (constants.%s.patt.30e)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Dup.ref: %Dup.type = name_ref Dup, file.%Dup.decl [concrete = constants.%Dup]
// CHECK:STDOUT:     %s.ref: @Wrap.%struct_type.a.k.loc6_47.1 (%struct_type.a.k.090) = name_ref s, %s
// CHECK:STDOUT:     %Copy.facet.loc8_15.1: %Copy.type = facet_value constants.%struct_type.a.k.090, (constants.%Copy.lookup_impl_witness.c81) [symbolic = %Copy.facet.loc8_15.3 (constants.%Copy.facet.31c)]
// CHECK:STDOUT:     %.loc8_15.1: %Copy.type = converted constants.%struct_type.a.k.090, %Copy.facet.loc8_15.1 [symbolic = %Copy.facet.loc8_15.3 (constants.%Copy.facet.31c)]
// CHECK:STDOUT:     %Copy.facet.loc8_15.2: %Copy.type = facet_value constants.%struct_type.a.k.090, (constants.%Copy.lookup_impl_witness.c81) [symbolic = %Copy.facet.loc8_15.3 (constants.%Copy.facet.31c)]
// CHECK:STDOUT:     %.loc8_15.2: %Copy.type = converted constants.%struct_type.a.k.090, %Copy.facet.loc8_15.2 [symbolic = %Copy.facet.loc8_15.3 (constants.%Copy.facet.31c)]
// CHECK:STDOUT:     %Dup.specific_fn.loc8_10.1: <specific function> = specific_function %Dup.ref, @Dup(constants.%Copy.facet.31c) [symbolic = %Dup.specific_fn.loc8_10.2 (constants.%Dup.specific_fn.b8f)]
// CHECK:STDOUT:     %.loc6_47.1: ref @Wrap.%struct_type.a.k.loc6_47.1 (%struct_type.a.k.090) = splice_block %return.param {}
// CHECK:STDOUT:     %Dup.call: init @Wrap.%struct_type.a.k.loc6_47.1 (%struct_type.a.k.090) to %.loc6_47.1 = call %Dup.specific_fn.loc8_10.1(%s.ref)
// CHECK:STDOUT:     return %Dup.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_44.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_44.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @CallWrap() -> out %return.param: %struct_type.a.k.970 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Wrap.ref: %Wrap.type = name_ref Wrap, file.%Wrap.decl [concrete = constants.%Wrap]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %Copy.facet.loc12_19.1: %Copy.type = facet_value bool, (constants.%Copy.impl_witness.d17) [concrete = constants.%Copy.facet.ed3]
// CHECK:STDOUT:   %.loc12_19.1: %Copy.type = converted bool, %Copy.facet.loc12_19.1 [concrete = constants.%Copy.facet.ed3]
// CHECK:STDOUT:   %Copy.facet.loc12_19.2: %Copy.type = facet_value bool, (constants.%Copy.impl_witness.d17) [concrete = constants.%Copy.facet.ed3]
// CHECK:STDOUT:   %.loc12_19.2: %Copy.type = converted bool, %Copy.facet.loc12_19.2 [concrete = constants.%Copy.facet.ed3]
// CHECK:STDOUT:   %Wrap.specific_fn: <specific function> = specific_function %Wrap.ref, @Wrap(constants.%Copy.facet.ed3) [concrete = constants.%Wrap.specific_fn]
// CHECK:STDOUT:   %.loc11_36.1: ref %struct_type.a.k.970 = splice_block %return.param {}
// CHECK:STDOUT:   %Wrap.call: init %struct_type.a.k.970 to %.loc11_36.1 = call %Wrap.specific_fn(%true)
// CHECK:STDOUT:   return %Wrap.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Copy.WithSelf.Op.loc8(%self.param: %struct_type.a.k.970) -> out %return.param: %struct_type.a.k.970 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc8_15.1: bool = struct_access %self.param, element0
// CHECK:STDOUT:   %impl.elem0.loc8_15.1: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc8_15.1: <bound method> = bound_method %.loc8_15.1, %impl.elem0.loc8_15.1
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call: init bool = call %bound_method.loc8_15.1(%.loc8_15.1)
// CHECK:STDOUT:   %.loc8_15.2: %i32 = struct_access %self.param, element1
// CHECK:STDOUT:   %impl.elem0.loc8_15.2: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc8_15.2: <bound method> = bound_method %.loc8_15.2, %impl.elem0.loc8_15.2
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0.loc8_15.2, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_15.3: <bound method> = bound_method %.loc8_15.2, %specific_fn
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc8_15.3(%.loc8_15.2)
// CHECK:STDOUT:   %.loc8_15.3: %struct_type.a.k.970 = struct_literal (%bool.as.Copy.impl.Op.call, %Int.as.Copy.impl.Op.call)
// CHECK:STDOUT:   %.loc8_15.4: ref bool = struct_access %return.param, element0
// CHECK:STDOUT:   %.loc8_15.5: init bool to %.loc8_15.4 = in_place_init %bool.as.Copy.impl.Op.call
// CHECK:STDOUT:   %.loc8_15.6: ref %i32 = struct_access %return.param, element1
// CHECK:STDOUT:   %.loc8_15.7: init %i32 to %.loc8_15.6 = in_place_init %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %.loc8_15.8: init %struct_type.a.k.970 to %return.param = struct_init (%.loc8_15.5, %.loc8_15.7)
// CHECK:STDOUT:   %.loc8_15.9: init %struct_type.a.k.970 = converted %.loc8_15.3, %.loc8_15.8
// CHECK:STDOUT:   return %.loc8_15.9 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Wrap(constants.%T.ceb) {
// CHECK:STDOUT:   %T.patt.loc6_10.2 => constants.%T.patt.d0f
// CHECK:STDOUT:   %T.loc6_10.1 => constants.%T.ceb
// CHECK:STDOUT:   %T.as_type.loc6_26.1 => constants.%T.as_type.501
// CHECK:STDOUT:   %pattern_type.loc6_24 => constants.%pattern_type.e86ed7.2
// CHECK:STDOUT:   %x.param_patt.loc6_24.2 => constants.%x.param_patt.749
// CHECK:STDOUT:   %x.patt.loc6_24.2 => constants.%x.patt.e3b
// CHECK:STDOUT:   %struct_type.a.k.loc6_47.1 => constants.%struct_type.a.k.090
// CHECK:STDOUT:   %.loc6_47.2 => constants.%.e27
// CHECK:STDOUT:   %pattern_type.loc6_47 => constants.%pattern_type.898
// CHECK:STDOUT:   %return.param_patt.loc6_47.2 => constants.%return.param_patt.da3
// CHECK:STDOUT:   %return.patt.loc6_29.2 => constants.%return.patt.950
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Wrap(constants.%Copy.facet.ed3) {
// CHECK:STDOUT:   %T.patt.loc6_10.2 => constants.%T.patt.d0f
// CHECK:STDOUT:   %T.loc6_10.1 => constants.%Copy.facet.ed3
// CHECK:STDOUT:   %T.as_type.loc6_26.1 => bool
// CHECK:STDOUT:   %pattern_type.loc6_24 => constants.%pattern_type.831
// CHECK:STDOUT:   %x.param_patt.loc6_24.2 => constants.%x.param_patt.37d
// CHECK:STDOUT:   %x.patt.loc6_24.2 => constants.%x.patt.e47
// CHECK:STDOUT:   %struct_type.a.k.loc6_47.1 => constants.%struct_type.a.k.970
// CHECK:STDOUT:   %.loc6_47.2 => constants.%.0c0
// CHECK:STDOUT:   %pattern_type.loc6_47 => constants.%pattern_type.388
// CHECK:STDOUT:   %return.param_patt.loc6_47.2 => constants.%return.param_patt.052
// CHECK:STDOUT:   %return.patt.loc6_29.2 => constants.%return.patt.93a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc6_24 => constants.%complete_type.127
// CHECK:STDOUT:   %require_complete.loc6_29 => constants.%complete_type.844
// CHECK:STDOUT:   %s.patt.loc7_8.2 => constants.%s.patt.d47
// CHECK:STDOUT:   %struct_type.a.k.loc7_44 => constants.%struct_type.a.k.50c
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%custom_witness.579
// CHECK:STDOUT:   %Copy.facet.loc8_15.3 => constants.%Copy.facet.ebc
// CHECK:STDOUT:   %Dup.specific_fn.loc8_10.2 => constants.%Dup.specific_fn.542
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- user_impl.carbon = $user_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %ptr.6b6: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %struct_type.c: type = struct_type {.c: %ptr.6b6} [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.c8d: <witness> = impl_witness @struct_type.c.as.Copy.impl.%Copy.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.815: type = pattern_type %struct_type.c [concrete]
// CHECK:STDOUT:   %.592: Core.Form = init_form %struct_type.c [concrete]
// CHECK:STDOUT:   %return.param_patt.0dc: %pattern_type.815 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.80f: %pattern_type.815 = return_slot_pattern %return.param_patt.0dc, %struct_type.c [concrete]
// CHECK:STDOUT:   %Copy.facet.4dc: %Copy.type = facet_value %struct_type.c, (%Copy.impl_witness.c8d) [concrete]
// CHECK:STDOUT:   %Dup.type: type = fn_type @Dup [concrete]
// CHECK:STDOUT:   %Dup: %Dup.type = struct_value () [concrete]
// CHECK:STDOUT:   %s.param_patt: %pattern_type.815 = value_param_pattern [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.815 = wrapper_binding_pattern s, %s.param_patt [concrete]
// CHECK:STDOUT:   %UsesImpl.type: type = fn_type @UsesImpl [concrete]
// CHECK:STDOUT:   %UsesImpl: %UsesImpl.type = struct_value () [concrete]
// CHECK:STDOUT:   %Dup.specific_fn: <specific function> = specific_function %Dup, @Dup(%Copy.facet.4dc) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %UsesImpl.decl: %UsesImpl.type = fn_decl @UsesImpl [concrete = constants.%UsesImpl] {
// CHECK:STDOUT:     %s.param_patt: %pattern_type.815 = value_param_pattern [concrete = constants.%s.param_patt]
// CHECK:STDOUT:     %s.patt: %pattern_type.815 = wrapper_binding_pattern s, %s.param_patt [concrete = constants.%s.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.815 = out_param_pattern [concrete = constants.%return.param_patt.0dc]
// CHECK:STDOUT:     %return.patt: %pattern_type.815 = return_slot_pattern %return.param_patt, %struct_type.c.loc15_36 [concrete = constants.%return.patt.80f]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %C.ref.loc15_34: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %ptr.loc15_35: type = ptr_type %C.ref.loc15_34 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     %struct_type.c.loc15_36: type = struct_type {.c: %ptr.6b6} [concrete = constants.%struct_type.c]
// CHECK:STDOUT:     %.loc15_36: Core.Form = init_form %struct_type.c.loc15_36 [concrete = constants.%.592]
// CHECK:STDOUT:     %s.param: %struct_type.c = value_param call_param0
// CHECK:STDOUT:     %.loc15_23: type = splice_block %struct_type.c.loc15_23 [concrete = constants.%struct_type.c] {
// CHECK:STDOUT:       %C.ref.loc15_21: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc15_22: type = ptr_type %C.ref.loc15_21 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:       %struct_type.c.loc15_23: type = struct_type {.c: %ptr.6b6} [concrete = constants.%struct_type.c]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %s: %struct_type.c = wrapper_binding s, %s.param
// CHECK:STDOUT:     %return.param: ref %struct_type.c = out_param call_param1
// CHECK:STDOUT:     %return: ref %struct_type.c = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @UsesImpl(%s.param: %struct_type.c) -> out %return.param: %struct_type.c {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Dup.ref: %Dup.type = name_ref Dup, file.%Dup.decl [concrete = constants.%Dup]
// CHECK:STDOUT:   %s.ref: %struct_type.c = name_ref s, %s
// CHECK:STDOUT:   %Copy.facet.loc16_15.1: %Copy.type = facet_value constants.%struct_type.c, (constants.%Copy.impl_witness.c8d) [concrete = constants.%Copy.facet.4dc]
// CHECK:STDOUT:   %.loc16_15.1: %Copy.type = converted constants.%struct_type.c, %Copy.facet.loc16_15.1 [concrete = constants.%Copy.facet.4dc]
// CHECK:STDOUT:   %Copy.facet.loc16_15.2: %Copy.type = facet_value constants.%struct_type.c, (constants.%Copy.impl_witness.c8d) [concrete = constants.%Copy.facet.4dc]
// CHECK:STDOUT:   %.loc16_15.2: %Copy.type = converted constants.%struct_type.c, %Copy.facet.loc16_15.2 [concrete = constants.%Copy.facet.4dc]
// CHECK:STDOUT:   %Dup.specific_fn: <specific function> = specific_function %Dup.ref, @Dup(constants.%Copy.facet.4dc) [concrete = constants.%Dup.specific_fn]
// CHECK:STDOUT:   %Dup.call: init %struct_type.c = call %Dup.specific_fn(%s.ref)
// CHECK:STDOUT:   return %Dup.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nested_user_impl.carbon = $nested_user_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %ptr.6b6: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %struct_type.c: type = struct_type {.c: %ptr.6b6} [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.c8d: <witness> = impl_witness @struct_type.c.as.Copy.impl.%Copy.impl_witness_table [concrete]
// CHECK:STDOUT:   %struct_type.c.as.Copy.impl.Op.type: type = fn_type @struct_type.c.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %struct_type.c.as.Copy.impl.Op: %struct_type.c.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.facet.4dc: %Copy.type = facet_value %struct_type.c, (%Copy.impl_witness.c8d) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.88b: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.4dc) [concrete]
// CHECK:STDOUT:   %tuple.type.ad0: type = tuple_type (type) [concrete]
// CHECK:STDOUT:   %tuple.1ba: %tuple.type.ad0 = tuple_value (%ptr.6b6) [concrete]
// CHECK:STDOUT:   %tuple.type.d0e: type = tuple_type (%ptr.6b6) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.322: <witness> = impl_witness @tuple.type.as.Copy.impl.a13.%Copy.impl_witness_table [concrete]
// CHECK:STDOUT:   %tuple.type.as.Copy.impl.Op.type.2bf: type = fn_type @tuple.type.as.Copy.impl.Op.loc12 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Copy.impl.Op.8a4: %tuple.type.as.Copy.impl.Op.type.2bf = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.facet.d54: %Copy.type = facet_value %tuple.type.d0e, (%Copy.impl_witness.322) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.d4e: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.d54) [concrete]
// CHECK:STDOUT:   %Dup.type: type = fn_type @Dup [concrete]
// CHECK:STDOUT:   %Dup: %Dup.type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.o.t: type = struct_type {.o: %struct_type.c, .t: %tuple.type.d0e} [concrete]
// CHECK:STDOUT:   %pattern_type.65a: type = pattern_type %struct_type.o.t [concrete]
// CHECK:STDOUT:   %s.param_patt: %pattern_type.65a = value_param_pattern [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.65a = wrapper_binding_pattern s, %s.param_patt [concrete]
// CHECK:STDOUT:   %.501: Core.Form = init_form %struct_type.o.t [concrete]
// CHECK:STDOUT:   %return.param_patt.cdf: %pattern_type.65a = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.606: %pattern_type.65a = return_slot_pattern %return.param_patt.cdf, %struct_type.o.t [concrete]
// CHECK:STDOUT:   %Nested.type: type = fn_type @Nested [concrete]
// CHECK:STDOUT:   %Nested: %Nested.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.2ae: type = fn_type @Copy.WithSelf.Op.loc19 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.5ce: %Copy.WithSelf.Op.type.2ae = struct_value () [concrete]
// CHECK:STDOUT:   %.a4b: type = fn_type_with_self_type %Copy.WithSelf.Op.type.88b, %Copy.facet.4dc [concrete]
// CHECK:STDOUT:   %.dc5: type = fn_type_with_self_type %Copy.WithSelf.Op.type.d4e, %Copy.facet.d54 [concrete]
// CHECK:STDOUT:   %custom_witness.579: <witness> = custom_witness (%Copy.WithSelf.Op.5ce), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.42b: %Copy.type = facet_value %struct_type.o.t, (%custom_witness.579) [concrete]
// CHECK:STDOUT:   %Dup.specific_fn: <specific function> = specific_function %Dup, @Dup(%Copy.facet.42b) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Nested.decl: %Nested.type = fn_decl @Nested [concrete = constants.%Nested] {
// CHECK:STDOUT:     %s.param_patt: %pattern_type.65a = value_param_pattern [concrete = constants.%s.param_patt]
// CHECK:STDOUT:     %s.patt: %pattern_type.65a = wrapper_binding_pattern s, %s.param_patt [concrete = constants.%s.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.65a = out_param_pattern [concrete = constants.%return.param_patt.cdf]
// CHECK:STDOUT:     %return.patt: %pattern_type.65a = return_slot_pattern %return.param_patt, %struct_type.o.t.loc18_68 [concrete = constants.%return.patt.606]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %C.ref.loc18_54: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %ptr.loc18_55: type = ptr_type %C.ref.loc18_54 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     %struct_type.c.loc18_56: type = struct_type {.c: %ptr.6b6} [concrete = constants.%struct_type.c]
// CHECK:STDOUT:     %C.ref.loc18_64: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %ptr.loc18_65: type = ptr_type %C.ref.loc18_64 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     %.loc18_67.1: %tuple.type.ad0 = tuple_literal (%ptr.loc18_65) [concrete = constants.%tuple.1ba]
// CHECK:STDOUT:     %.loc18_67.2: type = converted %.loc18_67.1, constants.%tuple.type.d0e [concrete = constants.%tuple.type.d0e]
// CHECK:STDOUT:     %struct_type.o.t.loc18_68: type = struct_type {.o: %struct_type.c, .t: %tuple.type.d0e} [concrete = constants.%struct_type.o.t]
// CHECK:STDOUT:     %.loc18_68.2: Core.Form = init_form %struct_type.o.t.loc18_68 [concrete = constants.%.501]
// CHECK:STDOUT:     %s.param: %struct_type.o.t = value_param call_param0
// CHECK:STDOUT:     %.loc18_38: type = splice_block %struct_type.o.t.loc18_38 [concrete = constants.%struct_type.o.t] {
// CHECK:STDOUT:       %C.ref.loc18_24: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc18_25: type = ptr_type %C.ref.loc18_24 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:       %struct_type.c.loc18_26: type = struct_type {.c: %ptr.6b6} [concrete = constants.%struct_type.c]
// CHECK:STDOUT:       %C.ref.loc18_34: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc18_35: type = ptr_type %C.ref.loc18_34 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:       %.loc18_37.1: %tuple.type.ad0 = tuple_literal (%ptr.loc18_35) [concrete = constants.%tuple.1ba]
// CHECK:STDOUT:       %.loc18_37.2: type = converted %.loc18_37.1, constants.%tuple.type.d0e [concrete = constants.%tuple.type.d0e]
// CHECK:STDOUT:       %struct_type.o.t.loc18_38: type = struct_type {.o: %struct_type.c, .t: %tuple.type.d0e} [concrete = constants.%struct_type.o.t]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %s: %struct_type.o.t = wrapper_binding s, %s.param
// CHECK:STDOUT:     %return.param: ref %struct_type.o.t = out_param call_param1
// CHECK:STDOUT:     %return: ref %struct_type.o.t = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Nested(%s.param: %struct_type.o.t) -> out %return.param: %struct_type.o.t {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Dup.ref: %Dup.type = name_ref Dup, file.%Dup.decl [concrete = constants.%Dup]
// CHECK:STDOUT:   %s.ref: %struct_type.o.t = name_ref s, %s
// CHECK:STDOUT:   %.loc19_15.1: Core.Form = init_form constants.%struct_type.o.t [concrete = constants.%.501]
// CHECK:STDOUT:   %Copy.facet.loc19_15.1: %Copy.type = facet_value constants.%struct_type.o.t, (constants.%custom_witness.579) [concrete = constants.%Copy.facet.42b]
// CHECK:STDOUT:   %.loc19_15.2: %Copy.type = converted constants.%struct_type.o.t, %Copy.facet.loc19_15.1 [concrete = constants.%Copy.facet.42b]
// CHECK:STDOUT:   %Copy.facet.loc19_15.2: %Copy.type = facet_value constants.%struct_type.o.t, (constants.%custom_witness.579) [concrete = constants.%Copy.facet.42b]
// CHECK:STDOUT:   %.loc19_15.3: %Copy.type = converted constants.%struct_type.o.t, %Copy.facet.loc19_15.2 [concrete = constants.%Copy.facet.42b]
// CHECK:STDOUT:   %Dup.specific_fn: <specific function> = specific_function %Dup.ref, @Dup(constants.%Copy.facet.42b) [concrete = constants.%Dup.specific_fn]
// CHECK:STDOUT:   %.loc18_68.1: ref %struct_type.o.t = splice_block %return.param {}
// CHECK:STDOUT:   %Dup.call: init %struct_type.o.t to %.loc18_68.1 = call %Dup.specific_fn(%s.ref)
// CHECK:STDOUT:   return %Dup.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Copy.WithSelf.Op.loc19(%self.param: %struct_type.o.t) -> out %return.param: %struct_type.o.t {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc19_15.1: %struct_type.c = struct_access %self.param, element0
// CHECK:STDOUT:   %impl.elem0.loc19_15.1: %.a4b = impl_witness_access constants.%Copy.impl_witness.c8d, element0 [concrete = constants.%struct_type.c.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc19_15.1: <bound method> = bound_method %.loc19_15.1, %impl.elem0.loc19_15.1
// CHECK:STDOUT:   %struct_type.c.as.Copy.impl.Op.call: init %struct_type.c = call %bound_method.loc19_15.1(%.loc19_15.1)
// CHECK:STDOUT:   %.loc19_15.2: %tuple.type.d0e = struct_access %self.param, element1
// CHECK:STDOUT:   %impl.elem0.loc19_15.2: %.dc5 = impl_witness_access constants.%Copy.impl_witness.322, element0 [concrete = constants.%tuple.type.as.Copy.impl.Op.8a4]
// CHECK:STDOUT:   %bound_method.loc19_15.2: <bound method> = bound_method %.loc19_15.2, %impl.elem0.loc19_15.2
// CHECK:STDOUT:   %tuple.type.as.Copy.impl.Op.call: init %tuple.type.d0e = call %bound_method.loc19_15.2(%.loc19_15.2)
// CHECK:STDOUT:   %.loc19_15.3: %struct_type.o.t = struct_literal (%struct_type.c.as.Copy.impl.Op.call, %tuple.type.as.Copy.impl.Op.call)
// CHECK:STDOUT:   %.loc19_15.4: ref %struct_type.c = struct_access %return.param, element0
// CHECK:STDOUT:   %.loc19_15.5: init %struct_type.c to %.loc19_15.4 = in_place_init %struct_type.c.as.Copy.impl.Op.call
// CHECK:STDOUT:   %.loc19_15.6: ref %tuple.type.d0e = struct_access %return.param, element1
// CHECK:STDOUT:   %.loc19_15.7: init %tuple.type.d0e to %.loc19_15.6 = in_place_init %tuple.type.as.Copy.impl.Op.call
// CHECK:STDOUT:   %.loc19_15.8: init %struct_type.o.t to %return.param = struct_init (%.loc19_15.5, %.loc19_15.7)
// CHECK:STDOUT:   %.loc19_15.9: init %struct_type.o.t = converted %.loc19_15.3, %.loc19_15.8
// CHECK:STDOUT:   return %.loc19_15.9 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- init_from_value_user_impl.carbon = $init_from_value_user_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %ptr.6b6: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %struct_type.c: type = struct_type {.c: %ptr.6b6} [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.c8d: <witness> = impl_witness @struct_type.c.as.Copy.impl.%Copy.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.815: type = pattern_type %struct_type.c [concrete]
// CHECK:STDOUT:   %struct_type.c.as.Copy.impl.Op.type: type = fn_type @struct_type.c.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %struct_type.c.as.Copy.impl.Op: %struct_type.c.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.facet.4dc: %Copy.type = facet_value %struct_type.c, (%Copy.impl_witness.c8d) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.88b: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.4dc) [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.656: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.d16: %ptr.as.Copy.impl.Op.type.656 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.c7c: <witness> = impl_witness imports.%Copy.impl_witness_table.661, @ptr.as.Copy.impl(%C) [concrete]
// CHECK:STDOUT:   %Copy.facet.07d: %Copy.type = facet_value %ptr.6b6, (%Copy.impl_witness.c7c) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.b55: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.07d) [concrete]
// CHECK:STDOUT:   %.bde: type = fn_type_with_self_type %Copy.WithSelf.Op.type.b55, %Copy.facet.07d [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.aaf: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%C) [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.d45: %ptr.as.Copy.impl.Op.type.aaf = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.fcb: type = pattern_type %ptr.6b6 [concrete]
// CHECK:STDOUT:   %.8fa: Core.Form = init_form %ptr.6b6 [concrete]
// CHECK:STDOUT:   %return.param_patt.ada: %pattern_type.fcb = out_param_pattern [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %ptr.as.Copy.impl.Op.d45, @ptr.as.Copy.impl.Op(%C) [concrete]
// CHECK:STDOUT:   %s.param_patt: %pattern_type.815 = value_param_pattern [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.815 = wrapper_binding_pattern s, %s.param_patt [concrete]
// CHECK:STDOUT:   %return.patt.783: %pattern_type.fcb = return_slot_pattern %return.param_patt.ada, %ptr.6b6 [concrete]
// CHECK:STDOUT:   %InitFromValue.type: type = fn_type @InitFromValue [concrete]
// CHECK:STDOUT:   %InitFromValue: %InitFromValue.type = struct_value () [concrete]
// CHECK:STDOUT:   %t.patt: %pattern_type.815 = ref_binding_pattern t [concrete]
// CHECK:STDOUT:   %t.var_patt: %pattern_type.815 = var_pattern %t.patt [concrete]
// CHECK:STDOUT:   %.a4b: type = fn_type_with_self_type %Copy.WithSelf.Op.type.88b, %Copy.facet.4dc [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e21: @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op.type (%ptr.as.Copy.impl.Op.type.656) = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op (constants.%ptr.as.Copy.impl.Op.d16)]
// CHECK:STDOUT:   %Copy.impl_witness_table.661 = impl_witness_table (%Core.import_ref.e21), @ptr.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %InitFromValue.decl: %InitFromValue.type = fn_decl @InitFromValue [concrete = constants.%InitFromValue] {
// CHECK:STDOUT:     %s.param_patt: %pattern_type.815 = value_param_pattern [concrete = constants.%s.param_patt]
// CHECK:STDOUT:     %s.patt: %pattern_type.815 = wrapper_binding_pattern s, %s.param_patt [concrete = constants.%s.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.fcb = out_param_pattern [concrete = constants.%return.param_patt.ada]
// CHECK:STDOUT:     %return.patt: %pattern_type.fcb = return_slot_pattern %return.param_patt, %ptr.loc12_35 [concrete = constants.%return.patt.783]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %C.ref.loc12_34: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %ptr.loc12_35: type = ptr_type %C.ref.loc12_34 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     %.loc12_35: Core.Form = init_form %ptr.loc12_35 [concrete = constants.%.8fa]
// CHECK:STDOUT:     %s.param: %struct_type.c = value_param call_param0
// CHECK:STDOUT:     %.loc12_28: type = splice_block %struct_type.c.loc12 [concrete = constants.%struct_type.c] {
// CHECK:STDOUT:       %C.ref.loc12_26: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc12_27: type = ptr_type %C.ref.loc12_26 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:       %struct_type.c.loc12: type = struct_type {.c: %ptr.6b6} [concrete = constants.%struct_type.c]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %s: %struct_type.c = wrapper_binding s, %s.param
// CHECK:STDOUT:     %return.param: ref %ptr.6b6 = out_param call_param1
// CHECK:STDOUT:     %return: ref %ptr.6b6 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @InitFromValue(%s.param: %struct_type.c) -> out %return.param: %ptr.6b6 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %t.var: ref %struct_type.c = var_storage %t.var_patt
// CHECK:STDOUT:   %s.ref: %struct_type.c = name_ref s, %s
// CHECK:STDOUT:   %impl.elem0.loc13: %.a4b = impl_witness_access constants.%Copy.impl_witness.c8d, element0 [concrete = constants.%struct_type.c.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc13: <bound method> = bound_method %s.ref, %impl.elem0.loc13
// CHECK:STDOUT:   %struct_type.c.as.Copy.impl.Op.call: init %struct_type.c = call %bound_method.loc13(%s.ref)
// CHECK:STDOUT:   %.loc13_3: init %struct_type.c = converted %s.ref, %struct_type.c.as.Copy.impl.Op.call
// CHECK:STDOUT:   assign %t.var, %.loc13_3
// CHECK:STDOUT:   %.loc13_17: type = splice_block %struct_type.c.loc13 [concrete = constants.%struct_type.c] {
// CHECK:STDOUT:     %C.ref.loc13: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %ptr.loc13: type = ptr_type %C.ref.loc13 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     %struct_type.c.loc13: type = struct_type {.c: %ptr.6b6} [concrete = constants.%struct_type.c]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %t: ref %struct_type.c = wrapper_binding t, %t.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %t.patt: %pattern_type.815 = ref_binding_pattern t [concrete = constants.%t.patt]
// CHECK:STDOUT:     %t.var_patt: %pattern_type.815 = var_pattern %t.patt [concrete = constants.%t.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %t.ref: ref %struct_type.c = name_ref t, %t
// CHECK:STDOUT:   %.loc14_11.1: ref %ptr.6b6 = struct_access %t.ref, element0
// CHECK:STDOUT:   %.loc14_11.2: %ptr.6b6 = acquire_value %.loc14_11.1
// CHECK:STDOUT:   %impl.elem0.loc14: %.bde = impl_witness_access constants.%Copy.impl_witness.c7c, element0 [concrete = constants.%ptr.as.Copy.impl.Op.d45]
// CHECK:STDOUT:   %bound_method.loc14_11.1: <bound method> = bound_method %.loc14_11.2, %impl.elem0.loc14
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0.loc14, @ptr.as.Copy.impl.Op(constants.%C) [concrete = constants.%ptr.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc14_11.2: <bound method> = bound_method %.loc14_11.2, %specific_fn
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.call: init %ptr.6b6 = call %bound_method.loc14_11.2(%.loc14_11.2)
// CHECK:STDOUT:   return %ptr.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_3.1(%self.param: ref %ptr.6b6) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_3.2(%self.param: ref %struct_type.c) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_init_from_value_user_impl.carbon = $generic_init_from_value_user_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Tag: type = class_type @Tag [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %BitAndWith.type.a06: type = generic_interface_type @BitAndWith [concrete]
// CHECK:STDOUT:   %BitAndWith.generic: %BitAndWith.type.a06 = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndWith.type.968: type = facet_type <@BitAndWith, @BitAndWith(type)> [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness: <witness> = impl_witness imports.%BitAndWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %BitAndWith.facet: %BitAndWith.type.968 = facet_value type, (%BitAndWith.impl_witness) [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.cc7: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(type, %BitAndWith.facet) [concrete]
// CHECK:STDOUT:   %.b2b: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.cc7, %BitAndWith.facet [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.type: type = fn_type @type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op: %type.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound: <bound method> = bound_method %Copy.type, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %pattern_type.fd4: type = pattern_type %facet_type.130 [concrete]
// CHECK:STDOUT:   %T.patt.f2b: %pattern_type.fd4 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.69f: type = facet_access_type %T.745 [symbolic]
// CHECK:STDOUT:   %struct_type.a.g.364: type = struct_type {.a: %T.as_type.69f, .g: %Tag} [symbolic]
// CHECK:STDOUT:   %pattern_type.16a: type = pattern_type %struct_type.a.g.364 [symbolic]
// CHECK:STDOUT:   %s.param_patt: %pattern_type.16a = value_param_pattern [symbolic]
// CHECK:STDOUT:   %s.patt: %pattern_type.16a = wrapper_binding_pattern s, %s.param_patt [symbolic]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.0d1: <witness> = require_complete_type %struct_type.a.g.364 [symbolic]
// CHECK:STDOUT:   %t.patt.d29: %pattern_type.16a = ref_binding_pattern t [symbolic]
// CHECK:STDOUT:   %t.var_patt: %pattern_type.16a = var_pattern %t.patt.d29 [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.3f6: <witness> = lookup_impl_witness %struct_type.a.g.364, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.88c: %Copy.type = facet_value %struct_type.a.g.364, (%Copy.lookup_impl_witness.3f6) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.559: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.88c) [symbolic]
// CHECK:STDOUT:   %.217: type = fn_type_with_self_type %Copy.WithSelf.Op.type.559, %Copy.facet.88c [symbolic]
// CHECK:STDOUT:   %impl.elem0.e04: %.217 = impl_witness_access %Copy.lookup_impl_witness.3f6, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.b5b: <specific function> = specific_impl_function %impl.elem0.e04, @Copy.WithSelf.Op(%Copy.facet.88c) [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.943: <witness> = lookup_impl_witness %struct_type.a.g.364, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.26c: <witness> = lookup_impl_witness %struct_type.a.g.364, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %struct_type.a.g.364, (%DestroyImpl.lookup_impl_witness.943, %SubobjectDestroy.lookup_impl_witness.26c) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .BitAndWith = %Core.BitAndWith
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.BitAndWith: %BitAndWith.type.a06 = import_ref Core//prelude/operators/bitwise, BitAndWith, loaded [concrete = constants.%BitAndWith.generic]
// CHECK:STDOUT:   %Core.import_ref.992 = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.ed7: %type.as.BitAndWith.impl.Op.type = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table = impl_witness_table (%Core.import_ref.992, %Core.import_ref.ed7), @type.as.BitAndWith.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {
// CHECK:STDOUT:     %T.patt.loc17_7.1: %pattern_type.fd4 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc17_7.2 (constants.%T.patt.f2b)]
// CHECK:STDOUT:     %s.param_patt.loc17_36.1: @G.%pattern_type (%pattern_type.16a) = value_param_pattern [symbolic = %s.param_patt.loc17_36.2 (constants.%s.param_patt)]
// CHECK:STDOUT:     %s.patt.loc17_36.1: @G.%pattern_type (%pattern_type.16a) = wrapper_binding_pattern s, %s.param_patt.loc17_36.1 [symbolic = %s.patt.loc17_36.2 (constants.%s.patt)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc17_19.1: type = splice_block %.loc17_19.3 [concrete = constants.%facet_type.130] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref.loc17_9: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:       %Core.ref.loc17_21: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Destroy.ref: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:       %impl.elem1: %.b2b = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method.loc17: <bound method> = bound_method %Copy.ref, %impl.elem1 [concrete = constants.%type.as.BitAndWith.impl.Op.bound]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call: init type = call %bound_method.loc17(%Copy.ref, %Destroy.ref) [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc17_19.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc17_19.3: type = converted %type.as.BitAndWith.impl.Op.call, %.loc17_19.2 [concrete = constants.%facet_type.130]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc17_7.2: %facet_type.130 = symbolic_binding T, 0 [symbolic = %T.loc17_7.1 (constants.%T.745)]
// CHECK:STDOUT:     %s.param: @G.%struct_type.a.g.loc17_53.1 (%struct_type.a.g.364) = value_param call_param0
// CHECK:STDOUT:     %.loc17_53: type = splice_block %struct_type.a.g.loc17_53.2 [symbolic = %struct_type.a.g.loc17_53.1 (constants.%struct_type.a.g.364)] {
// CHECK:STDOUT:       %T.ref.loc17: %facet_type.130 = name_ref T, %T.loc17_7.2 [symbolic = %T.loc17_7.1 (constants.%T.745)]
// CHECK:STDOUT:       %T.as_type.loc17_43.2: type = facet_access_type %T.ref.loc17 [symbolic = %T.as_type.loc17_43.1 (constants.%T.as_type.69f)]
// CHECK:STDOUT:       %.loc17_43: type = converted %T.ref.loc17, %T.as_type.loc17_43.2 [symbolic = %T.as_type.loc17_43.1 (constants.%T.as_type.69f)]
// CHECK:STDOUT:       %Tag.ref.loc17: type = name_ref Tag, file.%Tag.decl [concrete = constants.%Tag]
// CHECK:STDOUT:       %struct_type.a.g.loc17_53.2: type = struct_type {.a: @G.%T.as_type.loc17_43.1 (%T.as_type.69f), .g: %Tag} [symbolic = %struct_type.a.g.loc17_53.1 (constants.%struct_type.a.g.364)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %s: @G.%struct_type.a.g.loc17_53.1 (%struct_type.a.g.364) = wrapper_binding s, %s.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @G(%T.loc17_7.2: %facet_type.130) {
// CHECK:STDOUT:   %T.patt.loc17_7.2: %pattern_type.fd4 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc17_7.2 (constants.%T.patt.f2b)]
// CHECK:STDOUT:   %T.loc17_7.1: %facet_type.130 = symbolic_binding T, 0 [symbolic = %T.loc17_7.1 (constants.%T.745)]
// CHECK:STDOUT:   %T.as_type.loc17_43.1: type = facet_access_type %T.loc17_7.1 [symbolic = %T.as_type.loc17_43.1 (constants.%T.as_type.69f)]
// CHECK:STDOUT:   %struct_type.a.g.loc17_53.1: type = struct_type {.a: @G.%T.as_type.loc17_43.1 (%T.as_type.69f), .g: %Tag} [symbolic = %struct_type.a.g.loc17_53.1 (constants.%struct_type.a.g.364)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %struct_type.a.g.loc17_53.1 [symbolic = %pattern_type (constants.%pattern_type.16a)]
// CHECK:STDOUT:   %s.param_patt.loc17_36.2: @G.%pattern_type (%pattern_type.16a) = value_param_pattern [symbolic = %s.param_patt.loc17_36.2 (constants.%s.param_patt)]
// CHECK:STDOUT:   %s.patt.loc17_36.2: @G.%pattern_type (%pattern_type.16a) = wrapper_binding_pattern s, %s.param_patt.loc17_36.2 [symbolic = %s.patt.loc17_36.2 (constants.%s.patt)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %struct_type.a.g.loc17_53.1 [symbolic = %require_complete (constants.%require_complete.0d1)]
// CHECK:STDOUT:   %t.patt.loc18_15.2: @G.%pattern_type (%pattern_type.16a) = ref_binding_pattern t [symbolic = %t.patt.loc18_15.2 (constants.%t.patt.d29)]
// CHECK:STDOUT:   %t.var_patt.loc18_3.2: @G.%pattern_type (%pattern_type.16a) = var_pattern %t.patt.loc18_15.2 [symbolic = %t.var_patt.loc18_3.2 (constants.%t.var_patt)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %struct_type.a.g.loc17_53.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.3f6)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %struct_type.a.g.loc17_53.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet.88c)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.559)]
// CHECK:STDOUT:   %.loc18_36: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc18_36 (constants.%.217)]
// CHECK:STDOUT:   %impl.elem0.loc18_36.2: @G.%.loc18_36 (%.217) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc18_36.2 (constants.%impl.elem0.e04)]
// CHECK:STDOUT:   %specific_impl_fn.loc18_36.2: <specific function> = specific_impl_function %impl.elem0.loc18_36.2, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc18_36.2 (constants.%specific_impl_fn.b5b)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %struct_type.a.g.loc17_53.1, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.943)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %struct_type.a.g.loc17_53.1, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.26c)]
// CHECK:STDOUT:   %Destroy.facet.loc18_3.3: %Destroy.type = facet_value %struct_type.a.g.loc17_53.1, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc18_3.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%s.param: @G.%struct_type.a.g.loc17_53.1 (%struct_type.a.g.364)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %t.var: ref @G.%struct_type.a.g.loc17_53.1 (%struct_type.a.g.364) = var_storage %t.var_patt.loc18_3.1
// CHECK:STDOUT:     %s.ref: @G.%struct_type.a.g.loc17_53.1 (%struct_type.a.g.364) = name_ref s, %s
// CHECK:STDOUT:     %impl.elem0.loc18_36.1: @G.%.loc18_36 (%.217) = impl_witness_access constants.%Copy.lookup_impl_witness.3f6, element0 [symbolic = %impl.elem0.loc18_36.2 (constants.%impl.elem0.e04)]
// CHECK:STDOUT:     %bound_method.loc18_36.1: <bound method> = bound_method %s.ref, %impl.elem0.loc18_36.1
// CHECK:STDOUT:     %specific_impl_fn.loc18_36.1: <specific function> = specific_impl_function %impl.elem0.loc18_36.1, @Copy.WithSelf.Op(constants.%Copy.facet.88c) [symbolic = %specific_impl_fn.loc18_36.2 (constants.%specific_impl_fn.b5b)]
// CHECK:STDOUT:     %bound_method.loc18_36.2: <bound method> = bound_method %s.ref, %specific_impl_fn.loc18_36.1
// CHECK:STDOUT:     %.loc18_3.1: ref @G.%struct_type.a.g.loc17_53.1 (%struct_type.a.g.364) = splice_block %t.var {}
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @G.%struct_type.a.g.loc17_53.1 (%struct_type.a.g.364) to %.loc18_3.1 = call %bound_method.loc18_36.2(%s.ref)
// CHECK:STDOUT:     %.loc18_3.2: init @G.%struct_type.a.g.loc17_53.1 (%struct_type.a.g.364) = converted %s.ref, %Copy.WithSelf.Op.call
// CHECK:STDOUT:     assign %t.var, %.loc18_3.2
// CHECK:STDOUT:     %.loc18_32: type = splice_block %struct_type.a.g.loc18 [symbolic = %struct_type.a.g.loc17_53.1 (constants.%struct_type.a.g.364)] {
// CHECK:STDOUT:       %T.ref.loc18: %facet_type.130 = name_ref T, %T.loc17_7.2 [symbolic = %T.loc17_7.1 (constants.%T.745)]
// CHECK:STDOUT:       %T.as_type.loc18: type = facet_access_type %T.ref.loc18 [symbolic = %T.as_type.loc17_43.1 (constants.%T.as_type.69f)]
// CHECK:STDOUT:       %.loc18_22: type = converted %T.ref.loc18, %T.as_type.loc18 [symbolic = %T.as_type.loc17_43.1 (constants.%T.as_type.69f)]
// CHECK:STDOUT:       %Tag.ref.loc18: type = name_ref Tag, file.%Tag.decl [concrete = constants.%Tag]
// CHECK:STDOUT:       %struct_type.a.g.loc18: type = struct_type {.a: @G.%T.as_type.loc17_43.1 (%T.as_type.69f), .g: %Tag} [symbolic = %struct_type.a.g.loc17_53.1 (constants.%struct_type.a.g.364)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %t: ref @G.%struct_type.a.g.loc17_53.1 (%struct_type.a.g.364) = wrapper_binding t, %t.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %t.patt.loc18_15.1: @G.%pattern_type (%pattern_type.16a) = ref_binding_pattern t [symbolic = %t.patt.loc18_15.2 (constants.%t.patt.d29)]
// CHECK:STDOUT:       %t.var_patt.loc18_3.1: @G.%pattern_type (%pattern_type.16a) = var_pattern %t.patt.loc18_15.1 [symbolic = %t.var_patt.loc18_3.2 (constants.%t.var_patt)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Destroy.facet.loc18_3.1: %Destroy.type = facet_value constants.%struct_type.a.g.364, (constants.%DestroyImpl.lookup_impl_witness.943, constants.%SubobjectDestroy.lookup_impl_witness.26c) [symbolic = %Destroy.facet.loc18_3.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %.loc18_3.3: %Destroy.type = converted constants.%struct_type.a.g.364, %Destroy.facet.loc18_3.1 [symbolic = %Destroy.facet.loc18_3.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %Destroy.facet.loc18_3.2: %Destroy.type = facet_value constants.%struct_type.a.g.364, (constants.%DestroyImpl.lookup_impl_witness.943, constants.%SubobjectDestroy.lookup_impl_witness.26c) [symbolic = %Destroy.facet.loc18_3.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %.loc18_3.4: %Destroy.type = converted constants.%struct_type.a.g.364, %Destroy.facet.loc18_3.2 [symbolic = %Destroy.facet.loc18_3.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%t.var)
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18(%self.param: ref %Tag) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @G(constants.%T.745) {
// CHECK:STDOUT:   %T.patt.loc17_7.2 => constants.%T.patt.f2b
// CHECK:STDOUT:   %T.loc17_7.1 => constants.%T.745
// CHECK:STDOUT:   %T.as_type.loc17_43.1 => constants.%T.as_type.69f
// CHECK:STDOUT:   %struct_type.a.g.loc17_53.1 => constants.%struct_type.a.g.364
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.16a
// CHECK:STDOUT:   %s.param_patt.loc17_36.2 => constants.%s.param_patt
// CHECK:STDOUT:   %s.patt.loc17_36.2 => constants.%s.patt
// CHECK:STDOUT: }
// CHECK:STDOUT:
