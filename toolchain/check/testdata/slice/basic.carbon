// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/slice/basic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/slice/basic.carbon

// Fork (SL-1, fork/slices/plan.md §4.A): `Core.Slice(T)` (D-SL-1..3, 7, 10).
// Positives only, one dump range per function.

// --- from_array_index.carbon

library "[[@TEST_NAME]]";

// Predicted: a `FromArray` specific with `N = 4` deduced from
// `array(i32, 4)*`; the literal subscript converted to `i64` by the
// literal-subscript rule (check/handle_index.cpp: `Slice(i32)` implements
// `IndexWith(i64)` and not `IndexWith(Core.IntLiteral)`), so the
// `Slice(i32) as IndexWith(i64)` witness and an `At` call with an `i64`
// argument producing a value of type `i32`.
//@dump-sem-ir-begin
fn F() -> i32 {
  var a: array(i32, 4) = (1, 2, 3, 4);
  let s: Core.Slice(i32) = Core.Slice(i32).FromArray(&a);
  return s[1];
}
//@dump-sem-ir-end

// --- index_runtime_subscript.carbon

library "[[@TEST_NAME]]";

// Predicted: an `i64` subscript dispatches `IndexWith(i64)` directly, with no
// conversion of `i` (an `i32` subscript is the `fail_subscript_i32` pin in
// fail_basic.carbon).
//@dump-sem-ir-begin
fn G(s: Core.Slice(i32), i: i64) -> i32 {
  return s[i];
}
//@dump-sem-ir-end

// --- subslice_and_size.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn H(s: Core.Slice(i32)) -> i64 {
  return s.Subslice(1, 3).Size();
}
//@dump-sem-ir-end

// --- const_view.carbon

library "[[@TEST_NAME]]";

// Predicted: the out-of-class `impl forall [T] Slice(T) as
// ImplicitAs(Slice(const T))` witness (D-SL-10).
//@dump-sem-ir-begin
fn K(s: Core.Slice(i32)) -> Core.Slice(const i32) {
  return s;
}
//@dump-sem-ir-end

// --- iterate.carbon

library "[[@TEST_NAME]]";

// Predicted: the `Slice(T) as Iterate` witness with `NewCursor` and `Next`
// calls (D-SL-7).
//@dump-sem-ir-begin
fn Sum(s: Core.Slice(i32)) -> i32 {
  var t: i32 = 0;
  for (x: i32 in s) {
    t += x;
  }
  return t;
}
//@dump-sem-ir-end

// --- unformed.carbon

library "[[@TEST_NAME]]";

// Predicted: the `DefaultOrUnformed` blanket impl over `UnformedInit`; no
// `ConversionFailureTypeToFacet`. The only diagnostic is the `UnusedBinding`
// WARNING on `s` (a warning needs no `fail_` prefix: patterns/unused.carbon).
//@dump-sem-ir-begin
fn U() {
  // CHECK:STDERR:        ╭─┤ unformed.carbon:[[@LINE+6]]:7
  // CHECK:STDERR: ->     │   var s: Core.Slice(i32);
  // CHECK:STDERR:        ·       ━━━━━━━━━┳━━━━━━━━
  // CHECK:STDERR:        ·                ┗━━┫ warning: binding `s` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var s: Core.Slice(i32);
}
//@dump-sem-ir-end

// --- generic_element.carbon

library "[[@TEST_NAME]]";

// Predicted: clean. The literal converts to `i64` (`IndexWith(Core.IntLiteral)`
// has no candidate for the symbolic `Slice(T)`; the `IndexWith(i64)` impl
// has), and because that impl is `final` the symbolic lookup resolves it here
// rather than deferring to the specific, so `.ElementType` rewrites to `T` and
// `s[0]` has type `T`. (Round 4: through the non-final impl the hosted fill
// pinned `cannot implicitly convert ... Core.Slice(T).(Core.IndexWith(i64)
// .ElementType) to T` — the rewrite of a non-final impl is not known in a
// symbolic context, since a more specific impl could still exist.)
//@dump-sem-ir-begin
fn First[T: Core.Copy & Core.Destroy](s: Core.Slice(T)) -> T {
  return s[0];
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- from_array_index.carbon = $from_array_index
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %int_4.0c1: Core.IntLiteral = int_value 4 [concrete]
// CHECK:STDOUT:   %Array.type: type = parameterized_class_name_type @Array [concrete]
// CHECK:STDOUT:   %Array.generic: %Array.type = struct_value () [concrete]
// CHECK:STDOUT:   %Array.f09: type = class_type @Array, @Array(%i32, %int_4.0c1) [concrete]
// CHECK:STDOUT:   %pattern_type.915: type = pattern_type %Array.f09 [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type.915 = ref_binding_pattern a [concrete]
// CHECK:STDOUT:   %a.var_patt: %pattern_type.915 = var_pattern %a.patt [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %tuple.type.d46: type = tuple_type (Core.IntLiteral, Core.IntLiteral, Core.IntLiteral, Core.IntLiteral) [concrete]
// CHECK:STDOUT:   %tuple.d0e: %tuple.type.d46 = tuple_value (%int_1.5b8, %int_2.ecc, %int_3.1ba, %int_4.0c1) [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.4a8: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.972: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.778: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %.8ee: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.778, %ImplicitAs.facet.972 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e85: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e85 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.323: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.6ca: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.11c: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73 [concrete]
// CHECK:STDOUT:   %bound_method.6e1: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.1c6: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73 [concrete]
// CHECK:STDOUT:   %bound_method.1c0: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.dae: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73 [concrete]
// CHECK:STDOUT:   %bound_method.f5d: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a [concrete]
// CHECK:STDOUT:   %int_4.6bf: %i32 = int_value 4 [concrete]
// CHECK:STDOUT:   %array: %Array.f09 = tuple_value (%int_1.68a, %int_2.2e0, %int_3.9f3, %int_4.6bf) [concrete]
// CHECK:STDOUT:   %Slice.type: type = parameterized_class_name_type @Slice [concrete]
// CHECK:STDOUT:   %Slice.generic: %Slice.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Slice.FromArray.type.04d: type = fn_type @Slice.FromArray, @Slice(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Slice.FromArray.e92: %Slice.FromArray.type.04d = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.402: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.934: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.934 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.df3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.ce0: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.21d: %Int.as.Copy.impl.Op.type.ce0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_24.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.064: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.130 = facet_value %i32, (%Copy.impl_witness.a09, %custom_witness.d60edf.2, %DestroyImpl.impl_witness.064) [concrete]
// CHECK:STDOUT:   %Slice.074: type = class_type @Slice, @Slice(%facet_value) [concrete]
// CHECK:STDOUT:   %Slice.FromArray.type.3de: type = fn_type @Slice.FromArray, @Slice(%facet_value) [concrete]
// CHECK:STDOUT:   %Slice.FromArray.d36: %Slice.FromArray.type.3de = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %struct_type.ptr.size.0f7: type = struct_type {.ptr: %ptr.a17, .size: %i64} [concrete]
// CHECK:STDOUT:   %pattern_type.46c: type = pattern_type %Slice.074 [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.46c = value_binding_pattern s [concrete]
// CHECK:STDOUT:   %ptr.7c0: type = ptr_type %Array.f09 [concrete]
// CHECK:STDOUT:   %Slice.FromArray.specific_fn: <specific function> = specific_function %Slice.FromArray.d36, @Slice.FromArray(%facet_value, %int_4.0c1) [concrete]
// CHECK:STDOUT:   %IndexWith.type.df6: type = generic_interface_type @IndexWith [concrete]
// CHECK:STDOUT:   %IndexWith.generic: %IndexWith.type.df6 = struct_value () [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.type.841: type = generic_interface_type @IndirectIndexWith [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.generic: %IndirectIndexWith.type.841 = struct_value () [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.type.da4: type = facet_type <@IndirectIndexWith, @IndirectIndexWith(%i64)> [concrete]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.type.49d: type = fn_type @Slice.as.IndirectIndexWith.impl.Ref, @Slice.as.IndirectIndexWith.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.be3: %Slice.as.IndirectIndexWith.impl.Ref.type.49d = struct_value () [symbolic]
// CHECK:STDOUT:   %IndirectIndexWith.impl_witness.bd6: <witness> = impl_witness imports.%IndirectIndexWith.impl_witness_table, @Slice.as.IndirectIndexWith.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.a29: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.402) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.ac2: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.a29) [concrete]
// CHECK:STDOUT:   %.752: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.ac2, %ImplicitAs.facet.a29 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.d43: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf [concrete]
// CHECK:STDOUT:   %bound_method.ba3: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.df3 [concrete]
// CHECK:STDOUT:   %int_1.836: %i64 = int_value 1 [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.facet.ae3: %IndirectIndexWith.type.da4 = facet_value %Slice.074, (%IndirectIndexWith.impl_witness.bd6) [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.WithSelf.Ref.type.acb: type = fn_type @IndirectIndexWith.WithSelf.Ref, @IndirectIndexWith.WithSelf(%i64, %IndirectIndexWith.facet.ae3) [concrete]
// CHECK:STDOUT:   %.633: type = fn_type_with_self_type %IndirectIndexWith.WithSelf.Ref.type.acb, %IndirectIndexWith.facet.ae3 [concrete]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.type.816: type = fn_type @Slice.as.IndirectIndexWith.impl.Ref, @Slice.as.IndirectIndexWith.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.284: %Slice.as.IndirectIndexWith.impl.Ref.type.816 = struct_value () [concrete]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.specific_fn: <specific function> = specific_function %Slice.as.IndirectIndexWith.impl.Ref.284, @Slice.as.IndirectIndexWith.impl.Ref(%facet_value) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.718: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.29b: type = fn_type_with_self_type %Copy.WithSelf.Op.type.718, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.d54: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.283: %Int.as.Copy.impl.Op.type.d54 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.283, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Array = %Core.Array
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .Slice = %Core.Slice
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .IndexWith = %Core.IndexWith
// CHECK:STDOUT:     .IndirectIndexWith = %Core.IndirectIndexWith
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Array: %Array.type = import_ref Core//prelude/types/array, Array, loaded [concrete = constants.%Array.generic]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.0ad: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.4a8)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0ad), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.Slice: %Slice.type = import_ref Core//prelude/types/slice, Slice, loaded [concrete = constants.%Slice.generic]
// CHECK:STDOUT:   %Core.import_ref.c28: @Slice.%Slice.FromArray.type (%Slice.FromArray.type.04d) = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, loaded [symbolic = @Slice.%Slice.FromArray (constants.%Slice.FromArray.e92)]
// CHECK:STDOUT:   %Core.import_ref.857: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.ce0) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.21d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.857), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.9f8: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.9f8), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.IndexWith: %IndexWith.type.df6 = import_ref Core//prelude/operators/index, IndexWith, loaded [concrete = constants.%IndexWith.generic]
// CHECK:STDOUT:   %Core.import_ref.0e6 = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.652: @Slice.as.IndirectIndexWith.impl.%Slice.as.IndirectIndexWith.impl.Ref.type (%Slice.as.IndirectIndexWith.impl.Ref.type.49d) = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, loaded [symbolic = @Slice.as.IndirectIndexWith.impl.%Slice.as.IndirectIndexWith.impl.Ref (constants.%Slice.as.IndirectIndexWith.impl.Ref.be3)]
// CHECK:STDOUT:   %IndirectIndexWith.impl_witness_table = impl_witness_table (%Core.import_ref.0e6, %Core.import_ref.652), @Slice.as.IndirectIndexWith.impl [concrete]
// CHECK:STDOUT:   %Core.IndirectIndexWith: %IndirectIndexWith.type.841 = import_ref Core//prelude/operators/index, IndirectIndexWith, loaded [concrete = constants.%IndirectIndexWith.generic]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc11 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc11: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc11: Core.Form = init_form %i32.loc11 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.var: ref %Array.f09 = var_storage %a.var_patt
// CHECK:STDOUT:   %int_1.loc12_27: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %int_2.loc12_30: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %int_3.loc12_33: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %int_4.loc12_36: Core.IntLiteral = int_value 4 [concrete = constants.%int_4.0c1]
// CHECK:STDOUT:   %.loc12_37.1: %tuple.type.d46 = tuple_literal (%int_1.loc12_27, %int_2.loc12_30, %int_3.loc12_33, %int_4.loc12_36) [concrete = constants.%tuple.d0e]
// CHECK:STDOUT:   %impl.elem0.loc12_37.1: %.8ee = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c73]
// CHECK:STDOUT:   %bound_method.loc12_37.1: <bound method> = bound_method %int_1.loc12_27, %impl.elem0.loc12_37.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.323]
// CHECK:STDOUT:   %specific_fn.loc12_37.1: <specific function> = specific_function %impl.elem0.loc12_37.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a]
// CHECK:STDOUT:   %bound_method.loc12_37.2: <bound method> = bound_method %int_1.loc12_27, %specific_fn.loc12_37.1 [concrete = constants.%bound_method.6ca]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12_37.1: init %i32 = call %bound_method.loc12_37.2(%int_1.loc12_27) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc12_37.2: init %i32 = converted %int_1.loc12_27, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12_37.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %.loc12_37.3: ref %i32 = array_index %a.var, %int_0
// CHECK:STDOUT:   %.loc12_37.4: init %i32 to %.loc12_37.3 = in_place_init %.loc12_37.2 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %impl.elem0.loc12_37.2: %.8ee = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c73]
// CHECK:STDOUT:   %bound_method.loc12_37.3: <bound method> = bound_method %int_2.loc12_30, %impl.elem0.loc12_37.2 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.11c]
// CHECK:STDOUT:   %specific_fn.loc12_37.2: <specific function> = specific_function %impl.elem0.loc12_37.2, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a]
// CHECK:STDOUT:   %bound_method.loc12_37.4: <bound method> = bound_method %int_2.loc12_30, %specific_fn.loc12_37.2 [concrete = constants.%bound_method.6e1]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12_37.2: init %i32 = call %bound_method.loc12_37.4(%int_2.loc12_30) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc12_37.5: init %i32 = converted %int_2.loc12_30, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12_37.2 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %int_1.loc12_37: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc12_37.6: ref %i32 = array_index %a.var, %int_1.loc12_37
// CHECK:STDOUT:   %.loc12_37.7: init %i32 to %.loc12_37.6 = in_place_init %.loc12_37.5 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %impl.elem0.loc12_37.3: %.8ee = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c73]
// CHECK:STDOUT:   %bound_method.loc12_37.5: <bound method> = bound_method %int_3.loc12_33, %impl.elem0.loc12_37.3 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.1c6]
// CHECK:STDOUT:   %specific_fn.loc12_37.3: <specific function> = specific_function %impl.elem0.loc12_37.3, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a]
// CHECK:STDOUT:   %bound_method.loc12_37.6: <bound method> = bound_method %int_3.loc12_33, %specific_fn.loc12_37.3 [concrete = constants.%bound_method.1c0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12_37.3: init %i32 = call %bound_method.loc12_37.6(%int_3.loc12_33) [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc12_37.8: init %i32 = converted %int_3.loc12_33, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12_37.3 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %int_2.loc12_37: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc12_37.9: ref %i32 = array_index %a.var, %int_2.loc12_37
// CHECK:STDOUT:   %.loc12_37.10: init %i32 to %.loc12_37.9 = in_place_init %.loc12_37.8 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %impl.elem0.loc12_37.4: %.8ee = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c73]
// CHECK:STDOUT:   %bound_method.loc12_37.7: <bound method> = bound_method %int_4.loc12_36, %impl.elem0.loc12_37.4 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.dae]
// CHECK:STDOUT:   %specific_fn.loc12_37.4: <specific function> = specific_function %impl.elem0.loc12_37.4, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a]
// CHECK:STDOUT:   %bound_method.loc12_37.8: <bound method> = bound_method %int_4.loc12_36, %specific_fn.loc12_37.4 [concrete = constants.%bound_method.f5d]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12_37.4: init %i32 = call %bound_method.loc12_37.8(%int_4.loc12_36) [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc12_37.11: init %i32 = converted %int_4.loc12_36, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12_37.4 [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %int_3.loc12_37: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %.loc12_37.12: ref %i32 = array_index %a.var, %int_3.loc12_37
// CHECK:STDOUT:   %.loc12_37.13: init %i32 to %.loc12_37.12 = in_place_init %.loc12_37.11 [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc12_37.14: init %Array.f09 to %a.var = array_init (%.loc12_37.4, %.loc12_37.7, %.loc12_37.10, %.loc12_37.13) [concrete = constants.%array]
// CHECK:STDOUT:   %.loc12_3: init %Array.f09 = converted %.loc12_37.1, %.loc12_37.14 [concrete = constants.%array]
// CHECK:STDOUT:   assign %a.var, %.loc12_3
// CHECK:STDOUT:   %.loc12_22: type = splice_block %Array [concrete = constants.%Array.f09] {
// CHECK:STDOUT:     %i32.loc12: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %int_4.loc12_21: Core.IntLiteral = int_value 4 [concrete = constants.%int_4.0c1]
// CHECK:STDOUT:     %Array: type = class_type @Array, @Array(constants.%i32, constants.%int_4.0c1) [concrete = constants.%Array.f09]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %a: ref %Array.f09 = wrapper_binding a, %a.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.915 = ref_binding_pattern a [concrete = constants.%a.patt]
// CHECK:STDOUT:     %a.var_patt: %pattern_type.915 = var_pattern %a.patt [concrete = constants.%a.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ref.loc13_28: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Slice.ref.loc13_32: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:   %i32.loc13_39: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %facet_value.loc13_42: %facet_type.130 = facet_value %i32.loc13_39, (constants.%Copy.impl_witness.a09, constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.064) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc13_42: %facet_type.130 = converted %i32.loc13_39, %facet_value.loc13_42 [concrete = constants.%facet_value]
// CHECK:STDOUT:   %Slice.loc13_42: type = class_type @Slice, @Slice(constants.%facet_value) [concrete = constants.%Slice.074]
// CHECK:STDOUT:   %.loc13_43: %Slice.FromArray.type.3de = specific_constant imports.%Core.import_ref.c28, @Slice(constants.%facet_value) [concrete = constants.%Slice.FromArray.d36]
// CHECK:STDOUT:   %FromArray.ref: %Slice.FromArray.type.3de = name_ref FromArray, %.loc13_43 [concrete = constants.%Slice.FromArray.d36]
// CHECK:STDOUT:   %a.ref: ref %Array.f09 = name_ref a, %a
// CHECK:STDOUT:   %addr: %ptr.7c0 = addr_of %a.ref
// CHECK:STDOUT:   %Slice.FromArray.specific_fn: <specific function> = specific_function %FromArray.ref, @Slice.FromArray(constants.%facet_value, constants.%int_4.0c1) [concrete = constants.%Slice.FromArray.specific_fn]
// CHECK:STDOUT:   %.loc13_56.1: ref %Slice.074 = temporary_storage
// CHECK:STDOUT:   %Slice.FromArray.call: init %Slice.074 to %.loc13_56.1 = call %Slice.FromArray.specific_fn(%addr)
// CHECK:STDOUT:   %.loc13_56.2: ref %Slice.074 = temporary %.loc13_56.1, %Slice.FromArray.call
// CHECK:STDOUT:   %.loc13_56.3: %Slice.074 = acquire_value %.loc13_56.2
// CHECK:STDOUT:   %.loc13_24.1: type = splice_block %Slice.loc13_24 [concrete = constants.%Slice.074] {
// CHECK:STDOUT:     %Core.ref.loc13_10: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Slice.ref.loc13_14: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:     %i32.loc13_21: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %facet_value.loc13_24: %facet_type.130 = facet_value %i32.loc13_21, (constants.%Copy.impl_witness.a09, constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.064) [concrete = constants.%facet_value]
// CHECK:STDOUT:     %.loc13_24.2: %facet_type.130 = converted %i32.loc13_21, %facet_value.loc13_24 [concrete = constants.%facet_value]
// CHECK:STDOUT:     %Slice.loc13_24: type = class_type @Slice, @Slice(constants.%facet_value) [concrete = constants.%Slice.074]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %s: %Slice.074 = wrapper_binding s, %.loc13_56.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %s.patt: %pattern_type.46c = value_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %s.ref: %Slice.074 = name_ref s, %s
// CHECK:STDOUT:   %int_1.loc14: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc14_12: %.752 = impl_witness_access constants.%ImplicitAs.impl_witness.402, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf]
// CHECK:STDOUT:   %bound_method.loc14_12.1: <bound method> = bound_method %int_1.loc14, %impl.elem0.loc14_12 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.d43]
// CHECK:STDOUT:   %specific_fn.loc14_12: <specific function> = specific_function %impl.elem0.loc14_12, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.df3]
// CHECK:STDOUT:   %bound_method.loc14_12.2: <bound method> = bound_method %int_1.loc14, %specific_fn.loc14_12 [concrete = constants.%bound_method.ba3]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14: init %i64 = call %bound_method.loc14_12.2(%int_1.loc14) [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc14_12.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14 [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc14_12.2: %i64 = converted %int_1.loc14, %.loc14_12.1 [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %impl.elem1: %.633 = impl_witness_access constants.%IndirectIndexWith.impl_witness.bd6, element1 [concrete = constants.%Slice.as.IndirectIndexWith.impl.Ref.284]
// CHECK:STDOUT:   %bound_method.loc14_13.1: <bound method> = bound_method %s.ref, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc14_13.1: <specific function> = specific_function %impl.elem1, @Slice.as.IndirectIndexWith.impl.Ref(constants.%facet_value) [concrete = constants.%Slice.as.IndirectIndexWith.impl.Ref.specific_fn]
// CHECK:STDOUT:   %bound_method.loc14_13.2: <bound method> = bound_method %s.ref, %specific_fn.loc14_13.1
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.call: ref %i32 = call %bound_method.loc14_13.2(%s.ref, %.loc14_12.2)
// CHECK:STDOUT:   %.loc14_13: %i32 = acquire_value %Slice.as.IndirectIndexWith.impl.Ref.call
// CHECK:STDOUT:   %impl.elem0.loc14_13: %.29b = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.283]
// CHECK:STDOUT:   %bound_method.loc14_13.3: <bound method> = bound_method %.loc14_13, %impl.elem0.loc14_13
// CHECK:STDOUT:   %specific_fn.loc14_13.2: <specific function> = specific_function %impl.elem0.loc14_13, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc14_13.4: <bound method> = bound_method %.loc14_13, %specific_fn.loc14_13.2
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc14_13.4(%.loc14_13)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_24.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_24.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_56.1(%self.param: ref %ptr.a17) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_56.2(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_56.3(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_56.4(%self.param: ref %struct_type.ptr.size.0f7) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_56.5(%self.param: ref %Slice.074) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12(%self.param: ref %Array.f09) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- index_runtime_subscript.carbon = $index_runtime_subscript
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Slice.type: type = parameterized_class_name_type @Slice [concrete]
// CHECK:STDOUT:   %Slice.generic: %Slice.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %i.param_patt: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %i.patt: %pattern_type.c0e = wrapper_binding_pattern i, %i.param_patt [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc8_23.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.064: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.ce0: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.21d: %Int.as.Copy.impl.Op.type.ce0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.130 = facet_value %i32, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.064, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Slice.40f: type = class_type @Slice, @Slice(%facet_value) [concrete]
// CHECK:STDOUT:   %pattern_type.950: type = pattern_type %Slice.40f [concrete]
// CHECK:STDOUT:   %s.param_patt: %pattern_type.950 = value_param_pattern [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.950 = wrapper_binding_pattern s, %s.param_patt [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.type.841: type = generic_interface_type @IndirectIndexWith [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.generic: %IndirectIndexWith.type.841 = struct_value () [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.type.da4: type = facet_type <@IndirectIndexWith, @IndirectIndexWith(%i64)> [concrete]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.type.49d: type = fn_type @Slice.as.IndirectIndexWith.impl.Ref, @Slice.as.IndirectIndexWith.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.be3: %Slice.as.IndirectIndexWith.impl.Ref.type.49d = struct_value () [symbolic]
// CHECK:STDOUT:   %IndirectIndexWith.impl_witness.d71: <witness> = impl_witness imports.%IndirectIndexWith.impl_witness_table, @Slice.as.IndirectIndexWith.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.facet: %IndirectIndexWith.type.da4 = facet_value %Slice.40f, (%IndirectIndexWith.impl_witness.d71) [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.WithSelf.Ref.type.a67: type = fn_type @IndirectIndexWith.WithSelf.Ref, @IndirectIndexWith.WithSelf(%i64, %IndirectIndexWith.facet) [concrete]
// CHECK:STDOUT:   %.b88: type = fn_type_with_self_type %IndirectIndexWith.WithSelf.Ref.type.a67, %IndirectIndexWith.facet [concrete]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.type.9f5: type = fn_type @Slice.as.IndirectIndexWith.impl.Ref, @Slice.as.IndirectIndexWith.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.d03: %Slice.as.IndirectIndexWith.impl.Ref.type.9f5 = struct_value () [concrete]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.specific_fn: <specific function> = specific_function %Slice.as.IndirectIndexWith.impl.Ref.d03, @Slice.as.IndirectIndexWith.impl.Ref(%facet_value) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.718: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.29b: type = fn_type_with_self_type %Copy.WithSelf.Op.type.718, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.d54: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.283: %Int.as.Copy.impl.Op.type.d54 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.283, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Slice = %Core.Slice
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .IndirectIndexWith = %Core.IndirectIndexWith
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Slice: %Slice.type = import_ref Core//prelude/types/slice, Slice, loaded [concrete = constants.%Slice.generic]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.9f8: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.9f8), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.857: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.ce0) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.21d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.857), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.IndirectIndexWith: %IndirectIndexWith.type.841 = import_ref Core//prelude/operators/index, IndirectIndexWith, loaded [concrete = constants.%IndirectIndexWith.generic]
// CHECK:STDOUT:   %Core.import_ref.0e6 = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.652: @Slice.as.IndirectIndexWith.impl.%Slice.as.IndirectIndexWith.impl.Ref.type (%Slice.as.IndirectIndexWith.impl.Ref.type.49d) = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, loaded [symbolic = @Slice.as.IndirectIndexWith.impl.%Slice.as.IndirectIndexWith.impl.Ref (constants.%Slice.as.IndirectIndexWith.impl.Ref.be3)]
// CHECK:STDOUT:   %IndirectIndexWith.impl_witness_table = impl_witness_table (%Core.import_ref.0e6, %Core.import_ref.652), @Slice.as.IndirectIndexWith.impl [concrete]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {
// CHECK:STDOUT:     %s.param_patt: %pattern_type.950 = value_param_pattern [concrete = constants.%s.param_patt]
// CHECK:STDOUT:     %s.patt: %pattern_type.950 = wrapper_binding_pattern s, %s.param_patt [concrete = constants.%s.patt]
// CHECK:STDOUT:     %i.param_patt: %pattern_type.c0e = value_param_pattern [concrete = constants.%i.param_patt]
// CHECK:STDOUT:     %i.patt: %pattern_type.c0e = wrapper_binding_pattern i, %i.param_patt [concrete = constants.%i.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc8_37 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc8_37: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc8_37: Core.Form = init_form %i32.loc8_37 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %s.param: %Slice.40f = value_param call_param0
// CHECK:STDOUT:     %.loc8_23.1: type = splice_block %Slice [concrete = constants.%Slice.40f] {
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Slice.ref: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:       %i32.loc8_20: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %facet_value: %facet_type.130 = facet_value %i32.loc8_20, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.064, constants.%Copy.impl_witness.a09) [concrete = constants.%facet_value]
// CHECK:STDOUT:       %.loc8_23.2: %facet_type.130 = converted %i32.loc8_20, %facet_value [concrete = constants.%facet_value]
// CHECK:STDOUT:       %Slice: type = class_type @Slice, @Slice(constants.%facet_value) [concrete = constants.%Slice.40f]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %s: %Slice.40f = wrapper_binding s, %s.param
// CHECK:STDOUT:     %i.param: %i64 = value_param call_param1
// CHECK:STDOUT:     %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %i: %i64 = wrapper_binding i, %i.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param2
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_23.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_23.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G(%s.param: %Slice.40f, %i.param: %i64) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %s.ref: %Slice.40f = name_ref s, %s
// CHECK:STDOUT:   %i.ref: %i64 = name_ref i, %i
// CHECK:STDOUT:   %impl.elem1: %.b88 = impl_witness_access constants.%IndirectIndexWith.impl_witness.d71, element1 [concrete = constants.%Slice.as.IndirectIndexWith.impl.Ref.d03]
// CHECK:STDOUT:   %bound_method.loc9_13.1: <bound method> = bound_method %s.ref, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc9_13.1: <specific function> = specific_function %impl.elem1, @Slice.as.IndirectIndexWith.impl.Ref(constants.%facet_value) [concrete = constants.%Slice.as.IndirectIndexWith.impl.Ref.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_13.2: <bound method> = bound_method %s.ref, %specific_fn.loc9_13.1
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.call: ref %i32 = call %bound_method.loc9_13.2(%s.ref, %i.ref)
// CHECK:STDOUT:   %.loc9: %i32 = acquire_value %Slice.as.IndirectIndexWith.impl.Ref.call
// CHECK:STDOUT:   %impl.elem0: %.29b = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.283]
// CHECK:STDOUT:   %bound_method.loc9_13.3: <bound method> = bound_method %.loc9, %impl.elem0
// CHECK:STDOUT:   %specific_fn.loc9_13.2: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_13.4: <bound method> = bound_method %.loc9, %specific_fn.loc9_13.2
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc9_13.4(%.loc9)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- subslice_and_size.carbon = $subslice_and_size
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Slice.type: type = parameterized_class_name_type @Slice [concrete]
// CHECK:STDOUT:   %Slice.generic: %Slice.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Slice.Subslice.type.5d0: type = fn_type @Slice.Subslice, @Slice(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Slice.Subslice.f17: %Slice.Subslice.type.5d0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Slice.Size.type.2e1: type = fn_type @Slice.Size, @Slice(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Slice.Size.9cd: %Slice.Size.type.2e1 = struct_value () [symbolic]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %return.param_patt.e00: %pattern_type.c0e = out_param_pattern [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.4a8: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.402: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.934: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.934 = struct_value () [concrete]
// CHECK:STDOUT:   %.baa: Core.Form = init_form %i64 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc5_23.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.064: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.130 = facet_value %i32, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.064, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Slice.40f: type = class_type @Slice, @Slice(%facet_value) [concrete]
// CHECK:STDOUT:   %pattern_type.950: type = pattern_type %Slice.40f [concrete]
// CHECK:STDOUT:   %s.param_patt: %pattern_type.950 = value_param_pattern [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.950 = wrapper_binding_pattern s, %s.param_patt [concrete]
// CHECK:STDOUT:   %return.patt.e8c: %pattern_type.c0e = return_slot_pattern %return.param_patt.e00, %i64 [concrete]
// CHECK:STDOUT:   %H.type: type = fn_type @H [concrete]
// CHECK:STDOUT:   %H: %H.type = struct_value () [concrete]
// CHECK:STDOUT:   %Slice.Size.type.11c: type = fn_type @Slice.Size, @Slice(%facet_value) [concrete]
// CHECK:STDOUT:   %Slice.Size.a85: %Slice.Size.type.11c = struct_value () [concrete]
// CHECK:STDOUT:   %Slice.Subslice.type.38d: type = fn_type @Slice.Subslice, @Slice(%facet_value) [concrete]
// CHECK:STDOUT:   %Slice.Subslice.ac4: %Slice.Subslice.type.38d = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %struct_type.ptr.size.0f7: type = struct_type {.ptr: %ptr.a17, .size: %i64} [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %Slice.Subslice.specific_fn: <specific function> = specific_function %Slice.Subslice.ac4, @Slice.Subslice(%facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.402) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.ac2: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.752: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.ac2, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.d43: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf [concrete]
// CHECK:STDOUT:   %bound_method.ba3: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.836: %i64 = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.71f: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf [concrete]
// CHECK:STDOUT:   %bound_method.9a5: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_3.dc6: %i64 = int_value 3 [concrete]
// CHECK:STDOUT:   %Slice.Size.specific_fn: <specific function> = specific_function %Slice.Size.a85, @Slice.Size(%facet_value) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Slice = %Core.Slice
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Slice: %Slice.type = import_ref Core//prelude/types/slice, Slice, loaded [concrete = constants.%Slice.generic]
// CHECK:STDOUT:   %Core.import_ref.1b5: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e) = import_ref Core//prelude/types/slice, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.4a8)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.1b5), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.df4: @Slice.%Slice.Size.type (%Slice.Size.type.2e1) = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, loaded [symbolic = @Slice.%Slice.Size (constants.%Slice.Size.9cd)]
// CHECK:STDOUT:   %Core.import_ref.4c6: @Slice.%Slice.Subslice.type (%Slice.Subslice.type.5d0) = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, loaded [symbolic = @Slice.%Slice.Subslice (constants.%Slice.Subslice.f17)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.9f8: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.9f8), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.19b = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.19b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %H.decl: %H.type = fn_decl @H [concrete = constants.%H] {
// CHECK:STDOUT:     %s.param_patt: %pattern_type.950 = value_param_pattern [concrete = constants.%s.param_patt]
// CHECK:STDOUT:     %s.patt: %pattern_type.950 = wrapper_binding_pattern s, %s.param_patt [concrete = constants.%s.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:     %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %.loc5_29: Core.Form = init_form %i64 [concrete = constants.%.baa]
// CHECK:STDOUT:     %s.param: %Slice.40f = value_param call_param0
// CHECK:STDOUT:     %.loc5_23.1: type = splice_block %Slice [concrete = constants.%Slice.40f] {
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Slice.ref: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:       %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %facet_value: %facet_type.130 = facet_value %i32, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.064, constants.%Copy.impl_witness.a09) [concrete = constants.%facet_value]
// CHECK:STDOUT:       %.loc5_23.2: %facet_type.130 = converted %i32, %facet_value [concrete = constants.%facet_value]
// CHECK:STDOUT:       %Slice: type = class_type @Slice, @Slice(constants.%facet_value) [concrete = constants.%Slice.40f]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %s: %Slice.40f = wrapper_binding s, %s.param
// CHECK:STDOUT:     %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_23.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_23.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @H(%s.param: %Slice.40f) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %s.ref: %Slice.40f = name_ref s, %s
// CHECK:STDOUT:   %.loc6_11: %Slice.Subslice.type.38d = specific_constant imports.%Core.import_ref.4c6, @Slice(constants.%facet_value) [concrete = constants.%Slice.Subslice.ac4]
// CHECK:STDOUT:   %Subslice.ref: %Slice.Subslice.type.38d = name_ref Subslice, %.loc6_11 [concrete = constants.%Slice.Subslice.ac4]
// CHECK:STDOUT:   %Slice.Subslice.bound: <bound method> = bound_method %s.ref, %Subslice.ref
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %Slice.Subslice.specific_fn: <specific function> = specific_function %Subslice.ref, @Slice.Subslice(constants.%facet_value) [concrete = constants.%Slice.Subslice.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_25: <bound method> = bound_method %s.ref, %Slice.Subslice.specific_fn
// CHECK:STDOUT:   %.loc6_25.1: ref %Slice.40f = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc6_21: %.752 = impl_witness_access constants.%ImplicitAs.impl_witness.402, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf]
// CHECK:STDOUT:   %bound_method.loc6_21.1: <bound method> = bound_method %int_1, %impl.elem0.loc6_21 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.d43]
// CHECK:STDOUT:   %specific_fn.loc6_21: <specific function> = specific_function %impl.elem0.loc6_21, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_21.2: <bound method> = bound_method %int_1, %specific_fn.loc6_21 [concrete = constants.%bound_method.ba3]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc6_21: init %i64 = call %bound_method.loc6_21.2(%int_1) [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc6_21.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc6_21 [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc6_21.2: %i64 = converted %int_1, %.loc6_21.1 [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %impl.elem0.loc6_24: %.752 = impl_witness_access constants.%ImplicitAs.impl_witness.402, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf]
// CHECK:STDOUT:   %bound_method.loc6_24.1: <bound method> = bound_method %int_3, %impl.elem0.loc6_24 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.71f]
// CHECK:STDOUT:   %specific_fn.loc6_24: <specific function> = specific_function %impl.elem0.loc6_24, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_24.2: <bound method> = bound_method %int_3, %specific_fn.loc6_24 [concrete = constants.%bound_method.9a5]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc6_24: init %i64 = call %bound_method.loc6_24.2(%int_3) [concrete = constants.%int_3.dc6]
// CHECK:STDOUT:   %.loc6_24.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc6_24 [concrete = constants.%int_3.dc6]
// CHECK:STDOUT:   %.loc6_24.2: %i64 = converted %int_3, %.loc6_24.1 [concrete = constants.%int_3.dc6]
// CHECK:STDOUT:   %Slice.Subslice.call: init %Slice.40f to %.loc6_25.1 = call %bound_method.loc6_25(%s.ref, %.loc6_21.2, %.loc6_24.2)
// CHECK:STDOUT:   %.loc6_26: %Slice.Size.type.11c = specific_constant imports.%Core.import_ref.df4, @Slice(constants.%facet_value) [concrete = constants.%Slice.Size.a85]
// CHECK:STDOUT:   %Size.ref: %Slice.Size.type.11c = name_ref Size, %.loc6_26 [concrete = constants.%Slice.Size.a85]
// CHECK:STDOUT:   %.loc6_25.2: ref %Slice.40f = temporary %.loc6_25.1, %Slice.Subslice.call
// CHECK:STDOUT:   %Slice.Size.bound: <bound method> = bound_method %.loc6_25.2, %Size.ref
// CHECK:STDOUT:   %Slice.Size.specific_fn: <specific function> = specific_function %Size.ref, @Slice.Size(constants.%facet_value) [concrete = constants.%Slice.Size.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_32: <bound method> = bound_method %.loc6_25.2, %Slice.Size.specific_fn
// CHECK:STDOUT:   %.loc6_25.3: %Slice.40f = acquire_value %.loc6_25.2
// CHECK:STDOUT:   %Slice.Size.call: init %i64 = call %bound_method.loc6_32(%.loc6_25.3)
// CHECK:STDOUT:   return %Slice.Size.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_25.1(%self.param: ref %ptr.a17) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_25.2(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_25.3(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_25.4(%self.param: ref %struct_type.ptr.size.0f7) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_25.5(%self.param: ref %Slice.40f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- const_view.carbon = $const_view
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Slice.type: type = parameterized_class_name_type @Slice [concrete]
// CHECK:STDOUT:   %Slice.generic: %Slice.type = struct_value () [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %TrivialDestroy.type: type = facet_type <@TrivialDestroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc7_23.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.064: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.31d: %facet_type.130 = facet_value %i32, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.064, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Slice.40f: type = class_type @Slice, @Slice(%facet_value.31d) [concrete]
// CHECK:STDOUT:   %pattern_type.950: type = pattern_type %Slice.40f [concrete]
// CHECK:STDOUT:   %s.param_patt: %pattern_type.950 = value_param_pattern [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.950 = wrapper_binding_pattern s, %s.param_patt [concrete]
// CHECK:STDOUT:   %const.003: type = const_type %i32 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc7_49 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %custom_witness.447: <witness> = custom_witness (), @TrivialDestroyImpl [concrete]
// CHECK:STDOUT:   %TrivialDestroy.facet: %TrivialDestroy.type = facet_value %i32, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.064, %custom_witness.447) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.634: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.2e5, @const.as.DestroyImpl.impl.783(%TrivialDestroy.facet) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.745: <witness> = impl_witness imports.%Copy.impl_witness_table.567, @const.as.Copy.impl(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %facet_value.0c5: %facet_type.130 = facet_value %const.003, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.634, %Copy.impl_witness.745) [concrete]
// CHECK:STDOUT:   %Slice.ded: type = class_type @Slice, @Slice(%facet_value.0c5) [concrete]
// CHECK:STDOUT:   %.218: Core.Form = init_form %Slice.ded [concrete]
// CHECK:STDOUT:   %pattern_type.0a8: type = pattern_type %Slice.ded [concrete]
// CHECK:STDOUT:   %return.param_patt.c30: %pattern_type.0a8 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.79a: %pattern_type.0a8 = return_slot_pattern %return.param_patt.c30, %Slice.ded [concrete]
// CHECK:STDOUT:   %K.type: type = fn_type @K [concrete]
// CHECK:STDOUT:   %K: %K.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.829: type = facet_type <@ImplicitAs, @ImplicitAs(%Slice.ded)> [concrete]
// CHECK:STDOUT:   %Slice.as.ImplicitAs.impl.Convert.type.2f3: type = fn_type @Slice.as.ImplicitAs.impl.Convert, @Slice.as.ImplicitAs.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Slice.as.ImplicitAs.impl.Convert.6a3: %Slice.as.ImplicitAs.impl.Convert.type.2f3 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.687: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.bf2, @Slice.as.ImplicitAs.impl(%facet_value.31d) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.829 = facet_value %Slice.40f, (%ImplicitAs.impl_witness.687) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.ee3: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Slice.ded, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.907: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.ee3, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Slice.as.ImplicitAs.impl.Convert.type.cbe: type = fn_type @Slice.as.ImplicitAs.impl.Convert, @Slice.as.ImplicitAs.impl(%facet_value.31d) [concrete]
// CHECK:STDOUT:   %Slice.as.ImplicitAs.impl.Convert.b2d: %Slice.as.ImplicitAs.impl.Convert.type.cbe = struct_value () [concrete]
// CHECK:STDOUT:   %Slice.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Slice.as.ImplicitAs.impl.Convert.b2d, @Slice.as.ImplicitAs.impl.Convert(%facet_value.31d) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Slice = %Core.Slice
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Slice: %Slice.type = import_ref Core//prelude/types/slice, Slice, loaded [concrete = constants.%Slice.generic]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.9f8: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.9f8), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.8f1 = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.2e5 = impl_witness_table (%Core.import_ref.8f1), @const.as.DestroyImpl.impl.783 [concrete]
// CHECK:STDOUT:   %Core.import_ref.325 = import_ref Core//prelude/copy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.567 = impl_witness_table (%Core.import_ref.325), @const.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.19b = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.19b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.df97: @Slice.as.ImplicitAs.impl.%Slice.as.ImplicitAs.impl.Convert.type (%Slice.as.ImplicitAs.impl.Convert.type.2f3) = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, loaded [symbolic = @Slice.as.ImplicitAs.impl.%Slice.as.ImplicitAs.impl.Convert (constants.%Slice.as.ImplicitAs.impl.Convert.6a3)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.bf2 = impl_witness_table (%Core.import_ref.df97), @Slice.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %K.decl: %K.type = fn_decl @K [concrete = constants.%K] {
// CHECK:STDOUT:     %s.param_patt: %pattern_type.950 = value_param_pattern [concrete = constants.%s.param_patt]
// CHECK:STDOUT:     %s.patt: %pattern_type.950 = wrapper_binding_pattern s, %s.param_patt [concrete = constants.%s.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.0a8 = out_param_pattern [concrete = constants.%return.param_patt.c30]
// CHECK:STDOUT:     %return.patt: %pattern_type.0a8 = return_slot_pattern %return.param_patt, %Slice.loc7_49 [concrete = constants.%return.patt.79a]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc7_29: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Slice.ref.loc7_33: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:     %i32.loc7_46: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %const: type = const_type %i32.loc7_46 [concrete = constants.%const.003]
// CHECK:STDOUT:     %facet_value.loc7_49: %facet_type.130 = facet_value %const, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.634, constants.%Copy.impl_witness.745) [concrete = constants.%facet_value.0c5]
// CHECK:STDOUT:     %.loc7_49.2: %facet_type.130 = converted %const, %facet_value.loc7_49 [concrete = constants.%facet_value.0c5]
// CHECK:STDOUT:     %Slice.loc7_49: type = class_type @Slice, @Slice(constants.%facet_value.0c5) [concrete = constants.%Slice.ded]
// CHECK:STDOUT:     %.loc7_49.3: Core.Form = init_form %Slice.loc7_49 [concrete = constants.%.218]
// CHECK:STDOUT:     %s.param: %Slice.40f = value_param call_param0
// CHECK:STDOUT:     %.loc7_23.1: type = splice_block %Slice.loc7_23 [concrete = constants.%Slice.40f] {
// CHECK:STDOUT:       %Core.ref.loc7_9: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Slice.ref.loc7_13: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:       %i32.loc7_20: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %facet_value.loc7_23: %facet_type.130 = facet_value %i32.loc7_20, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.064, constants.%Copy.impl_witness.a09) [concrete = constants.%facet_value.31d]
// CHECK:STDOUT:       %.loc7_23.2: %facet_type.130 = converted %i32.loc7_20, %facet_value.loc7_23 [concrete = constants.%facet_value.31d]
// CHECK:STDOUT:       %Slice.loc7_23: type = class_type @Slice, @Slice(constants.%facet_value.31d) [concrete = constants.%Slice.40f]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %s: %Slice.40f = wrapper_binding s, %s.param
// CHECK:STDOUT:     %return.param: ref %Slice.ded = out_param call_param1
// CHECK:STDOUT:     %return: ref %Slice.ded = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_23.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_23.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_49(%self.param: ref %const.003) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @K(%s.param: %Slice.40f) -> out %return.param: %Slice.ded {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %s.ref: %Slice.40f = name_ref s, %s
// CHECK:STDOUT:   %impl.elem0: %.907 = impl_witness_access constants.%ImplicitAs.impl_witness.687, element0 [concrete = constants.%Slice.as.ImplicitAs.impl.Convert.b2d]
// CHECK:STDOUT:   %bound_method.loc8_11.1: <bound method> = bound_method %s.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Slice.as.ImplicitAs.impl.Convert(constants.%facet_value.31d) [concrete = constants.%Slice.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_11.2: <bound method> = bound_method %s.ref, %specific_fn
// CHECK:STDOUT:   %.loc7_49.1: ref %Slice.ded = splice_block %return.param {}
// CHECK:STDOUT:   %Slice.as.ImplicitAs.impl.Convert.call: init %Slice.ded to %.loc7_49.1 = call %bound_method.loc8_11.2(%s.ref)
// CHECK:STDOUT:   %.loc8: init %Slice.ded = converted %s.ref, %Slice.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   return %.loc8 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- iterate.carbon = $iterate.2
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Slice.type: type = parameterized_class_name_type @Slice [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Slice.generic: %Slice.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N.fe9) [symbolic]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.2: type = class_type @Int, @Int(%To) [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.4a8: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e = struct_value () [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc7_25.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.064: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.ce0: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.21d: %Int.as.Copy.impl.Op.type.ce0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.31d: %facet_type.130 = facet_value %i32, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.064, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Slice.40f: type = class_type @Slice, @Slice(%facet_value.31d) [concrete]
// CHECK:STDOUT:   %pattern_type.950: type = pattern_type %Slice.40f [concrete]
// CHECK:STDOUT:   %s.param_patt: %pattern_type.950 = value_param_pattern [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.950 = wrapper_binding_pattern s, %s.param_patt [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Sum.type: type = fn_type @Sum [concrete]
// CHECK:STDOUT:   %Sum: %Sum.type = struct_value () [concrete]
// CHECK:STDOUT:   %t.patt.41d: %pattern_type.d94 = ref_binding_pattern t [concrete]
// CHECK:STDOUT:   %t.var_patt: %pattern_type.d94 = var_pattern %t.patt.41d [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %facet_type.15c: type = facet_type <@IntFitsIn, @IntFitsIn(%Int.d4bbe0.2) & @AnyInt> [symbolic]
// CHECK:STDOUT:   %From.d68: %facet_type.15c = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.d8e: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%To, %From.d68) [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.a74: %From.as_type.as.ImplicitAs.impl.Convert.type.d8e = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.type.432: type = fn_type @Int.as.AnyInt.impl.AsInt, @Int.as.AnyInt.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.2e2: %Int.as.AnyInt.impl.AsInt.type.432 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.972: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.778: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %.8ee: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.778, %ImplicitAs.facet.972 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e85: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e85 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.e84: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.52d: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %x.patt.16f: %pattern_type.d94 = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %T.918: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.b0f: type = fn_type @Optional.Get, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.Get.fb7: %Optional.Get.type.b0f = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.410: type = fn_type @Optional.HasValue, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.990: %Optional.HasValue.type.410 = struct_value () [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.227: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.272: %T.as_type.as.OptionalStorage.impl.Get.type.227 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.7d5: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.ce2: %T.as_type.as.OptionalStorage.impl.Has.type.7d5 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.4ae: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.537: %T.as_type.as.OptionalStorage.impl.Some.type.4ae = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.b3f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.243: %T.as_type.as.OptionalStorage.impl.None.type.b3f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Slice.as.Iterate.impl.Next.type.66c: type = fn_type @Slice.as.Iterate.impl.Next, @Slice.as.Iterate.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Slice.as.Iterate.impl.Next.232: %Slice.as.Iterate.impl.Next.type.66c = struct_value () [symbolic]
// CHECK:STDOUT:   %Slice.as.Iterate.impl.NewCursor.type.fa2: type = fn_type @Slice.as.Iterate.impl.NewCursor, @Slice.as.Iterate.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Slice.as.Iterate.impl.NewCursor.aa1: %Slice.as.Iterate.impl.NewCursor.type.fa2 = struct_value () [symbolic]
// CHECK:STDOUT:   %Iterate.impl_witness.3e1: <witness> = impl_witness imports.%Iterate.impl_witness_table.12a, @Slice.as.Iterate.impl(%facet_value.31d) [concrete]
// CHECK:STDOUT:   %Iterate.facet.0aa: %Iterate.type = facet_value %Slice.40f, (%Iterate.impl_witness.3e1) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.615: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.0aa) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.509: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.0aa) [concrete]
// CHECK:STDOUT:   %.e08: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.615, %Iterate.facet.0aa [concrete]
// CHECK:STDOUT:   %Slice.as.Iterate.impl.NewCursor.type.b19: type = fn_type @Slice.as.Iterate.impl.NewCursor, @Slice.as.Iterate.impl(%facet_value.31d) [concrete]
// CHECK:STDOUT:   %Slice.as.Iterate.impl.NewCursor.a05: %Slice.as.Iterate.impl.NewCursor.type.b19 = struct_value () [concrete]
// CHECK:STDOUT:   %Slice.as.Iterate.impl.Next.type.c33: type = fn_type @Slice.as.Iterate.impl.Next, @Slice.as.Iterate.impl(%facet_value.31d) [concrete]
// CHECK:STDOUT:   %Slice.as.Iterate.impl.Next.5d3: %Slice.as.Iterate.impl.Next.type.c33 = struct_value () [concrete]
// CHECK:STDOUT:   %Slice.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %Slice.as.Iterate.impl.NewCursor.a05, @Slice.as.Iterate.impl.NewCursor(%facet_value.31d) [concrete]
// CHECK:STDOUT:   %.974: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.509, %Iterate.facet.0aa [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.342: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.31d) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.2a7: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.532: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.f19, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.31d) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.468: %Destroy.type = facet_value %DefaultOptionalStorage.342, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.532) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.cff: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.0b4, @T.as_type.as.OptionalStorage.impl(%facet_value.31d) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.cc1: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.cff) [concrete]
// CHECK:STDOUT:   %Optional.b97: type = class_type @Optional, @Optional(%OptionalStorage.facet.cc1) [concrete]
// CHECK:STDOUT:   %Slice.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %Slice.as.Iterate.impl.Next.5d3, @Slice.as.Iterate.impl.Next(%facet_value.31d) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.type.d7a: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.cc1) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.448: %Optional.HasValue.type.d7a = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.e83: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.cc1) [concrete]
// CHECK:STDOUT:   %Optional.Get.c01: %Optional.Get.type.e83 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.ed6: <specific function> = specific_function %Optional.HasValue.448, @Optional.HasValue(%OptionalStorage.facet.cc1) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Optional.Get.c01, @Optional.Get(%OptionalStorage.facet.cc1) [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.2fb: type = generic_interface_type @AddAssignWith [concrete]
// CHECK:STDOUT:   %AddAssignWith.generic: %AddAssignWith.type.2fb = struct_value () [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.243: type = facet_type <@AddAssignWith, @AddAssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2af437.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %U.4e4: %ImplicitAs.type.2af437.2 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.c862ab.1: type = fn_type @Int.as.AddAssignWith.impl.Op.1, @Int.as.AddAssignWith.impl(%N.fe9, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.fe9777.1: %Int.as.AddAssignWith.impl.Op.type.c862ab.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.c862ab.2: type = fn_type @Int.as.AddAssignWith.impl.Op.2, @Int.as.AddAssignWith.impl(%N.fe9, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.fe9777.2: %Int.as.AddAssignWith.impl.Op.type.c862ab.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.53e: type = facet_type <@IntFitsIn, @IntFitsIn(%i32) & @AnyInt> [concrete]
// CHECK:STDOUT:   %custom_witness.633: <witness> = custom_witness (), @IntFitsIn, @IntFitsIn(%i32) [concrete]
// CHECK:STDOUT:   %AnyInt.impl_witness.ecf: <witness> = impl_witness imports.%AnyInt.impl_witness_table, @Int.as.AnyInt.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.ed4: %facet_type.53e = facet_value %i32, (%custom_witness.633, %AnyInt.impl_witness.ecf) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.69b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.968, @From.as_type.as.ImplicitAs.impl(%int_32, %facet_value.ed4) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.52e: %ImplicitAs.type.c90 = facet_value %i32, (%ImplicitAs.impl_witness.69b) [concrete]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.07a: <witness> = impl_witness imports.%AddAssignWith.impl_witness_table.1b1, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.52e) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.b9a: %AddAssignWith.type.243 = facet_value %i32, (%AddAssignWith.impl_witness.07a) [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.220: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%i32, %AddAssignWith.facet.b9a) [concrete]
// CHECK:STDOUT:   %.cbb: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.220, %AddAssignWith.facet.b9a [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.013ff3.1: type = fn_type @Int.as.AddAssignWith.impl.Op.2, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.52e) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.653aca.1: %Int.as.AddAssignWith.impl.Op.type.013ff3.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.013ff3.2: type = fn_type @Int.as.AddAssignWith.impl.Op.1, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.52e) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.653aca.2: %Int.as.AddAssignWith.impl.Op.type.013ff3.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.ce30a5.1: <specific function> = specific_function %Int.as.AddAssignWith.impl.Op.653aca.2, @Int.as.AddAssignWith.impl.Op.1(%int_32, %ImplicitAs.facet.52e) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.ce30a5.2: <specific function> = specific_function %Int.as.AddAssignWith.impl.Op.653aca.1, @Int.as.AddAssignWith.impl.Op.2(%int_32, %ImplicitAs.facet.52e) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_19.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a00: %SubobjectDestroy.type = facet_value %Optional.b97, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.4d3: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a00) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c0b: %Destroy.type = facet_value %Optional.b97, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.4d3) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.718: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.29b: type = fn_type_with_self_type %Copy.WithSelf.Op.type.718, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.d54: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.283: %Int.as.Copy.impl.Op.type.d54 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.283, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Slice = %Core.Slice
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .Iterate = %Core.Iterate
// CHECK:STDOUT:     .AddAssignWith = %Core.AddAssignWith
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .Copy = %Core.Copy.e5d
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Slice: %Slice.type = import_ref Core//prelude/types/slice, Slice, loaded [concrete = constants.%Slice.generic]
// CHECK:STDOUT:   %Core.import_ref.1b53: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e) = import_ref Core//prelude/types/slice, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.4a8)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.1b53), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.9f8: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.9f8), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.857a: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.ce0) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.21d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.857a), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.03b: @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert.type (%From.as_type.as.ImplicitAs.impl.Convert.type.d8e) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert (constants.%From.as_type.as.ImplicitAs.impl.Convert.a74)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.968 = impl_witness_table (%Core.import_ref.03b), @From.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.47b: Core.IntLiteral = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%N (constants.%N.fe9)]
// CHECK:STDOUT:   %Core.import_ref.bae: @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt.type (%Int.as.AnyInt.impl.AsInt.type.432) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt (constants.%Int.as.AnyInt.impl.AsInt.2e2)]
// CHECK:STDOUT:   %AnyInt.impl_witness_table = impl_witness_table (%Core.import_ref.47b, %Core.import_ref.bae), @Int.as.AnyInt.impl [concrete]
// CHECK:STDOUT:   %Core.Iterate: type = import_ref Core//prelude/iterate, Iterate, loaded [concrete = constants.%Iterate.type]
// CHECK:STDOUT:   %Core.import_ref.ee6: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.35e: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.b3f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.243)]
// CHECK:STDOUT:   %Core.import_ref.c55: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.4ae) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.537)]
// CHECK:STDOUT:   %Core.import_ref.983: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.7d5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.ce2)]
// CHECK:STDOUT:   %Core.import_ref.77c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.227) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.272)]
// CHECK:STDOUT:   %Core.import_ref.7ea = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.0b4 = impl_witness_table (%Core.import_ref.ee6, %Core.import_ref.35e, %Core.import_ref.c55, %Core.import_ref.983, %Core.import_ref.77c, %Core.import_ref.7ea), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cfd: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.410) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.990)]
// CHECK:STDOUT:   %Core.import_ref.405: @Optional.%Optional.Get.type (%Optional.Get.type.b0f) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.fb7)]
// CHECK:STDOUT:   %Core.import_ref.5421ff.2 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.c3b = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f73: @Slice.as.Iterate.impl.%Slice.as.Iterate.impl.NewCursor.type (%Slice.as.Iterate.impl.NewCursor.type.fa2) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @Slice.as.Iterate.impl.%Slice.as.Iterate.impl.NewCursor (constants.%Slice.as.Iterate.impl.NewCursor.aa1)]
// CHECK:STDOUT:   %Core.import_ref.5fd: @Slice.as.Iterate.impl.%Slice.as.Iterate.impl.Next.type (%Slice.as.Iterate.impl.Next.type.66c) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @Slice.as.Iterate.impl.%Slice.as.Iterate.impl.Next (constants.%Slice.as.Iterate.impl.Next.232)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.12a = impl_witness_table (%Core.import_ref.5421ff.2, %Core.import_ref.c3b, %Core.import_ref.f73, %Core.import_ref.5fd), @Slice.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.29e: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.2a7)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.f19 = impl_witness_table (%Core.import_ref.29e), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.AddAssignWith: %AddAssignWith.type.2fb = import_ref Core//prelude/operators/arithmetic, AddAssignWith, loaded [concrete = constants.%AddAssignWith.generic]
// CHECK:STDOUT:   %Core.import_ref.5cc: @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.type.2 (%Int.as.AddAssignWith.impl.Op.type.c862ab.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.2 (constants.%Int.as.AddAssignWith.impl.Op.fe9777.1)]
// CHECK:STDOUT:   %AddAssignWith.impl_witness_table.1b1 = impl_witness_table (%Core.import_ref.5cc), @Int.as.AddAssignWith.impl [concrete]
// CHECK:STDOUT:   %Core.Op.33c: @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.type.1 (%Int.as.AddAssignWith.impl.Op.type.c862ab.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.1 (constants.%Int.as.AddAssignWith.impl.Op.fe9777.2)]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.Copy.e5d: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Sum.decl: %Sum.type = fn_decl @Sum [concrete = constants.%Sum] {
// CHECK:STDOUT:     %s.param_patt: %pattern_type.950 = value_param_pattern [concrete = constants.%s.param_patt]
// CHECK:STDOUT:     %s.patt: %pattern_type.950 = wrapper_binding_pattern s, %s.param_patt [concrete = constants.%s.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc7_31 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc7_31: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc7_31: Core.Form = init_form %i32.loc7_31 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %s.param: %Slice.40f = value_param call_param0
// CHECK:STDOUT:     %.loc7_25.1: type = splice_block %Slice [concrete = constants.%Slice.40f] {
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Slice.ref: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:       %i32.loc7_22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %facet_value: %facet_type.130 = facet_value %i32.loc7_22, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.064, constants.%Copy.impl_witness.a09) [concrete = constants.%facet_value.31d]
// CHECK:STDOUT:       %.loc7_25.2: %facet_type.130 = converted %i32.loc7_22, %facet_value [concrete = constants.%facet_value.31d]
// CHECK:STDOUT:       %Slice: type = class_type @Slice, @Slice(constants.%facet_value.31d) [concrete = constants.%Slice.40f]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %s: %Slice.40f = wrapper_binding s, %s.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_25.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_25.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Sum(%s.param: %Slice.40f) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %t.var: ref %i32 = var_storage %t.var_patt
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc8: %.8ee = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c73]
// CHECK:STDOUT:   %bound_method.loc8_3.1: <bound method> = bound_method %int_0, %impl.elem0.loc8 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.e84]
// CHECK:STDOUT:   %specific_fn.loc8: <specific function> = specific_function %impl.elem0.loc8, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a]
// CHECK:STDOUT:   %bound_method.loc8_3.2: <bound method> = bound_method %int_0, %specific_fn.loc8 [concrete = constants.%bound_method.52d]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc8_3.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc8: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.753]
// CHECK:STDOUT:   assign %t.var, %.loc8
// CHECK:STDOUT:   %i32.loc8: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %t: ref %i32 = wrapper_binding t, %t.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %t.patt: %pattern_type.d94 = ref_binding_pattern t [concrete = constants.%t.patt.41d]
// CHECK:STDOUT:     %t.var_patt: %pattern_type.d94 = var_pattern %t.patt [concrete = constants.%t.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = value_binding_pattern x [concrete = constants.%x.patt.16f]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %s.ref: %Slice.40f = name_ref s, %s
// CHECK:STDOUT:   %impl.elem2: %.e08 = impl_witness_access constants.%Iterate.impl_witness.3e1, element2 [concrete = constants.%Slice.as.Iterate.impl.NewCursor.a05]
// CHECK:STDOUT:   %bound_method.loc9_19.1: <bound method> = bound_method %s.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc9_19.1: <specific function> = specific_function %impl.elem2, @Slice.as.Iterate.impl.NewCursor(constants.%facet_value.31d) [concrete = constants.%Slice.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_19.2: <bound method> = bound_method %s.ref, %specific_fn.loc9_19.1
// CHECK:STDOUT:   %Slice.as.Iterate.impl.NewCursor.call: init %i64 = call %bound_method.loc9_19.2(%s.ref)
// CHECK:STDOUT:   %var: ref %i64 = var_storage invalid
// CHECK:STDOUT:   assign %var, %Slice.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.974 = impl_witness_access constants.%Iterate.impl_witness.3e1, element3 [concrete = constants.%Slice.as.Iterate.impl.Next.5d3]
// CHECK:STDOUT:   %bound_method.loc9_19.3: <bound method> = bound_method %s.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc9_19.2: <specific function> = specific_function %impl.elem3, @Slice.as.Iterate.impl.Next(constants.%facet_value.31d) [concrete = constants.%Slice.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_19.4: <bound method> = bound_method %s.ref, %specific_fn.loc9_19.2
// CHECK:STDOUT:   %.loc9_19.1: ref %Optional.b97 = temporary_storage
// CHECK:STDOUT:   %Slice.as.Iterate.impl.Next.call: init %Optional.b97 to %.loc9_19.1 = call %bound_method.loc9_19.4(%s.ref, %var)
// CHECK:STDOUT:   %.loc9_19.2: ref %Optional.b97 = temporary %.loc9_19.1, %Slice.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc9_19.3: %Optional.HasValue.type.d7a = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.cc1) [concrete = constants.%Optional.HasValue.448]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.d7a = name_ref HasValue, %.loc9_19.3 [concrete = constants.%Optional.HasValue.448]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc9_19.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.cc1) [concrete = constants.%Optional.HasValue.specific_fn.ed6]
// CHECK:STDOUT:   %bound_method.loc9_19.5: <bound method> = bound_method %.loc9_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc9_19.4: %Optional.b97 = acquire_value %.loc9_19.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc9_19.5(%.loc9_19.4)
// CHECK:STDOUT:   %.loc9_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc9_19.6: bool = converted %Optional.HasValue.call, %.loc9_19.5
// CHECK:STDOUT:   if %.loc9_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc9_19.7: %Optional.Get.type.e83 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.cc1) [concrete = constants.%Optional.Get.c01]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.e83 = name_ref Get, %.loc9_19.7 [concrete = constants.%Optional.Get.c01]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc9_19.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.cc1) [concrete = constants.%Optional.Get.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_19.6: <bound method> = bound_method %.loc9_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc9_19.8: %Optional.b97 = acquire_value %.loc9_19.2
// CHECK:STDOUT:   %Optional.Get.call: init %i32 = call %bound_method.loc9_19.6(%.loc9_19.8)
// CHECK:STDOUT:   %.loc9_19.9: %i32 = value_of_initializer %Optional.Get.call
// CHECK:STDOUT:   %.loc9_19.10: %i32 = converted %Optional.Get.call, %.loc9_19.9
// CHECK:STDOUT:   %i32.loc9: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %x: %i32 = wrapper_binding x, %.loc9_19.10
// CHECK:STDOUT:   %t.ref.loc10: ref %i32 = name_ref t, %t
// CHECK:STDOUT:   %x.ref: %i32 = name_ref x, %x
// CHECK:STDOUT:   %impl.elem0.loc10: %.cbb = impl_witness_access constants.%AddAssignWith.impl_witness.07a, element0 [concrete = constants.%Int.as.AddAssignWith.impl.Op.653aca.2]
// CHECK:STDOUT:   %bound_method.loc10_7.1: <bound method> = bound_method %t.ref.loc10, %impl.elem0.loc10
// CHECK:STDOUT:   %specific_fn.loc10: <specific function> = specific_function %impl.elem0.loc10, @Int.as.AddAssignWith.impl.Op.1(constants.%int_32, constants.%ImplicitAs.facet.52e) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.ce30a5.1]
// CHECK:STDOUT:   %bound_method.loc10_7.2: <bound method> = bound_method %t.ref.loc10, %specific_fn.loc10
// CHECK:STDOUT:   %.loc10: %Int.as.AddAssignWith.impl.Op.type.013ff3.1 = specific_constant imports.%Core.Op.33c, @Int.as.AddAssignWith.impl(constants.%int_32, constants.%ImplicitAs.facet.52e) [concrete = constants.%Int.as.AddAssignWith.impl.Op.653aca.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.AddAssignWith.impl.Op.type.013ff3.1 = name_ref Op, %.loc10 [concrete = constants.%Int.as.AddAssignWith.impl.Op.653aca.1]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.bound: <bound method> = bound_method %t.ref.loc10, %Op.ref
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddAssignWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.52e) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.ce30a5.2]
// CHECK:STDOUT:   %bound_method.loc10_7.3: <bound method> = bound_method %t.ref.loc10, %Int.as.AddAssignWith.impl.Op.specific_fn
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc10_7.3(%t.ref.loc10, %x.ref)
// CHECK:STDOUT:   %Destroy.facet.loc9_19.1: %Destroy.type = facet_value constants.%Optional.b97, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.4d3) [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   %.loc9_19.11: %Destroy.type = converted constants.%Optional.b97, %Destroy.facet.loc9_19.1 [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   %Destroy.facet.loc9_19.2: %Destroy.type = facet_value constants.%Optional.b97, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.4d3) [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   %.loc9_19.12: %Destroy.type = converted constants.%Optional.b97, %Destroy.facet.loc9_19.2 [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc9_19.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc9_19.3: %Destroy.type = facet_value constants.%Optional.b97, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.4d3) [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   %.loc9_19.13: %Destroy.type = converted constants.%Optional.b97, %Destroy.facet.loc9_19.3 [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   %Destroy.facet.loc9_19.4: %Destroy.type = facet_value constants.%Optional.b97, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.4d3) [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   %.loc9_19.14: %Destroy.type = converted constants.%Optional.b97, %Destroy.facet.loc9_19.4 [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc9_19.2)
// CHECK:STDOUT:   %t.ref.loc12: ref %i32 = name_ref t, %t
// CHECK:STDOUT:   %.loc12: %i32 = acquire_value %t.ref.loc12
// CHECK:STDOUT:   %impl.elem0.loc12: %.29b = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.283]
// CHECK:STDOUT:   %bound_method.loc12_10.1: <bound method> = bound_method %.loc12, %impl.elem0.loc12
// CHECK:STDOUT:   %specific_fn.loc12: <specific function> = specific_function %impl.elem0.loc12, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc12_10.2: <bound method> = bound_method %.loc12, %specific_fn.loc12
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc12_10.2(%.loc12)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_19.1(%self.param: ref %Optional.b97) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc9_19.1: ref %DefaultOptionalStorage.342 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc9_19.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.342, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.532) [concrete = constants.%Destroy.facet.468]
// CHECK:STDOUT:   %.loc9_19.2: %Destroy.type = converted constants.%DefaultOptionalStorage.342, %Destroy.facet.loc9_19.1 [concrete = constants.%Destroy.facet.468]
// CHECK:STDOUT:   %Destroy.facet.loc9_19.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.342, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.532) [concrete = constants.%Destroy.facet.468]
// CHECK:STDOUT:   %.loc9_19.3: %Destroy.type = converted constants.%DefaultOptionalStorage.342, %Destroy.facet.loc9_19.2 [concrete = constants.%Destroy.facet.468]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc9_19.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_19.2(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- unformed.carbon = $unformed
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %U.type: type = fn_type @U [concrete]
// CHECK:STDOUT:   %U: %U.type = struct_value () [concrete]
// CHECK:STDOUT:   %Slice.type: type = parameterized_class_name_type @Slice [concrete]
// CHECK:STDOUT:   %Slice.generic: %Slice.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_24.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.064: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.130 = facet_value %i32, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.064, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Slice.40f: type = class_type @Slice, @Slice(%facet_value) [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %struct_type.ptr.size.0f7: type = struct_type {.ptr: %ptr.a17, .size: %i64} [concrete]
// CHECK:STDOUT:   %pattern_type.950: type = pattern_type %Slice.40f [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.950 = ref_binding_pattern s [concrete]
// CHECK:STDOUT:   %s.var_patt: %pattern_type.950 = var_pattern %s.patt [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.type: type = facet_type <@DefaultOrUnformed> [concrete]
// CHECK:STDOUT:   %UnformedInit.type: type = facet_type <@UnformedInit> [concrete]
// CHECK:STDOUT:   %T.699: %UnformedInit.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DefaultOrUnformed.impl.Op.type.9a73: type = fn_type @T.as_type.as.DefaultOrUnformed.impl.Op.2, @T.as_type.as.DefaultOrUnformed.impl.e91(%T.699) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DefaultOrUnformed.impl.Op.192: %T.as_type.as.DefaultOrUnformed.impl.Op.type.9a73 = struct_value () [symbolic]
// CHECK:STDOUT:   %UnformedInit.impl_witness.c99: <witness> = impl_witness imports.%UnformedInit.impl_witness_table.99e, @Slice.as.UnformedInit.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %UnformedInit.facet: %UnformedInit.type = facet_value %Slice.40f, (%UnformedInit.impl_witness.c99) [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.impl_witness.129: <witness> = impl_witness imports.%DefaultOrUnformed.impl_witness_table.a67, @T.as_type.as.DefaultOrUnformed.impl.e91(%UnformedInit.facet) [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.facet: %DefaultOrUnformed.type = facet_value %Slice.40f, (%DefaultOrUnformed.impl_witness.129) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Slice = %Core.Slice
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .DefaultOrUnformed = %Core.DefaultOrUnformed
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Slice: %Slice.type = import_ref Core//prelude/types/slice, Slice, loaded [concrete = constants.%Slice.generic]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.9f8: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.9f8), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.19b = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.19b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.DefaultOrUnformed: type = import_ref Core//prelude/default, DefaultOrUnformed, loaded [concrete = constants.%DefaultOrUnformed.type]
// CHECK:STDOUT:   %Core.import_ref.16c: @T.as_type.as.DefaultOrUnformed.impl.e91.%T.as_type.as.DefaultOrUnformed.impl.Op.type (%T.as_type.as.DefaultOrUnformed.impl.Op.type.9a73) = import_ref Core//prelude/default, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DefaultOrUnformed.impl.e91.%T.as_type.as.DefaultOrUnformed.impl.Op (constants.%T.as_type.as.DefaultOrUnformed.impl.Op.192)]
// CHECK:STDOUT:   %DefaultOrUnformed.impl_witness_table.a67 = impl_witness_table (%Core.import_ref.16c), @T.as_type.as.DefaultOrUnformed.impl.e91 [concrete]
// CHECK:STDOUT:   %UnformedInit.impl_witness_table.99e = impl_witness_table (), @Slice.as.UnformedInit.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %U.decl: %U.type = fn_decl @U [concrete = constants.%U] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @U() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %s.var: ref %Slice.40f = var_storage %s.var_patt
// CHECK:STDOUT:   %DefaultOrUnformed.facet: %DefaultOrUnformed.type = facet_value constants.%Slice.40f, (constants.%DefaultOrUnformed.impl_witness.129) [concrete = constants.%DefaultOrUnformed.facet]
// CHECK:STDOUT:   %.loc15_25.1: %DefaultOrUnformed.type = converted constants.%Slice.40f, %DefaultOrUnformed.facet [concrete = constants.%DefaultOrUnformed.facet]
// CHECK:STDOUT:   %as_type: type = facet_access_type %.loc15_25.1 [concrete = constants.%Slice.40f]
// CHECK:STDOUT:   %.loc15_25.2: type = converted %.loc15_25.1, %as_type [concrete = constants.%Slice.40f]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc15_3: ref %Slice.40f = splice_block %s.var {}
// CHECK:STDOUT:   %T.as_type.as.DefaultOrUnformed.impl.Op.call: init %Slice.40f to %.loc15_3 = call %T.as_type.as.DefaultOrUnformed.impl.Op.specific_fn()
// CHECK:STDOUT:   assign %s.var, %T.as_type.as.DefaultOrUnformed.impl.Op.call
// CHECK:STDOUT:   %.loc15_24.1: type = splice_block %Slice [concrete = constants.%Slice.40f] {
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Slice.ref: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %facet_value: %facet_type.130 = facet_value %i32, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.064, constants.%Copy.impl_witness.a09) [concrete = constants.%facet_value]
// CHECK:STDOUT:     %.loc15_24.2: %facet_type.130 = converted %i32, %facet_value [concrete = constants.%facet_value]
// CHECK:STDOUT:     %Slice: type = class_type @Slice, @Slice(constants.%facet_value) [concrete = constants.%Slice.40f]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %s: ref %Slice.40f = wrapper_binding s, %s.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %s.patt: %pattern_type.950 = ref_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:     %s.var_patt: %pattern_type.950 = var_pattern %s.patt [concrete = constants.%s.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_24.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_24.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_3.1(%self.param: ref %ptr.a17) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_3.2(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_3.3(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_3.4(%self.param: ref %struct_type.ptr.size.0f7) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_3.5(%self.param: ref %Slice.40f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_element.carbon = $generic_element
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %BitAndWith.type.a06: type = generic_interface_type @BitAndWith [concrete]
// CHECK:STDOUT:   %BitAndWith.generic: %BitAndWith.type.a06 = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndWith.type.968: type = facet_type <@BitAndWith, @BitAndWith(type)> [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness: <witness> = impl_witness imports.%BitAndWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %BitAndWith.facet: %BitAndWith.type.968 = facet_value type, (%BitAndWith.impl_witness) [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.ab1: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(type, %BitAndWith.facet) [concrete]
// CHECK:STDOUT:   %.d84: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.ab1, %BitAndWith.facet [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.type: type = fn_type @type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op: %type.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound: <bound method> = bound_method %Copy.type, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %pattern_type.fd4: type = pattern_type %facet_type.130 [concrete]
// CHECK:STDOUT:   %T.patt.d65: %pattern_type.fd4 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Slice.type: type = parameterized_class_name_type @Slice [concrete]
// CHECK:STDOUT:   %Slice.generic: %Slice.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %T.as_type.e84: type = facet_access_type %T.ee8 [symbolic]
// CHECK:STDOUT:   %Slice: type = class_type @Slice, @Slice(%T.ee8) [symbolic]
// CHECK:STDOUT:   %pattern_type.4fd: type = pattern_type %Slice [symbolic]
// CHECK:STDOUT:   %pattern_type.bbf: type = pattern_type %T.as_type.e84 [symbolic]
// CHECK:STDOUT:   %return.param_patt.77d: %pattern_type.bbf = out_param_pattern [symbolic]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.4a8: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.402: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.934: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.934 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %require_complete.e00: <witness> = require_complete_type %Slice [symbolic]
// CHECK:STDOUT:   %.17e: Core.Form = init_form %T.as_type.e84 [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.041: <witness> = lookup_impl_witness %T.ee8, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.b67: %Copy.type = facet_value %T.as_type.e84, (%Copy.lookup_impl_witness.041) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.ef7: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b67) [symbolic]
// CHECK:STDOUT:   %.a93: type = fn_type_with_self_type %Copy.WithSelf.Op.type.ef7, %Copy.facet.b67 [symbolic]
// CHECK:STDOUT:   %impl.elem0.687: %.a93 = impl_witness_access %Copy.lookup_impl_witness.041, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.d98: <specific function> = specific_impl_function %impl.elem0.687, @Copy.WithSelf.Op(%Copy.facet.b67) [symbolic]
// CHECK:STDOUT:   %require_complete.5d5: <witness> = require_complete_type %T.as_type.e84 [symbolic]
// CHECK:STDOUT:   %s.param_patt: %pattern_type.4fd = value_param_pattern [symbolic]
// CHECK:STDOUT:   %s.patt: %pattern_type.4fd = wrapper_binding_pattern s, %s.param_patt [symbolic]
// CHECK:STDOUT:   %return.patt.3ce: %pattern_type.bbf = return_slot_pattern %return.param_patt.77d, %T.as_type.e84 [symbolic]
// CHECK:STDOUT:   %First.type: type = fn_type @First [concrete]
// CHECK:STDOUT:   %First: %First.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %IndexWith.type.df6: type = generic_interface_type @IndexWith [concrete]
// CHECK:STDOUT:   %IndexWith.generic: %IndexWith.type.df6 = struct_value () [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.type.841: type = generic_interface_type @IndirectIndexWith [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.generic: %IndirectIndexWith.type.841 = struct_value () [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.type.da4: type = facet_type <@IndirectIndexWith, @IndirectIndexWith(%i64)> [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.impl_witness: <witness> = impl_witness imports.%IndirectIndexWith.impl_witness_table, @Slice.as.IndirectIndexWith.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.type: type = fn_type @Slice.as.IndirectIndexWith.impl.Ref, @Slice.as.IndirectIndexWith.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref: %Slice.as.IndirectIndexWith.impl.Ref.type = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.402) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.ac2: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.752: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.ac2, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.97f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf [concrete]
// CHECK:STDOUT:   %bound_method.3a4: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.facet.aa9: %IndirectIndexWith.type.da4 = facet_value %Slice, (%IndirectIndexWith.impl_witness) [symbolic]
// CHECK:STDOUT:   %IndirectIndexWith.WithSelf.Ref.type.6ea: type = fn_type @IndirectIndexWith.WithSelf.Ref, @IndirectIndexWith.WithSelf(%i64, %IndirectIndexWith.facet.aa9) [symbolic]
// CHECK:STDOUT:   %.db5: type = fn_type_with_self_type %IndirectIndexWith.WithSelf.Ref.type.6ea, %IndirectIndexWith.facet.aa9 [symbolic]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.specific_fn: <specific function> = specific_function %Slice.as.IndirectIndexWith.impl.Ref, @Slice.as.IndirectIndexWith.impl.Ref(%T.ee8) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .BitAndWith = %Core.BitAndWith
// CHECK:STDOUT:     .Slice = %Core.Slice
// CHECK:STDOUT:     .IndexWith = %Core.IndexWith
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .IndirectIndexWith = %Core.IndirectIndexWith
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.BitAndWith: %BitAndWith.type.a06 = import_ref Core//prelude/operators/bitwise, BitAndWith, loaded [concrete = constants.%BitAndWith.generic]
// CHECK:STDOUT:   %Core.import_ref.992 = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.777: %type.as.BitAndWith.impl.Op.type = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table = impl_witness_table (%Core.import_ref.992, %Core.import_ref.777), @type.as.BitAndWith.impl [concrete]
// CHECK:STDOUT:   %Core.Slice: %Slice.type = import_ref Core//prelude/types/slice, Slice, loaded [concrete = constants.%Slice.generic]
// CHECK:STDOUT:   %Core.import_ref.1b5: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e) = import_ref Core//prelude/types/slice, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.4a8)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.1b5), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.IndexWith: %IndexWith.type.df6 = import_ref Core//prelude/operators/index, IndexWith, loaded [concrete = constants.%IndexWith.generic]
// CHECK:STDOUT:   %Core.import_ref.0e6 = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.652: @Slice.as.IndirectIndexWith.impl.%Slice.as.IndirectIndexWith.impl.Ref.type (%Slice.as.IndirectIndexWith.impl.Ref.type) = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, loaded [symbolic = @Slice.as.IndirectIndexWith.impl.%Slice.as.IndirectIndexWith.impl.Ref (constants.%Slice.as.IndirectIndexWith.impl.Ref)]
// CHECK:STDOUT:   %IndirectIndexWith.impl_witness_table = impl_witness_table (%Core.import_ref.0e6, %Core.import_ref.652), @Slice.as.IndirectIndexWith.impl [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.IndirectIndexWith: %IndirectIndexWith.type.841 = import_ref Core//prelude/operators/index, IndirectIndexWith, loaded [concrete = constants.%IndirectIndexWith.generic]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %First.decl: %First.type = fn_decl @First [concrete = constants.%First] {
// CHECK:STDOUT:     %T.patt.loc13_11.1: %pattern_type.fd4 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc13_11.2 (constants.%T.patt.d65)]
// CHECK:STDOUT:     %s.param_patt.loc13_40.1: @First.%pattern_type.loc13_40 (%pattern_type.4fd) = value_param_pattern [symbolic = %s.param_patt.loc13_40.2 (constants.%s.param_patt)]
// CHECK:STDOUT:     %s.patt.loc13_40.1: @First.%pattern_type.loc13_40 (%pattern_type.4fd) = wrapper_binding_pattern s, %s.param_patt.loc13_40.1 [symbolic = %s.patt.loc13_40.2 (constants.%s.patt)]
// CHECK:STDOUT:     %return.param_patt.loc13_60.1: @First.%pattern_type.loc13_60 (%pattern_type.bbf) = out_param_pattern [symbolic = %return.param_patt.loc13_60.2 (constants.%return.param_patt.77d)]
// CHECK:STDOUT:     %return.patt.loc13_57.1: @First.%pattern_type.loc13_60 (%pattern_type.bbf) = return_slot_pattern %return.param_patt.loc13_60.1, %.loc13_60.3 [symbolic = %return.patt.loc13_57.2 (constants.%return.patt.3ce)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref.loc13_60: %facet_type.130 = name_ref T, %T.loc13_11.2 [symbolic = %T.loc13_11.1 (constants.%T.ee8)]
// CHECK:STDOUT:     %T.as_type.loc13_60.2: type = facet_access_type %T.ref.loc13_60 [symbolic = %T.as_type.loc13_60.1 (constants.%T.as_type.e84)]
// CHECK:STDOUT:     %.loc13_60.3: type = converted %T.ref.loc13_60, %T.as_type.loc13_60.2 [symbolic = %T.as_type.loc13_60.1 (constants.%T.as_type.e84)]
// CHECK:STDOUT:     %.loc13_60.4: Core.Form = init_form %.loc13_60.3 [symbolic = %.loc13_60.2 (constants.%.17e)]
// CHECK:STDOUT:     %.loc13_23.1: type = splice_block %.loc13_23.3 [concrete = constants.%facet_type.130] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %Core.ref.loc13_13: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:       %Core.ref.loc13_25: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Destroy.ref: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:       %impl.elem1.loc13: %.d84 = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method.loc13: <bound method> = bound_method %Copy.ref, %impl.elem1.loc13 [concrete = constants.%type.as.BitAndWith.impl.Op.bound]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call: init type = call %bound_method.loc13(%Copy.ref, %Destroy.ref) [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc13_23.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc13_23.3: type = converted %type.as.BitAndWith.impl.Op.call, %.loc13_23.2 [concrete = constants.%facet_type.130]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc13_11.2: %facet_type.130 = symbolic_binding T, 0 [symbolic = %T.loc13_11.1 (constants.%T.ee8)]
// CHECK:STDOUT:     %s.param: @First.%Slice.loc13_54.1 (%Slice) = value_param call_param0
// CHECK:STDOUT:     %.loc13_54: type = splice_block %Slice.loc13_54.2 [symbolic = %Slice.loc13_54.1 (constants.%Slice)] {
// CHECK:STDOUT:       %Core.ref.loc13_42: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Slice.ref: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:       %T.ref.loc13_53: %facet_type.130 = name_ref T, %T.loc13_11.2 [symbolic = %T.loc13_11.1 (constants.%T.ee8)]
// CHECK:STDOUT:       %Slice.loc13_54.2: type = class_type @Slice, @Slice(constants.%T.ee8) [symbolic = %Slice.loc13_54.1 (constants.%Slice)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %s: @First.%Slice.loc13_54.1 (%Slice) = wrapper_binding s, %s.param
// CHECK:STDOUT:     %return.param: ref @First.%T.as_type.loc13_60.1 (%T.as_type.e84) = out_param call_param1
// CHECK:STDOUT:     %return: ref @First.%T.as_type.loc13_60.1 (%T.as_type.e84) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @First(%T.loc13_11.2: %facet_type.130) {
// CHECK:STDOUT:   %T.patt.loc13_11.2: %pattern_type.fd4 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc13_11.2 (constants.%T.patt.d65)]
// CHECK:STDOUT:   %T.loc13_11.1: %facet_type.130 = symbolic_binding T, 0 [symbolic = %T.loc13_11.1 (constants.%T.ee8)]
// CHECK:STDOUT:   %Slice.loc13_54.1: type = class_type @Slice, @Slice(%T.loc13_11.1) [symbolic = %Slice.loc13_54.1 (constants.%Slice)]
// CHECK:STDOUT:   %pattern_type.loc13_40: type = pattern_type %Slice.loc13_54.1 [symbolic = %pattern_type.loc13_40 (constants.%pattern_type.4fd)]
// CHECK:STDOUT:   %s.param_patt.loc13_40.2: @First.%pattern_type.loc13_40 (%pattern_type.4fd) = value_param_pattern [symbolic = %s.param_patt.loc13_40.2 (constants.%s.param_patt)]
// CHECK:STDOUT:   %s.patt.loc13_40.2: @First.%pattern_type.loc13_40 (%pattern_type.4fd) = wrapper_binding_pattern s, %s.param_patt.loc13_40.2 [symbolic = %s.patt.loc13_40.2 (constants.%s.patt)]
// CHECK:STDOUT:   %T.as_type.loc13_60.1: type = facet_access_type %T.loc13_11.1 [symbolic = %T.as_type.loc13_60.1 (constants.%T.as_type.e84)]
// CHECK:STDOUT:   %.loc13_60.2: Core.Form = init_form %T.as_type.loc13_60.1 [symbolic = %.loc13_60.2 (constants.%.17e)]
// CHECK:STDOUT:   %pattern_type.loc13_60: type = pattern_type %T.as_type.loc13_60.1 [symbolic = %pattern_type.loc13_60 (constants.%pattern_type.bbf)]
// CHECK:STDOUT:   %return.param_patt.loc13_60.2: @First.%pattern_type.loc13_60 (%pattern_type.bbf) = out_param_pattern [symbolic = %return.param_patt.loc13_60.2 (constants.%return.param_patt.77d)]
// CHECK:STDOUT:   %return.patt.loc13_57.2: @First.%pattern_type.loc13_60 (%pattern_type.bbf) = return_slot_pattern %return.param_patt.loc13_60.2, %T.as_type.loc13_60.1 [symbolic = %return.patt.loc13_57.2 (constants.%return.patt.3ce)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc13_40: <witness> = require_complete_type %Slice.loc13_54.1 [symbolic = %require_complete.loc13_40 (constants.%require_complete.e00)]
// CHECK:STDOUT:   %require_complete.loc13_57: <witness> = require_complete_type %T.as_type.loc13_60.1 [symbolic = %require_complete.loc13_57 (constants.%require_complete.5d5)]
// CHECK:STDOUT:   %IndirectIndexWith.impl_witness: <witness> = impl_witness imports.%IndirectIndexWith.impl_witness_table, @Slice.as.IndirectIndexWith.impl(%T.loc13_11.1) [symbolic = %IndirectIndexWith.impl_witness (constants.%IndirectIndexWith.impl_witness)]
// CHECK:STDOUT:   %IndirectIndexWith.facet: %IndirectIndexWith.type.da4 = facet_value %Slice.loc13_54.1, (%IndirectIndexWith.impl_witness) [symbolic = %IndirectIndexWith.facet (constants.%IndirectIndexWith.facet.aa9)]
// CHECK:STDOUT:   %IndirectIndexWith.WithSelf.Ref.type: type = fn_type @IndirectIndexWith.WithSelf.Ref, @IndirectIndexWith.WithSelf(constants.%i64, %IndirectIndexWith.facet) [symbolic = %IndirectIndexWith.WithSelf.Ref.type (constants.%IndirectIndexWith.WithSelf.Ref.type.6ea)]
// CHECK:STDOUT:   %.loc14_13.2: type = fn_type_with_self_type %IndirectIndexWith.WithSelf.Ref.type, %IndirectIndexWith.facet [symbolic = %.loc14_13.2 (constants.%.db5)]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.type: type = fn_type @Slice.as.IndirectIndexWith.impl.Ref, @Slice.as.IndirectIndexWith.impl(%T.loc13_11.1) [symbolic = %Slice.as.IndirectIndexWith.impl.Ref.type (constants.%Slice.as.IndirectIndexWith.impl.Ref.type)]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref: @First.%Slice.as.IndirectIndexWith.impl.Ref.type (%Slice.as.IndirectIndexWith.impl.Ref.type) = struct_value () [symbolic = %Slice.as.IndirectIndexWith.impl.Ref (constants.%Slice.as.IndirectIndexWith.impl.Ref)]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.specific_fn: <specific function> = specific_function %Slice.as.IndirectIndexWith.impl.Ref, @Slice.as.IndirectIndexWith.impl.Ref(%T.loc13_11.1) [symbolic = %Slice.as.IndirectIndexWith.impl.Ref.specific_fn (constants.%Slice.as.IndirectIndexWith.impl.Ref.specific_fn)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc13_11.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.041)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %T.as_type.loc13_60.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet.b67)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.ef7)]
// CHECK:STDOUT:   %.loc14_13.3: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc14_13.3 (constants.%.a93)]
// CHECK:STDOUT:   %impl.elem0.loc14_13.2: @First.%.loc14_13.3 (%.a93) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc14_13.2 (constants.%impl.elem0.687)]
// CHECK:STDOUT:   %specific_impl_fn.loc14_13.2: <specific function> = specific_impl_function %impl.elem0.loc14_13.2, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc14_13.2 (constants.%specific_impl_fn.d98)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%s.param: @First.%Slice.loc13_54.1 (%Slice)) -> out %return.param: @First.%T.as_type.loc13_60.1 (%T.as_type.e84) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %s.ref: @First.%Slice.loc13_54.1 (%Slice) = name_ref s, %s
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc14_12: %.752 = impl_witness_access constants.%ImplicitAs.impl_witness.402, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf]
// CHECK:STDOUT:     %bound_method.loc14_12.1: <bound method> = bound_method %int_0, %impl.elem0.loc14_12 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.97f]
// CHECK:STDOUT:     %specific_fn.loc14_12: <specific function> = specific_function %impl.elem0.loc14_12, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc14_12.2: <bound method> = bound_method %int_0, %specific_fn.loc14_12 [concrete = constants.%bound_method.3a4]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i64 = call %bound_method.loc14_12.2(%int_0) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:     %.loc14_12.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.b72]
// CHECK:STDOUT:     %.loc14_12.2: %i64 = converted %int_0, %.loc14_12.1 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:     %impl.elem1.loc14: @First.%.loc14_13.2 (%.db5) = impl_witness_access constants.%IndirectIndexWith.impl_witness, element1 [symbolic = %Slice.as.IndirectIndexWith.impl.Ref (constants.%Slice.as.IndirectIndexWith.impl.Ref)]
// CHECK:STDOUT:     %bound_method.loc14_13.1: <bound method> = bound_method %s.ref, %impl.elem1.loc14
// CHECK:STDOUT:     %specific_fn.loc14_13: <specific function> = specific_function %impl.elem1.loc14, @Slice.as.IndirectIndexWith.impl.Ref(constants.%T.ee8) [symbolic = %Slice.as.IndirectIndexWith.impl.Ref.specific_fn (constants.%Slice.as.IndirectIndexWith.impl.Ref.specific_fn)]
// CHECK:STDOUT:     %bound_method.loc14_13.2: <bound method> = bound_method %s.ref, %specific_fn.loc14_13
// CHECK:STDOUT:     %Slice.as.IndirectIndexWith.impl.Ref.call: ref @First.%T.as_type.loc13_60.1 (%T.as_type.e84) = call %bound_method.loc14_13.2(%s.ref, %.loc14_12.2)
// CHECK:STDOUT:     %.loc14_13.1: @First.%T.as_type.loc13_60.1 (%T.as_type.e84) = acquire_value %Slice.as.IndirectIndexWith.impl.Ref.call
// CHECK:STDOUT:     %impl.elem0.loc14_13.1: @First.%.loc14_13.3 (%.a93) = impl_witness_access constants.%Copy.lookup_impl_witness.041, element0 [symbolic = %impl.elem0.loc14_13.2 (constants.%impl.elem0.687)]
// CHECK:STDOUT:     %bound_method.loc14_13.3: <bound method> = bound_method %.loc14_13.1, %impl.elem0.loc14_13.1
// CHECK:STDOUT:     %specific_impl_fn.loc14_13.1: <specific function> = specific_impl_function %impl.elem0.loc14_13.1, @Copy.WithSelf.Op(constants.%Copy.facet.b67) [symbolic = %specific_impl_fn.loc14_13.2 (constants.%specific_impl_fn.d98)]
// CHECK:STDOUT:     %bound_method.loc14_13.4: <bound method> = bound_method %.loc14_13.1, %specific_impl_fn.loc14_13.1
// CHECK:STDOUT:     %.loc13_60.1: ref @First.%T.as_type.loc13_60.1 (%T.as_type.e84) = splice_block %return.param {}
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @First.%T.as_type.loc13_60.1 (%T.as_type.e84) to %.loc13_60.1 = call %bound_method.loc14_13.4(%.loc14_13.1)
// CHECK:STDOUT:     return %Copy.WithSelf.Op.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @First(constants.%T.ee8) {
// CHECK:STDOUT:   %T.patt.loc13_11.2 => constants.%T.patt.d65
// CHECK:STDOUT:   %T.loc13_11.1 => constants.%T.ee8
// CHECK:STDOUT:   %Slice.loc13_54.1 => constants.%Slice
// CHECK:STDOUT:   %pattern_type.loc13_40 => constants.%pattern_type.4fd
// CHECK:STDOUT:   %s.param_patt.loc13_40.2 => constants.%s.param_patt
// CHECK:STDOUT:   %s.patt.loc13_40.2 => constants.%s.patt
// CHECK:STDOUT:   %T.as_type.loc13_60.1 => constants.%T.as_type.e84
// CHECK:STDOUT:   %.loc13_60.2 => constants.%.17e
// CHECK:STDOUT:   %pattern_type.loc13_60 => constants.%pattern_type.bbf
// CHECK:STDOUT:   %return.param_patt.loc13_60.2 => constants.%return.param_patt.77d
// CHECK:STDOUT:   %return.patt.loc13_57.2 => constants.%return.patt.3ce
// CHECK:STDOUT: }
// CHECK:STDOUT:
