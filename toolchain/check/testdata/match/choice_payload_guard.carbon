// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/choice_payload_guard.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/choice_payload_guard.carbon

// A guard on a payload-destructuring alternative arm (re-platform plan
// S2d): the arm's test compares the discriminant, the bind pass extracts
// the payload and initializes the payload binding, and only then does the
// guard evaluate — with the payload binding in scope
// (docs/design/pattern_matching.md, "Guards"). A failed guard falls
// through to the next arm: the same alternative is matched twice — once
// guarded, once unguarded — so `.Success` values split on the guard while
// `.Failure` stays reachable, and the unguarded arms cover both alternatives
// (a trailing `default` would be dead, W-078a; post-drop this shape is a
// near-duplicate of exhaustive_choice.carbon's guarded_duplicate —
// acceptable redundancy, recorded in fork/w078a/plan.md §6.5).
//@dump-sem-ir-begin
choice IntResult {
  Success(value: i32),
  Failure
}

fn Consume(r: IntResult) -> i32 {
  match (r) {
    case .Success(v: i32) if (v > 0) => { return v; }
    case .Success(w: i32) => { return w - 1; }
    case .Failure => { return -10; }
  }
  return -3;
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- choice_payload_guard.carbon = $choice_payload_guard
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %IntResult: type = class_type @IntResult [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.855: type = custom_layout_type {size=4, align=4, .Success@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.e04: type = struct_type {.discriminant: %u1, .payload: %.855} [concrete]
// CHECK:STDOUT:   %complete_type.8d9: <witness> = complete_type_witness %struct_type.discriminant.payload.e04 [concrete]
// CHECK:STDOUT:   %struct_type.discriminant: type = struct_type {.discriminant: %u1} [concrete]
// CHECK:STDOUT:   %_.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %_.patt: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt [concrete]
// CHECK:STDOUT:   %.918: Core.Form = init_form %IntResult [concrete]
// CHECK:STDOUT:   %pattern_type.e14: type = pattern_type %IntResult [concrete]
// CHECK:STDOUT:   %return.param_patt.3e8: %pattern_type.e14 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.437: %pattern_type.e14 = return_slot_pattern %return.param_patt.3e8, %IntResult [concrete]
// CHECK:STDOUT:   %IntResult.Success.type: type = fn_type @IntResult.Success [concrete]
// CHECK:STDOUT:   %IntResult.Success: %IntResult.Success.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.291: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.9a7, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.178: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.291) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6ab: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.178) [concrete]
// CHECK:STDOUT:   %.8e1: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6ab, %ImplicitAs.facet.178 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.761: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f4: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.761 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.761, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.2a1: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c66: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.0fb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c66, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.ec0, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.50f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.761 [concrete]
// CHECK:STDOUT:   %bound_method.564: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %struct: %struct_type.discriminant = struct_value (%int_1.5c2) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.035: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.545: %UInt.as.Copy.impl.Op.type.035 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.121: <witness> = impl_witness imports.%Copy.impl_witness_table.f41, @UInt.as.Copy.impl(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Copy.facet.173: %Copy.type = facet_value %u1, (%Copy.impl_witness.121) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c1d: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.173) [concrete]
// CHECK:STDOUT:   %.c4a: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c1d, %Copy.facet.173 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.d68: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.eec: %UInt.as.Copy.impl.Op.type.d68 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.Copy.impl.Op.eec [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %UInt.as.Copy.impl.Op.eec, @UInt.as.Copy.impl.Op(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.7b9: <bound method> = bound_method %int_1.5c2, %UInt.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %uninit: %.855 = uninitialized_value [concrete]
// CHECK:STDOUT:   %IntResult.val: %IntResult = struct_value (%int_1.5c2, %uninit) [concrete]
// CHECK:STDOUT:   %.2c4: ref %IntResult = temporary invalid, %IntResult.val [concrete]
// CHECK:STDOUT:   %r.param_patt: %pattern_type.e14 = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt: %pattern_type.e14 = wrapper_binding_pattern r, %r.param_patt [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Consume.type: type = fn_type @Consume [concrete]
// CHECK:STDOUT:   %Consume: %Consume.type = struct_value () [concrete]
// CHECK:STDOUT:   %v.patt: %pattern_type.d94 = value_binding_pattern v [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %.d4d: %pattern_type.6e0 = tuple_pattern (%v.patt) [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.4f4: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.ea9: %UInt.as.EqWith.impl.Equal.type.4f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.077: <witness> = impl_witness imports.%EqWith.impl_witness_table.a6f, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.152: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.077) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.d99: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.152) [concrete]
// CHECK:STDOUT:   %.de2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.d99, %EqWith.facet.152 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.ac7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.c2c: %UInt.as.EqWith.impl.Equal.type.ac7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.be4: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.c2c [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.1d6: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.c2c, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.183: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.1d6 [concrete]
// CHECK:STDOUT:   %OrderedWith.type.d71: type = facet_type <@OrderedWith, @OrderedWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2af437.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %T.4e4: %ImplicitAs.type.2af437.1 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.f933c3.1: type = fn_type @Int.as.OrderedWith.impl.Greater.2, @Int.as.OrderedWith.impl.837(%N, %T.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.ea04ea.1: %Int.as.OrderedWith.impl.Greater.type.f933c3.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.f933c3.2: type = fn_type @Int.as.OrderedWith.impl.Greater.3, @Int.as.OrderedWith.impl.837(%N, %T.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.ea04ea.2: %Int.as.OrderedWith.impl.Greater.type.f933c3.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.972: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.05a: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.7b3, @Int.as.OrderedWith.impl.837(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.03c: %OrderedWith.type.d71 = facet_value %i32, (%OrderedWith.impl_witness.05a) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.fcb: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(Core.IntLiteral, %OrderedWith.facet.03c) [concrete]
// CHECK:STDOUT:   %.482: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.fcb, %OrderedWith.facet.03c [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.326496.1: type = fn_type @Int.as.OrderedWith.impl.Greater.3, @Int.as.OrderedWith.impl.837(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.31ed6f.1: %Int.as.OrderedWith.impl.Greater.type.326496.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.326496.2: type = fn_type @Int.as.OrderedWith.impl.Greater.2, @Int.as.OrderedWith.impl.837(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.31ed6f.2: %Int.as.OrderedWith.impl.Greater.type.326496.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn.485ccf.1: <specific function> = specific_function %Int.as.OrderedWith.impl.Greater.31ed6f.2, @Int.as.OrderedWith.impl.Greater.2(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn.485ccf.2: <specific function> = specific_function %Int.as.OrderedWith.impl.Greater.31ed6f.1, @Int.as.OrderedWith.impl.Greater.3(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet.972 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ef6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.79d: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %w.patt: %pattern_type.d94 = value_binding_pattern w [concrete]
// CHECK:STDOUT:   %.1f6: %pattern_type.6e0 = tuple_pattern (%w.patt) [concrete]
// CHECK:STDOUT:   %SubWith.type.4af: type = facet_type <@SubWith, @SubWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %U.4e4: %ImplicitAs.type.2af437.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.590659.1: type = fn_type @Int.as.SubWith.impl.Op.2, @Int.as.SubWith.impl.c54(%N, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.a89f50.1: %Int.as.SubWith.impl.Op.type.590659.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.590659.2: type = fn_type @Int.as.SubWith.impl.Op.3, @Int.as.SubWith.impl.c54(%N, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.a89f50.2: %Int.as.SubWith.impl.Op.type.590659.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubWith.impl_witness.b48: <witness> = impl_witness imports.%SubWith.impl_witness_table.c59, @Int.as.SubWith.impl.c54(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %SubWith.facet.4f2: %SubWith.type.4af = facet_value %i32, (%SubWith.impl_witness.b48) [concrete]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.ac0: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(Core.IntLiteral, %SubWith.facet.4f2) [concrete]
// CHECK:STDOUT:   %.a6c: type = fn_type_with_self_type %SubWith.WithSelf.Op.type.ac0, %SubWith.facet.4f2 [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.34ccb8.1: type = fn_type @Int.as.SubWith.impl.Op.3, @Int.as.SubWith.impl.c54(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.9c3f0d.1: %Int.as.SubWith.impl.Op.type.34ccb8.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.34ccb8.2: type = fn_type @Int.as.SubWith.impl.Op.2, @Int.as.SubWith.impl.c54(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.9c3f0d.2: %Int.as.SubWith.impl.Op.type.34ccb8.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn.1faa9f.1: <specific function> = specific_function %Int.as.SubWith.impl.Op.9c3f0d.2, @Int.as.SubWith.impl.Op.2(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn.1faa9f.2: <specific function> = specific_function %Int.as.SubWith.impl.Op.9c3f0d.1, @Int.as.SubWith.impl.Op.3(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9c8: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %bound_method.5fc: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.f9d: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.c2c [concrete]
// CHECK:STDOUT:   %bound_method.1d9: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.1d6 [concrete]
// CHECK:STDOUT:   %int_10: Core.IntLiteral = int_value 10 [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness imports.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value Core.IntLiteral, (%Negate.impl_witness) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.5f5: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [concrete]
// CHECK:STDOUT:   %.59d: type = fn_type_with_self_type %Negate.WithSelf.Op.type.5f5, %Negate.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.type: type = fn_type @Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op: %Core.IntLiteral.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound.599: <bound method> = bound_method %int_10, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-10.06d: Core.IntLiteral = int_value -10 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.800: <bound method> = bound_method %int_-10.06d, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %bound_method.768: <bound method> = bound_method %int_-10.06d, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_-10.bee: %i32 = int_value -10 [concrete]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound.64e: <bound method> = bound_method %int_3, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-3.0b0: Core.IntLiteral = int_value -3 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.79c: <bound method> = bound_method %int_-3.0b0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %bound_method.5e1: <bound method> = bound_method %int_-3.0b0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_-3.ce9: %i32 = int_value -3 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ac4: @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.9a7 = impl_witness_table (%Core.import_ref.ac4), @Core.IntLiteral.as.ImplicitAs.impl.b0c [concrete]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.74f: @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op.type (%UInt.as.Copy.impl.Op.type.035) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op (constants.%UInt.as.Copy.impl.Op.545)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f41 = impl_witness_table (%Core.import_ref.74f), @UInt.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.602: @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.4f4) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.ea9)]
// CHECK:STDOUT:   %Core.import_ref.3bd = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a6f = impl_witness_table (%Core.import_ref.602, %Core.import_ref.3bd), @UInt.as.EqWith.impl.dc4 [concrete]
// CHECK:STDOUT:   %Core.import_ref.1d0 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.4ab = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.64a: @Int.as.OrderedWith.impl.837.%Int.as.OrderedWith.impl.Greater.type.2 (%Int.as.OrderedWith.impl.Greater.type.f933c3.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.837.%Int.as.OrderedWith.impl.Greater.2 (constants.%Int.as.OrderedWith.impl.Greater.ea04ea.1)]
// CHECK:STDOUT:   %Core.import_ref.e100 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.7b3 = impl_witness_table (%Core.import_ref.1d0, %Core.import_ref.4ab, %Core.import_ref.64a, %Core.import_ref.e100), @Int.as.OrderedWith.impl.837 [concrete]
// CHECK:STDOUT:   %Core.Greater.b30: @Int.as.OrderedWith.impl.837.%Int.as.OrderedWith.impl.Greater.type.1 (%Int.as.OrderedWith.impl.Greater.type.f933c3.2) = import_ref Core//prelude/types/int, Greater, loaded [symbolic = @Int.as.OrderedWith.impl.837.%Int.as.OrderedWith.impl.Greater.1 (constants.%Int.as.OrderedWith.impl.Greater.ea04ea.2)]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.613: @Int.as.SubWith.impl.c54.%Int.as.SubWith.impl.Op.type.2 (%Int.as.SubWith.impl.Op.type.590659.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.SubWith.impl.c54.%Int.as.SubWith.impl.Op.2 (constants.%Int.as.SubWith.impl.Op.a89f50.1)]
// CHECK:STDOUT:   %SubWith.impl_witness_table.c59 = impl_witness_table (%Core.import_ref.dcfa65.2, %Core.import_ref.613), @Int.as.SubWith.impl.c54 [concrete]
// CHECK:STDOUT:   %Core.Op.b6a: @Int.as.SubWith.impl.c54.%Int.as.SubWith.impl.Op.type.1 (%Int.as.SubWith.impl.Op.type.590659.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.SubWith.impl.c54.%Int.as.SubWith.impl.Op.1 (constants.%Int.as.SubWith.impl.Op.a89f50.2)]
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9c3: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.9c3), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %IntResult.Success.decl: %IntResult.Success.type = fn_decl @IntResult.Success [concrete = constants.%IntResult.Success] {
// CHECK:STDOUT:     %_.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%_.param_patt]
// CHECK:STDOUT:     %_.patt: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt [concrete = constants.%_.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.e14 = out_param_pattern [concrete = constants.%return.param_patt.3e8]
// CHECK:STDOUT:     %return.patt: %pattern_type.e14 = return_slot_pattern %return.param_patt, constants.%IntResult [concrete = constants.%return.patt.437]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc25_18.9: Core.Form = init_form constants.%IntResult [concrete = constants.%.918]
// CHECK:STDOUT:     %_.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %_: %i32 = wrapper_binding _, %_.param
// CHECK:STDOUT:     %return.param: ref %IntResult = out_param call_param1
// CHECK:STDOUT:     %return: ref %IntResult = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %IntResult.decl: type = class_decl @IntResult [concrete = constants.%IntResult] {} {}
// CHECK:STDOUT:   %Consume.decl: %Consume.type = fn_decl @Consume [concrete = constants.%Consume] {
// CHECK:STDOUT:     %r.param_patt: %pattern_type.e14 = value_param_pattern [concrete = constants.%r.param_patt]
// CHECK:STDOUT:     %r.patt: %pattern_type.e14 = wrapper_binding_pattern r, %r.param_patt [concrete = constants.%r.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc30 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc30: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc30: Core.Form = init_form %i32.loc30 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %r.param: %IntResult = value_param call_param0
// CHECK:STDOUT:     %IntResult.ref: type = name_ref IntResult, file.%IntResult.decl [concrete = constants.%IntResult]
// CHECK:STDOUT:     %r: %IntResult = wrapper_binding r, %r.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @IntResult {
// CHECK:STDOUT:   %value.param: %i32 = value_param call_param0
// CHECK:STDOUT:   %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %value: %i32 = wrapper_binding value, %value.param
// CHECK:STDOUT:   %.loc28_1.1: type = custom_layout_type {size=4, align=4, .Success@0: %tuple.type.294} [concrete = constants.%.855]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.discriminant.payload.e04 [concrete = constants.%complete_type.8d9]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc28_1.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc28_1.1: <bound method> = bound_method %int_1, %impl.elem0.loc28_1.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.50f]
// CHECK:STDOUT:   %specific_fn.loc28_1.1: <specific function> = specific_function %impl.elem0.loc28_1.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014]
// CHECK:STDOUT:   %bound_method.loc28_1.2: <bound method> = bound_method %int_1, %specific_fn.loc28_1.1 [concrete = constants.%bound_method.564]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc28_1.2(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc28_1.2: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc28_1.3: %u1 = converted %int_1, %.loc28_1.2 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc28_1.4: %struct_type.discriminant = struct_literal (%.loc28_1.3) [concrete = constants.%struct]
// CHECK:STDOUT:   %impl.elem0.loc28_1.2: %.c4a = impl_witness_access constants.%Copy.impl_witness.121, element0 [concrete = constants.%UInt.as.Copy.impl.Op.eec]
// CHECK:STDOUT:   %bound_method.loc28_1.3: <bound method> = bound_method %.loc28_1.3, %impl.elem0.loc28_1.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound]
// CHECK:STDOUT:   %specific_fn.loc28_1.2: <specific function> = specific_function %impl.elem0.loc28_1.2, @UInt.as.Copy.impl.Op(constants.%int_1.5b8) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc28_1.4: <bound method> = bound_method %.loc28_1.3, %specific_fn.loc28_1.2 [concrete = constants.%bound_method.7b9]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.call: init %u1 = call %bound_method.loc28_1.4(%.loc28_1.3) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc28_1.5: ref %IntResult = temporary_storage
// CHECK:STDOUT:   %.loc28_1.6: ref %u1 = class_element_access %.loc28_1.5, element0
// CHECK:STDOUT:   %.loc28_1.7: init %u1 to %.loc28_1.6 = in_place_init %UInt.as.Copy.impl.Op.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc28_1.8: ref %.855 = class_element_access %.loc28_1.5, element1
// CHECK:STDOUT:   %uninit: %.855 = uninitialized_value [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc28_1.9: init %.855 to %.loc28_1.8 = in_place_init %uninit [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc28_1.10: init %IntResult to %.loc28_1.5 = class_init (%.loc28_1.7, %.loc28_1.9) [concrete = constants.%IntResult.val]
// CHECK:STDOUT:   %.loc28_1.11: init %IntResult = converted %.loc28_1.4, %.loc28_1.10 [concrete = constants.%IntResult.val]
// CHECK:STDOUT:   %.loc28_1.12: ref %IntResult = temporary %.loc28_1.5, %.loc28_1.11 [concrete = constants.%.2c4]
// CHECK:STDOUT:   %.loc28_1.13: %IntResult = acquire_value %.loc28_1.12 [concrete = constants.%IntResult.val]
// CHECK:STDOUT:   %Failure: %IntResult = alias_binding Failure, %.loc28_1.13 [concrete = constants.%IntResult.val]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%IntResult
// CHECK:STDOUT:   .Success = generated.%IntResult.Success.decl
// CHECK:STDOUT:   .Failure = %Failure
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IntResult.Success(%_.param: %i32) -> out %return.param: %IntResult {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc25_18.1: ref %u1 = class_element_access %return.param, element0
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc25_18.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc25_18.1: <bound method> = bound_method %int_0, %impl.elem0.loc25_18.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f4]
// CHECK:STDOUT:   %specific_fn.loc25_18.1: <specific function> = specific_function %impl.elem0.loc25_18.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014]
// CHECK:STDOUT:   %bound_method.loc25_18.2: <bound method> = bound_method %int_0, %specific_fn.loc25_18.1 [concrete = constants.%bound_method.2a1]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc25_18.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc25_18.2: init %u1 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc25_18.3: init %u1 to %.loc25_18.1 = in_place_init %.loc25_18.2 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc25_18.4: ref %.855 = class_element_access %return.param, element1
// CHECK:STDOUT:   %.loc25_18.5: ref %tuple.type.294 = class_element_access %.loc25_18.4, element0
// CHECK:STDOUT:   %.loc26_22.1: %tuple.type.294 = tuple_literal (%_.param)
// CHECK:STDOUT:   %impl.elem0.loc25_18.2: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc25_18.3: <bound method> = bound_method %_.param, %impl.elem0.loc25_18.2
// CHECK:STDOUT:   %specific_fn.loc25_18.2: <specific function> = specific_function %impl.elem0.loc25_18.2, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc25_18.4: <bound method> = bound_method %_.param, %specific_fn.loc25_18.2
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc25_18.4(%_.param)
// CHECK:STDOUT:   %.loc26_22.2: init %tuple.type.294 to %.loc25_18.5 = tuple_init (%Int.as.Copy.impl.Op.call)
// CHECK:STDOUT:   %.loc25_18.6: init %tuple.type.294 = converted %.loc26_22.1, %.loc26_22.2
// CHECK:STDOUT:   %.loc25_18.7: init %tuple.type.294 to %.loc25_18.5 = in_place_init %.loc25_18.6
// CHECK:STDOUT:   %.loc25_18.8: init %IntResult to %return.param = class_init (%.loc25_18.3, %.loc25_18.7)
// CHECK:STDOUT:   return %.loc25_18.8 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_18.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_18.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Consume(%r.param: %IntResult) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %r.ref: %IntResult = name_ref r, %r
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.d94 = value_binding_pattern v [concrete = constants.%v.patt]
// CHECK:STDOUT:     %.loc32_20: %pattern_type.6e0 = tuple_pattern (%v.patt) [concrete = constants.%.d4d]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc32_27: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc32_27.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc32_27.1: <bound method> = bound_method %int_0.loc32_27, %impl.elem0.loc32_27.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f4]
// CHECK:STDOUT:   %specific_fn.loc32_27.1: <specific function> = specific_function %impl.elem0.loc32_27.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014]
// CHECK:STDOUT:   %bound_method.loc32_27.2: <bound method> = bound_method %int_0.loc32_27, %specific_fn.loc32_27.1 [concrete = constants.%bound_method.2a1]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc32_27: init %u1 = call %bound_method.loc32_27.2(%int_0.loc32_27) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc32_27.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc32_27 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc32_27.2: %u1 = converted %int_0.loc32_27, %.loc32_27.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc32_27.3: ref %u1 = class_element_access %r.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc32_27.2: %.de2 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc32_27.3: <bound method> = bound_method %.loc32_27.2, %impl.elem0.loc32_27.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.be4]
// CHECK:STDOUT:   %specific_fn.loc32_27.2: <specific function> = specific_function %impl.elem0.loc32_27.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc32_27.4: <bound method> = bound_method %.loc32_27.2, %specific_fn.loc32_27.2 [concrete = constants.%bound_method.183]
// CHECK:STDOUT:   %.loc32_27.4: %u1 = acquire_value %.loc32_27.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc32: init bool = call %bound_method.loc32_27.4(%.loc32_27.2, %.loc32_27.4)
// CHECK:STDOUT:   %.loc32_27.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc32
// CHECK:STDOUT:   %.loc32_27.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc32, %.loc32_27.5
// CHECK:STDOUT:   if %.loc32_27.6 br !.loc32_27.1 else br !.loc32_27.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc32_27.1:
// CHECK:STDOUT:   %.loc32_27.7: ref %.855 = class_element_access %r.ref, element1
// CHECK:STDOUT:   %.loc32_27.8: ref %tuple.type.294 = class_element_access %.loc32_27.7, element0
// CHECK:STDOUT:   %tuple.elem0.loc32: ref %i32 = tuple_access %.loc32_27.8, element0
// CHECK:STDOUT:   %.loc32_27.9: %i32 = acquire_value %tuple.elem0.loc32
// CHECK:STDOUT:   %i32.loc32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %v: %i32 = wrapper_binding v, %.loc32_27.9
// CHECK:STDOUT:   %v.ref.loc32_31: %i32 = name_ref v, %v
// CHECK:STDOUT:   %int_0.loc32_35: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem2: %.482 = impl_witness_access constants.%OrderedWith.impl_witness.05a, element2 [concrete = constants.%Int.as.OrderedWith.impl.Greater.31ed6f.2]
// CHECK:STDOUT:   %bound_method.loc32_33.1: <bound method> = bound_method %v.ref.loc32_31, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc32_33: <specific function> = specific_function %impl.elem2, @Int.as.OrderedWith.impl.Greater.2(constants.%int_32, constants.%ImplicitAs.facet.972) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.485ccf.1]
// CHECK:STDOUT:   %bound_method.loc32_33.2: <bound method> = bound_method %v.ref.loc32_31, %specific_fn.loc32_33
// CHECK:STDOUT:   %.loc32_33.1: %Int.as.OrderedWith.impl.Greater.type.326496.1 = specific_constant imports.%Core.Greater.b30, @Int.as.OrderedWith.impl.837(constants.%int_32, constants.%ImplicitAs.facet.972) [concrete = constants.%Int.as.OrderedWith.impl.Greater.31ed6f.1]
// CHECK:STDOUT:   %Greater.ref: %Int.as.OrderedWith.impl.Greater.type.326496.1 = name_ref Greater, %.loc32_33.1 [concrete = constants.%Int.as.OrderedWith.impl.Greater.31ed6f.1]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.bound: <bound method> = bound_method %v.ref.loc32_31, %Greater.ref
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn: <specific function> = specific_function %Greater.ref, @Int.as.OrderedWith.impl.Greater.3(constants.%int_32, constants.%ImplicitAs.facet.972) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.485ccf.2]
// CHECK:STDOUT:   %bound_method.loc32_33.3: <bound method> = bound_method %v.ref.loc32_31, %Int.as.OrderedWith.impl.Greater.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc32_35: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc32_35.1: <bound method> = bound_method %int_0.loc32_35, %impl.elem0.loc32_35 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ef6]
// CHECK:STDOUT:   %specific_fn.loc32_35: <specific function> = specific_function %impl.elem0.loc32_35, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc32_35.2: <bound method> = bound_method %int_0.loc32_35, %specific_fn.loc32_35 [concrete = constants.%bound_method.79d]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc32_35: init %i32 = call %bound_method.loc32_35.2(%int_0.loc32_35) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc32_35.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc32_35 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc32_35.2: %i32 = converted %int_0.loc32_35, %.loc32_35.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.call: init bool = call %bound_method.loc32_33.3(%v.ref.loc32_31, %.loc32_35.2)
// CHECK:STDOUT:   %.loc32_33.2: bool = value_of_initializer %Int.as.OrderedWith.impl.Greater.call
// CHECK:STDOUT:   %.loc32_33.3: bool = converted %Int.as.OrderedWith.impl.Greater.call, %.loc32_33.2
// CHECK:STDOUT:   if %.loc32_33.3 br !.loc32_36 else br !.loc32_27.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc32_36:
// CHECK:STDOUT:   %v.ref.loc32_50: %i32 = name_ref v, %v
// CHECK:STDOUT:   %impl.elem0.loc32_50: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc32_50.1: <bound method> = bound_method %v.ref.loc32_50, %impl.elem0.loc32_50
// CHECK:STDOUT:   %specific_fn.loc32_50: <specific function> = specific_function %impl.elem0.loc32_50, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc32_50.2: <bound method> = bound_method %v.ref.loc32_50, %specific_fn.loc32_50
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc32_50.2(%v.ref.loc32_50)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc32_27.2:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %w.patt: %pattern_type.d94 = value_binding_pattern w [concrete = constants.%w.patt]
// CHECK:STDOUT:     %.loc33_20: %pattern_type.6e0 = tuple_pattern (%w.patt) [concrete = constants.%.1f6]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc33: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc33_27.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc33_27.1: <bound method> = bound_method %int_0.loc33, %impl.elem0.loc33_27.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f4]
// CHECK:STDOUT:   %specific_fn.loc33_27.1: <specific function> = specific_function %impl.elem0.loc33_27.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014]
// CHECK:STDOUT:   %bound_method.loc33_27.2: <bound method> = bound_method %int_0.loc33, %specific_fn.loc33_27.1 [concrete = constants.%bound_method.2a1]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc33_27: init %u1 = call %bound_method.loc33_27.2(%int_0.loc33) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc33_27.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc33_27 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc33_27.2: %u1 = converted %int_0.loc33, %.loc33_27.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc33_27.3: ref %u1 = class_element_access %r.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc33_27.2: %.de2 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc33_27.3: <bound method> = bound_method %.loc33_27.2, %impl.elem0.loc33_27.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.be4]
// CHECK:STDOUT:   %specific_fn.loc33_27.2: <specific function> = specific_function %impl.elem0.loc33_27.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc33_27.4: <bound method> = bound_method %.loc33_27.2, %specific_fn.loc33_27.2 [concrete = constants.%bound_method.183]
// CHECK:STDOUT:   %.loc33_27.4: %u1 = acquire_value %.loc33_27.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc33: init bool = call %bound_method.loc33_27.4(%.loc33_27.2, %.loc33_27.4)
// CHECK:STDOUT:   %.loc33_27.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc33
// CHECK:STDOUT:   %.loc33_27.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc33, %.loc33_27.5
// CHECK:STDOUT:   if %.loc33_27.6 br !match.case.then.loc33 else br !match.case.else.loc33
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc33:
// CHECK:STDOUT:   %.loc33_27.7: ref %.855 = class_element_access %r.ref, element1
// CHECK:STDOUT:   %.loc33_27.8: ref %tuple.type.294 = class_element_access %.loc33_27.7, element0
// CHECK:STDOUT:   %tuple.elem0.loc33: ref %i32 = tuple_access %.loc33_27.8, element0
// CHECK:STDOUT:   %.loc33_27.9: %i32 = acquire_value %tuple.elem0.loc33
// CHECK:STDOUT:   %i32.loc33: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %w: %i32 = wrapper_binding w, %.loc33_27.9
// CHECK:STDOUT:   %w.ref: %i32 = name_ref w, %w
// CHECK:STDOUT:   %int_1.loc33: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1.loc33: %.a6c = impl_witness_access constants.%SubWith.impl_witness.b48, element1 [concrete = constants.%Int.as.SubWith.impl.Op.9c3f0d.2]
// CHECK:STDOUT:   %bound_method.loc33_41.1: <bound method> = bound_method %w.ref, %impl.elem1.loc33
// CHECK:STDOUT:   %specific_fn.loc33_41: <specific function> = specific_function %impl.elem1.loc33, @Int.as.SubWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.972) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.1faa9f.1]
// CHECK:STDOUT:   %bound_method.loc33_41.2: <bound method> = bound_method %w.ref, %specific_fn.loc33_41
// CHECK:STDOUT:   %.loc33_41: %Int.as.SubWith.impl.Op.type.34ccb8.1 = specific_constant imports.%Core.Op.b6a, @Int.as.SubWith.impl.c54(constants.%int_32, constants.%ImplicitAs.facet.972) [concrete = constants.%Int.as.SubWith.impl.Op.9c3f0d.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.SubWith.impl.Op.type.34ccb8.1 = name_ref Op, %.loc33_41 [concrete = constants.%Int.as.SubWith.impl.Op.9c3f0d.1]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.bound: <bound method> = bound_method %w.ref, %Op.ref
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.SubWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.972) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.1faa9f.2]
// CHECK:STDOUT:   %bound_method.loc33_41.3: <bound method> = bound_method %w.ref, %Int.as.SubWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc33_43: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc33_43.1: <bound method> = bound_method %int_1.loc33, %impl.elem0.loc33_43 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9c8]
// CHECK:STDOUT:   %specific_fn.loc33_43: <specific function> = specific_function %impl.elem0.loc33_43, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc33_43.2: <bound method> = bound_method %int_1.loc33, %specific_fn.loc33_43 [concrete = constants.%bound_method.5fc]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc33_43: init %i32 = call %bound_method.loc33_43.2(%int_1.loc33) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc33_43.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc33_43 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc33_43.2: %i32 = converted %int_1.loc33, %.loc33_43.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call: init %i32 = call %bound_method.loc33_41.3(%w.ref, %.loc33_43.2)
// CHECK:STDOUT:   return %Int.as.SubWith.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc33:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.e14 = expr_pattern %Failure.ref [concrete] in {
// CHECK:STDOUT:       %Failure.ref: %IntResult = name_ref Failure, @IntResult.%Failure [concrete = constants.%IntResult.val]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Failure.ref: %IntResult = name_ref Failure, @IntResult.%Failure [concrete = constants.%IntResult.val]
// CHECK:STDOUT:   %int_1.loc34: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc34_19.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc34_19.1: <bound method> = bound_method %int_1.loc34, %impl.elem0.loc34_19.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.50f]
// CHECK:STDOUT:   %specific_fn.loc34_19.1: <specific function> = specific_function %impl.elem0.loc34_19.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014]
// CHECK:STDOUT:   %bound_method.loc34_19.2: <bound method> = bound_method %int_1.loc34, %specific_fn.loc34_19.1 [concrete = constants.%bound_method.564]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc34_19: init %u1 = call %bound_method.loc34_19.2(%int_1.loc34) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc34_19.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc34_19 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc34_19.2: %u1 = converted %int_1.loc34, %.loc34_19.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc34_19.3: ref %u1 = class_element_access %r.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc34_19.2: %.de2 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc34_19.3: <bound method> = bound_method %.loc34_19.2, %impl.elem0.loc34_19.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.f9d]
// CHECK:STDOUT:   %specific_fn.loc34_19.2: <specific function> = specific_function %impl.elem0.loc34_19.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc34_19.4: <bound method> = bound_method %.loc34_19.2, %specific_fn.loc34_19.2 [concrete = constants.%bound_method.1d9]
// CHECK:STDOUT:   %.loc34_19.4: %u1 = acquire_value %.loc34_19.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc34: init bool = call %bound_method.loc34_19.4(%.loc34_19.2, %.loc34_19.4)
// CHECK:STDOUT:   %.loc34_19.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc34
// CHECK:STDOUT:   %.loc34_19.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc34, %.loc34_19.5
// CHECK:STDOUT:   if %.loc34_19.6 br !match.case.then.loc34 else br !match.case.else.loc34
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc34:
// CHECK:STDOUT:   %int_10: Core.IntLiteral = int_value 10 [concrete = constants.%int_10]
// CHECK:STDOUT:   %impl.elem1.loc34: %.59d = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc34_31: <bound method> = bound_method %int_10, %impl.elem1.loc34 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound.599]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call.loc34: init Core.IntLiteral = call %bound_method.loc34_31(%int_10) [concrete = constants.%int_-10.06d]
// CHECK:STDOUT:   %impl.elem0.loc34_34: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc34_34.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call.loc34, %impl.elem0.loc34_34 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.800]
// CHECK:STDOUT:   %specific_fn.loc34_34: <specific function> = specific_function %impl.elem0.loc34_34, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc34_34.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call.loc34, %specific_fn.loc34_34 [concrete = constants.%bound_method.768]
// CHECK:STDOUT:   %.loc34_31.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call.loc34 [concrete = constants.%int_-10.06d]
// CHECK:STDOUT:   %.loc34_31.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call.loc34, %.loc34_31.1 [concrete = constants.%int_-10.06d]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc34_34: init %i32 = call %bound_method.loc34_34.2(%.loc34_31.2) [concrete = constants.%int_-10.bee]
// CHECK:STDOUT:   %.loc34_34: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call.loc34, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc34_34 [concrete = constants.%int_-10.bee]
// CHECK:STDOUT:   return %.loc34_34
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc34:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3]
// CHECK:STDOUT:   %impl.elem1.loc36: %.59d = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc36_10: <bound method> = bound_method %int_3, %impl.elem1.loc36 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound.64e]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call.loc36: init Core.IntLiteral = call %bound_method.loc36_10(%int_3) [concrete = constants.%int_-3.0b0]
// CHECK:STDOUT:   %impl.elem0.loc36: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc36_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call.loc36, %impl.elem0.loc36 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.79c]
// CHECK:STDOUT:   %specific_fn.loc36: <specific function> = specific_function %impl.elem0.loc36, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc36_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call.loc36, %specific_fn.loc36 [concrete = constants.%bound_method.5e1]
// CHECK:STDOUT:   %.loc36_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call.loc36 [concrete = constants.%int_-3.0b0]
// CHECK:STDOUT:   %.loc36_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call.loc36, %.loc36_10.1 [concrete = constants.%int_-3.0b0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc36: init %i32 = call %bound_method.loc36_12.2(%.loc36_10.2) [concrete = constants.%int_-3.ce9]
// CHECK:STDOUT:   %.loc36_12: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call.loc36, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc36 [concrete = constants.%int_-3.ce9]
// CHECK:STDOUT:   return %.loc36_12
// CHECK:STDOUT: }
// CHECK:STDOUT:
