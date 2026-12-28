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
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.173: type = facet_type <@ImplicitAs, @ImplicitAs(%u2)> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.035: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.5f2(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.973: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.035 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.4f0: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.1c3, @Core.IntLiteral.as.ImplicitAs.impl.5f2(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.79a: %ImplicitAs.type.173 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.4f0) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.b88: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u2, %ImplicitAs.facet.79a) [concrete]
// CHECK:STDOUT:   %.732: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.b88, %ImplicitAs.facet.79a [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.dca: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.5f2(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.638: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.dca = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.aa8: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.638 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.125: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.638, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.e4d: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.125 [concrete]
// CHECK:STDOUT:   %int_0.fdb: %u2 = int_value 0 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.14d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.d86: %Int.as.Copy.impl.Op.type.14d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.879: <witness> = impl_witness imports.%Copy.impl_witness_table.936, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.ef2: %Copy.type = facet_value %i32, (%Copy.impl_witness.879) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.be4: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.ef2) [concrete]
// CHECK:STDOUT:   %.661: type = fn_type_with_self_type %Copy.WithSelf.Op.type.be4, %Copy.facet.ef2 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.e66: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.556: %Int.as.Copy.impl.Op.type.e66 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn.5ea: <specific function> = specific_function %Int.as.Copy.impl.Op.556, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %Event.Set.type: type = fn_type @Event.Set [concrete]
// CHECK:STDOUT:   %Event.Set: %Event.Set.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.3b6: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.638 [concrete]
// CHECK:STDOUT:   %bound_method.158: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.125 [concrete]
// CHECK:STDOUT:   %int_1.cd4: %u2 = int_value 1 [concrete]
// CHECK:STDOUT:   %Event.On.type: type = fn_type @Event.On [concrete]
// CHECK:STDOUT:   %Event.On: %Event.On.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.d84: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.638 [concrete]
// CHECK:STDOUT:   %bound_method.a28: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.125 [concrete]
// CHECK:STDOUT:   %int_2.830: %u2 = int_value 2 [concrete]
// CHECK:STDOUT:   %uninit: %.4c5 = uninitialized_value [concrete]
// CHECK:STDOUT:   %Event.val.e0e: %Event = struct_value (%int_2.830, %uninit) [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.293: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.638 [concrete]
// CHECK:STDOUT:   %bound_method.610: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.125 [concrete]
// CHECK:STDOUT:   %int_3.d95: %u2 = int_value 3 [concrete]
// CHECK:STDOUT:   %struct: %struct_type.discriminant = struct_value (%int_3.d95) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.48b: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.f68: %UInt.as.Copy.impl.Op.type.48b = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.780: <witness> = impl_witness imports.%Copy.impl_witness_table.c61, @UInt.as.Copy.impl(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %Copy.facet.a7c: %Copy.type = facet_value %u2, (%Copy.impl_witness.780) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.232: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.a7c) [concrete]
// CHECK:STDOUT:   %.844: type = fn_type_with_self_type %Copy.WithSelf.Op.type.232, %Copy.facet.a7c [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.08a: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.e1a: %UInt.as.Copy.impl.Op.type.08a = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.bound: <bound method> = bound_method %int_3.d95, %UInt.as.Copy.impl.Op.e1a [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %UInt.as.Copy.impl.Op.e1a, @UInt.as.Copy.impl.Op(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.107: <bound method> = bound_method %int_3.d95, %UInt.as.Copy.impl.Op.specific_fn [concrete]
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
// CHECK:STDOUT:   %dx.patt.36b: %pattern_type.d94 = value_binding_pattern dx [concrete]
// CHECK:STDOUT:   %dy.patt.ce5: %pattern_type.c0e = value_binding_pattern dy [concrete]
// CHECK:STDOUT:   %tuple.type.8a6: type = tuple_type (%i32, %i64) [concrete]
// CHECK:STDOUT:   %pattern_type.fd5: type = pattern_type %tuple.type.8a6 [concrete]
// CHECK:STDOUT:   %.17f: %pattern_type.fd5 = tuple_pattern (%dx.patt.36b, %dy.patt.ce5) [concrete]
// CHECK:STDOUT:   %EqWith.type.ca6: type = facet_type <@EqWith, @EqWith(%u2)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.8ae: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.9a2(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.b74: %UInt.as.EqWith.impl.Equal.type.8ae = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.2d5: <witness> = impl_witness imports.%EqWith.impl_witness_table.0bb, @UInt.as.EqWith.impl.9a2(%int_2.ecc, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %EqWith.facet.b65: %EqWith.type.ca6 = facet_value %u2, (%EqWith.impl_witness.2d5) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.5b5: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u2, %EqWith.facet.b65) [concrete]
// CHECK:STDOUT:   %.121: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.5b5, %EqWith.facet.b65 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.309: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.9a2(%int_2.ecc, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.4f2: %UInt.as.EqWith.impl.Equal.type.309 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.086: <bound method> = bound_method %int_0.fdb, %UInt.as.EqWith.impl.Equal.4f2 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.f2e: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.4f2, @UInt.as.EqWith.impl.Equal.1(%int_2.ecc, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.e17: <bound method> = bound_method %int_0.fdb, %UInt.as.EqWith.impl.Equal.specific_fn.f2e [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %Int.d4bbe0.2: type = class_type @Int, @Int(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0f1(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.998: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.15c: type = facet_type <@IntFitsIn, @IntFitsIn(%Int.d4bbe0.2) & @AnyInt> [symbolic]
// CHECK:STDOUT:   %From.d68: %facet_type.15c = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.fa0: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%To.fe9, %From.d68) [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.a12: %From.as_type.as.ImplicitAs.impl.Convert.type.fa0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.type.4ed: type = fn_type @Int.as.AnyInt.impl.AsInt, @Int.as.AnyInt.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.d7b: %Int.as.AnyInt.impl.AsInt.type.4ed = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.47e: type = facet_type <@IntFitsIn, @IntFitsIn(%i64) & @AnyInt> [concrete]
// CHECK:STDOUT:   %custom_witness: <witness> = custom_witness (), @IntFitsIn, @IntFitsIn(%i64) [concrete]
// CHECK:STDOUT:   %AnyInt.impl_witness.984: <witness> = impl_witness imports.%AnyInt.impl_witness_table, @Int.as.AnyInt.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.47e = facet_value %i32, (%custom_witness, %AnyInt.impl_witness.984) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.e90: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.d87, @From.as_type.as.ImplicitAs.impl(%int_64, %facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.f4f: %ImplicitAs.type.5a6 = facet_value %i32, (%ImplicitAs.impl_witness.e90) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.f4a: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.f4f) [concrete]
// CHECK:STDOUT:   %.f1e: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.f4a, %ImplicitAs.facet.f4f [concrete]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.b04: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%int_64, %facet_value) [concrete]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.803: %From.as_type.as.ImplicitAs.impl.Convert.type.b04 = struct_value () [concrete]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %From.as_type.as.ImplicitAs.impl.Convert.803, @From.as_type.as.ImplicitAs.impl.Convert(%int_64, %facet_value) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.2f8: <witness> = impl_witness imports.%Copy.impl_witness_table.936, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.facet.ab8: %Copy.type = facet_value %i64, (%Copy.impl_witness.2f8) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f97: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.ab8) [concrete]
// CHECK:STDOUT:   %.137: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f97, %Copy.facet.ab8 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.f0f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3fd: %Int.as.Copy.impl.Op.type.f0f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn.098: <specific function> = specific_function %Int.as.Copy.impl.Op.3fd, @Int.as.Copy.impl.Op(%int_64) [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.c0e = value_binding_pattern n [concrete]
// CHECK:STDOUT:   %tuple.type.27c: type = tuple_type (%i64) [concrete]
// CHECK:STDOUT:   %pattern_type.a0f: type = pattern_type %tuple.type.27c [concrete]
// CHECK:STDOUT:   %.9b3: %pattern_type.a0f = tuple_pattern (%n.patt) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.680: <bound method> = bound_method %int_1.cd4, %UInt.as.EqWith.impl.Equal.4f2 [concrete]
// CHECK:STDOUT:   %bound_method.a94: <bound method> = bound_method %int_1.cd4, %UInt.as.EqWith.impl.Equal.specific_fn.f2e [concrete]
// CHECK:STDOUT:   %pattern_type.cb1: type = pattern_type %empty_tuple.type [concrete]
// CHECK:STDOUT:   %.e84: %pattern_type.cb1 = tuple_pattern () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.bff: <bound method> = bound_method %int_2.830, %UInt.as.EqWith.impl.Equal.4f2 [concrete]
// CHECK:STDOUT:   %bound_method.845: <bound method> = bound_method %int_2.830, %UInt.as.EqWith.impl.Equal.specific_fn.f2e [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.af8: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.0dc, @Core.IntLiteral.as.ImplicitAs.impl.0f1(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.67b: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.af8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.691: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.67b) [concrete]
// CHECK:STDOUT:   %.9ba: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.691, %ImplicitAs.facet.67b [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.32b: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0f1(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.9c0: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.32b = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.4eb: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.9c0 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.8f9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.9c0, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method.db4: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.8f9 [concrete]
// CHECK:STDOUT:   %int_1.836: %i64 = int_value 1 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.f8c: <bound method> = bound_method %int_3.d95, %UInt.as.EqWith.impl.Equal.4f2 [concrete]
// CHECK:STDOUT:   %bound_method.a51: <bound method> = bound_method %int_3.d95, %UInt.as.EqWith.impl.Equal.specific_fn.f2e [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.25a: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.9c0 [concrete]
// CHECK:STDOUT:   %bound_method.076: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.8f9 [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.043: <bound method> = bound_method %int_-2.962, %Core.IntLiteral.as.ImplicitAs.impl.Convert.9c0 [concrete]
// CHECK:STDOUT:   %bound_method.db9: <bound method> = bound_method %int_-2.962, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.8f9 [concrete]
// CHECK:STDOUT:   %int_-2.912: %i64 = int_value -2 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.c34: @Core.IntLiteral.as.ImplicitAs.impl.5f2.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.035) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.5f2.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.973)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.1c3 = impl_witness_table (%Core.import_ref.c34), @Core.IntLiteral.as.ImplicitAs.impl.5f2 [concrete]
// CHECK:STDOUT:   %Core.import_ref.14b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.14d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.d86)]
// CHECK:STDOUT:   %Copy.impl_witness_table.936 = impl_witness_table (%Core.import_ref.14b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.b3c: @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op.type (%UInt.as.Copy.impl.Op.type.48b) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op (constants.%UInt.as.Copy.impl.Op.f68)]
// CHECK:STDOUT:   %Copy.impl_witness_table.c61 = impl_witness_table (%Core.import_ref.b3c), @UInt.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.dcb: @UInt.as.EqWith.impl.9a2.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.8ae) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.9a2.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.b74)]
// CHECK:STDOUT:   %Core.import_ref.fff = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.0bb = impl_witness_table (%Core.import_ref.dcb, %Core.import_ref.fff), @UInt.as.EqWith.impl.9a2 [concrete]
// CHECK:STDOUT:   %Core.import_ref.c31: @Core.IntLiteral.as.ImplicitAs.impl.0f1.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0f1.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.998)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.0dc = impl_witness_table (%Core.import_ref.c31), @Core.IntLiteral.as.ImplicitAs.impl.0f1 [concrete]
// CHECK:STDOUT:   %Core.import_ref.4c5e: @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert.type (%From.as_type.as.ImplicitAs.impl.Convert.type.fa0) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert (constants.%From.as_type.as.ImplicitAs.impl.Convert.a12)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.d87 = impl_witness_table (%Core.import_ref.4c5e), @From.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.47b: Core.IntLiteral = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%N (constants.%N)]
// CHECK:STDOUT:   %Core.import_ref.777: @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt.type (%Int.as.AnyInt.impl.AsInt.type.4ed) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt (constants.%Int.as.AnyInt.impl.AsInt.d7b)]
// CHECK:STDOUT:   %AnyInt.impl_witness_table = impl_witness_table (%Core.import_ref.47b, %Core.import_ref.777), @Int.as.AnyInt.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.900: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.900), @Core.IntLiteral.as.Negate.impl [concrete]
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
// CHECK:STDOUT:   %impl.elem0.loc25_1.1: %.732 = impl_witness_access constants.%ImplicitAs.impl_witness.4f0, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.638]
// CHECK:STDOUT:   %bound_method.loc25_1.1: <bound method> = bound_method %int_3, %impl.elem0.loc25_1.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.293]
// CHECK:STDOUT:   %specific_fn.loc25_1.1: <specific function> = specific_function %impl.elem0.loc25_1.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.125]
// CHECK:STDOUT:   %bound_method.loc25_1.2: <bound method> = bound_method %int_3, %specific_fn.loc25_1.1 [concrete = constants.%bound_method.610]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc25_1.2(%int_3) [concrete = constants.%int_3.d95]
// CHECK:STDOUT:   %.loc25_1.2: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_3.d95]
// CHECK:STDOUT:   %.loc25_1.3: %u2 = converted %int_3, %.loc25_1.2 [concrete = constants.%int_3.d95]
// CHECK:STDOUT:   %.loc25_1.4: %struct_type.discriminant = struct_literal (%.loc25_1.3) [concrete = constants.%struct]
// CHECK:STDOUT:   %impl.elem0.loc25_1.2: %.844 = impl_witness_access constants.%Copy.impl_witness.780, element0 [concrete = constants.%UInt.as.Copy.impl.Op.e1a]
// CHECK:STDOUT:   %bound_method.loc25_1.3: <bound method> = bound_method %.loc25_1.3, %impl.elem0.loc25_1.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound]
// CHECK:STDOUT:   %specific_fn.loc25_1.2: <specific function> = specific_function %impl.elem0.loc25_1.2, @UInt.as.Copy.impl.Op(constants.%int_2.ecc) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc25_1.4: <bound method> = bound_method %.loc25_1.3, %specific_fn.loc25_1.2 [concrete = constants.%bound_method.107]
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
// CHECK:STDOUT: fn @Event.Move(%_.param.loc20_14.1: %i32, %_.param.loc20_14.2: %i32) -> out %return.param: %Event {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc20_14.1: ref %u2 = class_element_access %return.param, element0
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc20_14.1: %.732 = impl_witness_access constants.%ImplicitAs.impl_witness.4f0, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.638]
// CHECK:STDOUT:   %bound_method.loc20_14.1: <bound method> = bound_method %int_0, %impl.elem0.loc20_14.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.aa8]
// CHECK:STDOUT:   %specific_fn.loc20_14.1: <specific function> = specific_function %impl.elem0.loc20_14.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.125]
// CHECK:STDOUT:   %bound_method.loc20_14.2: <bound method> = bound_method %int_0, %specific_fn.loc20_14.1 [concrete = constants.%bound_method.e4d]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc20_14.2(%int_0) [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc20_14.2: init %u2 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc20_14.3: init %u2 to %.loc20_14.1 = in_place_init %.loc20_14.2 [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc20_14.4: ref %.4c5 = class_element_access %return.param, element1
// CHECK:STDOUT:   %.loc20_14.5: ref %tuple.type.35f = class_element_access %.loc20_14.4, element0
// CHECK:STDOUT:   %.loc21_25.1: %tuple.type.35f = tuple_literal (%_.param.loc20_14.1, %_.param.loc20_14.2)
// CHECK:STDOUT:   %impl.elem0.loc20_14.2: %.661 = impl_witness_access constants.%Copy.impl_witness.879, element0 [concrete = constants.%Int.as.Copy.impl.Op.556]
// CHECK:STDOUT:   %bound_method.loc20_14.3: <bound method> = bound_method %_.param.loc20_14.1, %impl.elem0.loc20_14.2
// CHECK:STDOUT:   %specific_fn.loc20_14.2: <specific function> = specific_function %impl.elem0.loc20_14.2, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.5ea]
// CHECK:STDOUT:   %bound_method.loc20_14.4: <bound method> = bound_method %_.param.loc20_14.1, %specific_fn.loc20_14.2
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc20_14.1: init %i32 = call %bound_method.loc20_14.4(%_.param.loc20_14.1)
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %.loc20_14.5, element0
// CHECK:STDOUT:   %.loc21_25.2: init %i32 to %tuple.elem0 = in_place_init %Int.as.Copy.impl.Op.call.loc20_14.1
// CHECK:STDOUT:   %impl.elem0.loc20_14.3: %.661 = impl_witness_access constants.%Copy.impl_witness.879, element0 [concrete = constants.%Int.as.Copy.impl.Op.556]
// CHECK:STDOUT:   %bound_method.loc20_14.5: <bound method> = bound_method %_.param.loc20_14.2, %impl.elem0.loc20_14.3
// CHECK:STDOUT:   %specific_fn.loc20_14.3: <specific function> = specific_function %impl.elem0.loc20_14.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.5ea]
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
// CHECK:STDOUT:   %impl.elem0.loc20_14.1: %.732 = impl_witness_access constants.%ImplicitAs.impl_witness.4f0, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.638]
// CHECK:STDOUT:   %bound_method.loc20_14.1: <bound method> = bound_method %int_1, %impl.elem0.loc20_14.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.3b6]
// CHECK:STDOUT:   %specific_fn.loc20_14.1: <specific function> = specific_function %impl.elem0.loc20_14.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.125]
// CHECK:STDOUT:   %bound_method.loc20_14.2: <bound method> = bound_method %int_1, %specific_fn.loc20_14.1 [concrete = constants.%bound_method.158]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc20_14.2(%int_1) [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc20_14.2: init %u2 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc20_14.3: init %u2 to %.loc20_14.1 = in_place_init %.loc20_14.2 [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc20_14.4: ref %.4c5 = class_element_access %return.param, element1
// CHECK:STDOUT:   %.loc20_14.5: ref %tuple.type.294 = class_element_access %.loc20_14.4, element1
// CHECK:STDOUT:   %.loc22_18.1: %tuple.type.294 = tuple_literal (%_.param)
// CHECK:STDOUT:   %impl.elem0.loc20_14.2: %.661 = impl_witness_access constants.%Copy.impl_witness.879, element0 [concrete = constants.%Int.as.Copy.impl.Op.556]
// CHECK:STDOUT:   %bound_method.loc20_14.3: <bound method> = bound_method %_.param, %impl.elem0.loc20_14.2
// CHECK:STDOUT:   %specific_fn.loc20_14.2: <specific function> = specific_function %impl.elem0.loc20_14.2, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.5ea]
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
// CHECK:STDOUT:   %impl.elem0: %.732 = impl_witness_access constants.%ImplicitAs.impl_witness.4f0, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.638]
// CHECK:STDOUT:   %bound_method.loc20_14.1: <bound method> = bound_method %int_2, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.d84]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.125]
// CHECK:STDOUT:   %bound_method.loc20_14.2: <bound method> = bound_method %int_2, %specific_fn [concrete = constants.%bound_method.a28]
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
// CHECK:STDOUT:   %impl.elem0.loc35_34.1: %.732 = impl_witness_access constants.%ImplicitAs.impl_witness.4f0, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.638]
// CHECK:STDOUT:   %bound_method.loc35_34.1: <bound method> = bound_method %int_0.loc35, %impl.elem0.loc35_34.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.aa8]
// CHECK:STDOUT:   %specific_fn.loc35_34.1: <specific function> = specific_function %impl.elem0.loc35_34.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.125]
// CHECK:STDOUT:   %bound_method.loc35_34.2: <bound method> = bound_method %int_0.loc35, %specific_fn.loc35_34.1 [concrete = constants.%bound_method.e4d]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc35: init %u2 = call %bound_method.loc35_34.2(%int_0.loc35) [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc35_34.1: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc35 [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc35_34.2: %u2 = converted %int_0.loc35, %.loc35_34.1 [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc35_34.3: ref %u2 = class_element_access %e.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc35_34.2: %.121 = impl_witness_access constants.%EqWith.impl_witness.2d5, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.4f2]
// CHECK:STDOUT:   %bound_method.loc35_34.3: <bound method> = bound_method %.loc35_34.2, %impl.elem0.loc35_34.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.086]
// CHECK:STDOUT:   %specific_fn.loc35_34.2: <specific function> = specific_function %impl.elem0.loc35_34.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_2.ecc, constants.%int_2.ecc) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.f2e]
// CHECK:STDOUT:   %bound_method.loc35_34.4: <bound method> = bound_method %.loc35_34.2, %specific_fn.loc35_34.2 [concrete = constants.%bound_method.e17]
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
// CHECK:STDOUT:   %impl.elem0.loc35_34.3: %.f1e = impl_witness_access constants.%ImplicitAs.impl_witness.e90, element0 [concrete = constants.%From.as_type.as.ImplicitAs.impl.Convert.803]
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
// CHECK:STDOUT:   %impl.elem0.loc35_46: %.137 = impl_witness_access constants.%Copy.impl_witness.2f8, element0 [concrete = constants.%Int.as.Copy.impl.Op.3fd]
// CHECK:STDOUT:   %bound_method.loc35_46.1: <bound method> = bound_method %dy.ref, %impl.elem0.loc35_46
// CHECK:STDOUT:   %specific_fn.loc35_46: <specific function> = specific_function %impl.elem0.loc35_46, @Int.as.Copy.impl.Op(constants.%int_64) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.098]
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
// CHECK:STDOUT:   %impl.elem0.loc36_23.1: %.732 = impl_witness_access constants.%ImplicitAs.impl_witness.4f0, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.638]
// CHECK:STDOUT:   %bound_method.loc36_23.1: <bound method> = bound_method %int_1.loc36, %impl.elem0.loc36_23.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.3b6]
// CHECK:STDOUT:   %specific_fn.loc36_23.1: <specific function> = specific_function %impl.elem0.loc36_23.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.125]
// CHECK:STDOUT:   %bound_method.loc36_23.2: <bound method> = bound_method %int_1.loc36, %specific_fn.loc36_23.1 [concrete = constants.%bound_method.158]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc36: init %u2 = call %bound_method.loc36_23.2(%int_1.loc36) [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc36_23.1: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc36 [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc36_23.2: %u2 = converted %int_1.loc36, %.loc36_23.1 [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc36_23.3: ref %u2 = class_element_access %e.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc36_23.2: %.121 = impl_witness_access constants.%EqWith.impl_witness.2d5, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.4f2]
// CHECK:STDOUT:   %bound_method.loc36_23.3: <bound method> = bound_method %.loc36_23.2, %impl.elem0.loc36_23.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.680]
// CHECK:STDOUT:   %specific_fn.loc36_23.2: <specific function> = specific_function %impl.elem0.loc36_23.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_2.ecc, constants.%int_2.ecc) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.f2e]
// CHECK:STDOUT:   %bound_method.loc36_23.4: <bound method> = bound_method %.loc36_23.2, %specific_fn.loc36_23.2 [concrete = constants.%bound_method.a94]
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
// CHECK:STDOUT:   %impl.elem0.loc36_23.3: %.f1e = impl_witness_access constants.%ImplicitAs.impl_witness.e90, element0 [concrete = constants.%From.as_type.as.ImplicitAs.impl.Convert.803]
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
// CHECK:STDOUT:   %impl.elem0.loc36_35: %.137 = impl_witness_access constants.%Copy.impl_witness.2f8, element0 [concrete = constants.%Int.as.Copy.impl.Op.3fd]
// CHECK:STDOUT:   %bound_method.loc36_35.1: <bound method> = bound_method %n.ref, %impl.elem0.loc36_35
// CHECK:STDOUT:   %specific_fn.loc36_35: <specific function> = specific_function %impl.elem0.loc36_35, @Int.as.Copy.impl.Op(constants.%int_64) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.098]
// CHECK:STDOUT:   %bound_method.loc36_35.2: <bound method> = bound_method %n.ref, %specific_fn.loc36_35
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc36: init %i64 = call %bound_method.loc36_35.2(%n.ref)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call.loc36
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc36:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %.loc37_14: %pattern_type.cb1 = tuple_pattern () [concrete = constants.%.e84]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_2.loc37: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem0.loc37_16.1: %.732 = impl_witness_access constants.%ImplicitAs.impl_witness.4f0, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.638]
// CHECK:STDOUT:   %bound_method.loc37_16.1: <bound method> = bound_method %int_2.loc37, %impl.elem0.loc37_16.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.d84]
// CHECK:STDOUT:   %specific_fn.loc37_16.1: <specific function> = specific_function %impl.elem0.loc37_16.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.125]
// CHECK:STDOUT:   %bound_method.loc37_16.2: <bound method> = bound_method %int_2.loc37, %specific_fn.loc37_16.1 [concrete = constants.%bound_method.a28]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc37_16: init %u2 = call %bound_method.loc37_16.2(%int_2.loc37) [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc37_16.1: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc37_16 [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc37_16.2: %u2 = converted %int_2.loc37, %.loc37_16.1 [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc37_16.3: ref %u2 = class_element_access %e.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc37_16.2: %.121 = impl_witness_access constants.%EqWith.impl_witness.2d5, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.4f2]
// CHECK:STDOUT:   %bound_method.loc37_16.3: <bound method> = bound_method %.loc37_16.2, %impl.elem0.loc37_16.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.bff]
// CHECK:STDOUT:   %specific_fn.loc37_16.2: <specific function> = specific_function %impl.elem0.loc37_16.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_2.ecc, constants.%int_2.ecc) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.f2e]
// CHECK:STDOUT:   %bound_method.loc37_16.4: <bound method> = bound_method %.loc37_16.2, %specific_fn.loc37_16.2 [concrete = constants.%bound_method.845]
// CHECK:STDOUT:   %.loc37_16.4: %u2 = acquire_value %.loc37_16.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc37: init bool = call %bound_method.loc37_16.4(%.loc37_16.2, %.loc37_16.4)
// CHECK:STDOUT:   %.loc37_16.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc37
// CHECK:STDOUT:   %.loc37_16.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc37, %.loc37_16.5
// CHECK:STDOUT:   if %.loc37_16.6 br !match.case.then.loc37 else br !match.case.else.loc37
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc37:
// CHECK:STDOUT:   %int_1.loc37: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc37_29: %.9ba = impl_witness_access constants.%ImplicitAs.impl_witness.af8, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.9c0]
// CHECK:STDOUT:   %bound_method.loc37_29.1: <bound method> = bound_method %int_1.loc37, %impl.elem0.loc37_29 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.4eb]
// CHECK:STDOUT:   %specific_fn.loc37_29: <specific function> = specific_function %impl.elem0.loc37_29, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.8f9]
// CHECK:STDOUT:   %bound_method.loc37_29.2: <bound method> = bound_method %int_1.loc37, %specific_fn.loc37_29 [concrete = constants.%bound_method.db4]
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
// CHECK:STDOUT:   %impl.elem0.loc38_15.1: %.732 = impl_witness_access constants.%ImplicitAs.impl_witness.4f0, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.638]
// CHECK:STDOUT:   %bound_method.loc38_15.1: <bound method> = bound_method %int_3, %impl.elem0.loc38_15.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.293]
// CHECK:STDOUT:   %specific_fn.loc38_15.1: <specific function> = specific_function %impl.elem0.loc38_15.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.125]
// CHECK:STDOUT:   %bound_method.loc38_15.2: <bound method> = bound_method %int_3, %specific_fn.loc38_15.1 [concrete = constants.%bound_method.610]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc38_15: init %u2 = call %bound_method.loc38_15.2(%int_3) [concrete = constants.%int_3.d95]
// CHECK:STDOUT:   %.loc38_15.1: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc38_15 [concrete = constants.%int_3.d95]
// CHECK:STDOUT:   %.loc38_15.2: %u2 = converted %int_3, %.loc38_15.1 [concrete = constants.%int_3.d95]
// CHECK:STDOUT:   %.loc38_15.3: ref %u2 = class_element_access %e.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc38_15.2: %.121 = impl_witness_access constants.%EqWith.impl_witness.2d5, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.4f2]
// CHECK:STDOUT:   %bound_method.loc38_15.3: <bound method> = bound_method %.loc38_15.2, %impl.elem0.loc38_15.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.f8c]
// CHECK:STDOUT:   %specific_fn.loc38_15.2: <specific function> = specific_function %impl.elem0.loc38_15.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_2.ecc, constants.%int_2.ecc) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.f2e]
// CHECK:STDOUT:   %bound_method.loc38_15.4: <bound method> = bound_method %.loc38_15.2, %specific_fn.loc38_15.2 [concrete = constants.%bound_method.a51]
// CHECK:STDOUT:   %.loc38_15.4: %u2 = acquire_value %.loc38_15.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc38: init bool = call %bound_method.loc38_15.4(%.loc38_15.2, %.loc38_15.4)
// CHECK:STDOUT:   %.loc38_15.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc38
// CHECK:STDOUT:   %.loc38_15.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc38, %.loc38_15.5
// CHECK:STDOUT:   if %.loc38_15.6 br !match.case.then.loc38 else br !match.case.else.loc38
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc38:
// CHECK:STDOUT:   %int_0.loc38: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc38_28: %.9ba = impl_witness_access constants.%ImplicitAs.impl_witness.af8, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.9c0]
// CHECK:STDOUT:   %bound_method.loc38_28.1: <bound method> = bound_method %int_0.loc38, %impl.elem0.loc38_28 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.25a]
// CHECK:STDOUT:   %specific_fn.loc38_28: <specific function> = specific_function %impl.elem0.loc38_28, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.8f9]
// CHECK:STDOUT:   %bound_method.loc38_28.2: <bound method> = bound_method %int_0.loc38, %specific_fn.loc38_28 [concrete = constants.%bound_method.076]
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
// CHECK:STDOUT:   %impl.elem0.loc40: %.9ba = impl_witness_access constants.%ImplicitAs.impl_witness.af8, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.9c0]
// CHECK:STDOUT:   %bound_method.loc40_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %impl.elem0.loc40 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.043]
// CHECK:STDOUT:   %specific_fn.loc40: <specific function> = specific_function %impl.elem0.loc40, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.8f9]
// CHECK:STDOUT:   %bound_method.loc40_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %specific_fn.loc40 [concrete = constants.%bound_method.db9]
// CHECK:STDOUT:   %.loc40_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-2.962]
// CHECK:STDOUT:   %.loc40_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc40_10.1 [concrete = constants.%int_-2.962]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc40: init %i64 = call %bound_method.loc40_12.2(%.loc40_10.2) [concrete = constants.%int_-2.912]
// CHECK:STDOUT:   %.loc40_12: init %i64 = converted %Core.IntLiteral.as.Negate.impl.Op.call, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc40 [concrete = constants.%int_-2.912]
// CHECK:STDOUT:   return %.loc40_12
// CHECK:STDOUT: }
// CHECK:STDOUT:
