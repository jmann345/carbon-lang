// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/choice_payload_multi.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/choice_payload_multi.carbon

// Multi-element payload destructuring (one subpattern per declared
// parameter, positionally), a zero-payload function-like alternative
// matched with its empty parentheses (`case .On()`, SF-3), and a binding
// whose declared type implicitly converts from the payload element type
// (`n: i64` from an `i32` payload — the bind pass converts per element, and
// the conversion's temporaries defer to the arm scope's cleanups).
//@dump-sem-ir-begin
choice Event {
  Move(dx: i32, dy: i32),
  Set(value: i32),
  On(),
  Off
}

fn Total(e: Event) -> i64 {
  match (e) {
    // CHECK:STDERR:        ╭─┤ choice_payload_multi.carbon:[[@LINE+6]]:16
    // CHECK:STDERR: ->     │     case .Move(dx: i32, dy: i64) => { return dy; }
    // CHECK:STDERR:        ·                ━━━┳━━━
    // CHECK:STDERR:        ·                   ┗━━┫ warning: binding `dx` unused [UnusedBinding]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case .Move(dx: i32, dy: i64) => { return dy; }
    case .Set(n: i64) => { return n; }
    case .On() => { return 1; }
    case .Off => { return 0; }
  }
  return -2;
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- choice_payload_multi.carbon = $choice_payload_multi
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Event: type = class_type @Event [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %u2: type = class_type @UInt, @UInt(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.4c5: type = custom_layout_type {size=8, align=4, .Move@0: %tuple.type.35f, .Set@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.c25: type = struct_type {.discriminant: %u2, .payload: %.4c5} [concrete]
// CHECK:STDOUT:   %complete_type.0c8: <witness> = complete_type_witness %struct_type.discriminant.payload.c25 [concrete]
// CHECK:STDOUT:   %struct_type.discriminant: type = struct_type {.discriminant: %u2} [concrete]
// CHECK:STDOUT:   %_.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %_.patt: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt [concrete]
// CHECK:STDOUT:   %.3df: Core.Form = init_form %Event [concrete]
// CHECK:STDOUT:   %pattern_type.afb: type = pattern_type %Event [concrete]
// CHECK:STDOUT:   %return.param_patt.dc0: %pattern_type.afb = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.2c2: %pattern_type.afb = return_slot_pattern %return.param_patt.dc0, %Event [concrete]
// CHECK:STDOUT:   %Event.Move.type: type = fn_type @Event.Move [concrete]
// CHECK:STDOUT:   %Event.Move: %Event.Move.type = struct_value () [concrete]
// CHECK:STDOUT:   %u2.builtin: type = int_type unsigned, %int_2.ecc [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.173: type = facet_type <@ImplicitAs, @ImplicitAs(%u2)> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.0b3: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.573: %ImplicitAs.type.173 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.0b3) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.824: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u2, %ImplicitAs.facet.573) [concrete]
// CHECK:STDOUT:   %.14a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.824, %ImplicitAs.facet.573 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.548: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.548 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.950: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.afa: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121 [concrete]
// CHECK:STDOUT:   %int_0.fdb: %u2 = int_value 0 [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn.e71: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %Event.Set.type: type = fn_type @Event.Set [concrete]
// CHECK:STDOUT:   %Event.Set: %Event.Set.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.d97: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33 [concrete]
// CHECK:STDOUT:   %bound_method.b18: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121 [concrete]
// CHECK:STDOUT:   %int_1.cd4: %u2 = int_value 1 [concrete]
// CHECK:STDOUT:   %Event.On.type: type = fn_type @Event.On [concrete]
// CHECK:STDOUT:   %Event.On: %Event.On.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9ae: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33 [concrete]
// CHECK:STDOUT:   %bound_method.7e5: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121 [concrete]
// CHECK:STDOUT:   %int_2.830: %u2 = int_value 2 [concrete]
// CHECK:STDOUT:   %uninit: %.4c5 = uninitialized_value [concrete]
// CHECK:STDOUT:   %Event.val.e0e: %Event = struct_value (%int_2.830, %uninit) [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.320: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33 [concrete]
// CHECK:STDOUT:   %bound_method.819: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121 [concrete]
// CHECK:STDOUT:   %int_3.d95: %u2 = int_value 3 [concrete]
// CHECK:STDOUT:   %struct: %struct_type.discriminant = struct_value (%int_3.d95) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.d31: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.97e: %UInt.as.Copy.impl.Op.type.d31 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.655: <witness> = impl_witness imports.%Copy.impl_witness_table.bb0, @UInt.as.Copy.impl(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %Copy.facet.452: %Copy.type = facet_value %u2, (%Copy.impl_witness.655) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.b47: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.452) [concrete]
// CHECK:STDOUT:   %.15f: type = fn_type_with_self_type %Copy.WithSelf.Op.type.b47, %Copy.facet.452 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.406: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.8e1: %UInt.as.Copy.impl.Op.type.406 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.bound: <bound method> = bound_method %int_3.d95, %UInt.as.Copy.impl.Op.8e1 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %UInt.as.Copy.impl.Op.8e1, @UInt.as.Copy.impl.Op(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.cec: <bound method> = bound_method %int_3.d95, %UInt.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %Event.val.f5c: %Event = struct_value (%int_3.d95, %uninit) [concrete]
// CHECK:STDOUT:   %.c69: ref %Event = temporary invalid, %Event.val.f5c [concrete]
// CHECK:STDOUT:   %e.param_patt: %pattern_type.afb = value_param_pattern [concrete]
// CHECK:STDOUT:   %e.patt: %pattern_type.afb = wrapper_binding_pattern e, %e.param_patt [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %.baa: Core.Form = init_form %i64 [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %return.param_patt.e00: %pattern_type.c0e = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.e8c: %pattern_type.c0e = return_slot_pattern %return.param_patt.e00, %i64 [concrete]
// CHECK:STDOUT:   %Total.type: type = fn_type @Total [concrete]
// CHECK:STDOUT:   %Total: %Total.type = struct_value () [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %dx.patt.36b: %pattern_type.d94 = value_binding_pattern dx [concrete]
// CHECK:STDOUT:   %dy.patt.ce5: %pattern_type.c0e = value_binding_pattern dy [concrete]
// CHECK:STDOUT:   %tuple.type.8a6: type = tuple_type (%i32, %i64) [concrete]
// CHECK:STDOUT:   %pattern_type.fd5: type = pattern_type %tuple.type.8a6 [concrete]
// CHECK:STDOUT:   %.17f: %pattern_type.fd5 = tuple_pattern (%dx.patt.36b, %dy.patt.ce5) [concrete]
// CHECK:STDOUT:   %EqWith.type.ca6: type = facet_type <@EqWith, @EqWith(%u2)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.002: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.65a: %UInt.as.EqWith.impl.Equal.type.002 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.edc: <witness> = impl_witness imports.%EqWith.impl_witness_table.fe4, @UInt.as.EqWith.impl.b90(%int_2.ecc, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %EqWith.facet.d50: %EqWith.type.ca6 = facet_value %u2, (%EqWith.impl_witness.edc) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.28b: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u2, %EqWith.facet.d50) [concrete]
// CHECK:STDOUT:   %.e0c: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.28b, %EqWith.facet.d50 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.663: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%int_2.ecc, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.3d0: %UInt.as.EqWith.impl.Equal.type.663 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.d5d: <bound method> = bound_method %int_0.fdb, %UInt.as.EqWith.impl.Equal.3d0 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.5fc: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.3d0, @UInt.as.EqWith.impl.Equal.1(%int_2.ecc, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.10d: <bound method> = bound_method %int_0.fdb, %UInt.as.EqWith.impl.Equal.specific_fn.5fc [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %Int.f670f2.2: type = class_type @Int, @Int(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.e61: type = facet_type <@IntFitsIn, @IntFitsIn(%Int.f670f2.2) & @AnyInt> [symbolic]
// CHECK:STDOUT:   %From.776: %facet_type.e61 = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.021: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%To.586, %From.776) [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.c43: %From.as_type.as.ImplicitAs.impl.Convert.type.021 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.type.9fe: type = fn_type @Int.as.AnyInt.impl.AsInt, @Int.as.AnyInt.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.c51: %Int.as.AnyInt.impl.AsInt.type.9fe = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.47e: type = facet_type <@IntFitsIn, @IntFitsIn(%i64) & @AnyInt> [concrete]
// CHECK:STDOUT:   %custom_witness.824: <witness> = custom_witness (), @IntFitsIn, @IntFitsIn(%i64) [concrete]
// CHECK:STDOUT:   %AnyInt.impl_witness.5e0: <witness> = impl_witness imports.%AnyInt.impl_witness_table, @Int.as.AnyInt.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.47e = facet_value %i32, (%custom_witness.824, %AnyInt.impl_witness.5e0) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.97b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.883, @From.as_type.as.ImplicitAs.impl(%int_64, %facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.9a1: %ImplicitAs.type.5a6 = facet_value %i32, (%ImplicitAs.impl_witness.97b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.41a: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.9a1) [concrete]
// CHECK:STDOUT:   %.bad: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.41a, %ImplicitAs.facet.9a1 [concrete]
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
// CHECK:STDOUT:   %n.patt: %pattern_type.c0e = value_binding_pattern n [concrete]
// CHECK:STDOUT:   %tuple.type.27c: type = tuple_type (%i64) [concrete]
// CHECK:STDOUT:   %pattern_type.a0f: type = pattern_type %tuple.type.27c [concrete]
// CHECK:STDOUT:   %.9b3: %pattern_type.a0f = tuple_pattern (%n.patt) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.06e: <bound method> = bound_method %int_1.cd4, %UInt.as.EqWith.impl.Equal.3d0 [concrete]
// CHECK:STDOUT:   %bound_method.ea5: <bound method> = bound_method %int_1.cd4, %UInt.as.EqWith.impl.Equal.specific_fn.5fc [concrete]
// CHECK:STDOUT:   %pattern_type.cb1: type = pattern_type %empty_tuple.type [concrete]
// CHECK:STDOUT:   %.e84: %pattern_type.cb1 = tuple_pattern () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.fb6: <bound method> = bound_method %int_2.830, %UInt.as.EqWith.impl.Equal.3d0 [concrete]
// CHECK:STDOUT:   %bound_method.23f: <bound method> = bound_method %int_2.830, %UInt.as.EqWith.impl.Equal.specific_fn.5fc [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.352: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.864: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.352) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6b9: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.864) [concrete]
// CHECK:STDOUT:   %.b6d: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6b9, %ImplicitAs.facet.864 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b34: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method.4d5: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87 [concrete]
// CHECK:STDOUT:   %int_1.836: %i64 = int_value 1 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.f27: <bound method> = bound_method %int_3.d95, %UInt.as.EqWith.impl.Equal.3d0 [concrete]
// CHECK:STDOUT:   %bound_method.e9c: <bound method> = bound_method %int_3.d95, %UInt.as.EqWith.impl.Equal.specific_fn.5fc [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.491: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %bound_method.b36: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87 [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness imports.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value Core.IntLiteral, (%Negate.impl_witness) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.43b: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [concrete]
// CHECK:STDOUT:   %.325: type = fn_type_with_self_type %Negate.WithSelf.Op.type.43b, %Negate.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.type: type = fn_type @Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op: %Core.IntLiteral.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-2.962: Core.IntLiteral = int_value -2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.dea: <bound method> = bound_method %int_-2.962, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %bound_method.fac: <bound method> = bound_method %int_-2.962, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87 [concrete]
// CHECK:STDOUT:   %int_-2.912: %i64 = int_value -2 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6b5: @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op.type (%UInt.as.Copy.impl.Op.type.d31) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op (constants.%UInt.as.Copy.impl.Op.97e)]
// CHECK:STDOUT:   %Copy.impl_witness_table.bb0 = impl_witness_table (%Core.import_ref.6b5), @UInt.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.043a: @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert.type (%From.as_type.as.ImplicitAs.impl.Convert.type.021) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert (constants.%From.as_type.as.ImplicitAs.impl.Convert.c43)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.883 = impl_witness_table (%Core.import_ref.043a), @From.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.f5f: Core.IntLiteral = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%N (constants.%N)]
// CHECK:STDOUT:   %Core.import_ref.e37: @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt.type (%Int.as.AnyInt.impl.AsInt.type.9fe) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt (constants.%Int.as.AnyInt.impl.AsInt.c51)]
// CHECK:STDOUT:   %AnyInt.impl_witness_table = impl_witness_table (%Core.import_ref.f5f, %Core.import_ref.e37), @Int.as.AnyInt.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9009: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.9009), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %Event.Move.decl: %Event.Move.type = fn_decl @Event.Move [concrete = constants.%Event.Move] {
// CHECK:STDOUT:     %_.param_patt.loc20_14.1: %pattern_type.d94 = value_param_pattern [concrete = constants.%_.param_patt]
// CHECK:STDOUT:     %_.patt.loc20_14.1: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt.loc20_14.1 [concrete = constants.%_.patt]
// CHECK:STDOUT:     %_.param_patt.loc20_14.2: %pattern_type.d94 = value_param_pattern [concrete = constants.%_.param_patt]
// CHECK:STDOUT:     %_.patt.loc20_14.2: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt.loc20_14.2 [concrete = constants.%_.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.afb = out_param_pattern [concrete = constants.%return.param_patt.dc0]
// CHECK:STDOUT:     %return.patt: %pattern_type.afb = return_slot_pattern %return.param_patt, constants.%Event [concrete = constants.%return.patt.2c2]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc20_14.8: Core.Form = init_form constants.%Event [concrete = constants.%.3df]
// CHECK:STDOUT:     %_.param.loc20_14.1: %i32 = value_param call_param0
// CHECK:STDOUT:     %_.loc20_14.1: %i32 = wrapper_binding _, %_.param.loc20_14.1
// CHECK:STDOUT:     %_.param.loc20_14.2: %i32 = value_param call_param1
// CHECK:STDOUT:     %_.loc20_14.2: %i32 = wrapper_binding _, %_.param.loc20_14.2
// CHECK:STDOUT:     %return.param: ref %Event = out_param call_param2
// CHECK:STDOUT:     %return: ref %Event = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Event.Set.decl: %Event.Set.type = fn_decl @Event.Set [concrete = constants.%Event.Set] {
// CHECK:STDOUT:     %_.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%_.param_patt]
// CHECK:STDOUT:     %_.patt: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt [concrete = constants.%_.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.afb = out_param_pattern [concrete = constants.%return.param_patt.dc0]
// CHECK:STDOUT:     %return.patt: %pattern_type.afb = return_slot_pattern %return.param_patt, constants.%Event [concrete = constants.%return.patt.2c2]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc20_14.9: Core.Form = init_form constants.%Event [concrete = constants.%.3df]
// CHECK:STDOUT:     %_.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %_: %i32 = wrapper_binding _, %_.param
// CHECK:STDOUT:     %return.param: ref %Event = out_param call_param1
// CHECK:STDOUT:     %return: ref %Event = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Event.On.decl: %Event.On.type = fn_decl @Event.On [concrete = constants.%Event.On] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.afb = out_param_pattern [concrete = constants.%return.param_patt.dc0]
// CHECK:STDOUT:     %return.patt: %pattern_type.afb = return_slot_pattern %return.param_patt, constants.%Event [concrete = constants.%return.patt.2c2]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc20_14.7: Core.Form = init_form constants.%Event [concrete = constants.%.3df]
// CHECK:STDOUT:     %return.param: ref %Event = out_param call_param0
// CHECK:STDOUT:     %return: ref %Event = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Event.decl: type = class_decl @Event [concrete = constants.%Event] {} {}
// CHECK:STDOUT:   %Total.decl: %Total.type = fn_decl @Total [concrete = constants.%Total] {
// CHECK:STDOUT:     %e.param_patt: %pattern_type.afb = value_param_pattern [concrete = constants.%e.param_patt]
// CHECK:STDOUT:     %e.patt: %pattern_type.afb = wrapper_binding_pattern e, %e.param_patt [concrete = constants.%e.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:     %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64.loc27 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i64.loc27: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %.loc27: Core.Form = init_form %i64.loc27 [concrete = constants.%.baa]
// CHECK:STDOUT:     %e.param: %Event = value_param call_param0
// CHECK:STDOUT:     %Event.ref: type = name_ref Event, file.%Event.decl [concrete = constants.%Event]
// CHECK:STDOUT:     %e: %Event = wrapper_binding e, %e.param
// CHECK:STDOUT:     %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Event {
// CHECK:STDOUT:   %dx.param: %i32 = value_param call_param0
// CHECK:STDOUT:   %i32.loc21_12: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %dx: %i32 = wrapper_binding dx, %dx.param
// CHECK:STDOUT:   %dy.param: %i32 = value_param call_param1
// CHECK:STDOUT:   %i32.loc21_21: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %dy: %i32 = wrapper_binding dy, %dy.param
// CHECK:STDOUT:   %value.param: %i32 = value_param call_param0
// CHECK:STDOUT:   %i32.loc22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %value: %i32 = wrapper_binding value, %value.param
// CHECK:STDOUT:   %.loc25_1.1: type = custom_layout_type {size=8, align=4, .Move@0: %tuple.type.35f, .Set@0: %tuple.type.294} [concrete = constants.%.4c5]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.discriminant.payload.c25 [concrete = constants.%complete_type.0c8]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %impl.elem0.loc25_1.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc25_1.1: <bound method> = bound_method %int_3, %impl.elem0.loc25_1.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.320]
// CHECK:STDOUT:   %specific_fn.loc25_1.1: <specific function> = specific_function %impl.elem0.loc25_1.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121]
// CHECK:STDOUT:   %bound_method.loc25_1.2: <bound method> = bound_method %int_3, %specific_fn.loc25_1.1 [concrete = constants.%bound_method.819]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc25_1.2(%int_3) [concrete = constants.%int_3.d95]
// CHECK:STDOUT:   %.loc25_1.2: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_3.d95]
// CHECK:STDOUT:   %.loc25_1.3: %u2 = converted %int_3, %.loc25_1.2 [concrete = constants.%int_3.d95]
// CHECK:STDOUT:   %.loc25_1.4: %struct_type.discriminant = struct_literal (%.loc25_1.3) [concrete = constants.%struct]
// CHECK:STDOUT:   %impl.elem0.loc25_1.2: %.15f = impl_witness_access constants.%Copy.impl_witness.655, element0 [concrete = constants.%UInt.as.Copy.impl.Op.8e1]
// CHECK:STDOUT:   %bound_method.loc25_1.3: <bound method> = bound_method %.loc25_1.3, %impl.elem0.loc25_1.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound]
// CHECK:STDOUT:   %specific_fn.loc25_1.2: <specific function> = specific_function %impl.elem0.loc25_1.2, @UInt.as.Copy.impl.Op(constants.%int_2.ecc) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc25_1.4: <bound method> = bound_method %.loc25_1.3, %specific_fn.loc25_1.2 [concrete = constants.%bound_method.cec]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.call: init %u2 = call %bound_method.loc25_1.4(%.loc25_1.3) [concrete = constants.%int_3.d95]
// CHECK:STDOUT:   %.loc25_1.5: ref %Event = temporary_storage
// CHECK:STDOUT:   %.loc25_1.6: ref %u2 = class_element_access %.loc25_1.5, element0
// CHECK:STDOUT:   %.loc25_1.7: init %u2 to %.loc25_1.6 = in_place_init %UInt.as.Copy.impl.Op.call [concrete = constants.%int_3.d95]
// CHECK:STDOUT:   %.loc25_1.8: ref %.4c5 = class_element_access %.loc25_1.5, element1
// CHECK:STDOUT:   %uninit: %.4c5 = uninitialized_value [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc25_1.9: init %.4c5 to %.loc25_1.8 = in_place_init %uninit [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc25_1.10: init %Event to %.loc25_1.5 = class_init (%.loc25_1.7, %.loc25_1.9) [concrete = constants.%Event.val.f5c]
// CHECK:STDOUT:   %.loc25_1.11: init %Event = converted %.loc25_1.4, %.loc25_1.10 [concrete = constants.%Event.val.f5c]
// CHECK:STDOUT:   %.loc25_1.12: ref %Event = temporary %.loc25_1.5, %.loc25_1.11 [concrete = constants.%.c69]
// CHECK:STDOUT:   %.loc25_1.13: %Event = acquire_value %.loc25_1.12 [concrete = constants.%Event.val.f5c]
// CHECK:STDOUT:   %Off: %Event = alias_binding Off, %.loc25_1.13 [concrete = constants.%Event.val.f5c]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Event
// CHECK:STDOUT:   .Move = generated.%Event.Move.decl
// CHECK:STDOUT:   .Set = generated.%Event.Set.decl
// CHECK:STDOUT:   .On = generated.%Event.On.decl
// CHECK:STDOUT:   .Off = %Off
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_24.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_24.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Event.Move(%_.param.loc20_14.1: %i32, %_.param.loc20_14.2: %i32) -> out %return.param: %Event {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc20_14.1: ref %u2 = class_element_access %return.param, element0
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc20_14.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc20_14.1: <bound method> = bound_method %int_0, %impl.elem0.loc20_14.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.950]
// CHECK:STDOUT:   %specific_fn.loc20_14.1: <specific function> = specific_function %impl.elem0.loc20_14.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121]
// CHECK:STDOUT:   %bound_method.loc20_14.2: <bound method> = bound_method %int_0, %specific_fn.loc20_14.1 [concrete = constants.%bound_method.afa]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc20_14.2(%int_0) [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc20_14.2: init %u2 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc20_14.3: init %u2 to %.loc20_14.1 = in_place_init %.loc20_14.2 [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc20_14.4: ref %.4c5 = class_element_access %return.param, element1
// CHECK:STDOUT:   %.loc20_14.5: ref %tuple.type.35f = class_element_access %.loc20_14.4, element0
// CHECK:STDOUT:   %.loc21_25.1: %tuple.type.35f = tuple_literal (%_.param.loc20_14.1, %_.param.loc20_14.2)
// CHECK:STDOUT:   %impl.elem0.loc20_14.2: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc20_14.3: <bound method> = bound_method %_.param.loc20_14.1, %impl.elem0.loc20_14.2
// CHECK:STDOUT:   %specific_fn.loc20_14.2: <specific function> = specific_function %impl.elem0.loc20_14.2, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.e71]
// CHECK:STDOUT:   %bound_method.loc20_14.4: <bound method> = bound_method %_.param.loc20_14.1, %specific_fn.loc20_14.2
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc20_14.1: init %i32 = call %bound_method.loc20_14.4(%_.param.loc20_14.1)
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %.loc20_14.5, element0
// CHECK:STDOUT:   %.loc21_25.2: init %i32 to %tuple.elem0 = in_place_init %Int.as.Copy.impl.Op.call.loc20_14.1
// CHECK:STDOUT:   %impl.elem0.loc20_14.3: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc20_14.5: <bound method> = bound_method %_.param.loc20_14.2, %impl.elem0.loc20_14.3
// CHECK:STDOUT:   %specific_fn.loc20_14.3: <specific function> = specific_function %impl.elem0.loc20_14.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.e71]
// CHECK:STDOUT:   %bound_method.loc20_14.6: <bound method> = bound_method %_.param.loc20_14.2, %specific_fn.loc20_14.3
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc20_14.2: init %i32 = call %bound_method.loc20_14.6(%_.param.loc20_14.2)
// CHECK:STDOUT:   %tuple.elem1: ref %i32 = tuple_access %.loc20_14.5, element1
// CHECK:STDOUT:   %.loc21_25.3: init %i32 to %tuple.elem1 = in_place_init %Int.as.Copy.impl.Op.call.loc20_14.2
// CHECK:STDOUT:   %.loc21_25.4: init %tuple.type.35f to %.loc20_14.5 = tuple_init (%.loc21_25.2, %.loc21_25.3)
// CHECK:STDOUT:   %.loc20_14.6: init %tuple.type.35f = converted %.loc21_25.1, %.loc21_25.4
// CHECK:STDOUT:   %.loc20_14.7: init %Event to %return.param = class_init (%.loc20_14.3, %.loc20_14.6)
// CHECK:STDOUT:   return %.loc20_14.7 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Event.Set(%_.param: %i32) -> out %return.param: %Event {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc20_14.1: ref %u2 = class_element_access %return.param, element0
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc20_14.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc20_14.1: <bound method> = bound_method %int_1, %impl.elem0.loc20_14.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.d97]
// CHECK:STDOUT:   %specific_fn.loc20_14.1: <specific function> = specific_function %impl.elem0.loc20_14.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121]
// CHECK:STDOUT:   %bound_method.loc20_14.2: <bound method> = bound_method %int_1, %specific_fn.loc20_14.1 [concrete = constants.%bound_method.b18]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc20_14.2(%int_1) [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc20_14.2: init %u2 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc20_14.3: init %u2 to %.loc20_14.1 = in_place_init %.loc20_14.2 [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc20_14.4: ref %.4c5 = class_element_access %return.param, element1
// CHECK:STDOUT:   %.loc20_14.5: ref %tuple.type.294 = class_element_access %.loc20_14.4, element1
// CHECK:STDOUT:   %.loc22_18.1: %tuple.type.294 = tuple_literal (%_.param)
// CHECK:STDOUT:   %impl.elem0.loc20_14.2: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc20_14.3: <bound method> = bound_method %_.param, %impl.elem0.loc20_14.2
// CHECK:STDOUT:   %specific_fn.loc20_14.2: <specific function> = specific_function %impl.elem0.loc20_14.2, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.e71]
// CHECK:STDOUT:   %bound_method.loc20_14.4: <bound method> = bound_method %_.param, %specific_fn.loc20_14.2
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc20_14.4(%_.param)
// CHECK:STDOUT:   %.loc22_18.2: init %tuple.type.294 to %.loc20_14.5 = tuple_init (%Int.as.Copy.impl.Op.call)
// CHECK:STDOUT:   %.loc20_14.6: init %tuple.type.294 = converted %.loc22_18.1, %.loc22_18.2
// CHECK:STDOUT:   %.loc20_14.7: init %tuple.type.294 to %.loc20_14.5 = in_place_init %.loc20_14.6
// CHECK:STDOUT:   %.loc20_14.8: init %Event to %return.param = class_init (%.loc20_14.3, %.loc20_14.7)
// CHECK:STDOUT:   return %.loc20_14.8 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Event.On() -> out %return.param: %Event {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc20_14.1: ref %u2 = class_element_access %return.param, element0
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem0: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc20_14.1: <bound method> = bound_method %int_2, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9ae]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121]
// CHECK:STDOUT:   %bound_method.loc20_14.2: <bound method> = bound_method %int_2, %specific_fn [concrete = constants.%bound_method.7e5]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc20_14.2(%int_2) [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc20_14.2: init %u2 = converted %int_2, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc20_14.3: init %u2 to %.loc20_14.1 = in_place_init %.loc20_14.2 [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc20_14.4: ref %.4c5 = class_element_access %return.param, element1
// CHECK:STDOUT:   %uninit: %.4c5 = uninitialized_value [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc20_14.5: init %.4c5 to %.loc20_14.4 = in_place_init %uninit [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc20_14.6: init %Event to %return.param = class_init (%.loc20_14.3, %.loc20_14.5) [concrete = constants.%Event.val.e0e]
// CHECK:STDOUT:   return %.loc20_14.6 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Total(%e.param: %Event) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %e.ref: %Event = name_ref e, %e
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %dx.patt: %pattern_type.d94 = value_binding_pattern dx [concrete = constants.%dx.patt.36b]
// CHECK:STDOUT:     %dy.patt: %pattern_type.c0e = value_binding_pattern dy [concrete = constants.%dy.patt.ce5]
// CHECK:STDOUT:     %.loc35_32.1: %pattern_type.fd5 = tuple_pattern (%dx.patt, %dy.patt) [concrete = constants.%.17f]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc35: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc35_34.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc35_34.1: <bound method> = bound_method %int_0.loc35, %impl.elem0.loc35_34.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.950]
// CHECK:STDOUT:   %specific_fn.loc35_34.1: <specific function> = specific_function %impl.elem0.loc35_34.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121]
// CHECK:STDOUT:   %bound_method.loc35_34.2: <bound method> = bound_method %int_0.loc35, %specific_fn.loc35_34.1 [concrete = constants.%bound_method.afa]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc35: init %u2 = call %bound_method.loc35_34.2(%int_0.loc35) [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc35_34.1: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc35 [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc35_34.2: %u2 = converted %int_0.loc35, %.loc35_34.1 [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc35_34.3: ref %u2 = class_element_access %e.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc35_34.2: %.e0c = impl_witness_access constants.%EqWith.impl_witness.edc, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.3d0]
// CHECK:STDOUT:   %bound_method.loc35_34.3: <bound method> = bound_method %.loc35_34.2, %impl.elem0.loc35_34.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.d5d]
// CHECK:STDOUT:   %specific_fn.loc35_34.2: <specific function> = specific_function %impl.elem0.loc35_34.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_2.ecc, constants.%int_2.ecc) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.5fc]
// CHECK:STDOUT:   %bound_method.loc35_34.4: <bound method> = bound_method %.loc35_34.2, %specific_fn.loc35_34.2 [concrete = constants.%bound_method.10d]
// CHECK:STDOUT:   %.loc35_34.4: %u2 = acquire_value %.loc35_34.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc35: init bool = call %bound_method.loc35_34.4(%.loc35_34.2, %.loc35_34.4)
// CHECK:STDOUT:   %.loc35_34.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc35
// CHECK:STDOUT:   %.loc35_34.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc35, %.loc35_34.5
// CHECK:STDOUT:   if %.loc35_34.6 br !match.case.then.loc35 else br !match.case.else.loc35
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc35:
// CHECK:STDOUT:   %.loc35_34.7: ref %.4c5 = class_element_access %e.ref, element1
// CHECK:STDOUT:   %.loc35_34.8: ref %tuple.type.35f = class_element_access %.loc35_34.7, element0
// CHECK:STDOUT:   %tuple.elem0.loc35_34.1: ref %i32 = tuple_access %.loc35_34.8, element0
// CHECK:STDOUT:   %.loc35_34.9: %i32 = acquire_value %tuple.elem0.loc35_34.1
// CHECK:STDOUT:   %tuple.elem1.loc35_34.1: ref %i32 = tuple_access %.loc35_34.8, element1
// CHECK:STDOUT:   %impl.elem0.loc35_34.3: %.bad = impl_witness_access constants.%ImplicitAs.impl_witness.97b, element0 [concrete = constants.%From.as_type.as.ImplicitAs.impl.Convert.091]
// CHECK:STDOUT:   %bound_method.loc35_34.5: <bound method> = bound_method %tuple.elem1.loc35_34.1, %impl.elem0.loc35_34.3
// CHECK:STDOUT:   %specific_fn.loc35_34.3: <specific function> = specific_function %impl.elem0.loc35_34.3, @From.as_type.as.ImplicitAs.impl.Convert(constants.%int_64, constants.%facet_value) [concrete = constants.%From.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc35_34.6: <bound method> = bound_method %tuple.elem1.loc35_34.1, %specific_fn.loc35_34.3
// CHECK:STDOUT:   %.loc35_34.10: %i32 = acquire_value %tuple.elem1.loc35_34.1
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.call.loc35: init %i64 = call %bound_method.loc35_34.6(%.loc35_34.10)
// CHECK:STDOUT:   %.loc35_34.11: %i64 = value_of_initializer %From.as_type.as.ImplicitAs.impl.Convert.call.loc35
// CHECK:STDOUT:   %.loc35_34.12: %i64 = converted %tuple.elem1.loc35_34.1, %.loc35_34.11
// CHECK:STDOUT:   %tuple.loc35: %tuple.type.8a6 = tuple_value (%.loc35_34.9, %.loc35_34.12)
// CHECK:STDOUT:   %.loc35_32.2: %tuple.type.8a6 = converted %.loc35_34.8, %tuple.loc35
// CHECK:STDOUT:   %tuple.elem0.loc35_34.2: %i32 = tuple_access %.loc35_32.2, element0
// CHECK:STDOUT:   %tuple.elem1.loc35_34.2: %i64 = tuple_access %.loc35_32.2, element1
// CHECK:STDOUT:   %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %dx: %i32 = wrapper_binding dx, %tuple.elem0.loc35_34.2
// CHECK:STDOUT:   %i64.loc35: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %dy: %i64 = wrapper_binding dy, %tuple.elem1.loc35_34.2
// CHECK:STDOUT:   %dy.ref: %i64 = name_ref dy, %dy
// CHECK:STDOUT:   %impl.elem0.loc35_46: %.85d = impl_witness_access constants.%Copy.impl_witness.705, element0 [concrete = constants.%Int.as.Copy.impl.Op.7f0]
// CHECK:STDOUT:   %bound_method.loc35_46.1: <bound method> = bound_method %dy.ref, %impl.elem0.loc35_46
// CHECK:STDOUT:   %specific_fn.loc35_46: <specific function> = specific_function %impl.elem0.loc35_46, @Int.as.Copy.impl.Op(constants.%int_64) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.a7e]
// CHECK:STDOUT:   %bound_method.loc35_46.2: <bound method> = bound_method %dy.ref, %specific_fn.loc35_46
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc35: init %i64 = call %bound_method.loc35_46.2(%dy.ref)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call.loc35
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc35:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.c0e = value_binding_pattern n [concrete = constants.%n.patt]
// CHECK:STDOUT:     %.loc36_16.1: %pattern_type.a0f = tuple_pattern (%n.patt) [concrete = constants.%.9b3]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1.loc36: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc36_23.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc36_23.1: <bound method> = bound_method %int_1.loc36, %impl.elem0.loc36_23.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.d97]
// CHECK:STDOUT:   %specific_fn.loc36_23.1: <specific function> = specific_function %impl.elem0.loc36_23.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121]
// CHECK:STDOUT:   %bound_method.loc36_23.2: <bound method> = bound_method %int_1.loc36, %specific_fn.loc36_23.1 [concrete = constants.%bound_method.b18]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc36: init %u2 = call %bound_method.loc36_23.2(%int_1.loc36) [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc36_23.1: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc36 [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc36_23.2: %u2 = converted %int_1.loc36, %.loc36_23.1 [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc36_23.3: ref %u2 = class_element_access %e.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc36_23.2: %.e0c = impl_witness_access constants.%EqWith.impl_witness.edc, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.3d0]
// CHECK:STDOUT:   %bound_method.loc36_23.3: <bound method> = bound_method %.loc36_23.2, %impl.elem0.loc36_23.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.06e]
// CHECK:STDOUT:   %specific_fn.loc36_23.2: <specific function> = specific_function %impl.elem0.loc36_23.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_2.ecc, constants.%int_2.ecc) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.5fc]
// CHECK:STDOUT:   %bound_method.loc36_23.4: <bound method> = bound_method %.loc36_23.2, %specific_fn.loc36_23.2 [concrete = constants.%bound_method.ea5]
// CHECK:STDOUT:   %.loc36_23.4: %u2 = acquire_value %.loc36_23.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc36: init bool = call %bound_method.loc36_23.4(%.loc36_23.2, %.loc36_23.4)
// CHECK:STDOUT:   %.loc36_23.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc36
// CHECK:STDOUT:   %.loc36_23.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc36, %.loc36_23.5
// CHECK:STDOUT:   if %.loc36_23.6 br !match.case.then.loc36 else br !match.case.else.loc36
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc36:
// CHECK:STDOUT:   %.loc36_23.7: ref %.4c5 = class_element_access %e.ref, element1
// CHECK:STDOUT:   %.loc36_23.8: ref %tuple.type.294 = class_element_access %.loc36_23.7, element1
// CHECK:STDOUT:   %tuple.elem0.loc36_23.1: ref %i32 = tuple_access %.loc36_23.8, element0
// CHECK:STDOUT:   %impl.elem0.loc36_23.3: %.bad = impl_witness_access constants.%ImplicitAs.impl_witness.97b, element0 [concrete = constants.%From.as_type.as.ImplicitAs.impl.Convert.091]
// CHECK:STDOUT:   %bound_method.loc36_23.5: <bound method> = bound_method %tuple.elem0.loc36_23.1, %impl.elem0.loc36_23.3
// CHECK:STDOUT:   %specific_fn.loc36_23.3: <specific function> = specific_function %impl.elem0.loc36_23.3, @From.as_type.as.ImplicitAs.impl.Convert(constants.%int_64, constants.%facet_value) [concrete = constants.%From.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc36_23.6: <bound method> = bound_method %tuple.elem0.loc36_23.1, %specific_fn.loc36_23.3
// CHECK:STDOUT:   %.loc36_23.9: %i32 = acquire_value %tuple.elem0.loc36_23.1
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.call.loc36: init %i64 = call %bound_method.loc36_23.6(%.loc36_23.9)
// CHECK:STDOUT:   %.loc36_23.10: %i64 = value_of_initializer %From.as_type.as.ImplicitAs.impl.Convert.call.loc36
// CHECK:STDOUT:   %.loc36_23.11: %i64 = converted %tuple.elem0.loc36_23.1, %.loc36_23.10
// CHECK:STDOUT:   %tuple.loc36: %tuple.type.27c = tuple_value (%.loc36_23.11)
// CHECK:STDOUT:   %.loc36_16.2: %tuple.type.27c = converted %.loc36_23.8, %tuple.loc36
// CHECK:STDOUT:   %tuple.elem0.loc36_23.2: %i64 = tuple_access %.loc36_16.2, element0
// CHECK:STDOUT:   %i64.loc36: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %n: %i64 = wrapper_binding n, %tuple.elem0.loc36_23.2
// CHECK:STDOUT:   %n.ref: %i64 = name_ref n, %n
// CHECK:STDOUT:   %impl.elem0.loc36_35: %.85d = impl_witness_access constants.%Copy.impl_witness.705, element0 [concrete = constants.%Int.as.Copy.impl.Op.7f0]
// CHECK:STDOUT:   %bound_method.loc36_35.1: <bound method> = bound_method %n.ref, %impl.elem0.loc36_35
// CHECK:STDOUT:   %specific_fn.loc36_35: <specific function> = specific_function %impl.elem0.loc36_35, @Int.as.Copy.impl.Op(constants.%int_64) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.a7e]
// CHECK:STDOUT:   %bound_method.loc36_35.2: <bound method> = bound_method %n.ref, %specific_fn.loc36_35
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc36: init %i64 = call %bound_method.loc36_35.2(%n.ref)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call.loc36
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc36:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %.loc37_14: %pattern_type.cb1 = tuple_pattern () [concrete = constants.%.e84]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_2.loc37: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem0.loc37_16.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc37_16.1: <bound method> = bound_method %int_2.loc37, %impl.elem0.loc37_16.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9ae]
// CHECK:STDOUT:   %specific_fn.loc37_16.1: <specific function> = specific_function %impl.elem0.loc37_16.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121]
// CHECK:STDOUT:   %bound_method.loc37_16.2: <bound method> = bound_method %int_2.loc37, %specific_fn.loc37_16.1 [concrete = constants.%bound_method.7e5]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc37_16: init %u2 = call %bound_method.loc37_16.2(%int_2.loc37) [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc37_16.1: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc37_16 [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc37_16.2: %u2 = converted %int_2.loc37, %.loc37_16.1 [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc37_16.3: ref %u2 = class_element_access %e.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc37_16.2: %.e0c = impl_witness_access constants.%EqWith.impl_witness.edc, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.3d0]
// CHECK:STDOUT:   %bound_method.loc37_16.3: <bound method> = bound_method %.loc37_16.2, %impl.elem0.loc37_16.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.fb6]
// CHECK:STDOUT:   %specific_fn.loc37_16.2: <specific function> = specific_function %impl.elem0.loc37_16.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_2.ecc, constants.%int_2.ecc) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.5fc]
// CHECK:STDOUT:   %bound_method.loc37_16.4: <bound method> = bound_method %.loc37_16.2, %specific_fn.loc37_16.2 [concrete = constants.%bound_method.23f]
// CHECK:STDOUT:   %.loc37_16.4: %u2 = acquire_value %.loc37_16.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc37: init bool = call %bound_method.loc37_16.4(%.loc37_16.2, %.loc37_16.4)
// CHECK:STDOUT:   %.loc37_16.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc37
// CHECK:STDOUT:   %.loc37_16.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc37, %.loc37_16.5
// CHECK:STDOUT:   if %.loc37_16.6 br !match.case.then.loc37 else br !match.case.else.loc37
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc37:
// CHECK:STDOUT:   %int_1.loc37: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc37_29: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:   %bound_method.loc37_29.1: <bound method> = bound_method %int_1.loc37, %impl.elem0.loc37_29 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b34]
// CHECK:STDOUT:   %specific_fn.loc37_29: <specific function> = specific_function %impl.elem0.loc37_29, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87]
// CHECK:STDOUT:   %bound_method.loc37_29.2: <bound method> = bound_method %int_1.loc37, %specific_fn.loc37_29 [concrete = constants.%bound_method.4d5]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc37_29: init %i64 = call %bound_method.loc37_29.2(%int_1.loc37) [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc37_29: init %i64 = converted %int_1.loc37, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc37_29 [concrete = constants.%int_1.836]
// CHECK:STDOUT:   return %.loc37_29
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc37:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.afb = expr_pattern %Off.ref [concrete] in {
// CHECK:STDOUT:       %Off.ref: %Event = name_ref Off, @Event.%Off [concrete = constants.%Event.val.f5c]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Off.ref: %Event = name_ref Off, @Event.%Off [concrete = constants.%Event.val.f5c]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %impl.elem0.loc38_15.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc38_15.1: <bound method> = bound_method %int_3, %impl.elem0.loc38_15.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.320]
// CHECK:STDOUT:   %specific_fn.loc38_15.1: <specific function> = specific_function %impl.elem0.loc38_15.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121]
// CHECK:STDOUT:   %bound_method.loc38_15.2: <bound method> = bound_method %int_3, %specific_fn.loc38_15.1 [concrete = constants.%bound_method.819]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc38_15: init %u2 = call %bound_method.loc38_15.2(%int_3) [concrete = constants.%int_3.d95]
// CHECK:STDOUT:   %.loc38_15.1: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc38_15 [concrete = constants.%int_3.d95]
// CHECK:STDOUT:   %.loc38_15.2: %u2 = converted %int_3, %.loc38_15.1 [concrete = constants.%int_3.d95]
// CHECK:STDOUT:   %.loc38_15.3: ref %u2 = class_element_access %e.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc38_15.2: %.e0c = impl_witness_access constants.%EqWith.impl_witness.edc, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.3d0]
// CHECK:STDOUT:   %bound_method.loc38_15.3: <bound method> = bound_method %.loc38_15.2, %impl.elem0.loc38_15.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.f27]
// CHECK:STDOUT:   %specific_fn.loc38_15.2: <specific function> = specific_function %impl.elem0.loc38_15.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_2.ecc, constants.%int_2.ecc) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.5fc]
// CHECK:STDOUT:   %bound_method.loc38_15.4: <bound method> = bound_method %.loc38_15.2, %specific_fn.loc38_15.2 [concrete = constants.%bound_method.e9c]
// CHECK:STDOUT:   %.loc38_15.4: %u2 = acquire_value %.loc38_15.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc38: init bool = call %bound_method.loc38_15.4(%.loc38_15.2, %.loc38_15.4)
// CHECK:STDOUT:   %.loc38_15.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc38
// CHECK:STDOUT:   %.loc38_15.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc38, %.loc38_15.5
// CHECK:STDOUT:   if %.loc38_15.6 br !match.case.then.loc38 else br !match.case.else.loc38
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc38:
// CHECK:STDOUT:   %int_0.loc38: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc38_28: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:   %bound_method.loc38_28.1: <bound method> = bound_method %int_0.loc38, %impl.elem0.loc38_28 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.491]
// CHECK:STDOUT:   %specific_fn.loc38_28: <specific function> = specific_function %impl.elem0.loc38_28, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87]
// CHECK:STDOUT:   %bound_method.loc38_28.2: <bound method> = bound_method %int_0.loc38, %specific_fn.loc38_28 [concrete = constants.%bound_method.b36]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc38_28: init %i64 = call %bound_method.loc38_28.2(%int_0.loc38) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc38_28: init %i64 = converted %int_0.loc38, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc38_28 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   return %.loc38_28
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc38:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %int_2.loc40: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem1: %.325 = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc40_10: <bound method> = bound_method %int_2.loc40, %impl.elem1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc40_10(%int_2.loc40) [concrete = constants.%int_-2.962]
// CHECK:STDOUT:   %impl.elem0.loc40: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:   %bound_method.loc40_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %impl.elem0.loc40 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.dea]
// CHECK:STDOUT:   %specific_fn.loc40: <specific function> = specific_function %impl.elem0.loc40, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87]
// CHECK:STDOUT:   %bound_method.loc40_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %specific_fn.loc40 [concrete = constants.%bound_method.fac]
// CHECK:STDOUT:   %.loc40_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-2.962]
// CHECK:STDOUT:   %.loc40_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc40_10.1 [concrete = constants.%int_-2.962]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc40: init %i64 = call %bound_method.loc40_12.2(%.loc40_10.2) [concrete = constants.%int_-2.912]
// CHECK:STDOUT:   %.loc40_12: init %i64 = converted %Core.IntLiteral.as.Negate.impl.Op.call, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc40 [concrete = constants.%int_-2.912]
// CHECK:STDOUT:   return %.loc40_12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_34.1(%self.param: ref %u2.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_34.2(%self.param: ref %u2) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_34.3(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_34.4(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_34.5(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc40(%self.param: ref Core.IntLiteral) = "no_op";
// CHECK:STDOUT:
