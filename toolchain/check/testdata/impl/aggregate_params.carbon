// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/aggregate_params.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/aggregate_params.carbon

// --- impl.carbon

library "[[@TEST_NAME]]";

interface I(T: type) {
  fn Same(self, {.a = a: T, .b = (b: T, c: i32)}) -> i32;
  fn Bound(self, {.a = a: T, .b = b: i32}) -> i32;
  fn Unbound(self, t: (T, i32)) -> i32;
  fn Converted(self, (a: i32, b: i32)) -> i64;
}

class C {}

// `Same` is used as it is. The others have a thunk with the parameters of the
// interface.
impl forall [T: Core.Copy] C as I(T) {
  fn Same(unused self, {.a = unused a: T, .b = (unused b: T, c: i32)}) -> i32 {
    return c;
  }
  fn Bound(unused self, s: {.a: T, .b: i32}) -> i32 { return s.b; }
  fn Unbound(unused self, (unused a: T, b: i32)) -> i32 { return b; }
  fn Converted(unused self, (var a: i64, b: i32)) -> i64 {
    a = b;
    return a;
  }
}

fn Call(c: C) -> i64 {
  c.(I(bool).Same)({.a = true, .b = (false, 1)});
  c.(I(bool).Bound)({.a = true, .b = 1});
  c.(I(bool).Unbound)((true, 1));
  return c.(I(bool).Converted)((1, 2));
}

// --- import_interface.carbon

library "[[@TEST_NAME]]";

import library "impl";

class D {}

//@dump-sem-ir-begin
impl D as I(bool) {
  fn Same(unused self, {.a = unused a: bool, .b = (unused b: bool, c: i32)})
      -> i32 {
    return c;
  }
  fn Bound(unused self, s: {.a: bool, .b: i32}) -> i32 { return s.b; }
  fn Unbound(unused self, (unused a: bool, b: i32)) -> i32 { return b; }
  fn Converted(unused self, (var a: i64, b: i32)) -> i64 {
    a = b;
    return a;
  }
}
//@dump-sem-ir-end

// --- fail_mismatch.carbon

library "[[@TEST_NAME]]";

interface I {
  // CHECK:STDERR:        ╭─┤ fail_mismatch.carbon:[[@LINE+15]]:19
  // CHECK:STDERR: ->     │   fn Fields(self, {.a = a: i32});
  // CHECK:STDERR:        ·   ───────────────┬┳━━━━━━━━━━━━──
  // CHECK:STDERR:        ·                  │┗━━┫ error: struct `{.b: i32}` has no field named `a`
  // CHECK:STDERR:        ·                  │   ┃        [StructInitUnexpectedFieldInLiteral]
  // CHECK:STDERR:        ·                  ╰─────┤ while building thunk to match the signature of this
  // CHECK:STDERR:        ·                        │ function
  // CHECK:STDERR:        ·                        │ [ThunkSignature]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   fn Fields(unused self, {.b = unused b: i32}) {}
  // CHECK:STDERR:        ·                          ──────────┬─────────
  // CHECK:STDERR:        ·                                    ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                       │ [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Fields(self, {.a = a: i32});
  fn Elements(self, (a: i32, b: i32));
}

class C {}

impl C as I {
  fn Fields(unused self, {.b = unused b: i32}) {}
  // CHECK:STDERR:        ╭─┤ fail_mismatch.carbon:[[@LINE+15]]:28
  // CHECK:STDERR:        │   fn Elements(self, (a: i32, b: i32));
  // CHECK:STDERR:        ·   ─────────────┬──────────────────────
  // CHECK:STDERR:        ·                ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·                   │ [ThunkSignature]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn Elements(unused self, (unused a: i32, unused b: i32, unused c: i32)) {}
  // CHECK:STDERR:        ·                            ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                            ┗━━┫ error: tuple pattern expects 3 elements, but
  // CHECK:STDERR:        ·                            │  ┃        tuple literal has 2
  // CHECK:STDERR:        ·                            │  ┃        [TuplePatternSizeDoesntMatchLiteral]
  // CHECK:STDERR:        ·                            ╰────┤ initializing function parameter
  // CHECK:STDERR:        ·                                 │ [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Elements(unused self, (unused a: i32, unused b: i32, unused c: i32)) {}
}

// CHECK:STDOUT: --- import_interface.carbon = $import_interface
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %I.type.335: type = generic_interface_type @I [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %I.generic: %I.type.335 = struct_value () [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %I.type.951: type = facet_type <@I, @I(%T.d9f)> [symbolic]
// CHECK:STDOUT:   %Self.fbb: %I.type.951 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %I.WithSelf.Converted.type.cf2: type = fn_type @I.WithSelf.Converted, @I.WithSelf(%T.d9f, %Self.fbb) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.Converted.3a6: %I.WithSelf.Converted.type.cf2 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %return.param_patt.e00: %pattern_type.c0e = out_param_pattern [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %b.param_patt.1a2: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.3ca: %pattern_type.d94 = wrapper_binding_pattern b, %b.param_patt.1a2 [concrete]
// CHECK:STDOUT:   %.baa: Core.Form = init_form %i64 [concrete]
// CHECK:STDOUT:   %I.WithSelf.Unbound.type.80a: type = fn_type @I.WithSelf.Unbound, @I.WithSelf(%T.d9f, %Self.fbb) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.Unbound.268: %I.WithSelf.Unbound.type.80a = struct_value () [symbolic]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %I.WithSelf.Bound.type.904: type = fn_type @I.WithSelf.Bound, @I.WithSelf(%T.d9f, %Self.fbb) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.Bound.625: %I.WithSelf.Bound.type.904 = struct_value () [symbolic]
// CHECK:STDOUT:   %c.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.d94 = wrapper_binding_pattern c, %c.param_patt [concrete]
// CHECK:STDOUT:   %I.type.939: type = facet_type <@I, @I(bool)> [concrete]
// CHECK:STDOUT:   %.34e: <witness> = impl_self_witness %D, @I, @I(bool) [symbolic_self]
// CHECK:STDOUT:   %I.impl_witness: <witness> = impl_witness @D.as.I.impl.%I.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.d8d: type = pattern_type %D [concrete]
// CHECK:STDOUT:   %self.param_patt.f16: %pattern_type.d8d = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.752: %pattern_type.d8d = wrapper_binding_pattern self, %self.param_patt.f16 [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %a.param_patt.17f: %pattern_type.831 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.714: %pattern_type.831 = wrapper_binding_pattern a, %a.param_patt.17f [concrete]
// CHECK:STDOUT:   %b.param_patt.792: %pattern_type.831 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.d80: %pattern_type.831 = wrapper_binding_pattern b, %b.param_patt.792 [concrete]
// CHECK:STDOUT:   %tuple.type.02f: type = tuple_type (bool, %i32) [concrete]
// CHECK:STDOUT:   %pattern_type.266: type = pattern_type %tuple.type.02f [concrete]
// CHECK:STDOUT:   %.09b: %pattern_type.266 = tuple_pattern (%b.patt.d80, %c.patt) [concrete]
// CHECK:STDOUT:   %struct_type.a.b.f60: type = struct_type {.a: bool, .b: %tuple.type.02f} [concrete]
// CHECK:STDOUT:   %pattern_type.785: type = pattern_type %struct_type.a.b.f60 [concrete]
// CHECK:STDOUT:   %.5f5: %pattern_type.785 = struct_pattern (%a.patt.714, %.09b), false [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %D.as.I.impl.Same.type: type = fn_type @D.as.I.impl.Same [concrete]
// CHECK:STDOUT:   %D.as.I.impl.Same: %D.as.I.impl.Same.type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.a.b.b1a: type = struct_type {.a: bool, .b: %i32} [concrete]
// CHECK:STDOUT:   %pattern_type.a37: type = pattern_type %struct_type.a.b.b1a [concrete]
// CHECK:STDOUT:   %s.param_patt: %pattern_type.a37 = value_param_pattern [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.a37 = wrapper_binding_pattern s, %s.param_patt [concrete]
// CHECK:STDOUT:   %D.as.I.impl.Bound.type.530c62.1: type = fn_type @D.as.I.impl.Bound.loc14_56.1 [concrete]
// CHECK:STDOUT:   %D.as.I.impl.Bound.2d03d6.1: %D.as.I.impl.Bound.type.530c62.1 = struct_value () [concrete]
// CHECK:STDOUT:   %.2c8: %pattern_type.266 = tuple_pattern (%a.patt.714, %b.patt.3ca) [concrete]
// CHECK:STDOUT:   %D.as.I.impl.Unbound.type.97af54.1: type = fn_type @D.as.I.impl.Unbound.loc15_60.1 [concrete]
// CHECK:STDOUT:   %D.as.I.impl.Unbound.f15262.1: %D.as.I.impl.Unbound.type.97af54.1 = struct_value () [concrete]
// CHECK:STDOUT:   %a.patt.dfd: %pattern_type.c0e = ref_binding_pattern a [concrete]
// CHECK:STDOUT:   %a.param_patt.584: %pattern_type.c0e = var_param_pattern %a.patt.dfd [concrete]
// CHECK:STDOUT:   %tuple.type.040: type = tuple_type (%i64, %i32) [concrete]
// CHECK:STDOUT:   %pattern_type.5d4: type = pattern_type %tuple.type.040 [concrete]
// CHECK:STDOUT:   %.0e8: %pattern_type.5d4 = tuple_pattern (%a.param_patt.584, %b.patt.3ca) [concrete]
// CHECK:STDOUT:   %return.patt.e8c: %pattern_type.c0e = return_slot_pattern %return.param_patt.e00, %i64 [concrete]
// CHECK:STDOUT:   %D.as.I.impl.Converted.type.f62b50.1: type = fn_type @D.as.I.impl.Converted.loc16_58.1 [concrete]
// CHECK:STDOUT:   %D.as.I.impl.Converted.a9449c.1: %D.as.I.impl.Converted.type.f62b50.1 = struct_value () [concrete]
// CHECK:STDOUT:   %I.facet: %I.type.939 = facet_value %D, (%I.impl_witness) [concrete]
// CHECK:STDOUT:   %D.as.I.impl.Bound.type.530c62.2: type = fn_type @D.as.I.impl.Bound.loc14_56.2 [concrete]
// CHECK:STDOUT:   %D.as.I.impl.Bound.2d03d6.2: %D.as.I.impl.Bound.type.530c62.2 = struct_value () [concrete]
// CHECK:STDOUT:   %D.as.I.impl.Unbound.type.97af54.2: type = fn_type @D.as.I.impl.Unbound.loc15_60.2 [concrete]
// CHECK:STDOUT:   %D.as.I.impl.Unbound.f15262.2: %D.as.I.impl.Unbound.type.97af54.2 = struct_value () [concrete]
// CHECK:STDOUT:   %D.as.I.impl.Converted.type.f62b50.2: type = fn_type @D.as.I.impl.Converted.loc16_58.2 [concrete]
// CHECK:STDOUT:   %D.as.I.impl.Converted.a9449c.2: %D.as.I.impl.Converted.type.f62b50.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn.e71: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.type.496: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.c4bff0.1: type = fn_type @Int.as.AssignWith.impl.Op.2, @Int.as.AssignWith.impl.713(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.790324.1: %Int.as.AssignWith.impl.Op.type.c4bff0.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.c4bff0.2: type = fn_type @Int.as.AssignWith.impl.Op.3, @Int.as.AssignWith.impl.713(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.790324.2: %Int.as.AssignWith.impl.Op.type.c4bff0.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.2: type = class_type @Int, @Int(%To) [symbolic]
// CHECK:STDOUT:   %facet_type.e61: type = facet_type <@IntFitsIn, @IntFitsIn(%Int.f670f2.2) & @AnyInt> [symbolic]
// CHECK:STDOUT:   %From.776: %facet_type.e61 = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.021: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%To, %From.776) [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.c43: %From.as_type.as.ImplicitAs.impl.Convert.type.021 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.type.9fe: type = fn_type @Int.as.AnyInt.impl.AsInt, @Int.as.AnyInt.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.c51: %Int.as.AnyInt.impl.AsInt.type.9fe = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.47e: type = facet_type <@IntFitsIn, @IntFitsIn(%i64) & @AnyInt> [concrete]
// CHECK:STDOUT:   %custom_witness.824: <witness> = custom_witness (), @IntFitsIn, @IntFitsIn(%i64) [concrete]
// CHECK:STDOUT:   %AnyInt.impl_witness.5e0: <witness> = impl_witness imports.%AnyInt.impl_witness_table, @Int.as.AnyInt.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.47e = facet_value %i32, (%custom_witness.824, %AnyInt.impl_witness.5e0) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.97b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.883, @From.as_type.as.ImplicitAs.impl(%int_64, %facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.5a6 = facet_value %i32, (%ImplicitAs.impl_witness.97b) [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.13d: <witness> = impl_witness imports.%AssignWith.impl_witness_table.3c3, @Int.as.AssignWith.impl.713(%int_64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.856: %AssignWith.type.496 = facet_value %i64, (%AssignWith.impl_witness.13d) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.ad6: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.856) [concrete]
// CHECK:STDOUT:   %.e04: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.ad6, %AssignWith.facet.856 [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.cddb15.1: type = fn_type @Int.as.AssignWith.impl.Op.3, @Int.as.AssignWith.impl.713(%int_64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.9f64f4.1: %Int.as.AssignWith.impl.Op.type.cddb15.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.cddb15.2: type = fn_type @Int.as.AssignWith.impl.Op.2, @Int.as.AssignWith.impl.713(%int_64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.9f64f4.2: %Int.as.AssignWith.impl.Op.type.cddb15.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.576b6a.1: <specific function> = specific_function %Int.as.AssignWith.impl.Op.9f64f4.2, @Int.as.AssignWith.impl.Op.2(%int_64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.576b6a.2: <specific function> = specific_function %Int.as.AssignWith.impl.Op.9f64f4.1, @Int.as.AssignWith.impl.Op.3(%int_64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.41a: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.bad: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.41a, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.de7: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%int_64, %facet_value) [concrete]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.091: %From.as_type.as.ImplicitAs.impl.Convert.type.de7 = struct_value () [concrete]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %From.as_type.as.ImplicitAs.impl.Convert.091, @From.as_type.as.ImplicitAs.impl.Convert(%int_64, %facet_value) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.705: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.facet.46e: %Copy.type = facet_value %i64, (%Copy.impl_witness.705) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.751: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %.85d: type = fn_type_with_self_type %Copy.WithSelf.Op.type.751, %Copy.facet.46e [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.49e: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.7f0: %Int.as.Copy.impl.Op.type.49e = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn.a7e: <specific function> = specific_function %Int.as.Copy.impl.Op.7f0, @Int.as.Copy.impl.Op(%int_64) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.I: %I.type.335 = import_ref Main//impl, I, loaded [concrete = constants.%I.generic]
// CHECK:STDOUT:   %I.WithSelf.Converted.decl: @I.WithSelf.%I.WithSelf.Converted.type (%I.WithSelf.Converted.type.cf2) = fn_decl @I.WithSelf.Converted [symbolic = @I.WithSelf.%I.WithSelf.Converted (constants.%I.WithSelf.Converted.3a6)] {} {}
// CHECK:STDOUT:   %I.WithSelf.Unbound.decl: @I.WithSelf.%I.WithSelf.Unbound.type (%I.WithSelf.Unbound.type.80a) = fn_decl @I.WithSelf.Unbound [symbolic = @I.WithSelf.%I.WithSelf.Unbound (constants.%I.WithSelf.Unbound.268)] {} {}
// CHECK:STDOUT:   %I.WithSelf.Bound.decl: @I.WithSelf.%I.WithSelf.Bound.type (%I.WithSelf.Bound.type.904) = fn_decl @I.WithSelf.Bound [symbolic = @I.WithSelf.%I.WithSelf.Bound (constants.%I.WithSelf.Bound.625)] {} {}
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.07c: @Int.as.AssignWith.impl.713.%Int.as.AssignWith.impl.Op.type.2 (%Int.as.AssignWith.impl.Op.type.c4bff0.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.713.%Int.as.AssignWith.impl.Op.2 (constants.%Int.as.AssignWith.impl.Op.790324.1)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.3c3 = impl_witness_table (%Core.import_ref.07c), @Int.as.AssignWith.impl.713 [concrete]
// CHECK:STDOUT:   %Core.Op.f43: @Int.as.AssignWith.impl.713.%Int.as.AssignWith.impl.Op.type.1 (%Int.as.AssignWith.impl.Op.type.c4bff0.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AssignWith.impl.713.%Int.as.AssignWith.impl.Op.1 (constants.%Int.as.AssignWith.impl.Op.790324.2)]
// CHECK:STDOUT:   %Core.import_ref.043a: @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert.type (%From.as_type.as.ImplicitAs.impl.Convert.type.021) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert (constants.%From.as_type.as.ImplicitAs.impl.Convert.c43)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.883 = impl_witness_table (%Core.import_ref.043a), @From.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.f5f: Core.IntLiteral = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%N (constants.%N)]
// CHECK:STDOUT:   %Core.import_ref.e37: @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt.type (%Int.as.AnyInt.impl.AsInt.type.9fe) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt (constants.%Int.as.AnyInt.impl.AsInt.c51)]
// CHECK:STDOUT:   %AnyInt.impl_witness_table = impl_witness_table (%Core.import_ref.f5f, %Core.import_ref.e37), @Int.as.AnyInt.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @D.as.I.impl [concrete] {} {
// CHECK:STDOUT:     %D.ref: type = name_ref D, file.%D.decl [concrete = constants.%D]
// CHECK:STDOUT:     %I.ref: %I.type.335 = name_ref I, imports.%Main.I [concrete = constants.%I.generic]
// CHECK:STDOUT:     %.loc9: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %I.type: type = facet_type <@I, @I(bool)> [concrete = constants.%I.type.939]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc9: <witness> = impl_self_witness @D.as.I.impl.%D.ref, @I, @I(bool) [symbolic_self = constants.%.34e]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @D.as.I.impl: %D.ref as %I.type {
// CHECK:STDOUT:   %D.as.I.impl.Same.decl: %D.as.I.impl.Same.type = fn_decl @D.as.I.impl.Same [concrete = constants.%D.as.I.impl.Same] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.d8d = value_param_pattern [concrete = constants.%self.param_patt.f16]
// CHECK:STDOUT:     %self.patt: %pattern_type.d8d = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.752]
// CHECK:STDOUT:     %a.param_patt: %pattern_type.831 = value_param_pattern [concrete = constants.%a.param_patt.17f]
// CHECK:STDOUT:     %a.patt: %pattern_type.831 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.714]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.831 = value_param_pattern [concrete = constants.%b.param_patt.792]
// CHECK:STDOUT:     %b.patt: %pattern_type.831 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.d80]
// CHECK:STDOUT:     %c.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%c.param_patt]
// CHECK:STDOUT:     %c.patt: %pattern_type.d94 = wrapper_binding_pattern c, %c.param_patt [concrete = constants.%c.patt]
// CHECK:STDOUT:     %.loc10_74: %pattern_type.266 = tuple_pattern (%b.patt, %c.patt) [concrete = constants.%.09b]
// CHECK:STDOUT:     %.loc10_75: %pattern_type.785 = struct_pattern (%a.patt, %.loc10_74), false [concrete = constants.%.5f5]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc11 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc11: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc11: Core.Form = init_form %i32.loc11 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %self.param: %D = value_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, @D.as.I.impl.%D.ref [concrete = constants.%D]
// CHECK:STDOUT:     %self: %D = wrapper_binding self, %self.param
// CHECK:STDOUT:     %a.param: bool = value_param call_param1
// CHECK:STDOUT:     %.loc10_40: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %a: bool = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: bool = value_param call_param2
// CHECK:STDOUT:     %.loc10_62: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %b: bool = wrapper_binding b, %b.param
// CHECK:STDOUT:     %c.param: %i32 = value_param call_param3
// CHECK:STDOUT:     %i32.loc10: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %c: %i32 = wrapper_binding c, %c.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param4
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %D.as.I.impl.Bound.decl.loc14_56.1: %D.as.I.impl.Bound.type.530c62.1 = fn_decl @D.as.I.impl.Bound.loc14_56.1 [concrete = constants.%D.as.I.impl.Bound.2d03d6.1] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.d8d = value_param_pattern [concrete = constants.%self.param_patt.f16]
// CHECK:STDOUT:     %self.patt: %pattern_type.d8d = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.752]
// CHECK:STDOUT:     %s.param_patt: %pattern_type.a37 = value_param_pattern [concrete = constants.%s.param_patt]
// CHECK:STDOUT:     %s.patt: %pattern_type.a37 = wrapper_binding_pattern s, %s.param_patt [concrete = constants.%s.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc14_52 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc14_52: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc14_52: Core.Form = init_form %i32.loc14_52 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %self.param: %D = value_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, @D.as.I.impl.%D.ref [concrete = constants.%D]
// CHECK:STDOUT:     %self: %D = wrapper_binding self, %self.param
// CHECK:STDOUT:     %s.param: %struct_type.a.b.b1a = value_param call_param1
// CHECK:STDOUT:     %.loc14_46: type = splice_block %struct_type.a.b [concrete = constants.%struct_type.a.b.b1a] {
// CHECK:STDOUT:       %.loc14_33: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:       %i32.loc14_43: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %struct_type.a.b: type = struct_type {.a: bool, .b: %i32} [concrete = constants.%struct_type.a.b.b1a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %s: %struct_type.a.b.b1a = wrapper_binding s, %s.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param2
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %D.as.I.impl.Unbound.decl.loc15_60.1: %D.as.I.impl.Unbound.type.97af54.1 = fn_decl @D.as.I.impl.Unbound.loc15_60.1 [concrete = constants.%D.as.I.impl.Unbound.f15262.1] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.d8d = value_param_pattern [concrete = constants.%self.param_patt.f16]
// CHECK:STDOUT:     %self.patt: %pattern_type.d8d = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.752]
// CHECK:STDOUT:     %a.param_patt: %pattern_type.831 = value_param_pattern [concrete = constants.%a.param_patt.17f]
// CHECK:STDOUT:     %a.patt: %pattern_type.831 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.714]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%b.param_patt.1a2]
// CHECK:STDOUT:     %b.patt: %pattern_type.d94 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.3ca]
// CHECK:STDOUT:     %.loc15_50: %pattern_type.266 = tuple_pattern (%a.patt, %b.patt) [concrete = constants.%.2c8]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc15_56 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc15_56: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc15_56: Core.Form = init_form %i32.loc15_56 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %self.param: %D = value_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, @D.as.I.impl.%D.ref [concrete = constants.%D]
// CHECK:STDOUT:     %self: %D = wrapper_binding self, %self.param
// CHECK:STDOUT:     %a.param: bool = value_param call_param1
// CHECK:STDOUT:     %.loc15_38: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %a: bool = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %i32 = value_param call_param2
// CHECK:STDOUT:     %i32.loc15_47: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %b: %i32 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param3
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %D.as.I.impl.Converted.decl.loc16_58.1: %D.as.I.impl.Converted.type.f62b50.1 = fn_decl @D.as.I.impl.Converted.loc16_58.1 [concrete = constants.%D.as.I.impl.Converted.a9449c.1] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.d8d = value_param_pattern [concrete = constants.%self.param_patt.f16]
// CHECK:STDOUT:     %self.patt: %pattern_type.d8d = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.752]
// CHECK:STDOUT:     %a.patt: %pattern_type.c0e = ref_binding_pattern a [concrete = constants.%a.patt.dfd]
// CHECK:STDOUT:     %a.param_patt: %pattern_type.c0e = var_param_pattern %a.patt [concrete = constants.%a.param_patt.584]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%b.param_patt.1a2]
// CHECK:STDOUT:     %b.patt: %pattern_type.d94 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.3ca]
// CHECK:STDOUT:     %.loc16_48: %pattern_type.5d4 = tuple_pattern (%a.param_patt, %b.patt) [concrete = constants.%.0e8]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:     %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64.loc16_54 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i64.loc16_54: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %.loc16_54: Core.Form = init_form %i64.loc16_54 [concrete = constants.%.baa]
// CHECK:STDOUT:     %self.param: %D = value_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, @D.as.I.impl.%D.ref [concrete = constants.%D]
// CHECK:STDOUT:     %self: %D = wrapper_binding self, %self.param
// CHECK:STDOUT:     %a.param: ref %i64 = ref_param call_param1
// CHECK:STDOUT:     %i64.loc16_37: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %a: ref %i64 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %i32 = value_param call_param2
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %b: %i32 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref %i64 = out_param call_param3
// CHECK:STDOUT:     %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %D.as.I.impl.Bound.decl.loc14_56.2: %D.as.I.impl.Bound.type.530c62.2 = fn_decl @D.as.I.impl.Bound.loc14_56.2 [concrete = constants.%D.as.I.impl.Bound.2d03d6.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %D.as.I.impl.Unbound.decl.loc15_60.2: %D.as.I.impl.Unbound.type.97af54.2 = fn_decl @D.as.I.impl.Unbound.loc15_60.2 [concrete = constants.%D.as.I.impl.Unbound.f15262.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %D.as.I.impl.Converted.decl.loc16_58.2: %D.as.I.impl.Converted.type.f62b50.2 = fn_decl @D.as.I.impl.Converted.loc16_58.2 [concrete = constants.%D.as.I.impl.Converted.a9449c.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %I.impl_witness_table = impl_witness_table (%D.as.I.impl.Same.decl, %D.as.I.impl.Bound.decl.loc14_56.2, %D.as.I.impl.Unbound.decl.loc15_60.2, %D.as.I.impl.Converted.decl.loc16_58.2), @D.as.I.impl [concrete]
// CHECK:STDOUT:   %I.impl_witness: <witness> = impl_witness %I.impl_witness_table [concrete = constants.%I.impl_witness]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Same = %D.as.I.impl.Same.decl
// CHECK:STDOUT:   .Bound = %D.as.I.impl.Bound.decl.loc14_56.1
// CHECK:STDOUT:   .Unbound = %D.as.I.impl.Unbound.decl.loc15_60.1
// CHECK:STDOUT:   .Converted = %D.as.I.impl.Converted.decl.loc16_58.1
// CHECK:STDOUT:   extend %I.type
// CHECK:STDOUT:   witness = %I.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @D.as.I.impl.Same(%self.param: %D, %a.param: bool, %b.param: bool, %c.param: %i32) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: %i32 = name_ref c, %c
// CHECK:STDOUT:   %impl.elem0: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc12_12.1: <bound method> = bound_method %c.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.e71]
// CHECK:STDOUT:   %bound_method.loc12_12.2: <bound method> = bound_method %c.ref, %specific_fn
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc12_12.2(%c.ref)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @D.as.I.impl.Bound.loc14_56.1(%self.param: %D, %s.param: %struct_type.a.b.b1a) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %s.ref: %struct_type.a.b.b1a = name_ref s, %s
// CHECK:STDOUT:   %.loc14_66: %i32 = struct_access %s.ref, element1
// CHECK:STDOUT:   %impl.elem0: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc14_66.1: <bound method> = bound_method %.loc14_66, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.e71]
// CHECK:STDOUT:   %bound_method.loc14_66.2: <bound method> = bound_method %.loc14_66, %specific_fn
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc14_66.2(%.loc14_66)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @D.as.I.impl.Unbound.loc15_60.1(%self.param: %D, %a.param: bool, %b.param: %i32) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.ref: %i32 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc15_69.1: <bound method> = bound_method %b.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.e71]
// CHECK:STDOUT:   %bound_method.loc15_69.2: <bound method> = bound_method %b.ref, %specific_fn
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc15_69.2(%b.ref)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @D.as.I.impl.Converted.loc16_58.1(%self.param: %D, %a.param: ref %i64, %b.param: %i32) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref.loc17: ref %i64 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %i32 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0.loc17_7: %.e04 = impl_witness_access constants.%AssignWith.impl_witness.13d, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.9f64f4.2]
// CHECK:STDOUT:   %bound_method.loc17_7.1: <bound method> = bound_method %a.ref.loc17, %impl.elem0.loc17_7
// CHECK:STDOUT:   %specific_fn.loc17_7: <specific function> = specific_function %impl.elem0.loc17_7, @Int.as.AssignWith.impl.Op.2(constants.%int_64, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.576b6a.1]
// CHECK:STDOUT:   %bound_method.loc17_7.2: <bound method> = bound_method %a.ref.loc17, %specific_fn.loc17_7
// CHECK:STDOUT:   %.loc17_7: %Int.as.AssignWith.impl.Op.type.cddb15.1 = specific_constant imports.%Core.Op.f43, @Int.as.AssignWith.impl.713(constants.%int_64, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.AssignWith.impl.Op.9f64f4.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.AssignWith.impl.Op.type.cddb15.1 = name_ref Op, %.loc17_7 [concrete = constants.%Int.as.AssignWith.impl.Op.9f64f4.1]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.bound: <bound method> = bound_method %a.ref.loc17, %Op.ref
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AssignWith.impl.Op.3(constants.%int_64, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.576b6a.2]
// CHECK:STDOUT:   %bound_method.loc17_7.3: <bound method> = bound_method %a.ref.loc17, %Int.as.AssignWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc17_9: %.bad = impl_witness_access constants.%ImplicitAs.impl_witness.97b, element0 [concrete = constants.%From.as_type.as.ImplicitAs.impl.Convert.091]
// CHECK:STDOUT:   %bound_method.loc17_9.1: <bound method> = bound_method %b.ref, %impl.elem0.loc17_9
// CHECK:STDOUT:   %specific_fn.loc17_9: <specific function> = specific_function %impl.elem0.loc17_9, @From.as_type.as.ImplicitAs.impl.Convert(constants.%int_64, constants.%facet_value) [concrete = constants.%From.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc17_9.2: <bound method> = bound_method %b.ref, %specific_fn.loc17_9
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.call: init %i64 = call %bound_method.loc17_9.2(%b.ref)
// CHECK:STDOUT:   %.loc17_9.1: %i64 = value_of_initializer %From.as_type.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc17_9.2: %i64 = converted %b.ref, %.loc17_9.1
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc17_7.3(%a.ref.loc17, %.loc17_9.2)
// CHECK:STDOUT:   %a.ref.loc18: ref %i64 = name_ref a, %a
// CHECK:STDOUT:   %.loc18: %i64 = acquire_value %a.ref.loc18
// CHECK:STDOUT:   %impl.elem0.loc18: %.85d = impl_witness_access constants.%Copy.impl_witness.705, element0 [concrete = constants.%Int.as.Copy.impl.Op.7f0]
// CHECK:STDOUT:   %bound_method.loc18_12.1: <bound method> = bound_method %.loc18, %impl.elem0.loc18
// CHECK:STDOUT:   %specific_fn.loc18: <specific function> = specific_function %impl.elem0.loc18, @Int.as.Copy.impl.Op(constants.%int_64) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.a7e]
// CHECK:STDOUT:   %bound_method.loc18_12.2: <bound method> = bound_method %.loc18, %specific_fn.loc18
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i64 = call %bound_method.loc18_12.2(%.loc18)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @D.as.I.impl.Bound.loc14_56.2(%self.param: %D, %a.param: bool, %b.param: %i32) -> out %return.param: %i32 [thunk @D.as.I.impl.%D.as.I.impl.Bound.decl.loc14_56.1 for imports.%I.WithSelf.Bound.decl, @I.WithSelf.Bound(bool, constants.%I.facet)] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Bound.ref: %D.as.I.impl.Bound.type.530c62.1 = name_ref Bound, @D.as.I.impl.%D.as.I.impl.Bound.decl.loc14_56.1 [concrete = constants.%D.as.I.impl.Bound.2d03d6.1]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %D.as.I.impl.Bound.bound: <bound method> = bound_method %self.param, %Bound.ref
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %D.as.I.impl.Bound.call: init %i32 = call %D.as.I.impl.Bound.bound(%self.param, %.7)
// CHECK:STDOUT:   return %D.as.I.impl.Bound.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @D.as.I.impl.Unbound.loc15_60.2(%self.param: %D, %t.param: %tuple.type.02f) -> out %return.param: %i32 [thunk @D.as.I.impl.%D.as.I.impl.Unbound.decl.loc15_60.1 for imports.%I.WithSelf.Unbound.decl, @I.WithSelf.Unbound(bool, constants.%I.facet)] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Unbound.ref: %D.as.I.impl.Unbound.type.97af54.1 = name_ref Unbound, @D.as.I.impl.%D.as.I.impl.Unbound.decl.loc15_60.1 [concrete = constants.%D.as.I.impl.Unbound.f15262.1]
// CHECK:STDOUT:   %D.as.I.impl.Unbound.bound: <bound method> = bound_method %self.param, %Unbound.ref
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %D.as.I.impl.Unbound.call: init %i32 = call %D.as.I.impl.Unbound.bound(%self.param, %tuple.elem0, %tuple.elem1)
// CHECK:STDOUT:   return %D.as.I.impl.Unbound.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @D.as.I.impl.Converted.loc16_58.2(%self.param: %D, %a.param: %i32, %b.param: %i32) -> out %return.param: %i64 [thunk @D.as.I.impl.%D.as.I.impl.Converted.decl.loc16_58.1 for imports.%I.WithSelf.Converted.decl, @I.WithSelf.Converted(bool, constants.%I.facet)] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Converted.ref: %D.as.I.impl.Converted.type.f62b50.1 = name_ref Converted, @D.as.I.impl.%D.as.I.impl.Converted.decl.loc16_58.1 [concrete = constants.%D.as.I.impl.Converted.a9449c.1]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %D.as.I.impl.Converted.bound: <bound method> = bound_method %self.param, %Converted.ref
// CHECK:STDOUT:   %impl.elem0: %.bad = impl_witness_access constants.%ImplicitAs.impl_witness.97b, element0 [concrete = constants.%From.as_type.as.ImplicitAs.impl.Convert.091]
// CHECK:STDOUT:   %bound_method.loc16_30.1: <bound method> = bound_method %a.param, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @From.as_type.as.ImplicitAs.impl.Convert(constants.%int_64, constants.%facet_value) [concrete = constants.%From.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc16_30.2: <bound method> = bound_method %a.param, %specific_fn
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.call: init %i64 = call %bound_method.loc16_30.2(%a.param)
// CHECK:STDOUT:   %.loc16: init %i64 = converted %a.param, %From.as_type.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %a.var: ref %i64 = var_storage @D.as.I.impl.Converted.loc16_58.1.%a.param_patt
// CHECK:STDOUT:   assign %a.var, %.loc16
// CHECK:STDOUT:   %D.as.I.impl.Converted.call: init %i64 = call %D.as.I.impl.Converted.bound(%self.param, %a.var, %b.param)
// CHECK:STDOUT:   return %D.as.I.impl.Converted.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_30.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc16_30.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_30.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc16_30.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
