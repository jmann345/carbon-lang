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
// CHECK:STDOUT:   %N.patt.f39: %pattern_type.dc0 = symbolic_binding_pattern N, 0 [symbolic]
// CHECK:STDOUT:   %N.586: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %IntRange.type: type = parameterized_class_name_type @IntRange [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %IntRange.generic: %IntRange.type = struct_value () [concrete]
// CHECK:STDOUT:   %IntRange.12e: type = class_type @IntRange, @IntRange(%N.586) [symbolic]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N.586) [symbolic]
// CHECK:STDOUT:   %pattern_type.a03b9a.1: type = pattern_type %Int.f670f2.1 [symbolic]
// CHECK:STDOUT:   %start.param_patt.0c2: %pattern_type.a03b9a.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %start.patt.d26: %pattern_type.a03b9a.1 = wrapper_binding_pattern start, %start.param_patt.0c2 [symbolic]
// CHECK:STDOUT:   %end.param_patt.daf: %pattern_type.a03b9a.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %end.patt.4ff: %pattern_type.a03b9a.1 = wrapper_binding_pattern end, %end.param_patt.daf [symbolic]
// CHECK:STDOUT:   %.a55: Core.Form = init_form %IntRange.12e [symbolic]
// CHECK:STDOUT:   %pattern_type.780: type = pattern_type %IntRange.12e [symbolic]
// CHECK:STDOUT:   %return.param_patt.b91: %pattern_type.780 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.b9c: %pattern_type.780 = return_slot_pattern %return.param_patt.b91, %IntRange.12e [symbolic]
// CHECK:STDOUT:   %IntRange.Make.type.336: type = fn_type @IntRange.Make, @IntRange(%N.586) [symbolic]
// CHECK:STDOUT:   %IntRange.Make.b2d: %IntRange.Make.type.336 = struct_value () [symbolic]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Some.type.ce0: type = fn_type @Optional.Some, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.Some.1a9: %Optional.Some.type.ce0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.None.type.4a4: type = fn_type @Optional.None, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.None.c6c: %Optional.None.type.4a4 = struct_value () [symbolic]
// CHECK:STDOUT:   %.Self.frozen.8b5: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %.Self.frozen.as_type: type = facet_access_type %.Self.frozen.8b5 [symbolic_self]
// CHECK:STDOUT:   %Iterate.assoc_type: type = assoc_entity_type @Iterate [concrete]
// CHECK:STDOUT:   %assoc1.961: %Iterate.assoc_type = assoc_entity element1, imports.%Core.CursorType [concrete]
// CHECK:STDOUT:   %rewrite.elem1.17b: %Destroy.type = rewrite_target %.Self.frozen.8b5, @Iterate, element1 [symbolic_self]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.f07: <witness> = lookup_impl_witness %Int.f670f2.1, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.057: <witness> = lookup_impl_witness %Int.f670f2.1, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.c80: %Destroy.type = facet_value %Int.f670f2.1, (%SubobjectDestroy.lookup_impl_witness.f07, %DestroyImpl.lookup_impl_witness.057) [symbolic]
// CHECK:STDOUT:   %assoc0.683: %Iterate.assoc_type = assoc_entity element0, imports.%Core.ElementType [concrete]
// CHECK:STDOUT:   %rewrite.elem0.0c5: %facet_type.130 = rewrite_target %.Self.frozen.8b5, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %require_complete.486571.1: <witness> = require_complete_type %Int.f670f2.1 [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.586) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %return.param_patt.4bb799.1: %pattern_type.a03b9a.1 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %.8ee937.1: Core.Form = init_form %Int.f670f2.1 [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.a8f: <witness> = lookup_impl_witness %Int.f670f2.1, @Copy [symbolic]
// CHECK:STDOUT:   %facet_value: %facet_type.130 = facet_value %Int.f670f2.1, (%SubobjectDestroy.lookup_impl_witness.f07, %DestroyImpl.lookup_impl_witness.057, %Copy.lookup_impl_witness.a8f) [symbolic]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem1.cc0: %Destroy.type = rewrite_target %.Self.d18, @Iterate, element1 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %Iterate_where.type.413: type = facet_type <@Iterate where %rewrite.elem1.cc0 = %Destroy.facet.c80 and %rewrite.elem0.c26 = %facet_value> [symbolic]
// CHECK:STDOUT:   %.147: <witness> = impl_self_witness %IntRange.12e, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.impl_witness.d52: <witness> = impl_witness @IntRange.as.Iterate.impl.%Iterate.impl_witness_table, @IntRange.as.Iterate.impl(%N.586) [symbolic]
// CHECK:STDOUT:   %self.param_patt.466: %pattern_type.780 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.44a: %pattern_type.780 = wrapper_binding_pattern self, %self.param_patt.466 [symbolic]
// CHECK:STDOUT:   %return.patt.241: %pattern_type.a03b9a.1 = return_slot_pattern %return.param_patt.4bb799.1, %Int.f670f2.1 [symbolic]
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.NewCursor.type: type = fn_type @IntRange.as.Iterate.impl.NewCursor, @IntRange.as.Iterate.impl(%N.586) [symbolic]
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.NewCursor: %IntRange.as.Iterate.impl.NewCursor.type = struct_value () [symbolic]
// CHECK:STDOUT:   %cursor.param_patt.901: %pattern_type.a03b9a.1 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %cursor.patt.73c: %pattern_type.a03b9a.1 = wrapper_binding_pattern cursor, %cursor.param_patt.901 [symbolic]
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness.9d8: <witness> = lookup_impl_witness %Int.f670f2.1, @OptionalStorage [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.d6e: %OptionalStorage.type = facet_value %Int.f670f2.1, (%OptionalStorage.lookup_impl_witness.9d8) [symbolic]
// CHECK:STDOUT:   %Optional.bf5: type = class_type @Optional, @Optional(%OptionalStorage.facet.d6e) [symbolic]
// CHECK:STDOUT:   %.b71: Core.Form = init_form %Optional.bf5 [symbolic]
// CHECK:STDOUT:   %pattern_type.c33: type = pattern_type %Optional.bf5 [symbolic]
// CHECK:STDOUT:   %return.param_patt.e90: %pattern_type.c33 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.3f3: %pattern_type.c33 = return_slot_pattern %return.param_patt.e90, %Optional.bf5 [symbolic]
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.Next.type: type = fn_type @IntRange.as.Iterate.impl.Next, @IntRange.as.Iterate.impl(%N.586) [symbolic]
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.Next: %IntRange.as.Iterate.impl.Next.type = struct_value () [symbolic]
// CHECK:STDOUT:   %IntRange.elem.f64: type = unbound_element_type %IntRange.12e, %Int.f670f2.1 [symbolic]
// CHECK:STDOUT:   %struct_type.start.end.bc4: type = struct_type {.start: %Int.f670f2.1, .end: %Int.f670f2.1} [symbolic]
// CHECK:STDOUT:   %complete_type.617: <witness> = complete_type_witness %struct_type.start.end.bc4 [symbolic]
// CHECK:STDOUT:   %require_complete.da9: <witness> = require_complete_type %IntRange.12e [symbolic]
// CHECK:STDOUT:   %Copy.facet.720: %Copy.type = facet_value %Int.f670f2.1, (%Copy.lookup_impl_witness.a8f) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.03d: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.720) [symbolic]
// CHECK:STDOUT:   %.7a7: type = fn_type_with_self_type %Copy.WithSelf.Op.type.03d, %Copy.facet.720 [symbolic]
// CHECK:STDOUT:   %impl.elem0.b1b: %.7a7 = impl_witness_access %Copy.lookup_impl_witness.a8f, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.3a0: <specific function> = specific_impl_function %impl.elem0.b1b, @Copy.WithSelf.Op(%Copy.facet.720) [symbolic]
// CHECK:STDOUT:   %Optional.None.type.3a4: type = fn_type @Optional.None, @Optional(%OptionalStorage.facet.d6e) [symbolic]
// CHECK:STDOUT:   %Optional.None.78e: %Optional.None.type.3a4 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.Some.type.ef0: type = fn_type @Optional.Some, @Optional(%OptionalStorage.facet.d6e) [symbolic]
// CHECK:STDOUT:   %Optional.Some.0cd: %Optional.Some.type.ef0 = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.b797: <witness> = require_complete_type %Optional.bf5 [symbolic]
// CHECK:STDOUT:   %value.patt.a54: %pattern_type.a03b9a.1 = ref_binding_pattern value [symbolic]
// CHECK:STDOUT:   %value.var_patt: %pattern_type.a03b9a.1 = var_pattern %value.patt.a54 [symbolic]
// CHECK:STDOUT:   %OrderedWith.type.ad8: type = generic_interface_type @OrderedWith [concrete]
// CHECK:STDOUT:   %OrderedWith.generic: %OrderedWith.type.ad8 = struct_value () [concrete]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %OrderedWith.type.e40: type = facet_type <@OrderedWith, @OrderedWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.ead: %OrderedWith.type.e40 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %OrderedWith.assoc_type.c15: type = assoc_entity_type @OrderedWith, @OrderedWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc0.5bc: %OrderedWith.assoc_type.c15 = assoc_entity element0, imports.%Core.Less.320 [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.af2: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%Other, %Self.ead) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.dc1: %OrderedWith.WithSelf.Less.type.af2 = struct_value () [symbolic]
// CHECK:STDOUT:   %OrderedWith.type.4bc: type = facet_type <@OrderedWith, @OrderedWith(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %OrderedWith.assoc_type.677: type = assoc_entity_type @OrderedWith, @OrderedWith(%Int.f670f2.1) [symbolic]
// CHECK:STDOUT:   %assoc0.978: %OrderedWith.assoc_type.677 = assoc_entity element0, imports.%Core.Less.320 [symbolic]
// CHECK:STDOUT:   %require_complete.a6e: <witness> = require_complete_type %OrderedWith.type.4bc [symbolic]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.type.a27: type = fn_type @Int.as.OrderedWith.impl.Less.1, @Int.as.OrderedWith.impl.99e(%N.586, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.71d: %Int.as.OrderedWith.impl.Less.type.a27 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.04c: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.f47, @Int.as.OrderedWith.impl.99e(%N.586, %N.586) [symbolic]
// CHECK:STDOUT:   %OrderedWith.facet.304: %OrderedWith.type.4bc = facet_value %Int.f670f2.1, (%OrderedWith.impl_witness.04c) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.8dc: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%Int.f670f2.1, %OrderedWith.facet.304) [symbolic]
// CHECK:STDOUT:   %.221: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.8dc, %OrderedWith.facet.304 [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.type.fc9: type = fn_type @Int.as.OrderedWith.impl.Less.1, @Int.as.OrderedWith.impl.99e(%N.586, %N.586) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.50d: %Int.as.OrderedWith.impl.Less.type.fc9 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.specific_fn.e62: <specific function> = specific_function %Int.as.OrderedWith.impl.Less.50d, @Int.as.OrderedWith.impl.Less.1(%N.586, %N.586) [symbolic]
// CHECK:STDOUT:   %Inc.type: type = facet_type <@Inc> [concrete]
// CHECK:STDOUT:   %Inc.lookup_impl_witness: <witness> = lookup_impl_witness %Int.f670f2.1, @Inc [symbolic]
// CHECK:STDOUT:   %Inc.facet: %Inc.type = facet_value %Int.f670f2.1, (%Inc.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %Inc.WithSelf.Op.type.db2: type = fn_type @Inc.WithSelf.Op, @Inc.WithSelf(%Inc.facet) [symbolic]
// CHECK:STDOUT:   %.d87: type = fn_type_with_self_type %Inc.WithSelf.Op.type.db2, %Inc.facet [symbolic]
// CHECK:STDOUT:   %impl.elem0.8d4: %.d87 = impl_witness_access %Inc.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.5b4: <specific function> = specific_impl_function %impl.elem0.8d4, @Inc.WithSelf.Op(%Inc.facet) [symbolic]
// CHECK:STDOUT:   %Optional.Some.specific_fn.949: <specific function> = specific_function %Optional.Some.0cd, @Optional.Some(%OptionalStorage.facet.d6e) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.e7a: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.c80) [symbolic]
// CHECK:STDOUT:   %Optional.None.specific_fn.ebd: <specific function> = specific_function %Optional.None.78e, @Optional.None(%OptionalStorage.facet.d6e) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %end.param_patt.4c3: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %end.patt.9b2: %pattern_type.d94 = wrapper_binding_pattern end, %end.param_patt.4c3 [concrete]
// CHECK:STDOUT:   %IntRange.773: type = class_type @IntRange, @IntRange(%int_32) [concrete]
// CHECK:STDOUT:   %.befc: Core.Form = init_form %IntRange.773 [concrete]
// CHECK:STDOUT:   %pattern_type.9c3: type = pattern_type %IntRange.773 [concrete]
// CHECK:STDOUT:   %return.param_patt.82a: %pattern_type.9c3 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.9e6: %pattern_type.9c3 = return_slot_pattern %return.param_patt.82a, %IntRange.773 [concrete]
// CHECK:STDOUT:   %Range.type: type = fn_type @Range [concrete]
// CHECK:STDOUT:   %Range: %Range.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %IntRange.Make.type.480: type = fn_type @IntRange.Make, @IntRange(%int_32) [concrete]
// CHECK:STDOUT:   %IntRange.Make.429: %IntRange.Make.type.480 = struct_value () [concrete]
// CHECK:STDOUT:   %IntRange.elem.85f: type = unbound_element_type %IntRange.773, %i32 [concrete]
// CHECK:STDOUT:   %struct_type.start.end.7e8: type = struct_type {.start: %i32, .end: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.a5c: <witness> = complete_type_witness %struct_type.start.end.7e8 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %start.param_patt.2c9: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %start.patt.57a: %pattern_type.d94 = wrapper_binding_pattern start, %start.param_patt.2c9 [concrete]
// CHECK:STDOUT:   %IntRange.Make.specific_fn: <specific function> = specific_function %IntRange.Make.429, @IntRange.Make(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.98b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.863: %Iterate.assoc_type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc0.683]
// CHECK:STDOUT:   %Core.import_ref.69c: %Iterate.assoc_type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc1.961]
// CHECK:STDOUT:   %Core.ElementType: %facet_type.130 = import_ref Core//prelude/iterate, ElementType, loaded [concrete = %ElementType]
// CHECK:STDOUT:   %Core.CursorType: %Destroy.type = import_ref Core//prelude/iterate, CursorType, loaded [concrete = %CursorType]
// CHECK:STDOUT:   %Core.import_ref.4d2: @Optional.%Optional.None.type (%Optional.None.type.4a4) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.None (constants.%Optional.None.c6c)]
// CHECK:STDOUT:   %Core.import_ref.b48: @Optional.%Optional.Some.type (%Optional.Some.type.ce0) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Some (constants.%Optional.Some.1a9)]
// CHECK:STDOUT:   %CursorType: %Destroy.type = assoc_const_decl @CursorType [concrete] {}
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %ElementType: %facet_type.130 = assoc_const_decl @ElementType [concrete] {}
// CHECK:STDOUT:   %Core.import_ref.ffdb: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffdb), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.Copy.e5d: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.OrderedWith: %OrderedWith.type.ad8 = import_ref Core//prelude/operators/comparison, OrderedWith, loaded [concrete = constants.%OrderedWith.generic]
// CHECK:STDOUT:   %Core.import_ref.a80: @OrderedWith.WithSelf.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @OrderedWith.WithSelf.%assoc0 (constants.%assoc0.5bc)]
// CHECK:STDOUT:   %Core.Less.320: @OrderedWith.WithSelf.%OrderedWith.WithSelf.Less.type (%OrderedWith.WithSelf.Less.type.af2) = import_ref Core//prelude/operators/comparison, Less, loaded [symbolic = @OrderedWith.WithSelf.%OrderedWith.WithSelf.Less (constants.%OrderedWith.WithSelf.Less.dc1)]
// CHECK:STDOUT:   %Core.import_ref.b6c: @Int.as.OrderedWith.impl.99e.%Int.as.OrderedWith.impl.Less.type (%Int.as.OrderedWith.impl.Less.type.a27) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.99e.%Int.as.OrderedWith.impl.Less (constants.%Int.as.OrderedWith.impl.Less.71d)]
// CHECK:STDOUT:   %Core.import_ref.961 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.2ac = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.d7f6 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.f47 = impl_witness_table (%Core.import_ref.b6c, %Core.import_ref.961, %Core.import_ref.2ac, %Core.import_ref.d7f6), @Int.as.OrderedWith.impl.99e [concrete]
// CHECK:STDOUT:   %Core.Inc: type = import_ref Core//prelude/operators/arithmetic, Inc, loaded [concrete = constants.%Inc.type]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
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
// CHECK:STDOUT:     %N.patt.loc4_17.1: %pattern_type.dc0 = symbolic_binding_pattern N, 0 [symbolic = %N.patt.loc4_17.2 (constants.%N.patt.f39)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc4: type = splice_block %IntLiteral.ref [concrete = Core.IntLiteral] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %Core.ref.loc4: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %IntLiteral.ref: type = name_ref IntLiteral, imports.%Core.IntLiteral [concrete = Core.IntLiteral]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %N.loc4_17.2: Core.IntLiteral = symbolic_binding N, 0 [symbolic = %N.loc4_17.1 (constants.%N.586)]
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
// CHECK:STDOUT:     %.loc26_34.2: Core.Form = init_form %IntRange.loc26 [concrete = constants.%.befc]
// CHECK:STDOUT:     %end.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %end: %i32 = wrapper_binding end, %end.param
// CHECK:STDOUT:     %return.param: ref %IntRange.773 = out_param call_param1
// CHECK:STDOUT:     %return: ref %IntRange.773 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic impl @IntRange.as.Iterate.impl(@IntRange.%N.loc4_17.2: Core.IntLiteral) {
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:   %IntRange: type = class_type @IntRange, @IntRange(%N) [symbolic = %IntRange (constants.%IntRange.12e)]
// CHECK:STDOUT:   %Int.loc9_54.1: type = class_type @Int, @Int(%N) [symbolic = %Int.loc9_54.1 (constants.%Int.f670f2.1)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %Int.loc9_54.1, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.f07)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %Int.loc9_54.1, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.057)]
// CHECK:STDOUT:   %Destroy.facet.loc9_54.1: %Destroy.type = facet_value %Int.loc9_54.1, (%SubobjectDestroy.lookup_impl_witness, %DestroyImpl.lookup_impl_witness) [symbolic = %Destroy.facet.loc9_54.1 (constants.%Destroy.facet.c80)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %Int.loc9_54.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.a8f)]
// CHECK:STDOUT:   %facet_value.loc9_85.1: %facet_type.130 = facet_value %Int.loc9_54.1, (%SubobjectDestroy.lookup_impl_witness, %DestroyImpl.lookup_impl_witness, %Copy.lookup_impl_witness) [symbolic = %facet_value.loc9_85.1 (constants.%facet_value)]
// CHECK:STDOUT:   %Iterate_where.type: type = facet_type <@Iterate where constants.%rewrite.elem1.cc0 = %Destroy.facet.loc9_54.1 and constants.%rewrite.elem0.c26 = %facet_value.loc9_85.1> [symbolic = %Iterate_where.type (constants.%Iterate_where.type.413)]
// CHECK:STDOUT:   %.loc9_87: <witness> = impl_self_witness %IntRange, @Iterate [symbolic = %.loc9_87 (constants.%.147)]
// CHECK:STDOUT:   %Iterate.impl_witness.loc9_87.2: <witness> = impl_witness %Iterate.impl_witness_table, @IntRange.as.Iterate.impl(%N) [symbolic = %Iterate.impl_witness.loc9_87.2 (constants.%Iterate.impl_witness.d52)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.NewCursor.type: type = fn_type @IntRange.as.Iterate.impl.NewCursor, @IntRange.as.Iterate.impl(%N) [symbolic = %IntRange.as.Iterate.impl.NewCursor.type (constants.%IntRange.as.Iterate.impl.NewCursor.type)]
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.NewCursor: @IntRange.as.Iterate.impl.%IntRange.as.Iterate.impl.NewCursor.type (%IntRange.as.Iterate.impl.NewCursor.type) = struct_value () [symbolic = %IntRange.as.Iterate.impl.NewCursor (constants.%IntRange.as.Iterate.impl.NewCursor)]
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.Next.type: type = fn_type @IntRange.as.Iterate.impl.Next, @IntRange.as.Iterate.impl(%N) [symbolic = %IntRange.as.Iterate.impl.Next.type (constants.%IntRange.as.Iterate.impl.Next.type)]
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.Next: @IntRange.as.Iterate.impl.%IntRange.as.Iterate.impl.Next.type (%IntRange.as.Iterate.impl.Next.type) = struct_value () [symbolic = %IntRange.as.Iterate.impl.Next (constants.%IntRange.as.Iterate.impl.Next)]
// CHECK:STDOUT:
// CHECK:STDOUT:   impl: %Self.ref as %Iterate.ref {
// CHECK:STDOUT:     %IntRange.as.Iterate.impl.NewCursor.decl: @IntRange.as.Iterate.impl.%IntRange.as.Iterate.impl.NewCursor.type (%IntRange.as.Iterate.impl.NewCursor.type) = fn_decl @IntRange.as.Iterate.impl.NewCursor [symbolic = @IntRange.as.Iterate.impl.%IntRange.as.Iterate.impl.NewCursor (constants.%IntRange.as.Iterate.impl.NewCursor)] {
// CHECK:STDOUT:       %self.param_patt.loc10_18.1: @IntRange.as.Iterate.impl.NewCursor.%pattern_type.loc10_18 (%pattern_type.780) = value_param_pattern [symbolic = %self.param_patt.loc10_18.2 (constants.%self.param_patt.466)]
// CHECK:STDOUT:       %self.patt.loc10_18.1: @IntRange.as.Iterate.impl.NewCursor.%pattern_type.loc10_18 (%pattern_type.780) = wrapper_binding_pattern self, %self.param_patt.loc10_18.1 [symbolic = %self.patt.loc10_18.2 (constants.%self.patt.44a)]
// CHECK:STDOUT:       %return.param_patt.loc10_37.1: @IntRange.as.Iterate.impl.NewCursor.%pattern_type.loc10_37 (%pattern_type.a03b9a.1) = out_param_pattern [symbolic = %return.param_patt.loc10_37.2 (constants.%return.param_patt.4bb799.1)]
// CHECK:STDOUT:       %return.patt.loc10_24.1: @IntRange.as.Iterate.impl.NewCursor.%pattern_type.loc10_37 (%pattern_type.a03b9a.1) = return_slot_pattern %return.param_patt.loc10_37.1, %Int.loc10_37.2 [symbolic = %return.patt.loc10_24.2 (constants.%return.patt.241)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Int.ref: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:       %.loc10_36: Core.IntLiteral = specific_constant @IntRange.%N.loc4_17.2, @IntRange(constants.%N.586) [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:       %N.ref: Core.IntLiteral = name_ref N, %.loc10_36 [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:       %Int.loc10_37.2: type = class_type @Int, @Int(constants.%N.586) [symbolic = %Int.loc10_37.1 (constants.%Int.f670f2.1)]
// CHECK:STDOUT:       %.loc10_37.2: Core.Form = init_form %Int.loc10_37.2 [symbolic = %.loc10_37.1 (constants.%.8ee937.1)]
// CHECK:STDOUT:       %self.param: @IntRange.as.Iterate.impl.NewCursor.%IntRange (%IntRange.12e) = value_param call_param0
// CHECK:STDOUT:       %.loc10_18.1: type = splice_block %Self.ref [symbolic = %IntRange (constants.%IntRange.12e)] {
// CHECK:STDOUT:         %.loc10_18.2: type = specific_constant constants.%IntRange.12e, @IntRange(constants.%N.586) [symbolic = %IntRange (constants.%IntRange.12e)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc10_18.2 [symbolic = %IntRange (constants.%IntRange.12e)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @IntRange.as.Iterate.impl.NewCursor.%IntRange (%IntRange.12e) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %return.param: ref @IntRange.as.Iterate.impl.NewCursor.%Int.loc10_37.1 (%Int.f670f2.1) = out_param call_param1
// CHECK:STDOUT:       %return: ref @IntRange.as.Iterate.impl.NewCursor.%Int.loc10_37.1 (%Int.f670f2.1) = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %IntRange.as.Iterate.impl.Next.decl: @IntRange.as.Iterate.impl.%IntRange.as.Iterate.impl.Next.type (%IntRange.as.Iterate.impl.Next.type) = fn_decl @IntRange.as.Iterate.impl.Next [symbolic = @IntRange.as.Iterate.impl.%IntRange.as.Iterate.impl.Next (constants.%IntRange.as.Iterate.impl.Next)] {
// CHECK:STDOUT:       %self.param_patt.loc11_13.1: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_13 (%pattern_type.780) = value_param_pattern [symbolic = %self.param_patt.loc11_13.2 (constants.%self.param_patt.466)]
// CHECK:STDOUT:       %self.patt.loc11_13.1: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_13 (%pattern_type.780) = wrapper_binding_pattern self, %self.param_patt.loc11_13.1 [symbolic = %self.patt.loc11_13.2 (constants.%self.patt.44a)]
// CHECK:STDOUT:       %cursor.param_patt.loc11_29.1: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_29 (%pattern_type.a03b9a.1) = ref_param_pattern [symbolic = %cursor.param_patt.loc11_29.2 (constants.%cursor.param_patt.901)]
// CHECK:STDOUT:       %cursor.patt.loc11_29.1: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_29 (%pattern_type.a03b9a.1) = wrapper_binding_pattern cursor, %cursor.param_patt.loc11_29.1 [symbolic = %cursor.patt.loc11_29.2 (constants.%cursor.patt.73c)]
// CHECK:STDOUT:       %return.param_patt.loc11_72.1: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_72 (%pattern_type.c33) = out_param_pattern [symbolic = %return.param_patt.loc11_72.2 (constants.%return.param_patt.e90)]
// CHECK:STDOUT:       %return.patt.loc11_44.1: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_72 (%pattern_type.c33) = return_slot_pattern %return.param_patt.loc11_72.1, %Optional.loc11_72.2 [symbolic = %return.patt.loc11_44.2 (constants.%return.patt.3f3)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %Core.ref.loc11_47: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc11: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %Core.ref.loc11_61: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Int.ref.loc11_65: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:       %.loc11_70: Core.IntLiteral = specific_constant @IntRange.%N.loc4_17.2, @IntRange(constants.%N.586) [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:       %N.ref.loc11_70: Core.IntLiteral = name_ref N, %.loc11_70 [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:       %Int.loc11_71: type = class_type @Int, @Int(constants.%N.586) [symbolic = %Int.loc11_41.1 (constants.%Int.f670f2.1)]
// CHECK:STDOUT:       %OptionalStorage.facet.loc11_72.2: %OptionalStorage.type = facet_value %Int.loc11_71, (constants.%OptionalStorage.lookup_impl_witness.9d8) [symbolic = %OptionalStorage.facet.loc11_72.1 (constants.%OptionalStorage.facet.d6e)]
// CHECK:STDOUT:       %.loc11_72.4: %OptionalStorage.type = converted %Int.loc11_71, %OptionalStorage.facet.loc11_72.2 [symbolic = %OptionalStorage.facet.loc11_72.1 (constants.%OptionalStorage.facet.d6e)]
// CHECK:STDOUT:       %Optional.loc11_72.2: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.d6e) [symbolic = %Optional.loc11_72.1 (constants.%Optional.bf5)]
// CHECK:STDOUT:       %.loc11_72.5: Core.Form = init_form %Optional.loc11_72.2 [symbolic = %.loc11_72.3 (constants.%.b71)]
// CHECK:STDOUT:       %self.param: @IntRange.as.Iterate.impl.Next.%IntRange (%IntRange.12e) = value_param call_param0
// CHECK:STDOUT:       %.loc11_13.1: type = splice_block %Self.ref [symbolic = %IntRange (constants.%IntRange.12e)] {
// CHECK:STDOUT:         %.loc11_13.2: type = specific_constant constants.%IntRange.12e, @IntRange(constants.%N.586) [symbolic = %IntRange (constants.%IntRange.12e)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc11_13.2 [symbolic = %IntRange (constants.%IntRange.12e)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: @IntRange.as.Iterate.impl.Next.%IntRange (%IntRange.12e) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %cursor.param: ref @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.f670f2.1) = ref_param call_param1
// CHECK:STDOUT:       %.loc11_41: type = splice_block %Int.loc11_41.2 [symbolic = %Int.loc11_41.1 (constants.%Int.f670f2.1)] {
// CHECK:STDOUT:         %Core.ref.loc11_31: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:         %Int.ref.loc11_35: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:         %.loc11_40: Core.IntLiteral = specific_constant @IntRange.%N.loc4_17.2, @IntRange(constants.%N.586) [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:         %N.ref.loc11_40: Core.IntLiteral = name_ref N, %.loc11_40 [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:         %Int.loc11_41.2: type = class_type @Int, @Int(constants.%N.586) [symbolic = %Int.loc11_41.1 (constants.%Int.f670f2.1)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %cursor: ref @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.f670f2.1) = wrapper_binding cursor, %cursor.param
// CHECK:STDOUT:       %return.param: ref @IntRange.as.Iterate.impl.Next.%Optional.loc11_72.1 (%Optional.bf5) = out_param call_param2
// CHECK:STDOUT:       %return: ref @IntRange.as.Iterate.impl.Next.%Optional.loc11_72.1 (%Optional.bf5) = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Iterate.impl_witness_table = impl_witness_table (%impl_witness_assoc_constant.loc9_24.2, %impl_witness_assoc_constant.loc9_24.1, %IntRange.as.Iterate.impl.NewCursor.decl, %IntRange.as.Iterate.impl.Next.decl), @IntRange.as.Iterate.impl [concrete]
// CHECK:STDOUT:     %Iterate.impl_witness.loc9_87.1: <witness> = impl_witness %Iterate.impl_witness_table, @IntRange.as.Iterate.impl(constants.%N.586) [symbolic = %Iterate.impl_witness.loc9_87.2 (constants.%Iterate.impl_witness.d52)]
// CHECK:STDOUT:     %impl_witness_assoc_constant.loc9_24.1: %Destroy.type = impl_witness_assoc_constant constants.%Destroy.facet.c80 [symbolic = %Destroy.facet.loc9_54.1 (constants.%Destroy.facet.c80)]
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
// CHECK:STDOUT:   %N.patt.loc4_17.2: %pattern_type.dc0 = symbolic_binding_pattern N, 0 [symbolic = %N.patt.loc4_17.2 (constants.%N.patt.f39)]
// CHECK:STDOUT:   %N.loc4_17.1: Core.IntLiteral = symbolic_binding N, 0 [symbolic = %N.loc4_17.1 (constants.%N.586)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %IntRange.Make.type: type = fn_type @IntRange.Make, @IntRange(%N.loc4_17.1) [symbolic = %IntRange.Make.type (constants.%IntRange.Make.type.336)]
// CHECK:STDOUT:   %IntRange.Make: @IntRange.%IntRange.Make.type (%IntRange.Make.type.336) = struct_value () [symbolic = %IntRange.Make (constants.%IntRange.Make.b2d)]
// CHECK:STDOUT:   %Int.loc22_32.2: type = class_type @Int, @Int(%N.loc4_17.1) [symbolic = %Int.loc22_32.2 (constants.%Int.f670f2.1)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Int.loc22_32.2 [symbolic = %require_complete (constants.%require_complete.486571.1)]
// CHECK:STDOUT:   %IntRange: type = class_type @IntRange, @IntRange(%N.loc4_17.1) [symbolic = %IntRange (constants.%IntRange.12e)]
// CHECK:STDOUT:   %IntRange.elem: type = unbound_element_type %IntRange, %Int.loc22_32.2 [symbolic = %IntRange.elem (constants.%IntRange.elem.f64)]
// CHECK:STDOUT:   %struct_type.start.end: type = struct_type {.start: @IntRange.%Int.loc22_32.2 (%Int.f670f2.1), .end: @IntRange.%Int.loc22_32.2 (%Int.f670f2.1)} [symbolic = %struct_type.start.end (constants.%struct_type.start.end.bc4)]
// CHECK:STDOUT:   %complete_type.loc24_1.2: <witness> = complete_type_witness %struct_type.start.end [symbolic = %complete_type.loc24_1.2 (constants.%complete_type.617)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %IntRange.Make.decl: @IntRange.%IntRange.Make.type (%IntRange.Make.type.336) = fn_decl @IntRange.Make [symbolic = @IntRange.%IntRange.Make (constants.%IntRange.Make.b2d)] {
// CHECK:STDOUT:       %start.param_patt.loc5_16.1: @IntRange.Make.%pattern_type.loc5_16 (%pattern_type.a03b9a.1) = value_param_pattern [symbolic = %start.param_patt.loc5_16.2 (constants.%start.param_patt.0c2)]
// CHECK:STDOUT:       %start.patt.loc5_16.1: @IntRange.Make.%pattern_type.loc5_16 (%pattern_type.a03b9a.1) = wrapper_binding_pattern start, %start.param_patt.loc5_16.1 [symbolic = %start.patt.loc5_16.2 (constants.%start.patt.d26)]
// CHECK:STDOUT:       %end.param_patt.loc5_34.1: @IntRange.Make.%pattern_type.loc5_16 (%pattern_type.a03b9a.1) = value_param_pattern [symbolic = %end.param_patt.loc5_34.2 (constants.%end.param_patt.daf)]
// CHECK:STDOUT:       %end.patt.loc5_34.1: @IntRange.Make.%pattern_type.loc5_16 (%pattern_type.a03b9a.1) = wrapper_binding_pattern end, %end.param_patt.loc5_34.1 [symbolic = %end.patt.loc5_34.2 (constants.%end.patt.4ff)]
// CHECK:STDOUT:       %return.param_patt.loc5_52.1: @IntRange.Make.%pattern_type.loc5_52 (%pattern_type.780) = out_param_pattern [symbolic = %return.param_patt.loc5_52.2 (constants.%return.param_patt.b91)]
// CHECK:STDOUT:       %return.patt.loc5_49.1: @IntRange.Make.%pattern_type.loc5_52 (%pattern_type.780) = return_slot_pattern %return.param_patt.loc5_52.1, %Self.ref [symbolic = %return.patt.loc5_49.2 (constants.%return.patt.b9c)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %.loc5_52.2: type = specific_constant constants.%IntRange.12e, @IntRange(constants.%N.586) [symbolic = %IntRange (constants.%IntRange.12e)]
// CHECK:STDOUT:       %Self.ref: type = name_ref Self, %.loc5_52.2 [symbolic = %IntRange (constants.%IntRange.12e)]
// CHECK:STDOUT:       %.loc5_52.3: Core.Form = init_form %Self.ref [symbolic = %.loc5_52.1 (constants.%.a55)]
// CHECK:STDOUT:       %start.param: @IntRange.Make.%Int.loc5_28.1 (%Int.f670f2.1) = value_param call_param0
// CHECK:STDOUT:       %.loc5_28: type = splice_block %Int.loc5_28.2 [symbolic = %Int.loc5_28.1 (constants.%Int.f670f2.1)] {
// CHECK:STDOUT:         %Core.ref.loc5_18: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:         %Int.ref.loc5_22: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:         %.loc5_27: Core.IntLiteral = specific_constant @IntRange.%N.loc4_17.2, @IntRange(constants.%N.586) [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:         %N.ref.loc5_27: Core.IntLiteral = name_ref N, %.loc5_27 [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:         %Int.loc5_28.2: type = class_type @Int, @Int(constants.%N.586) [symbolic = %Int.loc5_28.1 (constants.%Int.f670f2.1)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %start: @IntRange.Make.%Int.loc5_28.1 (%Int.f670f2.1) = wrapper_binding start, %start.param
// CHECK:STDOUT:       %end.param: @IntRange.Make.%Int.loc5_28.1 (%Int.f670f2.1) = value_param call_param1
// CHECK:STDOUT:       %.loc5_46: type = splice_block %Int.loc5_46 [symbolic = %Int.loc5_28.1 (constants.%Int.f670f2.1)] {
// CHECK:STDOUT:         %Core.ref.loc5_36: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:         %Int.ref.loc5_40: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:         %.loc5_45: Core.IntLiteral = specific_constant @IntRange.%N.loc4_17.2, @IntRange(constants.%N.586) [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:         %N.ref.loc5_45: Core.IntLiteral = name_ref N, %.loc5_45 [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:         %Int.loc5_46: type = class_type @Int, @Int(constants.%N.586) [symbolic = %Int.loc5_28.1 (constants.%Int.f670f2.1)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %end: @IntRange.Make.%Int.loc5_28.1 (%Int.f670f2.1) = wrapper_binding end, %end.param
// CHECK:STDOUT:       %return.param: ref @IntRange.Make.%IntRange (%IntRange.12e) = out_param call_param2
// CHECK:STDOUT:       %return: ref @IntRange.Make.%IntRange (%IntRange.12e) = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     impl_decl @IntRange.as.Iterate.impl [concrete] {} {
// CHECK:STDOUT:       %Self.ref: type = name_ref Self, constants.%IntRange.12e [symbolic = %IntRange (constants.%IntRange.12e)]
// CHECK:STDOUT:       %Core.ref.loc9_11: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Iterate.ref: type = name_ref Iterate, imports.%Core.Iterate [concrete = constants.%Iterate.type]
// CHECK:STDOUT:       %.Self.frozen: %Iterate.type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.8b5]
// CHECK:STDOUT:       %base_facet_type = requirement_base_facet_type %Iterate.ref [concrete]
// CHECK:STDOUT:       %.Self.ref.loc9_30: %Iterate.type = name_ref .Self, %.Self.frozen [symbolic_self = constants.%.Self.frozen.8b5]
// CHECK:STDOUT:       %.Self.as_type.loc9_30: type = facet_access_type %.Self.ref.loc9_30 [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:       %.loc9_30: type = converted %.Self.ref.loc9_30, %.Self.as_type.loc9_30 [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:       %CursorType.ref: %Iterate.assoc_type = name_ref CursorType, imports.%Core.import_ref.69c [concrete = constants.%assoc1.961]
// CHECK:STDOUT:       %rewrite.elem1.loc9_30.1: %Destroy.type = rewrite_target constants.%.Self.frozen.8b5, @Iterate, element1 [symbolic_self = constants.%rewrite.elem1.17b]
// CHECK:STDOUT:       %Core.ref.loc9_44: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Int.ref.loc9_48: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:       %.loc9_53: Core.IntLiteral = specific_constant @IntRange.%N.loc4_17.2, @IntRange(constants.%N.586) [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:       %N.ref.loc9_53: Core.IntLiteral = name_ref N, %.loc9_53 [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:       %Int.loc9_54.2: type = class_type @Int, @Int(constants.%N.586) [symbolic = %Int.loc9_54.1 (constants.%Int.f670f2.1)]
// CHECK:STDOUT:       %Destroy.facet.loc9_54.2: %Destroy.type = facet_value %Int.loc9_54.2, (constants.%SubobjectDestroy.lookup_impl_witness.f07, constants.%DestroyImpl.lookup_impl_witness.057) [symbolic = %Destroy.facet.loc9_54.1 (constants.%Destroy.facet.c80)]
// CHECK:STDOUT:       %.loc9_54: %Destroy.type = converted %Int.loc9_54.2, %Destroy.facet.loc9_54.2 [symbolic = %Destroy.facet.loc9_54.1 (constants.%Destroy.facet.c80)]
// CHECK:STDOUT:       %rewrite.loc9_42.1 = requirement_rewrite %rewrite.elem1.loc9_30.1, %.loc9_54 [concrete]
// CHECK:STDOUT:       %.Self.ref.loc9_60: %Iterate.type = name_ref .Self, %.Self.frozen [symbolic_self = constants.%.Self.frozen.8b5]
// CHECK:STDOUT:       %.Self.as_type.loc9_60: type = facet_access_type %.Self.ref.loc9_60 [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:       %.loc9_60: type = converted %.Self.ref.loc9_60, %.Self.as_type.loc9_60 [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:       %ElementType.ref: %Iterate.assoc_type = name_ref ElementType, imports.%Core.import_ref.863 [concrete = constants.%assoc0.683]
// CHECK:STDOUT:       %rewrite.elem0.loc9_60.1: %facet_type.130 = rewrite_target constants.%.Self.frozen.8b5, @Iterate, element0 [symbolic_self = constants.%rewrite.elem0.0c5]
// CHECK:STDOUT:       %Core.ref.loc9_75: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Int.ref.loc9_79: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:       %.loc9_84: Core.IntLiteral = specific_constant @IntRange.%N.loc4_17.2, @IntRange(constants.%N.586) [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:       %N.ref.loc9_84: Core.IntLiteral = name_ref N, %.loc9_84 [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:       %Int.loc9_85: type = class_type @Int, @Int(constants.%N.586) [symbolic = %Int.loc9_54.1 (constants.%Int.f670f2.1)]
// CHECK:STDOUT:       %facet_value.loc9_85.2: %facet_type.130 = facet_value %Int.loc9_85, (constants.%SubobjectDestroy.lookup_impl_witness.f07, constants.%DestroyImpl.lookup_impl_witness.057, constants.%Copy.lookup_impl_witness.a8f) [symbolic = %facet_value.loc9_85.1 (constants.%facet_value)]
// CHECK:STDOUT:       %.loc9_85: %facet_type.130 = converted %Int.loc9_85, %facet_value.loc9_85.2 [symbolic = %facet_value.loc9_85.1 (constants.%facet_value)]
// CHECK:STDOUT:       %rewrite.loc9_73.1 = requirement_rewrite %rewrite.elem0.loc9_60.1, %.loc9_85 [concrete]
// CHECK:STDOUT:       %rewrite.elem1.loc9_30.2: %Destroy.type = rewrite_target constants.%.Self.d18, @Iterate, element1 [symbolic_self = constants.%rewrite.elem1.cc0]
// CHECK:STDOUT:       %rewrite.loc9_42.2 = requirement_rewrite %rewrite.elem1.loc9_30.2, %.loc9_54 [concrete]
// CHECK:STDOUT:       %rewrite.elem0.loc9_60.2: %facet_type.130 = rewrite_target constants.%.Self.d18, @Iterate, element0 [symbolic_self = constants.%rewrite.elem0.c26]
// CHECK:STDOUT:       %rewrite.loc9_73.2 = requirement_rewrite %rewrite.elem0.loc9_60.2, %.loc9_85 [concrete]
// CHECK:STDOUT:       %.loc9_24: type = where_expr [symbolic = %Iterate_where.type (constants.%Iterate_where.type.413)] {
// CHECK:STDOUT:         %base_facet_type = requirement_base_facet_type %Iterate.ref [concrete]
// CHECK:STDOUT:         %rewrite.loc9_42.2 = requirement_rewrite %rewrite.elem1.loc9_30.2, %.loc9_54 [concrete]
// CHECK:STDOUT:         %rewrite.loc9_73.2 = requirement_rewrite %rewrite.elem0.loc9_60.2, %.loc9_85 [concrete]
// CHECK:STDOUT:       }
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc9: <witness> = impl_self_witness @IntRange.as.Iterate.impl.%Self.ref, @Iterate [symbolic = @IntRange.as.Iterate.impl.%.loc9_87 (constants.%.147)]
// CHECK:STDOUT:     %field_decl.loc22: @IntRange.%IntRange.elem (%IntRange.elem.f64) = field_decl start, element0, %Int.loc22_32.1 [concrete] in {
// CHECK:STDOUT:       %Core.ref.loc22: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Int.ref.loc22: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:       %N.ref.loc22: Core.IntLiteral = name_ref N, %N.loc4_17.2 [symbolic = %N.loc4_17.1 (constants.%N.586)]
// CHECK:STDOUT:       %Int.loc22_32.1: type = class_type @Int, @Int(constants.%N.586) [symbolic = %Int.loc22_32.2 (constants.%Int.f670f2.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %field_decl.loc23: @IntRange.%IntRange.elem (%IntRange.elem.f64) = field_decl end, element1, %Int.loc23 [concrete] in {
// CHECK:STDOUT:       %Core.ref.loc23: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Int.ref.loc23: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:       %N.ref.loc23: Core.IntLiteral = name_ref N, %N.loc4_17.2 [symbolic = %N.loc4_17.1 (constants.%N.586)]
// CHECK:STDOUT:       %Int.loc23: type = class_type @Int, @Int(constants.%N.586) [symbolic = %Int.loc22_32.2 (constants.%Int.f670f2.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %complete_type.loc24_1.1: <witness> = complete_type_witness constants.%struct_type.start.end.bc4 [symbolic = %complete_type.loc24_1.2 (constants.%complete_type.617)]
// CHECK:STDOUT:     complete_type_witness = %complete_type.loc24_1.1
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%IntRange.12e
// CHECK:STDOUT:     .N = <poisoned>
// CHECK:STDOUT:     .Make = %IntRange.Make.decl
// CHECK:STDOUT:     .start [private] = %field_decl.loc22
// CHECK:STDOUT:     .end [private] = %field_decl.loc23
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @IntRange.Make(@IntRange.%N.loc4_17.2: Core.IntLiteral) {
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:   %Int.loc5_28.1: type = class_type @Int, @Int(%N) [symbolic = %Int.loc5_28.1 (constants.%Int.f670f2.1)]
// CHECK:STDOUT:   %pattern_type.loc5_16: type = pattern_type %Int.loc5_28.1 [symbolic = %pattern_type.loc5_16 (constants.%pattern_type.a03b9a.1)]
// CHECK:STDOUT:   %start.param_patt.loc5_16.2: @IntRange.Make.%pattern_type.loc5_16 (%pattern_type.a03b9a.1) = value_param_pattern [symbolic = %start.param_patt.loc5_16.2 (constants.%start.param_patt.0c2)]
// CHECK:STDOUT:   %start.patt.loc5_16.2: @IntRange.Make.%pattern_type.loc5_16 (%pattern_type.a03b9a.1) = wrapper_binding_pattern start, %start.param_patt.loc5_16.2 [symbolic = %start.patt.loc5_16.2 (constants.%start.patt.d26)]
// CHECK:STDOUT:   %end.param_patt.loc5_34.2: @IntRange.Make.%pattern_type.loc5_16 (%pattern_type.a03b9a.1) = value_param_pattern [symbolic = %end.param_patt.loc5_34.2 (constants.%end.param_patt.daf)]
// CHECK:STDOUT:   %end.patt.loc5_34.2: @IntRange.Make.%pattern_type.loc5_16 (%pattern_type.a03b9a.1) = wrapper_binding_pattern end, %end.param_patt.loc5_34.2 [symbolic = %end.patt.loc5_34.2 (constants.%end.patt.4ff)]
// CHECK:STDOUT:   %IntRange: type = class_type @IntRange, @IntRange(%N) [symbolic = %IntRange (constants.%IntRange.12e)]
// CHECK:STDOUT:   %.loc5_52.1: Core.Form = init_form %IntRange [symbolic = %.loc5_52.1 (constants.%.a55)]
// CHECK:STDOUT:   %pattern_type.loc5_52: type = pattern_type %IntRange [symbolic = %pattern_type.loc5_52 (constants.%pattern_type.780)]
// CHECK:STDOUT:   %return.param_patt.loc5_52.2: @IntRange.Make.%pattern_type.loc5_52 (%pattern_type.780) = out_param_pattern [symbolic = %return.param_patt.loc5_52.2 (constants.%return.param_patt.b91)]
// CHECK:STDOUT:   %return.patt.loc5_49.2: @IntRange.Make.%pattern_type.loc5_52 (%pattern_type.780) = return_slot_pattern %return.param_patt.loc5_52.2, %IntRange [symbolic = %return.patt.loc5_49.2 (constants.%return.patt.b9c)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5_16: <witness> = require_complete_type %Int.loc5_28.1 [symbolic = %require_complete.loc5_16 (constants.%require_complete.486571.1)]
// CHECK:STDOUT:   %require_complete.loc5_49: <witness> = require_complete_type %IntRange [symbolic = %require_complete.loc5_49 (constants.%require_complete.da9)]
// CHECK:STDOUT:   %struct_type.start.end: type = struct_type {.start: @IntRange.Make.%Int.loc5_28.1 (%Int.f670f2.1), .end: @IntRange.Make.%Int.loc5_28.1 (%Int.f670f2.1)} [symbolic = %struct_type.start.end (constants.%struct_type.start.end.bc4)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %Int.loc5_28.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.a8f)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %Int.loc5_28.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet.720)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.03d)]
// CHECK:STDOUT:   %.loc6_22: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc6_22 (constants.%.7a7)]
// CHECK:STDOUT:   %impl.elem0.loc6_22.2: @IntRange.Make.%.loc6_22 (%.7a7) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc6_22.2 (constants.%impl.elem0.b1b)]
// CHECK:STDOUT:   %specific_impl_fn.loc6_22.2: <specific function> = specific_impl_function %impl.elem0.loc6_22.2, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc6_22.2 (constants.%specific_impl_fn.3a0)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%start.param: @IntRange.Make.%Int.loc5_28.1 (%Int.f670f2.1), %end.param: @IntRange.Make.%Int.loc5_28.1 (%Int.f670f2.1)) -> out %return.param: @IntRange.Make.%IntRange (%IntRange.12e) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %start.ref: @IntRange.Make.%Int.loc5_28.1 (%Int.f670f2.1) = name_ref start, %start
// CHECK:STDOUT:     %end.ref: @IntRange.Make.%Int.loc5_28.1 (%Int.f670f2.1) = name_ref end, %end
// CHECK:STDOUT:     %.loc6_39.1: @IntRange.Make.%struct_type.start.end (%struct_type.start.end.bc4) = struct_literal (%start.ref, %end.ref)
// CHECK:STDOUT:     %impl.elem0.loc6_22.1: @IntRange.Make.%.loc6_22 (%.7a7) = impl_witness_access constants.%Copy.lookup_impl_witness.a8f, element0 [symbolic = %impl.elem0.loc6_22.2 (constants.%impl.elem0.b1b)]
// CHECK:STDOUT:     %bound_method.loc6_22.1: <bound method> = bound_method %start.ref, %impl.elem0.loc6_22.1
// CHECK:STDOUT:     %specific_impl_fn.loc6_22.1: <specific function> = specific_impl_function %impl.elem0.loc6_22.1, @Copy.WithSelf.Op(constants.%Copy.facet.720) [symbolic = %specific_impl_fn.loc6_22.2 (constants.%specific_impl_fn.3a0)]
// CHECK:STDOUT:     %bound_method.loc6_22.2: <bound method> = bound_method %start.ref, %specific_impl_fn.loc6_22.1
// CHECK:STDOUT:     %Copy.WithSelf.Op.call.loc6_22: init @IntRange.Make.%Int.loc5_28.1 (%Int.f670f2.1) = call %bound_method.loc6_22.2(%start.ref)
// CHECK:STDOUT:     %.loc6_39.2: ref @IntRange.Make.%Int.loc5_28.1 (%Int.f670f2.1) = class_element_access %return.param, element0
// CHECK:STDOUT:     %.loc6_39.3: init @IntRange.Make.%Int.loc5_28.1 (%Int.f670f2.1) to %.loc6_39.2 = in_place_init %Copy.WithSelf.Op.call.loc6_22
// CHECK:STDOUT:     %impl.elem0.loc6_36: @IntRange.Make.%.loc6_22 (%.7a7) = impl_witness_access constants.%Copy.lookup_impl_witness.a8f, element0 [symbolic = %impl.elem0.loc6_22.2 (constants.%impl.elem0.b1b)]
// CHECK:STDOUT:     %bound_method.loc6_36.1: <bound method> = bound_method %end.ref, %impl.elem0.loc6_36
// CHECK:STDOUT:     %specific_impl_fn.loc6_36: <specific function> = specific_impl_function %impl.elem0.loc6_36, @Copy.WithSelf.Op(constants.%Copy.facet.720) [symbolic = %specific_impl_fn.loc6_22.2 (constants.%specific_impl_fn.3a0)]
// CHECK:STDOUT:     %bound_method.loc6_36.2: <bound method> = bound_method %end.ref, %specific_impl_fn.loc6_36
// CHECK:STDOUT:     %Copy.WithSelf.Op.call.loc6_36: init @IntRange.Make.%Int.loc5_28.1 (%Int.f670f2.1) = call %bound_method.loc6_36.2(%end.ref)
// CHECK:STDOUT:     %.loc6_39.4: ref @IntRange.Make.%Int.loc5_28.1 (%Int.f670f2.1) = class_element_access %return.param, element1
// CHECK:STDOUT:     %.loc6_39.5: init @IntRange.Make.%Int.loc5_28.1 (%Int.f670f2.1) to %.loc6_39.4 = in_place_init %Copy.WithSelf.Op.call.loc6_36
// CHECK:STDOUT:     %.loc6_39.6: init @IntRange.Make.%IntRange (%IntRange.12e) to %return.param = class_init (%.loc6_39.3, %.loc6_39.5)
// CHECK:STDOUT:     %.loc6_40: init @IntRange.Make.%IntRange (%IntRange.12e) = converted %.loc6_39.1, %.loc6_39.6
// CHECK:STDOUT:     return %.loc6_40 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @IntRange.as.Iterate.impl.NewCursor(@IntRange.%N.loc4_17.2: Core.IntLiteral) {
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:   %IntRange: type = class_type @IntRange, @IntRange(%N) [symbolic = %IntRange (constants.%IntRange.12e)]
// CHECK:STDOUT:   %pattern_type.loc10_18: type = pattern_type %IntRange [symbolic = %pattern_type.loc10_18 (constants.%pattern_type.780)]
// CHECK:STDOUT:   %self.param_patt.loc10_18.2: @IntRange.as.Iterate.impl.NewCursor.%pattern_type.loc10_18 (%pattern_type.780) = value_param_pattern [symbolic = %self.param_patt.loc10_18.2 (constants.%self.param_patt.466)]
// CHECK:STDOUT:   %self.patt.loc10_18.2: @IntRange.as.Iterate.impl.NewCursor.%pattern_type.loc10_18 (%pattern_type.780) = wrapper_binding_pattern self, %self.param_patt.loc10_18.2 [symbolic = %self.patt.loc10_18.2 (constants.%self.patt.44a)]
// CHECK:STDOUT:   %Int.loc10_37.1: type = class_type @Int, @Int(%N) [symbolic = %Int.loc10_37.1 (constants.%Int.f670f2.1)]
// CHECK:STDOUT:   %.loc10_37.1: Core.Form = init_form %Int.loc10_37.1 [symbolic = %.loc10_37.1 (constants.%.8ee937.1)]
// CHECK:STDOUT:   %pattern_type.loc10_37: type = pattern_type %Int.loc10_37.1 [symbolic = %pattern_type.loc10_37 (constants.%pattern_type.a03b9a.1)]
// CHECK:STDOUT:   %return.param_patt.loc10_37.2: @IntRange.as.Iterate.impl.NewCursor.%pattern_type.loc10_37 (%pattern_type.a03b9a.1) = out_param_pattern [symbolic = %return.param_patt.loc10_37.2 (constants.%return.param_patt.4bb799.1)]
// CHECK:STDOUT:   %return.patt.loc10_24.2: @IntRange.as.Iterate.impl.NewCursor.%pattern_type.loc10_37 (%pattern_type.a03b9a.1) = return_slot_pattern %return.param_patt.loc10_37.2, %Int.loc10_37.1 [symbolic = %return.patt.loc10_24.2 (constants.%return.patt.241)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc10_18: <witness> = require_complete_type %IntRange [symbolic = %require_complete.loc10_18 (constants.%require_complete.da9)]
// CHECK:STDOUT:   %IntRange.elem: type = unbound_element_type %IntRange, %Int.loc10_37.1 [symbolic = %IntRange.elem (constants.%IntRange.elem.f64)]
// CHECK:STDOUT:   %require_complete.loc10_52: <witness> = require_complete_type %Int.loc10_37.1 [symbolic = %require_complete.loc10_52 (constants.%require_complete.486571.1)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %Int.loc10_37.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.a8f)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %Int.loc10_37.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet.720)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.03d)]
// CHECK:STDOUT:   %.loc10_52.3: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc10_52.3 (constants.%.7a7)]
// CHECK:STDOUT:   %impl.elem0.loc10_52.2: @IntRange.as.Iterate.impl.NewCursor.%.loc10_52.3 (%.7a7) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc10_52.2 (constants.%impl.elem0.b1b)]
// CHECK:STDOUT:   %specific_impl_fn.loc10_52.2: <specific function> = specific_impl_function %impl.elem0.loc10_52.2, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc10_52.2 (constants.%specific_impl_fn.3a0)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @IntRange.as.Iterate.impl.NewCursor.%IntRange (%IntRange.12e)) -> out %return.param: @IntRange.as.Iterate.impl.NewCursor.%Int.loc10_37.1 (%Int.f670f2.1) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %self.ref: @IntRange.as.Iterate.impl.NewCursor.%IntRange (%IntRange.12e) = name_ref self, %self
// CHECK:STDOUT:     %start.ref: @IntRange.as.Iterate.impl.NewCursor.%IntRange.elem (%IntRange.elem.f64) = name_ref start, @IntRange.%field_decl.loc22 [concrete = @IntRange.%field_decl.loc22]
// CHECK:STDOUT:     %.loc10_52.1: ref @IntRange.as.Iterate.impl.NewCursor.%Int.loc10_37.1 (%Int.f670f2.1) = class_element_access %self.ref, element0
// CHECK:STDOUT:     %.loc10_52.2: @IntRange.as.Iterate.impl.NewCursor.%Int.loc10_37.1 (%Int.f670f2.1) = acquire_value %.loc10_52.1
// CHECK:STDOUT:     %impl.elem0.loc10_52.1: @IntRange.as.Iterate.impl.NewCursor.%.loc10_52.3 (%.7a7) = impl_witness_access constants.%Copy.lookup_impl_witness.a8f, element0 [symbolic = %impl.elem0.loc10_52.2 (constants.%impl.elem0.b1b)]
// CHECK:STDOUT:     %bound_method.loc10_52.1: <bound method> = bound_method %.loc10_52.2, %impl.elem0.loc10_52.1
// CHECK:STDOUT:     %specific_impl_fn.loc10_52.1: <specific function> = specific_impl_function %impl.elem0.loc10_52.1, @Copy.WithSelf.Op(constants.%Copy.facet.720) [symbolic = %specific_impl_fn.loc10_52.2 (constants.%specific_impl_fn.3a0)]
// CHECK:STDOUT:     %bound_method.loc10_52.2: <bound method> = bound_method %.loc10_52.2, %specific_impl_fn.loc10_52.1
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @IntRange.as.Iterate.impl.NewCursor.%Int.loc10_37.1 (%Int.f670f2.1) = call %bound_method.loc10_52.2(%.loc10_52.2)
// CHECK:STDOUT:     return %Copy.WithSelf.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.2(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @IntRange.as.Iterate.impl.Next(@IntRange.%N.loc4_17.2: Core.IntLiteral) {
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:   %IntRange: type = class_type @IntRange, @IntRange(%N) [symbolic = %IntRange (constants.%IntRange.12e)]
// CHECK:STDOUT:   %pattern_type.loc11_13: type = pattern_type %IntRange [symbolic = %pattern_type.loc11_13 (constants.%pattern_type.780)]
// CHECK:STDOUT:   %self.param_patt.loc11_13.2: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_13 (%pattern_type.780) = value_param_pattern [symbolic = %self.param_patt.loc11_13.2 (constants.%self.param_patt.466)]
// CHECK:STDOUT:   %self.patt.loc11_13.2: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_13 (%pattern_type.780) = wrapper_binding_pattern self, %self.param_patt.loc11_13.2 [symbolic = %self.patt.loc11_13.2 (constants.%self.patt.44a)]
// CHECK:STDOUT:   %Int.loc11_41.1: type = class_type @Int, @Int(%N) [symbolic = %Int.loc11_41.1 (constants.%Int.f670f2.1)]
// CHECK:STDOUT:   %pattern_type.loc11_29: type = pattern_type %Int.loc11_41.1 [symbolic = %pattern_type.loc11_29 (constants.%pattern_type.a03b9a.1)]
// CHECK:STDOUT:   %cursor.param_patt.loc11_29.2: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_29 (%pattern_type.a03b9a.1) = ref_param_pattern [symbolic = %cursor.param_patt.loc11_29.2 (constants.%cursor.param_patt.901)]
// CHECK:STDOUT:   %cursor.patt.loc11_29.2: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_29 (%pattern_type.a03b9a.1) = wrapper_binding_pattern cursor, %cursor.param_patt.loc11_29.2 [symbolic = %cursor.patt.loc11_29.2 (constants.%cursor.patt.73c)]
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness: <witness> = lookup_impl_witness %Int.loc11_41.1, @OptionalStorage [symbolic = %OptionalStorage.lookup_impl_witness (constants.%OptionalStorage.lookup_impl_witness.9d8)]
// CHECK:STDOUT:   %OptionalStorage.facet.loc11_72.1: %OptionalStorage.type = facet_value %Int.loc11_41.1, (%OptionalStorage.lookup_impl_witness) [symbolic = %OptionalStorage.facet.loc11_72.1 (constants.%OptionalStorage.facet.d6e)]
// CHECK:STDOUT:   %Optional.loc11_72.1: type = class_type @Optional, @Optional(%OptionalStorage.facet.loc11_72.1) [symbolic = %Optional.loc11_72.1 (constants.%Optional.bf5)]
// CHECK:STDOUT:   %.loc11_72.3: Core.Form = init_form %Optional.loc11_72.1 [symbolic = %.loc11_72.3 (constants.%.b71)]
// CHECK:STDOUT:   %pattern_type.loc11_72: type = pattern_type %Optional.loc11_72.1 [symbolic = %pattern_type.loc11_72 (constants.%pattern_type.c33)]
// CHECK:STDOUT:   %return.param_patt.loc11_72.2: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_72 (%pattern_type.c33) = out_param_pattern [symbolic = %return.param_patt.loc11_72.2 (constants.%return.param_patt.e90)]
// CHECK:STDOUT:   %return.patt.loc11_44.2: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_72 (%pattern_type.c33) = return_slot_pattern %return.param_patt.loc11_72.2, %Optional.loc11_72.1 [symbolic = %return.patt.loc11_44.2 (constants.%return.patt.3f3)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc11_13: <witness> = require_complete_type %IntRange [symbolic = %require_complete.loc11_13 (constants.%require_complete.da9)]
// CHECK:STDOUT:   %require_complete.loc11_29: <witness> = require_complete_type %Int.loc11_41.1 [symbolic = %require_complete.loc11_29 (constants.%require_complete.486571.1)]
// CHECK:STDOUT:   %require_complete.loc11_44: <witness> = require_complete_type %Optional.loc11_72.1 [symbolic = %require_complete.loc11_44 (constants.%require_complete.b797)]
// CHECK:STDOUT:   %value.patt.loc12_16.2: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_29 (%pattern_type.a03b9a.1) = ref_binding_pattern value [symbolic = %value.patt.loc12_16.2 (constants.%value.patt.a54)]
// CHECK:STDOUT:   %value.var_patt.loc12_7.2: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_29 (%pattern_type.a03b9a.1) = var_pattern %value.patt.loc12_16.2 [symbolic = %value.var_patt.loc12_7.2 (constants.%value.var_patt)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %Int.loc11_41.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.a8f)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %Int.loc11_41.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet.720)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.03d)]
// CHECK:STDOUT:   %.loc12_32.2: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc12_32.2 (constants.%.7a7)]
// CHECK:STDOUT:   %impl.elem0.loc12_32.2: @IntRange.as.Iterate.impl.Next.%.loc12_32.2 (%.7a7) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc12_32.2 (constants.%impl.elem0.b1b)]
// CHECK:STDOUT:   %specific_impl_fn.loc12_32.2: <specific function> = specific_impl_function %impl.elem0.loc12_32.2, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc12_32.2 (constants.%specific_impl_fn.3a0)]
// CHECK:STDOUT:   %IntRange.elem: type = unbound_element_type %IntRange, %Int.loc11_41.1 [symbolic = %IntRange.elem (constants.%IntRange.elem.f64)]
// CHECK:STDOUT:   %OrderedWith.type.loc13_17.2: type = facet_type <@OrderedWith, @OrderedWith(%Int.loc11_41.1)> [symbolic = %OrderedWith.type.loc13_17.2 (constants.%OrderedWith.type.4bc)]
// CHECK:STDOUT:   %require_complete.loc13: <witness> = require_complete_type %OrderedWith.type.loc13_17.2 [symbolic = %require_complete.loc13 (constants.%require_complete.a6e)]
// CHECK:STDOUT:   %OrderedWith.assoc_type: type = assoc_entity_type @OrderedWith, @OrderedWith(%Int.loc11_41.1) [symbolic = %OrderedWith.assoc_type (constants.%OrderedWith.assoc_type.677)]
// CHECK:STDOUT:   %assoc0: @IntRange.as.Iterate.impl.Next.%OrderedWith.assoc_type (%OrderedWith.assoc_type.677) = assoc_entity element0, imports.%Core.Less.320 [symbolic = %assoc0 (constants.%assoc0.978)]
// CHECK:STDOUT:   %OrderedWith.impl_witness: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.f47, @Int.as.OrderedWith.impl.99e(%N, %N) [symbolic = %OrderedWith.impl_witness (constants.%OrderedWith.impl_witness.04c)]
// CHECK:STDOUT:   %OrderedWith.facet: @IntRange.as.Iterate.impl.Next.%OrderedWith.type.loc13_17.2 (%OrderedWith.type.4bc) = facet_value %Int.loc11_41.1, (%OrderedWith.impl_witness) [symbolic = %OrderedWith.facet (constants.%OrderedWith.facet.304)]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%Int.loc11_41.1, %OrderedWith.facet) [symbolic = %OrderedWith.WithSelf.Less.type (constants.%OrderedWith.WithSelf.Less.type.8dc)]
// CHECK:STDOUT:   %.loc13_17.2: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type, %OrderedWith.facet [symbolic = %.loc13_17.2 (constants.%.221)]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.type: type = fn_type @Int.as.OrderedWith.impl.Less.1, @Int.as.OrderedWith.impl.99e(%N, %N) [symbolic = %Int.as.OrderedWith.impl.Less.type (constants.%Int.as.OrderedWith.impl.Less.type.fc9)]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less: @IntRange.as.Iterate.impl.Next.%Int.as.OrderedWith.impl.Less.type (%Int.as.OrderedWith.impl.Less.type.fc9) = struct_value () [symbolic = %Int.as.OrderedWith.impl.Less (constants.%Int.as.OrderedWith.impl.Less.50d)]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.specific_fn: <specific function> = specific_function %Int.as.OrderedWith.impl.Less, @Int.as.OrderedWith.impl.Less.1(%N, %N) [symbolic = %Int.as.OrderedWith.impl.Less.specific_fn (constants.%Int.as.OrderedWith.impl.Less.specific_fn.e62)]
// CHECK:STDOUT:   %Inc.lookup_impl_witness: <witness> = lookup_impl_witness %Int.loc11_41.1, @Inc [symbolic = %Inc.lookup_impl_witness (constants.%Inc.lookup_impl_witness)]
// CHECK:STDOUT:   %Inc.facet: %Inc.type = facet_value %Int.loc11_41.1, (%Inc.lookup_impl_witness) [symbolic = %Inc.facet (constants.%Inc.facet)]
// CHECK:STDOUT:   %Inc.WithSelf.Op.type: type = fn_type @Inc.WithSelf.Op, @Inc.WithSelf(%Inc.facet) [symbolic = %Inc.WithSelf.Op.type (constants.%Inc.WithSelf.Op.type.db2)]
// CHECK:STDOUT:   %.loc14: type = fn_type_with_self_type %Inc.WithSelf.Op.type, %Inc.facet [symbolic = %.loc14 (constants.%.d87)]
// CHECK:STDOUT:   %impl.elem0.loc14_9.2: @IntRange.as.Iterate.impl.Next.%.loc14 (%.d87) = impl_witness_access %Inc.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc14_9.2 (constants.%impl.elem0.8d4)]
// CHECK:STDOUT:   %specific_impl_fn.loc14_9.2: <specific function> = specific_impl_function %impl.elem0.loc14_9.2, @Inc.WithSelf.Op(%Inc.facet) [symbolic = %specific_impl_fn.loc14_9.2 (constants.%specific_impl_fn.5b4)]
// CHECK:STDOUT:   %Optional.Some.type: type = fn_type @Optional.Some, @Optional(%OptionalStorage.facet.loc11_72.1) [symbolic = %Optional.Some.type (constants.%Optional.Some.type.ef0)]
// CHECK:STDOUT:   %Optional.Some: @IntRange.as.Iterate.impl.Next.%Optional.Some.type (%Optional.Some.type.ef0) = struct_value () [symbolic = %Optional.Some (constants.%Optional.Some.0cd)]
// CHECK:STDOUT:   %Optional.Some.specific_fn.loc15_42.2: <specific function> = specific_function %Optional.Some, @Optional.Some(%OptionalStorage.facet.loc11_72.1) [symbolic = %Optional.Some.specific_fn.loc15_42.2 (constants.%Optional.Some.specific_fn.949)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %Int.loc11_41.1, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.f07)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %Int.loc11_41.1, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.057)]
// CHECK:STDOUT:   %Destroy.facet.loc12_7.5: %Destroy.type = facet_value %Int.loc11_41.1, (%SubobjectDestroy.lookup_impl_witness, %DestroyImpl.lookup_impl_witness) [symbolic = %Destroy.facet.loc12_7.5 (constants.%Destroy.facet.c80)]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.3: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(%Destroy.facet.loc12_7.5) [symbolic = %SelfDestruct.specific_fn.3 (constants.%SelfDestruct.specific_fn.e7a)]
// CHECK:STDOUT:   %Optional.None.type: type = fn_type @Optional.None, @Optional(%OptionalStorage.facet.loc11_72.1) [symbolic = %Optional.None.type (constants.%Optional.None.type.3a4)]
// CHECK:STDOUT:   %Optional.None: @IntRange.as.Iterate.impl.Next.%Optional.None.type (%Optional.None.type.3a4) = struct_value () [symbolic = %Optional.None (constants.%Optional.None.78e)]
// CHECK:STDOUT:   %Optional.None.specific_fn.loc17_42.2: <specific function> = specific_function %Optional.None, @Optional.None(%OptionalStorage.facet.loc11_72.1) [symbolic = %Optional.None.specific_fn.loc17_42.2 (constants.%Optional.None.specific_fn.ebd)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @IntRange.as.Iterate.impl.Next.%IntRange (%IntRange.12e), %cursor.param: ref @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.f670f2.1)) -> out %return.param: @IntRange.as.Iterate.impl.Next.%Optional.loc11_72.1 (%Optional.bf5) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %value.var: ref @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.f670f2.1) = var_storage %value.var_patt.loc12_7.1
// CHECK:STDOUT:     %cursor.ref.loc12: ref @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.f670f2.1) = name_ref cursor, %cursor
// CHECK:STDOUT:     %.loc12_32.1: @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.f670f2.1) = acquire_value %cursor.ref.loc12
// CHECK:STDOUT:     %impl.elem0.loc12_32.1: @IntRange.as.Iterate.impl.Next.%.loc12_32.2 (%.7a7) = impl_witness_access constants.%Copy.lookup_impl_witness.a8f, element0 [symbolic = %impl.elem0.loc12_32.2 (constants.%impl.elem0.b1b)]
// CHECK:STDOUT:     %bound_method.loc12_32.1: <bound method> = bound_method %.loc12_32.1, %impl.elem0.loc12_32.1
// CHECK:STDOUT:     %specific_impl_fn.loc12_32.1: <specific function> = specific_impl_function %impl.elem0.loc12_32.1, @Copy.WithSelf.Op(constants.%Copy.facet.720) [symbolic = %specific_impl_fn.loc12_32.2 (constants.%specific_impl_fn.3a0)]
// CHECK:STDOUT:     %bound_method.loc12_32.2: <bound method> = bound_method %.loc12_32.1, %specific_impl_fn.loc12_32.1
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.f670f2.1) = call %bound_method.loc12_32.2(%.loc12_32.1)
// CHECK:STDOUT:     assign %value.var, %Copy.WithSelf.Op.call
// CHECK:STDOUT:     %.loc12_28: type = splice_block %Int.loc12 [symbolic = %Int.loc11_41.1 (constants.%Int.f670f2.1)] {
// CHECK:STDOUT:       %Core.ref.loc12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Int.ref.loc12: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:       %.loc12_27: Core.IntLiteral = specific_constant @IntRange.%N.loc4_17.2, @IntRange(constants.%N.586) [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:       %N.ref.loc12: Core.IntLiteral = name_ref N, %.loc12_27 [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:       %Int.loc12: type = class_type @Int, @Int(constants.%N.586) [symbolic = %Int.loc11_41.1 (constants.%Int.f670f2.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %value: ref @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.f670f2.1) = wrapper_binding value, %value.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %value.patt.loc12_16.1: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_29 (%pattern_type.a03b9a.1) = ref_binding_pattern value [symbolic = %value.patt.loc12_16.2 (constants.%value.patt.a54)]
// CHECK:STDOUT:       %value.var_patt.loc12_7.1: @IntRange.as.Iterate.impl.Next.%pattern_type.loc11_29 (%pattern_type.a03b9a.1) = var_pattern %value.patt.loc12_16.1 [symbolic = %value.var_patt.loc12_7.2 (constants.%value.var_patt)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %value.ref.loc13: ref @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.f670f2.1) = name_ref value, %value
// CHECK:STDOUT:     %self.ref: @IntRange.as.Iterate.impl.Next.%IntRange (%IntRange.12e) = name_ref self, %self
// CHECK:STDOUT:     %end.ref: @IntRange.as.Iterate.impl.Next.%IntRange.elem (%IntRange.elem.f64) = name_ref end, @IntRange.%field_decl.loc23 [concrete = @IntRange.%field_decl.loc23]
// CHECK:STDOUT:     %.loc13_23.1: ref @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.f670f2.1) = class_element_access %self.ref, element1
// CHECK:STDOUT:     %.loc13_23.2: @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.f670f2.1) = acquire_value %.loc13_23.1
// CHECK:STDOUT:     %OrderedWith.type.loc13_17.1: type = facet_type <@OrderedWith, @OrderedWith(constants.%Int.f670f2.1)> [symbolic = %OrderedWith.type.loc13_17.2 (constants.%OrderedWith.type.4bc)]
// CHECK:STDOUT:     %.loc13_17.1: @IntRange.as.Iterate.impl.Next.%OrderedWith.assoc_type (%OrderedWith.assoc_type.677) = specific_constant imports.%Core.import_ref.a80, @OrderedWith.WithSelf(constants.%Int.f670f2.1, constants.%Self.ead) [symbolic = %assoc0 (constants.%assoc0.978)]
// CHECK:STDOUT:     %Less.ref: @IntRange.as.Iterate.impl.Next.%OrderedWith.assoc_type (%OrderedWith.assoc_type.677) = name_ref Less, %.loc13_17.1 [symbolic = %assoc0 (constants.%assoc0.978)]
// CHECK:STDOUT:     %impl.elem0.loc13: @IntRange.as.Iterate.impl.Next.%.loc13_17.2 (%.221) = impl_witness_access constants.%OrderedWith.impl_witness.04c, element0 [symbolic = %Int.as.OrderedWith.impl.Less (constants.%Int.as.OrderedWith.impl.Less.50d)]
// CHECK:STDOUT:     %bound_method.loc13_17.1: <bound method> = bound_method %value.ref.loc13, %impl.elem0.loc13
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0.loc13, @Int.as.OrderedWith.impl.Less.1(constants.%N.586, constants.%N.586) [symbolic = %Int.as.OrderedWith.impl.Less.specific_fn (constants.%Int.as.OrderedWith.impl.Less.specific_fn.e62)]
// CHECK:STDOUT:     %bound_method.loc13_17.2: <bound method> = bound_method %value.ref.loc13, %specific_fn
// CHECK:STDOUT:     %.loc13_11: @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.f670f2.1) = acquire_value %value.ref.loc13
// CHECK:STDOUT:     %Int.as.OrderedWith.impl.Less.call: init bool = call %bound_method.loc13_17.2(%.loc13_11, %.loc13_23.2)
// CHECK:STDOUT:     %.loc13_27.1: bool = value_of_initializer %Int.as.OrderedWith.impl.Less.call
// CHECK:STDOUT:     %.loc13_27.2: bool = converted %Int.as.OrderedWith.impl.Less.call, %.loc13_27.1
// CHECK:STDOUT:     if %.loc13_27.2 br !if.then else br !if.else
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.then:
// CHECK:STDOUT:     %cursor.ref.loc14: ref @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.f670f2.1) = name_ref cursor, %cursor
// CHECK:STDOUT:     %impl.elem0.loc14_9.1: @IntRange.as.Iterate.impl.Next.%.loc14 (%.d87) = impl_witness_access constants.%Inc.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc14_9.2 (constants.%impl.elem0.8d4)]
// CHECK:STDOUT:     %bound_method.loc14_9.1: <bound method> = bound_method %cursor.ref.loc14, %impl.elem0.loc14_9.1
// CHECK:STDOUT:     %specific_impl_fn.loc14_9.1: <specific function> = specific_impl_function %impl.elem0.loc14_9.1, @Inc.WithSelf.Op(constants.%Inc.facet) [symbolic = %specific_impl_fn.loc14_9.2 (constants.%specific_impl_fn.5b4)]
// CHECK:STDOUT:     %bound_method.loc14_9.2: <bound method> = bound_method %cursor.ref.loc14, %specific_impl_fn.loc14_9.1
// CHECK:STDOUT:     %Inc.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc14_9.2(%cursor.ref.loc14)
// CHECK:STDOUT:     %Core.ref.loc15_16: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref.loc15: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %Core.ref.loc15_30: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Int.ref.loc15: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:     %.loc15_39: Core.IntLiteral = specific_constant @IntRange.%N.loc4_17.2, @IntRange(constants.%N.586) [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:     %N.ref.loc15: Core.IntLiteral = name_ref N, %.loc15_39 [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:     %Int.loc15: type = class_type @Int, @Int(constants.%N.586) [symbolic = %Int.loc11_41.1 (constants.%Int.f670f2.1)]
// CHECK:STDOUT:     %OptionalStorage.facet.loc15: %OptionalStorage.type = facet_value %Int.loc15, (constants.%OptionalStorage.lookup_impl_witness.9d8) [symbolic = %OptionalStorage.facet.loc11_72.1 (constants.%OptionalStorage.facet.d6e)]
// CHECK:STDOUT:     %.loc15_41: %OptionalStorage.type = converted %Int.loc15, %OptionalStorage.facet.loc15 [symbolic = %OptionalStorage.facet.loc11_72.1 (constants.%OptionalStorage.facet.d6e)]
// CHECK:STDOUT:     %Optional.loc15: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.d6e) [symbolic = %Optional.loc11_72.1 (constants.%Optional.bf5)]
// CHECK:STDOUT:     %.loc15_42: @IntRange.as.Iterate.impl.Next.%Optional.Some.type (%Optional.Some.type.ef0) = specific_constant imports.%Core.import_ref.b48, @Optional(constants.%OptionalStorage.facet.d6e) [symbolic = %Optional.Some (constants.%Optional.Some.0cd)]
// CHECK:STDOUT:     %Some.ref: @IntRange.as.Iterate.impl.Next.%Optional.Some.type (%Optional.Some.type.ef0) = name_ref Some, %.loc15_42 [symbolic = %Optional.Some (constants.%Optional.Some.0cd)]
// CHECK:STDOUT:     %value.ref.loc15: ref @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.f670f2.1) = name_ref value, %value
// CHECK:STDOUT:     %Optional.Some.specific_fn.loc15_42.1: <specific function> = specific_function %Some.ref, @Optional.Some(constants.%OptionalStorage.facet.d6e) [symbolic = %Optional.Some.specific_fn.loc15_42.2 (constants.%Optional.Some.specific_fn.949)]
// CHECK:STDOUT:     %.loc11_72.1: ref @IntRange.as.Iterate.impl.Next.%Optional.loc11_72.1 (%Optional.bf5) = splice_block %return.param {}
// CHECK:STDOUT:     %.loc15_48: @IntRange.as.Iterate.impl.Next.%Int.loc11_41.1 (%Int.f670f2.1) = acquire_value %value.ref.loc15
// CHECK:STDOUT:     %Optional.Some.call: init @IntRange.as.Iterate.impl.Next.%Optional.loc11_72.1 (%Optional.bf5) to %.loc11_72.1 = call %Optional.Some.specific_fn.loc15_42.1(%.loc15_48)
// CHECK:STDOUT:     %Destroy.facet.loc12_7.1: %Destroy.type = facet_value constants.%Int.f670f2.1, (constants.%SubobjectDestroy.lookup_impl_witness.f07, constants.%DestroyImpl.lookup_impl_witness.057) [symbolic = %Destroy.facet.loc12_7.5 (constants.%Destroy.facet.c80)]
// CHECK:STDOUT:     %.loc12_7.1: %Destroy.type = converted constants.%Int.f670f2.1, %Destroy.facet.loc12_7.1 [symbolic = %Destroy.facet.loc12_7.5 (constants.%Destroy.facet.c80)]
// CHECK:STDOUT:     %Destroy.facet.loc12_7.2: %Destroy.type = facet_value constants.%Int.f670f2.1, (constants.%SubobjectDestroy.lookup_impl_witness.f07, constants.%DestroyImpl.lookup_impl_witness.057) [symbolic = %Destroy.facet.loc12_7.5 (constants.%Destroy.facet.c80)]
// CHECK:STDOUT:     %.loc12_7.2: %Destroy.type = converted constants.%Int.f670f2.1, %Destroy.facet.loc12_7.2 [symbolic = %Destroy.facet.loc12_7.5 (constants.%Destroy.facet.c80)]
// CHECK:STDOUT:     %SelfDestruct.specific_fn.1: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.c80) [symbolic = %SelfDestruct.specific_fn.3 (constants.%SelfDestruct.specific_fn.e7a)]
// CHECK:STDOUT:     %SelfDestruct.call.loc12_7.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%value.var)
// CHECK:STDOUT:     return %Optional.Some.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.else:
// CHECK:STDOUT:     %Core.ref.loc17_16: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref.loc17: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %Core.ref.loc17_30: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Int.ref.loc17: %Int.type = name_ref Int, imports.%Core.Int [concrete = constants.%Int.generic]
// CHECK:STDOUT:     %.loc17_39: Core.IntLiteral = specific_constant @IntRange.%N.loc4_17.2, @IntRange(constants.%N.586) [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:     %N.ref.loc17: Core.IntLiteral = name_ref N, %.loc17_39 [symbolic = %N (constants.%N.586)]
// CHECK:STDOUT:     %Int.loc17: type = class_type @Int, @Int(constants.%N.586) [symbolic = %Int.loc11_41.1 (constants.%Int.f670f2.1)]
// CHECK:STDOUT:     %OptionalStorage.facet.loc17: %OptionalStorage.type = facet_value %Int.loc17, (constants.%OptionalStorage.lookup_impl_witness.9d8) [symbolic = %OptionalStorage.facet.loc11_72.1 (constants.%OptionalStorage.facet.d6e)]
// CHECK:STDOUT:     %.loc17_41: %OptionalStorage.type = converted %Int.loc17, %OptionalStorage.facet.loc17 [symbolic = %OptionalStorage.facet.loc11_72.1 (constants.%OptionalStorage.facet.d6e)]
// CHECK:STDOUT:     %Optional.loc17: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.d6e) [symbolic = %Optional.loc11_72.1 (constants.%Optional.bf5)]
// CHECK:STDOUT:     %.loc17_42: @IntRange.as.Iterate.impl.Next.%Optional.None.type (%Optional.None.type.3a4) = specific_constant imports.%Core.import_ref.4d2, @Optional(constants.%OptionalStorage.facet.d6e) [symbolic = %Optional.None (constants.%Optional.None.78e)]
// CHECK:STDOUT:     %None.ref: @IntRange.as.Iterate.impl.Next.%Optional.None.type (%Optional.None.type.3a4) = name_ref None, %.loc17_42 [symbolic = %Optional.None (constants.%Optional.None.78e)]
// CHECK:STDOUT:     %Optional.None.specific_fn.loc17_42.1: <specific function> = specific_function %None.ref, @Optional.None(constants.%OptionalStorage.facet.d6e) [symbolic = %Optional.None.specific_fn.loc17_42.2 (constants.%Optional.None.specific_fn.ebd)]
// CHECK:STDOUT:     %.loc11_72.2: ref @IntRange.as.Iterate.impl.Next.%Optional.loc11_72.1 (%Optional.bf5) = splice_block %return.param {}
// CHECK:STDOUT:     %Optional.None.call: init @IntRange.as.Iterate.impl.Next.%Optional.loc11_72.1 (%Optional.bf5) to %.loc11_72.2 = call %Optional.None.specific_fn.loc17_42.1()
// CHECK:STDOUT:     %Destroy.facet.loc12_7.3: %Destroy.type = facet_value constants.%Int.f670f2.1, (constants.%SubobjectDestroy.lookup_impl_witness.f07, constants.%DestroyImpl.lookup_impl_witness.057) [symbolic = %Destroy.facet.loc12_7.5 (constants.%Destroy.facet.c80)]
// CHECK:STDOUT:     %.loc12_7.3: %Destroy.type = converted constants.%Int.f670f2.1, %Destroy.facet.loc12_7.3 [symbolic = %Destroy.facet.loc12_7.5 (constants.%Destroy.facet.c80)]
// CHECK:STDOUT:     %Destroy.facet.loc12_7.4: %Destroy.type = facet_value constants.%Int.f670f2.1, (constants.%SubobjectDestroy.lookup_impl_witness.f07, constants.%DestroyImpl.lookup_impl_witness.057) [symbolic = %Destroy.facet.loc12_7.5 (constants.%Destroy.facet.c80)]
// CHECK:STDOUT:     %.loc12_7.4: %Destroy.type = converted constants.%Int.f670f2.1, %Destroy.facet.loc12_7.4 [symbolic = %Destroy.facet.loc12_7.5 (constants.%Destroy.facet.c80)]
// CHECK:STDOUT:     %SelfDestruct.specific_fn.2: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.c80) [symbolic = %SelfDestruct.specific_fn.3 (constants.%SelfDestruct.specific_fn.e7a)]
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
// CHECK:STDOUT:   %.loc27_22: %IntRange.Make.type.480 = specific_constant @IntRange.%IntRange.Make.decl, @IntRange(constants.%int_32) [concrete = constants.%IntRange.Make.429]
// CHECK:STDOUT:   %Make.ref: %IntRange.Make.type.480 = name_ref Make, %.loc27_22 [concrete = constants.%IntRange.Make.429]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc27_28.1: <bound method> = bound_method %int_0, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc27_28.2: <bound method> = bound_method %int_0, %specific_fn [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc27_28.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc27_28.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc27_28.2: %i32 = converted %int_0, %.loc27_28.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %end.ref: %i32 = name_ref end, %end
// CHECK:STDOUT:   %IntRange.Make.specific_fn: <specific function> = specific_function %Make.ref, @IntRange.Make(constants.%int_32) [concrete = constants.%IntRange.Make.specific_fn]
// CHECK:STDOUT:   %.loc26_34.1: ref %IntRange.773 = splice_block %return.param {}
// CHECK:STDOUT:   %IntRange.Make.call: init %IntRange.773 to %.loc26_34.1 = call %IntRange.Make.specific_fn(%.loc27_28.2, %end.ref)
// CHECK:STDOUT:   return %IntRange.Make.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @IntRange(constants.%N.586) {
// CHECK:STDOUT:   %N.patt.loc4_17.2 => constants.%N.patt.f39
// CHECK:STDOUT:   %N.loc4_17.1 => constants.%N.586
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %IntRange.Make.type => constants.%IntRange.Make.type.336
// CHECK:STDOUT:   %IntRange.Make => constants.%IntRange.Make.b2d
// CHECK:STDOUT:   %Int.loc22_32.2 => constants.%Int.f670f2.1
// CHECK:STDOUT:   %require_complete => constants.%require_complete.486571.1
// CHECK:STDOUT:   %IntRange => constants.%IntRange.12e
// CHECK:STDOUT:   %IntRange.elem => constants.%IntRange.elem.f64
// CHECK:STDOUT:   %struct_type.start.end => constants.%struct_type.start.end.bc4
// CHECK:STDOUT:   %complete_type.loc24_1.2 => constants.%complete_type.617
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @IntRange.Make(constants.%N.586) {
// CHECK:STDOUT:   %N => constants.%N.586
// CHECK:STDOUT:   %Int.loc5_28.1 => constants.%Int.f670f2.1
// CHECK:STDOUT:   %pattern_type.loc5_16 => constants.%pattern_type.a03b9a.1
// CHECK:STDOUT:   %start.param_patt.loc5_16.2 => constants.%start.param_patt.0c2
// CHECK:STDOUT:   %start.patt.loc5_16.2 => constants.%start.patt.d26
// CHECK:STDOUT:   %end.param_patt.loc5_34.2 => constants.%end.param_patt.daf
// CHECK:STDOUT:   %end.patt.loc5_34.2 => constants.%end.patt.4ff
// CHECK:STDOUT:   %IntRange => constants.%IntRange.12e
// CHECK:STDOUT:   %.loc5_52.1 => constants.%.a55
// CHECK:STDOUT:   %pattern_type.loc5_52 => constants.%pattern_type.780
// CHECK:STDOUT:   %return.param_patt.loc5_52.2 => constants.%return.param_patt.b91
// CHECK:STDOUT:   %return.patt.loc5_49.2 => constants.%return.patt.b9c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @IntRange.as.Iterate.impl(constants.%N.586) {
// CHECK:STDOUT:   %N => constants.%N.586
// CHECK:STDOUT:   %IntRange => constants.%IntRange.12e
// CHECK:STDOUT:   %Int.loc9_54.1 => constants.%Int.f670f2.1
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%SubobjectDestroy.lookup_impl_witness.f07
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.lookup_impl_witness.057
// CHECK:STDOUT:   %Destroy.facet.loc9_54.1 => constants.%Destroy.facet.c80
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.lookup_impl_witness.a8f
// CHECK:STDOUT:   %facet_value.loc9_85.1 => constants.%facet_value
// CHECK:STDOUT:   %Iterate_where.type => constants.%Iterate_where.type.413
// CHECK:STDOUT:   %.loc9_87 => constants.%.147
// CHECK:STDOUT:   %Iterate.impl_witness.loc9_87.2 => constants.%Iterate.impl_witness.d52
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.NewCursor.type => constants.%IntRange.as.Iterate.impl.NewCursor.type
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.NewCursor => constants.%IntRange.as.Iterate.impl.NewCursor
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.Next.type => constants.%IntRange.as.Iterate.impl.Next.type
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.Next => constants.%IntRange.as.Iterate.impl.Next
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @IntRange.as.Iterate.impl.NewCursor(constants.%N.586) {
// CHECK:STDOUT:   %N => constants.%N.586
// CHECK:STDOUT:   %IntRange => constants.%IntRange.12e
// CHECK:STDOUT:   %pattern_type.loc10_18 => constants.%pattern_type.780
// CHECK:STDOUT:   %self.param_patt.loc10_18.2 => constants.%self.param_patt.466
// CHECK:STDOUT:   %self.patt.loc10_18.2 => constants.%self.patt.44a
// CHECK:STDOUT:   %Int.loc10_37.1 => constants.%Int.f670f2.1
// CHECK:STDOUT:   %.loc10_37.1 => constants.%.8ee937.1
// CHECK:STDOUT:   %pattern_type.loc10_37 => constants.%pattern_type.a03b9a.1
// CHECK:STDOUT:   %return.param_patt.loc10_37.2 => constants.%return.param_patt.4bb799.1
// CHECK:STDOUT:   %return.patt.loc10_24.2 => constants.%return.patt.241
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @IntRange.as.Iterate.impl.Next(constants.%N.586) {
// CHECK:STDOUT:   %N => constants.%N.586
// CHECK:STDOUT:   %IntRange => constants.%IntRange.12e
// CHECK:STDOUT:   %pattern_type.loc11_13 => constants.%pattern_type.780
// CHECK:STDOUT:   %self.param_patt.loc11_13.2 => constants.%self.param_patt.466
// CHECK:STDOUT:   %self.patt.loc11_13.2 => constants.%self.patt.44a
// CHECK:STDOUT:   %Int.loc11_41.1 => constants.%Int.f670f2.1
// CHECK:STDOUT:   %pattern_type.loc11_29 => constants.%pattern_type.a03b9a.1
// CHECK:STDOUT:   %cursor.param_patt.loc11_29.2 => constants.%cursor.param_patt.901
// CHECK:STDOUT:   %cursor.patt.loc11_29.2 => constants.%cursor.patt.73c
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness => constants.%OptionalStorage.lookup_impl_witness.9d8
// CHECK:STDOUT:   %OptionalStorage.facet.loc11_72.1 => constants.%OptionalStorage.facet.d6e
// CHECK:STDOUT:   %Optional.loc11_72.1 => constants.%Optional.bf5
// CHECK:STDOUT:   %.loc11_72.3 => constants.%.b71
// CHECK:STDOUT:   %pattern_type.loc11_72 => constants.%pattern_type.c33
// CHECK:STDOUT:   %return.param_patt.loc11_72.2 => constants.%return.param_patt.e90
// CHECK:STDOUT:   %return.patt.loc11_44.2 => constants.%return.patt.3f3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @IntRange(constants.%int_32) {
// CHECK:STDOUT:   %N.patt.loc4_17.2 => constants.%N.patt.f39
// CHECK:STDOUT:   %N.loc4_17.1 => constants.%int_32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %IntRange.Make.type => constants.%IntRange.Make.type.480
// CHECK:STDOUT:   %IntRange.Make => constants.%IntRange.Make.429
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
// CHECK:STDOUT:   %.loc5_52.1 => constants.%.befc
// CHECK:STDOUT:   %pattern_type.loc5_52 => constants.%pattern_type.9c3
// CHECK:STDOUT:   %return.param_patt.loc5_52.2 => constants.%return.param_patt.82a
// CHECK:STDOUT:   %return.patt.loc5_49.2 => constants.%return.patt.9e6
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5_16 => constants.%complete_type.f8a
// CHECK:STDOUT:   %require_complete.loc5_49 => constants.%complete_type.a5c
// CHECK:STDOUT:   %struct_type.start.end => constants.%struct_type.start.end.7e8
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.impl_witness.2b9
// CHECK:STDOUT:   %Copy.facet => constants.%Copy.facet.35a
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.0a9
// CHECK:STDOUT:   %.loc6_22 => constants.%.14c
// CHECK:STDOUT:   %impl.elem0.loc6_22.2 => constants.%Int.as.Copy.impl.Op.429
// CHECK:STDOUT:   %specific_impl_fn.loc6_22.2 => constants.%Int.as.Copy.impl.Op.specific_fn
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_array_bound.carbon = $generic_array_bound
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %N.patt.f39: %pattern_type.dc0 = symbolic_binding_pattern N, 0 [symbolic]
// CHECK:STDOUT:   %N.586: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N.586) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Array.type: type = parameterized_class_name_type @Array [concrete]
// CHECK:STDOUT:   %Array.generic: %Array.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.5b4: Core.IntLiteral = symbolic_binding N, 1 [symbolic]
// CHECK:STDOUT:   %Array.fe8: type = class_type @Array, @Array(%i32, %N.586) [symbolic]
// CHECK:STDOUT:   %pattern_type.c45: type = pattern_type %Array.fe8 [symbolic]
// CHECK:STDOUT:   %values.param_patt: %pattern_type.c45 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %values.patt: %pattern_type.c45 = wrapper_binding_pattern values, %values.param_patt [symbolic]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Sum.type: type = fn_type @Sum [concrete]
// CHECK:STDOUT:   %Sum: %Sum.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %require_complete.f23: <witness> = require_complete_type %Array.fe8 [symbolic]
// CHECK:STDOUT:   %sum.patt: %pattern_type.d94 = ref_binding_pattern sum [concrete]
// CHECK:STDOUT:   %sum.var_patt: %pattern_type.d94 = var_pattern %sum.patt [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.2: type = class_type @Int, @Int(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.e61: type = facet_type <@IntFitsIn, @IntFitsIn(%Int.f670f2.2) & @AnyInt> [symbolic]
// CHECK:STDOUT:   %From.776: %facet_type.e61 = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.021: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%To, %From.776) [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.c43: %From.as_type.as.ImplicitAs.impl.Convert.type.021 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.type.9fe: type = fn_type @Int.as.AnyInt.impl.AsInt, @Int.as.AnyInt.impl(%N.586) [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.c51: %Int.as.AnyInt.impl.AsInt.type.9fe = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.98b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %value.patt.1b5: %pattern_type.d94 = value_binding_pattern value [concrete]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.7f6: type = fn_type @Optional.Get, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.Get.d28: %Optional.Get.type.7f6 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.4b0: type = fn_type @Optional.HasValue, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.05f: %Optional.HasValue.type.4b0 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.6f0: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.74f: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.188: %T.as_type.as.OptionalStorage.impl.Get.type.74f = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.8aa: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.8ed: %T.as_type.as.OptionalStorage.impl.Has.type.8aa = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.695: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.39d: %T.as_type.as.OptionalStorage.impl.Some.type.695 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.38d: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.f46: %T.as_type.as.OptionalStorage.impl.None.type.38d = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.c3c: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.103: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.020: %Destroy.type = facet_value %DefaultOptionalStorage.6f0, (%SubobjectDestroy.lookup_impl_witness.c3c, %DestroyImpl.lookup_impl_witness.103) [symbolic]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.type.286: type = fn_type @Array.as.Iterate.impl.Next, @Array.as.Iterate.impl(%T.745, %N.5b4) [symbolic]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.419: %Array.as.Iterate.impl.Next.type.286 = struct_value () [symbolic]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.type.939: type = fn_type @Array.as.Iterate.impl.NewCursor, @Array.as.Iterate.impl(%T.745, %N.5b4) [symbolic]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.d67: %Array.as.Iterate.impl.NewCursor.type.939 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.1: type = fn_type @SubobjectDestroy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.1: %SubobjectDestroy.WithSelf.Op.type.2cb159.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ac2: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %Destroy.facet.6a5: %Destroy.type = facet_value %i32, (%custom_witness.d60edf.1, %DestroyImpl.impl_witness.ac2) [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.586) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %facet_value.69c: %facet_type.130 = facet_value %i32, (%Copy.impl_witness.2b9, %custom_witness.d60edf.1, %DestroyImpl.impl_witness.ac2) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.f5f: <witness> = impl_witness imports.%Iterate.impl_witness_table.b03, @Array.as.Iterate.impl(%facet_value.69c, %N.586) [symbolic]
// CHECK:STDOUT:   %Iterate.facet.ea9: %Iterate.type = facet_value %Array.fe8, (%Iterate.impl_witness.f5f) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.286: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.ea9) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.e41: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.ea9) [symbolic]
// CHECK:STDOUT:   %.003: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.286, %Iterate.facet.ea9 [symbolic]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.type.0ad: type = fn_type @Array.as.Iterate.impl.NewCursor, @Array.as.Iterate.impl(%facet_value.69c, %N.586) [symbolic]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.476: %Array.as.Iterate.impl.NewCursor.type.0ad = struct_value () [symbolic]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.type.457: type = fn_type @Array.as.Iterate.impl.Next, @Array.as.Iterate.impl(%facet_value.69c, %N.586) [symbolic]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.9d3: %Array.as.Iterate.impl.Next.type.457 = struct_value () [symbolic]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %Array.as.Iterate.impl.NewCursor.476, @Array.as.Iterate.impl.NewCursor(%facet_value.69c, %N.586) [symbolic]
// CHECK:STDOUT:   %.9ec: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.e41, %Iterate.facet.ea9 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.165: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.69c) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.95f: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.533, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.69c) [concrete]
// CHECK:STDOUT:   %MaybeUnformed.cfb: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.6a5) [concrete]
// CHECK:STDOUT:   %.b31: type = maybe_unformed_type %i32 [concrete]
// CHECK:STDOUT:   %struct_type.value.has_value.326: type = struct_type {.value: %MaybeUnformed.cfb, .has_value: bool} [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.1f6: %Destroy.type = facet_value %DefaultOptionalStorage.165, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.95f) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.b7d: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.69c) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.cb0: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.b7d) [concrete]
// CHECK:STDOUT:   %Optional.270: type = class_type @Optional, @Optional(%OptionalStorage.facet.cb0) [concrete]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %Array.as.Iterate.impl.Next.9d3, @Array.as.Iterate.impl.Next(%facet_value.69c, %N.586) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.507: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.cb0) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.8ba: %Optional.HasValue.type.507 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.054: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.cb0) [concrete]
// CHECK:STDOUT:   %Optional.Get.f7f: %Optional.Get.type.054 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.4d6: <specific function> = specific_function %Optional.HasValue.8ba, @Optional.HasValue(%OptionalStorage.facet.cb0) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Optional.Get.f7f, @Optional.Get(%OptionalStorage.facet.cb0) [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.2fb: type = generic_interface_type @AddAssignWith [concrete]
// CHECK:STDOUT:   %AddAssignWith.generic: %AddAssignWith.type.2fb = struct_value () [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.243: type = facet_type <@AddAssignWith, @AddAssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.2 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.4b4882.1: type = fn_type @Int.as.AddAssignWith.impl.Op.1, @Int.as.AddAssignWith.impl(%N.586, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.b7ae8f.1: %Int.as.AddAssignWith.impl.Op.type.4b4882.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.4b4882.2: type = fn_type @Int.as.AddAssignWith.impl.Op.2, @Int.as.AddAssignWith.impl(%N.586, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.b7ae8f.2: %Int.as.AddAssignWith.impl.Op.type.4b4882.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.53e: type = facet_type <@IntFitsIn, @IntFitsIn(%i32) & @AnyInt> [concrete]
// CHECK:STDOUT:   %custom_witness.633: <witness> = custom_witness (), @IntFitsIn, @IntFitsIn(%i32) [concrete]
// CHECK:STDOUT:   %AnyInt.impl_witness.5e0: <witness> = impl_witness imports.%AnyInt.impl_witness_table, @Int.as.AnyInt.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.cba: %facet_type.53e = facet_value %i32, (%custom_witness.633, %AnyInt.impl_witness.5e0) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.54a: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.883, @From.as_type.as.ImplicitAs.impl(%int_32, %facet_value.cba) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.a05: %ImplicitAs.type.c90 = facet_value %i32, (%ImplicitAs.impl_witness.54a) [concrete]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.1e3: <witness> = impl_witness imports.%AddAssignWith.impl_witness_table.158, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.a05) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.7c0: %AddAssignWith.type.243 = facet_value %i32, (%AddAssignWith.impl_witness.1e3) [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.e7d: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%i32, %AddAssignWith.facet.7c0) [concrete]
// CHECK:STDOUT:   %.41d: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.e7d, %AddAssignWith.facet.7c0 [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.758273.1: type = fn_type @Int.as.AddAssignWith.impl.Op.2, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.a05) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.549aa9.1: %Int.as.AddAssignWith.impl.Op.type.758273.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.758273.2: type = fn_type @Int.as.AddAssignWith.impl.Op.1, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.a05) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.549aa9.2: %Int.as.AddAssignWith.impl.Op.type.758273.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.2aca84.1: <specific function> = specific_function %Int.as.AddAssignWith.impl.Op.549aa9.2, @Int.as.AddAssignWith.impl.Op.1(%int_32, %ImplicitAs.facet.a05) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.2aca84.2: <specific function> = specific_function %Int.as.AddAssignWith.impl.Op.549aa9.1, @Int.as.AddAssignWith.impl.Op.2(%int_32, %ImplicitAs.facet.a05) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc8_28.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.42c: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.1f6) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d82: %SubobjectDestroy.type = facet_value %Optional.270, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.c9e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d82) [concrete]
// CHECK:STDOUT:   %Destroy.facet.61d: %Destroy.type = facet_value %Optional.270, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.c9e) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.562: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.61d) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.043: @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert.type (%From.as_type.as.ImplicitAs.impl.Convert.type.021) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert (constants.%From.as_type.as.ImplicitAs.impl.Convert.c43)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.883 = impl_witness_table (%Core.import_ref.043), @From.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.f5f: Core.IntLiteral = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%N (constants.%N.586)]
// CHECK:STDOUT:   %Core.import_ref.e37: @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt.type (%Int.as.AnyInt.impl.AsInt.type.9fe) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt (constants.%Int.as.AnyInt.impl.AsInt.c51)]
// CHECK:STDOUT:   %AnyInt.impl_witness_table = impl_witness_table (%Core.import_ref.f5f, %Core.import_ref.e37), @Int.as.AnyInt.impl [concrete]
// CHECK:STDOUT:   %Core.Iterate: type = import_ref Core//prelude/iterate, Iterate, loaded [concrete = constants.%Iterate.type]
// CHECK:STDOUT:   %Core.import_ref.d9a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.020)]
// CHECK:STDOUT:   %Core.import_ref.2e6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.38d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.f46)]
// CHECK:STDOUT:   %Core.import_ref.8049: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.695) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.39d)]
// CHECK:STDOUT:   %Core.import_ref.f49: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.8aa) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.8ed)]
// CHECK:STDOUT:   %Core.import_ref.c8c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.74f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.188)]
// CHECK:STDOUT:   %Core.import_ref.1cf = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.f67 = impl_witness_table (%Core.import_ref.d9a, %Core.import_ref.2e6, %Core.import_ref.8049, %Core.import_ref.f49, %Core.import_ref.c8c, %Core.import_ref.1cf), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.191: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.4b0) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.05f)]
// CHECK:STDOUT:   %Core.import_ref.6c47: @Optional.%Optional.Get.type (%Optional.Get.type.7f6) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.d28)]
// CHECK:STDOUT:   %Core.import_ref.c46b5c.1 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.e43 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.7e9: @Array.as.Iterate.impl.%Array.as.Iterate.impl.NewCursor.type (%Array.as.Iterate.impl.NewCursor.type.939) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @Array.as.Iterate.impl.%Array.as.Iterate.impl.NewCursor (constants.%Array.as.Iterate.impl.NewCursor.d67)]
// CHECK:STDOUT:   %Core.import_ref.161: @Array.as.Iterate.impl.%Array.as.Iterate.impl.Next.type (%Array.as.Iterate.impl.Next.type.286) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @Array.as.Iterate.impl.%Array.as.Iterate.impl.Next (constants.%Array.as.Iterate.impl.Next.419)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.b03 = impl_witness_table (%Core.import_ref.c46b5c.1, %Core.import_ref.e43, %Core.import_ref.7e9, %Core.import_ref.161), @Array.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.28a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.28a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.cb3: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.533 = impl_witness_table (%Core.import_ref.cb3), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.AddAssignWith: %AddAssignWith.type.2fb = import_ref Core//prelude/operators/arithmetic, AddAssignWith, loaded [concrete = constants.%AddAssignWith.generic]
// CHECK:STDOUT:   %Core.import_ref.97d: @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.type.2 (%Int.as.AddAssignWith.impl.Op.type.4b4882.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.2 (constants.%Int.as.AddAssignWith.impl.Op.b7ae8f.1)]
// CHECK:STDOUT:   %AddAssignWith.impl_witness_table.158 = impl_witness_table (%Core.import_ref.97d), @Int.as.AddAssignWith.impl [concrete]
// CHECK:STDOUT:   %Core.Op.9ba: @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.type.1 (%Int.as.AddAssignWith.impl.Op.type.4b4882.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.1 (constants.%Int.as.AddAssignWith.impl.Op.b7ae8f.2)]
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
// CHECK:STDOUT:     %N.patt.loc6_9.1: %pattern_type.dc0 = symbolic_binding_pattern N, 0 [symbolic = %N.patt.loc6_9.2 (constants.%N.patt.f39)]
// CHECK:STDOUT:     %values.param_patt.loc6_34.1: @Sum.%pattern_type (%pattern_type.c45) = value_param_pattern [symbolic = %values.param_patt.loc6_34.2 (constants.%values.param_patt)]
// CHECK:STDOUT:     %values.patt.loc6_34.1: @Sum.%pattern_type (%pattern_type.c45) = wrapper_binding_pattern values, %values.param_patt.loc6_34.1 [symbolic = %values.patt.loc6_34.2 (constants.%values.patt)]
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
// CHECK:STDOUT:     %N.loc6_9.2: Core.IntLiteral = symbolic_binding N, 0 [symbolic = %N.loc6_9.1 (constants.%N.586)]
// CHECK:STDOUT:     %values.param: @Sum.%Array.loc6_48.1 (%Array.fe8) = value_param call_param0
// CHECK:STDOUT:     %.loc6_48: type = splice_block %Array.loc6_48.2 [symbolic = %Array.loc6_48.1 (constants.%Array.fe8)] {
// CHECK:STDOUT:       %i32.loc6_42: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %N.ref: Core.IntLiteral = name_ref N, %N.loc6_9.2 [symbolic = %N.loc6_9.1 (constants.%N.586)]
// CHECK:STDOUT:       %Array.loc6_48.2: type = class_type @Array, @Array(constants.%i32, constants.%N.586) [symbolic = %Array.loc6_48.1 (constants.%Array.fe8)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %values: @Sum.%Array.loc6_48.1 (%Array.fe8) = wrapper_binding values, %values.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Sum(%N.loc6_9.2: Core.IntLiteral) {
// CHECK:STDOUT:   %N.patt.loc6_9.2: %pattern_type.dc0 = symbolic_binding_pattern N, 0 [symbolic = %N.patt.loc6_9.2 (constants.%N.patt.f39)]
// CHECK:STDOUT:   %N.loc6_9.1: Core.IntLiteral = symbolic_binding N, 0 [symbolic = %N.loc6_9.1 (constants.%N.586)]
// CHECK:STDOUT:   %Array.loc6_48.1: type = class_type @Array, @Array(constants.%i32, %N.loc6_9.1) [symbolic = %Array.loc6_48.1 (constants.%Array.fe8)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Array.loc6_48.1 [symbolic = %pattern_type (constants.%pattern_type.c45)]
// CHECK:STDOUT:   %values.param_patt.loc6_34.2: @Sum.%pattern_type (%pattern_type.c45) = value_param_pattern [symbolic = %values.param_patt.loc6_34.2 (constants.%values.param_patt)]
// CHECK:STDOUT:   %values.patt.loc6_34.2: @Sum.%pattern_type (%pattern_type.c45) = wrapper_binding_pattern values, %values.param_patt.loc6_34.2 [symbolic = %values.patt.loc6_34.2 (constants.%values.patt)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Array.loc6_48.1 [symbolic = %require_complete (constants.%require_complete.f23)]
// CHECK:STDOUT:   %Iterate.impl_witness: <witness> = impl_witness imports.%Iterate.impl_witness_table.b03, @Array.as.Iterate.impl(constants.%facet_value.69c, %N.loc6_9.1) [symbolic = %Iterate.impl_witness (constants.%Iterate.impl_witness.f5f)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %Array.loc6_48.1, (%Iterate.impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.ea9)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.286)]
// CHECK:STDOUT:   %.loc8_28.15: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc8_28.15 (constants.%.003)]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.type: type = fn_type @Array.as.Iterate.impl.NewCursor, @Array.as.Iterate.impl(constants.%facet_value.69c, %N.loc6_9.1) [symbolic = %Array.as.Iterate.impl.NewCursor.type (constants.%Array.as.Iterate.impl.NewCursor.type.0ad)]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor: @Sum.%Array.as.Iterate.impl.NewCursor.type (%Array.as.Iterate.impl.NewCursor.type.0ad) = struct_value () [symbolic = %Array.as.Iterate.impl.NewCursor (constants.%Array.as.Iterate.impl.NewCursor.476)]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %Array.as.Iterate.impl.NewCursor, @Array.as.Iterate.impl.NewCursor(constants.%facet_value.69c, %N.loc6_9.1) [symbolic = %Array.as.Iterate.impl.NewCursor.specific_fn (constants.%Array.as.Iterate.impl.NewCursor.specific_fn)]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.e41)]
// CHECK:STDOUT:   %.loc8_28.16: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc8_28.16 (constants.%.9ec)]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.type: type = fn_type @Array.as.Iterate.impl.Next, @Array.as.Iterate.impl(constants.%facet_value.69c, %N.loc6_9.1) [symbolic = %Array.as.Iterate.impl.Next.type (constants.%Array.as.Iterate.impl.Next.type.457)]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next: @Sum.%Array.as.Iterate.impl.Next.type (%Array.as.Iterate.impl.Next.type.457) = struct_value () [symbolic = %Array.as.Iterate.impl.Next (constants.%Array.as.Iterate.impl.Next.9d3)]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %Array.as.Iterate.impl.Next, @Array.as.Iterate.impl.Next(constants.%facet_value.69c, %N.loc6_9.1) [symbolic = %Array.as.Iterate.impl.Next.specific_fn (constants.%Array.as.Iterate.impl.Next.specific_fn)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%values.param: @Sum.%Array.loc6_48.1 (%Array.fe8)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %sum.var: ref %i32 = var_storage %sum.var_patt
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc7: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:     %bound_method.loc7_3.1: <bound method> = bound_method %int_0, %impl.elem0.loc7 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:     %specific_fn.loc7: <specific function> = specific_function %impl.elem0.loc7, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:     %bound_method.loc7_3.2: <bound method> = bound_method %int_0, %specific_fn.loc7 [concrete = constants.%bound_method.98b]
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
// CHECK:STDOUT:     %values.ref: @Sum.%Array.loc6_48.1 (%Array.fe8) = name_ref values, %values
// CHECK:STDOUT:     %impl.elem2: @Sum.%.loc8_28.15 (%.003) = impl_witness_access constants.%Iterate.impl_witness.f5f, element2 [symbolic = %Array.as.Iterate.impl.NewCursor (constants.%Array.as.Iterate.impl.NewCursor.476)]
// CHECK:STDOUT:     %bound_method.loc8_28.1: <bound method> = bound_method %values.ref, %impl.elem2
// CHECK:STDOUT:     %specific_fn.loc8_28.1: <specific function> = specific_function %impl.elem2, @Array.as.Iterate.impl.NewCursor(constants.%facet_value.69c, constants.%N.586) [symbolic = %Array.as.Iterate.impl.NewCursor.specific_fn (constants.%Array.as.Iterate.impl.NewCursor.specific_fn)]
// CHECK:STDOUT:     %bound_method.loc8_28.2: <bound method> = bound_method %values.ref, %specific_fn.loc8_28.1
// CHECK:STDOUT:     %Array.as.Iterate.impl.NewCursor.call: init %i32 = call %bound_method.loc8_28.2(%values.ref)
// CHECK:STDOUT:     %var: ref %i32 = var_storage invalid
// CHECK:STDOUT:     assign %var, %Array.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3: @Sum.%.loc8_28.16 (%.9ec) = impl_witness_access constants.%Iterate.impl_witness.f5f, element3 [symbolic = %Array.as.Iterate.impl.Next (constants.%Array.as.Iterate.impl.Next.9d3)]
// CHECK:STDOUT:     %bound_method.loc8_28.3: <bound method> = bound_method %values.ref, %impl.elem3
// CHECK:STDOUT:     %specific_fn.loc8_28.2: <specific function> = specific_function %impl.elem3, @Array.as.Iterate.impl.Next(constants.%facet_value.69c, constants.%N.586) [symbolic = %Array.as.Iterate.impl.Next.specific_fn (constants.%Array.as.Iterate.impl.Next.specific_fn)]
// CHECK:STDOUT:     %bound_method.loc8_28.4: <bound method> = bound_method %values.ref, %specific_fn.loc8_28.2
// CHECK:STDOUT:     %.loc8_28.1: ref %Optional.270 = temporary_storage
// CHECK:STDOUT:     %Array.as.Iterate.impl.Next.call: init %Optional.270 to %.loc8_28.1 = call %bound_method.loc8_28.4(%values.ref, %var)
// CHECK:STDOUT:     %.loc8_28.2: ref %Optional.270 = temporary %.loc8_28.1, %Array.as.Iterate.impl.Next.call
// CHECK:STDOUT:     %.loc8_28.3: %Optional.HasValue.type.507 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.cb0) [concrete = constants.%Optional.HasValue.8ba]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.507 = name_ref HasValue, %.loc8_28.3 [concrete = constants.%Optional.HasValue.8ba]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc8_28.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.cb0) [concrete = constants.%Optional.HasValue.specific_fn.4d6]
// CHECK:STDOUT:     %bound_method.loc8_28.5: <bound method> = bound_method %.loc8_28.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc8_28.4: %Optional.270 = acquire_value %.loc8_28.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc8_28.5(%.loc8_28.4)
// CHECK:STDOUT:     %.loc8_28.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc8_28.6: bool = converted %Optional.HasValue.call, %.loc8_28.5
// CHECK:STDOUT:     if %.loc8_28.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc8_28.7: %Optional.Get.type.054 = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.cb0) [concrete = constants.%Optional.Get.f7f]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.054 = name_ref Get, %.loc8_28.7 [concrete = constants.%Optional.Get.f7f]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc8_28.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.cb0) [concrete = constants.%Optional.Get.specific_fn]
// CHECK:STDOUT:     %bound_method.loc8_28.6: <bound method> = bound_method %.loc8_28.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc8_28.8: %Optional.270 = acquire_value %.loc8_28.2
// CHECK:STDOUT:     %Optional.Get.call: init %i32 = call %bound_method.loc8_28.6(%.loc8_28.8)
// CHECK:STDOUT:     %.loc8_28.9: %i32 = value_of_initializer %Optional.Get.call
// CHECK:STDOUT:     %.loc8_28.10: %i32 = converted %Optional.Get.call, %.loc8_28.9
// CHECK:STDOUT:     %i32.loc8: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %value: %i32 = wrapper_binding value, %.loc8_28.10
// CHECK:STDOUT:     %sum.ref.loc8: ref %i32 = name_ref sum, %sum
// CHECK:STDOUT:     %value.ref: %i32 = name_ref value, %value
// CHECK:STDOUT:     %impl.elem0.loc8: %.41d = impl_witness_access constants.%AddAssignWith.impl_witness.1e3, element0 [concrete = constants.%Int.as.AddAssignWith.impl.Op.549aa9.2]
// CHECK:STDOUT:     %bound_method.loc8_36.1: <bound method> = bound_method %sum.ref.loc8, %impl.elem0.loc8
// CHECK:STDOUT:     %specific_fn.loc8_36: <specific function> = specific_function %impl.elem0.loc8, @Int.as.AddAssignWith.impl.Op.1(constants.%int_32, constants.%ImplicitAs.facet.a05) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.2aca84.1]
// CHECK:STDOUT:     %bound_method.loc8_36.2: <bound method> = bound_method %sum.ref.loc8, %specific_fn.loc8_36
// CHECK:STDOUT:     %.loc8_36: %Int.as.AddAssignWith.impl.Op.type.758273.1 = specific_constant imports.%Core.Op.9ba, @Int.as.AddAssignWith.impl(constants.%int_32, constants.%ImplicitAs.facet.a05) [concrete = constants.%Int.as.AddAssignWith.impl.Op.549aa9.1]
// CHECK:STDOUT:     %Op.ref: %Int.as.AddAssignWith.impl.Op.type.758273.1 = name_ref Op, %.loc8_36 [concrete = constants.%Int.as.AddAssignWith.impl.Op.549aa9.1]
// CHECK:STDOUT:     %Int.as.AddAssignWith.impl.Op.bound: <bound method> = bound_method %sum.ref.loc8, %Op.ref
// CHECK:STDOUT:     %Int.as.AddAssignWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddAssignWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.a05) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.2aca84.2]
// CHECK:STDOUT:     %bound_method.loc8_36.3: <bound method> = bound_method %sum.ref.loc8, %Int.as.AddAssignWith.impl.Op.specific_fn
// CHECK:STDOUT:     %Int.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc8_36.3(%sum.ref.loc8, %value.ref)
// CHECK:STDOUT:     %Destroy.facet.loc8_28.1: %Destroy.type = facet_value constants.%Optional.270, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.c9e) [concrete = constants.%Destroy.facet.61d]
// CHECK:STDOUT:     %.loc8_28.11: %Destroy.type = converted constants.%Optional.270, %Destroy.facet.loc8_28.1 [concrete = constants.%Destroy.facet.61d]
// CHECK:STDOUT:     %Destroy.facet.loc8_28.2: %Destroy.type = facet_value constants.%Optional.270, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.c9e) [concrete = constants.%Destroy.facet.61d]
// CHECK:STDOUT:     %.loc8_28.12: %Destroy.type = converted constants.%Optional.270, %Destroy.facet.loc8_28.2 [concrete = constants.%Destroy.facet.61d]
// CHECK:STDOUT:     %SelfDestruct.specific_fn.1: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.61d) [concrete = constants.%SelfDestruct.specific_fn.562]
// CHECK:STDOUT:     %SelfDestruct.call.loc8_28.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc8_28.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc8_28.3: %Destroy.type = facet_value constants.%Optional.270, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.c9e) [concrete = constants.%Destroy.facet.61d]
// CHECK:STDOUT:     %.loc8_28.13: %Destroy.type = converted constants.%Optional.270, %Destroy.facet.loc8_28.3 [concrete = constants.%Destroy.facet.61d]
// CHECK:STDOUT:     %Destroy.facet.loc8_28.4: %Destroy.type = facet_value constants.%Optional.270, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.c9e) [concrete = constants.%Destroy.facet.61d]
// CHECK:STDOUT:     %.loc8_28.14: %Destroy.type = converted constants.%Optional.270, %Destroy.facet.loc8_28.4 [concrete = constants.%Destroy.facet.61d]
// CHECK:STDOUT:     %SelfDestruct.specific_fn.2: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.61d) [concrete = constants.%SelfDestruct.specific_fn.562]
// CHECK:STDOUT:     %SelfDestruct.call.loc8_28.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc8_28.2)
// CHECK:STDOUT:     %sum.ref.loc9: ref %i32 = name_ref sum, %sum
// CHECK:STDOUT:     %.loc9: %i32 = acquire_value %sum.ref.loc9
// CHECK:STDOUT:     %impl.elem0.loc9: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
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
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.5(%self.param: ref %MaybeUnformed.cfb) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.6(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.7(%self.param: ref %struct_type.value.has_value.326) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.8(%self.param: ref %DefaultOptionalStorage.165) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_28.2(%self.param: ref %Optional.270) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc8_28.1: ref %DefaultOptionalStorage.165 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc8_28.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.165, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.95f) [concrete = constants.%Destroy.facet.1f6]
// CHECK:STDOUT:   %.loc8_28.2: %Destroy.type = converted constants.%DefaultOptionalStorage.165, %Destroy.facet.loc8_28.1 [concrete = constants.%Destroy.facet.1f6]
// CHECK:STDOUT:   %Destroy.facet.loc8_28.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.165, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.95f) [concrete = constants.%Destroy.facet.1f6]
// CHECK:STDOUT:   %.loc8_28.3: %Destroy.type = converted constants.%DefaultOptionalStorage.165, %Destroy.facet.loc8_28.2 [concrete = constants.%Destroy.facet.1f6]
// CHECK:STDOUT:   %SelfDestruct.specific_fn: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.1f6) [concrete = constants.%SelfDestruct.specific_fn.42c]
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc8_28.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Sum(constants.%N.586) {
// CHECK:STDOUT:   %N.patt.loc6_9.2 => constants.%N.patt.f39
// CHECK:STDOUT:   %N.loc6_9.1 => constants.%N.586
// CHECK:STDOUT:   %Array.loc6_48.1 => constants.%Array.fe8
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.c45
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
// CHECK:STDOUT:   %N.586: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %W.elem: type = unbound_element_type %W, %i32 [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %.fa8: <witness> = impl_self_witness %W, @Copy [symbolic_self]
// CHECK:STDOUT:   %Copy.impl_witness.25f: <witness> = impl_witness @W.as.Copy.impl.%Copy.impl_witness_table [concrete]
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
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.586) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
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
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.None.type.4a4: type = fn_type @Optional.None, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.None.c6c: %Optional.None.type.4a4 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.6f0: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.38d: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.f46: %T.as_type.as.OptionalStorage.impl.None.type.38d = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.c3c: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.103: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.020: %Destroy.type = facet_value %DefaultOptionalStorage.6f0, (%SubobjectDestroy.lookup_impl_witness.c3c, %DestroyImpl.lookup_impl_witness.103) [symbolic]
// CHECK:STDOUT:   %.Self.frozen: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %.Self.frozen.as_type: type = facet_access_type %.Self.frozen [symbolic_self]
// CHECK:STDOUT:   %Iterate.assoc_type: type = assoc_entity_type @Iterate [concrete]
// CHECK:STDOUT:   %assoc0.683: %Iterate.assoc_type = assoc_entity element0, imports.%Core.ElementType [concrete]
// CHECK:STDOUT:   %rewrite.elem0.0c5: %facet_type.130 = rewrite_target %.Self.frozen, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc24_55.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ac2: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %facet_value.69c: %facet_type.130 = facet_value %i32, (%Copy.impl_witness.2b9, %custom_witness.d60edf.2, %DestroyImpl.impl_witness.ac2) [concrete]
// CHECK:STDOUT:   %assoc1: %Iterate.assoc_type = assoc_entity element1, imports.%Core.CursorType [concrete]
// CHECK:STDOUT:   %rewrite.elem1.17b: %Destroy.type = rewrite_target %.Self.frozen, @Iterate, element1 [symbolic_self]
// CHECK:STDOUT:   %Destroy.facet.6a5: %Destroy.type = facet_value %i32, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.ac2) [concrete]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem1.cc0: %Destroy.type = rewrite_target %.Self.d18, @Iterate, element1 [symbolic_self]
// CHECK:STDOUT:   %Iterate_where.type.b76: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.69c and %rewrite.elem1.cc0 = %Destroy.facet.6a5> [concrete]
// CHECK:STDOUT:   %.04c: <witness> = impl_self_witness %Array.416, @Iterate [symbolic_self]
// CHECK:STDOUT:   %Iterate.impl_witness.3e6: <witness> = impl_witness @Array.as.Iterate.impl.10d.%Iterate.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.24d: type = pattern_type %Array.416 [concrete]
// CHECK:STDOUT:   %self.param_patt.574: %pattern_type.24d = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.f1d: %pattern_type.24d = wrapper_binding_pattern self, %self.param_patt.574 [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.type.ef8: type = fn_type @Array.as.Iterate.impl.NewCursor.loc25 [concrete]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.1a9: %Array.as.Iterate.impl.NewCursor.type.ef8 = struct_value () [concrete]
// CHECK:STDOUT:   %cursor.param_patt.fe1: %pattern_type.d94 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %cursor.patt.386: %pattern_type.d94 = wrapper_binding_pattern cursor, %cursor.param_patt.fe1 [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.165: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.69c) [concrete]
// CHECK:STDOUT:   %MaybeUnformed.cfb: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.6a5) [concrete]
// CHECK:STDOUT:   %.b31: type = maybe_unformed_type %i32 [concrete]
// CHECK:STDOUT:   %struct_type.value.has_value.326: type = struct_type {.value: %MaybeUnformed.cfb, .has_value: bool} [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.b7d: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.69c) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.cb0: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.b7d) [concrete]
// CHECK:STDOUT:   %Optional.270: type = class_type @Optional, @Optional(%OptionalStorage.facet.cb0) [concrete]
// CHECK:STDOUT:   %.3b6: Core.Form = init_form %Optional.270 [concrete]
// CHECK:STDOUT:   %pattern_type.358: type = pattern_type %Optional.270 [concrete]
// CHECK:STDOUT:   %return.param_patt.905: %pattern_type.358 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.12a: %pattern_type.358 = return_slot_pattern %return.param_patt.905, %Optional.270 [concrete]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.type.c93: type = fn_type @Array.as.Iterate.impl.Next.loc26 [concrete]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.06d: %Array.as.Iterate.impl.Next.type.c93 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.98b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %Optional.None.type.1a0: type = fn_type @Optional.None, @Optional(%OptionalStorage.facet.cb0) [concrete]
// CHECK:STDOUT:   %Optional.None.0e1: %Optional.None.type.1a0 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.None.specific_fn.3f1: <specific function> = specific_function %Optional.None.0e1, @Optional.None(%OptionalStorage.facet.cb0) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Array: %Array.type = import_ref Core//prelude/types/array, Array, loaded [concrete = constants.%Array.generic]
// CHECK:STDOUT:   %Core.Iterate: type = import_ref Core//prelude/iterate, Iterate, loaded [concrete = constants.%Iterate.type]
// CHECK:STDOUT:   %Core.import_ref.863: %Iterate.assoc_type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc0.683]
// CHECK:STDOUT:   %Core.import_ref.69c: %Iterate.assoc_type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc1]
// CHECK:STDOUT:   %Core.ElementType: %facet_type.130 = import_ref Core//prelude/iterate, ElementType, loaded [concrete = %ElementType]
// CHECK:STDOUT:   %Core.CursorType: %Destroy.type = import_ref Core//prelude/iterate, CursorType, loaded [concrete = %CursorType]
// CHECK:STDOUT:   %Core.import_ref.d9a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.020)]
// CHECK:STDOUT:   %Core.import_ref.2e6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.38d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.f46)]
// CHECK:STDOUT:   %Core.import_ref.37f = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.8d4 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.a8a = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.1cf = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.f67 = impl_witness_table (%Core.import_ref.d9a, %Core.import_ref.2e6, %Core.import_ref.37f, %Core.import_ref.8d4, %Core.import_ref.a8a, %Core.import_ref.1cf), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.4d2: @Optional.%Optional.None.type (%Optional.None.type.4a4) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.None (constants.%Optional.None.c6c)]
// CHECK:STDOUT:   %ElementType: %facet_type.130 = assoc_const_decl @ElementType [concrete] {}
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %CursorType: %Destroy.type = assoc_const_decl @CursorType [concrete] {}
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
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
// CHECK:STDOUT:     %ElementType.ref: %Iterate.assoc_type = name_ref ElementType, imports.%Core.import_ref.863 [concrete = constants.%assoc0.683]
// CHECK:STDOUT:     %rewrite.elem0.loc24_40.1: %facet_type.130 = rewrite_target constants.%.Self.frozen, @Iterate, element0 [symbolic_self = constants.%rewrite.elem0.0c5]
// CHECK:STDOUT:     %i32.loc24_55: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %facet_value: %facet_type.130 = facet_value %i32.loc24_55, (constants.%Copy.impl_witness.2b9, constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.ac2) [concrete = constants.%facet_value.69c]
// CHECK:STDOUT:     %.loc24_55: %facet_type.130 = converted %i32.loc24_55, %facet_value [concrete = constants.%facet_value.69c]
// CHECK:STDOUT:     %rewrite.loc24_53.1 = requirement_rewrite %rewrite.elem0.loc24_40.1, %.loc24_55 [concrete]
// CHECK:STDOUT:     %.Self.ref.loc24_63: %Iterate.type = name_ref .Self, %.Self.frozen [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:     %.Self.as_type.loc24_63: type = facet_access_type %.Self.ref.loc24_63 [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:     %.loc24_63: type = converted %.Self.ref.loc24_63, %.Self.as_type.loc24_63 [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:     %CursorType.ref: %Iterate.assoc_type = name_ref CursorType, imports.%Core.import_ref.69c [concrete = constants.%assoc1]
// CHECK:STDOUT:     %rewrite.elem1.loc24_63.1: %Destroy.type = rewrite_target constants.%.Self.frozen, @Iterate, element1 [symbolic_self = constants.%rewrite.elem1.17b]
// CHECK:STDOUT:     %i32.loc24_77: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Destroy.facet: %Destroy.type = facet_value %i32.loc24_77, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.ac2) [concrete = constants.%Destroy.facet.6a5]
// CHECK:STDOUT:     %.loc24_77: %Destroy.type = converted %i32.loc24_77, %Destroy.facet [concrete = constants.%Destroy.facet.6a5]
// CHECK:STDOUT:     %rewrite.loc24_75.1 = requirement_rewrite %rewrite.elem1.loc24_63.1, %.loc24_77 [concrete]
// CHECK:STDOUT:     %rewrite.elem0.loc24_40.2: %facet_type.130 = rewrite_target constants.%.Self.d18, @Iterate, element0 [symbolic_self = constants.%rewrite.elem0.c26]
// CHECK:STDOUT:     %rewrite.loc24_53.2 = requirement_rewrite %rewrite.elem0.loc24_40.2, %.loc24_55 [concrete]
// CHECK:STDOUT:     %rewrite.elem1.loc24_63.2: %Destroy.type = rewrite_target constants.%.Self.d18, @Iterate, element1 [symbolic_self = constants.%rewrite.elem1.cc0]
// CHECK:STDOUT:     %rewrite.loc24_75.2 = requirement_rewrite %rewrite.elem1.loc24_63.2, %.loc24_77 [concrete]
// CHECK:STDOUT:     %.loc24_34: type = where_expr [concrete = constants.%Iterate_where.type.b76] {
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
// CHECK:STDOUT:   %Copy.impl_witness: <witness> = impl_witness %Copy.impl_witness_table [concrete = constants.%Copy.impl_witness.25f]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Op = %W.as.Copy.impl.Op.decl
// CHECK:STDOUT:   extend %Copy.ref
// CHECK:STDOUT:   witness = %Copy.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @Array.as.Iterate.impl.10d: %Array as %Iterate.ref {
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.decl: %Array.as.Iterate.impl.NewCursor.type.ef8 = fn_decl @Array.as.Iterate.impl.NewCursor.loc25 [concrete = constants.%Array.as.Iterate.impl.NewCursor.1a9] {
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
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.decl: %Array.as.Iterate.impl.Next.type.c93 = fn_decl @Array.as.Iterate.impl.Next.loc26 [concrete = constants.%Array.as.Iterate.impl.Next.06d] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.24d = value_param_pattern [concrete = constants.%self.param_patt.574]
// CHECK:STDOUT:     %self.patt: %pattern_type.24d = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.f1d]
// CHECK:STDOUT:     %cursor.param_patt: %pattern_type.d94 = ref_param_pattern [concrete = constants.%cursor.param_patt.fe1]
// CHECK:STDOUT:     %cursor.patt: %pattern_type.d94 = wrapper_binding_pattern cursor, %cursor.param_patt [concrete = constants.%cursor.patt.386]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.358 = out_param_pattern [concrete = constants.%return.param_patt.905]
// CHECK:STDOUT:     %return.patt: %pattern_type.358 = return_slot_pattern %return.param_patt, %Optional.loc26 [concrete = constants.%return.patt.12a]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc26: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref.loc26: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %i32.loc26_65: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %OptionalStorage.facet.loc26: %OptionalStorage.type = facet_value %i32.loc26_65, (constants.%OptionalStorage.impl_witness.b7d) [concrete = constants.%OptionalStorage.facet.cb0]
// CHECK:STDOUT:     %.loc26_68.2: %OptionalStorage.type = converted %i32.loc26_65, %OptionalStorage.facet.loc26 [concrete = constants.%OptionalStorage.facet.cb0]
// CHECK:STDOUT:     %Optional.loc26: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.cb0) [concrete = constants.%Optional.270]
// CHECK:STDOUT:     %.loc26_68.3: Core.Form = init_form %Optional.loc26 [concrete = constants.%.3b6]
// CHECK:STDOUT:     %self.param: %Array.416 = value_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, @Array.as.Iterate.impl.10d.%Array [concrete = constants.%Array.416]
// CHECK:STDOUT:     %self: %Array.416 = wrapper_binding self, %self.param
// CHECK:STDOUT:     %cursor.param: ref %i32 = ref_param call_param1
// CHECK:STDOUT:     %i32.loc26_43: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %cursor: ref %i32 = wrapper_binding cursor, %cursor.param
// CHECK:STDOUT:     %return.param: ref %Optional.270 = out_param call_param2
// CHECK:STDOUT:     %return: ref %Optional.270 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Iterate.impl_witness_table = impl_witness_table (%impl_witness_assoc_constant.loc24_34.1, %impl_witness_assoc_constant.loc24_34.2, %Array.as.Iterate.impl.NewCursor.decl, %Array.as.Iterate.impl.Next.decl), @Array.as.Iterate.impl.10d [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness: <witness> = impl_witness %Iterate.impl_witness_table [concrete = constants.%Iterate.impl_witness.3e6]
// CHECK:STDOUT:   %impl_witness_assoc_constant.loc24_34.1: %facet_type.130 = impl_witness_assoc_constant constants.%facet_value.69c [concrete = constants.%facet_value.69c]
// CHECK:STDOUT:   %impl_witness_assoc_constant.loc24_34.2: %Destroy.type = impl_witness_assoc_constant constants.%Destroy.facet.6a5 [concrete = constants.%Destroy.facet.6a5]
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
// CHECK:STDOUT:   %impl.elem0: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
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
// CHECK:STDOUT:   %impl.elem0: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc25_46.1: <bound method> = bound_method %int_0, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc25_46.2: <bound method> = bound_method %int_0, %specific_fn [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc25_46.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc25_46: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc25_46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.2(%self.param: ref %.b31) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.3(%self.param: ref %MaybeUnformed.cfb) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.4(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.5(%self.param: ref %struct_type.value.has_value.326) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.6(%self.param: ref %DefaultOptionalStorage.165) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Array.as.Iterate.impl.Next.loc26(%self.param: %Array.416, %cursor.param: ref %i32) -> out %return.param: %Optional.270 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Core.ref.loc27: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Optional.ref.loc27: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %i32.loc27: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %OptionalStorage.facet.loc27: %OptionalStorage.type = facet_value %i32.loc27, (constants.%OptionalStorage.impl_witness.b7d) [concrete = constants.%OptionalStorage.facet.cb0]
// CHECK:STDOUT:   %.loc27_29: %OptionalStorage.type = converted %i32.loc27, %OptionalStorage.facet.loc27 [concrete = constants.%OptionalStorage.facet.cb0]
// CHECK:STDOUT:   %Optional.loc27: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.cb0) [concrete = constants.%Optional.270]
// CHECK:STDOUT:   %.loc27_30: %Optional.None.type.1a0 = specific_constant imports.%Core.import_ref.4d2, @Optional(constants.%OptionalStorage.facet.cb0) [concrete = constants.%Optional.None.0e1]
// CHECK:STDOUT:   %None.ref: %Optional.None.type.1a0 = name_ref None, %.loc27_30 [concrete = constants.%Optional.None.0e1]
// CHECK:STDOUT:   %Optional.None.specific_fn: <specific function> = specific_function %None.ref, @Optional.None(constants.%OptionalStorage.facet.cb0) [concrete = constants.%Optional.None.specific_fn.3f1]
// CHECK:STDOUT:   %.loc26_68.1: ref %Optional.270 = splice_block %return.param {}
// CHECK:STDOUT:   %Optional.None.call: init %Optional.270 to %.loc26_68.1 = call %Optional.None.specific_fn()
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
// CHECK:STDOUT:   %N.586: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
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
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.7f6: type = fn_type @Optional.Get, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.Get.d28: %Optional.Get.type.7f6 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.4b0: type = fn_type @Optional.HasValue, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.05f: %Optional.HasValue.type.4b0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.None.type.4a4: type = fn_type @Optional.None, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.None.c6c: %Optional.None.type.4a4 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.6f0: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.74f: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.188: %T.as_type.as.OptionalStorage.impl.Get.type.74f = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.8aa: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.8ed: %T.as_type.as.OptionalStorage.impl.Has.type.8aa = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.38d: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.f46: %T.as_type.as.OptionalStorage.impl.None.type.38d = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.c3c: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.103: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.020: %Destroy.type = facet_value %DefaultOptionalStorage.6f0, (%SubobjectDestroy.lookup_impl_witness.c3c, %DestroyImpl.lookup_impl_witness.103) [symbolic]
// CHECK:STDOUT:   %.Self.frozen: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %.Self.frozen.as_type: type = facet_access_type %.Self.frozen [symbolic_self]
// CHECK:STDOUT:   %Iterate.assoc_type: type = assoc_entity_type @Iterate [concrete]
// CHECK:STDOUT:   %assoc0.683: %Iterate.assoc_type = assoc_entity element0, imports.%Core.ElementType [concrete]
// CHECK:STDOUT:   %rewrite.elem0.0c5: %facet_type.130 = rewrite_target %.Self.frozen, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_56.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ac2: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.586) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.d4f: %facet_type.130 = facet_value %i32, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.ac2, %Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %assoc1.961: %Iterate.assoc_type = assoc_entity element1, imports.%Core.CursorType [concrete]
// CHECK:STDOUT:   %rewrite.elem1.17b: %Destroy.type = rewrite_target %.Self.frozen, @Iterate, element1 [symbolic_self]
// CHECK:STDOUT:   %Destroy.facet.6a5: %Destroy.type = facet_value %i32, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.ac2) [concrete]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem1.cc0: %Destroy.type = rewrite_target %.Self.d18, @Iterate, element1 [symbolic_self]
// CHECK:STDOUT:   %Iterate_where.type.9fe: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.d4f and %rewrite.elem1.cc0 = %Destroy.facet.6a5> [concrete]
// CHECK:STDOUT:   %.e38: <witness> = impl_self_witness %Array.a77, @Iterate [symbolic_self]
// CHECK:STDOUT:   %Iterate.impl_witness.ea2: <witness> = impl_witness @Array.as.Iterate.impl.e61.%Iterate.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.a80: type = pattern_type %Array.a77 [concrete]
// CHECK:STDOUT:   %self.param_patt.c1b: %pattern_type.a80 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.261: %pattern_type.a80 = wrapper_binding_pattern self, %self.param_patt.c1b [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.type.a01: type = fn_type @Array.as.Iterate.impl.NewCursor.loc11 [concrete]
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.232: %Array.as.Iterate.impl.NewCursor.type.a01 = struct_value () [concrete]
// CHECK:STDOUT:   %cursor.param_patt.fe1: %pattern_type.d94 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %cursor.patt.386: %pattern_type.d94 = wrapper_binding_pattern cursor, %cursor.param_patt.fe1 [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.dd6: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.d4f) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.31d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.533, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.d4f) [concrete]
// CHECK:STDOUT:   %MaybeUnformed.cfb: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.6a5) [concrete]
// CHECK:STDOUT:   %.b31: type = maybe_unformed_type %i32 [concrete]
// CHECK:STDOUT:   %struct_type.value.has_value.326: type = struct_type {.value: %MaybeUnformed.cfb, .has_value: bool} [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.ab4: %Destroy.type = facet_value %DefaultOptionalStorage.dd6, (%custom_witness.d60edf.7, %DestroyImpl.impl_witness.31d) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.8f0: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.d4f) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.956: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.8f0) [concrete]
// CHECK:STDOUT:   %Optional.bc7: type = class_type @Optional, @Optional(%OptionalStorage.facet.956) [concrete]
// CHECK:STDOUT:   %.a46: Core.Form = init_form %Optional.bc7 [concrete]
// CHECK:STDOUT:   %pattern_type.d63: type = pattern_type %Optional.bc7 [concrete]
// CHECK:STDOUT:   %return.param_patt.daf: %pattern_type.d63 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.efe: %pattern_type.d63 = return_slot_pattern %return.param_patt.daf, %Optional.bc7 [concrete]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.type.083: type = fn_type @Array.as.Iterate.impl.Next.loc12 [concrete]
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.c60: %Array.as.Iterate.impl.Next.type.083 = struct_value () [concrete]
// CHECK:STDOUT:   %Iterate.facet.681: %Iterate.type = facet_value %Array.a77, (%Iterate.impl_witness.ea2) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.82e: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.681) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.76c: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.681) [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.98b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %Optional.None.type.01b: type = fn_type @Optional.None, @Optional(%OptionalStorage.facet.956) [concrete]
// CHECK:STDOUT:   %Optional.None.89e: %Optional.None.type.01b = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.type.c72: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.956) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.265: %Optional.HasValue.type.c72 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.f80: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.956) [concrete]
// CHECK:STDOUT:   %Optional.Get.e68: %Optional.Get.type.f80 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.None.specific_fn.c39: <specific function> = specific_function %Optional.None.89e, @Optional.None(%OptionalStorage.facet.956) [concrete]
// CHECK:STDOUT:   %a.param_patt: %pattern_type.a80 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type.a80 = wrapper_binding_pattern a, %a.param_patt [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %x.patt.16f: %pattern_type.d94 = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %.2b1: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.82e, %Iterate.facet.681 [concrete]
// CHECK:STDOUT:   %.cc9: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.76c, %Iterate.facet.681 [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.ffb: <specific function> = specific_function %Optional.HasValue.265, @Optional.HasValue(%OptionalStorage.facet.956) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Optional.Get.e68, @Optional.Get(%OptionalStorage.facet.956) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc18 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.ed8: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.ab4) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.52f: %SubobjectDestroy.type = facet_value %Optional.bc7, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.85f: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.52f) [concrete]
// CHECK:STDOUT:   %Destroy.facet.4ff: %Destroy.type = facet_value %Optional.bc7, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.85f) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.c60: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.4ff) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.863: %Iterate.assoc_type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc0.683]
// CHECK:STDOUT:   %Core.import_ref.69c: %Iterate.assoc_type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc1.961]
// CHECK:STDOUT:   %Core.ElementType: %facet_type.130 = import_ref Core//prelude/iterate, ElementType, loaded [concrete = %ElementType]
// CHECK:STDOUT:   %Core.CursorType: %Destroy.type = import_ref Core//prelude/iterate, CursorType, loaded [concrete = %CursorType]
// CHECK:STDOUT:   %Core.import_ref.d9a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.020)]
// CHECK:STDOUT:   %Core.import_ref.2e6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.38d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.f46)]
// CHECK:STDOUT:   %Core.import_ref.37f = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f49: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.8aa) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.8ed)]
// CHECK:STDOUT:   %Core.import_ref.c8c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.74f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.188)]
// CHECK:STDOUT:   %Core.import_ref.1cf = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.f67 = impl_witness_table (%Core.import_ref.d9a, %Core.import_ref.2e6, %Core.import_ref.37f, %Core.import_ref.f49, %Core.import_ref.c8c, %Core.import_ref.1cf), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.4d2: @Optional.%Optional.None.type (%Optional.None.type.4a4) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.None (constants.%Optional.None.c6c)]
// CHECK:STDOUT:   %Core.import_ref.191: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.4b0) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.05f)]
// CHECK:STDOUT:   %Core.import_ref.6c47: @Optional.%Optional.Get.type (%Optional.Get.type.7f6) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.d28)]
// CHECK:STDOUT:   %ElementType: %facet_type.130 = assoc_const_decl @ElementType [concrete] {}
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %CursorType: %Destroy.type = assoc_const_decl @CursorType [concrete] {}
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.cb3: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.533 = impl_witness_table (%Core.import_ref.cb3), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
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
// CHECK:STDOUT:     %ElementType.ref: %Iterate.assoc_type = name_ref ElementType, imports.%Core.import_ref.863 [concrete = constants.%assoc0.683]
// CHECK:STDOUT:     %rewrite.elem0.loc10_41.1: %facet_type.130 = rewrite_target constants.%.Self.frozen, @Iterate, element0 [symbolic_self = constants.%rewrite.elem0.0c5]
// CHECK:STDOUT:     %i32.loc10_56: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %facet_value: %facet_type.130 = facet_value %i32.loc10_56, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.ac2, constants.%Copy.impl_witness.2b9) [concrete = constants.%facet_value.d4f]
// CHECK:STDOUT:     %.loc10_56: %facet_type.130 = converted %i32.loc10_56, %facet_value [concrete = constants.%facet_value.d4f]
// CHECK:STDOUT:     %rewrite.loc10_54.1 = requirement_rewrite %rewrite.elem0.loc10_41.1, %.loc10_56 [concrete]
// CHECK:STDOUT:     %.Self.ref.loc10_64: %Iterate.type = name_ref .Self, %.Self.frozen [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:     %.Self.as_type.loc10_64: type = facet_access_type %.Self.ref.loc10_64 [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:     %.loc10_64: type = converted %.Self.ref.loc10_64, %.Self.as_type.loc10_64 [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:     %CursorType.ref: %Iterate.assoc_type = name_ref CursorType, imports.%Core.import_ref.69c [concrete = constants.%assoc1.961]
// CHECK:STDOUT:     %rewrite.elem1.loc10_64.1: %Destroy.type = rewrite_target constants.%.Self.frozen, @Iterate, element1 [symbolic_self = constants.%rewrite.elem1.17b]
// CHECK:STDOUT:     %i32.loc10_78: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Destroy.facet: %Destroy.type = facet_value %i32.loc10_78, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.ac2) [concrete = constants.%Destroy.facet.6a5]
// CHECK:STDOUT:     %.loc10_78: %Destroy.type = converted %i32.loc10_78, %Destroy.facet [concrete = constants.%Destroy.facet.6a5]
// CHECK:STDOUT:     %rewrite.loc10_76.1 = requirement_rewrite %rewrite.elem1.loc10_64.1, %.loc10_78 [concrete]
// CHECK:STDOUT:     %rewrite.elem0.loc10_41.2: %facet_type.130 = rewrite_target constants.%.Self.d18, @Iterate, element0 [symbolic_self = constants.%rewrite.elem0.c26]
// CHECK:STDOUT:     %rewrite.loc10_54.2 = requirement_rewrite %rewrite.elem0.loc10_41.2, %.loc10_56 [concrete]
// CHECK:STDOUT:     %rewrite.elem1.loc10_64.2: %Destroy.type = rewrite_target constants.%.Self.d18, @Iterate, element1 [symbolic_self = constants.%rewrite.elem1.cc0]
// CHECK:STDOUT:     %rewrite.loc10_76.2 = requirement_rewrite %rewrite.elem1.loc10_64.2, %.loc10_78 [concrete]
// CHECK:STDOUT:     %.loc10_35: type = where_expr [concrete = constants.%Iterate_where.type.9fe] {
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
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.decl: %Array.as.Iterate.impl.NewCursor.type.a01 = fn_decl @Array.as.Iterate.impl.NewCursor.loc11 [concrete = constants.%Array.as.Iterate.impl.NewCursor.232] {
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
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.decl: %Array.as.Iterate.impl.Next.type.083 = fn_decl @Array.as.Iterate.impl.Next.loc12 [concrete = constants.%Array.as.Iterate.impl.Next.c60] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.a80 = value_param_pattern [concrete = constants.%self.param_patt.c1b]
// CHECK:STDOUT:     %self.patt: %pattern_type.a80 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.261]
// CHECK:STDOUT:     %cursor.param_patt: %pattern_type.d94 = ref_param_pattern [concrete = constants.%cursor.param_patt.fe1]
// CHECK:STDOUT:     %cursor.patt: %pattern_type.d94 = wrapper_binding_pattern cursor, %cursor.param_patt [concrete = constants.%cursor.patt.386]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d63 = out_param_pattern [concrete = constants.%return.param_patt.daf]
// CHECK:STDOUT:     %return.patt: %pattern_type.d63 = return_slot_pattern %return.param_patt, %Optional.loc12 [concrete = constants.%return.patt.efe]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref.loc12: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %i32.loc12_65: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %OptionalStorage.facet.loc12: %OptionalStorage.type = facet_value %i32.loc12_65, (constants.%OptionalStorage.impl_witness.8f0) [concrete = constants.%OptionalStorage.facet.956]
// CHECK:STDOUT:     %.loc12_68.2: %OptionalStorage.type = converted %i32.loc12_65, %OptionalStorage.facet.loc12 [concrete = constants.%OptionalStorage.facet.956]
// CHECK:STDOUT:     %Optional.loc12: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.956) [concrete = constants.%Optional.bc7]
// CHECK:STDOUT:     %.loc12_68.3: Core.Form = init_form %Optional.loc12 [concrete = constants.%.a46]
// CHECK:STDOUT:     %self.param: %Array.a77 = value_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, @Array.as.Iterate.impl.e61.%Array [concrete = constants.%Array.a77]
// CHECK:STDOUT:     %self: %Array.a77 = wrapper_binding self, %self.param
// CHECK:STDOUT:     %cursor.param: ref %i32 = ref_param call_param1
// CHECK:STDOUT:     %i32.loc12_43: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %cursor: ref %i32 = wrapper_binding cursor, %cursor.param
// CHECK:STDOUT:     %return.param: ref %Optional.bc7 = out_param call_param2
// CHECK:STDOUT:     %return: ref %Optional.bc7 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Iterate.impl_witness_table = impl_witness_table (%impl_witness_assoc_constant.loc10_35.1, %impl_witness_assoc_constant.loc10_35.2, %Array.as.Iterate.impl.NewCursor.decl, %Array.as.Iterate.impl.Next.decl), @Array.as.Iterate.impl.e61 [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness: <witness> = impl_witness %Iterate.impl_witness_table [concrete = constants.%Iterate.impl_witness.ea2]
// CHECK:STDOUT:   %impl_witness_assoc_constant.loc10_35.1: %facet_type.130 = impl_witness_assoc_constant constants.%facet_value.d4f [concrete = constants.%facet_value.d4f]
// CHECK:STDOUT:   %impl_witness_assoc_constant.loc10_35.2: %Destroy.type = impl_witness_assoc_constant constants.%Destroy.facet.6a5 [concrete = constants.%Destroy.facet.6a5]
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
// CHECK:STDOUT:   %impl.elem0: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc11_46.1: <bound method> = bound_method %int_0, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc11_46.2: <bound method> = bound_method %int_0, %specific_fn [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc11_46.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc11_46: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc11_46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.2(%self.param: ref %.b31) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.3(%self.param: ref %MaybeUnformed.cfb) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.4(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.5(%self.param: ref %struct_type.value.has_value.326) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.6(%self.param: ref %DefaultOptionalStorage.dd6) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Array.as.Iterate.impl.Next.loc12(%self.param: %Array.a77, %cursor.param: ref %i32) -> out %return.param: %Optional.bc7 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Core.ref.loc13: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Optional.ref.loc13: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %i32.loc13: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %OptionalStorage.facet.loc13: %OptionalStorage.type = facet_value %i32.loc13, (constants.%OptionalStorage.impl_witness.8f0) [concrete = constants.%OptionalStorage.facet.956]
// CHECK:STDOUT:   %.loc13_29: %OptionalStorage.type = converted %i32.loc13, %OptionalStorage.facet.loc13 [concrete = constants.%OptionalStorage.facet.956]
// CHECK:STDOUT:   %Optional.loc13: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.956) [concrete = constants.%Optional.bc7]
// CHECK:STDOUT:   %.loc13_30: %Optional.None.type.01b = specific_constant imports.%Core.import_ref.4d2, @Optional(constants.%OptionalStorage.facet.956) [concrete = constants.%Optional.None.89e]
// CHECK:STDOUT:   %None.ref: %Optional.None.type.01b = name_ref None, %.loc13_30 [concrete = constants.%Optional.None.89e]
// CHECK:STDOUT:   %Optional.None.specific_fn: <specific function> = specific_function %None.ref, @Optional.None(constants.%OptionalStorage.facet.956) [concrete = constants.%Optional.None.specific_fn.c39]
// CHECK:STDOUT:   %.loc12_68.1: ref %Optional.bc7 = splice_block %return.param {}
// CHECK:STDOUT:   %Optional.None.call: init %Optional.bc7 to %.loc12_68.1 = call %Optional.None.specific_fn()
// CHECK:STDOUT:   return %Optional.None.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use(%a.param: %Array.a77) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = value_binding_pattern x [concrete = constants.%x.patt.16f]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %a.ref: %Array.a77 = name_ref a, %a
// CHECK:STDOUT:   %impl.elem2: %.2b1 = impl_witness_access constants.%Iterate.impl_witness.ea2, element2 [concrete = constants.%Array.as.Iterate.impl.NewCursor.232]
// CHECK:STDOUT:   %bound_method.loc18_26.1: <bound method> = bound_method %a.ref, %impl.elem2
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.call: init %i32 = call %bound_method.loc18_26.1(%a.ref)
// CHECK:STDOUT:   %var: ref %i32 = var_storage invalid
// CHECK:STDOUT:   assign %var, %Array.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.cc9 = impl_witness_access constants.%Iterate.impl_witness.ea2, element3 [concrete = constants.%Array.as.Iterate.impl.Next.c60]
// CHECK:STDOUT:   %bound_method.loc18_26.2: <bound method> = bound_method %a.ref, %impl.elem3
// CHECK:STDOUT:   %.loc18_26.1: ref %Optional.bc7 = temporary_storage
// CHECK:STDOUT:   %Array.as.Iterate.impl.Next.call: init %Optional.bc7 to %.loc18_26.1 = call %bound_method.loc18_26.2(%a.ref, %var)
// CHECK:STDOUT:   %.loc18_26.2: ref %Optional.bc7 = temporary %.loc18_26.1, %Array.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc18_26.3: %Optional.HasValue.type.c72 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.956) [concrete = constants.%Optional.HasValue.265]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.c72 = name_ref HasValue, %.loc18_26.3 [concrete = constants.%Optional.HasValue.265]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc18_26.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.956) [concrete = constants.%Optional.HasValue.specific_fn.ffb]
// CHECK:STDOUT:   %bound_method.loc18_26.3: <bound method> = bound_method %.loc18_26.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc18_26.4: %Optional.bc7 = acquire_value %.loc18_26.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc18_26.3(%.loc18_26.4)
// CHECK:STDOUT:   %.loc18_26.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc18_26.6: bool = converted %Optional.HasValue.call, %.loc18_26.5
// CHECK:STDOUT:   if %.loc18_26.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc18_26.7: %Optional.Get.type.f80 = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.956) [concrete = constants.%Optional.Get.e68]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.f80 = name_ref Get, %.loc18_26.7 [concrete = constants.%Optional.Get.e68]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc18_26.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.956) [concrete = constants.%Optional.Get.specific_fn]
// CHECK:STDOUT:   %bound_method.loc18_26.4: <bound method> = bound_method %.loc18_26.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc18_26.8: %Optional.bc7 = acquire_value %.loc18_26.2
// CHECK:STDOUT:   %Optional.Get.call: init %i32 = call %bound_method.loc18_26.4(%.loc18_26.8)
// CHECK:STDOUT:   %.loc18_26.9: %i32 = value_of_initializer %Optional.Get.call
// CHECK:STDOUT:   %.loc18_26.10: %i32 = converted %Optional.Get.call, %.loc18_26.9
// CHECK:STDOUT:   %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %x: %i32 = wrapper_binding x, %.loc18_26.10
// CHECK:STDOUT:   %Destroy.facet.loc18_26.1: %Destroy.type = facet_value constants.%Optional.bc7, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   %.loc18_26.11: %Destroy.type = converted constants.%Optional.bc7, %Destroy.facet.loc18_26.1 [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   %Destroy.facet.loc18_26.2: %Destroy.type = facet_value constants.%Optional.bc7, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   %.loc18_26.12: %Destroy.type = converted constants.%Optional.bc7, %Destroy.facet.loc18_26.2 [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.1: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.4ff) [concrete = constants.%SelfDestruct.specific_fn.c60]
// CHECK:STDOUT:   %SelfDestruct.call.loc18_26.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc18_26.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc18_26.3: %Destroy.type = facet_value constants.%Optional.bc7, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   %.loc18_26.13: %Destroy.type = converted constants.%Optional.bc7, %Destroy.facet.loc18_26.3 [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   %Destroy.facet.loc18_26.4: %Destroy.type = facet_value constants.%Optional.bc7, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   %.loc18_26.14: %Destroy.type = converted constants.%Optional.bc7, %Destroy.facet.loc18_26.4 [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.4ff) [concrete = constants.%SelfDestruct.specific_fn.c60]
// CHECK:STDOUT:   %SelfDestruct.call.loc18_26.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc18_26.2)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18(%self.param: ref %Optional.bc7) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc18_26.1: ref %DefaultOptionalStorage.dd6 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc18_26.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.dd6, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.31d) [concrete = constants.%Destroy.facet.ab4]
// CHECK:STDOUT:   %.loc18_26.2: %Destroy.type = converted constants.%DefaultOptionalStorage.dd6, %Destroy.facet.loc18_26.1 [concrete = constants.%Destroy.facet.ab4]
// CHECK:STDOUT:   %Destroy.facet.loc18_26.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.dd6, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.31d) [concrete = constants.%Destroy.facet.ab4]
// CHECK:STDOUT:   %.loc18_26.3: %Destroy.type = converted constants.%DefaultOptionalStorage.dd6, %Destroy.facet.loc18_26.2 [concrete = constants.%Destroy.facet.ab4]
// CHECK:STDOUT:   %SelfDestruct.specific_fn: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.ab4) [concrete = constants.%SelfDestruct.specific_fn.ed8]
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
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %N.patt: %pattern_type.dc0 = symbolic_binding_pattern N, 0 [symbolic]
// CHECK:STDOUT:   %struct_type.start.end.bc4: type = struct_type {.start: %Int.f670f2.1, .end: %Int.f670f2.1} [symbolic]
// CHECK:STDOUT:   %complete_type.617: <witness> = complete_type_witness %struct_type.start.end.bc4 [symbolic]
// CHECK:STDOUT:   %IntRange.12e: type = class_type @IntRange, @IntRange(%N) [symbolic]
// CHECK:STDOUT:   %IntRange.elem.f64: type = unbound_element_type %IntRange.12e, %Int.f670f2.1 [symbolic]
// CHECK:STDOUT:   %require_complete.486571.1: <witness> = require_complete_type %Int.f670f2.1 [symbolic]
// CHECK:STDOUT:   %IntRange.Make.type.336: type = fn_type @IntRange.Make, @IntRange(%N) [symbolic]
// CHECK:STDOUT:   %IntRange.Make.b2d: %IntRange.Make.type.336 = struct_value () [symbolic]
// CHECK:STDOUT:   %pattern_type.780: type = pattern_type %IntRange.12e [symbolic]
// CHECK:STDOUT:   %return.param_patt.b91: %pattern_type.780 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.f59: %pattern_type.780 = return_slot_pattern %return.param_patt.b91, invalid [symbolic]
// CHECK:STDOUT:   %.a55: Core.Form = init_form %IntRange.12e [symbolic]
// CHECK:STDOUT:   %pattern_type.a03b9a.1: type = pattern_type %Int.f670f2.1 [symbolic]
// CHECK:STDOUT:   %end.param_patt.daf: %pattern_type.a03b9a.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %end.patt.4ff: %pattern_type.a03b9a.1 = wrapper_binding_pattern end, %end.param_patt.daf [symbolic]
// CHECK:STDOUT:   %start.param_patt: %pattern_type.a03b9a.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %start.patt: %pattern_type.a03b9a.1 = wrapper_binding_pattern start, %start.param_patt [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.a8f: <witness> = lookup_impl_witness %Int.f670f2.1, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %Int.f670f2.1, (%Copy.lookup_impl_witness.a8f) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.03d: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %.7a7: type = fn_type_with_self_type %Copy.WithSelf.Op.type.03d, %Copy.facet [symbolic]
// CHECK:STDOUT:   %impl.elem0.b1b: %.7a7 = impl_witness_access %Copy.lookup_impl_witness.a8f, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.3a0: <specific function> = specific_impl_function %impl.elem0.b1b, @Copy.WithSelf.Op(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %require_complete.da9: <witness> = require_complete_type %IntRange.12e [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %IntRange.773: type = class_type @IntRange, @IntRange(%int_32) [concrete]
// CHECK:STDOUT:   %IntRange.Make.type.480: type = fn_type @IntRange.Make, @IntRange(%int_32) [concrete]
// CHECK:STDOUT:   %IntRange.Make.429: %IntRange.Make.type.480 = struct_value () [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %y, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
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
// CHECK:STDOUT:   %Main.import_ref.40af26.1: Core.IntLiteral = import_ref Main//lib, loc4_17, loaded [symbolic = @IntRange.%N (constants.%N)]
// CHECK:STDOUT:   %Main.import_ref.818: <witness> = import_ref Main//lib, loc24_1, loaded [symbolic = @IntRange.%complete_type (constants.%complete_type.617)]
// CHECK:STDOUT:   %Main.import_ref.8c1 = import_ref Main//lib, inst{{[0-9A-F]+}} [no loc], unloaded
// CHECK:STDOUT:   %Main.import_ref.8f2 = import_ref Main//lib, loc5_57, unloaded
// CHECK:STDOUT:   %Main.import_ref.6f9 = import_ref Main//lib, loc22_20, unloaded
// CHECK:STDOUT:   %Main.import_ref.12a = import_ref Main//lib, loc23_18, unloaded
// CHECK:STDOUT:   %Main.import_ref.40af26.2: Core.IntLiteral = import_ref Main//lib, loc4_17, loaded [symbolic = @IntRange.%N (constants.%N)]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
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
// CHECK:STDOUT: generic class @IntRange(imports.%Main.import_ref.40af26.2: Core.IntLiteral) [from "lib.carbon"] {
// CHECK:STDOUT:   %N.patt: %pattern_type.dc0 = symbolic_binding_pattern N, 0 [symbolic = %N.patt (constants.%N.patt)]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic = %N (constants.%N)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %IntRange.Make.type: type = fn_type @IntRange.Make, @IntRange(%N) [symbolic = %IntRange.Make.type (constants.%IntRange.Make.type.336)]
// CHECK:STDOUT:   %IntRange.Make: @IntRange.%IntRange.Make.type (%IntRange.Make.type.336) = struct_value () [symbolic = %IntRange.Make (constants.%IntRange.Make.b2d)]
// CHECK:STDOUT:   %Int: type = class_type @Int, @Int(%N) [symbolic = %Int (constants.%Int.f670f2.1)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Int [symbolic = %require_complete (constants.%require_complete.486571.1)]
// CHECK:STDOUT:   %IntRange: type = class_type @IntRange, @IntRange(%N) [symbolic = %IntRange (constants.%IntRange.12e)]
// CHECK:STDOUT:   %IntRange.elem: type = unbound_element_type %IntRange, %Int [symbolic = %IntRange.elem (constants.%IntRange.elem.f64)]
// CHECK:STDOUT:   %struct_type.start.end: type = struct_type {.start: @IntRange.%Int (%Int.f670f2.1), .end: @IntRange.%Int (%Int.f670f2.1)} [symbolic = %struct_type.start.end (constants.%struct_type.start.end.bc4)]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %struct_type.start.end [symbolic = %complete_type (constants.%complete_type.617)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     complete_type_witness = imports.%Main.import_ref.818
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = imports.%Main.import_ref.8c1
// CHECK:STDOUT:     .Make = imports.%Main.import_ref.8f2
// CHECK:STDOUT:     .start [private] = imports.%Main.import_ref.6f9
// CHECK:STDOUT:     .end [private] = imports.%Main.import_ref.12a
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Read(%y.loc4_18.2: Core.IntLiteral) {
// CHECK:STDOUT:   %y.patt.loc4_18.2: %pattern_type.dc0 = symbolic_binding_pattern y, 0 [symbolic = %y.patt.loc4_18.2 (constants.%y.patt)]
// CHECK:STDOUT:   %y.loc4_18.1: Core.IntLiteral = symbolic_binding y, 0 [symbolic = %y.loc4_18.1 (constants.%y)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %y.loc4_18.1, constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [symbolic = %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound)]
// CHECK:STDOUT:   %bound_method.loc5_38.3: <bound method> = bound_method %y.loc4_18.1, constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [symbolic = %bound_method.loc5_38.3 (constants.%bound_method)]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_38.2: init %i32 = call %bound_method.loc5_38.3(%y.loc4_18.1) [symbolic = %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_38.2 (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.call)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.var: ref %IntRange.773 = var_storage %x.var_patt
// CHECK:STDOUT:     %Range.ref: %Range.type = name_ref Range, imports.%Main.Range [concrete = constants.%Range]
// CHECK:STDOUT:     %y.ref: Core.IntLiteral = name_ref y, %y.loc4_18.2 [symbolic = %y.loc4_18.1 (constants.%y)]
// CHECK:STDOUT:     %.loc5_3: ref %IntRange.773 = splice_block %x.var {}
// CHECK:STDOUT:     %impl.elem0: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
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
// CHECK:STDOUT: generic fn @IntRange.Make(imports.%Main.import_ref.40af26.1: Core.IntLiteral) [from "lib.carbon"] {
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic = %N (constants.%N)]
// CHECK:STDOUT:   %Int: type = class_type @Int, @Int(%N) [symbolic = %Int (constants.%Int.f670f2.1)]
// CHECK:STDOUT:   %pattern_type.1: type = pattern_type %Int [symbolic = %pattern_type.1 (constants.%pattern_type.a03b9a.1)]
// CHECK:STDOUT:   %start.param_patt: @IntRange.Make.%pattern_type.1 (%pattern_type.a03b9a.1) = value_param_pattern [symbolic = %start.param_patt (constants.%start.param_patt)]
// CHECK:STDOUT:   %start.patt: @IntRange.Make.%pattern_type.1 (%pattern_type.a03b9a.1) = wrapper_binding_pattern start, %start.param_patt [symbolic = %start.patt (constants.%start.patt)]
// CHECK:STDOUT:   %end.param_patt: @IntRange.Make.%pattern_type.1 (%pattern_type.a03b9a.1) = value_param_pattern [symbolic = %end.param_patt (constants.%end.param_patt.daf)]
// CHECK:STDOUT:   %end.patt: @IntRange.Make.%pattern_type.1 (%pattern_type.a03b9a.1) = wrapper_binding_pattern end, %end.param_patt [symbolic = %end.patt (constants.%end.patt.4ff)]
// CHECK:STDOUT:   %IntRange: type = class_type @IntRange, @IntRange(%N) [symbolic = %IntRange (constants.%IntRange.12e)]
// CHECK:STDOUT:   %.1: Core.Form = init_form %IntRange [symbolic = %.1 (constants.%.a55)]
// CHECK:STDOUT:   %pattern_type.2: type = pattern_type %IntRange [symbolic = %pattern_type.2 (constants.%pattern_type.780)]
// CHECK:STDOUT:   %return.param_patt: @IntRange.Make.%pattern_type.2 (%pattern_type.780) = out_param_pattern [symbolic = %return.param_patt (constants.%return.param_patt.b91)]
// CHECK:STDOUT:   %return.patt: @IntRange.Make.%pattern_type.2 (%pattern_type.780) = return_slot_pattern %return.param_patt, invalid [symbolic = %return.patt (constants.%return.patt.f59)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.1: <witness> = require_complete_type %Int [symbolic = %require_complete.1 (constants.%require_complete.486571.1)]
// CHECK:STDOUT:   %require_complete.2: <witness> = require_complete_type %IntRange [symbolic = %require_complete.2 (constants.%require_complete.da9)]
// CHECK:STDOUT:   %struct_type.start.end: type = struct_type {.start: @IntRange.Make.%Int (%Int.f670f2.1), .end: @IntRange.Make.%Int (%Int.f670f2.1)} [symbolic = %struct_type.start.end (constants.%struct_type.start.end.bc4)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %Int, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.a8f)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %Int, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.03d)]
// CHECK:STDOUT:   %.2: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.2 (constants.%.7a7)]
// CHECK:STDOUT:   %impl.elem0: @IntRange.Make.%.2 (%.7a7) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0 (constants.%impl.elem0.b1b)]
// CHECK:STDOUT:   %specific_impl_fn: <specific function> = specific_impl_function %impl.elem0, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn (constants.%specific_impl_fn.3a0)]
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
// CHECK:STDOUT:   %IntRange.Make.type => constants.%IntRange.Make.type.336
// CHECK:STDOUT:   %IntRange.Make => constants.%IntRange.Make.b2d
// CHECK:STDOUT:   %Int => constants.%Int.f670f2.1
// CHECK:STDOUT:   %require_complete => constants.%require_complete.486571.1
// CHECK:STDOUT:   %IntRange => constants.%IntRange.12e
// CHECK:STDOUT:   %IntRange.elem => constants.%IntRange.elem.f64
// CHECK:STDOUT:   %struct_type.start.end => constants.%struct_type.start.end.bc4
// CHECK:STDOUT:   %complete_type => constants.%complete_type.617
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @IntRange.Make(constants.%N) {
// CHECK:STDOUT:   %N => constants.%N
// CHECK:STDOUT:   %Int => constants.%Int.f670f2.1
// CHECK:STDOUT:   %pattern_type.1 => constants.%pattern_type.a03b9a.1
// CHECK:STDOUT:   %start.param_patt => constants.%start.param_patt
// CHECK:STDOUT:   %start.patt => constants.%start.patt
// CHECK:STDOUT:   %end.param_patt => constants.%end.param_patt.daf
// CHECK:STDOUT:   %end.patt => constants.%end.patt.4ff
// CHECK:STDOUT:   %IntRange => constants.%IntRange.12e
// CHECK:STDOUT:   %.1 => constants.%.a55
// CHECK:STDOUT:   %pattern_type.2 => constants.%pattern_type.780
// CHECK:STDOUT:   %return.param_patt => constants.%return.param_patt.b91
// CHECK:STDOUT:   %return.patt => constants.%return.patt.f59
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @IntRange(constants.%int_32) {
// CHECK:STDOUT:   %N.patt => constants.%N.patt
// CHECK:STDOUT:   %N => constants.%int_32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %IntRange.Make.type => constants.%IntRange.Make.type.480
// CHECK:STDOUT:   %IntRange.Make => constants.%IntRange.Make.429
// CHECK:STDOUT:   %Int => constants.%i32
// CHECK:STDOUT:   %require_complete => constants.%complete_type.f8a
// CHECK:STDOUT:   %IntRange => constants.%IntRange.773
// CHECK:STDOUT:   %IntRange.elem => constants.%IntRange.elem.85f
// CHECK:STDOUT:   %struct_type.start.end => constants.%struct_type.start.end.7e8
// CHECK:STDOUT:   %complete_type => constants.%complete_type.a5c
// CHECK:STDOUT: }
// CHECK:STDOUT:
