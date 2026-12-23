// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/slice/write_through.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/slice/write_through.carbon

// --- write.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Write(s: Core.Slice(i32), i: i64) {
  s[i] = s[0] + 1;
}
//@dump-sem-ir-end

// --- generic_write.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Fill[T: Core.Copy & Core.Destroy](s: Core.Slice(T), v: T) {
  s[0] = v;
}
//@dump-sem-ir-end

// --- generic_write_const_element.carbon
library "[[@TEST_NAME]]";

// The generic const-element write's current behavior, pinned: the body
// writes through `Slice(T)`; the specific at `T = const i32` is not diagnosed.
fn Fill[T: Core.Copy & Core.Destroy](s: Core.Slice(T), v: T) {
  s[0] = v;
}

fn G(c: Core.Slice(const i32)) {
  Fill(c, c[1]);
}

// --- fail_const_element.carbon
library "[[@TEST_NAME]]";

fn W(s: Core.Slice(const i32)) {
  // CHECK:STDERR:        ╭─┤ fail_const_element.carbon:[[@LINE+6]]:3
  // CHECK:STDERR: ->     │   s[0] = 1;
  // CHECK:STDERR:        ·   ━━┳━
  // CHECK:STDERR:        ·     ┗━━┫ error: expression is not assignable [AssignmentToNonAssignable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  s[0] = 1;
}

// --- buf_write.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn BufWrite(b: Core.Buf(i32)) {
  b[0] = 7;
}
//@dump-sem-ir-end

// --- literal_subscript_literal_impl.carbon
library "[[@TEST_NAME]]";

// The literal-subscript rule converts a literal to `i64` only for an operand
// with no impl for the literal itself. `H` has its own
// `IndirectIndexWith(Core.IntLiteral)` impl, and its element is not `Copy`, so
// the blanket `IndexWith` impl does not cover it: `h[0]` calls that impl's
// `Ref`, as written, not the `i64` impl's.
class NC {
  var v: i32;
}

class H {
  var p: NC*;
  var q: NC*;
}

impl H as Core.IndirectIndexWith(Core.IntLiteral) where .ElementType = NC {
  fn Ref(self, unused i: Core.IntLiteral) -> ref NC { return *self.p; }
}

impl H as Core.IndirectIndexWith(i64) where .ElementType = NC {
  fn Ref(self, unused i: i64) -> ref NC { return *self.q; }
}

fn F(h: H) -> i32 {
  //@dump-sem-ir-begin
  return h[0].v;
  //@dump-sem-ir-end
}

// --- fail_final_index_with_overlap.carbon
library "[[@TEST_NAME]]";

// The prelude's index.carbon is upstream's: its blanket `final` impl
// implements `IndexWith` for every `IndirectIndexWith` type with a `Copy`
// element, and its type structure overlaps any other `final` impl of
// `IndexWith` in another file. So this impl, which the prelude accepted before
// it took upstream's `IndirectIndexWith`, is rejected, as upstream rejects it.
class V {
  var x: i32;
}

// CHECK:STDERR:        ╭─┤ fail_final_index_with_overlap.carbon:[[@LINE+12]]:1
// CHECK:STDERR: ->     │ final impl V as Core.IndexWith(i64) where .ElementType = i32 {
// CHECK:STDERR:        · ━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·            ┗━━┫ error: `final impl` overlaps with `final impl` from another file
// CHECK:STDERR:        ·               ┃        [FinalImplOverlapsDifferentFile]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/index.carbon
// CHECK:STDERR:        │ final impl forall [
// CHECK:STDERR:        · ─────────┬─────────
// CHECK:STDERR:        ·          ╰──┤ imported `final impl` here [FinalImplOverlapsDifferentFileNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
final impl V as Core.IndexWith(i64) where .ElementType = i32 {
  fn At(self, i: i64) -> i32 { return self.x + (i as i32); }
}

// --- template_index_with_only.carbon
library "[[@TEST_NAME]]";

// For a template-dependent operand, the choice between `IndirectIndexWith`
// and `IndexWith` is made per specific, when the template is instantiated.
// `V` implements only `IndexWith(i64)`, so `G(V)` uses `IndexWith` and is
// valid (W-340, discharged). Before the choice was made per specific, the
// deferred `IndirectIndexWith` lookup failed at monomorphization and
// rejected `G(V)`.
fn G[template T: type](x: T, i: i64) -> i32 {
  return x[i];
}

class V {
  var x: i32;
}

impl V as Core.IndexWith(i64) where .ElementType = i32 {
  fn At(self, i: i64) -> i32 { return self.x + (i as i32); }
}

fn F(v: V) -> i32 {
  return G(v, 2);
}

// CHECK:STDOUT: --- write.carbon = $write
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
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.402: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.605: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.a9e: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.605, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %i.param_patt: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %i.patt: %pattern_type.c0e = wrapper_binding_pattern i, %i.param_patt [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc4_27.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.130 = facet_value %i32, (%custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Slice.865: type = class_type @Slice, @Slice(%facet_value) [concrete]
// CHECK:STDOUT:   %pattern_type.02c: type = pattern_type %Slice.865 [concrete]
// CHECK:STDOUT:   %s.param_patt: %pattern_type.02c = value_param_pattern [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.02c = wrapper_binding_pattern s, %s.param_patt [concrete]
// CHECK:STDOUT:   %Write.type: type = fn_type @Write [concrete]
// CHECK:STDOUT:   %Write: %Write.type = struct_value () [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.type.841: type = generic_interface_type @IndirectIndexWith [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.generic: %IndirectIndexWith.type.841 = struct_value () [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.type.da4: type = facet_type <@IndirectIndexWith, @IndirectIndexWith(%i64)> [concrete]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.type.8e9: type = fn_type @Slice.as.IndirectIndexWith.impl.Ref, @Slice.as.IndirectIndexWith.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.ef4: %Slice.as.IndirectIndexWith.impl.Ref.type.8e9 = struct_value () [symbolic]
// CHECK:STDOUT:   %IndirectIndexWith.impl_witness.e10: <witness> = impl_witness imports.%IndirectIndexWith.impl_witness_table, @Slice.as.IndirectIndexWith.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.facet.90b: %IndirectIndexWith.type.da4 = facet_value %Slice.865, (%IndirectIndexWith.impl_witness.e10) [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.WithSelf.Ref.type.9e6: type = fn_type @IndirectIndexWith.WithSelf.Ref, @IndirectIndexWith.WithSelf(%i64, %IndirectIndexWith.facet.90b) [concrete]
// CHECK:STDOUT:   %.806: type = fn_type_with_self_type %IndirectIndexWith.WithSelf.Ref.type.9e6, %IndirectIndexWith.facet.90b [concrete]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.type.720: type = fn_type @Slice.as.IndirectIndexWith.impl.Ref, @Slice.as.IndirectIndexWith.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.29f: %Slice.as.IndirectIndexWith.impl.Ref.type.720 = struct_value () [concrete]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.specific_fn: <specific function> = specific_function %Slice.as.IndirectIndexWith.impl.Ref.29f, @Slice.as.IndirectIndexWith.impl.Ref(%facet_value) [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %IndexWith.type.df6: type = generic_interface_type @IndexWith [concrete]
// CHECK:STDOUT:   %IndexWith.generic: %IndexWith.type.df6 = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.a29: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.402) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.203: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.a29) [concrete]
// CHECK:STDOUT:   %.ba3: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.203, %ImplicitAs.facet.a29 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.cb0: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.605 [concrete]
// CHECK:STDOUT:   %bound_method.e0f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.a9e [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %AddWith.type.2ef: type = generic_interface_type @AddWith [concrete]
// CHECK:STDOUT:   %AddWith.generic: %AddWith.type.2ef = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.4f7: type = facet_type <@AddWith, @AddWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2af437.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %U.4e4: %ImplicitAs.type.2af437.2 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.8a6acb.1: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.778(%N.fe9, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.44ff7f.1: %Int.as.AddWith.impl.Op.type.8a6acb.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.8a6acb.2: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.778(%N.fe9, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.44ff7f.2: %Int.as.AddWith.impl.Op.type.8a6acb.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.972: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.677: <witness> = impl_witness imports.%AddWith.impl_witness_table.eb7, @Int.as.AddWith.impl.778(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %AddWith.facet.5be: %AddWith.type.4f7 = facet_value %i32, (%AddWith.impl_witness.677) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.5de: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(Core.IntLiteral, %AddWith.facet.5be) [concrete]
// CHECK:STDOUT:   %.587: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.5de, %AddWith.facet.5be [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.8e68b0.1: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.778(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.eb2b06.1: %Int.as.AddWith.impl.Op.type.8e68b0.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.8e68b0.2: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.778(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.eb2b06.2: %Int.as.AddWith.impl.Op.type.8e68b0.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.966d93.1: <specific function> = specific_function %Int.as.AddWith.impl.Op.eb2b06.2, @Int.as.AddWith.impl.Op.2(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.966d93.2: <specific function> = specific_function %Int.as.AddWith.impl.Op.eb2b06.1, @Int.as.AddWith.impl.Op.3(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet.972 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9c8: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.5fc: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %AssignWith.type.90a: type = generic_interface_type @AssignWith [concrete]
// CHECK:STDOUT:   %AssignWith.generic: %AssignWith.type.90a = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.type.496: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.a8b: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.7b7(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.4bb: %Int.as.AssignWith.impl.Op.type.a8b = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.fae: <witness> = impl_witness imports.%AssignWith.impl_witness_table.db3, @Int.as.AssignWith.impl.7b7(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.cea: %AssignWith.type.496 = facet_value %i32, (%AssignWith.impl_witness.fae) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.837: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.cea) [concrete]
// CHECK:STDOUT:   %.f13: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.837, %AssignWith.facet.cea [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.5d8: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.7b7(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.fa5: %Int.as.AssignWith.impl.Op.type.5d8 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.443: <specific function> = specific_function %Int.as.AssignWith.impl.Op.fa5, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Slice = %Core.Slice
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .IndirectIndexWith = %Core.IndirectIndexWith
// CHECK:STDOUT:     .IndexWith = %Core.IndexWith
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .AddWith = %Core.AddWith
// CHECK:STDOUT:     .AssignWith = %Core.AssignWith
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Slice: %Slice.type = import_ref Core//prelude/types/slice, Slice, loaded [concrete = constants.%Slice.generic]
// CHECK:STDOUT:   %Core.import_ref.474: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/slice, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.474), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.d14d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.56a = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.56a), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.IndirectIndexWith: %IndirectIndexWith.type.841 = import_ref Core//prelude/operators/index, IndirectIndexWith, loaded [concrete = constants.%IndirectIndexWith.generic]
// CHECK:STDOUT:   %Core.import_ref.0e6 = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.615: @Slice.as.IndirectIndexWith.impl.%Slice.as.IndirectIndexWith.impl.Ref.type (%Slice.as.IndirectIndexWith.impl.Ref.type.8e9) = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, loaded [symbolic = @Slice.as.IndirectIndexWith.impl.%Slice.as.IndirectIndexWith.impl.Ref (constants.%Slice.as.IndirectIndexWith.impl.Ref.ef4)]
// CHECK:STDOUT:   %IndirectIndexWith.impl_witness_table = impl_witness_table (%Core.import_ref.0e6, %Core.import_ref.615), @Slice.as.IndirectIndexWith.impl [concrete]
// CHECK:STDOUT:   %Core.IndexWith: %IndexWith.type.df6 = import_ref Core//prelude/operators/index, IndexWith, loaded [concrete = constants.%IndexWith.generic]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.AddWith: %AddWith.type.2ef = import_ref Core//prelude/operators/arithmetic, AddWith, loaded [concrete = constants.%AddWith.generic]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f89: @Int.as.AddWith.impl.778.%Int.as.AddWith.impl.Op.type.2 (%Int.as.AddWith.impl.Op.type.8a6acb.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.778.%Int.as.AddWith.impl.Op.2 (constants.%Int.as.AddWith.impl.Op.44ff7f.1)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.eb7 = impl_witness_table (%Core.import_ref.dcfa65.2, %Core.import_ref.f89), @Int.as.AddWith.impl.778 [concrete]
// CHECK:STDOUT:   %Core.Op.5e1: @Int.as.AddWith.impl.778.%Int.as.AddWith.impl.Op.type.1 (%Int.as.AddWith.impl.Op.type.8a6acb.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddWith.impl.778.%Int.as.AddWith.impl.Op.1 (constants.%Int.as.AddWith.impl.Op.44ff7f.2)]
// CHECK:STDOUT:   %Core.AssignWith: %AssignWith.type.90a = import_ref Core//prelude/operators/assign, AssignWith, loaded [concrete = constants.%AssignWith.generic]
// CHECK:STDOUT:   %Core.import_ref.a175: @Int.as.AssignWith.impl.7b7.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.a8b) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.7b7.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.4bb)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.db3 = impl_witness_table (%Core.import_ref.a175), @Int.as.AssignWith.impl.7b7 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Write.decl: %Write.type = fn_decl @Write [concrete = constants.%Write] {
// CHECK:STDOUT:     %s.param_patt: %pattern_type.02c = value_param_pattern [concrete = constants.%s.param_patt]
// CHECK:STDOUT:     %s.patt: %pattern_type.02c = wrapper_binding_pattern s, %s.param_patt [concrete = constants.%s.patt]
// CHECK:STDOUT:     %i.param_patt: %pattern_type.c0e = value_param_pattern [concrete = constants.%i.param_patt]
// CHECK:STDOUT:     %i.patt: %pattern_type.c0e = wrapper_binding_pattern i, %i.param_patt [concrete = constants.%i.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %s.param: %Slice.865 = value_param call_param0
// CHECK:STDOUT:     %.loc4_27.1: type = splice_block %Slice [concrete = constants.%Slice.865] {
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Slice.ref: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:       %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %facet_value: %facet_type.130 = facet_value %i32, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%Copy.impl_witness.a09) [concrete = constants.%facet_value]
// CHECK:STDOUT:       %.loc4_27.2: %facet_type.130 = converted %i32, %facet_value [concrete = constants.%facet_value]
// CHECK:STDOUT:       %Slice: type = class_type @Slice, @Slice(constants.%facet_value) [concrete = constants.%Slice.865]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %s: %Slice.865 = wrapper_binding s, %s.param
// CHECK:STDOUT:     %i.param: %i64 = value_param call_param1
// CHECK:STDOUT:     %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %i: %i64 = wrapper_binding i, %i.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc4_27.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc4_27.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Write(%s.param: %Slice.865, %i.param: %i64) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %s.ref.loc5_3: %Slice.865 = name_ref s, %s
// CHECK:STDOUT:   %i.ref: %i64 = name_ref i, %i
// CHECK:STDOUT:   %impl.elem1.loc5_6: %.806 = impl_witness_access constants.%IndirectIndexWith.impl_witness.e10, element1 [concrete = constants.%Slice.as.IndirectIndexWith.impl.Ref.29f]
// CHECK:STDOUT:   %bound_method.loc5_6.1: <bound method> = bound_method %s.ref.loc5_3, %impl.elem1.loc5_6
// CHECK:STDOUT:   %specific_fn.loc5_6: <specific function> = specific_function %impl.elem1.loc5_6, @Slice.as.IndirectIndexWith.impl.Ref(constants.%facet_value) [concrete = constants.%Slice.as.IndirectIndexWith.impl.Ref.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_6.2: <bound method> = bound_method %s.ref.loc5_3, %specific_fn.loc5_6
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.call.loc5_6: ref %i32 = call %bound_method.loc5_6.2(%s.ref.loc5_3, %i.ref)
// CHECK:STDOUT:   %s.ref.loc5_10: %Slice.865 = name_ref s, %s
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc5_12: %.ba3 = impl_witness_access constants.%ImplicitAs.impl_witness.402, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.605]
// CHECK:STDOUT:   %bound_method.loc5_12.1: <bound method> = bound_method %int_0, %impl.elem0.loc5_12 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.cb0]
// CHECK:STDOUT:   %specific_fn.loc5_12: <specific function> = specific_function %impl.elem0.loc5_12, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.a9e]
// CHECK:STDOUT:   %bound_method.loc5_12.2: <bound method> = bound_method %int_0, %specific_fn.loc5_12 [concrete = constants.%bound_method.e0f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_12: init %i64 = call %bound_method.loc5_12.2(%int_0) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc5_12.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_12 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc5_12.2: %i64 = converted %int_0, %.loc5_12.1 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %impl.elem1.loc5_13: %.806 = impl_witness_access constants.%IndirectIndexWith.impl_witness.e10, element1 [concrete = constants.%Slice.as.IndirectIndexWith.impl.Ref.29f]
// CHECK:STDOUT:   %bound_method.loc5_13.1: <bound method> = bound_method %s.ref.loc5_10, %impl.elem1.loc5_13
// CHECK:STDOUT:   %specific_fn.loc5_13: <specific function> = specific_function %impl.elem1.loc5_13, @Slice.as.IndirectIndexWith.impl.Ref(constants.%facet_value) [concrete = constants.%Slice.as.IndirectIndexWith.impl.Ref.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_13.2: <bound method> = bound_method %s.ref.loc5_10, %specific_fn.loc5_13
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.call.loc5_13: ref %i32 = call %bound_method.loc5_13.2(%s.ref.loc5_10, %.loc5_12.2)
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1.loc5_15: %.587 = impl_witness_access constants.%AddWith.impl_witness.677, element1 [concrete = constants.%Int.as.AddWith.impl.Op.eb2b06.2]
// CHECK:STDOUT:   %bound_method.loc5_15.1: <bound method> = bound_method %Slice.as.IndirectIndexWith.impl.Ref.call.loc5_13, %impl.elem1.loc5_15
// CHECK:STDOUT:   %specific_fn.loc5_15: <specific function> = specific_function %impl.elem1.loc5_15, @Int.as.AddWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.972) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.966d93.1]
// CHECK:STDOUT:   %bound_method.loc5_15.2: <bound method> = bound_method %Slice.as.IndirectIndexWith.impl.Ref.call.loc5_13, %specific_fn.loc5_15
// CHECK:STDOUT:   %.loc5_13: %i32 = acquire_value %Slice.as.IndirectIndexWith.impl.Ref.call.loc5_13
// CHECK:STDOUT:   %.loc5_15.1: %Int.as.AddWith.impl.Op.type.8e68b0.1 = specific_constant imports.%Core.Op.5e1, @Int.as.AddWith.impl.778(constants.%int_32, constants.%ImplicitAs.facet.972) [concrete = constants.%Int.as.AddWith.impl.Op.eb2b06.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.AddWith.impl.Op.type.8e68b0.1 = name_ref Op, %.loc5_15.1 [concrete = constants.%Int.as.AddWith.impl.Op.eb2b06.1]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.bound: <bound method> = bound_method %.loc5_13, %Op.ref
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.972) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.966d93.2]
// CHECK:STDOUT:   %bound_method.loc5_15.3: <bound method> = bound_method %.loc5_13, %Int.as.AddWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc5_17: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc5_17.1: <bound method> = bound_method %int_1, %impl.elem0.loc5_17 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9c8]
// CHECK:STDOUT:   %specific_fn.loc5_17: <specific function> = specific_function %impl.elem0.loc5_17, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc5_17.2: <bound method> = bound_method %int_1, %specific_fn.loc5_17 [concrete = constants.%bound_method.5fc]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_17: init %i32 = call %bound_method.loc5_17.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc5_17.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_17 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc5_17.2: %i32 = converted %int_1, %.loc5_17.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc5_15.3(%.loc5_13, %.loc5_17.2)
// CHECK:STDOUT:   %impl.elem0.loc5_8: %.f13 = impl_witness_access constants.%AssignWith.impl_witness.fae, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.fa5]
// CHECK:STDOUT:   %bound_method.loc5_8.1: <bound method> = bound_method %Slice.as.IndirectIndexWith.impl.Ref.call.loc5_6, %impl.elem0.loc5_8
// CHECK:STDOUT:   %specific_fn.loc5_8: <specific function> = specific_function %impl.elem0.loc5_8, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.443]
// CHECK:STDOUT:   %bound_method.loc5_8.2: <bound method> = bound_method %Slice.as.IndirectIndexWith.impl.Ref.call.loc5_6, %specific_fn.loc5_8
// CHECK:STDOUT:   %.loc5_15.2: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc5_15.3: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc5_15.2
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc5_8.2(%Slice.as.IndirectIndexWith.impl.Ref.call.loc5_6, %.loc5_15.3)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_write.carbon = $generic_write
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
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.d49: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(type, %BitAndWith.facet) [concrete]
// CHECK:STDOUT:   %.c76: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.d49, %BitAndWith.facet [concrete]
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
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.402: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.605: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.605, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %require_complete.e00: <witness> = require_complete_type %Slice [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.041: <witness> = lookup_impl_witness %T.ee8, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.b67: %Copy.type = facet_value %T.as_type.e84, (%Copy.lookup_impl_witness.041) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.3c8: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b67) [symbolic]
// CHECK:STDOUT:   %.8f3: type = fn_type_with_self_type %Copy.WithSelf.Op.type.3c8, %Copy.facet.b67 [symbolic]
// CHECK:STDOUT:   %impl.elem0.186: %.8f3 = impl_witness_access %Copy.lookup_impl_witness.041, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.7dd: <specific function> = specific_impl_function %impl.elem0.186, @Copy.WithSelf.Op(%Copy.facet.b67) [symbolic]
// CHECK:STDOUT:   %require_complete.5d5: <witness> = require_complete_type %T.as_type.e84 [symbolic]
// CHECK:STDOUT:   %s.param_patt: %pattern_type.4fd = value_param_pattern [symbolic]
// CHECK:STDOUT:   %s.patt: %pattern_type.4fd = wrapper_binding_pattern s, %s.param_patt [symbolic]
// CHECK:STDOUT:   %v.param_patt: %pattern_type.bbf = value_param_pattern [symbolic]
// CHECK:STDOUT:   %v.patt: %pattern_type.bbf = wrapper_binding_pattern v, %v.param_patt [symbolic]
// CHECK:STDOUT:   %Fill.type: type = fn_type @Fill [concrete]
// CHECK:STDOUT:   %Fill: %Fill.type = struct_value () [concrete]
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
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.203: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.ba3: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.203, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.cb0: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.605 [concrete]
// CHECK:STDOUT:   %bound_method.e0f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.facet.aa9: %IndirectIndexWith.type.da4 = facet_value %Slice, (%IndirectIndexWith.impl_witness) [symbolic]
// CHECK:STDOUT:   %IndirectIndexWith.WithSelf.Ref.type.c78: type = fn_type @IndirectIndexWith.WithSelf.Ref, @IndirectIndexWith.WithSelf(%i64, %IndirectIndexWith.facet.aa9) [symbolic]
// CHECK:STDOUT:   %.21b: type = fn_type_with_self_type %IndirectIndexWith.WithSelf.Ref.type.c78, %IndirectIndexWith.facet.aa9 [symbolic]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.specific_fn: <specific function> = specific_function %Slice.as.IndirectIndexWith.impl.Ref, @Slice.as.IndirectIndexWith.impl.Ref(%T.ee8) [symbolic]
// CHECK:STDOUT:   %AssignWith.type.90a: type = generic_interface_type @AssignWith [concrete]
// CHECK:STDOUT:   %AssignWith.generic: %AssignWith.type.90a = struct_value () [concrete]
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
// CHECK:STDOUT:     .AssignWith = %Core.AssignWith
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.BitAndWith: %BitAndWith.type.a06 = import_ref Core//prelude/operators/bitwise, BitAndWith, loaded [concrete = constants.%BitAndWith.generic]
// CHECK:STDOUT:   %Core.import_ref.992 = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9c3: %type.as.BitAndWith.impl.Op.type = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table = impl_witness_table (%Core.import_ref.992, %Core.import_ref.9c3), @type.as.BitAndWith.impl [concrete]
// CHECK:STDOUT:   %Core.Slice: %Slice.type = import_ref Core//prelude/types/slice, Slice, loaded [concrete = constants.%Slice.generic]
// CHECK:STDOUT:   %Core.import_ref.474: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/slice, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.474), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.IndexWith: %IndexWith.type.df6 = import_ref Core//prelude/operators/index, IndexWith, loaded [concrete = constants.%IndexWith.generic]
// CHECK:STDOUT:   %Core.import_ref.0e6 = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.615: @Slice.as.IndirectIndexWith.impl.%Slice.as.IndirectIndexWith.impl.Ref.type (%Slice.as.IndirectIndexWith.impl.Ref.type) = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, loaded [symbolic = @Slice.as.IndirectIndexWith.impl.%Slice.as.IndirectIndexWith.impl.Ref (constants.%Slice.as.IndirectIndexWith.impl.Ref)]
// CHECK:STDOUT:   %IndirectIndexWith.impl_witness_table = impl_witness_table (%Core.import_ref.0e6, %Core.import_ref.615), @Slice.as.IndirectIndexWith.impl [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.IndirectIndexWith: %IndirectIndexWith.type.841 = import_ref Core//prelude/operators/index, IndirectIndexWith, loaded [concrete = constants.%IndirectIndexWith.generic]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.AssignWith: %AssignWith.type.90a = import_ref Core//prelude/operators/assign, AssignWith, loaded [concrete = constants.%AssignWith.generic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Fill.decl: %Fill.type = fn_decl @Fill [concrete = constants.%Fill] {
// CHECK:STDOUT:     %T.patt.loc4_10.1: %pattern_type.fd4 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc4_10.2 (constants.%T.patt.d65)]
// CHECK:STDOUT:     %s.param_patt.loc4_39.1: @Fill.%pattern_type.loc4_39 (%pattern_type.4fd) = value_param_pattern [symbolic = %s.param_patt.loc4_39.2 (constants.%s.param_patt)]
// CHECK:STDOUT:     %s.patt.loc4_39.1: @Fill.%pattern_type.loc4_39 (%pattern_type.4fd) = wrapper_binding_pattern s, %s.param_patt.loc4_39.1 [symbolic = %s.patt.loc4_39.2 (constants.%s.patt)]
// CHECK:STDOUT:     %v.param_patt.loc4_57.1: @Fill.%pattern_type.loc4_57 (%pattern_type.bbf) = value_param_pattern [symbolic = %v.param_patt.loc4_57.2 (constants.%v.param_patt)]
// CHECK:STDOUT:     %v.patt.loc4_57.1: @Fill.%pattern_type.loc4_57 (%pattern_type.bbf) = wrapper_binding_pattern v, %v.param_patt.loc4_57.1 [symbolic = %v.patt.loc4_57.2 (constants.%v.patt)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc4_22.1: type = splice_block %.loc4_22.3 [concrete = constants.%facet_type.130] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %Core.ref.loc4_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:       %Core.ref.loc4_24: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Destroy.ref: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:       %impl.elem1.loc4: %.c76 = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method.loc4: <bound method> = bound_method %Copy.ref, %impl.elem1.loc4 [concrete = constants.%type.as.BitAndWith.impl.Op.bound]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call: init type = call %bound_method.loc4(%Copy.ref, %Destroy.ref) [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc4_22.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc4_22.3: type = converted %type.as.BitAndWith.impl.Op.call, %.loc4_22.2 [concrete = constants.%facet_type.130]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc4_10.2: %facet_type.130 = symbolic_binding T, 0 [symbolic = %T.loc4_10.1 (constants.%T.ee8)]
// CHECK:STDOUT:     %s.param: @Fill.%Slice.loc4_53.1 (%Slice) = value_param call_param0
// CHECK:STDOUT:     %.loc4_53: type = splice_block %Slice.loc4_53.2 [symbolic = %Slice.loc4_53.1 (constants.%Slice)] {
// CHECK:STDOUT:       %Core.ref.loc4_41: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Slice.ref: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:       %T.ref.loc4_52: %facet_type.130 = name_ref T, %T.loc4_10.2 [symbolic = %T.loc4_10.1 (constants.%T.ee8)]
// CHECK:STDOUT:       %Slice.loc4_53.2: type = class_type @Slice, @Slice(constants.%T.ee8) [symbolic = %Slice.loc4_53.1 (constants.%Slice)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %s: @Fill.%Slice.loc4_53.1 (%Slice) = wrapper_binding s, %s.param
// CHECK:STDOUT:     %v.param: @Fill.%T.as_type.loc4_59.1 (%T.as_type.e84) = value_param call_param1
// CHECK:STDOUT:     %.loc4_59.1: type = splice_block %.loc4_59.2 [symbolic = %T.as_type.loc4_59.1 (constants.%T.as_type.e84)] {
// CHECK:STDOUT:       %T.ref.loc4_59: %facet_type.130 = name_ref T, %T.loc4_10.2 [symbolic = %T.loc4_10.1 (constants.%T.ee8)]
// CHECK:STDOUT:       %T.as_type.loc4_59.2: type = facet_access_type %T.ref.loc4_59 [symbolic = %T.as_type.loc4_59.1 (constants.%T.as_type.e84)]
// CHECK:STDOUT:       %.loc4_59.2: type = converted %T.ref.loc4_59, %T.as_type.loc4_59.2 [symbolic = %T.as_type.loc4_59.1 (constants.%T.as_type.e84)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %v: @Fill.%T.as_type.loc4_59.1 (%T.as_type.e84) = wrapper_binding v, %v.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Fill(%T.loc4_10.2: %facet_type.130) {
// CHECK:STDOUT:   %T.patt.loc4_10.2: %pattern_type.fd4 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc4_10.2 (constants.%T.patt.d65)]
// CHECK:STDOUT:   %T.loc4_10.1: %facet_type.130 = symbolic_binding T, 0 [symbolic = %T.loc4_10.1 (constants.%T.ee8)]
// CHECK:STDOUT:   %Slice.loc4_53.1: type = class_type @Slice, @Slice(%T.loc4_10.1) [symbolic = %Slice.loc4_53.1 (constants.%Slice)]
// CHECK:STDOUT:   %pattern_type.loc4_39: type = pattern_type %Slice.loc4_53.1 [symbolic = %pattern_type.loc4_39 (constants.%pattern_type.4fd)]
// CHECK:STDOUT:   %s.param_patt.loc4_39.2: @Fill.%pattern_type.loc4_39 (%pattern_type.4fd) = value_param_pattern [symbolic = %s.param_patt.loc4_39.2 (constants.%s.param_patt)]
// CHECK:STDOUT:   %s.patt.loc4_39.2: @Fill.%pattern_type.loc4_39 (%pattern_type.4fd) = wrapper_binding_pattern s, %s.param_patt.loc4_39.2 [symbolic = %s.patt.loc4_39.2 (constants.%s.patt)]
// CHECK:STDOUT:   %T.as_type.loc4_59.1: type = facet_access_type %T.loc4_10.1 [symbolic = %T.as_type.loc4_59.1 (constants.%T.as_type.e84)]
// CHECK:STDOUT:   %pattern_type.loc4_57: type = pattern_type %T.as_type.loc4_59.1 [symbolic = %pattern_type.loc4_57 (constants.%pattern_type.bbf)]
// CHECK:STDOUT:   %v.param_patt.loc4_57.2: @Fill.%pattern_type.loc4_57 (%pattern_type.bbf) = value_param_pattern [symbolic = %v.param_patt.loc4_57.2 (constants.%v.param_patt)]
// CHECK:STDOUT:   %v.patt.loc4_57.2: @Fill.%pattern_type.loc4_57 (%pattern_type.bbf) = wrapper_binding_pattern v, %v.param_patt.loc4_57.2 [symbolic = %v.patt.loc4_57.2 (constants.%v.patt)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc4_39: <witness> = require_complete_type %Slice.loc4_53.1 [symbolic = %require_complete.loc4_39 (constants.%require_complete.e00)]
// CHECK:STDOUT:   %require_complete.loc4_57: <witness> = require_complete_type %T.as_type.loc4_59.1 [symbolic = %require_complete.loc4_57 (constants.%require_complete.5d5)]
// CHECK:STDOUT:   %IndirectIndexWith.impl_witness: <witness> = impl_witness imports.%IndirectIndexWith.impl_witness_table, @Slice.as.IndirectIndexWith.impl(%T.loc4_10.1) [symbolic = %IndirectIndexWith.impl_witness (constants.%IndirectIndexWith.impl_witness)]
// CHECK:STDOUT:   %IndirectIndexWith.facet: %IndirectIndexWith.type.da4 = facet_value %Slice.loc4_53.1, (%IndirectIndexWith.impl_witness) [symbolic = %IndirectIndexWith.facet (constants.%IndirectIndexWith.facet.aa9)]
// CHECK:STDOUT:   %IndirectIndexWith.WithSelf.Ref.type: type = fn_type @IndirectIndexWith.WithSelf.Ref, @IndirectIndexWith.WithSelf(constants.%i64, %IndirectIndexWith.facet) [symbolic = %IndirectIndexWith.WithSelf.Ref.type (constants.%IndirectIndexWith.WithSelf.Ref.type.c78)]
// CHECK:STDOUT:   %.loc5_6: type = fn_type_with_self_type %IndirectIndexWith.WithSelf.Ref.type, %IndirectIndexWith.facet [symbolic = %.loc5_6 (constants.%.21b)]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.type: type = fn_type @Slice.as.IndirectIndexWith.impl.Ref, @Slice.as.IndirectIndexWith.impl(%T.loc4_10.1) [symbolic = %Slice.as.IndirectIndexWith.impl.Ref.type (constants.%Slice.as.IndirectIndexWith.impl.Ref.type)]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref: @Fill.%Slice.as.IndirectIndexWith.impl.Ref.type (%Slice.as.IndirectIndexWith.impl.Ref.type) = struct_value () [symbolic = %Slice.as.IndirectIndexWith.impl.Ref (constants.%Slice.as.IndirectIndexWith.impl.Ref)]
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.specific_fn: <specific function> = specific_function %Slice.as.IndirectIndexWith.impl.Ref, @Slice.as.IndirectIndexWith.impl.Ref(%T.loc4_10.1) [symbolic = %Slice.as.IndirectIndexWith.impl.Ref.specific_fn (constants.%Slice.as.IndirectIndexWith.impl.Ref.specific_fn)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc4_10.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.041)]
// CHECK:STDOUT:   %Copy.facet.loc5_10.3: %Copy.type = facet_value %T.as_type.loc4_59.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet.loc5_10.3 (constants.%Copy.facet.b67)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.loc5_10.3) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.3c8)]
// CHECK:STDOUT:   %.loc5_10.3: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet.loc5_10.3 [symbolic = %.loc5_10.3 (constants.%.8f3)]
// CHECK:STDOUT:   %impl.elem0.loc5_10.2: @Fill.%.loc5_10.3 (%.8f3) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc5_10.2 (constants.%impl.elem0.186)]
// CHECK:STDOUT:   %specific_impl_fn.loc5_10.2: <specific function> = specific_impl_function %impl.elem0.loc5_10.2, @Copy.WithSelf.Op(%Copy.facet.loc5_10.3) [symbolic = %specific_impl_fn.loc5_10.2 (constants.%specific_impl_fn.7dd)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%s.param: @Fill.%Slice.loc4_53.1 (%Slice), %v.param: @Fill.%T.as_type.loc4_59.1 (%T.as_type.e84)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %s.ref: @Fill.%Slice.loc4_53.1 (%Slice) = name_ref s, %s
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc5_5: %.ba3 = impl_witness_access constants.%ImplicitAs.impl_witness.402, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.605]
// CHECK:STDOUT:     %bound_method.loc5_5.1: <bound method> = bound_method %int_0, %impl.elem0.loc5_5 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.cb0]
// CHECK:STDOUT:     %specific_fn.loc5_5: <specific function> = specific_function %impl.elem0.loc5_5, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc5_5.2: <bound method> = bound_method %int_0, %specific_fn.loc5_5 [concrete = constants.%bound_method.e0f]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i64 = call %bound_method.loc5_5.2(%int_0) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:     %.loc5_5.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.b72]
// CHECK:STDOUT:     %.loc5_5.2: %i64 = converted %int_0, %.loc5_5.1 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:     %impl.elem1.loc5: @Fill.%.loc5_6 (%.21b) = impl_witness_access constants.%IndirectIndexWith.impl_witness, element1 [symbolic = %Slice.as.IndirectIndexWith.impl.Ref (constants.%Slice.as.IndirectIndexWith.impl.Ref)]
// CHECK:STDOUT:     %bound_method.loc5_6.1: <bound method> = bound_method %s.ref, %impl.elem1.loc5
// CHECK:STDOUT:     %specific_fn.loc5_6: <specific function> = specific_function %impl.elem1.loc5, @Slice.as.IndirectIndexWith.impl.Ref(constants.%T.ee8) [symbolic = %Slice.as.IndirectIndexWith.impl.Ref.specific_fn (constants.%Slice.as.IndirectIndexWith.impl.Ref.specific_fn)]
// CHECK:STDOUT:     %bound_method.loc5_6.2: <bound method> = bound_method %s.ref, %specific_fn.loc5_6
// CHECK:STDOUT:     %Slice.as.IndirectIndexWith.impl.Ref.call: ref @Fill.%T.as_type.loc4_59.1 (%T.as_type.e84) = call %bound_method.loc5_6.2(%s.ref, %.loc5_5.2)
// CHECK:STDOUT:     %v.ref: @Fill.%T.as_type.loc4_59.1 (%T.as_type.e84) = name_ref v, %v
// CHECK:STDOUT:     %impl.elem0.loc5_10.1: @Fill.%.loc5_10.3 (%.8f3) = impl_witness_access constants.%Copy.lookup_impl_witness.041, element0 [symbolic = %impl.elem0.loc5_10.2 (constants.%impl.elem0.186)]
// CHECK:STDOUT:     %bound_method.loc5_10.1: <bound method> = bound_method %v.ref, %impl.elem0.loc5_10.1
// CHECK:STDOUT:     %Copy.facet.loc5_10.1: %Copy.type = facet_value constants.%T.as_type.e84, (constants.%Copy.lookup_impl_witness.041) [symbolic = %Copy.facet.loc5_10.3 (constants.%Copy.facet.b67)]
// CHECK:STDOUT:     %.loc5_10.1: %Copy.type = converted constants.%T.as_type.e84, %Copy.facet.loc5_10.1 [symbolic = %Copy.facet.loc5_10.3 (constants.%Copy.facet.b67)]
// CHECK:STDOUT:     %Copy.facet.loc5_10.2: %Copy.type = facet_value constants.%T.as_type.e84, (constants.%Copy.lookup_impl_witness.041) [symbolic = %Copy.facet.loc5_10.3 (constants.%Copy.facet.b67)]
// CHECK:STDOUT:     %.loc5_10.2: %Copy.type = converted constants.%T.as_type.e84, %Copy.facet.loc5_10.2 [symbolic = %Copy.facet.loc5_10.3 (constants.%Copy.facet.b67)]
// CHECK:STDOUT:     %specific_impl_fn.loc5_10.1: <specific function> = specific_impl_function %impl.elem0.loc5_10.1, @Copy.WithSelf.Op(constants.%Copy.facet.b67) [symbolic = %specific_impl_fn.loc5_10.2 (constants.%specific_impl_fn.7dd)]
// CHECK:STDOUT:     %bound_method.loc5_10.2: <bound method> = bound_method %v.ref, %specific_impl_fn.loc5_10.1
// CHECK:STDOUT:     %.loc5_8: ref @Fill.%T.as_type.loc4_59.1 (%T.as_type.e84) = assign_storage %Slice.as.IndirectIndexWith.impl.Ref.call
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @Fill.%T.as_type.loc4_59.1 (%T.as_type.e84) to %.loc5_8 = call %bound_method.loc5_10.2(%v.ref)
// CHECK:STDOUT:     assign %.loc5_8, %Copy.WithSelf.Op.call
// CHECK:STDOUT:     finish_assign %Slice.as.IndirectIndexWith.impl.Ref.call, %.loc5_8
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Fill(constants.%T.ee8) {
// CHECK:STDOUT:   %T.patt.loc4_10.2 => constants.%T.patt.d65
// CHECK:STDOUT:   %T.loc4_10.1 => constants.%T.ee8
// CHECK:STDOUT:   %Slice.loc4_53.1 => constants.%Slice
// CHECK:STDOUT:   %pattern_type.loc4_39 => constants.%pattern_type.4fd
// CHECK:STDOUT:   %s.param_patt.loc4_39.2 => constants.%s.param_patt
// CHECK:STDOUT:   %s.patt.loc4_39.2 => constants.%s.patt
// CHECK:STDOUT:   %T.as_type.loc4_59.1 => constants.%T.as_type.e84
// CHECK:STDOUT:   %pattern_type.loc4_57 => constants.%pattern_type.bbf
// CHECK:STDOUT:   %v.param_patt.loc4_57.2 => constants.%v.param_patt
// CHECK:STDOUT:   %v.patt.loc4_57.2 => constants.%v.patt
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- buf_write.carbon = $buf_write
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Buf.type: type = parameterized_class_name_type @Buf [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Buf.generic: %Buf.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N.fe9) [symbolic]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.402: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.605: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.a9e: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.605, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc4_28.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.130 = facet_value %i32, (%DestroyImpl.impl_witness.6dc, %custom_witness.b80ef6.2, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Buf.b7f: type = class_type @Buf, @Buf(%facet_value) [concrete]
// CHECK:STDOUT:   %pattern_type.177: type = pattern_type %Buf.b7f [concrete]
// CHECK:STDOUT:   %b.param_patt: %pattern_type.177 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.177 = wrapper_binding_pattern b, %b.param_patt [concrete]
// CHECK:STDOUT:   %BufWrite.type: type = fn_type @BufWrite [concrete]
// CHECK:STDOUT:   %BufWrite: %BufWrite.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %IndexWith.type.df6: type = generic_interface_type @IndexWith [concrete]
// CHECK:STDOUT:   %IndexWith.generic: %IndexWith.type.df6 = struct_value () [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.type.841: type = generic_interface_type @IndirectIndexWith [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.generic: %IndirectIndexWith.type.841 = struct_value () [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.type.da4: type = facet_type <@IndirectIndexWith, @IndirectIndexWith(%i64)> [concrete]
// CHECK:STDOUT:   %Buf.as.IndirectIndexWith.impl.Ref.type.222: type = fn_type @Buf.as.IndirectIndexWith.impl.Ref, @Buf.as.IndirectIndexWith.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Buf.as.IndirectIndexWith.impl.Ref.516: %Buf.as.IndirectIndexWith.impl.Ref.type.222 = struct_value () [symbolic]
// CHECK:STDOUT:   %IndirectIndexWith.impl_witness.0e7: <witness> = impl_witness imports.%IndirectIndexWith.impl_witness_table, @Buf.as.IndirectIndexWith.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.a29: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.402) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.203: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.a29) [concrete]
// CHECK:STDOUT:   %.ba3: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.203, %ImplicitAs.facet.a29 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.cb0: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.605 [concrete]
// CHECK:STDOUT:   %bound_method.e0f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.a9e [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.facet.7ea: %IndirectIndexWith.type.da4 = facet_value %Buf.b7f, (%IndirectIndexWith.impl_witness.0e7) [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.WithSelf.Ref.type.4c6: type = fn_type @IndirectIndexWith.WithSelf.Ref, @IndirectIndexWith.WithSelf(%i64, %IndirectIndexWith.facet.7ea) [concrete]
// CHECK:STDOUT:   %.d15: type = fn_type_with_self_type %IndirectIndexWith.WithSelf.Ref.type.4c6, %IndirectIndexWith.facet.7ea [concrete]
// CHECK:STDOUT:   %Buf.as.IndirectIndexWith.impl.Ref.type.47e: type = fn_type @Buf.as.IndirectIndexWith.impl.Ref, @Buf.as.IndirectIndexWith.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %Buf.as.IndirectIndexWith.impl.Ref.435: %Buf.as.IndirectIndexWith.impl.Ref.type.47e = struct_value () [concrete]
// CHECK:STDOUT:   %Buf.as.IndirectIndexWith.impl.Ref.specific_fn: <specific function> = specific_function %Buf.as.IndirectIndexWith.impl.Ref.435, @Buf.as.IndirectIndexWith.impl.Ref(%facet_value) [concrete]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %AssignWith.type.90a: type = generic_interface_type @AssignWith [concrete]
// CHECK:STDOUT:   %AssignWith.generic: %AssignWith.type.90a = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.type.98c: type = facet_type <@AssignWith, @AssignWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2af437.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %U.4e4: %ImplicitAs.type.2af437.2 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.a4efda.1: type = fn_type @Int.as.AssignWith.impl.Op.2, @Int.as.AssignWith.impl.3a8(%N.fe9, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.925b72.1: %Int.as.AssignWith.impl.Op.type.a4efda.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.a4efda.2: type = fn_type @Int.as.AssignWith.impl.Op.3, @Int.as.AssignWith.impl.3a8(%N.fe9, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.925b72.2: %Int.as.AssignWith.impl.Op.type.a4efda.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.972: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.7f9: <witness> = impl_witness imports.%AssignWith.impl_witness_table.728, @Int.as.AssignWith.impl.3a8(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.4b9: %AssignWith.type.98c = facet_value %i32, (%AssignWith.impl_witness.7f9) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.259: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(Core.IntLiteral, %AssignWith.facet.4b9) [concrete]
// CHECK:STDOUT:   %.b6d: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.259, %AssignWith.facet.4b9 [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.0811cf.1: type = fn_type @Int.as.AssignWith.impl.Op.3, @Int.as.AssignWith.impl.3a8(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.1bc1de.1: %Int.as.AssignWith.impl.Op.type.0811cf.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.0811cf.2: type = fn_type @Int.as.AssignWith.impl.Op.2, @Int.as.AssignWith.impl.3a8(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.1bc1de.2: %Int.as.AssignWith.impl.Op.type.0811cf.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.143c06.1: <specific function> = specific_function %Int.as.AssignWith.impl.Op.1bc1de.2, @Int.as.AssignWith.impl.Op.2(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.143c06.2: <specific function> = specific_function %Int.as.AssignWith.impl.Op.1bc1de.1, @Int.as.AssignWith.impl.Op.3(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet.972 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.97b: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.1b7: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_7.a13: %i32 = int_value 7 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Buf = %Core.Buf
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .IndexWith = %Core.IndexWith
// CHECK:STDOUT:     .IndirectIndexWith = %Core.IndirectIndexWith
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .AssignWith = %Core.AssignWith
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Buf: %Buf.type = import_ref Core//prelude/types/buf, Buf, loaded [concrete = constants.%Buf.generic]
// CHECK:STDOUT:   %Core.import_ref.31d: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/buf, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.31d), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.56a = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.56a), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.IndexWith: %IndexWith.type.df6 = import_ref Core//prelude/operators/index, IndexWith, loaded [concrete = constants.%IndexWith.generic]
// CHECK:STDOUT:   %Core.import_ref.0e6 = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.db7: @Buf.as.IndirectIndexWith.impl.%Buf.as.IndirectIndexWith.impl.Ref.type (%Buf.as.IndirectIndexWith.impl.Ref.type.222) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.as.IndirectIndexWith.impl.%Buf.as.IndirectIndexWith.impl.Ref (constants.%Buf.as.IndirectIndexWith.impl.Ref.516)]
// CHECK:STDOUT:   %IndirectIndexWith.impl_witness_table = impl_witness_table (%Core.import_ref.0e6, %Core.import_ref.db7), @Buf.as.IndirectIndexWith.impl [concrete]
// CHECK:STDOUT:   %Core.IndirectIndexWith: %IndirectIndexWith.type.841 = import_ref Core//prelude/operators/index, IndirectIndexWith, loaded [concrete = constants.%IndirectIndexWith.generic]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.AssignWith: %AssignWith.type.90a = import_ref Core//prelude/operators/assign, AssignWith, loaded [concrete = constants.%AssignWith.generic]
// CHECK:STDOUT:   %Core.import_ref.361: @Int.as.AssignWith.impl.3a8.%Int.as.AssignWith.impl.Op.type.2 (%Int.as.AssignWith.impl.Op.type.a4efda.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.3a8.%Int.as.AssignWith.impl.Op.2 (constants.%Int.as.AssignWith.impl.Op.925b72.1)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.728 = impl_witness_table (%Core.import_ref.361), @Int.as.AssignWith.impl.3a8 [concrete]
// CHECK:STDOUT:   %Core.Op.691: @Int.as.AssignWith.impl.3a8.%Int.as.AssignWith.impl.Op.type.1 (%Int.as.AssignWith.impl.Op.type.a4efda.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AssignWith.impl.3a8.%Int.as.AssignWith.impl.Op.1 (constants.%Int.as.AssignWith.impl.Op.925b72.2)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %BufWrite.decl: %BufWrite.type = fn_decl @BufWrite [concrete = constants.%BufWrite] {
// CHECK:STDOUT:     %b.param_patt: %pattern_type.177 = value_param_pattern [concrete = constants.%b.param_patt]
// CHECK:STDOUT:     %b.patt: %pattern_type.177 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %b.param: %Buf.b7f = value_param call_param0
// CHECK:STDOUT:     %.loc4_28.1: type = splice_block %Buf [concrete = constants.%Buf.b7f] {
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Buf.ref: %Buf.type = name_ref Buf, imports.%Core.Buf [concrete = constants.%Buf.generic]
// CHECK:STDOUT:       %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %facet_value: %facet_type.130 = facet_value %i32, (constants.%DestroyImpl.impl_witness.6dc, constants.%custom_witness.b80ef6.2, constants.%Copy.impl_witness.a09) [concrete = constants.%facet_value]
// CHECK:STDOUT:       %.loc4_28.2: %facet_type.130 = converted %i32, %facet_value [concrete = constants.%facet_value]
// CHECK:STDOUT:       %Buf: type = class_type @Buf, @Buf(constants.%facet_value) [concrete = constants.%Buf.b7f]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Buf.b7f = wrapper_binding b, %b.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc4_28.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc4_28.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @BufWrite(%b.param: %Buf.b7f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.ref: %Buf.b7f = name_ref b, %b
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc5_5: %.ba3 = impl_witness_access constants.%ImplicitAs.impl_witness.402, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.605]
// CHECK:STDOUT:   %bound_method.loc5_5.1: <bound method> = bound_method %int_0, %impl.elem0.loc5_5 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.cb0]
// CHECK:STDOUT:   %specific_fn.loc5_5: <specific function> = specific_function %impl.elem0.loc5_5, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.a9e]
// CHECK:STDOUT:   %bound_method.loc5_5.2: <bound method> = bound_method %int_0, %specific_fn.loc5_5 [concrete = constants.%bound_method.e0f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_5: init %i64 = call %bound_method.loc5_5.2(%int_0) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc5_5.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_5 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc5_5.2: %i64 = converted %int_0, %.loc5_5.1 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %impl.elem1: %.d15 = impl_witness_access constants.%IndirectIndexWith.impl_witness.0e7, element1 [concrete = constants.%Buf.as.IndirectIndexWith.impl.Ref.435]
// CHECK:STDOUT:   %bound_method.loc5_6.1: <bound method> = bound_method %b.ref, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc5_6: <specific function> = specific_function %impl.elem1, @Buf.as.IndirectIndexWith.impl.Ref(constants.%facet_value) [concrete = constants.%Buf.as.IndirectIndexWith.impl.Ref.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_6.2: <bound method> = bound_method %b.ref, %specific_fn.loc5_6
// CHECK:STDOUT:   %Buf.as.IndirectIndexWith.impl.Ref.call: ref %i32 = call %bound_method.loc5_6.2(%b.ref, %.loc5_5.2)
// CHECK:STDOUT:   %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:   %impl.elem0.loc5_8: %.b6d = impl_witness_access constants.%AssignWith.impl_witness.7f9, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.1bc1de.2]
// CHECK:STDOUT:   %bound_method.loc5_8.1: <bound method> = bound_method %Buf.as.IndirectIndexWith.impl.Ref.call, %impl.elem0.loc5_8
// CHECK:STDOUT:   %specific_fn.loc5_8: <specific function> = specific_function %impl.elem0.loc5_8, @Int.as.AssignWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.972) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.143c06.1]
// CHECK:STDOUT:   %bound_method.loc5_8.2: <bound method> = bound_method %Buf.as.IndirectIndexWith.impl.Ref.call, %specific_fn.loc5_8
// CHECK:STDOUT:   %.loc5_8: %Int.as.AssignWith.impl.Op.type.0811cf.1 = specific_constant imports.%Core.Op.691, @Int.as.AssignWith.impl.3a8(constants.%int_32, constants.%ImplicitAs.facet.972) [concrete = constants.%Int.as.AssignWith.impl.Op.1bc1de.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.AssignWith.impl.Op.type.0811cf.1 = name_ref Op, %.loc5_8 [concrete = constants.%Int.as.AssignWith.impl.Op.1bc1de.1]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.bound: <bound method> = bound_method %Buf.as.IndirectIndexWith.impl.Ref.call, %Op.ref
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AssignWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.972) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.143c06.2]
// CHECK:STDOUT:   %bound_method.loc5_8.3: <bound method> = bound_method %Buf.as.IndirectIndexWith.impl.Ref.call, %Int.as.AssignWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc5_10: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc5_10.1: <bound method> = bound_method %int_7, %impl.elem0.loc5_10 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.97b]
// CHECK:STDOUT:   %specific_fn.loc5_10: <specific function> = specific_function %impl.elem0.loc5_10, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc5_10.2: <bound method> = bound_method %int_7, %specific_fn.loc5_10 [concrete = constants.%bound_method.1b7]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_10: init %i32 = call %bound_method.loc5_10.2(%int_7) [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc5_10.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_10 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc5_10.2: %i32 = converted %int_7, %.loc5_10.1 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc5_8.3(%Buf.as.IndirectIndexWith.impl.Ref.call, %.loc5_10.2)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- literal_subscript_literal_impl.carbon = $literal_subscript_literal_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %NC: type = class_type @NC [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %NC.elem: type = unbound_element_type %NC, %i32 [concrete]
// CHECK:STDOUT:   %H: type = class_type @H [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.type.152: type = facet_type <@IndirectIndexWith, @IndirectIndexWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.impl_witness.290: <witness> = impl_witness @H.as.IndirectIndexWith.impl.f2d.%IndirectIndexWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %H.as.IndirectIndexWith.impl.Ref.type.22a2d7.1: type = fn_type @H.as.IndirectIndexWith.impl.Ref.loc18 [concrete]
// CHECK:STDOUT:   %H.as.IndirectIndexWith.impl.Ref.b111e7.1: %H.as.IndirectIndexWith.impl.Ref.type.22a2d7.1 = struct_value () [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.facet.bc0: %IndirectIndexWith.type.152 = facet_value %H, (%IndirectIndexWith.impl_witness.290) [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.WithSelf.Ref.type.1c8: type = fn_type @IndirectIndexWith.WithSelf.Ref, @IndirectIndexWith.WithSelf(Core.IntLiteral, %IndirectIndexWith.facet.bc0) [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %.0f6: type = fn_type_with_self_type %IndirectIndexWith.WithSelf.Ref.type.1c8, %IndirectIndexWith.facet.bc0 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%h.param: %H) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %h.ref: %H = name_ref h, %h
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %impl.elem1: %.0f6 = impl_witness_access constants.%IndirectIndexWith.impl_witness.290, element1 [concrete = constants.%H.as.IndirectIndexWith.impl.Ref.b111e7.1]
// CHECK:STDOUT:   %bound_method.loc27_13: <bound method> = bound_method %h.ref, %impl.elem1
// CHECK:STDOUT:   %H.as.IndirectIndexWith.impl.Ref.call: ref %NC = call %bound_method.loc27_13(%h.ref, %int_0)
// CHECK:STDOUT:   %v.ref: %NC.elem = name_ref v, @NC.%field_decl [concrete = @NC.%field_decl]
// CHECK:STDOUT:   %.loc27_14.1: ref %i32 = class_element_access %H.as.IndirectIndexWith.impl.Ref.call, element0
// CHECK:STDOUT:   %.loc27_14.2: %i32 = acquire_value %.loc27_14.1
// CHECK:STDOUT:   %impl.elem0: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc27_14.1: <bound method> = bound_method %.loc27_14.2, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc27_14.2: <bound method> = bound_method %.loc27_14.2, %specific_fn
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc27_14.2(%.loc27_14.2)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
