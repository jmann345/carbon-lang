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

impl {.c: C} as Core.Copy {
  // CHECK:STDERR:        ╭─┤ user_impl.carbon:[[@LINE+6]]:9
  // CHECK:STDERR: ->     │   fn Op(self) -> {.c: C} { return {.c = {}}; }
  // CHECK:STDERR:        ·         ━━┳━
  // CHECK:STDERR:        ·           ┗━━┫ warning: binding `self` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Op(self) -> {.c: C} { return {.c = {}}; }
}

fn Dup[T: Core.Copy](x: T) -> T { return x; }

//@dump-sem-ir-begin
fn UsesImpl(s: {.c: C}) -> {.c: C} {
  return Dup(s);
}
//@dump-sem-ir-end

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
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.loc7 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.0a5: %Copy.type = facet_value %struct_type.a.b, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Dup.specific_fn: <specific function> = specific_function %Dup, @Dup(%Copy.facet.0a5) [concrete]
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
// CHECK:STDOUT:   %Copy.facet.loc7_15.1: %Copy.type = facet_value constants.%struct_type.a.b, (constants.%custom_witness.bab) [concrete = constants.%Copy.facet.0a5]
// CHECK:STDOUT:   %.loc7_15.2: %Copy.type = converted constants.%struct_type.a.b, %Copy.facet.loc7_15.1 [concrete = constants.%Copy.facet.0a5]
// CHECK:STDOUT:   %Copy.facet.loc7_15.2: %Copy.type = facet_value constants.%struct_type.a.b, (constants.%custom_witness.bab) [concrete = constants.%Copy.facet.0a5]
// CHECK:STDOUT:   %.loc7_15.3: %Copy.type = converted constants.%struct_type.a.b, %Copy.facet.loc7_15.2 [concrete = constants.%Copy.facet.0a5]
// CHECK:STDOUT:   %Dup.specific_fn: <specific function> = specific_function %Dup.ref, @Dup(constants.%Copy.facet.0a5) [concrete = constants.%Dup.specific_fn]
// CHECK:STDOUT:   %.loc6_54.1: ref %struct_type.a.b = splice_block %return.param {}
// CHECK:STDOUT:   %Dup.call: init %struct_type.a.b to %.loc6_54.1 = call %Dup.specific_fn(%s.ref)
// CHECK:STDOUT:   return %Dup.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Copy.WithSelf.Op.loc7(%self.param: %struct_type.a.b) -> out %return.param: %struct_type.a.b {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc7_15.1: %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound: <bound method> = bound_method %.loc7_15.1, constants.%Int.as.Copy.impl.Op.ec0
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc7_15.1, %Int.as.Copy.impl.Op.specific_fn
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method(%.loc7_15.1)
// CHECK:STDOUT:   %.loc7_15.2: ref %i32 = struct_access %return.param, element0
// CHECK:STDOUT:   %.loc7_15.3: init %i32 to %.loc7_15.2 = in_place_init %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %.loc7_15.4: bool = struct_access %self.param, element1
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.bound: <bound method> = bound_method %.loc7_15.4, constants.%bool.as.Copy.impl.Op
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call: init bool = call %bool.as.Copy.impl.Op.bound(%.loc7_15.4)
// CHECK:STDOUT:   %.loc7_15.5: ref bool = struct_access %return.param, element1
// CHECK:STDOUT:   %.loc7_15.6: init bool to %.loc7_15.5 = in_place_init %bool.as.Copy.impl.Op.call
// CHECK:STDOUT:   %.loc7_15.7: init %struct_type.a.b to %return.param = struct_init (%.loc7_15.3, %.loc7_15.6)
// CHECK:STDOUT:   %.loc7_15.8: init %struct_type.a.b = converted %self.param, %.loc7_15.7
// CHECK:STDOUT:   return %.loc7_15.8 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- symbolic.carbon = $symbolic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %pattern_type.966: type = pattern_type %Copy.type [concrete]
// CHECK:STDOUT:   %T.patt.b0b: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.dd2: %Copy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type: type = facet_access_type %T.dd2 [symbolic]
// CHECK:STDOUT:   %pattern_type.4af751.2: type = pattern_type %T.as_type [symbolic]
// CHECK:STDOUT:   %x.param_patt.205: %pattern_type.4af751.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.422: %pattern_type.4af751.2 = wrapper_binding_pattern x, %x.param_patt.205 [symbolic]
// CHECK:STDOUT:   %Dup.type: type = fn_type @Dup [concrete]
// CHECK:STDOUT:   %Dup: %Dup.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.c97: <witness> = require_complete_type %T.as_type [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %struct_type.a.k.b7e: type = struct_type {.a: %T.as_type, .k: %i32} [symbolic]
// CHECK:STDOUT:   %.3cc: Core.Form = init_form %struct_type.a.k.b7e [symbolic]
// CHECK:STDOUT:   %pattern_type.80f: type = pattern_type %struct_type.a.k.b7e [symbolic]
// CHECK:STDOUT:   %return.param_patt.596: %pattern_type.80f = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.940: %pattern_type.80f = return_slot_pattern %return.param_patt.596, %struct_type.a.k.b7e [symbolic]
// CHECK:STDOUT:   %Wrap.type: type = fn_type @Wrap [concrete]
// CHECK:STDOUT:   %Wrap: %Wrap.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.485: <witness> = require_complete_type %struct_type.a.k.b7e [symbolic]
// CHECK:STDOUT:   %s.patt.2f6: %pattern_type.80f = value_binding_pattern s [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %struct_type.a.k.5ca: type = struct_type {.a: %T.as_type, .k: Core.IntLiteral} [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.ae3: <witness> = lookup_impl_witness %struct_type.a.k.b7e, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.cf8: %Copy.type = facet_value %struct_type.a.k.b7e, (%Copy.lookup_impl_witness.ae3) [symbolic]
// CHECK:STDOUT:   %Dup.specific_fn.d1f: <specific function> = specific_function %Dup, @Dup(%Copy.facet.cf8) [symbolic]
// CHECK:STDOUT:   %struct_type.a.k.970: type = struct_type {.a: bool, .k: %i32} [concrete]
// CHECK:STDOUT:   %.0c0: Core.Form = init_form %struct_type.a.k.970 [concrete]
// CHECK:STDOUT:   %pattern_type.388: type = pattern_type %struct_type.a.k.970 [concrete]
// CHECK:STDOUT:   %return.param_patt.052: %pattern_type.388 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.93a: %pattern_type.388 = return_slot_pattern %return.param_patt.052, %struct_type.a.k.970 [concrete]
// CHECK:STDOUT:   %CallWrap.type: type = fn_type @CallWrap [concrete]
// CHECK:STDOUT:   %CallWrap: %CallWrap.type = struct_value () [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.9c1: <witness> = impl_witness imports.%Copy.impl_witness_table.296 [concrete]
// CHECK:STDOUT:   %Copy.facet.767: %Copy.type = facet_value bool, (%Copy.impl_witness.9c1) [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %x.param_patt.37d: %pattern_type.831 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.e47: %pattern_type.831 = wrapper_binding_pattern x, %x.param_patt.37d [concrete]
// CHECK:STDOUT:   %Wrap.specific_fn: <specific function> = specific_function %Wrap, @Wrap(%Copy.facet.767) [concrete]
// CHECK:STDOUT:   %complete_type.127: <witness> = complete_type_witness bool [concrete]
// CHECK:STDOUT:   %complete_type.844: <witness> = complete_type_witness %struct_type.a.k.970 [concrete]
// CHECK:STDOUT:   %s.patt.d47: %pattern_type.388 = value_binding_pattern s [concrete]
// CHECK:STDOUT:   %struct_type.a.k.50c: type = struct_type {.a: bool, .k: Core.IntLiteral} [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.loc8 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.93a: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.767) [concrete]
// CHECK:STDOUT:   %.41c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.93a, %Copy.facet.767 [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c66: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.0fb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c66, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.ec0, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.87c: %Copy.type = facet_value %struct_type.a.k.970, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Dup.specific_fn.bd4: <specific function> = specific_function %Dup, @Dup(%Copy.facet.87c) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.import_ref.9c3: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.296 = impl_witness_table (%Core.import_ref.9c3), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Wrap.decl: %Wrap.type = fn_decl @Wrap [concrete = constants.%Wrap] {
// CHECK:STDOUT:     %T.patt.loc6_10.1: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc6_10.2 (constants.%T.patt.b0b)]
// CHECK:STDOUT:     %x.param_patt.loc6_24.1: @Wrap.%pattern_type.loc6_24 (%pattern_type.4af751.2) = value_param_pattern [symbolic = %x.param_patt.loc6_24.2 (constants.%x.param_patt.205)]
// CHECK:STDOUT:     %x.patt.loc6_24.1: @Wrap.%pattern_type.loc6_24 (%pattern_type.4af751.2) = wrapper_binding_pattern x, %x.param_patt.loc6_24.1 [symbolic = %x.patt.loc6_24.2 (constants.%x.patt.422)]
// CHECK:STDOUT:     %return.param_patt.loc6_47.1: @Wrap.%pattern_type.loc6_47 (%pattern_type.80f) = out_param_pattern [symbolic = %return.param_patt.loc6_47.2 (constants.%return.param_patt.596)]
// CHECK:STDOUT:     %return.patt.loc6_29.1: @Wrap.%pattern_type.loc6_47 (%pattern_type.80f) = return_slot_pattern %return.param_patt.loc6_47.1, %struct_type.a.k.loc6_47.2 [symbolic = %return.patt.loc6_29.2 (constants.%return.patt.940)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref.loc6_37: %Copy.type = name_ref T, %T.loc6_10.2 [symbolic = %T.loc6_10.1 (constants.%T.dd2)]
// CHECK:STDOUT:     %T.as_type.loc6_37: type = facet_access_type %T.ref.loc6_37 [symbolic = %T.as_type.loc6_26.1 (constants.%T.as_type)]
// CHECK:STDOUT:     %.loc6_37: type = converted %T.ref.loc6_37, %T.as_type.loc6_37 [symbolic = %T.as_type.loc6_26.1 (constants.%T.as_type)]
// CHECK:STDOUT:     %i32.loc6: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %struct_type.a.k.loc6_47.2: type = struct_type {.a: @Wrap.%T.as_type.loc6_26.1 (%T.as_type), .k: %i32} [symbolic = %struct_type.a.k.loc6_47.1 (constants.%struct_type.a.k.b7e)]
// CHECK:STDOUT:     %.loc6_47.3: Core.Form = init_form %struct_type.a.k.loc6_47.2 [symbolic = %.loc6_47.2 (constants.%.3cc)]
// CHECK:STDOUT:     %.loc6_16: type = splice_block %Copy.ref [concrete = constants.%Copy.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc6_10.2: %Copy.type = symbolic_binding T, 0 [symbolic = %T.loc6_10.1 (constants.%T.dd2)]
// CHECK:STDOUT:     %x.param: @Wrap.%T.as_type.loc6_26.1 (%T.as_type) = value_param call_param0
// CHECK:STDOUT:     %.loc6_26.1: type = splice_block %.loc6_26.2 [symbolic = %T.as_type.loc6_26.1 (constants.%T.as_type)] {
// CHECK:STDOUT:       %T.ref.loc6_26: %Copy.type = name_ref T, %T.loc6_10.2 [symbolic = %T.loc6_10.1 (constants.%T.dd2)]
// CHECK:STDOUT:       %T.as_type.loc6_26.2: type = facet_access_type %T.ref.loc6_26 [symbolic = %T.as_type.loc6_26.1 (constants.%T.as_type)]
// CHECK:STDOUT:       %.loc6_26.2: type = converted %T.ref.loc6_26, %T.as_type.loc6_26.2 [symbolic = %T.as_type.loc6_26.1 (constants.%T.as_type)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @Wrap.%T.as_type.loc6_26.1 (%T.as_type) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref @Wrap.%struct_type.a.k.loc6_47.1 (%struct_type.a.k.b7e) = out_param call_param1
// CHECK:STDOUT:     %return: ref @Wrap.%struct_type.a.k.loc6_47.1 (%struct_type.a.k.b7e) = return_slot %return.param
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
// CHECK:STDOUT:   %T.patt.loc6_10.2: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc6_10.2 (constants.%T.patt.b0b)]
// CHECK:STDOUT:   %T.loc6_10.1: %Copy.type = symbolic_binding T, 0 [symbolic = %T.loc6_10.1 (constants.%T.dd2)]
// CHECK:STDOUT:   %T.as_type.loc6_26.1: type = facet_access_type %T.loc6_10.1 [symbolic = %T.as_type.loc6_26.1 (constants.%T.as_type)]
// CHECK:STDOUT:   %pattern_type.loc6_24: type = pattern_type %T.as_type.loc6_26.1 [symbolic = %pattern_type.loc6_24 (constants.%pattern_type.4af751.2)]
// CHECK:STDOUT:   %x.param_patt.loc6_24.2: @Wrap.%pattern_type.loc6_24 (%pattern_type.4af751.2) = value_param_pattern [symbolic = %x.param_patt.loc6_24.2 (constants.%x.param_patt.205)]
// CHECK:STDOUT:   %x.patt.loc6_24.2: @Wrap.%pattern_type.loc6_24 (%pattern_type.4af751.2) = wrapper_binding_pattern x, %x.param_patt.loc6_24.2 [symbolic = %x.patt.loc6_24.2 (constants.%x.patt.422)]
// CHECK:STDOUT:   %struct_type.a.k.loc6_47.1: type = struct_type {.a: @Wrap.%T.as_type.loc6_26.1 (%T.as_type), .k: %i32} [symbolic = %struct_type.a.k.loc6_47.1 (constants.%struct_type.a.k.b7e)]
// CHECK:STDOUT:   %.loc6_47.2: Core.Form = init_form %struct_type.a.k.loc6_47.1 [symbolic = %.loc6_47.2 (constants.%.3cc)]
// CHECK:STDOUT:   %pattern_type.loc6_47: type = pattern_type %struct_type.a.k.loc6_47.1 [symbolic = %pattern_type.loc6_47 (constants.%pattern_type.80f)]
// CHECK:STDOUT:   %return.param_patt.loc6_47.2: @Wrap.%pattern_type.loc6_47 (%pattern_type.80f) = out_param_pattern [symbolic = %return.param_patt.loc6_47.2 (constants.%return.param_patt.596)]
// CHECK:STDOUT:   %return.patt.loc6_29.2: @Wrap.%pattern_type.loc6_47 (%pattern_type.80f) = return_slot_pattern %return.param_patt.loc6_47.2, %struct_type.a.k.loc6_47.1 [symbolic = %return.patt.loc6_29.2 (constants.%return.patt.940)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc6_24: <witness> = require_complete_type %T.as_type.loc6_26.1 [symbolic = %require_complete.loc6_24 (constants.%require_complete.c97)]
// CHECK:STDOUT:   %require_complete.loc6_29: <witness> = require_complete_type %struct_type.a.k.loc6_47.1 [symbolic = %require_complete.loc6_29 (constants.%require_complete.485)]
// CHECK:STDOUT:   %s.patt.loc7_8.2: @Wrap.%pattern_type.loc6_47 (%pattern_type.80f) = value_binding_pattern s [symbolic = %s.patt.loc7_8.2 (constants.%s.patt.2f6)]
// CHECK:STDOUT:   %struct_type.a.k.loc7_44: type = struct_type {.a: @Wrap.%T.as_type.loc6_26.1 (%T.as_type), .k: Core.IntLiteral} [symbolic = %struct_type.a.k.loc7_44 (constants.%struct_type.a.k.5ca)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %struct_type.a.k.loc6_47.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.ae3)]
// CHECK:STDOUT:   %Copy.facet.loc8_15.3: %Copy.type = facet_value %struct_type.a.k.loc6_47.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet.loc8_15.3 (constants.%Copy.facet.cf8)]
// CHECK:STDOUT:   %Dup.specific_fn.loc8_10.2: <specific function> = specific_function constants.%Dup, @Dup(%Copy.facet.loc8_15.3) [symbolic = %Dup.specific_fn.loc8_10.2 (constants.%Dup.specific_fn.d1f)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @Wrap.%T.as_type.loc6_26.1 (%T.as_type)) -> out %return.param: @Wrap.%struct_type.a.k.loc6_47.1 (%struct_type.a.k.b7e) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: @Wrap.%T.as_type.loc6_26.1 (%T.as_type) = name_ref x, %x
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %.loc7_44.1: @Wrap.%struct_type.a.k.loc7_44 (%struct_type.a.k.5ca) = struct_literal (%x.ref, %int_1)
// CHECK:STDOUT:     %impl.elem0: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:     %bound_method.loc7_44.1: <bound method> = bound_method %int_1, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc7_44.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc7_44.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:     %.loc7_44.2: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:     %.loc7_44.3: %i32 = converted %int_1, %.loc7_44.2 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:     %struct: @Wrap.%struct_type.a.k.loc6_47.1 (%struct_type.a.k.b7e) = struct_value (%x.ref, %.loc7_44.3)
// CHECK:STDOUT:     %.loc7_44.4: @Wrap.%struct_type.a.k.loc6_47.1 (%struct_type.a.k.b7e) = converted %.loc7_44.1, %struct
// CHECK:STDOUT:     %.loc7_25: type = splice_block %struct_type.a.k.loc7_25 [symbolic = %struct_type.a.k.loc6_47.1 (constants.%struct_type.a.k.b7e)] {
// CHECK:STDOUT:       %T.ref.loc7: %Copy.type = name_ref T, %T.loc6_10.2 [symbolic = %T.loc6_10.1 (constants.%T.dd2)]
// CHECK:STDOUT:       %T.as_type.loc7: type = facet_access_type %T.ref.loc7 [symbolic = %T.as_type.loc6_26.1 (constants.%T.as_type)]
// CHECK:STDOUT:       %.loc7_15: type = converted %T.ref.loc7, %T.as_type.loc7 [symbolic = %T.as_type.loc6_26.1 (constants.%T.as_type)]
// CHECK:STDOUT:       %i32.loc7: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %struct_type.a.k.loc7_25: type = struct_type {.a: @Wrap.%T.as_type.loc6_26.1 (%T.as_type), .k: %i32} [symbolic = %struct_type.a.k.loc6_47.1 (constants.%struct_type.a.k.b7e)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %s: @Wrap.%struct_type.a.k.loc6_47.1 (%struct_type.a.k.b7e) = wrapper_binding s, %.loc7_44.4
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %s.patt.loc7_8.1: @Wrap.%pattern_type.loc6_47 (%pattern_type.80f) = value_binding_pattern s [symbolic = %s.patt.loc7_8.2 (constants.%s.patt.2f6)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Dup.ref: %Dup.type = name_ref Dup, file.%Dup.decl [concrete = constants.%Dup]
// CHECK:STDOUT:     %s.ref: @Wrap.%struct_type.a.k.loc6_47.1 (%struct_type.a.k.b7e) = name_ref s, %s
// CHECK:STDOUT:     %Copy.facet.loc8_15.1: %Copy.type = facet_value constants.%struct_type.a.k.b7e, (constants.%Copy.lookup_impl_witness.ae3) [symbolic = %Copy.facet.loc8_15.3 (constants.%Copy.facet.cf8)]
// CHECK:STDOUT:     %.loc8_15.1: %Copy.type = converted constants.%struct_type.a.k.b7e, %Copy.facet.loc8_15.1 [symbolic = %Copy.facet.loc8_15.3 (constants.%Copy.facet.cf8)]
// CHECK:STDOUT:     %Copy.facet.loc8_15.2: %Copy.type = facet_value constants.%struct_type.a.k.b7e, (constants.%Copy.lookup_impl_witness.ae3) [symbolic = %Copy.facet.loc8_15.3 (constants.%Copy.facet.cf8)]
// CHECK:STDOUT:     %.loc8_15.2: %Copy.type = converted constants.%struct_type.a.k.b7e, %Copy.facet.loc8_15.2 [symbolic = %Copy.facet.loc8_15.3 (constants.%Copy.facet.cf8)]
// CHECK:STDOUT:     %Dup.specific_fn.loc8_10.1: <specific function> = specific_function %Dup.ref, @Dup(constants.%Copy.facet.cf8) [symbolic = %Dup.specific_fn.loc8_10.2 (constants.%Dup.specific_fn.d1f)]
// CHECK:STDOUT:     %.loc6_47.1: ref @Wrap.%struct_type.a.k.loc6_47.1 (%struct_type.a.k.b7e) = splice_block %return.param {}
// CHECK:STDOUT:     %Dup.call: init @Wrap.%struct_type.a.k.loc6_47.1 (%struct_type.a.k.b7e) to %.loc6_47.1 = call %Dup.specific_fn.loc8_10.1(%s.ref)
// CHECK:STDOUT:     return %Dup.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @CallWrap() -> out %return.param: %struct_type.a.k.970 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Wrap.ref: %Wrap.type = name_ref Wrap, file.%Wrap.decl [concrete = constants.%Wrap]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %Copy.facet.loc12_19.1: %Copy.type = facet_value bool, (constants.%Copy.impl_witness.9c1) [concrete = constants.%Copy.facet.767]
// CHECK:STDOUT:   %.loc12_19.1: %Copy.type = converted bool, %Copy.facet.loc12_19.1 [concrete = constants.%Copy.facet.767]
// CHECK:STDOUT:   %Copy.facet.loc12_19.2: %Copy.type = facet_value bool, (constants.%Copy.impl_witness.9c1) [concrete = constants.%Copy.facet.767]
// CHECK:STDOUT:   %.loc12_19.2: %Copy.type = converted bool, %Copy.facet.loc12_19.2 [concrete = constants.%Copy.facet.767]
// CHECK:STDOUT:   %Wrap.specific_fn: <specific function> = specific_function %Wrap.ref, @Wrap(constants.%Copy.facet.767) [concrete = constants.%Wrap.specific_fn]
// CHECK:STDOUT:   %.loc11_36.1: ref %struct_type.a.k.970 = splice_block %return.param {}
// CHECK:STDOUT:   %Wrap.call: init %struct_type.a.k.970 to %.loc11_36.1 = call %Wrap.specific_fn(%true)
// CHECK:STDOUT:   return %Wrap.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Copy.WithSelf.Op.loc8(%self.param: %struct_type.a.k.970) -> out %return.param: %struct_type.a.k.970 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc8_15.1: bool = struct_access %self.param, element0
// CHECK:STDOUT:   %impl.elem0.loc8_15.1: %.41c = impl_witness_access constants.%Copy.impl_witness.9c1, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc8_15.1: <bound method> = bound_method %.loc8_15.1, %impl.elem0.loc8_15.1
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call: init bool = call %bound_method.loc8_15.1(%.loc8_15.1)
// CHECK:STDOUT:   %.loc8_15.2: ref bool = struct_access %return.param, element0
// CHECK:STDOUT:   %.loc8_15.3: init bool to %.loc8_15.2 = in_place_init %bool.as.Copy.impl.Op.call
// CHECK:STDOUT:   %.loc8_15.4: %i32 = struct_access %self.param, element1
// CHECK:STDOUT:   %impl.elem0.loc8_15.2: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc8_15.2: <bound method> = bound_method %.loc8_15.4, %impl.elem0.loc8_15.2
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0.loc8_15.2, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_15.3: <bound method> = bound_method %.loc8_15.4, %specific_fn
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc8_15.3(%.loc8_15.4)
// CHECK:STDOUT:   %.loc8_15.5: ref %i32 = struct_access %return.param, element1
// CHECK:STDOUT:   %.loc8_15.6: init %i32 to %.loc8_15.5 = in_place_init %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %.loc8_15.7: init %struct_type.a.k.970 to %return.param = struct_init (%.loc8_15.3, %.loc8_15.6)
// CHECK:STDOUT:   %.loc8_15.8: init %struct_type.a.k.970 = converted %self.param, %.loc8_15.7
// CHECK:STDOUT:   return %.loc8_15.8 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Wrap(constants.%T.dd2) {
// CHECK:STDOUT:   %T.patt.loc6_10.2 => constants.%T.patt.b0b
// CHECK:STDOUT:   %T.loc6_10.1 => constants.%T.dd2
// CHECK:STDOUT:   %T.as_type.loc6_26.1 => constants.%T.as_type
// CHECK:STDOUT:   %pattern_type.loc6_24 => constants.%pattern_type.4af751.2
// CHECK:STDOUT:   %x.param_patt.loc6_24.2 => constants.%x.param_patt.205
// CHECK:STDOUT:   %x.patt.loc6_24.2 => constants.%x.patt.422
// CHECK:STDOUT:   %struct_type.a.k.loc6_47.1 => constants.%struct_type.a.k.b7e
// CHECK:STDOUT:   %.loc6_47.2 => constants.%.3cc
// CHECK:STDOUT:   %pattern_type.loc6_47 => constants.%pattern_type.80f
// CHECK:STDOUT:   %return.param_patt.loc6_47.2 => constants.%return.param_patt.596
// CHECK:STDOUT:   %return.patt.loc6_29.2 => constants.%return.patt.940
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Wrap(constants.%Copy.facet.767) {
// CHECK:STDOUT:   %T.patt.loc6_10.2 => constants.%T.patt.b0b
// CHECK:STDOUT:   %T.loc6_10.1 => constants.%Copy.facet.767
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
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%custom_witness.bab
// CHECK:STDOUT:   %Copy.facet.loc8_15.3 => constants.%Copy.facet.87c
// CHECK:STDOUT:   %Dup.specific_fn.loc8_10.2 => constants.%Dup.specific_fn.bd4
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- user_impl.carbon = $user_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %struct_type.c.e36: type = struct_type {.c: %C} [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.a2c: <witness> = impl_witness @struct_type.c.as.Copy.impl.%Copy.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.06e: type = pattern_type %struct_type.c.e36 [concrete]
// CHECK:STDOUT:   %.52d: Core.Form = init_form %struct_type.c.e36 [concrete]
// CHECK:STDOUT:   %return.param_patt.67a: %pattern_type.06e = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.780: %pattern_type.06e = return_slot_pattern %return.param_patt.67a, %struct_type.c.e36 [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %struct_type.c.e36, (%Copy.impl_witness.a2c) [concrete]
// CHECK:STDOUT:   %Dup.type: type = fn_type @Dup [concrete]
// CHECK:STDOUT:   %Dup: %Dup.type = struct_value () [concrete]
// CHECK:STDOUT:   %s.param_patt: %pattern_type.06e = value_param_pattern [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.06e = wrapper_binding_pattern s, %s.param_patt [concrete]
// CHECK:STDOUT:   %UsesImpl.type: type = fn_type @UsesImpl [concrete]
// CHECK:STDOUT:   %UsesImpl: %UsesImpl.type = struct_value () [concrete]
// CHECK:STDOUT:   %Dup.specific_fn: <specific function> = specific_function %Dup, @Dup(%Copy.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %UsesImpl.decl: %UsesImpl.type = fn_decl @UsesImpl [concrete = constants.%UsesImpl] {
// CHECK:STDOUT:     %s.param_patt: %pattern_type.06e = value_param_pattern [concrete = constants.%s.param_patt]
// CHECK:STDOUT:     %s.patt: %pattern_type.06e = wrapper_binding_pattern s, %s.param_patt [concrete = constants.%s.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.06e = out_param_pattern [concrete = constants.%return.param_patt.67a]
// CHECK:STDOUT:     %return.patt: %pattern_type.06e = return_slot_pattern %return.param_patt, %struct_type.c.loc21_34 [concrete = constants.%return.patt.780]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %C.ref.loc21_33: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %struct_type.c.loc21_34: type = struct_type {.c: %C} [concrete = constants.%struct_type.c.e36]
// CHECK:STDOUT:     %.loc21_34.2: Core.Form = init_form %struct_type.c.loc21_34 [concrete = constants.%.52d]
// CHECK:STDOUT:     %s.param: %struct_type.c.e36 = value_param call_param0
// CHECK:STDOUT:     %.loc21_22: type = splice_block %struct_type.c.loc21_22 [concrete = constants.%struct_type.c.e36] {
// CHECK:STDOUT:       %C.ref.loc21_21: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %struct_type.c.loc21_22: type = struct_type {.c: %C} [concrete = constants.%struct_type.c.e36]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %s: %struct_type.c.e36 = wrapper_binding s, %s.param
// CHECK:STDOUT:     %return.param: ref %struct_type.c.e36 = out_param call_param1
// CHECK:STDOUT:     %return: ref %struct_type.c.e36 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @UsesImpl(%s.param: %struct_type.c.e36) -> out %return.param: %struct_type.c.e36 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Dup.ref: %Dup.type = name_ref Dup, file.%Dup.decl [concrete = constants.%Dup]
// CHECK:STDOUT:   %s.ref: %struct_type.c.e36 = name_ref s, %s
// CHECK:STDOUT:   %Copy.facet.loc22_15.1: %Copy.type = facet_value constants.%struct_type.c.e36, (constants.%Copy.impl_witness.a2c) [concrete = constants.%Copy.facet]
// CHECK:STDOUT:   %.loc22_15.1: %Copy.type = converted constants.%struct_type.c.e36, %Copy.facet.loc22_15.1 [concrete = constants.%Copy.facet]
// CHECK:STDOUT:   %Copy.facet.loc22_15.2: %Copy.type = facet_value constants.%struct_type.c.e36, (constants.%Copy.impl_witness.a2c) [concrete = constants.%Copy.facet]
// CHECK:STDOUT:   %.loc22_15.2: %Copy.type = converted constants.%struct_type.c.e36, %Copy.facet.loc22_15.2 [concrete = constants.%Copy.facet]
// CHECK:STDOUT:   %Dup.specific_fn: <specific function> = specific_function %Dup.ref, @Dup(constants.%Copy.facet) [concrete = constants.%Dup.specific_fn]
// CHECK:STDOUT:   %.loc21_34.1: ref %struct_type.c.e36 = splice_block %return.param {}
// CHECK:STDOUT:   %Dup.call: init %struct_type.c.e36 to %.loc21_34.1 = call %Dup.specific_fn(%s.ref)
// CHECK:STDOUT:   return %Dup.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
