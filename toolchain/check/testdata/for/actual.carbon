// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=if-present
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/for/actual.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/for/actual.carbon

// --- lib.carbon

library "lib";

class IntRange(N: Core.IntLiteral) {
  fn Make(start: Core.Int(N), end: Core.Int(N)) -> Self {
    return {.start = start, .end = end};
  }

  impl as Core.Iterate where .CursorType = Core.Int(N) and .ElementType = Core.Int(N) {
    fn NewCursor(self) -> Core.Int(N) { return self.start; }
    fn Next(self, ref cursor: Core.Int(N)) -> Core.Optional(Core.Int(N)) {
      var value: Core.Int(N) = cursor;
      if (value < self.end) {
        ++cursor;
        return Core.Optional(Core.Int(N)).Some(value);
      } else {
        return Core.Optional(Core.Int(N)).None();
      }
    }
  }

  private var start: Core.Int(N);
  private var end: Core.Int(N);
}

fn Range(end: i32) -> IntRange(32) {
  return IntRange(32).Make(0, end);
}

// --- generic_array_bound.carbon

library "[[@TEST_NAME]]";

// The impl of `Core.Iterate` for `array(T, N)` is `final`, so a body generic
// over `N` gets `i32` as the element type.
fn Sum[N: Core.IntLiteral](values: array(i32, N)) -> i32 {
  var sum: i32 = 0;
  for (value: i32 in values) { sum += value; }
  return sum;
}

// --- fail_impl_for_array_of_copyable.carbon

library "[[@TEST_NAME]]";

// The `final` impl of `Core.Iterate` for `array(T, N)` covers every array of
// a copyable type, so an `impl` for one of them is never used.
class W {
  var v: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.v = self.v}; } }
}

// CHECK:STDERR:        ╭─┤ fail_impl_for_array_of_copyable.carbon:[[@LINE+13]]:1
// CHECK:STDERR: ->     │ impl array(W, 2) as Core.Iterate where .ElementType = i32 and .CursorType ...
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                         ┗━━┫ error: `impl` will never be used
// CHECK:STDERR:        ·                                            ┃        [ImplFinalOverlapsNonFinal]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/iterate.carbon
// CHECK:STDERR:        │ final impl forall [T: Copy & Destroy, N: IntLiteral]
// CHECK:STDERR:        · ────────────────────┬───────────────────────────────
// CHECK:STDERR:        ·                     ╰──┤ `final impl` declared here would always be used instead
// CHECK:STDERR:        ·                        │ [ImplFinalOverlapsNonFinalNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl array(W, 2) as Core.Iterate where .ElementType = i32 and .CursorType = i32 {
  fn NewCursor(unused self) -> i32 { return 0; }
  fn Next(unused self, unused ref cursor: i32) -> Core.Optional(i32) {
    return Core.Optional(i32).None();
  }
}

// --- impl_for_array_of_uncopyable.carbon

library "[[@TEST_NAME]]";

// An array of a type that isn't copyable isn't covered by the `final` impl,
// so a library can implement `Core.Iterate` for it.
class NC {
  var v: i32;
}

impl array(NC, 2) as Core.Iterate where .ElementType = i32 and .CursorType = i32 {
  fn NewCursor(unused self) -> i32 { return 0; }
  fn Next(unused self, unused ref cursor: i32) -> Core.Optional(i32) {
    return Core.Optional(i32).None();
  }
}

fn Use(a: array(NC, 2)) {
  for (unused x: i32 in a) {}
}

// --- trivial.carbon

import library "lib";

fn Read(generic y: Core.IntLiteral) {
  var unused x: IntRange(32) = Range(y);
}


// CHECK:STDOUT: --- lib.carbon = $lib
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %N.patt.aa5: %pattern_type.dc0 = symbolic_binding_pattern N, 0 [symbolic]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %IntRange.type: type = parameterized_class_name_type @IntRange [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %IntRange.generic: %IntRange.type = struct_value () [concrete]
// CHECK:STDOUT:   %IntRange.0bb: type = class_type @IntRange, @IntRange(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N.fe9) [symbolic]
// CHECK:STDOUT:   %pattern_type.5515d5.1: type = pattern_type %Int.d4bbe0.1 [symbolic]
// CHECK:STDOUT:   %start.param_patt.b10: %pattern_type.5515d5.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %start.patt.2ad: %pattern_type.5515d5.1 = wrapper_binding_pattern start, %start.param_patt.b10 [symbolic]
// CHECK:STDOUT:   %end.param_patt.dde: %pattern_type.5515d5.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %end.patt.962: %pattern_type.5515d5.1 = wrapper_binding_pattern end, %end.param_patt.dde [symbolic]
// CHECK:STDOUT:   %.147: Core.Form = init_form %IntRange.0bb [symbolic]
// CHECK:STDOUT:   %pattern_type.711: type = pattern_type %IntRange.0bb [symbolic]
// CHECK:STDOUT:   %return.param_patt.53d: %pattern_type.711 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.195: %pattern_type.711 = return_slot_pattern %return.param_patt.53d, %IntRange.0bb [symbolic]
// CHECK:STDOUT:   %IntRange.Make.type.120: type = fn_type @IntRange.Make, @IntRange(%N.fe9) [symbolic]
// CHECK:STDOUT:   %IntRange.Make.646: %IntRange.Make.type.120 = struct_value () [symbolic]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.918: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Some.type.89e: type = fn_type @Optional.Some, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.Some.167: %Optional.Some.type.89e = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.None.type.1de: type = fn_type @Optional.None, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.None.879: %Optional.None.type.1de = struct_value () [symbolic]
// CHECK:STDOUT:   %.Self.frozen.8b5: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %.Self.frozen.as_type: type = facet_access_type %.Self.frozen.8b5 [symbolic_self]
// CHECK:STDOUT:   %Iterate.assoc_type: type = assoc_entity_type @Iterate [concrete]
// CHECK:STDOUT:   %assoc1.6e1: %Iterate.assoc_type = assoc_entity element1, imports.%Core.CursorType [concrete]
// CHECK:STDOUT:   %rewrite.elem1.17b: %Destroy.type = rewrite_target %.Self.frozen.8b5, @Iterate, element1 [symbolic_self]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.f5e: <witness> = lookup_impl_witness %Int.d4bbe0.1, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.79f: <witness> = lookup_impl_witness %Int.d4bbe0.1, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.b82: %Destroy.type = facet_value %Int.d4bbe0.1, (%SubobjectDestroy.lookup_impl_witness.f5e, %DestroyImpl.lookup_impl_witness.79f) [symbolic]
// CHECK:STDOUT:   %assoc0.5fe: %Iterate.assoc_type = assoc_entity element0, imports.%Core.ElementType [concrete]
// CHECK:STDOUT:   %rewrite.elem0.0c5: %facet_type.130 = rewrite_target %.Self.frozen.8b5, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %require_complete.d0a0eb.1: <witness> = require_complete_type %Int.d4bbe0.1 [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %return.param_patt.a51197.1: %pattern_type.5515d5.1 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %.c504e9.1: Core.Form = init_form %Int.d4bbe0.1 [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.923: <witness> = lookup_impl_witness %Int.d4bbe0.1, @Copy [symbolic]
// CHECK:STDOUT:   %facet_value: %facet_type.130 = facet_value %Int.d4bbe0.1, (%SubobjectDestroy.lookup_impl_witness.f5e, %DestroyImpl.lookup_impl_witness.79f, %Copy.lookup_impl_witness.923) [symbolic]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem1.cc0: %Destroy.type = rewrite_target %.Self.d18, @Iterate, element1 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %Iterate_where.type.5c9: type = facet_type <@Iterate where %rewrite.elem1.cc0 = %Destroy.facet.b82 and %rewrite.elem0.c26 = %facet_value> [symbolic]
// CHECK:STDOUT:   %.712: <witness> = impl_self_witness %IntRange.0bb, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.impl_witness.f4c: <witness> = impl_witness @IntRange.as.Iterate.impl.%Iterate.impl_witness_table, @IntRange.as.Iterate.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %self.param_patt.b7f: %pattern_type.711 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.835f4: %pattern_type.711 = wrapper_binding_pattern self, %self.param_patt.b7f [symbolic]
// CHECK:STDOUT:   %return.patt.740: %pattern_type.5515d5.1 = return_slot_pattern %return.param_patt.a51197.1, %Int.d4bbe0.1 [symbolic]
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.NewCursor.type: type = fn_type @IntRange.as.Iterate.impl.NewCursor, @IntRange.as.Iterate.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.NewCursor: %IntRange.as.Iterate.impl.NewCursor.type = struct_value () [symbolic]
// CHECK:STDOUT:   %cursor.param_patt.a08: %pattern_type.5515d5.1 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %cursor.patt.019: %pattern_type.5515d5.1 = wrapper_binding_pattern cursor, %cursor.param_patt.a08 [symbolic]
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness.391: <witness> = lookup_impl_witness %Int.d4bbe0.1, @OptionalStorage [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.dc3: %OptionalStorage.type = facet_value %Int.d4bbe0.1, (%OptionalStorage.lookup_impl_witness.391) [symbolic]
// CHECK:STDOUT:   %Optional.817: type = class_type @Optional, @Optional(%OptionalStorage.facet.dc3) [symbolic]
// CHECK:STDOUT:   %.26b: Core.Form = init_form %Optional.817 [symbolic]
// CHECK:STDOUT:   %pattern_type.cd2: type = pattern_type %Optional.817 [symbolic]
// CHECK:STDOUT:   %return.param_patt.42e: %pattern_type.cd2 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.1c6: %pattern_type.cd2 = return_slot_pattern %return.param_patt.42e, %Optional.817 [symbolic]
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.Next.type: type = fn_type @IntRange.as.Iterate.impl.Next, @IntRange.as.Iterate.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.Next: %IntRange.as.Iterate.impl.Next.type = struct_value () [symbolic]
// CHECK:STDOUT:   %IntRange.elem.945: type = unbound_element_type %IntRange.0bb, %Int.d4bbe0.1 [symbolic]
// CHECK:STDOUT:   %struct_type.start.end.fc0: type = struct_type {.start: %Int.d4bbe0.1, .end: %Int.d4bbe0.1} [symbolic]
// CHECK:STDOUT:   %complete_type.ae3: <witness> = complete_type_witness %struct_type.start.end.fc0 [symbolic]
// CHECK:STDOUT:   %require_complete.cca: <witness> = require_complete_type %IntRange.0bb [symbolic]
// CHECK:STDOUT:   %Copy.facet.95c: %Copy.type = facet_value %Int.d4bbe0.1, (%Copy.lookup_impl_witness.923) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7a4: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.95c) [symbolic]
// CHECK:STDOUT:   %.9f4: type = fn_type_with_self_type %Copy.WithSelf.Op.type.7a4, %Copy.facet.95c [symbolic]
// CHECK:STDOUT:   %impl.elem0.629: %.9f4 = impl_witness_access %Copy.lookup_impl_witness.923, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.8f6: <specific function> = specific_impl_function %impl.elem0.629, @Copy.WithSelf.Op(%Copy.facet.95c) [symbolic]
// CHECK:STDOUT:   %Optional.None.type.eef: type = fn_type @Optional.None, @Optional(%OptionalStorage.facet.dc3) [symbolic]
// CHECK:STDOUT:   %Optional.None.917: %Optional.None.type.eef = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.Some.type.542: type = fn_type @Optional.Some, @Optional(%OptionalStorage.facet.dc3) [symbolic]
// CHECK:STDOUT:   %Optional.Some.574: %Optional.Some.type.542 = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.593: <witness> = require_complete_type %Optional.817 [symbolic]
// CHECK:STDOUT:   %value.patt.f0c: %pattern_type.5515d5.1 = ref_binding_pattern value [symbolic]
// CHECK:STDOUT:   %value.var_patt: %pattern_type.5515d5.1 = var_pattern %value.patt.f0c [symbolic]
// CHECK:STDOUT:   %OrderedWith.type.ad8: type = generic_interface_type @OrderedWith [concrete]
// CHECK:STDOUT:   %OrderedWith.generic: %OrderedWith.type.ad8 = struct_value () [concrete]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %OrderedWith.type.c69: type = facet_type <@OrderedWith, @OrderedWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.ef2: %OrderedWith.type.c69 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %OrderedWith.assoc_type.06a: type = assoc_entity_type @OrderedWith, @OrderedWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc0.18f: %OrderedWith.assoc_type.06a = assoc_entity element0, imports.%Core.Less.9c1 [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.419: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%Other, %Self.ef2) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.08c: %OrderedWith.WithSelf.Less.type.419 = struct_value () [symbolic]
// CHECK:STDOUT:   %OrderedWith.type.f73: type = facet_type <@OrderedWith, @OrderedWith(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %OrderedWith.assoc_type.e39: type = assoc_entity_type @OrderedWith, @OrderedWith(%Int.d4bbe0.1) [symbolic]
// CHECK:STDOUT:   %assoc0.a3f: %OrderedWith.assoc_type.e39 = assoc_entity element0, imports.%Core.Less.9c1 [symbolic]
// CHECK:STDOUT:   %require_complete.899: <witness> = require_complete_type %OrderedWith.type.f73 [symbolic]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.type.5a5: type = fn_type @Int.as.OrderedWith.impl.Less.1, @Int.as.OrderedWith.impl.e5c(%N.fe9, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.24b: %Int.as.OrderedWith.impl.Less.type.5a5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.fde: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.bca, @Int.as.OrderedWith.impl.e5c(%N.fe9, %N.fe9) [symbolic]
// CHECK:STDOUT:   %OrderedWith.facet.4e6: %OrderedWith.type.f73 = facet_value %Int.d4bbe0.1, (%OrderedWith.impl_witness.fde) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.235: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%Int.d4bbe0.1, %OrderedWith.facet.4e6) [symbolic]
// CHECK:STDOUT:   %.09f: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.235, %OrderedWith.facet.4e6 [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.type.278: type = fn_type @Int.as.OrderedWith.impl.Less.1, @Int.as.OrderedWith.impl.e5c(%N.fe9, %N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.27a: %Int.as.OrderedWith.impl.Less.type.278 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.specific_fn.43a: <specific function> = specific_function %Int.as.OrderedWith.impl.Less.27a, @Int.as.OrderedWith.impl.Less.1(%N.fe9, %N.fe9) [symbolic]
// CHECK:STDOUT:   %Inc.type: type = facet_type <@Inc> [concrete]
// CHECK:STDOUT:   %Inc.lookup_impl_witness: <witness> = lookup_impl_witness %Int.d4bbe0.1, @Inc [symbolic]
// CHECK:STDOUT:   %Inc.facet: %Inc.type = facet_value %Int.d4bbe0.1, (%Inc.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %Inc.WithSelf.Op.type.bb3: type = fn_type @Inc.WithSelf.Op, @Inc.WithSelf(%Inc.facet) [symbolic]
// CHECK:STDOUT:   %.55a: type = fn_type_with_self_type %Inc.WithSelf.Op.type.bb3, %Inc.facet [symbolic]
// CHECK:STDOUT:   %impl.elem0.d53: %.55a = impl_witness_access %Inc.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.806: <specific function> = specific_impl_function %impl.elem0.d53, @Inc.WithSelf.Op(%Inc.facet) [symbolic]
// CHECK:STDOUT:   %Optional.Some.specific_fn.50f: <specific function> = specific_function %Optional.Some.574, @Optional.Some(%OptionalStorage.facet.dc3) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.3df: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.b82) [symbolic]
// CHECK:STDOUT:   %Optional.None.specific_fn.62c: <specific function> = specific_function %Optional.None.917, @Optional.None(%OptionalStorage.facet.dc3) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %end.param_patt.4c3: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %end.patt.9b2: %pattern_type.d94 = wrapper_binding_pattern end, %end.param_patt.4c3 [concrete]
// CHECK:STDOUT:   %IntRange.773: type = class_type @IntRange, @IntRange(%int_32) [concrete]
// CHECK:STDOUT:   %.bef: Core.Form = init_form %IntRange.773 [concrete]
// CHECK:STDOUT:   %pattern_type.9c3: type = pattern_type %IntRange.773 [concrete]
// CHECK:STDOUT:   %return.param_patt.82a: %pattern_type.9c3 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.9e6: %pattern_type.9c3 = return_slot_pattern %return.param_patt.82a, %IntRange.773 [concrete]
// CHECK:STDOUT:   %Range.type: type = fn_type @Range [concrete]
// CHECK:STDOUT:   %Range: %Range.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %IntRange.Make.type.3ab: type = fn_type @IntRange.Make, @IntRange(%int_32) [concrete]
// CHECK:STDOUT:   %IntRange.Make.582: %IntRange.Make.type.3ab = struct_value () [concrete]
// CHECK:STDOUT:   %IntRange.elem.85f: type = unbound_element_type %IntRange.773, %i32 [concrete]
// CHECK:STDOUT:   %struct_type.start.end.7e8: type = struct_type {.start: %i32, .end: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.a5c: <witness> = complete_type_witness %struct_type.start.end.7e8 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %start.param_patt.2c9: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %start.patt.57a: %pattern_type.d94 = wrapper_binding_pattern start, %start.param_patt.2c9 [concrete]
// CHECK:STDOUT:   %IntRange.Make.specific_fn: <specific function> = specific_function %IntRange.Make.582, @IntRange.Make(%int_32) [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ef6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.79d: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c66: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.0fb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c66, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.ec0, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .IntLiteral = %Core.IntLiteral
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Iterate = %Core.Iterate
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .Copy = %Core.Copy.e5d
// CHECK:STDOUT:     .OrderedWith = %Core.OrderedWith
// CHECK:STDOUT:     .Inc = %Core.Inc
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.IntLiteral: type = import_ref Core//prelude/types/int_literal, IntLiteral, loaded [concrete = Core.IntLiteral]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Iterate: type = import_ref Core//prelude/iterate, Iterate, loaded [concrete = constants.%Iterate.type]
// CHECK:STDOUT:   %Core.import_ref.480: %Iterate.assoc_type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc0.5fe]
// CHECK:STDOUT:   %Core.import_ref.2a8: %Iterate.assoc_type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc1.6e1]
// CHECK:STDOUT:   %Core.ElementType: %facet_type.130 = import_ref Core//prelude/iterate, ElementType, loaded [concrete = %ElementType]
// CHECK:STDOUT:   %Core.CursorType: %Destroy.type = import_ref Core//prelude/iterate, CursorType, loaded [concrete = %CursorType]
// CHECK:STDOUT:   %Core.import_ref.e69: @Optional.%Optional.None.type (%Optional.None.type.1de) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.None (constants.%Optional.None.879)]
// CHECK:STDOUT:   %Core.import_ref.486: @Optional.%Optional.Some.type (%Optional.Some.type.89e) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Some (constants.%Optional.Some.167)]
// CHECK:STDOUT:   %CursorType: %Destroy.type = assoc_const_decl @CursorType [concrete] {}
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %ElementType: %facet_type.130 = assoc_const_decl @ElementType [concrete] {}
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.Copy.e5d: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.OrderedWith: %OrderedWith.type.ad8 = import_ref Core//prelude/operators/comparison, OrderedWith, loaded [concrete = constants.%OrderedWith.generic]
// CHECK:STDOUT:   %Core.import_ref.a90: @OrderedWith.WithSelf.%OrderedWith.assoc_type (%OrderedWith.assoc_type.06a) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @OrderedWith.WithSelf.%assoc0 (constants.%assoc0.18f)]
// CHECK:STDOUT:   %Core.Less.9c1: @OrderedWith.WithSelf.%OrderedWith.WithSelf.Less.type (%OrderedWith.WithSelf.Less.type.419) = import_ref Core//prelude/operators/comparison, Less, loaded [symbolic = @OrderedWith.WithSelf.%OrderedWith.WithSelf.Less (constants.%OrderedWith.WithSelf.Less.08c)]
// CHECK:STDOUT:   %Core.import_ref.792: @Int.as.OrderedWith.impl.e5c.%Int.as.OrderedWith.impl.Less.type (%Int.as.OrderedWith.impl.Less.type.5a5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.e5c.%Int.as.OrderedWith.impl.Less (constants.%Int.as.OrderedWith.impl.Less.24b)]
// CHECK:STDOUT:   %Core.import_ref.603 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.68d = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.98be = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.bca = impl_witness_table (%Core.import_ref.792, %Core.import_ref.603, %Core.import_ref.68d, %Core.import_ref.98be), @Int.as.OrderedWith.impl.e5c [concrete]
// CHECK:STDOUT:   %Core.Inc: type = import_ref Core//prelude/operators/arithmetic, Inc, loaded [concrete = constants.%Inc.type]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .IntRange = %IntRange.decl
// CHECK:STDOUT:     .Range = %Range.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %IntRange.decl: %IntRange.type = class_decl @IntRange [concrete = constants.%IntRange.generic] {
// CHECK:STDOUT:     %N.patt.loc4_17.1: %pattern_type.dc0 = symbolic_binding_pattern N, 0 [symbolic = %N.patt.loc4_17.2 (constants.%N.patt.aa5)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc4: type = splice_block %IntLiteral.ref [concrete = Core.IntLiteral] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %Core.ref.loc4: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %IntLiteral.ref: type = name_ref IntLiteral, imports.%Core.IntLiteral [concrete = Core.IntLiteral]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %N.loc4_17.2: Core.IntLiteral = symbolic_binding N, 0 [symbolic = %N.loc4_17.1 (constants.%N.fe9)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Range.decl: %Range.type = fn_decl @Range [concrete = constants.%Range] {
// CHECK:STDOUT:     %end.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%end.param_patt.4c3]
// CHECK:STDOUT:     %end.patt: %pattern_type.d94 = wrapper_binding_pattern end, %end.param_patt [concrete = constants.%end.patt.9b2]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.9c3 = out_param_pattern [concrete = constants.%return.param_patt.82a]
// CHECK:STDOUT:     %return.patt: %pattern_type.9c3 = return_slot_pattern %return.param_patt, %IntRange.loc26 [concrete = constants.%return.patt.9e6]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %IntRange.ref.loc26: %IntRange.type = name_ref IntRange, file.%IntRange.decl [concrete = constants.%IntRange.generic]
// CHECK:STDOUT:     %int_32.loc26: Core.IntLiteral = int_value 32 [concrete = constants.%int_32]
// CHECK:STDOUT:     %IntRange.loc26: type = class_type @IntRange, @IntRange(constants.%int_32) [concrete = constants.%IntRange.773]
// CHECK:STDOUT:     %.loc26_34.2: Core.Form = init_form %IntRange.loc26 [concrete = constants.%.bef]
// CHECK:STDOUT:     %end.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %end: %i32 = wrapper_binding end, %end.param
// CHECK:STDOUT:     %return.param: ref %IntRange.773 = out_param call_param1
// CHECK:STDOUT:     %return: ref %IntRange.773 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic impl @IntRange.as.Iterate.impl(@IntRange.%N.loc4_17.2: Core.IntLiteral) {
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:   %IntRange: type = class_type @IntRange, @IntRange(%N) [symbolic = %IntRange (constants.%IntRange.0bb)]
// CHECK:STDOUT:   %Int.loc9_54.1: type = class_type @Int, @Int(%N) [symbolic = %Int.loc9_54.1 (constants.%Int.d4bbe0.1)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %Int.loc9_54.1, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.f5e)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %Int.loc9_54.1, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.79f)]
// CHECK:STDOUT:   %Destroy.facet.loc9_54.1: %Destroy.type = facet_value %Int.loc9_54.1, (%SubobjectDestroy.lookup_impl_witness, %DestroyImpl.lookup_impl_witness) [symbolic = %Destroy.facet.loc9_54.1 (constants.%Destroy.facet.b82)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %Int.loc9_54.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.923)]
// CHECK:STDOUT:   %facet_value.loc9_85.1: %facet_type.130 = facet_value %Int.loc9_54.1, (%SubobjectDestroy.lookup_impl_witness, %DestroyImpl.lookup_impl_witness, %Copy.lookup_impl_witness) [symbolic = %facet_value.loc9_85.1 (constants.%facet_value)]
// CHECK:STDOUT:   %Iterate_where.type: type = facet_type <@Iterate where constants.%rewrite.elem1.cc0 = %Destroy.facet.loc9_54.1 and constants.%rewrite.elem0.c26 = %facet_value.loc9_85.1> [symbolic = %Iterate_where.type (constants.%Iterate_where.type.5c9)]
// CHECK:STDOUT:   %.loc9_87: <witness> = impl_self_witness %IntRange, @Iterate [symbolic = %.loc9_87 (constants.%.712)]
// CHECK:STDOUT:   %Iterate.impl_witness.loc9_87.2: <witness> = impl_witness %Iterate.impl_witness_table, @IntRange.as.Iterate.impl(%N) [symbolic = %Iterate.impl_witness.loc9_87.2 (constants.%Iterate.impl_witness.f4c)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.NewCursor.type: type = fn_type @IntRange.as.Iterate.impl.NewCursor, @IntRange.as.Iterate.impl(%N) [symbolic = %IntRange.as.Iterate.impl.NewCursor.type (constants.%IntRange.as.Iterate.impl.NewCursor.type)]
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.NewCursor: @IntRange.as.Iterate.impl.%IntRange.as.Iterate.impl.NewCursor.type (%IntRange.as.Iterate.impl.NewCursor.type) = struct_value () [symbolic = %IntRange.as.Iterate.impl.NewCursor (constants.%IntRange.as.Iterate.impl.NewCursor)]
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.Next.type: type = fn_type @IntRange.as.Iterate.impl.Next, @IntRange.as.Iterate.impl(%N) [symbolic = %IntRange.as.Iterate.impl.Next.type (constants.%IntRange.as.Iterate.impl.Next.type)]
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.Next: @IntRange.as.Iterate.impl.%IntRange.as.Iterate.impl.Next.type (%IntRange.as.Iterate.impl.Next.type) = struct_value () [symbolic = %IntRange.as.Iterate.impl.Next (constants.%IntRange.as.Iterate.impl.Next)]
// CHECK:STDOUT:
// CHECK:STDOUT:   impl: %Self.ref as %Iterate.ref {
// CHECK:STDOUT:     %IntRange.as.Iterate.impl.NewCursor.decl: @IntRange.as.Iterate.impl.%IntRange.as.Iterate.impl.NewCursor.type (%IntRange.as.Iterate.impl.NewCursor.type) = fn_decl @IntRange.as.Iterate.impl.NewCursor [symbolic = @IntRange.as.Iterate.impl.%IntRange.as.Iterate.impl.NewCursor (constants.%IntRange.as.Iterate.impl.NewCursor)] {
// CHECK:STDOUT:       %self.param_patt.loc10_18.1: @IntRange.as.Iterate.impl.NewCursor.%pattern_type.loc10_18 (%pattern_type.711) = value_param_pattern [symbolic = %self.param_patt.loc10_18.2 (constants.%self.param_patt.b7f)]
// CHECK:STDOUT:       %self.patt.loc10_18.1: @IntRange.as.Iterate.impl.NewCursor.%pattern_type.loc10_18 (%pattern_type.711) = wrapper_binding_pattern self, %self.param_patt.loc10_18.1 [symbolic = %self.patt.loc10_18.2 (constants.%self.patt.835f4)]
// CHECK:STDOUT:       %return.param_patt.loc10_37.1: @IntRange.as.Iterate.impl.NewCursor.%pattern_type.loc10_37 (%pattern_type.5515d5.1) = out_param_pattern [symbolic = %return.param_patt.loc10_37.2 (constants.%return.param_patt.a51197.1)]
// CHECK:STDOUT:       %return.patt.loc10_24.1: @IntRange.as.Iterate.impl.NewCursor.%pattern_type.loc10_37 (%pattern_type.5515d5.1) = return_slot_pattern %return.param_patt.loc10_37.1, %Int.loc10_37.2 [symbolic = %return.patt.loc10_24.2 (constants.%return.patt.740)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Int.ref: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:       %.loc10_36: Core.IntLiteral = specific_constant @IntRange.%N.loc4_17.2, @IntRange(constants.%N.fe9) [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:       %N.ref: Core.IntLiteral = name_ref N, %.loc10_36 [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:       %Int.loc10_37.2: type = class_type @Int, @Int(constants.%N.fe9) [symbolic = %Int.loc10_37.1 (constants.%Int.d4bbe0.1)]
// CHECK:STDOUT:       %.loc10_37.2: Core.Form = init_form %Int.loc10_37.2 [symbolic = %.loc10_37.1 (constants.%.c504e9.1)]
// CHECK:STDOUT:       %self.param: @IntRange.as.Iterate.impl.NewCursor.%IntRange (%IntRange.0bb) = value_param call_param0
// CHECK:STDOUT:       %.loc10_18.1: type = splice_block %Self.ref [symbolic = %IntRange (constants.%IntRange.0bb)] {
// CHECK:STDOUT:         %.loc10_18.2: type = specific_constant constants.%IntRange.0bb, @IntRange(constants.%N.fe9) [symbolic = %IntRange (constants.%IntRange.0bb)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc10_18.2 [symbolic = %IntRange (constants.%IntRange.0bb)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @IntRange.as.Iterate.impl.NewCursor.%IntRange (%IntRange.0bb) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %return.param: ref @IntRange.as.Iterate.impl.NewCursor.%Int.loc10_37.1 (%Int.d4bbe0.1) = out_param call_param1
// CHECK:STDOUT:       %return: ref @IntRange.as.Iterate.impl.NewCursor.%Int.loc10_37.1 (%Int.d4bbe0.1) = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %IntRange.as.Iterate.impl.Next.decl: @IntRange.as.Iterate.impl.%IntRange.as.Iterate.impl.Next.type (%IntRange.as.Iterate.impl.Next.type) = fn_decl @IntRange.as.Iterate.impl.Next [symbolic = @IntRange.as.Iterate.impl.%IntRange.as.Iterate.impl.Next (constants.%IntRange.as.Iterate.impl.Next)] {
// CHECK:STDOUT:       %self.param_patt.loc11_13.1: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_13 (%pattern_type.711) = value_param_pattern [symbolic = %self.param_patt.loc11_13.2 (constants.%self.param_patt.b7f)]
// CHECK:STDOUT:       %self.patt.loc11_13.1: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_13 (%pattern_type.711) = wrapper_binding_pattern self, %self.param_patt.loc11_13.1 [symbolic = %self.patt.loc11_13.2 (constants.%self.patt.835f4)]
// CHECK:STDOUT:       %cursor.param_patt.loc11_29.1: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_29 (%pattern_type.5515d5.1) = ref_param_pattern [symbolic = %cursor.param_patt.loc11_29.2 (constants.%cursor.param_patt.a08)]
// CHECK:STDOUT:       %cursor.patt.loc11_29.1: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_29 (%pattern_type.5515d5.1) = wrapper_binding_pattern cursor, %cursor.param_patt.loc11_29.1 [symbolic = %cursor.patt.loc11_29.2 (constants.%cursor.patt.019)]
// CHECK:STDOUT:       %return.param_patt.loc11_72.1: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_72 (%pattern_type.cd2) = out_param_pattern [symbolic = %return.param_patt.loc11_72.2 (constants.%return.param_patt.42e)]
// CHECK:STDOUT:       %return.patt.loc11_44.1: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_72 (%pattern_type.cd2) = return_slot_pattern %return.param_patt.loc11_72.1, %Optional.loc11_72.2 [symbolic = %return.patt.loc11_44.2 (constants.%return.patt.1c6)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %Core.ref.loc11_47: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc11: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %Core.ref.loc11_61: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Int.ref.loc11_65: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:       %.loc11_70: Core.IntLiteral = specific_constant @IntRange.%N.loc4_17.2, @IntRange(constants.%N.fe9) [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:       %N.ref.loc11_70: Core.IntLiteral = name_ref N, %.loc11_70 [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:       %Int.loc11_71: type = class_type @Int, @Int(constants.%N.fe9) [symbolic = %Int.loc11_41.1 (constants.%Int.d4bbe0.1)]
// CHECK:STDOUT:       %OptionalStorage.facet.loc11_72.2: %OptionalStorage.type = facet_value %Int.loc11_71, (constants.%OptionalStorage.lookup_impl_witness.391) [symbolic = %OptionalStorage.facet.loc11_72.1 (constants.%OptionalStorage.facet.dc3)]
// CHECK:STDOUT:       %.loc11_72.4: %OptionalStorage.type = converted %Int.loc11_71, %OptionalStorage.facet.loc11_72.2 [symbolic = %OptionalStorage.facet.loc11_72.1 (constants.%OptionalStorage.facet.dc3)]
// CHECK:STDOUT:       %Optional.loc11_72.2: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.dc3) [symbolic = %Optional.loc11_72.1 (constants.%Optional.817)]
// CHECK:STDOUT:       %.loc11_72.5: Core.Form = init_form %Optional.loc11_72.2 [symbolic = %.loc11_72.3 (constants.%.26b)]
// CHECK:STDOUT:       %self.param: @IntRange.as.Iterate.impl.Next.%IntRange (%IntRange.0bb) = value_param call_param0
// CHECK:STDOUT:       %.loc11_13.1: type = splice_block %Self.ref [symbolic = %IntRange (constants.%IntRange.0bb)] {
// CHECK:STDOUT:         %.loc11_13.2: type = specific_constant constants.%IntRange.0bb, @IntRange(constants.%N.fe9) [symbolic = %IntRange (constants.%IntRange.0bb)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc11_13.2 [symbolic = %IntRange (constants.%IntRange.0bb)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @IntRange.as.Iterate.impl.Next.%IntRange (%IntRange.0bb) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %cursor.param: ref @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.d4bbe0.1) = ref_param call_param1
// CHECK:STDOUT:       %.loc11_41: type = splice_block %Int.loc11_41.2 [symbolic = %Int.loc11_41.1 (constants.%Int.d4bbe0.1)] {
// CHECK:STDOUT:         %Core.ref.loc11_31: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:         %Int.ref.loc11_35: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:         %.loc11_40: Core.IntLiteral = specific_constant @IntRange.%N.loc4_17.2, @IntRange(constants.%N.fe9) [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:         %N.ref.loc11_40: Core.IntLiteral = name_ref N, %.loc11_40 [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:         %Int.loc11_41.2: type = class_type @Int, @Int(constants.%N.fe9) [symbolic = %Int.loc11_41.1 (constants.%Int.d4bbe0.1)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %cursor: ref @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.d4bbe0.1) = wrapper_binding cursor, %cursor.param
// CHECK:STDOUT:       %return.param: ref @IntRange.as.Iterate.impl.Next.%Optional.loc11_72.1 (%Optional.817) = out_param call_param2
// CHECK:STDOUT:       %return: ref @IntRange.as.Iterate.impl.Next.%Optional.loc11_72.1 (%Optional.817) = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Iterate.impl_witness_table = impl_witness_table (%impl_witness_assoc_constant.loc9_24.2, %impl_witness_assoc_constant.loc9_24.1, %IntRange.as.Iterate.impl.NewCursor.decl, %IntRange.as.Iterate.impl.Next.decl), @IntRange.as.Iterate.impl [concrete]
// CHECK:STDOUT:     %Iterate.impl_witness.loc9_87.1: <witness> = impl_witness %Iterate.impl_witness_table, @IntRange.as.Iterate.impl(constants.%N.fe9) [symbolic = %Iterate.impl_witness.loc9_87.2 (constants.%Iterate.impl_witness.f4c)]
// CHECK:STDOUT:     %impl_witness_assoc_constant.loc9_24.1: %Destroy.type = impl_witness_assoc_constant constants.%Destroy.facet.b82 [symbolic = %Destroy.facet.loc9_54.1 (constants.%Destroy.facet.b82)]
// CHECK:STDOUT:     %impl_witness_assoc_constant.loc9_24.2: %facet_type.130 = impl_witness_assoc_constant constants.%facet_value [symbolic = %facet_value.loc9_85.1 (constants.%facet_value)]
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .N = <poisoned>
// CHECK:STDOUT:     .NewCursor = %IntRange.as.Iterate.impl.NewCursor.decl
// CHECK:STDOUT:     .Next = %IntRange.as.Iterate.impl.Next.decl
// CHECK:STDOUT:     extend %Iterate.ref
// CHECK:STDOUT:     witness = %Iterate.impl_witness.loc9_87.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @IntRange(%N.loc4_17.2: Core.IntLiteral) {
// CHECK:STDOUT:   %N.patt.loc4_17.2: %pattern_type.dc0 = symbolic_binding_pattern N, 0 [symbolic = %N.patt.loc4_17.2 (constants.%N.patt.aa5)]
// CHECK:STDOUT:   %N.loc4_17.1: Core.IntLiteral = symbolic_binding N, 0 [symbolic = %N.loc4_17.1 (constants.%N.fe9)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %IntRange.Make.type: type = fn_type @IntRange.Make, @IntRange(%N.loc4_17.1) [symbolic = %IntRange.Make.type (constants.%IntRange.Make.type.120)]
// CHECK:STDOUT:   %IntRange.Make: @IntRange.%IntRange.Make.type (%IntRange.Make.type.120) = struct_value () [symbolic = %IntRange.Make (constants.%IntRange.Make.646)]
// CHECK:STDOUT:   %Int.loc22_32.2: type = class_type @Int, @Int(%N.loc4_17.1) [symbolic = %Int.loc22_32.2 (constants.%Int.d4bbe0.1)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Int.loc22_32.2 [symbolic = %require_complete (constants.%require_complete.d0a0eb.1)]
// CHECK:STDOUT:   %IntRange: type = class_type @IntRange, @IntRange(%N.loc4_17.1) [symbolic = %IntRange (constants.%IntRange.0bb)]
// CHECK:STDOUT:   %IntRange.elem: type = unbound_element_type %IntRange, %Int.loc22_32.2 [symbolic = %IntRange.elem (constants.%IntRange.elem.945)]
// CHECK:STDOUT:   %struct_type.start.end: type = struct_type {.start: @IntRange.%Int.loc22_32.2 (%Int.d4bbe0.1), .end: @IntRange.%Int.loc22_32.2 (%Int.d4bbe0.1)} [symbolic = %struct_type.start.end (constants.%struct_type.start.end.fc0)]
// CHECK:STDOUT:   %complete_type.loc24_1.2: <witness> = complete_type_witness %struct_type.start.end [symbolic = %complete_type.loc24_1.2 (constants.%complete_type.ae3)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %IntRange.Make.decl: @IntRange.%IntRange.Make.type (%IntRange.Make.type.120) = fn_decl @IntRange.Make [symbolic = @IntRange.%IntRange.Make (constants.%IntRange.Make.646)] {
// CHECK:STDOUT:       %start.param_patt.loc5_16.1: @IntRange.Make.%pattern_type.loc5_16 (%pattern_type.5515d5.1) = value_param_pattern [symbolic = %start.param_patt.loc5_16.2 (constants.%start.param_patt.b10)]
// CHECK:STDOUT:       %start.patt.loc5_16.1: @IntRange.Make.%pattern_type.loc5_16 (%pattern_type.5515d5.1) = wrapper_binding_pattern start, %start.param_patt.loc5_16.1 [symbolic = %start.patt.loc5_16.2 (constants.%start.patt.2ad)]
// CHECK:STDOUT:       %end.param_patt.loc5_34.1: @IntRange.Make.%pattern_type.loc5_16 (%pattern_type.5515d5.1) = value_param_pattern [symbolic = %end.param_patt.loc5_34.2 (constants.%end.param_patt.dde)]
// CHECK:STDOUT:       %end.patt.loc5_34.1: @IntRange.Make.%pattern_type.loc5_16 (%pattern_type.5515d5.1) = wrapper_binding_pattern end, %end.param_patt.loc5_34.1 [symbolic = %end.patt.loc5_34.2 (constants.%end.patt.962)]
// CHECK:STDOUT:       %return.param_patt.loc5_52.1: @IntRange.Make.%pattern_type.loc5_52 (%pattern_type.711) = out_param_pattern [symbolic = %return.param_patt.loc5_52.2 (constants.%return.param_patt.53d)]
// CHECK:STDOUT:       %return.patt.loc5_49.1: @IntRange.Make.%pattern_type.loc5_52 (%pattern_type.711) = return_slot_pattern %return.param_patt.loc5_52.1, %Self.ref [symbolic = %return.patt.loc5_49.2 (constants.%return.patt.195)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %.loc5_52.2: type = specific_constant constants.%IntRange.0bb, @IntRange(constants.%N.fe9) [symbolic = %IntRange (constants.%IntRange.0bb)]
// CHECK:STDOUT:       %Self.ref: type = name_ref Self, %.loc5_52.2 [symbolic = %IntRange (constants.%IntRange.0bb)]
// CHECK:STDOUT:       %.loc5_52.3: Core.Form = init_form %Self.ref [symbolic = %.loc5_52.1 (constants.%.147)]
// CHECK:STDOUT:       %start.param: @IntRange.Make.%Int.loc5_28.1 (%Int.d4bbe0.1) = value_param call_param0
// CHECK:STDOUT:       %.loc5_28: type = splice_block %Int.loc5_28.2 [symbolic = %Int.loc5_28.1 (constants.%Int.d4bbe0.1)] {
// CHECK:STDOUT:         %Core.ref.loc5_18: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:         %Int.ref.loc5_22: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:         %.loc5_27: Core.IntLiteral = specific_constant @IntRange.%N.loc4_17.2, @IntRange(constants.%N.fe9) [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:         %N.ref.loc5_27: Core.IntLiteral = name_ref N, %.loc5_27 [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:         %Int.loc5_28.2: type = class_type @Int, @Int(constants.%N.fe9) [symbolic = %Int.loc5_28.1 (constants.%Int.d4bbe0.1)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %start: @IntRange.Make.%Int.loc5_28.1 (%Int.d4bbe0.1) = wrapper_binding start, %start.param
// CHECK:STDOUT:       %end.param: @IntRange.Make.%Int.loc5_28.1 (%Int.d4bbe0.1) = value_param call_param1
// CHECK:STDOUT:       %.loc5_46: type = splice_block %Int.loc5_46 [symbolic = %Int.loc5_28.1 (constants.%Int.d4bbe0.1)] {
// CHECK:STDOUT:         %Core.ref.loc5_36: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:         %Int.ref.loc5_40: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:         %.loc5_45: Core.IntLiteral = specific_constant @IntRange.%N.loc4_17.2, @IntRange(constants.%N.fe9) [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:         %N.ref.loc5_45: Core.IntLiteral = name_ref N, %.loc5_45 [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:         %Int.loc5_46: type = class_type @Int, @Int(constants.%N.fe9) [symbolic = %Int.loc5_28.1 (constants.%Int.d4bbe0.1)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %end: @IntRange.Make.%Int.loc5_28.1 (%Int.d4bbe0.1) = wrapper_binding end, %end.param
// CHECK:STDOUT:       %return.param: ref @IntRange.Make.%IntRange (%IntRange.0bb) = out_param call_param2
// CHECK:STDOUT:       %return: ref @IntRange.Make.%IntRange (%IntRange.0bb) = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     impl_decl @IntRange.as.Iterate.impl [concrete] {} {
// CHECK:STDOUT:       %Self.ref: type = name_ref Self, constants.%IntRange.0bb [symbolic = %IntRange (constants.%IntRange.0bb)]
// CHECK:STDOUT:       %Core.ref.loc9_11: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Iterate.ref: type = name_ref Iterate, imports.%Core.Iterate [concrete = constants.%Iterate.type]
// CHECK:STDOUT:       %.Self.frozen: %Iterate.type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.8b5]
// CHECK:STDOUT:       %base_facet_type = requirement_base_facet_type %Iterate.ref [concrete]
// CHECK:STDOUT:       %.Self.ref.loc9_30: %Iterate.type = name_ref .Self, %.Self.frozen [symbolic_self = constants.%.Self.frozen.8b5]
// CHECK:STDOUT:       %.Self.as_type.loc9_30: type = facet_access_type %.Self.ref.loc9_30 [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:       %.loc9_30: type = converted %.Self.ref.loc9_30, %.Self.as_type.loc9_30 [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:       %CursorType.ref: %Iterate.assoc_type = name_ref CursorType, imports.%Core.import_ref.2a8 [concrete = constants.%assoc1.6e1]
// CHECK:STDOUT:       %rewrite.elem1.loc9_30.1: %Destroy.type = rewrite_target constants.%.Self.frozen.8b5, @Iterate, element1 [symbolic_self = constants.%rewrite.elem1.17b]
// CHECK:STDOUT:       %Core.ref.loc9_44: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Int.ref.loc9_48: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:       %.loc9_53: Core.IntLiteral = specific_constant @IntRange.%N.loc4_17.2, @IntRange(constants.%N.fe9) [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:       %N.ref.loc9_53: Core.IntLiteral = name_ref N, %.loc9_53 [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:       %Int.loc9_54.2: type = class_type @Int, @Int(constants.%N.fe9) [symbolic = %Int.loc9_54.1 (constants.%Int.d4bbe0.1)]
// CHECK:STDOUT:       %Destroy.facet.loc9_54.2: %Destroy.type = facet_value %Int.loc9_54.2, (constants.%SubobjectDestroy.lookup_impl_witness.f5e, constants.%DestroyImpl.lookup_impl_witness.79f) [symbolic = %Destroy.facet.loc9_54.1 (constants.%Destroy.facet.b82)]
// CHECK:STDOUT:       %.loc9_54: %Destroy.type = converted %Int.loc9_54.2, %Destroy.facet.loc9_54.2 [symbolic = %Destroy.facet.loc9_54.1 (constants.%Destroy.facet.b82)]
// CHECK:STDOUT:       %rewrite.loc9_42.1 = requirement_rewrite %rewrite.elem1.loc9_30.1, %.loc9_54 [concrete]
// CHECK:STDOUT:       %.Self.ref.loc9_60: %Iterate.type = name_ref .Self, %.Self.frozen [symbolic_self = constants.%.Self.frozen.8b5]
// CHECK:STDOUT:       %.Self.as_type.loc9_60: type = facet_access_type %.Self.ref.loc9_60 [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:       %.loc9_60: type = converted %.Self.ref.loc9_60, %.Self.as_type.loc9_60 [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:       %ElementType.ref: %Iterate.assoc_type = name_ref ElementType, imports.%Core.import_ref.480 [concrete = constants.%assoc0.5fe]
// CHECK:STDOUT:       %rewrite.elem0.loc9_60.1: %facet_type.130 = rewrite_target constants.%.Self.frozen.8b5, @Iterate, element0 [symbolic_self = constants.%rewrite.elem0.0c5]
// CHECK:STDOUT:       %Core.ref.loc9_75: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Int.ref.loc9_79: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:       %.loc9_84: Core.IntLiteral = specific_constant @IntRange.%N.loc4_17.2, @IntRange(constants.%N.fe9) [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:       %N.ref.loc9_84: Core.IntLiteral = name_ref N, %.loc9_84 [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:       %Int.loc9_85: type = class_type @Int, @Int(constants.%N.fe9) [symbolic = %Int.loc9_54.1 (constants.%Int.d4bbe0.1)]
// CHECK:STDOUT:       %facet_value.loc9_85.2: %facet_type.130 = facet_value %Int.loc9_85, (constants.%SubobjectDestroy.lookup_impl_witness.f5e, constants.%DestroyImpl.lookup_impl_witness.79f, constants.%Copy.lookup_impl_witness.923) [symbolic = %facet_value.loc9_85.1 (constants.%facet_value)]
// CHECK:STDOUT:       %.loc9_85: %facet_type.130 = converted %Int.loc9_85, %facet_value.loc9_85.2 [symbolic = %facet_value.loc9_85.1 (constants.%facet_value)]
// CHECK:STDOUT:       %rewrite.loc9_73.1 = requirement_rewrite %rewrite.elem0.loc9_60.1, %.loc9_85 [concrete]
// CHECK:STDOUT:       %rewrite.elem1.loc9_30.2: %Destroy.type = rewrite_target constants.%.Self.d18, @Iterate, element1 [symbolic_self = constants.%rewrite.elem1.cc0]
// CHECK:STDOUT:       %rewrite.loc9_42.2 = requirement_rewrite %rewrite.elem1.loc9_30.2, %.loc9_54 [concrete]
// CHECK:STDOUT:       %rewrite.elem0.loc9_60.2: %facet_type.130 = rewrite_target constants.%.Self.d18, @Iterate, element0 [symbolic_self = constants.%rewrite.elem0.c26]
// CHECK:STDOUT:       %rewrite.loc9_73.2 = requirement_rewrite %rewrite.elem0.loc9_60.2, %.loc9_85 [concrete]
// CHECK:STDOUT:       %.loc9_24: type = where_expr [symbolic = %Iterate_where.type (constants.%Iterate_where.type.5c9)] {
// CHECK:STDOUT:         %base_facet_type = requirement_base_facet_type %Iterate.ref [concrete]
// CHECK:STDOUT:         %rewrite.loc9_42.2 = requirement_rewrite %rewrite.elem1.loc9_30.2, %.loc9_54 [concrete]
// CHECK:STDOUT:         %rewrite.loc9_73.2 = requirement_rewrite %rewrite.elem0.loc9_60.2, %.loc9_85 [concrete]
// CHECK:STDOUT:       }
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc9: <witness> = impl_self_witness @IntRange.as.Iterate.impl.%Self.ref, @Iterate [symbolic = @IntRange.as.Iterate.impl.%.loc9_87 (constants.%.712)]
// CHECK:STDOUT:     %field_decl.loc22: @IntRange.%IntRange.elem (%IntRange.elem.945) = field_decl start, element0, %Int.loc22_32.1 [concrete] in {
// CHECK:STDOUT:       %Core.ref.loc22: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Int.ref.loc22: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:       %N.ref.loc22: Core.IntLiteral = name_ref N, %N.loc4_17.2 [symbolic = %N.loc4_17.1 (constants.%N.fe9)]
// CHECK:STDOUT:       %Int.loc22_32.1: type = class_type @Int, @Int(constants.%N.fe9) [symbolic = %Int.loc22_32.2 (constants.%Int.d4bbe0.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %field_decl.loc23: @IntRange.%IntRange.elem (%IntRange.elem.945) = field_decl end, element1, %Int.loc23 [concrete] in {
// CHECK:STDOUT:       %Core.ref.loc23: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Int.ref.loc23: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:       %N.ref.loc23: Core.IntLiteral = name_ref N, %N.loc4_17.2 [symbolic = %N.loc4_17.1 (constants.%N.fe9)]
// CHECK:STDOUT:       %Int.loc23: type = class_type @Int, @Int(constants.%N.fe9) [symbolic = %Int.loc22_32.2 (constants.%Int.d4bbe0.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %complete_type.loc24_1.1: <witness> = complete_type_witness constants.%struct_type.start.end.fc0 [symbolic = %complete_type.loc24_1.2 (constants.%complete_type.ae3)]
// CHECK:STDOUT:     complete_type_witness = %complete_type.loc24_1.1
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%IntRange.0bb
// CHECK:STDOUT:     .N = <poisoned>
// CHECK:STDOUT:     .Make = %IntRange.Make.decl
// CHECK:STDOUT:     .start [private] = %field_decl.loc22
// CHECK:STDOUT:     .end [private] = %field_decl.loc23
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @IntRange.Make(@IntRange.%N.loc4_17.2: Core.IntLiteral) {
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:   %Int.loc5_28.1: type = class_type @Int, @Int(%N) [symbolic = %Int.loc5_28.1 (constants.%Int.d4bbe0.1)]
// CHECK:STDOUT:   %pattern_type.loc5_16: type = pattern_type %Int.loc5_28.1 [symbolic = %pattern_type.loc5_16 (constants.%pattern_type.5515d5.1)]
// CHECK:STDOUT:   %start.param_patt.loc5_16.2: @IntRange.Make.%pattern_type.loc5_16 (%pattern_type.5515d5.1) = value_param_pattern [symbolic = %start.param_patt.loc5_16.2 (constants.%start.param_patt.b10)]
// CHECK:STDOUT:   %start.patt.loc5_16.2: @IntRange.Make.%pattern_type.loc5_16 (%pattern_type.5515d5.1) = wrapper_binding_pattern start, %start.param_patt.loc5_16.2 [symbolic = %start.patt.loc5_16.2 (constants.%start.patt.2ad)]
// CHECK:STDOUT:   %end.param_patt.loc5_34.2: @IntRange.Make.%pattern_type.loc5_16 (%pattern_type.5515d5.1) = value_param_pattern [symbolic = %end.param_patt.loc5_34.2 (constants.%end.param_patt.dde)]
// CHECK:STDOUT:   %end.patt.loc5_34.2: @IntRange.Make.%pattern_type.loc5_16 (%pattern_type.5515d5.1) = wrapper_binding_pattern end, %end.param_patt.loc5_34.2 [symbolic = %end.patt.loc5_34.2 (constants.%end.patt.962)]
// CHECK:STDOUT:   %IntRange: type = class_type @IntRange, @IntRange(%N) [symbolic = %IntRange (constants.%IntRange.0bb)]
// CHECK:STDOUT:   %.loc5_52.1: Core.Form = init_form %IntRange [symbolic = %.loc5_52.1 (constants.%.147)]
// CHECK:STDOUT:   %pattern_type.loc5_52: type = pattern_type %IntRange [symbolic = %pattern_type.loc5_52 (constants.%pattern_type.711)]
// CHECK:STDOUT:   %return.param_patt.loc5_52.2: @IntRange.Make.%pattern_type.loc5_52 (%pattern_type.711) = out_param_pattern [symbolic = %return.param_patt.loc5_52.2 (constants.%return.param_patt.53d)]
// CHECK:STDOUT:   %return.patt.loc5_49.2: @IntRange.Make.%pattern_type.loc5_52 (%pattern_type.711) = return_slot_pattern %return.param_patt.loc5_52.2, %IntRange [symbolic = %return.patt.loc5_49.2 (constants.%return.patt.195)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5_16: <witness> = require_complete_type %Int.loc5_28.1 [symbolic = %require_complete.loc5_16 (constants.%require_complete.d0a0eb.1)]
// CHECK:STDOUT:   %require_complete.loc5_49: <witness> = require_complete_type %IntRange [symbolic = %require_complete.loc5_49 (constants.%require_complete.cca)]
// CHECK:STDOUT:   %struct_type.start.end: type = struct_type {.start: @IntRange.Make.%Int.loc5_28.1 (%Int.d4bbe0.1), .end: @IntRange.Make.%Int.loc5_28.1 (%Int.d4bbe0.1)} [symbolic = %struct_type.start.end (constants.%struct_type.start.end.fc0)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %Int.loc5_28.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.923)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %Int.loc5_28.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet.95c)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.7a4)]
// CHECK:STDOUT:   %.loc6_22: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc6_22 (constants.%.9f4)]
// CHECK:STDOUT:   %impl.elem0.loc6_22.2: @IntRange.Make.%.loc6_22 (%.9f4) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc6_22.2 (constants.%impl.elem0.629)]
// CHECK:STDOUT:   %specific_impl_fn.loc6_22.2: <specific function> = specific_impl_function %impl.elem0.loc6_22.2, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc6_22.2 (constants.%specific_impl_fn.8f6)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%start.param: @IntRange.Make.%Int.loc5_28.1 (%Int.d4bbe0.1), %end.param: @IntRange.Make.%Int.loc5_28.1 (%Int.d4bbe0.1)) -> out %return.param: @IntRange.Make.%IntRange (%IntRange.0bb) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %start.ref: @IntRange.Make.%Int.loc5_28.1 (%Int.d4bbe0.1) = name_ref start, %start
// CHECK:STDOUT:     %end.ref: @IntRange.Make.%Int.loc5_28.1 (%Int.d4bbe0.1) = name_ref end, %end
// CHECK:STDOUT:     %.loc6_39.1: @IntRange.Make.%struct_type.start.end (%struct_type.start.end.fc0) = struct_literal (%start.ref, %end.ref)
// CHECK:STDOUT:     %impl.elem0.loc6_22.1: @IntRange.Make.%.loc6_22 (%.9f4) = impl_witness_access constants.%Copy.lookup_impl_witness.923, element0 [symbolic = %impl.elem0.loc6_22.2 (constants.%impl.elem0.629)]
// CHECK:STDOUT:     %bound_method.loc6_22.1: <bound method> = bound_method %start.ref, %impl.elem0.loc6_22.1
// CHECK:STDOUT:     %specific_impl_fn.loc6_22.1: <specific function> = specific_impl_function %impl.elem0.loc6_22.1, @Copy.WithSelf.Op(constants.%Copy.facet.95c) [symbolic = %specific_impl_fn.loc6_22.2 (constants.%specific_impl_fn.8f6)]
// CHECK:STDOUT:     %bound_method.loc6_22.2: <bound method> = bound_method %start.ref, %specific_impl_fn.loc6_22.1
// CHECK:STDOUT:     %Copy.WithSelf.Op.call.loc6_22: init @IntRange.Make.%Int.loc5_28.1 (%Int.d4bbe0.1) = call %bound_method.loc6_22.2(%start.ref)
// CHECK:STDOUT:     %.loc6_39.2: ref @IntRange.Make.%Int.loc5_28.1 (%Int.d4bbe0.1) = class_element_access %return.param, element0
// CHECK:STDOUT:     %.loc6_39.3: init @IntRange.Make.%Int.loc5_28.1 (%Int.d4bbe0.1) to %.loc6_39.2 = in_place_init %Copy.WithSelf.Op.call.loc6_22
// CHECK:STDOUT:     %impl.elem0.loc6_36: @IntRange.Make.%.loc6_22 (%.9f4) = impl_witness_access constants.%Copy.lookup_impl_witness.923, element0 [symbolic = %impl.elem0.loc6_22.2 (constants.%impl.elem0.629)]
// CHECK:STDOUT:     %bound_method.loc6_36.1: <bound method> = bound_method %end.ref, %impl.elem0.loc6_36
// CHECK:STDOUT:     %specific_impl_fn.loc6_36: <specific function> = specific_impl_function %impl.elem0.loc6_36, @Copy.WithSelf.Op(constants.%Copy.facet.95c) [symbolic = %specific_impl_fn.loc6_22.2 (constants.%specific_impl_fn.8f6)]
// CHECK:STDOUT:     %bound_method.loc6_36.2: <bound method> = bound_method %end.ref, %specific_impl_fn.loc6_36
// CHECK:STDOUT:     %Copy.WithSelf.Op.call.loc6_36: init @IntRange.Make.%Int.loc5_28.1 (%Int.d4bbe0.1) = call %bound_method.loc6_36.2(%end.ref)
// CHECK:STDOUT:     %.loc6_39.4: ref @IntRange.Make.%Int.loc5_28.1 (%Int.d4bbe0.1) = class_element_access %return.param, element1
// CHECK:STDOUT:     %.loc6_39.5: init @IntRange.Make.%Int.loc5_28.1 (%Int.d4bbe0.1) to %.loc6_39.4 = in_place_init %Copy.WithSelf.Op.call.loc6_36
// CHECK:STDOUT:     %.loc6_39.6: init @IntRange.Make.%IntRange (%IntRange.0bb) to %return.param = class_init (%.loc6_39.3, %.loc6_39.5)
// CHECK:STDOUT:     %.loc6_40: init @IntRange.Make.%IntRange (%IntRange.0bb) = converted %.loc6_39.1, %.loc6_39.6
// CHECK:STDOUT:     return %.loc6_40 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @IntRange.as.Iterate.impl.NewCursor(@IntRange.%N.loc4_17.2: Core.IntLiteral) {
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:   %IntRange: type = class_type @IntRange, @IntRange(%N) [symbolic = %IntRange (constants.%IntRange.0bb)]
// CHECK:STDOUT:   %pattern_type.loc10_18: type = pattern_type %IntRange [symbolic = %pattern_type.loc10_18 (constants.%pattern_type.711)]
// CHECK:STDOUT:   %self.param_patt.loc10_18.2: @IntRange.as.Iterate.impl.NewCursor.%pattern_type.loc10_18 (%pattern_type.711) = value_param_pattern [symbolic = %self.param_patt.loc10_18.2 (constants.%self.param_patt.b7f)]
// CHECK:STDOUT:   %self.patt.loc10_18.2: @IntRange.as.Iterate.impl.NewCursor.%pattern_type.loc10_18 (%pattern_type.711) = wrapper_binding_pattern self, %self.param_patt.loc10_18.2 [symbolic = %self.patt.loc10_18.2 (constants.%self.patt.835f4)]
// CHECK:STDOUT:   %Int.loc10_37.1: type = class_type @Int, @Int(%N) [symbolic = %Int.loc10_37.1 (constants.%Int.d4bbe0.1)]
// CHECK:STDOUT:   %.loc10_37.1: Core.Form = init_form %Int.loc10_37.1 [symbolic = %.loc10_37.1 (constants.%.c504e9.1)]
// CHECK:STDOUT:   %pattern_type.loc10_37: type = pattern_type %Int.loc10_37.1 [symbolic = %pattern_type.loc10_37 (constants.%pattern_type.5515d5.1)]
// CHECK:STDOUT:   %return.param_patt.loc10_37.2: @IntRange.as.Iterate.impl.NewCursor.%pattern_type.loc10_37 (%pattern_type.5515d5.1) = out_param_pattern [symbolic = %return.param_patt.loc10_37.2 (constants.%return.param_patt.a51197.1)]
// CHECK:STDOUT:   %return.patt.loc10_24.2: @IntRange.as.Iterate.impl.NewCursor.%pattern_type.loc10_37 (%pattern_type.5515d5.1) = return_slot_pattern %return.param_patt.loc10_37.2, %Int.loc10_37.1 [symbolic = %return.patt.loc10_24.2 (constants.%return.patt.740)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc10_18: <witness> = require_complete_type %IntRange [symbolic = %require_complete.loc10_18 (constants.%require_complete.cca)]
// CHECK:STDOUT:   %IntRange.elem: type = unbound_element_type %IntRange, %Int.loc10_37.1 [symbolic = %IntRange.elem (constants.%IntRange.elem.945)]
// CHECK:STDOUT:   %require_complete.loc10_52: <witness> = require_complete_type %Int.loc10_37.1 [symbolic = %require_complete.loc10_52 (constants.%require_complete.d0a0eb.1)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %Int.loc10_37.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.923)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %Int.loc10_37.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet.95c)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.7a4)]
// CHECK:STDOUT:   %.loc10_52.3: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc10_52.3 (constants.%.9f4)]
// CHECK:STDOUT:   %impl.elem0.loc10_52.2: @IntRange.as.Iterate.impl.NewCursor.%.loc10_52.3 (%.9f4) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc10_52.2 (constants.%impl.elem0.629)]
// CHECK:STDOUT:   %specific_impl_fn.loc10_52.2: <specific function> = specific_impl_function %impl.elem0.loc10_52.2, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc10_52.2 (constants.%specific_impl_fn.8f6)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @IntRange.as.Iterate.impl.NewCursor.%IntRange (%IntRange.0bb)) -> out %return.param: @IntRange.as.Iterate.impl.NewCursor.%Int.loc10_37.1 (%Int.d4bbe0.1) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %self.ref: @IntRange.as.Iterate.impl.NewCursor.%IntRange (%IntRange.0bb) = name_ref self, %self
// CHECK:STDOUT:     %start.ref: @IntRange.as.Iterate.impl.NewCursor.%IntRange.elem (%IntRange.elem.945) = name_ref start, @IntRange.%field_decl.loc22 [concrete = @IntRange.%field_decl.loc22]
// CHECK:STDOUT:     %.loc10_52.1: ref @IntRange.as.Iterate.impl.NewCursor.%Int.loc10_37.1 (%Int.d4bbe0.1) = class_element_access %self.ref, element0
// CHECK:STDOUT:     %.loc10_52.2: @IntRange.as.Iterate.impl.NewCursor.%Int.loc10_37.1 (%Int.d4bbe0.1) = acquire_value %.loc10_52.1
// CHECK:STDOUT:     %impl.elem0.loc10_52.1: @IntRange.as.Iterate.impl.NewCursor.%.loc10_52.3 (%.9f4) = impl_witness_access constants.%Copy.lookup_impl_witness.923, element0 [symbolic = %impl.elem0.loc10_52.2 (constants.%impl.elem0.629)]
// CHECK:STDOUT:     %bound_method.loc10_52.1: <bound method> = bound_method %.loc10_52.2, %impl.elem0.loc10_52.1
// CHECK:STDOUT:     %specific_impl_fn.loc10_52.1: <specific function> = specific_impl_function %impl.elem0.loc10_52.1, @Copy.WithSelf.Op(constants.%Copy.facet.95c) [symbolic = %specific_impl_fn.loc10_52.2 (constants.%specific_impl_fn.8f6)]
// CHECK:STDOUT:     %bound_method.loc10_52.2: <bound method> = bound_method %.loc10_52.2, %specific_impl_fn.loc10_52.1
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @IntRange.as.Iterate.impl.NewCursor.%Int.loc10_37.1 (%Int.d4bbe0.1) = call %bound_method.loc10_52.2(%.loc10_52.2)
// CHECK:STDOUT:     return %Copy.WithSelf.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.2(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @IntRange.as.Iterate.impl.Next(@IntRange.%N.loc4_17.2: Core.IntLiteral) {
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:   %IntRange: type = class_type @IntRange, @IntRange(%N) [symbolic = %IntRange (constants.%IntRange.0bb)]
// CHECK:STDOUT:   %pattern_type.loc11_13: type = pattern_type %IntRange [symbolic = %pattern_type.loc11_13 (constants.%pattern_type.711)]
// CHECK:STDOUT:   %self.param_patt.loc11_13.2: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_13 (%pattern_type.711) = value_param_pattern [symbolic = %self.param_patt.loc11_13.2 (constants.%self.param_patt.b7f)]
// CHECK:STDOUT:   %self.patt.loc11_13.2: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_13 (%pattern_type.711) = wrapper_binding_pattern self, %self.param_patt.loc11_13.2 [symbolic = %self.patt.loc11_13.2 (constants.%self.patt.835f4)]
// CHECK:STDOUT:   %Int.loc11_41.1: type = class_type @Int, @Int(%N) [symbolic = %Int.loc11_41.1 (constants.%Int.d4bbe0.1)]
// CHECK:STDOUT:   %pattern_type.loc11_29: type = pattern_type %Int.loc11_41.1 [symbolic = %pattern_type.loc11_29 (constants.%pattern_type.5515d5.1)]
// CHECK:STDOUT:   %cursor.param_patt.loc11_29.2: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_29 (%pattern_type.5515d5.1) = ref_param_pattern [symbolic = %cursor.param_patt.loc11_29.2 (constants.%cursor.param_patt.a08)]
// CHECK:STDOUT:   %cursor.patt.loc11_29.2: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_29 (%pattern_type.5515d5.1) = wrapper_binding_pattern cursor, %cursor.param_patt.loc11_29.2 [symbolic = %cursor.patt.loc11_29.2 (constants.%cursor.patt.019)]
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness: <witness> = lookup_impl_witness %Int.loc11_41.1, @OptionalStorage [symbolic = %OptionalStorage.lookup_impl_witness (constants.%OptionalStorage.lookup_impl_witness.391)]
// CHECK:STDOUT:   %OptionalStorage.facet.loc11_72.1: %OptionalStorage.type = facet_value %Int.loc11_41.1, (%OptionalStorage.lookup_impl_witness) [symbolic = %OptionalStorage.facet.loc11_72.1 (constants.%OptionalStorage.facet.dc3)]
// CHECK:STDOUT:   %Optional.loc11_72.1: type = class_type @Optional, @Optional(%OptionalStorage.facet.loc11_72.1) [symbolic = %Optional.loc11_72.1 (constants.%Optional.817)]
// CHECK:STDOUT:   %.loc11_72.3: Core.Form = init_form %Optional.loc11_72.1 [symbolic = %.loc11_72.3 (constants.%.26b)]
// CHECK:STDOUT:   %pattern_type.loc11_72: type = pattern_type %Optional.loc11_72.1 [symbolic = %pattern_type.loc11_72 (constants.%pattern_type.cd2)]
// CHECK:STDOUT:   %return.param_patt.loc11_72.2: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_72 (%pattern_type.cd2) = out_param_pattern [symbolic = %return.param_patt.loc11_72.2 (constants.%return.param_patt.42e)]
// CHECK:STDOUT:   %return.patt.loc11_44.2: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_72 (%pattern_type.cd2) = return_slot_pattern %return.param_patt.loc11_72.2, %Optional.loc11_72.1 [symbolic = %return.patt.loc11_44.2 (constants.%return.patt.1c6)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc11_13: <witness> = require_complete_type %IntRange [symbolic = %require_complete.loc11_13 (constants.%require_complete.cca)]
// CHECK:STDOUT:   %require_complete.loc11_29: <witness> = require_complete_type %Int.loc11_41.1 [symbolic = %require_complete.loc11_29 (constants.%require_complete.d0a0eb.1)]
// CHECK:STDOUT:   %require_complete.loc11_44: <witness> = require_complete_type %Optional.loc11_72.1 [symbolic = %require_complete.loc11_44 (constants.%require_complete.593)]
// CHECK:STDOUT:   %value.patt.loc12_16.2: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_29 (%pattern_type.5515d5.1) = ref_binding_pattern value [symbolic = %value.patt.loc12_16.2 (constants.%value.patt.f0c)]
// CHECK:STDOUT:   %value.var_patt.loc12_7.2: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_29 (%pattern_type.5515d5.1) = var_pattern %value.patt.loc12_16.2 [symbolic = %value.var_patt.loc12_7.2 (constants.%value.var_patt)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %Int.loc11_41.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.923)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %Int.loc11_41.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet.95c)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.7a4)]
// CHECK:STDOUT:   %.loc12_32.2: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc12_32.2 (constants.%.9f4)]
// CHECK:STDOUT:   %impl.elem0.loc12_32.2: @IntRange.as.Iterate.impl.Next.%.loc12_32.2 (%.9f4) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc12_32.2 (constants.%impl.elem0.629)]
// CHECK:STDOUT:   %specific_impl_fn.loc12_32.2: <specific function> = specific_impl_function %impl.elem0.loc12_32.2, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc12_32.2 (constants.%specific_impl_fn.8f6)]
// CHECK:STDOUT:   %IntRange.elem: type = unbound_element_type %IntRange, %Int.loc11_41.1 [symbolic = %IntRange.elem (constants.%IntRange.elem.945)]
// CHECK:STDOUT:   %OrderedWith.type.loc13_17.2: type = facet_type <@OrderedWith, @OrderedWith(%Int.loc11_41.1)> [symbolic = %OrderedWith.type.loc13_17.2 (constants.%OrderedWith.type.f73)]
// CHECK:STDOUT:   %require_complete.loc13: <witness> = require_complete_type %OrderedWith.type.loc13_17.2 [symbolic = %require_complete.loc13 (constants.%require_complete.899)]
// CHECK:STDOUT:   %OrderedWith.assoc_type: type = assoc_entity_type @OrderedWith, @OrderedWith(%Int.loc11_41.1) [symbolic = %OrderedWith.assoc_type (constants.%OrderedWith.assoc_type.e39)]
// CHECK:STDOUT:   %assoc0: @IntRange.as.Iterate.impl.Next.%OrderedWith.assoc_type (%OrderedWith.assoc_type.e39) = assoc_entity element0, imports.%Core.Less.9c1 [symbolic = %assoc0 (constants.%assoc0.a3f)]
// CHECK:STDOUT:   %OrderedWith.impl_witness: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.bca, @Int.as.OrderedWith.impl.e5c(%N, %N) [symbolic = %OrderedWith.impl_witness (constants.%OrderedWith.impl_witness.fde)]
// CHECK:STDOUT:   %OrderedWith.facet: @IntRange.as.Iterate.impl.Next.%OrderedWith.type.loc13_17.2 (%OrderedWith.type.f73) = facet_value %Int.loc11_41.1, (%OrderedWith.impl_witness) [symbolic = %OrderedWith.facet (constants.%OrderedWith.facet.4e6)]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%Int.loc11_41.1, %OrderedWith.facet) [symbolic = %OrderedWith.WithSelf.Less.type (constants.%OrderedWith.WithSelf.Less.type.235)]
// CHECK:STDOUT:   %.loc13_17.2: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type, %OrderedWith.facet [symbolic = %.loc13_17.2 (constants.%.09f)]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.type: type = fn_type @Int.as.OrderedWith.impl.Less.1, @Int.as.OrderedWith.impl.e5c(%N, %N) [symbolic = %Int.as.OrderedWith.impl.Less.type (constants.%Int.as.OrderedWith.impl.Less.type.278)]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less: @IntRange.as.Iterate.impl.Next.%Int.as.OrderedWith.impl.Less.type (%Int.as.OrderedWith.impl.Less.type.278) = struct_value () [symbolic = %Int.as.OrderedWith.impl.Less (constants.%Int.as.OrderedWith.impl.Less.27a)]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.specific_fn: <specific function> = specific_function %Int.as.OrderedWith.impl.Less, @Int.as.OrderedWith.impl.Less.1(%N, %N) [symbolic = %Int.as.OrderedWith.impl.Less.specific_fn (constants.%Int.as.OrderedWith.impl.Less.specific_fn.43a)]
// CHECK:STDOUT:   %Inc.lookup_impl_witness: <witness> = lookup_impl_witness %Int.loc11_41.1, @Inc [symbolic = %Inc.lookup_impl_witness (constants.%Inc.lookup_impl_witness)]
// CHECK:STDOUT:   %Inc.facet: %Inc.type = facet_value %Int.loc11_41.1, (%Inc.lookup_impl_witness) [symbolic = %Inc.facet (constants.%Inc.facet)]
// CHECK:STDOUT:   %Inc.WithSelf.Op.type: type = fn_type @Inc.WithSelf.Op, @Inc.WithSelf(%Inc.facet) [symbolic = %Inc.WithSelf.Op.type (constants.%Inc.WithSelf.Op.type.bb3)]
// CHECK:STDOUT:   %.loc14: type = fn_type_with_self_type %Inc.WithSelf.Op.type, %Inc.facet [symbolic = %.loc14 (constants.%.55a)]
// CHECK:STDOUT:   %impl.elem0.loc14_9.2: @IntRange.as.Iterate.impl.Next.%.loc14 (%.55a) = impl_witness_access %Inc.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc14_9.2 (constants.%impl.elem0.d53)]
// CHECK:STDOUT:   %specific_impl_fn.loc14_9.2: <specific function> = specific_impl_function %impl.elem0.loc14_9.2, @Inc.WithSelf.Op(%Inc.facet) [symbolic = %specific_impl_fn.loc14_9.2 (constants.%specific_impl_fn.806)]
// CHECK:STDOUT:   %Optional.Some.type: type = fn_type @Optional.Some, @Optional(%OptionalStorage.facet.loc11_72.1) [symbolic = %Optional.Some.type (constants.%Optional.Some.type.542)]
// CHECK:STDOUT:   %Optional.Some: @IntRange.as.Iterate.impl.Next.%Optional.Some.type (%Optional.Some.type.542) = struct_value () [symbolic = %Optional.Some (constants.%Optional.Some.574)]
// CHECK:STDOUT:   %Optional.Some.specific_fn.loc15_42.2: <specific function> = specific_function %Optional.Some, @Optional.Some(%OptionalStorage.facet.loc11_72.1) [symbolic = %Optional.Some.specific_fn.loc15_42.2 (constants.%Optional.Some.specific_fn.50f)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %Int.loc11_41.1, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.f5e)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %Int.loc11_41.1, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.79f)]
// CHECK:STDOUT:   %Destroy.facet.loc12_7.5: %Destroy.type = facet_value %Int.loc11_41.1, (%SubobjectDestroy.lookup_impl_witness, %DestroyImpl.lookup_impl_witness) [symbolic = %Destroy.facet.loc12_7.5 (constants.%Destroy.facet.b82)]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.3: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(%Destroy.facet.loc12_7.5) [symbolic = %SelfDestruct.specific_fn.3 (constants.%SelfDestruct.specific_fn.3df)]
// CHECK:STDOUT:   %Optional.None.type: type = fn_type @Optional.None, @Optional(%OptionalStorage.facet.loc11_72.1) [symbolic = %Optional.None.type (constants.%Optional.None.type.eef)]
// CHECK:STDOUT:   %Optional.None: @IntRange.as.Iterate.impl.Next.%Optional.None.type (%Optional.None.type.eef) = struct_value () [symbolic = %Optional.None (constants.%Optional.None.917)]
// CHECK:STDOUT:   %Optional.None.specific_fn.loc17_42.2: <specific function> = specific_function %Optional.None, @Optional.None(%OptionalStorage.facet.loc11_72.1) [symbolic = %Optional.None.specific_fn.loc17_42.2 (constants.%Optional.None.specific_fn.62c)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @IntRange.as.Iterate.impl.Next.%IntRange (%IntRange.0bb), %cursor.param: ref @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.d4bbe0.1)) -> out %return.param: @IntRange.as.Iterate.impl.Next.%Optional.loc11_72.1 (%Optional.817) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %value.var: ref @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.d4bbe0.1) = var_storage %value.var_patt.loc12_7.1
// CHECK:STDOUT:     %cursor.ref.loc12: ref @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.d4bbe0.1) = name_ref cursor, %cursor
// CHECK:STDOUT:     %.loc12_32.1: @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.d4bbe0.1) = acquire_value %cursor.ref.loc12
// CHECK:STDOUT:     %impl.elem0.loc12_32.1: @IntRange.as.Iterate.impl.Next.%.loc12_32.2 (%.9f4) = impl_witness_access constants.%Copy.lookup_impl_witness.923, element0 [symbolic = %impl.elem0.loc12_32.2 (constants.%impl.elem0.629)]
// CHECK:STDOUT:     %bound_method.loc12_32.1: <bound method> = bound_method %.loc12_32.1, %impl.elem0.loc12_32.1
// CHECK:STDOUT:     %specific_impl_fn.loc12_32.1: <specific function> = specific_impl_function %impl.elem0.loc12_32.1, @Copy.WithSelf.Op(constants.%Copy.facet.95c) [symbolic = %specific_impl_fn.loc12_32.2 (constants.%specific_impl_fn.8f6)]
// CHECK:STDOUT:     %bound_method.loc12_32.2: <bound method> = bound_method %.loc12_32.1, %specific_impl_fn.loc12_32.1
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.d4bbe0.1) = call %bound_method.loc12_32.2(%.loc12_32.1)
// CHECK:STDOUT:     assign %value.var, %Copy.WithSelf.Op.call
// CHECK:STDOUT:     %.loc12_28: type = splice_block %Int.loc12 [symbolic = %Int.loc11_41.1 (constants.%Int.d4bbe0.1)] {
// CHECK:STDOUT:       %Core.ref.loc12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Int.ref.loc12: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:       %.loc12_27: Core.IntLiteral = specific_constant @IntRange.%N.loc4_17.2, @IntRange(constants.%N.fe9) [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:       %N.ref.loc12: Core.IntLiteral = name_ref N, %.loc12_27 [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:       %Int.loc12: type = class_type @Int, @Int(constants.%N.fe9) [symbolic = %Int.loc11_41.1 (constants.%Int.d4bbe0.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %value: ref @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.d4bbe0.1) = wrapper_binding value, %value.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %value.patt.loc12_16.1: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_29 (%pattern_type.5515d5.1) = ref_binding_pattern value [symbolic = %value.patt.loc12_16.2 (constants.%value.patt.f0c)]
// CHECK:STDOUT:       %value.var_patt.loc12_7.1: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_29 (%pattern_type.5515d5.1) = var_pattern %value.patt.loc12_16.1 [symbolic = %value.var_patt.loc12_7.2 (constants.%value.var_patt)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %value.ref.loc13: ref @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.d4bbe0.1) = name_ref value, %value
// CHECK:STDOUT:     %self.ref: @IntRange.as.Iterate.impl.Next.%IntRange (%IntRange.0bb) = name_ref self, %self
// CHECK:STDOUT:     %end.ref: @IntRange.as.Iterate.impl.Next.%IntRange.elem (%IntRange.elem.945) = name_ref end, @IntRange.%field_decl.loc23 [concrete = @IntRange.%field_decl.loc23]
// CHECK:STDOUT:     %.loc13_23.1: ref @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.d4bbe0.1) = class_element_access %self.ref, element1
// CHECK:STDOUT:     %.loc13_23.2: @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.d4bbe0.1) = acquire_value %.loc13_23.1
// CHECK:STDOUT:     %OrderedWith.type.loc13_17.1: type = facet_type <@OrderedWith, @OrderedWith(constants.%Int.d4bbe0.1)> [symbolic = %OrderedWith.type.loc13_17.2 (constants.%OrderedWith.type.f73)]
// CHECK:STDOUT:     %.loc13_17.1: @IntRange.as.Iterate.impl.Next.%OrderedWith.assoc_type (%OrderedWith.assoc_type.e39) = specific_constant imports.%Core.import_ref.a90, @OrderedWith.WithSelf(constants.%Int.d4bbe0.1, constants.%Self.ef2) [symbolic = %assoc0 (constants.%assoc0.a3f)]
// CHECK:STDOUT:     %Less.ref: @IntRange.as.Iterate.impl.Next.%OrderedWith.assoc_type (%OrderedWith.assoc_type.e39) = name_ref Less, %.loc13_17.1 [symbolic = %assoc0 (constants.%assoc0.a3f)]
// CHECK:STDOUT:     %impl.elem0.loc13: @IntRange.as.Iterate.impl.Next.%.loc13_17.2 (%.09f) = impl_witness_access constants.%OrderedWith.impl_witness.fde, element0 [symbolic = %Int.as.OrderedWith.impl.Less (constants.%Int.as.OrderedWith.impl.Less.27a)]
// CHECK:STDOUT:     %bound_method.loc13_17.1: <bound method> = bound_method %value.ref.loc13, %impl.elem0.loc13
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0.loc13, @Int.as.OrderedWith.impl.Less.1(constants.%N.fe9, constants.%N.fe9) [symbolic = %Int.as.OrderedWith.impl.Less.specific_fn (constants.%Int.as.OrderedWith.impl.Less.specific_fn.43a)]
// CHECK:STDOUT:     %bound_method.loc13_17.2: <bound method> = bound_method %value.ref.loc13, %specific_fn
// CHECK:STDOUT:     %.loc13_11: @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.d4bbe0.1) = acquire_value %value.ref.loc13
// CHECK:STDOUT:     %Int.as.OrderedWith.impl.Less.call: init bool = call %bound_method.loc13_17.2(%.loc13_11, %.loc13_23.2)
// CHECK:STDOUT:     %.loc13_27.1: bool = value_of_initializer %Int.as.OrderedWith.impl.Less.call
// CHECK:STDOUT:     %.loc13_27.2: bool = converted %Int.as.OrderedWith.impl.Less.call, %.loc13_27.1
// CHECK:STDOUT:     if %.loc13_27.2 br !if.then else br !if.else
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.then:
// CHECK:STDOUT:     %cursor.ref.loc14: ref @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.d4bbe0.1) = name_ref cursor, %cursor
// CHECK:STDOUT:     %impl.elem0.loc14_9.1: @IntRange.as.Iterate.impl.Next.%.loc14 (%.55a) = impl_witness_access constants.%Inc.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc14_9.2 (constants.%impl.elem0.d53)]
// CHECK:STDOUT:     %bound_method.loc14_9.1: <bound method> = bound_method %cursor.ref.loc14, %impl.elem0.loc14_9.1
// CHECK:STDOUT:     %specific_impl_fn.loc14_9.1: <specific function> = specific_impl_function %impl.elem0.loc14_9.1, @Inc.WithSelf.Op(constants.%Inc.facet) [symbolic = %specific_impl_fn.loc14_9.2 (constants.%specific_impl_fn.806)]
// CHECK:STDOUT:     %bound_method.loc14_9.2: <bound method> = bound_method %cursor.ref.loc14, %specific_impl_fn.loc14_9.1
// CHECK:STDOUT:     %Inc.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc14_9.2(%cursor.ref.loc14)
// CHECK:STDOUT:     %Core.ref.loc15_16: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref.loc15: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %Core.ref.loc15_30: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Int.ref.loc15: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:     %.loc15_39: Core.IntLiteral = specific_constant @IntRange.%N.loc4_17.2, @IntRange(constants.%N.fe9) [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:     %N.ref.loc15: Core.IntLiteral = name_ref N, %.loc15_39 [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:     %Int.loc15: type = class_type @Int, @Int(constants.%N.fe9) [symbolic = %Int.loc11_41.1 (constants.%Int.d4bbe0.1)]
// CHECK:STDOUT:     %OptionalStorage.facet.loc15: %OptionalStorage.type = facet_value %Int.loc15, (constants.%OptionalStorage.lookup_impl_witness.391) [symbolic = %OptionalStorage.facet.loc11_72.1 (constants.%OptionalStorage.facet.dc3)]
// CHECK:STDOUT:     %.loc15_41: %OptionalStorage.type = converted %Int.loc15, %OptionalStorage.facet.loc15 [symbolic = %OptionalStorage.facet.loc11_72.1 (constants.%OptionalStorage.facet.dc3)]
// CHECK:STDOUT:     %Optional.loc15: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.dc3) [symbolic = %Optional.loc11_72.1 (constants.%Optional.817)]
// CHECK:STDOUT:     %.loc15_42: @IntRange.as.Iterate.impl.Next.%Optional.Some.type (%Optional.Some.type.542) = specific_constant imports.%Core.import_ref.486, @Optional(constants.%OptionalStorage.facet.dc3) [symbolic = %Optional.Some (constants.%Optional.Some.574)]
// CHECK:STDOUT:     %Some.ref: @IntRange.as.Iterate.impl.Next.%Optional.Some.type (%Optional.Some.type.542) = name_ref Some, %.loc15_42 [symbolic = %Optional.Some (constants.%Optional.Some.574)]
// CHECK:STDOUT:     %value.ref.loc15: ref @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.d4bbe0.1) = name_ref value, %value
// CHECK:STDOUT:     %Optional.Some.specific_fn.loc15_42.1: <specific function> = specific_function %Some.ref, @Optional.Some(constants.%OptionalStorage.facet.dc3) [symbolic = %Optional.Some.specific_fn.loc15_42.2 (constants.%Optional.Some.specific_fn.50f)]
// CHECK:STDOUT:     %.loc11_72.1: ref @IntRange.as.Iterate.impl.Next.%Optional.loc11_72.1 (%Optional.817) = splice_block %return.param {}
// CHECK:STDOUT:     %.loc15_48: @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.d4bbe0.1) = acquire_value %value.ref.loc15
// CHECK:STDOUT:     %Optional.Some.call: init @IntRange.as.Iterate.impl.Next.%Optional.loc11_72.1 (%Optional.817) to %.loc11_72.1 = call %Optional.Some.specific_fn.loc15_42.1(%.loc15_48)
// CHECK:STDOUT:     %Destroy.facet.loc12_7.1: %Destroy.type = facet_value constants.%Int.d4bbe0.1, (constants.%SubobjectDestroy.lookup_impl_witness.f5e, constants.%DestroyImpl.lookup_impl_witness.79f) [symbolic = %Destroy.facet.loc12_7.5 (constants.%Destroy.facet.b82)]
// CHECK:STDOUT:     %.loc12_7.1: %Destroy.type = converted constants.%Int.d4bbe0.1, %Destroy.facet.loc12_7.1 [symbolic = %Destroy.facet.loc12_7.5 (constants.%Destroy.facet.b82)]
// CHECK:STDOUT:     %Destroy.facet.loc12_7.2: %Destroy.type = facet_value constants.%Int.d4bbe0.1, (constants.%SubobjectDestroy.lookup_impl_witness.f5e, constants.%DestroyImpl.lookup_impl_witness.79f) [symbolic = %Destroy.facet.loc12_7.5 (constants.%Destroy.facet.b82)]
// CHECK:STDOUT:     %.loc12_7.2: %Destroy.type = converted constants.%Int.d4bbe0.1, %Destroy.facet.loc12_7.2 [symbolic = %Destroy.facet.loc12_7.5 (constants.%Destroy.facet.b82)]
// CHECK:STDOUT:     %SelfDestruct.specific_fn.1: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.b82) [symbolic = %SelfDestruct.specific_fn.3 (constants.%SelfDestruct.specific_fn.3df)]
// CHECK:STDOUT:     %SelfDestruct.call.loc12_7.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%value.var)
// CHECK:STDOUT:     return %Optional.Some.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.else:
// CHECK:STDOUT:     %Core.ref.loc17_16: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref.loc17: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %Core.ref.loc17_30: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Int.ref.loc17: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:     %.loc17_39: Core.IntLiteral = specific_constant @IntRange.%N.loc4_17.2, @IntRange(constants.%N.fe9) [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:     %N.ref.loc17: Core.IntLiteral = name_ref N, %.loc17_39 [symbolic = %N (constants.%N.fe9)]
// CHECK:STDOUT:     %Int.loc17: type = class_type @Int, @Int(constants.%N.fe9) [symbolic = %Int.loc11_41.1 (constants.%Int.d4bbe0.1)]
// CHECK:STDOUT:     %OptionalStorage.facet.loc17: %OptionalStorage.type = facet_value %Int.loc17, (constants.%OptionalStorage.lookup_impl_witness.391) [symbolic = %OptionalStorage.facet.loc11_72.1 (constants.%OptionalStorage.facet.dc3)]
// CHECK:STDOUT:     %.loc17_41: %OptionalStorage.type = converted %Int.loc17, %OptionalStorage.facet.loc17 [symbolic = %OptionalStorage.facet.loc11_72.1 (constants.%OptionalStorage.facet.dc3)]
// CHECK:STDOUT:     %Optional.loc17: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.dc3) [symbolic = %Optional.loc11_72.1 (constants.%Optional.817)]
// CHECK:STDOUT:     %.loc17_42: @IntRange.as.Iterate.impl.Next.%Optional.None.type (%Optional.None.type.eef) = specific_constant imports.%Core.import_ref.e69, @Optional(constants.%OptionalStorage.facet.dc3) [symbolic = %Optional.None (constants.%Optional.None.917)]
// CHECK:STDOUT:     %None.ref: @IntRange.as.Iterate.impl.Next.%Optional.None.type (%Optional.None.type.eef) = name_ref None, %.loc17_42 [symbolic = %Optional.None (constants.%Optional.None.917)]
// CHECK:STDOUT:     %Optional.None.specific_fn.loc17_42.1: <specific function> = specific_function %None.ref, @Optional.None(constants.%OptionalStorage.facet.dc3) [symbolic = %Optional.None.specific_fn.loc17_42.2 (constants.%Optional.None.specific_fn.62c)]
// CHECK:STDOUT:     %.loc11_72.2: ref @IntRange.as.Iterate.impl.Next.%Optional.loc11_72.1 (%Optional.817) = splice_block %return.param {}
// CHECK:STDOUT:     %Optional.None.call: init @IntRange.as.Iterate.impl.Next.%Optional.loc11_72.1 (%Optional.817) to %.loc11_72.2 = call %Optional.None.specific_fn.loc17_42.1()
// CHECK:STDOUT:     %Destroy.facet.loc12_7.3: %Destroy.type = facet_value constants.%Int.d4bbe0.1, (constants.%SubobjectDestroy.lookup_impl_witness.f5e, constants.%DestroyImpl.lookup_impl_witness.79f) [symbolic = %Destroy.facet.loc12_7.5 (constants.%Destroy.facet.b82)]
// CHECK:STDOUT:     %.loc12_7.3: %Destroy.type = converted constants.%Int.d4bbe0.1, %Destroy.facet.loc12_7.3 [symbolic = %Destroy.facet.loc12_7.5 (constants.%Destroy.facet.b82)]
// CHECK:STDOUT:     %Destroy.facet.loc12_7.4: %Destroy.type = facet_value constants.%Int.d4bbe0.1, (constants.%SubobjectDestroy.lookup_impl_witness.f5e, constants.%DestroyImpl.lookup_impl_witness.79f) [symbolic = %Destroy.facet.loc12_7.5 (constants.%Destroy.facet.b82)]
// CHECK:STDOUT:     %.loc12_7.4: %Destroy.type = converted constants.%Int.d4bbe0.1, %Destroy.facet.loc12_7.4 [symbolic = %Destroy.facet.loc12_7.5 (constants.%Destroy.facet.b82)]
// CHECK:STDOUT:     %SelfDestruct.specific_fn.2: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.b82) [symbolic = %SelfDestruct.specific_fn.3 (constants.%SelfDestruct.specific_fn.3df)]
// CHECK:STDOUT:     %SelfDestruct.call.loc12_7.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%value.var)
// CHECK:STDOUT:     return %Optional.None.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Range(%end.param: %i32) -> out %return.param: %IntRange.773 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %IntRange.ref.loc27: %IntRange.type = name_ref IntRange, file.%IntRange.decl [concrete = constants.%IntRange.generic]
// CHECK:STDOUT:   %int_32.loc27: Core.IntLiteral = int_value 32 [concrete = constants.%int_32]
// CHECK:STDOUT:   %IntRange.loc27: type = class_type @IntRange, @IntRange(constants.%int_32) [concrete = constants.%IntRange.773]
// CHECK:STDOUT:   %.loc27_22: %IntRange.Make.type.3ab = specific_constant @IntRange.%IntRange.Make.decl, @IntRange(constants.%int_32) [concrete = constants.%IntRange.Make.582]
// CHECK:STDOUT:   %Make.ref: %IntRange.Make.type.3ab = name_ref Make, %.loc27_22 [concrete = constants.%IntRange.Make.582]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %end.ref: %i32 = name_ref end, %end
// CHECK:STDOUT:   %IntRange.Make.specific_fn: <specific function> = specific_function %Make.ref, @IntRange.Make(constants.%int_32) [concrete = constants.%IntRange.Make.specific_fn]
// CHECK:STDOUT:   %.loc26_34.1: ref %IntRange.773 = splice_block %return.param {}
// CHECK:STDOUT:   %impl.elem0: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc27_28.1: <bound method> = bound_method %int_0, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ef6]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc27_28.2: <bound method> = bound_method %int_0, %specific_fn [concrete = constants.%bound_method.79d]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc27_28.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc27_28.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc27_28.2: %i32 = converted %int_0, %.loc27_28.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %IntRange.Make.call: init %IntRange.773 to %.loc26_34.1 = call %IntRange.Make.specific_fn(%.loc27_28.2, %end.ref)
// CHECK:STDOUT:   return %IntRange.Make.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @IntRange(constants.%N.fe9) {
// CHECK:STDOUT:   %N.patt.loc4_17.2 => constants.%N.patt.aa5
// CHECK:STDOUT:   %N.loc4_17.1 => constants.%N.fe9
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %IntRange.Make.type => constants.%IntRange.Make.type.120
// CHECK:STDOUT:   %IntRange.Make => constants.%IntRange.Make.646
// CHECK:STDOUT:   %Int.loc22_32.2 => constants.%Int.d4bbe0.1
// CHECK:STDOUT:   %require_complete => constants.%require_complete.d0a0eb.1
// CHECK:STDOUT:   %IntRange => constants.%IntRange.0bb
// CHECK:STDOUT:   %IntRange.elem => constants.%IntRange.elem.945
// CHECK:STDOUT:   %struct_type.start.end => constants.%struct_type.start.end.fc0
// CHECK:STDOUT:   %complete_type.loc24_1.2 => constants.%complete_type.ae3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @IntRange.Make(constants.%N.fe9) {
// CHECK:STDOUT:   %N => constants.%N.fe9
// CHECK:STDOUT:   %Int.loc5_28.1 => constants.%Int.d4bbe0.1
// CHECK:STDOUT:   %pattern_type.loc5_16 => constants.%pattern_type.5515d5.1
// CHECK:STDOUT:   %start.param_patt.loc5_16.2 => constants.%start.param_patt.b10
// CHECK:STDOUT:   %start.patt.loc5_16.2 => constants.%start.patt.2ad
// CHECK:STDOUT:   %end.param_patt.loc5_34.2 => constants.%end.param_patt.dde
// CHECK:STDOUT:   %end.patt.loc5_34.2 => constants.%end.patt.962
// CHECK:STDOUT:   %IntRange => constants.%IntRange.0bb
// CHECK:STDOUT:   %.loc5_52.1 => constants.%.147
// CHECK:STDOUT:   %pattern_type.loc5_52 => constants.%pattern_type.711
// CHECK:STDOUT:   %return.param_patt.loc5_52.2 => constants.%return.param_patt.53d
// CHECK:STDOUT:   %return.patt.loc5_49.2 => constants.%return.patt.195
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @IntRange.as.Iterate.impl(constants.%N.fe9) {
// CHECK:STDOUT:   %N => constants.%N.fe9
// CHECK:STDOUT:   %IntRange => constants.%IntRange.0bb
// CHECK:STDOUT:   %Int.loc9_54.1 => constants.%Int.d4bbe0.1
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%SubobjectDestroy.lookup_impl_witness.f5e
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.lookup_impl_witness.79f
// CHECK:STDOUT:   %Destroy.facet.loc9_54.1 => constants.%Destroy.facet.b82
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.lookup_impl_witness.923
// CHECK:STDOUT:   %facet_value.loc9_85.1 => constants.%facet_value
// CHECK:STDOUT:   %Iterate_where.type => constants.%Iterate_where.type.5c9
// CHECK:STDOUT:   %.loc9_87 => constants.%.712
// CHECK:STDOUT:   %Iterate.impl_witness.loc9_87.2 => constants.%Iterate.impl_witness.f4c
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.NewCursor.type => constants.%IntRange.as.Iterate.impl.NewCursor.type
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.NewCursor => constants.%IntRange.as.Iterate.impl.NewCursor
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.Next.type => constants.%IntRange.as.Iterate.impl.Next.type
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.Next => constants.%IntRange.as.Iterate.impl.Next
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @IntRange.as.Iterate.impl.NewCursor(constants.%N.fe9) {
// CHECK:STDOUT:   %N => constants.%N.fe9
// CHECK:STDOUT:   %IntRange => constants.%IntRange.0bb
// CHECK:STDOUT:   %pattern_type.loc10_18 => constants.%pattern_type.711
// CHECK:STDOUT:   %self.param_patt.loc10_18.2 => constants.%self.param_patt.b7f
// CHECK:STDOUT:   %self.patt.loc10_18.2 => constants.%self.patt.835f4
// CHECK:STDOUT:   %Int.loc10_37.1 => constants.%Int.d4bbe0.1
// CHECK:STDOUT:   %.loc10_37.1 => constants.%.c504e9.1
// CHECK:STDOUT:   %pattern_type.loc10_37 => constants.%pattern_type.5515d5.1
// CHECK:STDOUT:   %return.param_patt.loc10_37.2 => constants.%return.param_patt.a51197.1
// CHECK:STDOUT:   %return.patt.loc10_24.2 => constants.%return.patt.740
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @IntRange.as.Iterate.impl.Next(constants.%N.fe9) {
// CHECK:STDOUT:   %N => constants.%N.fe9
// CHECK:STDOUT:   %IntRange => constants.%IntRange.0bb
// CHECK:STDOUT:   %pattern_type.loc11_13 => constants.%pattern_type.711
// CHECK:STDOUT:   %self.param_patt.loc11_13.2 => constants.%self.param_patt.b7f
// CHECK:STDOUT:   %self.patt.loc11_13.2 => constants.%self.patt.835f4
// CHECK:STDOUT:   %Int.loc11_41.1 => constants.%Int.d4bbe0.1
// CHECK:STDOUT:   %pattern_type.loc11_29 => constants.%pattern_type.5515d5.1
// CHECK:STDOUT:   %cursor.param_patt.loc11_29.2 => constants.%cursor.param_patt.a08
// CHECK:STDOUT:   %cursor.patt.loc11_29.2 => constants.%cursor.patt.019
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness => constants.%OptionalStorage.lookup_impl_witness.391
// CHECK:STDOUT:   %OptionalStorage.facet.loc11_72.1 => constants.%OptionalStorage.facet.dc3
// CHECK:STDOUT:   %Optional.loc11_72.1 => constants.%Optional.817
// CHECK:STDOUT:   %.loc11_72.3 => constants.%.26b
// CHECK:STDOUT:   %pattern_type.loc11_72 => constants.%pattern_type.cd2
// CHECK:STDOUT:   %return.param_patt.loc11_72.2 => constants.%return.param_patt.42e
// CHECK:STDOUT:   %return.patt.loc11_44.2 => constants.%return.patt.1c6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @IntRange(constants.%int_32) {
// CHECK:STDOUT:   %N.patt.loc4_17.2 => constants.%N.patt.aa5
// CHECK:STDOUT:   %N.loc4_17.1 => constants.%int_32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %IntRange.Make.type => constants.%IntRange.Make.type.3ab
// CHECK:STDOUT:   %IntRange.Make => constants.%IntRange.Make.582
// CHECK:STDOUT:   %Int.loc22_32.2 => constants.%i32
// CHECK:STDOUT:   %require_complete => constants.%complete_type.f8a
// CHECK:STDOUT:   %IntRange => constants.%IntRange.773
// CHECK:STDOUT:   %IntRange.elem => constants.%IntRange.elem.85f
// CHECK:STDOUT:   %struct_type.start.end => constants.%struct_type.start.end.7e8
// CHECK:STDOUT:   %complete_type.loc24_1.2 => constants.%complete_type.a5c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @IntRange.Make(constants.%int_32) {
// CHECK:STDOUT:   %N => constants.%int_32
// CHECK:STDOUT:   %Int.loc5_28.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type.loc5_16 => constants.%pattern_type.d94
// CHECK:STDOUT:   %start.param_patt.loc5_16.2 => constants.%start.param_patt.2c9
// CHECK:STDOUT:   %start.patt.loc5_16.2 => constants.%start.patt.57a
// CHECK:STDOUT:   %end.param_patt.loc5_34.2 => constants.%end.param_patt.4c3
// CHECK:STDOUT:   %end.patt.loc5_34.2 => constants.%end.patt.9b2
// CHECK:STDOUT:   %IntRange => constants.%IntRange.773
// CHECK:STDOUT:   %.loc5_52.1 => constants.%.bef
// CHECK:STDOUT:   %pattern_type.loc5_52 => constants.%pattern_type.9c3
// CHECK:STDOUT:   %return.param_patt.loc5_52.2 => constants.%return.param_patt.82a
// CHECK:STDOUT:   %return.patt.loc5_49.2 => constants.%return.patt.9e6
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5_16 => constants.%complete_type.f8a
// CHECK:STDOUT:   %require_complete.loc5_49 => constants.%complete_type.a5c
// CHECK:STDOUT:   %struct_type.start.end => constants.%struct_type.start.end.7e8
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.impl_witness.a09
// CHECK:STDOUT:   %Copy.facet => constants.%Copy.facet.b1b
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.c66
// CHECK:STDOUT:   %.loc6_22 => constants.%.0fb
// CHECK:STDOUT:   %impl.elem0.loc6_22.2 => constants.%Int.as.Copy.impl.Op.ec0
// CHECK:STDOUT:   %specific_impl_fn.loc6_22.2 => constants.%Int.as.Copy.impl.Op.specific_fn
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_array_bound.carbon = $generic_array_bound
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %N.patt.aa5: %pattern_type.dc0 = symbolic_binding_pattern N, 0 [symbolic]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N.fe9) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Array.type: type = parameterized_class_name_type @Array [concrete]
// CHECK:STDOUT:   %Array.generic: %Array.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.d23: Core.IntLiteral = symbolic_binding N, 1 [symbolic]
// CHECK:STDOUT:   %Array.f29: type = class_type @Array, @Array(%i32, %N.fe9) [symbolic]
// CHECK:STDOUT:   %pattern_type.41b: type = pattern_type %Array.f29 [symbolic]
// CHECK:STDOUT:   %values.param_patt: %pattern_type.41b = value_param_pattern [symbolic]
// CHECK:STDOUT:   %values.patt: %pattern_type.41b = wrapper_binding_pattern values, %values.param_patt [symbolic]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Sum.type: type = fn_type @Sum [concrete]
// CHECK:STDOUT:   %Sum: %Sum.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %require_complete.daa: <witness> = require_complete_type %Array.f29 [symbolic]
// CHECK:STDOUT:   %sum.patt: %pattern_type.d94 = ref_binding_pattern sum [concrete]
// CHECK:STDOUT:   %sum.var_patt: %pattern_type.d94 = var_pattern %sum.patt [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.2: type = class_type @Int, @Int(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.15c: type = facet_type <@IntFitsIn, @IntFitsIn(%Int.d4bbe0.2) & @AnyInt> [symbolic]
// CHECK:STDOUT:   %From.d68: %facet_type.15c = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.7be: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%To, %From.d68) [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.ff2: %From.as_type.as.ImplicitAs.impl.Convert.type.7be = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.type.200: type = fn_type @Int.as.AnyInt.impl.AsInt, @Int.as.AnyInt.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.663: %Int.as.AnyInt.impl.AsInt.type.200 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.972: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet.972 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ef6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.79d: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %value.patt.1b5: %pattern_type.d94 = value_binding_pattern value [concrete]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.918: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.bad: type = fn_type @Optional.Get, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.Get.494: %Optional.Get.type.bad = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.5ad: type = fn_type @Optional.HasValue, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.343: %Optional.HasValue.type.5ad = struct_value () [symbolic]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.721: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.cef: %T.as_type.as.OptionalStorage.impl.Get.type.721 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.53b: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.ab3: %T.as_type.as.OptionalStorage.impl.Has.type.53b = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.f6b: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.c7b: %T.as_type.as.OptionalStorage.impl.Some.type.f6b = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.667: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.116: %T.as_type.as.OptionalStorage.impl.None.type.667 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.type.cda: type = fn_type @Array.as.Iterate.impl.Next, @Array.as.Iterate.impl(%T.ee8, %N.d23) [symbolic]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.ffe: %Array.as.Iterate.impl.Next.type.cda = struct_value () [symbolic]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.type.22f: type = fn_type @Array.as.Iterate.impl.NewCursor, @Array.as.Iterate.impl(%T.ee8, %N.d23) [symbolic]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.14d: %Array.as.Iterate.impl.NewCursor.type.22f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %Destroy.facet.865: %Destroy.type = facet_value %i32, (%custom_witness.b80ef6.1, %DestroyImpl.impl_witness.6dc) [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %facet_value.f20: %facet_type.130 = facet_value %i32, (%Copy.impl_witness.a09, %custom_witness.b80ef6.1, %DestroyImpl.impl_witness.6dc) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.b7f: <witness> = impl_witness imports.%Iterate.impl_witness_table.d40, @Array.as.Iterate.impl(%facet_value.f20, %N.fe9) [symbolic]
// CHECK:STDOUT:   %Iterate.facet.d62: %Iterate.type = facet_value %Array.f29, (%Iterate.impl_witness.b7f) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.cae: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.d62) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.e02: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.d62) [symbolic]
// CHECK:STDOUT:   %.73b: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.cae, %Iterate.facet.d62 [symbolic]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.type.d8e: type = fn_type @Array.as.Iterate.impl.NewCursor, @Array.as.Iterate.impl(%facet_value.f20, %N.fe9) [symbolic]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.a0d: %Array.as.Iterate.impl.NewCursor.type.d8e = struct_value () [symbolic]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.type.57f: type = fn_type @Array.as.Iterate.impl.Next, @Array.as.Iterate.impl(%facet_value.f20, %N.fe9) [symbolic]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.9fd: %Array.as.Iterate.impl.Next.type.57f = struct_value () [symbolic]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %Array.as.Iterate.impl.NewCursor.a0d, @Array.as.Iterate.impl.NewCursor(%facet_value.f20, %N.fe9) [symbolic]
// CHECK:STDOUT:   %.fa8: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.e02, %Iterate.facet.d62 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.3cb: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.f20) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.12f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.3c6: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.12f = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.c9d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.f19, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.f20) [concrete]
// CHECK:STDOUT:   %MaybeUnformed.c4e: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.865) [concrete]
// CHECK:STDOUT:   %.b31: type = maybe_unformed_type %i32 [concrete]
// CHECK:STDOUT:   %struct_type.value.has_value.e75: type = struct_type {.value: %MaybeUnformed.c4e, .has_value: bool} [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.91f: %Destroy.type = facet_value %DefaultOptionalStorage.3cb, (%custom_witness.b80ef6.8, %DestroyImpl.impl_witness.c9d) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.4ba: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.0b4, @T.as_type.as.OptionalStorage.impl(%facet_value.f20) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.ac5: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.4ba) [concrete]
// CHECK:STDOUT:   %Optional.1ed: type = class_type @Optional, @Optional(%OptionalStorage.facet.ac5) [concrete]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %Array.as.Iterate.impl.Next.9fd, @Array.as.Iterate.impl.Next(%facet_value.f20, %N.fe9) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.b29: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.ac5) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.dcd: %Optional.HasValue.type.b29 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.781: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.ac5) [concrete]
// CHECK:STDOUT:   %Optional.Get.d5a: %Optional.Get.type.781 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.fb0: <specific function> = specific_function %Optional.HasValue.dcd, @Optional.HasValue(%OptionalStorage.facet.ac5) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Optional.Get.d5a, @Optional.Get(%OptionalStorage.facet.ac5) [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.2fb: type = generic_interface_type @AddAssignWith [concrete]
// CHECK:STDOUT:   %AddAssignWith.generic: %AddAssignWith.type.2fb = struct_value () [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.243: type = facet_type <@AddAssignWith, @AddAssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2af437.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %U.4e4: %ImplicitAs.type.2af437.2 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.b43e62.1: type = fn_type @Int.as.AddAssignWith.impl.Op.1, @Int.as.AddAssignWith.impl(%N.fe9, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.6d7097.1: %Int.as.AddAssignWith.impl.Op.type.b43e62.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.b43e62.2: type = fn_type @Int.as.AddAssignWith.impl.Op.2, @Int.as.AddAssignWith.impl(%N.fe9, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.6d7097.2: %Int.as.AddAssignWith.impl.Op.type.b43e62.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.53e: type = facet_type <@IntFitsIn, @IntFitsIn(%i32) & @AnyInt> [concrete]
// CHECK:STDOUT:   %custom_witness.633: <witness> = custom_witness (), @IntFitsIn, @IntFitsIn(%i32) [concrete]
// CHECK:STDOUT:   %AnyInt.impl_witness.ecf: <witness> = impl_witness imports.%AnyInt.impl_witness_table, @Int.as.AnyInt.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.ed4: %facet_type.53e = facet_value %i32, (%custom_witness.633, %AnyInt.impl_witness.ecf) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.69b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.968, @From.as_type.as.ImplicitAs.impl(%int_32, %facet_value.ed4) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.52e: %ImplicitAs.type.c90 = facet_value %i32, (%ImplicitAs.impl_witness.69b) [concrete]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.07a: <witness> = impl_witness imports.%AddAssignWith.impl_witness_table.1b1, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.52e) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.b9a: %AddAssignWith.type.243 = facet_value %i32, (%AddAssignWith.impl_witness.07a) [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.8e4: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%i32, %AddAssignWith.facet.b9a) [concrete]
// CHECK:STDOUT:   %.6af: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.8e4, %AddAssignWith.facet.b9a [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.456d80.1: type = fn_type @Int.as.AddAssignWith.impl.Op.2, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.52e) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.a4fa98.1: %Int.as.AddAssignWith.impl.Op.type.456d80.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.456d80.2: type = fn_type @Int.as.AddAssignWith.impl.Op.1, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.52e) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.a4fa98.2: %Int.as.AddAssignWith.impl.Op.type.456d80.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.73b422.1: <specific function> = specific_function %Int.as.AddAssignWith.impl.Op.a4fa98.2, @Int.as.AddAssignWith.impl.Op.1(%int_32, %ImplicitAs.facet.52e) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.73b422.2: <specific function> = specific_function %Int.as.AddAssignWith.impl.Op.a4fa98.1, @Int.as.AddAssignWith.impl.Op.2(%int_32, %ImplicitAs.facet.52e) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc8_28.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.9: %SubobjectDestroy.WithSelf.Op.type.6870fd.9 = struct_value () [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.b87: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.91f) [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4f4: %SubobjectDestroy.type = facet_value %Optional.1ed, (%custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.42c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.4f4) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c3c: %Destroy.type = facet_value %Optional.1ed, (%custom_witness.b80ef6.9, %DestroyImpl.impl_witness.42c) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.0d7: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.c3c) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c66: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.0fb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c66, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.ec0, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .IntLiteral = %Core.IntLiteral
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Array = %Core.Array
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .Iterate = %Core.Iterate
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .AddAssignWith = %Core.AddAssignWith
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .Copy = %Core.Copy.e5d
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.IntLiteral: type = import_ref Core//prelude/types/int_literal, IntLiteral, loaded [concrete = Core.IntLiteral]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Array: %Array.type = import_ref Core//prelude/types/array, Array, loaded [concrete = constants.%Array.generic]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.94be: @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert.type (%From.as_type.as.ImplicitAs.impl.Convert.type.7be) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert (constants.%From.as_type.as.ImplicitAs.impl.Convert.ff2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.968 = impl_witness_table (%Core.import_ref.94be), @From.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.47b: Core.IntLiteral = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%N (constants.%N.fe9)]
// CHECK:STDOUT:   %Core.import_ref.4c9: @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt.type (%Int.as.AnyInt.impl.AsInt.type.200) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt (constants.%Int.as.AnyInt.impl.AsInt.663)]
// CHECK:STDOUT:   %AnyInt.impl_witness_table = impl_witness_table (%Core.import_ref.47b, %Core.import_ref.4c9), @Int.as.AnyInt.impl [concrete]
// CHECK:STDOUT:   %Core.Iterate: type = import_ref Core//prelude/iterate, Iterate, loaded [concrete = constants.%Iterate.type]
// CHECK:STDOUT:   %Core.import_ref.ee6: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.11d: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.667) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.116)]
// CHECK:STDOUT:   %Core.import_ref.5f2: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.f6b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.c7b)]
// CHECK:STDOUT:   %Core.import_ref.cbc: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.53b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.ab3)]
// CHECK:STDOUT:   %Core.import_ref.59e: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.721) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.cef)]
// CHECK:STDOUT:   %Core.import_ref.0cd = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.0b4 = impl_witness_table (%Core.import_ref.ee6, %Core.import_ref.11d, %Core.import_ref.5f2, %Core.import_ref.cbc, %Core.import_ref.59e, %Core.import_ref.0cd), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.427: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.5ad) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.343)]
// CHECK:STDOUT:   %Core.import_ref.4db: @Optional.%Optional.Get.type (%Optional.Get.type.bad) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.494)]
// CHECK:STDOUT:   %Core.import_ref.5421ff.1 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.a00 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.333: @Array.as.Iterate.impl.%Array.as.Iterate.impl.NewCursor.type (%Array.as.Iterate.impl.NewCursor.type.22f) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @Array.as.Iterate.impl.%Array.as.Iterate.impl.NewCursor (constants.%Array.as.Iterate.impl.NewCursor.14d)]
// CHECK:STDOUT:   %Core.import_ref.e98: @Array.as.Iterate.impl.%Array.as.Iterate.impl.Next.type (%Array.as.Iterate.impl.Next.type.cda) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @Array.as.Iterate.impl.%Array.as.Iterate.impl.Next (constants.%Array.as.Iterate.impl.Next.ffe)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.d40 = impl_witness_table (%Core.import_ref.5421ff.1, %Core.import_ref.a00, %Core.import_ref.333, %Core.import_ref.e98), @Array.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.6ef: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.6ef), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.69bc: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69bc), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.c29a: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.12f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.3c6)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.f19 = impl_witness_table (%Core.import_ref.c29a), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.AddAssignWith: %AddAssignWith.type.2fb = import_ref Core//prelude/operators/arithmetic, AddAssignWith, loaded [concrete = constants.%AddAssignWith.generic]
// CHECK:STDOUT:   %Core.import_ref.50e: @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.type.2 (%Int.as.AddAssignWith.impl.Op.type.b43e62.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.2 (constants.%Int.as.AddAssignWith.impl.Op.6d7097.1)]
// CHECK:STDOUT:   %AddAssignWith.impl_witness_table.1b1 = impl_witness_table (%Core.import_ref.50e), @Int.as.AddAssignWith.impl [concrete]
// CHECK:STDOUT:   %Core.Op.73a: @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.type.1 (%Int.as.AddAssignWith.impl.Op.type.b43e62.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.1 (constants.%Int.as.AddAssignWith.impl.Op.6d7097.2)]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.Copy.e5d: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Sum = %Sum.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Sum.decl: %Sum.type = fn_decl @Sum [concrete = constants.%Sum] {
// CHECK:STDOUT:     %N.patt.loc6_9.1: %pattern_type.dc0 = symbolic_binding_pattern N, 0 [symbolic = %N.patt.loc6_9.2 (constants.%N.patt.aa5)]
// CHECK:STDOUT:     %values.param_patt.loc6_34.1: @Sum.%pattern_type (%pattern_type.41b) = value_param_pattern [symbolic = %values.param_patt.loc6_34.2 (constants.%values.param_patt)]
// CHECK:STDOUT:     %values.patt.loc6_34.1: @Sum.%pattern_type (%pattern_type.41b) = wrapper_binding_pattern values, %values.param_patt.loc6_34.1 [symbolic = %values.patt.loc6_34.2 (constants.%values.patt)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc6_54 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc6_54: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc6_54: Core.Form = init_form %i32.loc6_54 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %.loc6_15: type = splice_block %IntLiteral.ref [concrete = Core.IntLiteral] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %IntLiteral.ref: type = name_ref IntLiteral, imports.%Core.IntLiteral [concrete = Core.IntLiteral]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %N.loc6_9.2: Core.IntLiteral = symbolic_binding N, 0 [symbolic = %N.loc6_9.1 (constants.%N.fe9)]
// CHECK:STDOUT:     %values.param: @Sum.%Array.loc6_48.1 (%Array.f29) = value_param call_param0
// CHECK:STDOUT:     %.loc6_48: type = splice_block %Array.loc6_48.2 [symbolic = %Array.loc6_48.1 (constants.%Array.f29)] {
// CHECK:STDOUT:       %i32.loc6_42: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %N.ref: Core.IntLiteral = name_ref N, %N.loc6_9.2 [symbolic = %N.loc6_9.1 (constants.%N.fe9)]
// CHECK:STDOUT:       %Array.loc6_48.2: type = class_type @Array, @Array(constants.%i32, constants.%N.fe9) [symbolic = %Array.loc6_48.1 (constants.%Array.f29)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %values: @Sum.%Array.loc6_48.1 (%Array.f29) = wrapper_binding values, %values.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Sum(%N.loc6_9.2: Core.IntLiteral) {
// CHECK:STDOUT:   %N.patt.loc6_9.2: %pattern_type.dc0 = symbolic_binding_pattern N, 0 [symbolic = %N.patt.loc6_9.2 (constants.%N.patt.aa5)]
// CHECK:STDOUT:   %N.loc6_9.1: Core.IntLiteral = symbolic_binding N, 0 [symbolic = %N.loc6_9.1 (constants.%N.fe9)]
// CHECK:STDOUT:   %Array.loc6_48.1: type = class_type @Array, @Array(constants.%i32, %N.loc6_9.1) [symbolic = %Array.loc6_48.1 (constants.%Array.f29)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Array.loc6_48.1 [symbolic = %pattern_type (constants.%pattern_type.41b)]
// CHECK:STDOUT:   %values.param_patt.loc6_34.2: @Sum.%pattern_type (%pattern_type.41b) = value_param_pattern [symbolic = %values.param_patt.loc6_34.2 (constants.%values.param_patt)]
// CHECK:STDOUT:   %values.patt.loc6_34.2: @Sum.%pattern_type (%pattern_type.41b) = wrapper_binding_pattern values, %values.param_patt.loc6_34.2 [symbolic = %values.patt.loc6_34.2 (constants.%values.patt)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Array.loc6_48.1 [symbolic = %require_complete (constants.%require_complete.daa)]
// CHECK:STDOUT:   %Iterate.impl_witness: <witness> = impl_witness imports.%Iterate.impl_witness_table.d40, @Array.as.Iterate.impl(constants.%facet_value.f20, %N.loc6_9.1) [symbolic = %Iterate.impl_witness (constants.%Iterate.impl_witness.b7f)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %Array.loc6_48.1, (%Iterate.impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.d62)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.cae)]
// CHECK:STDOUT:   %.loc8_28.15: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc8_28.15 (constants.%.73b)]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.type: type = fn_type @Array.as.Iterate.impl.NewCursor, @Array.as.Iterate.impl(constants.%facet_value.f20, %N.loc6_9.1) [symbolic = %Array.as.Iterate.impl.NewCursor.type (constants.%Array.as.Iterate.impl.NewCursor.type.d8e)]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor: @Sum.%Array.as.Iterate.impl.NewCursor.type (%Array.as.Iterate.impl.NewCursor.type.d8e) = struct_value () [symbolic = %Array.as.Iterate.impl.NewCursor (constants.%Array.as.Iterate.impl.NewCursor.a0d)]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %Array.as.Iterate.impl.NewCursor, @Array.as.Iterate.impl.NewCursor(constants.%facet_value.f20, %N.loc6_9.1) [symbolic = %Array.as.Iterate.impl.NewCursor.specific_fn (constants.%Array.as.Iterate.impl.NewCursor.specific_fn)]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.e02)]
// CHECK:STDOUT:   %.loc8_28.16: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc8_28.16 (constants.%.fa8)]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.type: type = fn_type @Array.as.Iterate.impl.Next, @Array.as.Iterate.impl(constants.%facet_value.f20, %N.loc6_9.1) [symbolic = %Array.as.Iterate.impl.Next.type (constants.%Array.as.Iterate.impl.Next.type.57f)]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next: @Sum.%Array.as.Iterate.impl.Next.type (%Array.as.Iterate.impl.Next.type.57f) = struct_value () [symbolic = %Array.as.Iterate.impl.Next (constants.%Array.as.Iterate.impl.Next.9fd)]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %Array.as.Iterate.impl.Next, @Array.as.Iterate.impl.Next(constants.%facet_value.f20, %N.loc6_9.1) [symbolic = %Array.as.Iterate.impl.Next.specific_fn (constants.%Array.as.Iterate.impl.Next.specific_fn)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%values.param: @Sum.%Array.loc6_48.1 (%Array.f29)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %sum.var: ref %i32 = var_storage %sum.var_patt
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc7: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:     %bound_method.loc7_3.1: <bound method> = bound_method %int_0, %impl.elem0.loc7 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ef6]
// CHECK:STDOUT:     %specific_fn.loc7: <specific function> = specific_function %impl.elem0.loc7, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:     %bound_method.loc7_3.2: <bound method> = bound_method %int_0, %specific_fn.loc7 [concrete = constants.%bound_method.79d]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc7_3.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %.loc7: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.753]
// CHECK:STDOUT:     assign %sum.var, %.loc7
// CHECK:STDOUT:     %i32.loc7: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %sum: ref %i32 = wrapper_binding sum, %sum.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %sum.patt: %pattern_type.d94 = ref_binding_pattern sum [concrete = constants.%sum.patt]
// CHECK:STDOUT:       %sum.var_patt: %pattern_type.d94 = var_pattern %sum.patt [concrete = constants.%sum.var_patt]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %value.patt: %pattern_type.d94 = value_binding_pattern value [concrete = constants.%value.patt.1b5]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %values.ref: @Sum.%Array.loc6_48.1 (%Array.f29) = name_ref values, %values
// CHECK:STDOUT:     %impl.elem2: @Sum.%.loc8_28.15 (%.73b) = impl_witness_access constants.%Iterate.impl_witness.b7f, element2 [symbolic = %Array.as.Iterate.impl.NewCursor (constants.%Array.as.Iterate.impl.NewCursor.a0d)]
// CHECK:STDOUT:     %bound_method.loc8_28.1: <bound method> = bound_method %values.ref, %impl.elem2
// CHECK:STDOUT:     %specific_fn.loc8_28.1: <specific function> = specific_function %impl.elem2, @Array.as.Iterate.impl.NewCursor(constants.%facet_value.f20, constants.%N.fe9) [symbolic = %Array.as.Iterate.impl.NewCursor.specific_fn (constants.%Array.as.Iterate.impl.NewCursor.specific_fn)]
// CHECK:STDOUT:     %bound_method.loc8_28.2: <bound method> = bound_method %values.ref, %specific_fn.loc8_28.1
// CHECK:STDOUT:     %Array.as.Iterate.impl.NewCursor.call: init %i32 = call %bound_method.loc8_28.2(%values.ref)
// CHECK:STDOUT:     %var: ref %i32 = var_storage invalid
// CHECK:STDOUT:     assign %var, %Array.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3: @Sum.%.loc8_28.16 (%.fa8) = impl_witness_access constants.%Iterate.impl_witness.b7f, element3 [symbolic = %Array.as.Iterate.impl.Next (constants.%Array.as.Iterate.impl.Next.9fd)]
// CHECK:STDOUT:     %bound_method.loc8_28.3: <bound method> = bound_method %values.ref, %impl.elem3
// CHECK:STDOUT:     %specific_fn.loc8_28.2: <specific function> = specific_function %impl.elem3, @Array.as.Iterate.impl.Next(constants.%facet_value.f20, constants.%N.fe9) [symbolic = %Array.as.Iterate.impl.Next.specific_fn (constants.%Array.as.Iterate.impl.Next.specific_fn)]
// CHECK:STDOUT:     %bound_method.loc8_28.4: <bound method> = bound_method %values.ref, %specific_fn.loc8_28.2
// CHECK:STDOUT:     %.loc8_28.1: ref %Optional.1ed = temporary_storage
// CHECK:STDOUT:     %Array.as.Iterate.impl.Next.call: init %Optional.1ed to %.loc8_28.1 = call %bound_method.loc8_28.4(%values.ref, %var)
// CHECK:STDOUT:     %.loc8_28.2: ref %Optional.1ed = temporary %.loc8_28.1, %Array.as.Iterate.impl.Next.call
// CHECK:STDOUT:     %.loc8_28.3: %Optional.HasValue.type.b29 = specific_constant imports.%Core.import_ref.427, @Optional(constants.%OptionalStorage.facet.ac5) [concrete = constants.%Optional.HasValue.dcd]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.b29 = name_ref HasValue, %.loc8_28.3 [concrete = constants.%Optional.HasValue.dcd]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc8_28.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.ac5) [concrete = constants.%Optional.HasValue.specific_fn.fb0]
// CHECK:STDOUT:     %bound_method.loc8_28.5: <bound method> = bound_method %.loc8_28.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc8_28.4: %Optional.1ed = acquire_value %.loc8_28.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc8_28.5(%.loc8_28.4)
// CHECK:STDOUT:     %.loc8_28.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc8_28.6: bool = converted %Optional.HasValue.call, %.loc8_28.5
// CHECK:STDOUT:     if %.loc8_28.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc8_28.7: %Optional.Get.type.781 = specific_constant imports.%Core.import_ref.4db, @Optional(constants.%OptionalStorage.facet.ac5) [concrete = constants.%Optional.Get.d5a]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.781 = name_ref Get, %.loc8_28.7 [concrete = constants.%Optional.Get.d5a]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc8_28.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.ac5) [concrete = constants.%Optional.Get.specific_fn]
// CHECK:STDOUT:     %bound_method.loc8_28.6: <bound method> = bound_method %.loc8_28.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc8_28.8: %Optional.1ed = acquire_value %.loc8_28.2
// CHECK:STDOUT:     %Optional.Get.call: init %i32 = call %bound_method.loc8_28.6(%.loc8_28.8)
// CHECK:STDOUT:     %.loc8_28.9: %i32 = value_of_initializer %Optional.Get.call
// CHECK:STDOUT:     %.loc8_28.10: %i32 = converted %Optional.Get.call, %.loc8_28.9
// CHECK:STDOUT:     %i32.loc8: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %value: %i32 = wrapper_binding value, %.loc8_28.10
// CHECK:STDOUT:     %sum.ref.loc8: ref %i32 = name_ref sum, %sum
// CHECK:STDOUT:     %value.ref: %i32 = name_ref value, %value
// CHECK:STDOUT:     %impl.elem0.loc8: %.6af = impl_witness_access constants.%AddAssignWith.impl_witness.07a, element0 [concrete = constants.%Int.as.AddAssignWith.impl.Op.a4fa98.2]
// CHECK:STDOUT:     %bound_method.loc8_36.1: <bound method> = bound_method %sum.ref.loc8, %impl.elem0.loc8
// CHECK:STDOUT:     %specific_fn.loc8_36: <specific function> = specific_function %impl.elem0.loc8, @Int.as.AddAssignWith.impl.Op.1(constants.%int_32, constants.%ImplicitAs.facet.52e) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.73b422.1]
// CHECK:STDOUT:     %bound_method.loc8_36.2: <bound method> = bound_method %sum.ref.loc8, %specific_fn.loc8_36
// CHECK:STDOUT:     %.loc8_36: %Int.as.AddAssignWith.impl.Op.type.456d80.1 = specific_constant imports.%Core.Op.73a, @Int.as.AddAssignWith.impl(constants.%int_32, constants.%ImplicitAs.facet.52e) [concrete = constants.%Int.as.AddAssignWith.impl.Op.a4fa98.1]
// CHECK:STDOUT:     %Op.ref: %Int.as.AddAssignWith.impl.Op.type.456d80.1 = name_ref Op, %.loc8_36 [concrete = constants.%Int.as.AddAssignWith.impl.Op.a4fa98.1]
// CHECK:STDOUT:     %Int.as.AddAssignWith.impl.Op.bound: <bound method> = bound_method %sum.ref.loc8, %Op.ref
// CHECK:STDOUT:     %Int.as.AddAssignWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddAssignWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.52e) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.73b422.2]
// CHECK:STDOUT:     %bound_method.loc8_36.3: <bound method> = bound_method %sum.ref.loc8, %Int.as.AddAssignWith.impl.Op.specific_fn
// CHECK:STDOUT:     %Int.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc8_36.3(%sum.ref.loc8, %value.ref)
// CHECK:STDOUT:     %Destroy.facet.loc8_28.1: %Destroy.type = facet_value constants.%Optional.1ed, (constants.%custom_witness.b80ef6.9, constants.%DestroyImpl.impl_witness.42c) [concrete = constants.%Destroy.facet.c3c]
// CHECK:STDOUT:     %.loc8_28.11: %Destroy.type = converted constants.%Optional.1ed, %Destroy.facet.loc8_28.1 [concrete = constants.%Destroy.facet.c3c]
// CHECK:STDOUT:     %Destroy.facet.loc8_28.2: %Destroy.type = facet_value constants.%Optional.1ed, (constants.%custom_witness.b80ef6.9, constants.%DestroyImpl.impl_witness.42c) [concrete = constants.%Destroy.facet.c3c]
// CHECK:STDOUT:     %.loc8_28.12: %Destroy.type = converted constants.%Optional.1ed, %Destroy.facet.loc8_28.2 [concrete = constants.%Destroy.facet.c3c]
// CHECK:STDOUT:     %SelfDestruct.specific_fn.1: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.c3c) [concrete = constants.%SelfDestruct.specific_fn.0d7]
// CHECK:STDOUT:     %SelfDestruct.call.loc8_28.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc8_28.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc8_28.3: %Destroy.type = facet_value constants.%Optional.1ed, (constants.%custom_witness.b80ef6.9, constants.%DestroyImpl.impl_witness.42c) [concrete = constants.%Destroy.facet.c3c]
// CHECK:STDOUT:     %.loc8_28.13: %Destroy.type = converted constants.%Optional.1ed, %Destroy.facet.loc8_28.3 [concrete = constants.%Destroy.facet.c3c]
// CHECK:STDOUT:     %Destroy.facet.loc8_28.4: %Destroy.type = facet_value constants.%Optional.1ed, (constants.%custom_witness.b80ef6.9, constants.%DestroyImpl.impl_witness.42c) [concrete = constants.%Destroy.facet.c3c]
// CHECK:STDOUT:     %.loc8_28.14: %Destroy.type = converted constants.%Optional.1ed, %Destroy.facet.loc8_28.4 [concrete = constants.%Destroy.facet.c3c]
// CHECK:STDOUT:     %SelfDestruct.specific_fn.2: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.c3c) [concrete = constants.%SelfDestruct.specific_fn.0d7]
// CHECK:STDOUT:     %SelfDestruct.call.loc8_28.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc8_28.2)
// CHECK:STDOUT:     %sum.ref.loc9: ref %i32 = name_ref sum, %sum
// CHECK:STDOUT:     %.loc9: %i32 = acquire_value %sum.ref.loc9
// CHECK:STDOUT:     %impl.elem0.loc9: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:     %bound_method.loc9_10.1: <bound method> = bound_method %.loc9, %impl.elem0.loc9
// CHECK:STDOUT:     %specific_fn.loc9: <specific function> = specific_function %impl.elem0.loc9, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc9_10.2: <bound method> = bound_method %.loc9, %specific_fn.loc9
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc9_10.2(%.loc9)
// CHECK:STDOUT:     return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_28.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.4(%self.param: ref %.b31) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.5(%self.param: ref %MaybeUnformed.c4e) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.6(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.7(%self.param: ref %struct_type.value.has_value.e75) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.8(%self.param: ref %DefaultOptionalStorage.3cb) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_28.2(%self.param: ref %Optional.1ed) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc8_28.1: ref %DefaultOptionalStorage.3cb = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc8_28.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.3cb, (constants.%custom_witness.b80ef6.8, constants.%DestroyImpl.impl_witness.c9d) [concrete = constants.%Destroy.facet.91f]
// CHECK:STDOUT:   %.loc8_28.2: %Destroy.type = converted constants.%DefaultOptionalStorage.3cb, %Destroy.facet.loc8_28.1 [concrete = constants.%Destroy.facet.91f]
// CHECK:STDOUT:   %Destroy.facet.loc8_28.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.3cb, (constants.%custom_witness.b80ef6.8, constants.%DestroyImpl.impl_witness.c9d) [concrete = constants.%Destroy.facet.91f]
// CHECK:STDOUT:   %.loc8_28.3: %Destroy.type = converted constants.%DefaultOptionalStorage.3cb, %Destroy.facet.loc8_28.2 [concrete = constants.%Destroy.facet.91f]
// CHECK:STDOUT:   %SelfDestruct.specific_fn: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.91f) [concrete = constants.%SelfDestruct.specific_fn.b87]
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc8_28.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Sum(constants.%N.fe9) {
// CHECK:STDOUT:   %N.patt.loc6_9.2 => constants.%N.patt.aa5
// CHECK:STDOUT:   %N.loc6_9.1 => constants.%N.fe9
// CHECK:STDOUT:   %Array.loc6_48.1 => constants.%Array.f29
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.41b
// CHECK:STDOUT:   %values.param_patt.loc6_34.2 => constants.%values.param_patt
// CHECK:STDOUT:   %values.patt.loc6_34.2 => constants.%values.patt
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_impl_for_array_of_copyable.carbon = $fail_impl_for_array_of_copyable
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %W: type = class_type @W [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %W.elem: type = unbound_element_type %W, %i32 [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %.fa8: <witness> = impl_self_witness %W, @Copy [symbolic_self]
// CHECK:STDOUT:   %Copy.impl_witness.4d5: <witness> = impl_witness @W.as.Copy.impl.%Copy.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.ad1: type = pattern_type %W [concrete]
// CHECK:STDOUT:   %self.param_patt.f99: %pattern_type.ad1 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.50e: %pattern_type.ad1 = wrapper_binding_pattern self, %self.param_patt.f99 [concrete]
// CHECK:STDOUT:   %.311: Core.Form = init_form %W [concrete]
// CHECK:STDOUT:   %return.param_patt.b55: %pattern_type.ad1 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.f1a: %pattern_type.ad1 = return_slot_pattern %return.param_patt.b55, %W [concrete]
// CHECK:STDOUT:   %W.as.Copy.impl.Op.type: type = fn_type @W.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %W.as.Copy.impl.Op: %W.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.v: type = struct_type {.v: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.b70: <witness> = complete_type_witness %struct_type.v [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.fe9) [symbolic]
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
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %Array.type: type = parameterized_class_name_type @Array [concrete]
// CHECK:STDOUT:   %Array.generic: %Array.type = struct_value () [concrete]
// CHECK:STDOUT:   %Array.416: type = class_type @Array, @Array(%W, %int_2) [concrete]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.918: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.None.type.1de: type = fn_type @Optional.None, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.None.879: %Optional.None.type.1de = struct_value () [symbolic]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.667: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.116: %T.as_type.as.OptionalStorage.impl.None.type.667 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %.Self.frozen: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %.Self.frozen.as_type: type = facet_access_type %.Self.frozen [symbolic_self]
// CHECK:STDOUT:   %Iterate.assoc_type: type = assoc_entity_type @Iterate [concrete]
// CHECK:STDOUT:   %assoc0.5fe: %Iterate.assoc_type = assoc_entity element0, imports.%Core.ElementType [concrete]
// CHECK:STDOUT:   %rewrite.elem0.0c5: %facet_type.130 = rewrite_target %.Self.frozen, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc24_55.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %facet_value.f20: %facet_type.130 = facet_value %i32, (%Copy.impl_witness.a09, %custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc) [concrete]
// CHECK:STDOUT:   %assoc1: %Iterate.assoc_type = assoc_entity element1, imports.%Core.CursorType [concrete]
// CHECK:STDOUT:   %rewrite.elem1.17b: %Destroy.type = rewrite_target %.Self.frozen, @Iterate, element1 [symbolic_self]
// CHECK:STDOUT:   %Destroy.facet.865: %Destroy.type = facet_value %i32, (%custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc) [concrete]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem1.cc0: %Destroy.type = rewrite_target %.Self.d18, @Iterate, element1 [symbolic_self]
// CHECK:STDOUT:   %Iterate_where.type.189: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.f20 and %rewrite.elem1.cc0 = %Destroy.facet.865> [concrete]
// CHECK:STDOUT:   %.04c: <witness> = impl_self_witness %Array.416, @Iterate [symbolic_self]
// CHECK:STDOUT:   %Iterate.impl_witness.3e6: <witness> = impl_witness @Array.as.Iterate.impl.10d.%Iterate.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.24d: type = pattern_type %Array.416 [concrete]
// CHECK:STDOUT:   %self.param_patt.574: %pattern_type.24d = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.f1d: %pattern_type.24d = wrapper_binding_pattern self, %self.param_patt.574 [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.type.ff0: type = fn_type @Array.as.Iterate.impl.NewCursor.loc25 [concrete]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.9d2: %Array.as.Iterate.impl.NewCursor.type.ff0 = struct_value () [concrete]
// CHECK:STDOUT:   %cursor.param_patt.fe1: %pattern_type.d94 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %cursor.patt.386: %pattern_type.d94 = wrapper_binding_pattern cursor, %cursor.param_patt.fe1 [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.3cb: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.f20) [concrete]
// CHECK:STDOUT:   %MaybeUnformed.c4e: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.865) [concrete]
// CHECK:STDOUT:   %.b31: type = maybe_unformed_type %i32 [concrete]
// CHECK:STDOUT:   %struct_type.value.has_value.e75: type = struct_type {.value: %MaybeUnformed.c4e, .has_value: bool} [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.4ba: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.0b4, @T.as_type.as.OptionalStorage.impl(%facet_value.f20) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.ac5: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.4ba) [concrete]
// CHECK:STDOUT:   %Optional.1ed: type = class_type @Optional, @Optional(%OptionalStorage.facet.ac5) [concrete]
// CHECK:STDOUT:   %.902: Core.Form = init_form %Optional.1ed [concrete]
// CHECK:STDOUT:   %pattern_type.76f: type = pattern_type %Optional.1ed [concrete]
// CHECK:STDOUT:   %return.param_patt.6f4: %pattern_type.76f = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.ed9: %pattern_type.76f = return_slot_pattern %return.param_patt.6f4, %Optional.1ed [concrete]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.type.c39: type = fn_type @Array.as.Iterate.impl.Next.loc26 [concrete]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.917: %Array.as.Iterate.impl.Next.type.c39 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ef6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.79d: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %Optional.None.type.9c2: type = fn_type @Optional.None, @Optional(%OptionalStorage.facet.ac5) [concrete]
// CHECK:STDOUT:   %Optional.None.757: %Optional.None.type.9c2 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.None.specific_fn.d1b: <specific function> = specific_function %Optional.None.757, @Optional.None(%OptionalStorage.facet.ac5) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Copy = %Core.Copy.e5d
// CHECK:STDOUT:     .Array = %Core.Array
// CHECK:STDOUT:     .Iterate = %Core.Iterate
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Copy.e5d: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Array: %Array.type = import_ref Core//prelude/types/array, Array, loaded [concrete = constants.%Array.generic]
// CHECK:STDOUT:   %Core.Iterate: type = import_ref Core//prelude/iterate, Iterate, loaded [concrete = constants.%Iterate.type]
// CHECK:STDOUT:   %Core.import_ref.480: %Iterate.assoc_type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc0.5fe]
// CHECK:STDOUT:   %Core.import_ref.2a8: %Iterate.assoc_type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc1]
// CHECK:STDOUT:   %Core.ElementType: %facet_type.130 = import_ref Core//prelude/iterate, ElementType, loaded [concrete = %ElementType]
// CHECK:STDOUT:   %Core.CursorType: %Destroy.type = import_ref Core//prelude/iterate, CursorType, loaded [concrete = %CursorType]
// CHECK:STDOUT:   %Core.import_ref.ee6: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.11d: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.667) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.116)]
// CHECK:STDOUT:   %Core.import_ref.16eb = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.650 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.3cf = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.0cd = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.0b4 = impl_witness_table (%Core.import_ref.ee6, %Core.import_ref.11d, %Core.import_ref.16eb, %Core.import_ref.650, %Core.import_ref.3cf, %Core.import_ref.0cd), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.e69: @Optional.%Optional.None.type (%Optional.None.type.1de) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.None (constants.%Optional.None.879)]
// CHECK:STDOUT:   %ElementType: %facet_type.130 = assoc_const_decl @ElementType [concrete] {}
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %CursorType: %Destroy.type = assoc_const_decl @CursorType [concrete] {}
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .W = %W.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %W.decl: type = class_decl @W [concrete = constants.%W] {} {}
// CHECK:STDOUT:   impl_decl @Array.as.Iterate.impl.10d [concrete] {} {
// CHECK:STDOUT:     %W.ref: type = name_ref W, file.%W.decl [concrete = constants.%W]
// CHECK:STDOUT:     %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:     %Array: type = class_type @Array, @Array(constants.%W, constants.%int_2) [concrete = constants.%Array.416]
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Iterate.ref: type = name_ref Iterate, imports.%Core.Iterate [concrete = constants.%Iterate.type]
// CHECK:STDOUT:     %.Self.frozen: %Iterate.type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:     %base_facet_type = requirement_base_facet_type %Iterate.ref [concrete]
// CHECK:STDOUT:     %.Self.ref.loc24_40: %Iterate.type = name_ref .Self, %.Self.frozen [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:     %.Self.as_type.loc24_40: type = facet_access_type %.Self.ref.loc24_40 [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:     %.loc24_40: type = converted %.Self.ref.loc24_40, %.Self.as_type.loc24_40 [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:     %ElementType.ref: %Iterate.assoc_type = name_ref ElementType, imports.%Core.import_ref.480 [concrete = constants.%assoc0.5fe]
// CHECK:STDOUT:     %rewrite.elem0.loc24_40.1: %facet_type.130 = rewrite_target constants.%.Self.frozen, @Iterate, element0 [symbolic_self = constants.%rewrite.elem0.0c5]
// CHECK:STDOUT:     %i32.loc24_55: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %facet_value: %facet_type.130 = facet_value %i32.loc24_55, (constants.%Copy.impl_witness.a09, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc) [concrete = constants.%facet_value.f20]
// CHECK:STDOUT:     %.loc24_55: %facet_type.130 = converted %i32.loc24_55, %facet_value [concrete = constants.%facet_value.f20]
// CHECK:STDOUT:     %rewrite.loc24_53.1 = requirement_rewrite %rewrite.elem0.loc24_40.1, %.loc24_55 [concrete]
// CHECK:STDOUT:     %.Self.ref.loc24_63: %Iterate.type = name_ref .Self, %.Self.frozen [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:     %.Self.as_type.loc24_63: type = facet_access_type %.Self.ref.loc24_63 [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:     %.loc24_63: type = converted %.Self.ref.loc24_63, %.Self.as_type.loc24_63 [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:     %CursorType.ref: %Iterate.assoc_type = name_ref CursorType, imports.%Core.import_ref.2a8 [concrete = constants.%assoc1]
// CHECK:STDOUT:     %rewrite.elem1.loc24_63.1: %Destroy.type = rewrite_target constants.%.Self.frozen, @Iterate, element1 [symbolic_self = constants.%rewrite.elem1.17b]
// CHECK:STDOUT:     %i32.loc24_77: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Destroy.facet: %Destroy.type = facet_value %i32.loc24_77, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc) [concrete = constants.%Destroy.facet.865]
// CHECK:STDOUT:     %.loc24_77: %Destroy.type = converted %i32.loc24_77, %Destroy.facet [concrete = constants.%Destroy.facet.865]
// CHECK:STDOUT:     %rewrite.loc24_75.1 = requirement_rewrite %rewrite.elem1.loc24_63.1, %.loc24_77 [concrete]
// CHECK:STDOUT:     %rewrite.elem0.loc24_40.2: %facet_type.130 = rewrite_target constants.%.Self.d18, @Iterate, element0 [symbolic_self = constants.%rewrite.elem0.c26]
// CHECK:STDOUT:     %rewrite.loc24_53.2 = requirement_rewrite %rewrite.elem0.loc24_40.2, %.loc24_55 [concrete]
// CHECK:STDOUT:     %rewrite.elem1.loc24_63.2: %Destroy.type = rewrite_target constants.%.Self.d18, @Iterate, element1 [symbolic_self = constants.%rewrite.elem1.cc0]
// CHECK:STDOUT:     %rewrite.loc24_75.2 = requirement_rewrite %rewrite.elem1.loc24_63.2, %.loc24_77 [concrete]
// CHECK:STDOUT:     %.loc24_34: type = where_expr [concrete = constants.%Iterate_where.type.189] {
// CHECK:STDOUT:       %base_facet_type = requirement_base_facet_type %Iterate.ref [concrete]
// CHECK:STDOUT:       %rewrite.loc24_53.2 = requirement_rewrite %rewrite.elem0.loc24_40.2, %.loc24_55 [concrete]
// CHECK:STDOUT:       %rewrite.loc24_75.2 = requirement_rewrite %rewrite.elem1.loc24_63.2, %.loc24_77 [concrete]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc24: <witness> = impl_self_witness @Array.as.Iterate.impl.10d.%Array, @Iterate [symbolic_self = constants.%.04c]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @W.as.Copy.impl: %Self.ref as %Copy.ref {
// CHECK:STDOUT:   %W.as.Copy.impl.Op.decl: %W.as.Copy.impl.Op.type = fn_decl @W.as.Copy.impl.Op [concrete = constants.%W.as.Copy.impl.Op] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.ad1 = value_param_pattern [concrete = constants.%self.param_patt.f99]
// CHECK:STDOUT:     %self.patt: %pattern_type.ad1 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.50e]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.ad1 = out_param_pattern [concrete = constants.%return.param_patt.b55]
// CHECK:STDOUT:     %return.patt: %pattern_type.ad1 = return_slot_pattern %return.param_patt, %Self.ref.loc8_38 [concrete = constants.%return.patt.f1a]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Self.ref.loc8_38: type = name_ref Self, constants.%W [concrete = constants.%W]
// CHECK:STDOUT:     %.loc8_38: Core.Form = init_form %Self.ref.loc8_38 [concrete = constants.%.311]
// CHECK:STDOUT:     %self.param: %W = value_param call_param0
// CHECK:STDOUT:     %Self.ref.loc8_29: type = name_ref Self, constants.%W [concrete = constants.%W]
// CHECK:STDOUT:     %self: %W = wrapper_binding self, %self.param
// CHECK:STDOUT:     %return.param: ref %W = out_param call_param1
// CHECK:STDOUT:     %return: ref %W = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Copy.impl_witness_table = impl_witness_table (%W.as.Copy.impl.Op.decl), @W.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Copy.impl_witness: <witness> = impl_witness %Copy.impl_witness_table [concrete = constants.%Copy.impl_witness.4d5]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Op = %W.as.Copy.impl.Op.decl
// CHECK:STDOUT:   extend %Copy.ref
// CHECK:STDOUT:   witness = %Copy.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @Array.as.Iterate.impl.10d: %Array as %Iterate.ref {
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.decl: %Array.as.Iterate.impl.NewCursor.type.ff0 = fn_decl @Array.as.Iterate.impl.NewCursor.loc25 [concrete = constants.%Array.as.Iterate.impl.NewCursor.9d2] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.24d = value_param_pattern [concrete = constants.%self.param_patt.574]
// CHECK:STDOUT:     %self.patt: %pattern_type.24d = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.f1d]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc25_32: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %self.param: %Array.416 = value_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, @Array.as.Iterate.impl.10d.%Array [concrete = constants.%Array.416]
// CHECK:STDOUT:     %self: %Array.416 = wrapper_binding self, %self.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.decl: %Array.as.Iterate.impl.Next.type.c39 = fn_decl @Array.as.Iterate.impl.Next.loc26 [concrete = constants.%Array.as.Iterate.impl.Next.917] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.24d = value_param_pattern [concrete = constants.%self.param_patt.574]
// CHECK:STDOUT:     %self.patt: %pattern_type.24d = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.f1d]
// CHECK:STDOUT:     %cursor.param_patt: %pattern_type.d94 = ref_param_pattern [concrete = constants.%cursor.param_patt.fe1]
// CHECK:STDOUT:     %cursor.patt: %pattern_type.d94 = wrapper_binding_pattern cursor, %cursor.param_patt [concrete = constants.%cursor.patt.386]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.76f = out_param_pattern [concrete = constants.%return.param_patt.6f4]
// CHECK:STDOUT:     %return.patt: %pattern_type.76f = return_slot_pattern %return.param_patt, %Optional.loc26 [concrete = constants.%return.patt.ed9]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc26: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref.loc26: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %i32.loc26_65: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %OptionalStorage.facet.loc26: %OptionalStorage.type = facet_value %i32.loc26_65, (constants.%OptionalStorage.impl_witness.4ba) [concrete = constants.%OptionalStorage.facet.ac5]
// CHECK:STDOUT:     %.loc26_68.2: %OptionalStorage.type = converted %i32.loc26_65, %OptionalStorage.facet.loc26 [concrete = constants.%OptionalStorage.facet.ac5]
// CHECK:STDOUT:     %Optional.loc26: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.ac5) [concrete = constants.%Optional.1ed]
// CHECK:STDOUT:     %.loc26_68.3: Core.Form = init_form %Optional.loc26 [concrete = constants.%.902]
// CHECK:STDOUT:     %self.param: %Array.416 = value_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, @Array.as.Iterate.impl.10d.%Array [concrete = constants.%Array.416]
// CHECK:STDOUT:     %self: %Array.416 = wrapper_binding self, %self.param
// CHECK:STDOUT:     %cursor.param: ref %i32 = ref_param call_param1
// CHECK:STDOUT:     %i32.loc26_43: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %cursor: ref %i32 = wrapper_binding cursor, %cursor.param
// CHECK:STDOUT:     %return.param: ref %Optional.1ed = out_param call_param2
// CHECK:STDOUT:     %return: ref %Optional.1ed = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Iterate.impl_witness_table = impl_witness_table (%impl_witness_assoc_constant.loc24_34.1, %impl_witness_assoc_constant.loc24_34.2, %Array.as.Iterate.impl.NewCursor.decl, %Array.as.Iterate.impl.Next.decl), @Array.as.Iterate.impl.10d [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness: <witness> = impl_witness %Iterate.impl_witness_table [concrete = constants.%Iterate.impl_witness.3e6]
// CHECK:STDOUT:   %impl_witness_assoc_constant.loc24_34.1: %facet_type.130 = impl_witness_assoc_constant constants.%facet_value.f20 [concrete = constants.%facet_value.f20]
// CHECK:STDOUT:   %impl_witness_assoc_constant.loc24_34.2: %Destroy.type = impl_witness_assoc_constant constants.%Destroy.facet.865 [concrete = constants.%Destroy.facet.865]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .NewCursor = %Array.as.Iterate.impl.NewCursor.decl
// CHECK:STDOUT:   .Next = %Array.as.Iterate.impl.Next.decl
// CHECK:STDOUT:   extend %Iterate.ref
// CHECK:STDOUT:   witness = %Iterate.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @W {
// CHECK:STDOUT:   %field_decl: %W.elem = field_decl v, element0, %i32 [concrete] in {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   impl_decl @W.as.Copy.impl [concrete] {} {
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, constants.%W [concrete = constants.%W]
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Copy.ref: type = name_ref Copy, imports.%Core.Copy.e5d [concrete = constants.%Copy.type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc8: <witness> = impl_self_witness @W.as.Copy.impl.%Self.ref, @Copy [symbolic_self = constants.%.fa8]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.v [concrete = constants.%complete_type.b70]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%W
// CHECK:STDOUT:   .v = %field_decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @W.as.Copy.impl.Op(%self.param: %W) -> out %return.param: %W {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %self.ref: %W = name_ref self, %self
// CHECK:STDOUT:   %v.ref: %W.elem = name_ref v, @W.%field_decl [concrete = @W.%field_decl]
// CHECK:STDOUT:   %.loc8_62.1: ref %i32 = class_element_access %self.ref, element0
// CHECK:STDOUT:   %.loc8_62.2: %i32 = acquire_value %.loc8_62.1
// CHECK:STDOUT:   %.loc8_64.1: %struct_type.v = struct_literal (%.loc8_62.2)
// CHECK:STDOUT:   %impl.elem0: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc8_62.1: <bound method> = bound_method %.loc8_62.2, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_62.2: <bound method> = bound_method %.loc8_62.2, %specific_fn
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc8_62.2(%.loc8_62.2)
// CHECK:STDOUT:   %.loc8_64.2: ref %i32 = class_element_access %return.param, element0
// CHECK:STDOUT:   %.loc8_64.3: init %i32 to %.loc8_64.2 = in_place_init %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %.loc8_64.4: init %W to %return.param = class_init (%.loc8_64.3)
// CHECK:STDOUT:   %.loc8_65: init %W = converted %.loc8_64.1, %.loc8_64.4
// CHECK:STDOUT:   return %.loc8_65 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_55.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_55.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Array.as.Iterate.impl.NewCursor.loc25(%self.param: %Array.416) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc25_46.1: <bound method> = bound_method %int_0, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ef6]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc25_46.2: <bound method> = bound_method %int_0, %specific_fn [concrete = constants.%bound_method.79d]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc25_46.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc25_46: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc25_46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.2(%self.param: ref %.b31) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.3(%self.param: ref %MaybeUnformed.c4e) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.4(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.5(%self.param: ref %struct_type.value.has_value.e75) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.6(%self.param: ref %DefaultOptionalStorage.3cb) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Array.as.Iterate.impl.Next.loc26(%self.param: %Array.416, %cursor.param: ref %i32) -> out %return.param: %Optional.1ed {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Core.ref.loc27: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Optional.ref.loc27: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %i32.loc27: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %OptionalStorage.facet.loc27: %OptionalStorage.type = facet_value %i32.loc27, (constants.%OptionalStorage.impl_witness.4ba) [concrete = constants.%OptionalStorage.facet.ac5]
// CHECK:STDOUT:   %.loc27_29: %OptionalStorage.type = converted %i32.loc27, %OptionalStorage.facet.loc27 [concrete = constants.%OptionalStorage.facet.ac5]
// CHECK:STDOUT:   %Optional.loc27: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.ac5) [concrete = constants.%Optional.1ed]
// CHECK:STDOUT:   %.loc27_30: %Optional.None.type.9c2 = specific_constant imports.%Core.import_ref.e69, @Optional(constants.%OptionalStorage.facet.ac5) [concrete = constants.%Optional.None.757]
// CHECK:STDOUT:   %None.ref: %Optional.None.type.9c2 = name_ref None, %.loc27_30 [concrete = constants.%Optional.None.757]
// CHECK:STDOUT:   %Optional.None.specific_fn: <specific function> = specific_function %None.ref, @Optional.None(constants.%OptionalStorage.facet.ac5) [concrete = constants.%Optional.None.specific_fn.d1b]
// CHECK:STDOUT:   %.loc26_68.1: ref %Optional.1ed = splice_block %return.param {}
// CHECK:STDOUT:   %Optional.None.call: init %Optional.1ed to %.loc26_68.1 = call %Optional.None.specific_fn()
// CHECK:STDOUT:   return %Optional.None.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_81.1(%self.param: ref %struct_type.v) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_81.2(%self.param: ref %W) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- impl_for_array_of_uncopyable.carbon = $impl_for_array_of_uncopyable
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %NC: type = class_type @NC [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %NC.elem: type = unbound_element_type %NC, %i32 [concrete]
// CHECK:STDOUT:   %struct_type.v: type = struct_type {.v: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.b70: <witness> = complete_type_witness %struct_type.v [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %Array.type: type = parameterized_class_name_type @Array [concrete]
// CHECK:STDOUT:   %Array.generic: %Array.type = struct_value () [concrete]
// CHECK:STDOUT:   %Array.a77: type = class_type @Array, @Array(%NC, %int_2) [concrete]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.918: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.bad: type = fn_type @Optional.Get, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.Get.494: %Optional.Get.type.bad = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.5ad: type = fn_type @Optional.HasValue, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.343: %Optional.HasValue.type.5ad = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.None.type.1de: type = fn_type @Optional.None, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.None.879: %Optional.None.type.1de = struct_value () [symbolic]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.721: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.cef: %T.as_type.as.OptionalStorage.impl.Get.type.721 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.53b: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.ab3: %T.as_type.as.OptionalStorage.impl.Has.type.53b = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.667: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.116: %T.as_type.as.OptionalStorage.impl.None.type.667 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %.Self.frozen: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %.Self.frozen.as_type: type = facet_access_type %.Self.frozen [symbolic_self]
// CHECK:STDOUT:   %Iterate.assoc_type: type = assoc_entity_type @Iterate [concrete]
// CHECK:STDOUT:   %assoc0.5fe: %Iterate.assoc_type = assoc_entity element0, imports.%Core.ElementType [concrete]
// CHECK:STDOUT:   %rewrite.elem0.0c5: %facet_type.130 = rewrite_target %.Self.frozen, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_56.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.57f: %facet_type.130 = facet_value %i32, (%custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %assoc1.6e1: %Iterate.assoc_type = assoc_entity element1, imports.%Core.CursorType [concrete]
// CHECK:STDOUT:   %rewrite.elem1.17b: %Destroy.type = rewrite_target %.Self.frozen, @Iterate, element1 [symbolic_self]
// CHECK:STDOUT:   %Destroy.facet.865: %Destroy.type = facet_value %i32, (%custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc) [concrete]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem1.cc0: %Destroy.type = rewrite_target %.Self.d18, @Iterate, element1 [symbolic_self]
// CHECK:STDOUT:   %Iterate_where.type.8fb: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.57f and %rewrite.elem1.cc0 = %Destroy.facet.865> [concrete]
// CHECK:STDOUT:   %.e38: <witness> = impl_self_witness %Array.a77, @Iterate [symbolic_self]
// CHECK:STDOUT:   %Iterate.impl_witness.ea2: <witness> = impl_witness @Array.as.Iterate.impl.e61.%Iterate.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.a80: type = pattern_type %Array.a77 [concrete]
// CHECK:STDOUT:   %self.param_patt.c1b: %pattern_type.a80 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.261: %pattern_type.a80 = wrapper_binding_pattern self, %self.param_patt.c1b [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.type.ff0: type = fn_type @Array.as.Iterate.impl.NewCursor.loc11 [concrete]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.9d2: %Array.as.Iterate.impl.NewCursor.type.ff0 = struct_value () [concrete]
// CHECK:STDOUT:   %cursor.param_patt.fe1: %pattern_type.d94 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %cursor.patt.386: %pattern_type.d94 = wrapper_binding_pattern cursor, %cursor.param_patt.fe1 [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.783: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.57f) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.12f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.3c6: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.12f = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f4d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.f19, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.57f) [concrete]
// CHECK:STDOUT:   %MaybeUnformed.c4e: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.865) [concrete]
// CHECK:STDOUT:   %.b31: type = maybe_unformed_type %i32 [concrete]
// CHECK:STDOUT:   %struct_type.value.has_value.e75: type = struct_type {.value: %MaybeUnformed.c4e, .has_value: bool} [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.7: type = fn_type @SubobjectDestroy.WithSelf.Op.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.7: %SubobjectDestroy.WithSelf.Op.type.6870fd.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.bd7: %Destroy.type = facet_value %DefaultOptionalStorage.783, (%custom_witness.b80ef6.7, %DestroyImpl.impl_witness.f4d) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.1e5: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.0b4, @T.as_type.as.OptionalStorage.impl(%facet_value.57f) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.796: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.1e5) [concrete]
// CHECK:STDOUT:   %Optional.3d1: type = class_type @Optional, @Optional(%OptionalStorage.facet.796) [concrete]
// CHECK:STDOUT:   %.535: Core.Form = init_form %Optional.3d1 [concrete]
// CHECK:STDOUT:   %pattern_type.35b: type = pattern_type %Optional.3d1 [concrete]
// CHECK:STDOUT:   %return.param_patt.29a: %pattern_type.35b = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.d32: %pattern_type.35b = return_slot_pattern %return.param_patt.29a, %Optional.3d1 [concrete]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.type.c39: type = fn_type @Array.as.Iterate.impl.Next.loc12 [concrete]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.917: %Array.as.Iterate.impl.Next.type.c39 = struct_value () [concrete]
// CHECK:STDOUT:   %Iterate.facet.681: %Iterate.type = facet_value %Array.a77, (%Iterate.impl_witness.ea2) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.f19: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.681) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.6de: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.681) [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.972: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet.972 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ef6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.79d: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %Optional.None.type.b38: type = fn_type @Optional.None, @Optional(%OptionalStorage.facet.796) [concrete]
// CHECK:STDOUT:   %Optional.None.73c: %Optional.None.type.b38 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.type.8c7: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.796) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.e9e: %Optional.HasValue.type.8c7 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.bd0: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.796) [concrete]
// CHECK:STDOUT:   %Optional.Get.602: %Optional.Get.type.bd0 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.None.specific_fn.1c2: <specific function> = specific_function %Optional.None.73c, @Optional.None(%OptionalStorage.facet.796) [concrete]
// CHECK:STDOUT:   %a.param_patt: %pattern_type.a80 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type.a80 = wrapper_binding_pattern a, %a.param_patt [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %x.patt.16f: %pattern_type.d94 = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %.b38: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.f19, %Iterate.facet.681 [concrete]
// CHECK:STDOUT:   %.3ac: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.6de, %Iterate.facet.681 [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.17b: <specific function> = specific_function %Optional.HasValue.e9e, @Optional.HasValue(%OptionalStorage.facet.796) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Optional.Get.602, @Optional.Get(%OptionalStorage.facet.796) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc18 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.9: %SubobjectDestroy.WithSelf.Op.type.6870fd.9 = struct_value () [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.e72: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.bd7) [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.2a4: %SubobjectDestroy.type = facet_value %Optional.3d1, (%custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e37: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.2a4) [concrete]
// CHECK:STDOUT:   %Destroy.facet.bd9: %Destroy.type = facet_value %Optional.3d1, (%custom_witness.b80ef6.9, %DestroyImpl.impl_witness.e37) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.489: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.bd9) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Array = %Core.Array
// CHECK:STDOUT:     .Iterate = %Core.Iterate
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Array: %Array.type = import_ref Core//prelude/types/array, Array, loaded [concrete = constants.%Array.generic]
// CHECK:STDOUT:   %Core.Iterate: type = import_ref Core//prelude/iterate, Iterate, loaded [concrete = constants.%Iterate.type]
// CHECK:STDOUT:   %Core.import_ref.480: %Iterate.assoc_type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc0.5fe]
// CHECK:STDOUT:   %Core.import_ref.2a8: %Iterate.assoc_type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc1.6e1]
// CHECK:STDOUT:   %Core.ElementType: %facet_type.130 = import_ref Core//prelude/iterate, ElementType, loaded [concrete = %ElementType]
// CHECK:STDOUT:   %Core.CursorType: %Destroy.type = import_ref Core//prelude/iterate, CursorType, loaded [concrete = %CursorType]
// CHECK:STDOUT:   %Core.import_ref.ee6: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.11d: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.667) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.116)]
// CHECK:STDOUT:   %Core.import_ref.16eb = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.cbc: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.53b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.ab3)]
// CHECK:STDOUT:   %Core.import_ref.59e: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.721) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.cef)]
// CHECK:STDOUT:   %Core.import_ref.0cd = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.0b4 = impl_witness_table (%Core.import_ref.ee6, %Core.import_ref.11d, %Core.import_ref.16eb, %Core.import_ref.cbc, %Core.import_ref.59e, %Core.import_ref.0cd), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.e69: @Optional.%Optional.None.type (%Optional.None.type.1de) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.None (constants.%Optional.None.879)]
// CHECK:STDOUT:   %Core.import_ref.427: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.5ad) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.343)]
// CHECK:STDOUT:   %Core.import_ref.4db: @Optional.%Optional.Get.type (%Optional.Get.type.bad) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.494)]
// CHECK:STDOUT:   %ElementType: %facet_type.130 = assoc_const_decl @ElementType [concrete] {}
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %CursorType: %Destroy.type = assoc_const_decl @CursorType [concrete] {}
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.c29: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.12f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.3c6)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.f19 = impl_witness_table (%Core.import_ref.c29), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .NC = %NC.decl
// CHECK:STDOUT:     .Use = %Use.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %NC.decl: type = class_decl @NC [concrete = constants.%NC] {} {}
// CHECK:STDOUT:   impl_decl @Array.as.Iterate.impl.e61 [concrete] {} {
// CHECK:STDOUT:     %NC.ref: type = name_ref NC, file.%NC.decl [concrete = constants.%NC]
// CHECK:STDOUT:     %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:     %Array: type = class_type @Array, @Array(constants.%NC, constants.%int_2) [concrete = constants.%Array.a77]
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Iterate.ref: type = name_ref Iterate, imports.%Core.Iterate [concrete = constants.%Iterate.type]
// CHECK:STDOUT:     %.Self.frozen: %Iterate.type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:     %base_facet_type = requirement_base_facet_type %Iterate.ref [concrete]
// CHECK:STDOUT:     %.Self.ref.loc10_41: %Iterate.type = name_ref .Self, %.Self.frozen [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:     %.Self.as_type.loc10_41: type = facet_access_type %.Self.ref.loc10_41 [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:     %.loc10_41: type = converted %.Self.ref.loc10_41, %.Self.as_type.loc10_41 [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:     %ElementType.ref: %Iterate.assoc_type = name_ref ElementType, imports.%Core.import_ref.480 [concrete = constants.%assoc0.5fe]
// CHECK:STDOUT:     %rewrite.elem0.loc10_41.1: %facet_type.130 = rewrite_target constants.%.Self.frozen, @Iterate, element0 [symbolic_self = constants.%rewrite.elem0.0c5]
// CHECK:STDOUT:     %i32.loc10_56: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %facet_value: %facet_type.130 = facet_value %i32.loc10_56, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%Copy.impl_witness.a09) [concrete = constants.%facet_value.57f]
// CHECK:STDOUT:     %.loc10_56: %facet_type.130 = converted %i32.loc10_56, %facet_value [concrete = constants.%facet_value.57f]
// CHECK:STDOUT:     %rewrite.loc10_54.1 = requirement_rewrite %rewrite.elem0.loc10_41.1, %.loc10_56 [concrete]
// CHECK:STDOUT:     %.Self.ref.loc10_64: %Iterate.type = name_ref .Self, %.Self.frozen [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:     %.Self.as_type.loc10_64: type = facet_access_type %.Self.ref.loc10_64 [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:     %.loc10_64: type = converted %.Self.ref.loc10_64, %.Self.as_type.loc10_64 [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:     %CursorType.ref: %Iterate.assoc_type = name_ref CursorType, imports.%Core.import_ref.2a8 [concrete = constants.%assoc1.6e1]
// CHECK:STDOUT:     %rewrite.elem1.loc10_64.1: %Destroy.type = rewrite_target constants.%.Self.frozen, @Iterate, element1 [symbolic_self = constants.%rewrite.elem1.17b]
// CHECK:STDOUT:     %i32.loc10_78: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Destroy.facet: %Destroy.type = facet_value %i32.loc10_78, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc) [concrete = constants.%Destroy.facet.865]
// CHECK:STDOUT:     %.loc10_78: %Destroy.type = converted %i32.loc10_78, %Destroy.facet [concrete = constants.%Destroy.facet.865]
// CHECK:STDOUT:     %rewrite.loc10_76.1 = requirement_rewrite %rewrite.elem1.loc10_64.1, %.loc10_78 [concrete]
// CHECK:STDOUT:     %rewrite.elem0.loc10_41.2: %facet_type.130 = rewrite_target constants.%.Self.d18, @Iterate, element0 [symbolic_self = constants.%rewrite.elem0.c26]
// CHECK:STDOUT:     %rewrite.loc10_54.2 = requirement_rewrite %rewrite.elem0.loc10_41.2, %.loc10_56 [concrete]
// CHECK:STDOUT:     %rewrite.elem1.loc10_64.2: %Destroy.type = rewrite_target constants.%.Self.d18, @Iterate, element1 [symbolic_self = constants.%rewrite.elem1.cc0]
// CHECK:STDOUT:     %rewrite.loc10_76.2 = requirement_rewrite %rewrite.elem1.loc10_64.2, %.loc10_78 [concrete]
// CHECK:STDOUT:     %.loc10_35: type = where_expr [concrete = constants.%Iterate_where.type.8fb] {
// CHECK:STDOUT:       %base_facet_type = requirement_base_facet_type %Iterate.ref [concrete]
// CHECK:STDOUT:       %rewrite.loc10_54.2 = requirement_rewrite %rewrite.elem0.loc10_41.2, %.loc10_56 [concrete]
// CHECK:STDOUT:       %rewrite.loc10_76.2 = requirement_rewrite %rewrite.elem1.loc10_64.2, %.loc10_78 [concrete]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc10: <witness> = impl_self_witness @Array.as.Iterate.impl.e61.%Array, @Iterate [symbolic_self = constants.%.e38]
// CHECK:STDOUT:   %Use.decl: %Use.type = fn_decl @Use [concrete = constants.%Use] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.a80 = value_param_pattern [concrete = constants.%a.param_patt]
// CHECK:STDOUT:     %a.patt: %pattern_type.a80 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %a.param: %Array.a77 = value_param call_param0
// CHECK:STDOUT:     %.loc17: type = splice_block %Array [concrete = constants.%Array.a77] {
// CHECK:STDOUT:       %NC.ref: type = name_ref NC, file.%NC.decl [concrete = constants.%NC]
// CHECK:STDOUT:       %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:       %Array: type = class_type @Array, @Array(constants.%NC, constants.%int_2) [concrete = constants.%Array.a77]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Array.a77 = wrapper_binding a, %a.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @Array.as.Iterate.impl.e61: %Array as %Iterate.ref {
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.decl: %Array.as.Iterate.impl.NewCursor.type.ff0 = fn_decl @Array.as.Iterate.impl.NewCursor.loc11 [concrete = constants.%Array.as.Iterate.impl.NewCursor.9d2] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.a80 = value_param_pattern [concrete = constants.%self.param_patt.c1b]
// CHECK:STDOUT:     %self.patt: %pattern_type.a80 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.261]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc11_32: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %self.param: %Array.a77 = value_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, @Array.as.Iterate.impl.e61.%Array [concrete = constants.%Array.a77]
// CHECK:STDOUT:     %self: %Array.a77 = wrapper_binding self, %self.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.decl: %Array.as.Iterate.impl.Next.type.c39 = fn_decl @Array.as.Iterate.impl.Next.loc12 [concrete = constants.%Array.as.Iterate.impl.Next.917] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.a80 = value_param_pattern [concrete = constants.%self.param_patt.c1b]
// CHECK:STDOUT:     %self.patt: %pattern_type.a80 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.261]
// CHECK:STDOUT:     %cursor.param_patt: %pattern_type.d94 = ref_param_pattern [concrete = constants.%cursor.param_patt.fe1]
// CHECK:STDOUT:     %cursor.patt: %pattern_type.d94 = wrapper_binding_pattern cursor, %cursor.param_patt [concrete = constants.%cursor.patt.386]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.35b = out_param_pattern [concrete = constants.%return.param_patt.29a]
// CHECK:STDOUT:     %return.patt: %pattern_type.35b = return_slot_pattern %return.param_patt, %Optional.loc12 [concrete = constants.%return.patt.d32]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref.loc12: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %i32.loc12_65: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %OptionalStorage.facet.loc12: %OptionalStorage.type = facet_value %i32.loc12_65, (constants.%OptionalStorage.impl_witness.1e5) [concrete = constants.%OptionalStorage.facet.796]
// CHECK:STDOUT:     %.loc12_68.2: %OptionalStorage.type = converted %i32.loc12_65, %OptionalStorage.facet.loc12 [concrete = constants.%OptionalStorage.facet.796]
// CHECK:STDOUT:     %Optional.loc12: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.796) [concrete = constants.%Optional.3d1]
// CHECK:STDOUT:     %.loc12_68.3: Core.Form = init_form %Optional.loc12 [concrete = constants.%.535]
// CHECK:STDOUT:     %self.param: %Array.a77 = value_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, @Array.as.Iterate.impl.e61.%Array [concrete = constants.%Array.a77]
// CHECK:STDOUT:     %self: %Array.a77 = wrapper_binding self, %self.param
// CHECK:STDOUT:     %cursor.param: ref %i32 = ref_param call_param1
// CHECK:STDOUT:     %i32.loc12_43: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %cursor: ref %i32 = wrapper_binding cursor, %cursor.param
// CHECK:STDOUT:     %return.param: ref %Optional.3d1 = out_param call_param2
// CHECK:STDOUT:     %return: ref %Optional.3d1 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Iterate.impl_witness_table = impl_witness_table (%impl_witness_assoc_constant.loc10_35.1, %impl_witness_assoc_constant.loc10_35.2, %Array.as.Iterate.impl.NewCursor.decl, %Array.as.Iterate.impl.Next.decl), @Array.as.Iterate.impl.e61 [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness: <witness> = impl_witness %Iterate.impl_witness_table [concrete = constants.%Iterate.impl_witness.ea2]
// CHECK:STDOUT:   %impl_witness_assoc_constant.loc10_35.1: %facet_type.130 = impl_witness_assoc_constant constants.%facet_value.57f [concrete = constants.%facet_value.57f]
// CHECK:STDOUT:   %impl_witness_assoc_constant.loc10_35.2: %Destroy.type = impl_witness_assoc_constant constants.%Destroy.facet.865 [concrete = constants.%Destroy.facet.865]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .NewCursor = %Array.as.Iterate.impl.NewCursor.decl
// CHECK:STDOUT:   .Next = %Array.as.Iterate.impl.Next.decl
// CHECK:STDOUT:   extend %Iterate.ref
// CHECK:STDOUT:   witness = %Iterate.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @NC {
// CHECK:STDOUT:   %field_decl: %NC.elem = field_decl v, element0, %i32 [concrete] in {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.v [concrete = constants.%complete_type.b70]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%NC
// CHECK:STDOUT:   .v = %field_decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_56.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_56.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Array.as.Iterate.impl.NewCursor.loc11(%self.param: %Array.a77) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc11_46.1: <bound method> = bound_method %int_0, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ef6]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc11_46.2: <bound method> = bound_method %int_0, %specific_fn [concrete = constants.%bound_method.79d]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc11_46.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc11_46: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc11_46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.2(%self.param: ref %.b31) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.3(%self.param: ref %MaybeUnformed.c4e) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.4(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.5(%self.param: ref %struct_type.value.has_value.e75) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.6(%self.param: ref %DefaultOptionalStorage.783) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Array.as.Iterate.impl.Next.loc12(%self.param: %Array.a77, %cursor.param: ref %i32) -> out %return.param: %Optional.3d1 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Core.ref.loc13: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Optional.ref.loc13: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %i32.loc13: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %OptionalStorage.facet.loc13: %OptionalStorage.type = facet_value %i32.loc13, (constants.%OptionalStorage.impl_witness.1e5) [concrete = constants.%OptionalStorage.facet.796]
// CHECK:STDOUT:   %.loc13_29: %OptionalStorage.type = converted %i32.loc13, %OptionalStorage.facet.loc13 [concrete = constants.%OptionalStorage.facet.796]
// CHECK:STDOUT:   %Optional.loc13: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.796) [concrete = constants.%Optional.3d1]
// CHECK:STDOUT:   %.loc13_30: %Optional.None.type.b38 = specific_constant imports.%Core.import_ref.e69, @Optional(constants.%OptionalStorage.facet.796) [concrete = constants.%Optional.None.73c]
// CHECK:STDOUT:   %None.ref: %Optional.None.type.b38 = name_ref None, %.loc13_30 [concrete = constants.%Optional.None.73c]
// CHECK:STDOUT:   %Optional.None.specific_fn: <specific function> = specific_function %None.ref, @Optional.None(constants.%OptionalStorage.facet.796) [concrete = constants.%Optional.None.specific_fn.1c2]
// CHECK:STDOUT:   %.loc12_68.1: ref %Optional.3d1 = splice_block %return.param {}
// CHECK:STDOUT:   %Optional.None.call: init %Optional.3d1 to %.loc12_68.1 = call %Optional.None.specific_fn()
// CHECK:STDOUT:   return %Optional.None.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use(%a.param: %Array.a77) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = value_binding_pattern x [concrete = constants.%x.patt.16f]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %a.ref: %Array.a77 = name_ref a, %a
// CHECK:STDOUT:   %impl.elem2: %.b38 = impl_witness_access constants.%Iterate.impl_witness.ea2, element2 [concrete = constants.%Array.as.Iterate.impl.NewCursor.9d2]
// CHECK:STDOUT:   %bound_method.loc18_26.1: <bound method> = bound_method %a.ref, %impl.elem2
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.call: init %i32 = call %bound_method.loc18_26.1(%a.ref)
// CHECK:STDOUT:   %var: ref %i32 = var_storage invalid
// CHECK:STDOUT:   assign %var, %Array.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.3ac = impl_witness_access constants.%Iterate.impl_witness.ea2, element3 [concrete = constants.%Array.as.Iterate.impl.Next.917]
// CHECK:STDOUT:   %bound_method.loc18_26.2: <bound method> = bound_method %a.ref, %impl.elem3
// CHECK:STDOUT:   %.loc18_26.1: ref %Optional.3d1 = temporary_storage
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.call: init %Optional.3d1 to %.loc18_26.1 = call %bound_method.loc18_26.2(%a.ref, %var)
// CHECK:STDOUT:   %.loc18_26.2: ref %Optional.3d1 = temporary %.loc18_26.1, %Array.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc18_26.3: %Optional.HasValue.type.8c7 = specific_constant imports.%Core.import_ref.427, @Optional(constants.%OptionalStorage.facet.796) [concrete = constants.%Optional.HasValue.e9e]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.8c7 = name_ref HasValue, %.loc18_26.3 [concrete = constants.%Optional.HasValue.e9e]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc18_26.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.796) [concrete = constants.%Optional.HasValue.specific_fn.17b]
// CHECK:STDOUT:   %bound_method.loc18_26.3: <bound method> = bound_method %.loc18_26.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc18_26.4: %Optional.3d1 = acquire_value %.loc18_26.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc18_26.3(%.loc18_26.4)
// CHECK:STDOUT:   %.loc18_26.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc18_26.6: bool = converted %Optional.HasValue.call, %.loc18_26.5
// CHECK:STDOUT:   if %.loc18_26.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc18_26.7: %Optional.Get.type.bd0 = specific_constant imports.%Core.import_ref.4db, @Optional(constants.%OptionalStorage.facet.796) [concrete = constants.%Optional.Get.602]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.bd0 = name_ref Get, %.loc18_26.7 [concrete = constants.%Optional.Get.602]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc18_26.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.796) [concrete = constants.%Optional.Get.specific_fn]
// CHECK:STDOUT:   %bound_method.loc18_26.4: <bound method> = bound_method %.loc18_26.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc18_26.8: %Optional.3d1 = acquire_value %.loc18_26.2
// CHECK:STDOUT:   %Optional.Get.call: init %i32 = call %bound_method.loc18_26.4(%.loc18_26.8)
// CHECK:STDOUT:   %.loc18_26.9: %i32 = value_of_initializer %Optional.Get.call
// CHECK:STDOUT:   %.loc18_26.10: %i32 = converted %Optional.Get.call, %.loc18_26.9
// CHECK:STDOUT:   %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %x: %i32 = wrapper_binding x, %.loc18_26.10
// CHECK:STDOUT:   %Destroy.facet.loc18_26.1: %Destroy.type = facet_value constants.%Optional.3d1, (constants.%custom_witness.b80ef6.9, constants.%DestroyImpl.impl_witness.e37) [concrete = constants.%Destroy.facet.bd9]
// CHECK:STDOUT:   %.loc18_26.11: %Destroy.type = converted constants.%Optional.3d1, %Destroy.facet.loc18_26.1 [concrete = constants.%Destroy.facet.bd9]
// CHECK:STDOUT:   %Destroy.facet.loc18_26.2: %Destroy.type = facet_value constants.%Optional.3d1, (constants.%custom_witness.b80ef6.9, constants.%DestroyImpl.impl_witness.e37) [concrete = constants.%Destroy.facet.bd9]
// CHECK:STDOUT:   %.loc18_26.12: %Destroy.type = converted constants.%Optional.3d1, %Destroy.facet.loc18_26.2 [concrete = constants.%Destroy.facet.bd9]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.1: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.bd9) [concrete = constants.%SelfDestruct.specific_fn.489]
// CHECK:STDOUT:   %SelfDestruct.call.loc18_26.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc18_26.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc18_26.3: %Destroy.type = facet_value constants.%Optional.3d1, (constants.%custom_witness.b80ef6.9, constants.%DestroyImpl.impl_witness.e37) [concrete = constants.%Destroy.facet.bd9]
// CHECK:STDOUT:   %.loc18_26.13: %Destroy.type = converted constants.%Optional.3d1, %Destroy.facet.loc18_26.3 [concrete = constants.%Destroy.facet.bd9]
// CHECK:STDOUT:   %Destroy.facet.loc18_26.4: %Destroy.type = facet_value constants.%Optional.3d1, (constants.%custom_witness.b80ef6.9, constants.%DestroyImpl.impl_witness.e37) [concrete = constants.%Destroy.facet.bd9]
// CHECK:STDOUT:   %.loc18_26.14: %Destroy.type = converted constants.%Optional.3d1, %Destroy.facet.loc18_26.4 [concrete = constants.%Destroy.facet.bd9]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.bd9) [concrete = constants.%SelfDestruct.specific_fn.489]
// CHECK:STDOUT:   %SelfDestruct.call.loc18_26.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc18_26.2)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18(%self.param: ref %Optional.3d1) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc18_26.1: ref %DefaultOptionalStorage.783 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc18_26.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.783, (constants.%custom_witness.b80ef6.7, constants.%DestroyImpl.impl_witness.f4d) [concrete = constants.%Destroy.facet.bd7]
// CHECK:STDOUT:   %.loc18_26.2: %Destroy.type = converted constants.%DefaultOptionalStorage.783, %Destroy.facet.loc18_26.1 [concrete = constants.%Destroy.facet.bd7]
// CHECK:STDOUT:   %Destroy.facet.loc18_26.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.783, (constants.%custom_witness.b80ef6.7, constants.%DestroyImpl.impl_witness.f4d) [concrete = constants.%Destroy.facet.bd7]
// CHECK:STDOUT:   %.loc18_26.3: %Destroy.type = converted constants.%DefaultOptionalStorage.783, %Destroy.facet.loc18_26.2 [concrete = constants.%Destroy.facet.bd7]
// CHECK:STDOUT:   %SelfDestruct.specific_fn: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.bd7) [concrete = constants.%SelfDestruct.specific_fn.e72]
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc18_26.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_82.1(%self.param: ref %struct_type.v) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_82.2(%self.param: ref %NC) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- trivial.carbon = $trivial
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %y.patt: %pattern_type.dc0 = symbolic_binding_pattern y, 0 [symbolic]
// CHECK:STDOUT:   %y: Core.IntLiteral = symbolic_binding y, 0 [symbolic]
// CHECK:STDOUT:   %Read.type: type = fn_type @Read [concrete]
// CHECK:STDOUT:   %Read: %Read.type = struct_value () [concrete]
// CHECK:STDOUT:   %IntRange.type: type = parameterized_class_name_type @IntRange [concrete]
// CHECK:STDOUT:   %IntRange.generic: %IntRange.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %N.patt: %pattern_type.dc0 = symbolic_binding_pattern N, 0 [symbolic]
// CHECK:STDOUT:   %struct_type.start.end.fc0: type = struct_type {.start: %Int.d4bbe0.1, .end: %Int.d4bbe0.1} [symbolic]
// CHECK:STDOUT:   %complete_type.ae3: <witness> = complete_type_witness %struct_type.start.end.fc0 [symbolic]
// CHECK:STDOUT:   %IntRange.0bb: type = class_type @IntRange, @IntRange(%N) [symbolic]
// CHECK:STDOUT:   %IntRange.elem.945: type = unbound_element_type %IntRange.0bb, %Int.d4bbe0.1 [symbolic]
// CHECK:STDOUT:   %require_complete.d0a0eb.1: <witness> = require_complete_type %Int.d4bbe0.1 [symbolic]
// CHECK:STDOUT:   %IntRange.Make.type.120: type = fn_type @IntRange.Make, @IntRange(%N) [symbolic]
// CHECK:STDOUT:   %IntRange.Make.646: %IntRange.Make.type.120 = struct_value () [symbolic]
// CHECK:STDOUT:   %pattern_type.711: type = pattern_type %IntRange.0bb [symbolic]
// CHECK:STDOUT:   %return.param_patt.53d: %pattern_type.711 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.9da: %pattern_type.711 = return_slot_pattern %return.param_patt.53d, invalid [symbolic]
// CHECK:STDOUT:   %.147: Core.Form = init_form %IntRange.0bb [symbolic]
// CHECK:STDOUT:   %pattern_type.5515d5.1: type = pattern_type %Int.d4bbe0.1 [symbolic]
// CHECK:STDOUT:   %end.param_patt.dde: %pattern_type.5515d5.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %end.patt.962: %pattern_type.5515d5.1 = wrapper_binding_pattern end, %end.param_patt.dde [symbolic]
// CHECK:STDOUT:   %start.param_patt: %pattern_type.5515d5.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %start.patt: %pattern_type.5515d5.1 = wrapper_binding_pattern start, %start.param_patt [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.923: <witness> = lookup_impl_witness %Int.d4bbe0.1, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %Int.d4bbe0.1, (%Copy.lookup_impl_witness.923) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7a4: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %.9f4: type = fn_type_with_self_type %Copy.WithSelf.Op.type.7a4, %Copy.facet [symbolic]
// CHECK:STDOUT:   %impl.elem0.629: %.9f4 = impl_witness_access %Copy.lookup_impl_witness.923, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.8f6: <specific function> = specific_impl_function %impl.elem0.629, @Copy.WithSelf.Op(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %require_complete.cca: <witness> = require_complete_type %IntRange.0bb [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %IntRange.773: type = class_type @IntRange, @IntRange(%int_32) [concrete]
// CHECK:STDOUT:   %IntRange.Make.type.3ab: type = fn_type @IntRange.Make, @IntRange(%int_32) [concrete]
// CHECK:STDOUT:   %IntRange.Make.582: %IntRange.Make.type.3ab = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %IntRange.elem.85f: type = unbound_element_type %IntRange.773, %i32 [concrete]
// CHECK:STDOUT:   %struct_type.start.end.7e8: type = struct_type {.start: %i32, .end: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.a5c: <witness> = complete_type_witness %struct_type.start.end.7e8 [concrete]
// CHECK:STDOUT:   %pattern_type.9c3: type = pattern_type %IntRange.773 [concrete]
// CHECK:STDOUT:   %x.patt: %pattern_type.9c3 = ref_binding_pattern x [concrete]
// CHECK:STDOUT:   %x.var_patt: %pattern_type.9c3 = var_pattern %x.patt [concrete]
// CHECK:STDOUT:   %Range.type: type = fn_type @Range [concrete]
// CHECK:STDOUT:   %Range: %Range.type = struct_value () [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %y, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %y, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method(%y) [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.IntRange: %IntRange.type = import_ref Main//lib, IntRange, loaded [concrete = constants.%IntRange.generic]
// CHECK:STDOUT:   %Main.Range: %Range.type = import_ref Main//lib, Range, loaded [concrete = constants.%Range]
// CHECK:STDOUT:   %Core.048aa3.1: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .IntLiteral = %Core.IntLiteral
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.IntLiteral: type = import_ref Core//prelude/types/int_literal, IntLiteral, loaded [concrete = Core.IntLiteral]
// CHECK:STDOUT:   %Main.import_ref.6b552a.1: Core.IntLiteral = import_ref Main//lib, loc4_17, loaded [symbolic = @IntRange.%N (constants.%N)]
// CHECK:STDOUT:   %Main.import_ref.1f6: <witness> = import_ref Main//lib, loc24_1, loaded [symbolic = @IntRange.%complete_type (constants.%complete_type.ae3)]
// CHECK:STDOUT:   %Main.import_ref.b1d = import_ref Main//lib, inst{{[0-9A-F]+}} [no loc], unloaded
// CHECK:STDOUT:   %Main.import_ref.a59 = import_ref Main//lib, loc5_57, unloaded
// CHECK:STDOUT:   %Main.import_ref.799 = import_ref Main//lib, loc22_20, unloaded
// CHECK:STDOUT:   %Main.import_ref.546 = import_ref Main//lib, loc23_18, unloaded
// CHECK:STDOUT:   %Main.import_ref.6b552a.2: Core.IntLiteral = import_ref Main//lib, loc4_17, loaded [symbolic = @IntRange.%N (constants.%N)]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .IntRange = imports.%Main.IntRange
// CHECK:STDOUT:     .Range = imports.%Main.Range
// CHECK:STDOUT:     .Core = imports.%Core.048aa3.1
// CHECK:STDOUT:     .Read = %Read.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %default.import = import <none>
// CHECK:STDOUT:   %Read.decl: %Read.type = fn_decl @Read [concrete = constants.%Read] {
// CHECK:STDOUT:     %y.patt.loc4_18.1: %pattern_type.dc0 = symbolic_binding_pattern y, 0 [symbolic = %y.patt.loc4_18.2 (constants.%y.patt)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc4: type = splice_block %IntLiteral.ref [concrete = Core.IntLiteral] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core.048aa3.1 [concrete = imports.%Core.048aa3.1]
// CHECK:STDOUT:       %IntLiteral.ref: type = name_ref IntLiteral, imports.%Core.IntLiteral [concrete = Core.IntLiteral]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %y.loc4_18.2: Core.IntLiteral = symbolic_binding y, 0 [symbolic = %y.loc4_18.1 (constants.%y)]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @IntRange(imports.%Main.import_ref.6b552a.2: Core.IntLiteral) [from "lib.carbon"] {
// CHECK:STDOUT:   %N.patt: %pattern_type.dc0 = symbolic_binding_pattern N, 0 [symbolic = %N.patt (constants.%N.patt)]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic = %N (constants.%N)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %IntRange.Make.type: type = fn_type @IntRange.Make, @IntRange(%N) [symbolic = %IntRange.Make.type (constants.%IntRange.Make.type.120)]
// CHECK:STDOUT:   %IntRange.Make: @IntRange.%IntRange.Make.type (%IntRange.Make.type.120) = struct_value () [symbolic = %IntRange.Make (constants.%IntRange.Make.646)]
// CHECK:STDOUT:   %Int: type = class_type @Int, @Int(%N) [symbolic = %Int (constants.%Int.d4bbe0.1)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Int [symbolic = %require_complete (constants.%require_complete.d0a0eb.1)]
// CHECK:STDOUT:   %IntRange: type = class_type @IntRange, @IntRange(%N) [symbolic = %IntRange (constants.%IntRange.0bb)]
// CHECK:STDOUT:   %IntRange.elem: type = unbound_element_type %IntRange, %Int [symbolic = %IntRange.elem (constants.%IntRange.elem.945)]
// CHECK:STDOUT:   %struct_type.start.end: type = struct_type {.start: @IntRange.%Int (%Int.d4bbe0.1), .end: @IntRange.%Int (%Int.d4bbe0.1)} [symbolic = %struct_type.start.end (constants.%struct_type.start.end.fc0)]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %struct_type.start.end [symbolic = %complete_type (constants.%complete_type.ae3)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     complete_type_witness = imports.%Main.import_ref.1f6
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = imports.%Main.import_ref.b1d
// CHECK:STDOUT:     .Make = imports.%Main.import_ref.a59
// CHECK:STDOUT:     .start [private] = imports.%Main.import_ref.799
// CHECK:STDOUT:     .end [private] = imports.%Main.import_ref.546
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Read(%y.loc4_18.2: Core.IntLiteral) {
// CHECK:STDOUT:   %y.patt.loc4_18.2: %pattern_type.dc0 = symbolic_binding_pattern y, 0 [symbolic = %y.patt.loc4_18.2 (constants.%y.patt)]
// CHECK:STDOUT:   %y.loc4_18.1: Core.IntLiteral = symbolic_binding y, 0 [symbolic = %y.loc4_18.1 (constants.%y)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %y.loc4_18.1, constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [symbolic = %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound)]
// CHECK:STDOUT:   %bound_method.loc5_38.3: <bound method> = bound_method %y.loc4_18.1, constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [symbolic = %bound_method.loc5_38.3 (constants.%bound_method)]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_38.2: init %i32 = call %bound_method.loc5_38.3(%y.loc4_18.1) [symbolic = %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_38.2 (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.call)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.var: ref %IntRange.773 = var_storage %x.var_patt
// CHECK:STDOUT:     %Range.ref: %Range.type = name_ref Range, imports.%Main.Range [concrete = constants.%Range]
// CHECK:STDOUT:     %y.ref: Core.IntLiteral = name_ref y, %y.loc4_18.2 [symbolic = %y.loc4_18.1 (constants.%y)]
// CHECK:STDOUT:     %.loc5_3: ref %IntRange.773 = splice_block %x.var {}
// CHECK:STDOUT:     %impl.elem0: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:     %bound_method.loc5_38.1: <bound method> = bound_method %y.ref, %impl.elem0 [symbolic = %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound)]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc5_38.2: <bound method> = bound_method %y.ref, %specific_fn [symbolic = %bound_method.loc5_38.3 (constants.%bound_method)]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_38.1: init %i32 = call %bound_method.loc5_38.2(%y.ref) [symbolic = %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_38.2 (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.call)]
// CHECK:STDOUT:     %.loc5_38.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_38.1 [symbolic = %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_38.2 (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.call)]
// CHECK:STDOUT:     %.loc5_38.2: %i32 = converted %y.ref, %.loc5_38.1 [symbolic = %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_38.2 (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.call)]
// CHECK:STDOUT:     %Range.call: init %IntRange.773 to %.loc5_3 = call %Range.ref(%.loc5_38.2)
// CHECK:STDOUT:     assign %x.var, %Range.call
// CHECK:STDOUT:     %.loc5_28: type = splice_block %IntRange [concrete = constants.%IntRange.773] {
// CHECK:STDOUT:       %IntRange.ref: %IntRange.type = name_ref IntRange, imports.%Main.IntRange [concrete = constants.%IntRange.generic]
// CHECK:STDOUT:       %int_32: Core.IntLiteral = int_value 32 [concrete = constants.%int_32]
// CHECK:STDOUT:       %IntRange: type = class_type @IntRange, @IntRange(constants.%int_32) [concrete = constants.%IntRange.773]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: ref %IntRange.773 = wrapper_binding x, %x.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %x.patt: %pattern_type.9c3 = ref_binding_pattern x [concrete = constants.%x.patt]
// CHECK:STDOUT:       %x.var_patt: %pattern_type.9c3 = var_pattern %x.patt [concrete = constants.%x.var_patt]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @IntRange.Make(imports.%Main.import_ref.6b552a.1: Core.IntLiteral) [from "lib.carbon"] {
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic = %N (constants.%N)]
// CHECK:STDOUT:   %Int: type = class_type @Int, @Int(%N) [symbolic = %Int (constants.%Int.d4bbe0.1)]
// CHECK:STDOUT:   %pattern_type.1: type = pattern_type %Int [symbolic = %pattern_type.1 (constants.%pattern_type.5515d5.1)]
// CHECK:STDOUT:   %start.param_patt: @IntRange.Make.%pattern_type.1 (%pattern_type.5515d5.1) = value_param_pattern [symbolic = %start.param_patt (constants.%start.param_patt)]
// CHECK:STDOUT:   %start.patt: @IntRange.Make.%pattern_type.1 (%pattern_type.5515d5.1) = wrapper_binding_pattern start, %start.param_patt [symbolic = %start.patt (constants.%start.patt)]
// CHECK:STDOUT:   %end.param_patt: @IntRange.Make.%pattern_type.1 (%pattern_type.5515d5.1) = value_param_pattern [symbolic = %end.param_patt (constants.%end.param_patt.dde)]
// CHECK:STDOUT:   %end.patt: @IntRange.Make.%pattern_type.1 (%pattern_type.5515d5.1) = wrapper_binding_pattern end, %end.param_patt [symbolic = %end.patt (constants.%end.patt.962)]
// CHECK:STDOUT:   %IntRange: type = class_type @IntRange, @IntRange(%N) [symbolic = %IntRange (constants.%IntRange.0bb)]
// CHECK:STDOUT:   %.1: Core.Form = init_form %IntRange [symbolic = %.1 (constants.%.147)]
// CHECK:STDOUT:   %pattern_type.2: type = pattern_type %IntRange [symbolic = %pattern_type.2 (constants.%pattern_type.711)]
// CHECK:STDOUT:   %return.param_patt: @IntRange.Make.%pattern_type.2 (%pattern_type.711) = out_param_pattern [symbolic = %return.param_patt (constants.%return.param_patt.53d)]
// CHECK:STDOUT:   %return.patt: @IntRange.Make.%pattern_type.2 (%pattern_type.711) = return_slot_pattern %return.param_patt, invalid [symbolic = %return.patt (constants.%return.patt.9da)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.1: <witness> = require_complete_type %Int [symbolic = %require_complete.1 (constants.%require_complete.d0a0eb.1)]
// CHECK:STDOUT:   %require_complete.2: <witness> = require_complete_type %IntRange [symbolic = %require_complete.2 (constants.%require_complete.cca)]
// CHECK:STDOUT:   %struct_type.start.end: type = struct_type {.start: @IntRange.Make.%Int (%Int.d4bbe0.1), .end: @IntRange.Make.%Int (%Int.d4bbe0.1)} [symbolic = %struct_type.start.end (constants.%struct_type.start.end.fc0)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %Int, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.923)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %Int, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.7a4)]
// CHECK:STDOUT:   %.2: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.2 (constants.%.9f4)]
// CHECK:STDOUT:   %impl.elem0: @IntRange.Make.%.2 (%.9f4) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0 (constants.%impl.elem0.629)]
// CHECK:STDOUT:   %specific_impl_fn: <specific function> = specific_impl_function %impl.elem0, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn (constants.%specific_impl_fn.8f6)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn;
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Range [from "lib.carbon"];
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_3.3(%self.param: ref %struct_type.start.end.7e8) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_3.4(%self.param: ref %IntRange.773) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Read(constants.%y) {
// CHECK:STDOUT:   %y.patt.loc4_18.2 => constants.%y.patt
// CHECK:STDOUT:   %y.loc4_18.1 => constants.%y
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @IntRange(constants.%N) {
// CHECK:STDOUT:   %N.patt => constants.%N.patt
// CHECK:STDOUT:   %N => constants.%N
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %IntRange.Make.type => constants.%IntRange.Make.type.120
// CHECK:STDOUT:   %IntRange.Make => constants.%IntRange.Make.646
// CHECK:STDOUT:   %Int => constants.%Int.d4bbe0.1
// CHECK:STDOUT:   %require_complete => constants.%require_complete.d0a0eb.1
// CHECK:STDOUT:   %IntRange => constants.%IntRange.0bb
// CHECK:STDOUT:   %IntRange.elem => constants.%IntRange.elem.945
// CHECK:STDOUT:   %struct_type.start.end => constants.%struct_type.start.end.fc0
// CHECK:STDOUT:   %complete_type => constants.%complete_type.ae3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @IntRange.Make(constants.%N) {
// CHECK:STDOUT:   %N => constants.%N
// CHECK:STDOUT:   %Int => constants.%Int.d4bbe0.1
// CHECK:STDOUT:   %pattern_type.1 => constants.%pattern_type.5515d5.1
// CHECK:STDOUT:   %start.param_patt => constants.%start.param_patt
// CHECK:STDOUT:   %start.patt => constants.%start.patt
// CHECK:STDOUT:   %end.param_patt => constants.%end.param_patt.dde
// CHECK:STDOUT:   %end.patt => constants.%end.patt.962
// CHECK:STDOUT:   %IntRange => constants.%IntRange.0bb
// CHECK:STDOUT:   %.1 => constants.%.147
// CHECK:STDOUT:   %pattern_type.2 => constants.%pattern_type.711
// CHECK:STDOUT:   %return.param_patt => constants.%return.param_patt.53d
// CHECK:STDOUT:   %return.patt => constants.%return.patt.9da
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @IntRange(constants.%int_32) {
// CHECK:STDOUT:   %N.patt => constants.%N.patt
// CHECK:STDOUT:   %N => constants.%int_32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %IntRange.Make.type => constants.%IntRange.Make.type.3ab
// CHECK:STDOUT:   %IntRange.Make => constants.%IntRange.Make.582
// CHECK:STDOUT:   %Int => constants.%i32
// CHECK:STDOUT:   %require_complete => constants.%complete_type.f8a
// CHECK:STDOUT:   %IntRange => constants.%IntRange.773
// CHECK:STDOUT:   %IntRange.elem => constants.%IntRange.elem.85f
// CHECK:STDOUT:   %struct_type.start.end => constants.%struct_type.start.end.7e8
// CHECK:STDOUT:   %complete_type => constants.%complete_type.a5c
// CHECK:STDOUT: }
// CHECK:STDOUT:
