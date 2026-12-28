// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/optional/compare.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/optional/compare.carbon

// Fork (OP-1, fork/optional/plan.md §4): `Core.Optional(T)` implements
// `EqWith` and `OrderedWith` with itself when `T` is `Core.Eq` or
// `Core.Ordered` (D-OP-1..D-OP-3), the pointer niche included when the pointer
// type is `Core.Eq`.

// --- concrete.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn IsEq(a: Core.Optional(i32), b: Core.Optional(i32)) -> bool { return a == b; }
fn IsNe(a: Core.Optional(i32), b: Core.Optional(i32)) -> bool { return a != b; }
fn IsLt(a: Core.Optional(i32), b: Core.Optional(i32)) -> bool { return a < b; }
fn IsLe(a: Core.Optional(i32), b: Core.Optional(i32)) -> bool { return a <= b; }
fn IsGt(a: Core.Optional(i32), b: Core.Optional(i32)) -> bool { return a > b; }
fn IsGe(a: Core.Optional(i32), b: Core.Optional(i32)) -> bool { return a >= b; }
//@dump-sem-ir-end

// --- generic.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Same[T: Core.Eq & Core.Copy & Core.Destroy](a: Core.Optional(T),
                                               b: Core.Optional(T)) -> bool {
  return a == b;
}

fn UseSame(a: Core.Optional(i64)) -> bool { return Same(a, a); }
//@dump-sem-ir-end

// --- ordered_only.carbon

library "[[@TEST_NAME]]";

class Rank {
  var v: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.v = self.v}; }
  }
}

impl Rank as Core.OrderedWith(Rank) {
  fn Less(self, other: Rank) -> bool { return self.v < other.v; }
  fn LessOrEquivalent(self, other: Rank) -> bool { return self.v <= other.v; }
  fn Greater(self, other: Rank) -> bool { return self.v > other.v; }
  fn GreaterOrEquivalent(self, other: Rank) -> bool {
    return self.v >= other.v;
  }
}

//@dump-sem-ir-begin
fn RankLess(a: Core.Optional(Rank), b: Core.Optional(Rank)) -> bool {
  return a < b;
}
//@dump-sem-ir-end

// --- user_pointer.carbon

library "[[@TEST_NAME]]";

class C {
  var v: i32;
}

// Allowed in this library because `C` is local. It is more specific than the
// prelude's impl for every pointer type, so `Core.Optional(C*)` uses it.
impl C* as Core.EqWith(C*) {
  fn Equal(self, other: C*) -> bool { return self->v == other->v; }
  fn NotEqual(self, other: C*) -> bool { return self->v != other->v; }
}

//@dump-sem-ir-begin
fn SameC(a: Core.Optional(C*), b: Core.Optional(C*)) -> bool {
  return a == b;
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- concrete.carbon = $concrete
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.749: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.74f: %T.as_type.as.OptionalStorage.impl.Has.type.749 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.846: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.495: %T.as_type.as.DestroyImpl.impl.Op.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc5_29.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f89: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.879: <witness> = impl_witness imports.%Copy.impl_witness_table.936, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.b62: %facet_type.130 = facet_value %i32, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.f89, %Copy.impl_witness.879) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.bfa: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.ed4, @T.as_type.as.OptionalStorage.impl(%facet_value.b62) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.7ee: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.bfa) [concrete]
// CHECK:STDOUT:   %Optional.47e: type = class_type @Optional, @Optional(%OptionalStorage.facet.7ee) [concrete]
// CHECK:STDOUT:   %pattern_type.270: type = pattern_type %Optional.47e [concrete]
// CHECK:STDOUT:   %a.param_patt.f8a: %pattern_type.270 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.b4b: %pattern_type.270 = wrapper_binding_pattern a, %a.param_patt.f8a [concrete]
// CHECK:STDOUT:   %b.param_patt.053: %pattern_type.270 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.8a2: %pattern_type.270 = wrapper_binding_pattern b, %b.param_patt.053 [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %IsEq.type: type = fn_type @IsEq [concrete]
// CHECK:STDOUT:   %IsEq: %IsEq.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.51d: type = facet_type <@EqWith, @EqWith(%Optional.47e)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.3c8: type = fn_type @Int.as.EqWith.impl.NotEqual.1, @Int.as.EqWith.impl.355(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.a9d: %Int.as.EqWith.impl.NotEqual.type.3c8 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.8fd: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.355(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.145: %Int.as.EqWith.impl.Equal.type.8fd = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.fa0: type = facet_type <@OptionalStorage & @Destroy & @Eq> [concrete]
// CHECK:STDOUT:   %T.317: %facet_type.fa0 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.type.bb0: type = fn_type @Optional.as.EqWith.impl.NotEqual, @Optional.as.EqWith.impl(%T.317) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.2cb: %Optional.as.EqWith.impl.NotEqual.type.bb0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.ed8: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%T.317) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.536: %Optional.as.EqWith.impl.Equal.type.ed8 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.8eb: <witness> = impl_witness imports.%EqWith.impl_witness_table.b8e, @Int.as.EqWith.impl.355(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %facet_value.9db: %facet_type.fa0 = facet_value %i32, (%OptionalStorage.impl_witness.bfa, %custom_witness.d60edf.2, %DestroyImpl.impl_witness.f89, %EqWith.impl_witness.8eb) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.b75: <witness> = impl_witness imports.%EqWith.impl_witness_table.cab, @Optional.as.EqWith.impl(%facet_value.9db) [concrete]
// CHECK:STDOUT:   %EqWith.facet.0d8: %EqWith.type.51d = facet_value %Optional.47e, (%EqWith.impl_witness.b75) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.65e: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.47e, %EqWith.facet.0d8) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.738: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%Optional.47e, %EqWith.facet.0d8) [concrete]
// CHECK:STDOUT:   %.7c7: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.65e, %EqWith.facet.0d8 [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.4aa: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value.9db) [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.b09: %Optional.as.EqWith.impl.Equal.type.4aa = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.type.70f: type = fn_type @Optional.as.EqWith.impl.NotEqual, @Optional.as.EqWith.impl(%facet_value.9db) [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.34a: %Optional.as.EqWith.impl.NotEqual.type.70f = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Optional.as.EqWith.impl.Equal.b09, @Optional.as.EqWith.impl.Equal(%facet_value.9db) [concrete]
// CHECK:STDOUT:   %IsNe.type: type = fn_type @IsNe [concrete]
// CHECK:STDOUT:   %IsNe: %IsNe.type = struct_value () [concrete]
// CHECK:STDOUT:   %.98d: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.738, %EqWith.facet.0d8 [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.specific_fn: <specific function> = specific_function %Optional.as.EqWith.impl.NotEqual.34a, @Optional.as.EqWith.impl.NotEqual(%facet_value.9db) [concrete]
// CHECK:STDOUT:   %IsLt.type: type = fn_type @IsLt [concrete]
// CHECK:STDOUT:   %IsLt: %IsLt.type = struct_value () [concrete]
// CHECK:STDOUT:   %OrderedWith.type.ad8: type = generic_interface_type @OrderedWith [concrete]
// CHECK:STDOUT:   %OrderedWith.generic: %OrderedWith.type.ad8 = struct_value () [concrete]
// CHECK:STDOUT:   %OrderedWith.type.08f: type = facet_type <@OrderedWith, @OrderedWith(%Optional.47e)> [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.GreaterOrEquivalent.type.f59: type = fn_type @Int.as.OrderedWith.impl.GreaterOrEquivalent.1, @Int.as.OrderedWith.impl.b00(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.GreaterOrEquivalent.2af: %Int.as.OrderedWith.impl.GreaterOrEquivalent.type.f59 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.b8c: type = fn_type @Int.as.OrderedWith.impl.Greater.1, @Int.as.OrderedWith.impl.b00(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.ce6: %Int.as.OrderedWith.impl.Greater.type.b8c = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.LessOrEquivalent.type.f13: type = fn_type @Int.as.OrderedWith.impl.LessOrEquivalent.1, @Int.as.OrderedWith.impl.b00(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.LessOrEquivalent.e84: %Int.as.OrderedWith.impl.LessOrEquivalent.type.f13 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.type.a9e: type = fn_type @Int.as.OrderedWith.impl.Less.1, @Int.as.OrderedWith.impl.b00(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.925: %Int.as.OrderedWith.impl.Less.type.a9e = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.2ab: type = facet_type <@OptionalStorage & @Destroy & @Ordered> [concrete]
// CHECK:STDOUT:   %T.0ab: %facet_type.2ab = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.type.ef9: type = fn_type @Optional.as.OrderedWith.impl.GreaterOrEquivalent, @Optional.as.OrderedWith.impl(%T.0ab) [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.c36: %Optional.as.OrderedWith.impl.GreaterOrEquivalent.type.ef9 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.type.27a: type = fn_type @Optional.as.OrderedWith.impl.Greater, @Optional.as.OrderedWith.impl(%T.0ab) [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.f49: %Optional.as.OrderedWith.impl.Greater.type.27a = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.type.d58: type = fn_type @Optional.as.OrderedWith.impl.LessOrEquivalent, @Optional.as.OrderedWith.impl(%T.0ab) [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.ccc: %Optional.as.OrderedWith.impl.LessOrEquivalent.type.d58 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.type.dc2: type = fn_type @Optional.as.OrderedWith.impl.Less, @Optional.as.OrderedWith.impl(%T.0ab) [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.81e: %Optional.as.OrderedWith.impl.Less.type.dc2 = struct_value () [symbolic]
// CHECK:STDOUT:   %OrderedWith.impl_witness.f12: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.509, @Int.as.OrderedWith.impl.b00(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %facet_value.01e: %facet_type.2ab = facet_value %i32, (%OptionalStorage.impl_witness.bfa, %custom_witness.d60edf.2, %DestroyImpl.impl_witness.f89, %OrderedWith.impl_witness.f12) [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.562: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.eb6, @Optional.as.OrderedWith.impl(%facet_value.01e) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.c4b: %OrderedWith.type.08f = facet_value %Optional.47e, (%OrderedWith.impl_witness.562) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.ed6: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%Optional.47e, %OrderedWith.facet.c4b) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type.f0d: type = fn_type @OrderedWith.WithSelf.LessOrEquivalent, @OrderedWith.WithSelf(%Optional.47e, %OrderedWith.facet.c4b) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.4a5: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(%Optional.47e, %OrderedWith.facet.c4b) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type.d98: type = fn_type @OrderedWith.WithSelf.GreaterOrEquivalent, @OrderedWith.WithSelf(%Optional.47e, %OrderedWith.facet.c4b) [concrete]
// CHECK:STDOUT:   %.042: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.ed6, %OrderedWith.facet.c4b [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.type.0a3: type = fn_type @Optional.as.OrderedWith.impl.Less, @Optional.as.OrderedWith.impl(%facet_value.01e) [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.eac: %Optional.as.OrderedWith.impl.Less.type.0a3 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.type.edf: type = fn_type @Optional.as.OrderedWith.impl.LessOrEquivalent, @Optional.as.OrderedWith.impl(%facet_value.01e) [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.85f: %Optional.as.OrderedWith.impl.LessOrEquivalent.type.edf = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.type.73a: type = fn_type @Optional.as.OrderedWith.impl.Greater, @Optional.as.OrderedWith.impl(%facet_value.01e) [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.512: %Optional.as.OrderedWith.impl.Greater.type.73a = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.type.3bb: type = fn_type @Optional.as.OrderedWith.impl.GreaterOrEquivalent, @Optional.as.OrderedWith.impl(%facet_value.01e) [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.7d5: %Optional.as.OrderedWith.impl.GreaterOrEquivalent.type.3bb = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.specific_fn: <specific function> = specific_function %Optional.as.OrderedWith.impl.Less.eac, @Optional.as.OrderedWith.impl.Less(%facet_value.01e) [concrete]
// CHECK:STDOUT:   %IsLe.type: type = fn_type @IsLe [concrete]
// CHECK:STDOUT:   %IsLe: %IsLe.type = struct_value () [concrete]
// CHECK:STDOUT:   %.685: type = fn_type_with_self_type %OrderedWith.WithSelf.LessOrEquivalent.type.f0d, %OrderedWith.facet.c4b [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.specific_fn: <specific function> = specific_function %Optional.as.OrderedWith.impl.LessOrEquivalent.85f, @Optional.as.OrderedWith.impl.LessOrEquivalent(%facet_value.01e) [concrete]
// CHECK:STDOUT:   %IsGt.type: type = fn_type @IsGt [concrete]
// CHECK:STDOUT:   %IsGt: %IsGt.type = struct_value () [concrete]
// CHECK:STDOUT:   %.b4e: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.4a5, %OrderedWith.facet.c4b [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.specific_fn: <specific function> = specific_function %Optional.as.OrderedWith.impl.Greater.512, @Optional.as.OrderedWith.impl.Greater(%facet_value.01e) [concrete]
// CHECK:STDOUT:   %IsGe.type: type = fn_type @IsGe [concrete]
// CHECK:STDOUT:   %IsGe: %IsGe.type = struct_value () [concrete]
// CHECK:STDOUT:   %.107: type = fn_type_with_self_type %OrderedWith.WithSelf.GreaterOrEquivalent.type.d98, %OrderedWith.facet.c4b [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.specific_fn: <specific function> = specific_function %Optional.as.OrderedWith.impl.GreaterOrEquivalent.7d5, @Optional.as.OrderedWith.impl.GreaterOrEquivalent(%facet_value.01e) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .OrderedWith = %Core.OrderedWith
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.ee6: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.8c9 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f3c = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.eb6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.749) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.74f)]
// CHECK:STDOUT:   %Core.import_ref.331 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.7ea9 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.ed4 = impl_witness_table (%Core.import_ref.ee6, %Core.import_ref.8c9, %Core.import_ref.f3c, %Core.import_ref.eb6, %Core.import_ref.331, %Core.import_ref.7ea9), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.543: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.846) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.495)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.c18 = impl_witness_table (%Core.import_ref.543), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.19b8b = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.936 = impl_witness_table (%Core.import_ref.19b8b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.1ce: @Int.as.EqWith.impl.355.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.8fd) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.355.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.145)]
// CHECK:STDOUT:   %Core.import_ref.28e: @Int.as.EqWith.impl.355.%Int.as.EqWith.impl.NotEqual.type (%Int.as.EqWith.impl.NotEqual.type.3c8) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.355.%Int.as.EqWith.impl.NotEqual (constants.%Int.as.EqWith.impl.NotEqual.a9d)]
// CHECK:STDOUT:   %EqWith.impl_witness_table.b8e = impl_witness_table (%Core.import_ref.1ce, %Core.import_ref.28e), @Int.as.EqWith.impl.355 [concrete]
// CHECK:STDOUT:   %Core.import_ref.c42: @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal.type (%Optional.as.EqWith.impl.Equal.type.ed8) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.536)]
// CHECK:STDOUT:   %Core.import_ref.461: @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.NotEqual.type (%Optional.as.EqWith.impl.NotEqual.type.bb0) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.NotEqual (constants.%Optional.as.EqWith.impl.NotEqual.2cb)]
// CHECK:STDOUT:   %EqWith.impl_witness_table.cab = impl_witness_table (%Core.import_ref.c42, %Core.import_ref.461), @Optional.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Core.OrderedWith: %OrderedWith.type.ad8 = import_ref Core//prelude/operators/comparison, OrderedWith, loaded [concrete = constants.%OrderedWith.generic]
// CHECK:STDOUT:   %Core.import_ref.f2f: @Int.as.OrderedWith.impl.b00.%Int.as.OrderedWith.impl.Less.type (%Int.as.OrderedWith.impl.Less.type.a9e) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.b00.%Int.as.OrderedWith.impl.Less (constants.%Int.as.OrderedWith.impl.Less.925)]
// CHECK:STDOUT:   %Core.import_ref.ac5: @Int.as.OrderedWith.impl.b00.%Int.as.OrderedWith.impl.LessOrEquivalent.type (%Int.as.OrderedWith.impl.LessOrEquivalent.type.f13) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.b00.%Int.as.OrderedWith.impl.LessOrEquivalent (constants.%Int.as.OrderedWith.impl.LessOrEquivalent.e84)]
// CHECK:STDOUT:   %Core.import_ref.816a: @Int.as.OrderedWith.impl.b00.%Int.as.OrderedWith.impl.Greater.type (%Int.as.OrderedWith.impl.Greater.type.b8c) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.b00.%Int.as.OrderedWith.impl.Greater (constants.%Int.as.OrderedWith.impl.Greater.ce6)]
// CHECK:STDOUT:   %Core.import_ref.345: @Int.as.OrderedWith.impl.b00.%Int.as.OrderedWith.impl.GreaterOrEquivalent.type (%Int.as.OrderedWith.impl.GreaterOrEquivalent.type.f59) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.b00.%Int.as.OrderedWith.impl.GreaterOrEquivalent (constants.%Int.as.OrderedWith.impl.GreaterOrEquivalent.2af)]
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.509 = impl_witness_table (%Core.import_ref.f2f, %Core.import_ref.ac5, %Core.import_ref.816a, %Core.import_ref.345), @Int.as.OrderedWith.impl.b00 [concrete]
// CHECK:STDOUT:   %Core.import_ref.a30: @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Less.type (%Optional.as.OrderedWith.impl.Less.type.dc2) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Less (constants.%Optional.as.OrderedWith.impl.Less.81e)]
// CHECK:STDOUT:   %Core.import_ref.a44: @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.LessOrEquivalent.type (%Optional.as.OrderedWith.impl.LessOrEquivalent.type.d58) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.LessOrEquivalent (constants.%Optional.as.OrderedWith.impl.LessOrEquivalent.ccc)]
// CHECK:STDOUT:   %Core.import_ref.112: @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Greater.type (%Optional.as.OrderedWith.impl.Greater.type.27a) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Greater (constants.%Optional.as.OrderedWith.impl.Greater.f49)]
// CHECK:STDOUT:   %Core.import_ref.1bc: @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.GreaterOrEquivalent.type (%Optional.as.OrderedWith.impl.GreaterOrEquivalent.type.ef9) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.GreaterOrEquivalent (constants.%Optional.as.OrderedWith.impl.GreaterOrEquivalent.c36)]
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.eb6 = impl_witness_table (%Core.import_ref.a30, %Core.import_ref.a44, %Core.import_ref.112, %Core.import_ref.1bc), @Optional.as.OrderedWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %IsEq.decl: %IsEq.type = fn_decl @IsEq [concrete = constants.%IsEq] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.270 = value_param_pattern [concrete = constants.%a.param_patt.f8a]
// CHECK:STDOUT:     %a.patt: %pattern_type.270 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.b4b]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.270 = value_param_pattern [concrete = constants.%b.param_patt.053]
// CHECK:STDOUT:     %b.patt: %pattern_type.270 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.8a2]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc5_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc5_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc5_58.2: Core.Form = init_form %.loc5_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.47e = value_param call_param0
// CHECK:STDOUT:     %.loc5_29.1: type = splice_block %Optional.loc5_29 [concrete = constants.%Optional.47e] {
// CHECK:STDOUT:       %Core.ref.loc5_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc5_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc5_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc5_29: %OptionalStorage.type = facet_value %i32.loc5_26, (constants.%OptionalStorage.impl_witness.bfa) [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %.loc5_29.2: %OptionalStorage.type = converted %i32.loc5_26, %OptionalStorage.facet.loc5_29 [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %Optional.loc5_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.47e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.47e = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.47e = value_param call_param1
// CHECK:STDOUT:     %.loc5_52.1: type = splice_block %Optional.loc5_52 [concrete = constants.%Optional.47e] {
// CHECK:STDOUT:       %Core.ref.loc5_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc5_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc5_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc5_52: %OptionalStorage.type = facet_value %i32.loc5_49, (constants.%OptionalStorage.impl_witness.bfa) [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %.loc5_52.2: %OptionalStorage.type = converted %i32.loc5_49, %OptionalStorage.facet.loc5_52 [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %Optional.loc5_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.47e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.47e = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsNe.decl: %IsNe.type = fn_decl @IsNe [concrete = constants.%IsNe] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.270 = value_param_pattern [concrete = constants.%a.param_patt.f8a]
// CHECK:STDOUT:     %a.patt: %pattern_type.270 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.b4b]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.270 = value_param_pattern [concrete = constants.%b.param_patt.053]
// CHECK:STDOUT:     %b.patt: %pattern_type.270 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.8a2]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc6_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc6_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc6_58.2: Core.Form = init_form %.loc6_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.47e = value_param call_param0
// CHECK:STDOUT:     %.loc6_29.1: type = splice_block %Optional.loc6_29 [concrete = constants.%Optional.47e] {
// CHECK:STDOUT:       %Core.ref.loc6_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc6_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc6_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc6_29: %OptionalStorage.type = facet_value %i32.loc6_26, (constants.%OptionalStorage.impl_witness.bfa) [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %.loc6_29.2: %OptionalStorage.type = converted %i32.loc6_26, %OptionalStorage.facet.loc6_29 [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %Optional.loc6_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.47e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.47e = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.47e = value_param call_param1
// CHECK:STDOUT:     %.loc6_52.1: type = splice_block %Optional.loc6_52 [concrete = constants.%Optional.47e] {
// CHECK:STDOUT:       %Core.ref.loc6_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc6_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc6_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc6_52: %OptionalStorage.type = facet_value %i32.loc6_49, (constants.%OptionalStorage.impl_witness.bfa) [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %.loc6_52.2: %OptionalStorage.type = converted %i32.loc6_49, %OptionalStorage.facet.loc6_52 [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %Optional.loc6_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.47e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.47e = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsLt.decl: %IsLt.type = fn_decl @IsLt [concrete = constants.%IsLt] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.270 = value_param_pattern [concrete = constants.%a.param_patt.f8a]
// CHECK:STDOUT:     %a.patt: %pattern_type.270 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.b4b]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.270 = value_param_pattern [concrete = constants.%b.param_patt.053]
// CHECK:STDOUT:     %b.patt: %pattern_type.270 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.8a2]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc7_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc7_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc7_58.2: Core.Form = init_form %.loc7_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.47e = value_param call_param0
// CHECK:STDOUT:     %.loc7_29.1: type = splice_block %Optional.loc7_29 [concrete = constants.%Optional.47e] {
// CHECK:STDOUT:       %Core.ref.loc7_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc7_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc7_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc7_29: %OptionalStorage.type = facet_value %i32.loc7_26, (constants.%OptionalStorage.impl_witness.bfa) [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %.loc7_29.2: %OptionalStorage.type = converted %i32.loc7_26, %OptionalStorage.facet.loc7_29 [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %Optional.loc7_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.47e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.47e = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.47e = value_param call_param1
// CHECK:STDOUT:     %.loc7_52.1: type = splice_block %Optional.loc7_52 [concrete = constants.%Optional.47e] {
// CHECK:STDOUT:       %Core.ref.loc7_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc7_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc7_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc7_52: %OptionalStorage.type = facet_value %i32.loc7_49, (constants.%OptionalStorage.impl_witness.bfa) [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %.loc7_52.2: %OptionalStorage.type = converted %i32.loc7_49, %OptionalStorage.facet.loc7_52 [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %Optional.loc7_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.47e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.47e = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsLe.decl: %IsLe.type = fn_decl @IsLe [concrete = constants.%IsLe] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.270 = value_param_pattern [concrete = constants.%a.param_patt.f8a]
// CHECK:STDOUT:     %a.patt: %pattern_type.270 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.b4b]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.270 = value_param_pattern [concrete = constants.%b.param_patt.053]
// CHECK:STDOUT:     %b.patt: %pattern_type.270 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.8a2]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc8_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc8_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc8_58.2: Core.Form = init_form %.loc8_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.47e = value_param call_param0
// CHECK:STDOUT:     %.loc8_29.1: type = splice_block %Optional.loc8_29 [concrete = constants.%Optional.47e] {
// CHECK:STDOUT:       %Core.ref.loc8_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc8_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc8_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc8_29: %OptionalStorage.type = facet_value %i32.loc8_26, (constants.%OptionalStorage.impl_witness.bfa) [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %.loc8_29.2: %OptionalStorage.type = converted %i32.loc8_26, %OptionalStorage.facet.loc8_29 [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %Optional.loc8_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.47e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.47e = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.47e = value_param call_param1
// CHECK:STDOUT:     %.loc8_52.1: type = splice_block %Optional.loc8_52 [concrete = constants.%Optional.47e] {
// CHECK:STDOUT:       %Core.ref.loc8_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc8_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc8_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc8_52: %OptionalStorage.type = facet_value %i32.loc8_49, (constants.%OptionalStorage.impl_witness.bfa) [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %.loc8_52.2: %OptionalStorage.type = converted %i32.loc8_49, %OptionalStorage.facet.loc8_52 [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %Optional.loc8_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.47e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.47e = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsGt.decl: %IsGt.type = fn_decl @IsGt [concrete = constants.%IsGt] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.270 = value_param_pattern [concrete = constants.%a.param_patt.f8a]
// CHECK:STDOUT:     %a.patt: %pattern_type.270 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.b4b]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.270 = value_param_pattern [concrete = constants.%b.param_patt.053]
// CHECK:STDOUT:     %b.patt: %pattern_type.270 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.8a2]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc9_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc9_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc9_58.2: Core.Form = init_form %.loc9_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.47e = value_param call_param0
// CHECK:STDOUT:     %.loc9_29.1: type = splice_block %Optional.loc9_29 [concrete = constants.%Optional.47e] {
// CHECK:STDOUT:       %Core.ref.loc9_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc9_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc9_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc9_29: %OptionalStorage.type = facet_value %i32.loc9_26, (constants.%OptionalStorage.impl_witness.bfa) [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %.loc9_29.2: %OptionalStorage.type = converted %i32.loc9_26, %OptionalStorage.facet.loc9_29 [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %Optional.loc9_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.47e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.47e = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.47e = value_param call_param1
// CHECK:STDOUT:     %.loc9_52.1: type = splice_block %Optional.loc9_52 [concrete = constants.%Optional.47e] {
// CHECK:STDOUT:       %Core.ref.loc9_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc9_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc9_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc9_52: %OptionalStorage.type = facet_value %i32.loc9_49, (constants.%OptionalStorage.impl_witness.bfa) [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %.loc9_52.2: %OptionalStorage.type = converted %i32.loc9_49, %OptionalStorage.facet.loc9_52 [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %Optional.loc9_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.47e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.47e = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsGe.decl: %IsGe.type = fn_decl @IsGe [concrete = constants.%IsGe] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.270 = value_param_pattern [concrete = constants.%a.param_patt.f8a]
// CHECK:STDOUT:     %a.patt: %pattern_type.270 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.b4b]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.270 = value_param_pattern [concrete = constants.%b.param_patt.053]
// CHECK:STDOUT:     %b.patt: %pattern_type.270 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.8a2]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc10_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc10_58.2: Core.Form = init_form %.loc10_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.47e = value_param call_param0
// CHECK:STDOUT:     %.loc10_29.1: type = splice_block %Optional.loc10_29 [concrete = constants.%Optional.47e] {
// CHECK:STDOUT:       %Core.ref.loc10_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc10_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc10_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc10_29: %OptionalStorage.type = facet_value %i32.loc10_26, (constants.%OptionalStorage.impl_witness.bfa) [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %.loc10_29.2: %OptionalStorage.type = converted %i32.loc10_26, %OptionalStorage.facet.loc10_29 [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %Optional.loc10_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.47e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.47e = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.47e = value_param call_param1
// CHECK:STDOUT:     %.loc10_52.1: type = splice_block %Optional.loc10_52 [concrete = constants.%Optional.47e] {
// CHECK:STDOUT:       %Core.ref.loc10_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc10_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc10_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc10_52: %OptionalStorage.type = facet_value %i32.loc10_49, (constants.%OptionalStorage.impl_witness.bfa) [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %.loc10_52.2: %OptionalStorage.type = converted %i32.loc10_49, %OptionalStorage.facet.loc10_52 [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %Optional.loc10_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.47e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.47e = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_29.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_29.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsEq(%a.param: %Optional.47e, %b.param: %Optional.47e) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.47e = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.47e = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.7c7 = impl_witness_access constants.%EqWith.impl_witness.b75, element0 [concrete = constants.%Optional.as.EqWith.impl.Equal.b09]
// CHECK:STDOUT:   %bound_method.loc5_74.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.EqWith.impl.Equal(constants.%facet_value.9db) [concrete = constants.%Optional.as.EqWith.impl.Equal.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc5_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsNe(%a.param: %Optional.47e, %b.param: %Optional.47e) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.47e = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.47e = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1: %.98d = impl_witness_access constants.%EqWith.impl_witness.b75, element1 [concrete = constants.%Optional.as.EqWith.impl.NotEqual.34a]
// CHECK:STDOUT:   %bound_method.loc6_74.1: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem1, @Optional.as.EqWith.impl.NotEqual(constants.%facet_value.9db) [concrete = constants.%Optional.as.EqWith.impl.NotEqual.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.call: init bool = call %bound_method.loc6_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.EqWith.impl.NotEqual.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsLt(%a.param: %Optional.47e, %b.param: %Optional.47e) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.47e = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.47e = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.042 = impl_witness_access constants.%OrderedWith.impl_witness.562, element0 [concrete = constants.%Optional.as.OrderedWith.impl.Less.eac]
// CHECK:STDOUT:   %bound_method.loc7_74.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.OrderedWith.impl.Less(constants.%facet_value.01e) [concrete = constants.%Optional.as.OrderedWith.impl.Less.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.call: init bool = call %bound_method.loc7_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.OrderedWith.impl.Less.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsLe(%a.param: %Optional.47e, %b.param: %Optional.47e) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.47e = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.47e = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1: %.685 = impl_witness_access constants.%OrderedWith.impl_witness.562, element1 [concrete = constants.%Optional.as.OrderedWith.impl.LessOrEquivalent.85f]
// CHECK:STDOUT:   %bound_method.loc8_74.1: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem1, @Optional.as.OrderedWith.impl.LessOrEquivalent(constants.%facet_value.01e) [concrete = constants.%Optional.as.OrderedWith.impl.LessOrEquivalent.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.call: init bool = call %bound_method.loc8_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.OrderedWith.impl.LessOrEquivalent.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsGt(%a.param: %Optional.47e, %b.param: %Optional.47e) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.47e = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.47e = name_ref b, %b
// CHECK:STDOUT:   %impl.elem2: %.b4e = impl_witness_access constants.%OrderedWith.impl_witness.562, element2 [concrete = constants.%Optional.as.OrderedWith.impl.Greater.512]
// CHECK:STDOUT:   %bound_method.loc9_74.1: <bound method> = bound_method %a.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem2, @Optional.as.OrderedWith.impl.Greater(constants.%facet_value.01e) [concrete = constants.%Optional.as.OrderedWith.impl.Greater.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.call: init bool = call %bound_method.loc9_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.OrderedWith.impl.Greater.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsGe(%a.param: %Optional.47e, %b.param: %Optional.47e) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.47e = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.47e = name_ref b, %b
// CHECK:STDOUT:   %impl.elem3: %.107 = impl_witness_access constants.%OrderedWith.impl_witness.562, element3 [concrete = constants.%Optional.as.OrderedWith.impl.GreaterOrEquivalent.7d5]
// CHECK:STDOUT:   %bound_method.loc10_74.1: <bound method> = bound_method %a.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem3, @Optional.as.OrderedWith.impl.GreaterOrEquivalent(constants.%facet_value.01e) [concrete = constants.%Optional.as.OrderedWith.impl.GreaterOrEquivalent.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.call: init bool = call %bound_method.loc10_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.OrderedWith.impl.GreaterOrEquivalent.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic.carbon = $generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Eq.type: type = facet_type <@Eq> [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %EqWith.type.c96: type = facet_type <@EqWith, @EqWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.98a: %EqWith.type.c96 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.92e: type = assoc_entity_type @EqWith, @EqWith(%Other) [symbolic]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %assoc0.c85: %EqWith.assoc_type.92e = assoc_entity element0, imports.%Core.Equal.23a [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.720: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Other, %Self.98a) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.61e: %EqWith.WithSelf.Equal.type.720 = struct_value () [symbolic]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %BitAndWith.type.a06: type = generic_interface_type @BitAndWith [concrete]
// CHECK:STDOUT:   %BitAndWith.generic: %BitAndWith.type.a06 = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndWith.type.968: type = facet_type <@BitAndWith, @BitAndWith(type)> [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness: <witness> = impl_witness imports.%BitAndWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %BitAndWith.facet: %BitAndWith.type.968 = facet_value type, (%BitAndWith.impl_witness) [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.cc7: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(type, %BitAndWith.facet) [concrete]
// CHECK:STDOUT:   %.b2b: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.cc7, %BitAndWith.facet [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.type: type = fn_type @type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op: %type.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound.839: <bound method> = bound_method %Eq.type, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type.2d2: type = facet_type <@Copy & @Eq> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound.f80: <bound method> = bound_method %facet_type.2d2, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type.3ac: type = facet_type <@Copy & @Eq & @Destroy> [concrete]
// CHECK:STDOUT:   %pattern_type.94d: type = pattern_type %facet_type.3ac [concrete]
// CHECK:STDOUT:   %T.patt.441: %pattern_type.94d = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.995: %facet_type.3ac = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.749: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.74f: %T.as_type.as.OptionalStorage.impl.Has.type.749 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.a27: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%DestroyImpl.lookup_impl_witness.2b4, %SubobjectDestroy.lookup_impl_witness.327) [symbolic]
// CHECK:STDOUT:   %T.as_type.3cd: type = facet_access_type %T.995 [symbolic]
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness.c58: <witness> = lookup_impl_witness %T.995, @OptionalStorage [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.846: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.495: %T.as_type.as.DestroyImpl.impl.Op.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.6ab: <witness> = lookup_impl_witness %T.995, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.82d: <witness> = lookup_impl_witness %T.995, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %OptionalStorage.facet.f88: %OptionalStorage.type = facet_value %T.as_type.3cd, (%OptionalStorage.lookup_impl_witness.c58) [symbolic]
// CHECK:STDOUT:   %Optional.07e: type = class_type @Optional, @Optional(%OptionalStorage.facet.f88) [symbolic]
// CHECK:STDOUT:   %pattern_type.3f5: type = pattern_type %Optional.07e [symbolic]
// CHECK:STDOUT:   %a.param_patt.5c5: %pattern_type.3f5 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.132: %pattern_type.3f5 = wrapper_binding_pattern a, %a.param_patt.5c5 [symbolic]
// CHECK:STDOUT:   %b.param_patt.10a: %pattern_type.3f5 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.d73: %pattern_type.3f5 = wrapper_binding_pattern b, %b.param_patt.10a [symbolic]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Same.type: type = fn_type @Same [concrete]
// CHECK:STDOUT:   %Same: %Same.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.e17: <witness> = require_complete_type %Optional.07e [symbolic]
// CHECK:STDOUT:   %EqWith.type.1a5: type = facet_type <@EqWith, @EqWith(%Optional.07e)> [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.df0: type = assoc_entity_type @EqWith, @EqWith(%Optional.07e) [symbolic]
// CHECK:STDOUT:   %assoc0.b61: %EqWith.assoc_type.df0 = assoc_entity element0, imports.%Core.Equal.23a [symbolic]
// CHECK:STDOUT:   %require_complete.cd5: <witness> = require_complete_type %EqWith.type.1a5 [symbolic]
// CHECK:STDOUT:   %facet_type.585: type = facet_type <@OptionalStorage & @Eq & @Destroy> [concrete]
// CHECK:STDOUT:   %T.809: %facet_type.585 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.79e: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%T.809) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.aaa: %Optional.as.EqWith.impl.Equal.type.79e = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness.557: <witness> = lookup_impl_witness %T.995, @EqWith, @EqWith(%T.as_type.3cd) [symbolic]
// CHECK:STDOUT:   %facet_value.21d: %facet_type.585 = facet_value %T.as_type.3cd, (%EqWith.lookup_impl_witness.557, %DestroyImpl.lookup_impl_witness.6ab, %SubobjectDestroy.lookup_impl_witness.82d, %OptionalStorage.lookup_impl_witness.c58) [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.dc3: <witness> = impl_witness imports.%EqWith.impl_witness_table.cab, @Optional.as.EqWith.impl(%facet_value.21d) [symbolic]
// CHECK:STDOUT:   %EqWith.facet.a6a: %EqWith.type.1a5 = facet_value %Optional.07e, (%EqWith.impl_witness.dc3) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.d64: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.07e, %EqWith.facet.a6a) [symbolic]
// CHECK:STDOUT:   %.4d4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.d64, %EqWith.facet.a6a [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.fee: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value.21d) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.327: %Optional.as.EqWith.impl.Equal.type.fee = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn.001: <specific function> = specific_function %Optional.as.EqWith.impl.Equal.327, @Optional.as.EqWith.impl.Equal(%facet_value.21d) [symbolic]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.2f8: <witness> = impl_witness imports.%Copy.impl_witness_table.936, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_32.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.0d5: %SubobjectDestroy.type = facet_value %i64, (%custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1f9: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.0d5) [concrete]
// CHECK:STDOUT:   %facet_value.8a3: %facet_type.130 = facet_value %i64, (%Copy.impl_witness.2f8, %DestroyImpl.impl_witness.1f9, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.a89: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.8a3) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.fd5: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.ed4, @T.as_type.as.OptionalStorage.impl(%facet_value.8a3) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.d9d: %OptionalStorage.type = facet_value %i64, (%OptionalStorage.impl_witness.fd5) [concrete]
// CHECK:STDOUT:   %Optional.5c1: type = class_type @Optional, @Optional(%OptionalStorage.facet.d9d) [concrete]
// CHECK:STDOUT:   %pattern_type.f5e: type = pattern_type %Optional.5c1 [concrete]
// CHECK:STDOUT:   %a.param_patt.82c: %pattern_type.f5e = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.d95: %pattern_type.f5e = wrapper_binding_pattern a, %a.param_patt.82c [concrete]
// CHECK:STDOUT:   %UseSame.type: type = fn_type @UseSame [concrete]
// CHECK:STDOUT:   %UseSame: %UseSame.type = struct_value () [concrete]
// CHECK:STDOUT:   %complete_type.23c: <witness> = complete_type_witness %DefaultOptionalStorage.a89 [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.8fd: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.355(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.145: %Int.as.EqWith.impl.Equal.type.8fd = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.75c: <witness> = impl_witness imports.%EqWith.impl_witness_table.b8e, @Int.as.EqWith.impl.355(%int_64, %int_64) [concrete]
// CHECK:STDOUT:   %facet_value.9d5: %facet_type.3ac = facet_value %i64, (%EqWith.impl_witness.75c, %Copy.impl_witness.2f8, %DestroyImpl.impl_witness.1f9, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %b.param_patt.932: %pattern_type.f5e = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.471: %pattern_type.f5e = wrapper_binding_pattern b, %b.param_patt.932 [concrete]
// CHECK:STDOUT:   %Same.specific_fn: <specific function> = specific_function %Same, @Same(%facet_value.9d5) [concrete]
// CHECK:STDOUT:   %EqWith.type.f0a: type = facet_type <@EqWith, @EqWith(%Optional.5c1)> [concrete]
// CHECK:STDOUT:   %EqWith.assoc_type.0f8: type = assoc_entity_type @EqWith, @EqWith(%Optional.5c1) [concrete]
// CHECK:STDOUT:   %assoc0.518: %EqWith.assoc_type.0f8 = assoc_entity element0, imports.%Core.Equal.23a [concrete]
// CHECK:STDOUT:   %complete_type.008: <witness> = complete_type_witness %EqWith.type.f0a [concrete]
// CHECK:STDOUT:   %facet_value.926: %facet_type.585 = facet_value %i64, (%EqWith.impl_witness.75c, %DestroyImpl.impl_witness.1f9, %custom_witness.d60edf.3, %OptionalStorage.impl_witness.fd5) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.e89: <witness> = impl_witness imports.%EqWith.impl_witness_table.cab, @Optional.as.EqWith.impl(%facet_value.926) [concrete]
// CHECK:STDOUT:   %EqWith.facet.f6c: %EqWith.type.f0a = facet_value %Optional.5c1, (%EqWith.impl_witness.e89) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.3f5: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.5c1, %EqWith.facet.f6c) [concrete]
// CHECK:STDOUT:   %.53c: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.3f5, %EqWith.facet.f6c [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.35a: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value.926) [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.4d1: %Optional.as.EqWith.impl.Equal.type.35a = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn.9d7: <specific function> = specific_function %Optional.as.EqWith.impl.Equal.4d1, @Optional.as.EqWith.impl.Equal(%facet_value.926) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Eq = %Core.Eq
// CHECK:STDOUT:     .Copy = %Core.Copy.e5d
// CHECK:STDOUT:     .BitAndWith = %Core.BitAndWith
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Eq: type = import_ref Core//prelude/operators/comparison, Eq, loaded [concrete = constants.%Eq.type]
// CHECK:STDOUT:   %Core.import_ref.e3c: @EqWith.WithSelf.%EqWith.assoc_type (%EqWith.assoc_type.92e) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%assoc0 (constants.%assoc0.c85)]
// CHECK:STDOUT:   %Core.Equal.23a: @EqWith.WithSelf.%EqWith.WithSelf.Equal.type (%EqWith.WithSelf.Equal.type.720) = import_ref Core//prelude/operators/comparison, Equal, loaded [symbolic = @EqWith.WithSelf.%EqWith.WithSelf.Equal (constants.%EqWith.WithSelf.Equal.61e)]
// CHECK:STDOUT:   %Core.Copy.e5d: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.BitAndWith: %BitAndWith.type.a06 = import_ref Core//prelude/operators/bitwise, BitAndWith, loaded [concrete = constants.%BitAndWith.generic]
// CHECK:STDOUT:   %Core.import_ref.992 = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.ed7: %type.as.BitAndWith.impl.Op.type = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table = impl_witness_table (%Core.import_ref.992, %Core.import_ref.ed7), @type.as.BitAndWith.impl [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.ee6: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.a27)]
// CHECK:STDOUT:   %Core.import_ref.8c9 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f3c = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.eb6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.749) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.74f)]
// CHECK:STDOUT:   %Core.import_ref.331 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.7ea = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.ed4 = impl_witness_table (%Core.import_ref.ee6, %Core.import_ref.8c9, %Core.import_ref.f3c, %Core.import_ref.eb6, %Core.import_ref.331, %Core.import_ref.7ea), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.543: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.846) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.495)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.c18 = impl_witness_table (%Core.import_ref.543), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.6b8: @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal.type (%Optional.as.EqWith.impl.Equal.type.79e) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.aaa)]
// CHECK:STDOUT:   %Core.import_ref.df1 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.cab = impl_witness_table (%Core.import_ref.6b8, %Core.import_ref.df1), @Optional.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.import_ref.19b8b = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.936 = impl_witness_table (%Core.import_ref.19b8b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.1ce: @Int.as.EqWith.impl.355.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.8fd) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.355.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.145)]
// CHECK:STDOUT:   %Core.import_ref.f57 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.b8e = impl_witness_table (%Core.import_ref.1ce, %Core.import_ref.f57), @Int.as.EqWith.impl.355 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Same.decl: %Same.type = fn_decl @Same [concrete = constants.%Same] {
// CHECK:STDOUT:     %T.patt.loc5_10.1: %pattern_type.94d = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_10.2 (constants.%T.patt.441)]
// CHECK:STDOUT:     %a.param_patt.loc5_49.1: @Same.%pattern_type (%pattern_type.3f5) = value_param_pattern [symbolic = %a.param_patt.loc5_49.2 (constants.%a.param_patt.5c5)]
// CHECK:STDOUT:     %a.patt.loc5_49.1: @Same.%pattern_type (%pattern_type.3f5) = wrapper_binding_pattern a, %a.param_patt.loc5_49.1 [symbolic = %a.patt.loc5_49.2 (constants.%a.patt.132)]
// CHECK:STDOUT:     %b.param_patt.loc6_49.1: @Same.%pattern_type (%pattern_type.3f5) = value_param_pattern [symbolic = %b.param_patt.loc6_49.2 (constants.%b.param_patt.10a)]
// CHECK:STDOUT:     %b.patt.loc6_49.1: @Same.%pattern_type (%pattern_type.3f5) = wrapper_binding_pattern b, %b.param_patt.loc6_49.1 [symbolic = %b.patt.loc6_49.2 (constants.%b.patt.d73)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc6_72.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc6_72.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc6_72.2: Core.Form = init_form %.loc6_72.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %.loc5_32.1: type = splice_block %.loc5_32.3 [concrete = constants.%facet_type.3ac] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref.loc5_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Eq.ref: type = name_ref Eq, imports.%Core.Eq [concrete = constants.%Eq.type]
// CHECK:STDOUT:       %Core.ref.loc5_22: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy.e5d [concrete = constants.%Copy.type]
// CHECK:STDOUT:       %impl.elem1.loc5_20: %.b2b = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method.loc5_20: <bound method> = bound_method %Eq.ref, %impl.elem1.loc5_20 [concrete = constants.%type.as.BitAndWith.impl.Op.bound.839]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call.loc5_20: init type = call %bound_method.loc5_20(%Eq.ref, %Copy.ref) [concrete = constants.%facet_type.2d2]
// CHECK:STDOUT:       %Core.ref.loc5_34: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Destroy.ref: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:       %impl.elem1.loc5_32: %.b2b = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method.loc5_32: <bound method> = bound_method %type.as.BitAndWith.impl.Op.call.loc5_20, %impl.elem1.loc5_32 [concrete = constants.%type.as.BitAndWith.impl.Op.bound.f80]
// CHECK:STDOUT:       %.loc5_20.1: type = value_of_initializer %type.as.BitAndWith.impl.Op.call.loc5_20 [concrete = constants.%facet_type.2d2]
// CHECK:STDOUT:       %.loc5_20.2: type = converted %type.as.BitAndWith.impl.Op.call.loc5_20, %.loc5_20.1 [concrete = constants.%facet_type.2d2]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call.loc5_32: init type = call %bound_method.loc5_32(%.loc5_20.2, %Destroy.ref) [concrete = constants.%facet_type.3ac]
// CHECK:STDOUT:       %.loc5_32.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call.loc5_32 [concrete = constants.%facet_type.3ac]
// CHECK:STDOUT:       %.loc5_32.3: type = converted %type.as.BitAndWith.impl.Op.call.loc5_32, %.loc5_32.2 [concrete = constants.%facet_type.3ac]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc5_10.2: %facet_type.3ac = symbolic_binding T, 0 [symbolic = %T.loc5_10.1 (constants.%T.995)]
// CHECK:STDOUT:     %a.param: @Same.%Optional.loc5_66.1 (%Optional.07e) = value_param call_param0
// CHECK:STDOUT:     %.loc5_66.1: type = splice_block %Optional.loc5_66.2 [symbolic = %Optional.loc5_66.1 (constants.%Optional.07e)] {
// CHECK:STDOUT:       %Core.ref.loc5_51: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc5: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %T.ref.loc5: %facet_type.3ac = name_ref T, %T.loc5_10.2 [symbolic = %T.loc5_10.1 (constants.%T.995)]
// CHECK:STDOUT:       %T.as_type.loc5_66.2: type = facet_access_type %T.ref.loc5 [symbolic = %T.as_type.loc5_66.1 (constants.%T.as_type.3cd)]
// CHECK:STDOUT:       %OptionalStorage.facet.loc5_66.2: %OptionalStorage.type = facet_value %T.as_type.loc5_66.2, (constants.%OptionalStorage.lookup_impl_witness.c58) [symbolic = %OptionalStorage.facet.loc5_66.1 (constants.%OptionalStorage.facet.f88)]
// CHECK:STDOUT:       %.loc5_66.2: %OptionalStorage.type = converted %T.ref.loc5, %OptionalStorage.facet.loc5_66.2 [symbolic = %OptionalStorage.facet.loc5_66.1 (constants.%OptionalStorage.facet.f88)]
// CHECK:STDOUT:       %Optional.loc5_66.2: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.f88) [symbolic = %Optional.loc5_66.1 (constants.%Optional.07e)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: @Same.%Optional.loc5_66.1 (%Optional.07e) = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: @Same.%Optional.loc5_66.1 (%Optional.07e) = value_param call_param1
// CHECK:STDOUT:     %.loc6_66.1: type = splice_block %Optional.loc6 [symbolic = %Optional.loc5_66.1 (constants.%Optional.07e)] {
// CHECK:STDOUT:       %Core.ref.loc6: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc6: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %T.ref.loc6: %facet_type.3ac = name_ref T, %T.loc5_10.2 [symbolic = %T.loc5_10.1 (constants.%T.995)]
// CHECK:STDOUT:       %T.as_type.loc6: type = facet_access_type %T.ref.loc6 [symbolic = %T.as_type.loc5_66.1 (constants.%T.as_type.3cd)]
// CHECK:STDOUT:       %OptionalStorage.facet.loc6: %OptionalStorage.type = facet_value %T.as_type.loc6, (constants.%OptionalStorage.lookup_impl_witness.c58) [symbolic = %OptionalStorage.facet.loc5_66.1 (constants.%OptionalStorage.facet.f88)]
// CHECK:STDOUT:       %.loc6_66.2: %OptionalStorage.type = converted %T.ref.loc6, %OptionalStorage.facet.loc6 [symbolic = %OptionalStorage.facet.loc5_66.1 (constants.%OptionalStorage.facet.f88)]
// CHECK:STDOUT:       %Optional.loc6: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.f88) [symbolic = %Optional.loc5_66.1 (constants.%Optional.07e)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: @Same.%Optional.loc5_66.1 (%Optional.07e) = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %UseSame.decl: %UseSame.type = fn_decl @UseSame [concrete = constants.%UseSame] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.f5e = value_param_pattern [concrete = constants.%a.param_patt.82c]
// CHECK:STDOUT:     %a.patt: %pattern_type.f5e = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.d95]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc10_38.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_38.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc10_38.2: Core.Form = init_form %.loc10_38.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.5c1 = value_param call_param0
// CHECK:STDOUT:     %.loc10_32.1: type = splice_block %Optional [concrete = constants.%Optional.5c1] {
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %OptionalStorage.facet: %OptionalStorage.type = facet_value %i64, (constants.%OptionalStorage.impl_witness.fd5) [concrete = constants.%OptionalStorage.facet.d9d]
// CHECK:STDOUT:       %.loc10_32.2: %OptionalStorage.type = converted %i64, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.d9d]
// CHECK:STDOUT:       %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.d9d) [concrete = constants.%Optional.5c1]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.5c1 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param1
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Same(%T.loc5_10.2: %facet_type.3ac) {
// CHECK:STDOUT:   %T.patt.loc5_10.2: %pattern_type.94d = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_10.2 (constants.%T.patt.441)]
// CHECK:STDOUT:   %T.loc5_10.1: %facet_type.3ac = symbolic_binding T, 0 [symbolic = %T.loc5_10.1 (constants.%T.995)]
// CHECK:STDOUT:   %T.as_type.loc5_66.1: type = facet_access_type %T.loc5_10.1 [symbolic = %T.as_type.loc5_66.1 (constants.%T.as_type.3cd)]
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_10.1, @OptionalStorage [symbolic = %OptionalStorage.lookup_impl_witness (constants.%OptionalStorage.lookup_impl_witness.c58)]
// CHECK:STDOUT:   %OptionalStorage.facet.loc5_66.1: %OptionalStorage.type = facet_value %T.as_type.loc5_66.1, (%OptionalStorage.lookup_impl_witness) [symbolic = %OptionalStorage.facet.loc5_66.1 (constants.%OptionalStorage.facet.f88)]
// CHECK:STDOUT:   %Optional.loc5_66.1: type = class_type @Optional, @Optional(%OptionalStorage.facet.loc5_66.1) [symbolic = %Optional.loc5_66.1 (constants.%Optional.07e)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Optional.loc5_66.1 [symbolic = %pattern_type (constants.%pattern_type.3f5)]
// CHECK:STDOUT:   %a.param_patt.loc5_49.2: @Same.%pattern_type (%pattern_type.3f5) = value_param_pattern [symbolic = %a.param_patt.loc5_49.2 (constants.%a.param_patt.5c5)]
// CHECK:STDOUT:   %a.patt.loc5_49.2: @Same.%pattern_type (%pattern_type.3f5) = wrapper_binding_pattern a, %a.param_patt.loc5_49.2 [symbolic = %a.patt.loc5_49.2 (constants.%a.patt.132)]
// CHECK:STDOUT:   %b.param_patt.loc6_49.2: @Same.%pattern_type (%pattern_type.3f5) = value_param_pattern [symbolic = %b.param_patt.loc6_49.2 (constants.%b.param_patt.10a)]
// CHECK:STDOUT:   %b.patt.loc6_49.2: @Same.%pattern_type (%pattern_type.3f5) = wrapper_binding_pattern b, %b.param_patt.loc6_49.2 [symbolic = %b.patt.loc6_49.2 (constants.%b.patt.d73)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5: <witness> = require_complete_type %Optional.loc5_66.1 [symbolic = %require_complete.loc5 (constants.%require_complete.e17)]
// CHECK:STDOUT:   %EqWith.type.loc7_12.2: type = facet_type <@EqWith, @EqWith(%Optional.loc5_66.1)> [symbolic = %EqWith.type.loc7_12.2 (constants.%EqWith.type.1a5)]
// CHECK:STDOUT:   %require_complete.loc7: <witness> = require_complete_type %EqWith.type.loc7_12.2 [symbolic = %require_complete.loc7 (constants.%require_complete.cd5)]
// CHECK:STDOUT:   %EqWith.assoc_type: type = assoc_entity_type @EqWith, @EqWith(%Optional.loc5_66.1) [symbolic = %EqWith.assoc_type (constants.%EqWith.assoc_type.df0)]
// CHECK:STDOUT:   %assoc0: @Same.%EqWith.assoc_type (%EqWith.assoc_type.df0) = assoc_entity element0, imports.%Core.Equal.23a [symbolic = %assoc0 (constants.%assoc0.b61)]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_10.1, @EqWith, @EqWith(%T.as_type.loc5_66.1) [symbolic = %EqWith.lookup_impl_witness (constants.%EqWith.lookup_impl_witness.557)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_10.1, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.6ab)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_10.1, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.82d)]
// CHECK:STDOUT:   %facet_value: %facet_type.585 = facet_value %T.as_type.loc5_66.1, (%EqWith.lookup_impl_witness, %DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness, %OptionalStorage.lookup_impl_witness) [symbolic = %facet_value (constants.%facet_value.21d)]
// CHECK:STDOUT:   %EqWith.impl_witness: <witness> = impl_witness imports.%EqWith.impl_witness_table.cab, @Optional.as.EqWith.impl(%facet_value) [symbolic = %EqWith.impl_witness (constants.%EqWith.impl_witness.dc3)]
// CHECK:STDOUT:   %EqWith.facet: @Same.%EqWith.type.loc7_12.2 (%EqWith.type.1a5) = facet_value %Optional.loc5_66.1, (%EqWith.impl_witness) [symbolic = %EqWith.facet (constants.%EqWith.facet.a6a)]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.loc5_66.1, %EqWith.facet) [symbolic = %EqWith.WithSelf.Equal.type (constants.%EqWith.WithSelf.Equal.type.d64)]
// CHECK:STDOUT:   %.loc7_12.2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type, %EqWith.facet [symbolic = %.loc7_12.2 (constants.%.4d4)]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value) [symbolic = %Optional.as.EqWith.impl.Equal.type (constants.%Optional.as.EqWith.impl.Equal.type.fee)]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal: @Same.%Optional.as.EqWith.impl.Equal.type (%Optional.as.EqWith.impl.Equal.type.fee) = struct_value () [symbolic = %Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.327)]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl.Equal(%facet_value) [symbolic = %Optional.as.EqWith.impl.Equal.specific_fn (constants.%Optional.as.EqWith.impl.Equal.specific_fn.001)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @Same.%Optional.loc5_66.1 (%Optional.07e), %b.param: @Same.%Optional.loc5_66.1 (%Optional.07e)) -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @Same.%Optional.loc5_66.1 (%Optional.07e) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @Same.%Optional.loc5_66.1 (%Optional.07e) = name_ref b, %b
// CHECK:STDOUT:     %EqWith.type.loc7_12.1: type = facet_type <@EqWith, @EqWith(constants.%Optional.07e)> [symbolic = %EqWith.type.loc7_12.2 (constants.%EqWith.type.1a5)]
// CHECK:STDOUT:     %.loc7_12.1: @Same.%EqWith.assoc_type (%EqWith.assoc_type.df0) = specific_constant imports.%Core.import_ref.e3c, @EqWith.WithSelf(constants.%Optional.07e, constants.%Self.98a) [symbolic = %assoc0 (constants.%assoc0.b61)]
// CHECK:STDOUT:     %Equal.ref: @Same.%EqWith.assoc_type (%EqWith.assoc_type.df0) = name_ref Equal, %.loc7_12.1 [symbolic = %assoc0 (constants.%assoc0.b61)]
// CHECK:STDOUT:     %impl.elem0: @Same.%.loc7_12.2 (%.4d4) = impl_witness_access constants.%EqWith.impl_witness.dc3, element0 [symbolic = %Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.327)]
// CHECK:STDOUT:     %bound_method.loc7_12.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.EqWith.impl.Equal(constants.%facet_value.21d) [symbolic = %Optional.as.EqWith.impl.Equal.specific_fn (constants.%Optional.as.EqWith.impl.Equal.specific_fn.001)]
// CHECK:STDOUT:     %bound_method.loc7_12.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:     %Optional.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc7_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:     return %Optional.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_32.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_32.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @UseSame(%a.param: %Optional.5c1) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Same.ref: %Same.type = name_ref Same, file.%Same.decl [concrete = constants.%Same]
// CHECK:STDOUT:   %a.ref.loc10_57: %Optional.5c1 = name_ref a, %a
// CHECK:STDOUT:   %a.ref.loc10_60: %Optional.5c1 = name_ref a, %a
// CHECK:STDOUT:   %facet_value.loc10_61.1: %facet_type.3ac = facet_value constants.%i64, (constants.%EqWith.impl_witness.75c, constants.%Copy.impl_witness.2f8, constants.%DestroyImpl.impl_witness.1f9, constants.%custom_witness.d60edf.3) [concrete = constants.%facet_value.9d5]
// CHECK:STDOUT:   %.loc10_61.1: %facet_type.3ac = converted constants.%i64, %facet_value.loc10_61.1 [concrete = constants.%facet_value.9d5]
// CHECK:STDOUT:   %facet_value.loc10_61.2: %facet_type.3ac = facet_value constants.%i64, (constants.%EqWith.impl_witness.75c, constants.%Copy.impl_witness.2f8, constants.%DestroyImpl.impl_witness.1f9, constants.%custom_witness.d60edf.3) [concrete = constants.%facet_value.9d5]
// CHECK:STDOUT:   %.loc10_61.2: %facet_type.3ac = converted constants.%i64, %facet_value.loc10_61.2 [concrete = constants.%facet_value.9d5]
// CHECK:STDOUT:   %facet_value.loc10_61.3: %facet_type.3ac = facet_value constants.%i64, (constants.%EqWith.impl_witness.75c, constants.%Copy.impl_witness.2f8, constants.%DestroyImpl.impl_witness.1f9, constants.%custom_witness.d60edf.3) [concrete = constants.%facet_value.9d5]
// CHECK:STDOUT:   %.loc10_61.3: %facet_type.3ac = converted constants.%i64, %facet_value.loc10_61.3 [concrete = constants.%facet_value.9d5]
// CHECK:STDOUT:   %facet_value.loc10_61.4: %facet_type.3ac = facet_value constants.%i64, (constants.%EqWith.impl_witness.75c, constants.%Copy.impl_witness.2f8, constants.%DestroyImpl.impl_witness.1f9, constants.%custom_witness.d60edf.3) [concrete = constants.%facet_value.9d5]
// CHECK:STDOUT:   %.loc10_61.4: %facet_type.3ac = converted constants.%i64, %facet_value.loc10_61.4 [concrete = constants.%facet_value.9d5]
// CHECK:STDOUT:   %Same.specific_fn: <specific function> = specific_function %Same.ref, @Same(constants.%facet_value.9d5) [concrete = constants.%Same.specific_fn]
// CHECK:STDOUT:   %Same.call: init bool = call %Same.specific_fn(%a.ref.loc10_57, %a.ref.loc10_60)
// CHECK:STDOUT:   return %Same.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Same(constants.%T.995) {
// CHECK:STDOUT:   %T.patt.loc5_10.2 => constants.%T.patt.441
// CHECK:STDOUT:   %T.loc5_10.1 => constants.%T.995
// CHECK:STDOUT:   %T.as_type.loc5_66.1 => constants.%T.as_type.3cd
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness => constants.%OptionalStorage.lookup_impl_witness.c58
// CHECK:STDOUT:   %OptionalStorage.facet.loc5_66.1 => constants.%OptionalStorage.facet.f88
// CHECK:STDOUT:   %Optional.loc5_66.1 => constants.%Optional.07e
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.3f5
// CHECK:STDOUT:   %a.param_patt.loc5_49.2 => constants.%a.param_patt.5c5
// CHECK:STDOUT:   %a.patt.loc5_49.2 => constants.%a.patt.132
// CHECK:STDOUT:   %b.param_patt.loc6_49.2 => constants.%b.param_patt.10a
// CHECK:STDOUT:   %b.patt.loc6_49.2 => constants.%b.patt.d73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Same(constants.%facet_value.9d5) {
// CHECK:STDOUT:   %T.patt.loc5_10.2 => constants.%T.patt.441
// CHECK:STDOUT:   %T.loc5_10.1 => constants.%facet_value.9d5
// CHECK:STDOUT:   %T.as_type.loc5_66.1 => constants.%i64
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness => constants.%OptionalStorage.impl_witness.fd5
// CHECK:STDOUT:   %OptionalStorage.facet.loc5_66.1 => constants.%OptionalStorage.facet.d9d
// CHECK:STDOUT:   %Optional.loc5_66.1 => constants.%Optional.5c1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.f5e
// CHECK:STDOUT:   %a.param_patt.loc5_49.2 => constants.%a.param_patt.82c
// CHECK:STDOUT:   %a.patt.loc5_49.2 => constants.%a.patt.d95
// CHECK:STDOUT:   %b.param_patt.loc6_49.2 => constants.%b.param_patt.932
// CHECK:STDOUT:   %b.patt.loc6_49.2 => constants.%b.patt.471
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5 => constants.%complete_type.23c
// CHECK:STDOUT:   %EqWith.type.loc7_12.2 => constants.%EqWith.type.f0a
// CHECK:STDOUT:   %require_complete.loc7 => constants.%complete_type.008
// CHECK:STDOUT:   %EqWith.assoc_type => constants.%EqWith.assoc_type.0f8
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.518
// CHECK:STDOUT:   %EqWith.lookup_impl_witness => constants.%EqWith.impl_witness.75c
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.impl_witness.1f9
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%custom_witness.d60edf.3
// CHECK:STDOUT:   %facet_value => constants.%facet_value.926
// CHECK:STDOUT:   %EqWith.impl_witness => constants.%EqWith.impl_witness.e89
// CHECK:STDOUT:   %EqWith.facet => constants.%EqWith.facet.f6c
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type => constants.%EqWith.WithSelf.Equal.type.3f5
// CHECK:STDOUT:   %.loc7_12.2 => constants.%.53c
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type => constants.%Optional.as.EqWith.impl.Equal.type.35a
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal => constants.%Optional.as.EqWith.impl.Equal.4d1
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn => constants.%Optional.as.EqWith.impl.Equal.specific_fn.9d7
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- ordered_only.carbon = $ordered_only
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Rank: type = class_type @Rank [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.356: <witness> = impl_witness @Rank.as.Copy.impl.%Copy.impl_witness_table [concrete]
// CHECK:STDOUT:   %struct_type.v: type = struct_type {.v: %i32} [concrete]
// CHECK:STDOUT:   %OrderedWith.type.ad8: type = generic_interface_type @OrderedWith [concrete]
// CHECK:STDOUT:   %OrderedWith.generic: %OrderedWith.type.ad8 = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.61b: <witness> = impl_witness @Rank.as.OrderedWith.impl.%OrderedWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.749: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.74f: %T.as_type.as.OptionalStorage.impl.Has.type.749 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.846: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.495: %T.as_type.as.DestroyImpl.impl.Op.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_34.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.c6c: %SubobjectDestroy.type = facet_value %Rank, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.7f2: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.c6c) [concrete]
// CHECK:STDOUT:   %facet_value.143: %facet_type.130 = facet_value %Rank, (%Copy.impl_witness.356, %custom_witness.d60edf.4, %DestroyImpl.impl_witness.7f2) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.83f: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.ed4, @T.as_type.as.OptionalStorage.impl(%facet_value.143) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.dba: %OptionalStorage.type = facet_value %Rank, (%OptionalStorage.impl_witness.83f) [concrete]
// CHECK:STDOUT:   %Optional.79b: type = class_type @Optional, @Optional(%OptionalStorage.facet.dba) [concrete]
// CHECK:STDOUT:   %pattern_type.8bb: type = pattern_type %Optional.79b [concrete]
// CHECK:STDOUT:   %a.param_patt.b41: %pattern_type.8bb = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.e47: %pattern_type.8bb = wrapper_binding_pattern a, %a.param_patt.b41 [concrete]
// CHECK:STDOUT:   %b.param_patt.142: %pattern_type.8bb = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.b62: %pattern_type.8bb = wrapper_binding_pattern b, %b.param_patt.142 [concrete]
// CHECK:STDOUT:   %RankLess.type: type = fn_type @RankLess [concrete]
// CHECK:STDOUT:   %RankLess: %RankLess.type = struct_value () [concrete]
// CHECK:STDOUT:   %OrderedWith.type.a29: type = facet_type <@OrderedWith, @OrderedWith(%Optional.79b)> [concrete]
// CHECK:STDOUT:   %facet_type.1ef: type = facet_type <@OptionalStorage & @Ordered & @Destroy> [concrete]
// CHECK:STDOUT:   %T.86e: %facet_type.1ef = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.type.1cb: type = fn_type @Optional.as.OrderedWith.impl.Less, @Optional.as.OrderedWith.impl(%T.86e) [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.b45: %Optional.as.OrderedWith.impl.Less.type.1cb = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_value.7bf: %facet_type.1ef = facet_value %Rank, (%OrderedWith.impl_witness.61b, %OptionalStorage.impl_witness.83f, %custom_witness.d60edf.4, %DestroyImpl.impl_witness.7f2) [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.44e: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.eb6, @Optional.as.OrderedWith.impl(%facet_value.7bf) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.c79: %OrderedWith.type.a29 = facet_value %Optional.79b, (%OrderedWith.impl_witness.44e) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.6c5: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%Optional.79b, %OrderedWith.facet.c79) [concrete]
// CHECK:STDOUT:   %.495: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.6c5, %OrderedWith.facet.c79 [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.type.ff6: type = fn_type @Optional.as.OrderedWith.impl.Less, @Optional.as.OrderedWith.impl(%facet_value.7bf) [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.79c: %Optional.as.OrderedWith.impl.Less.type.ff6 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.specific_fn: <specific function> = specific_function %Optional.as.OrderedWith.impl.Less.79c, @Optional.as.OrderedWith.impl.Less(%facet_value.7bf) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Copy = %Core.Copy.e5d
// CHECK:STDOUT:     .OrderedWith = %Core.OrderedWith
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Copy.e5d: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.OrderedWith: %OrderedWith.type.ad8 = import_ref Core//prelude/operators/comparison, OrderedWith, loaded [concrete = constants.%OrderedWith.generic]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.ee6: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.8c9 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f3c = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.eb6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.749) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.74f)]
// CHECK:STDOUT:   %Core.import_ref.331 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.7ea9 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.ed4 = impl_witness_table (%Core.import_ref.ee6, %Core.import_ref.8c9, %Core.import_ref.f3c, %Core.import_ref.eb6, %Core.import_ref.331, %Core.import_ref.7ea9), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.543: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.846) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.495)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.c18 = impl_witness_table (%Core.import_ref.543), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.339: @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Less.type (%Optional.as.OrderedWith.impl.Less.type.1cb) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Less (constants.%Optional.as.OrderedWith.impl.Less.b45)]
// CHECK:STDOUT:   %Core.import_ref.3c6 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.58d = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.032 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.eb6 = impl_witness_table (%Core.import_ref.339, %Core.import_ref.3c6, %Core.import_ref.58d, %Core.import_ref.032), @Optional.as.OrderedWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %RankLess.decl: %RankLess.type = fn_decl @RankLess [concrete = constants.%RankLess] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.8bb = value_param_pattern [concrete = constants.%a.param_patt.b41]
// CHECK:STDOUT:     %a.patt: %pattern_type.8bb = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.e47]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.8bb = value_param_pattern [concrete = constants.%b.param_patt.142]
// CHECK:STDOUT:     %b.patt: %pattern_type.8bb = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.b62]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc21_64.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc21_64.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc21_64.2: Core.Form = init_form %.loc21_64.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.79b = value_param call_param0
// CHECK:STDOUT:     %.loc21_34.1: type = splice_block %Optional.loc21_34 [concrete = constants.%Optional.79b] {
// CHECK:STDOUT:       %Core.ref.loc21_16: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc21_20: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %Rank.ref.loc21_30: type = name_ref Rank, file.%Rank.decl [concrete = constants.%Rank]
// CHECK:STDOUT:       %OptionalStorage.facet.loc21_34: %OptionalStorage.type = facet_value %Rank.ref.loc21_30, (constants.%OptionalStorage.impl_witness.83f) [concrete = constants.%OptionalStorage.facet.dba]
// CHECK:STDOUT:       %.loc21_34.2: %OptionalStorage.type = converted %Rank.ref.loc21_30, %OptionalStorage.facet.loc21_34 [concrete = constants.%OptionalStorage.facet.dba]
// CHECK:STDOUT:       %Optional.loc21_34: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.dba) [concrete = constants.%Optional.79b]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.79b = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.79b = value_param call_param1
// CHECK:STDOUT:     %.loc21_58.1: type = splice_block %Optional.loc21_58 [concrete = constants.%Optional.79b] {
// CHECK:STDOUT:       %Core.ref.loc21_40: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc21_44: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %Rank.ref.loc21_54: type = name_ref Rank, file.%Rank.decl [concrete = constants.%Rank]
// CHECK:STDOUT:       %OptionalStorage.facet.loc21_58: %OptionalStorage.type = facet_value %Rank.ref.loc21_54, (constants.%OptionalStorage.impl_witness.83f) [concrete = constants.%OptionalStorage.facet.dba]
// CHECK:STDOUT:       %.loc21_58.2: %OptionalStorage.type = converted %Rank.ref.loc21_54, %OptionalStorage.facet.loc21_58 [concrete = constants.%OptionalStorage.facet.dba]
// CHECK:STDOUT:       %Optional.loc21_58: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.dba) [concrete = constants.%Optional.79b]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.79b = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_34.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_34.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_34.3(%self.param: ref %struct_type.v) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_34.4(%self.param: ref %Rank) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @RankLess(%a.param: %Optional.79b, %b.param: %Optional.79b) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.79b = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.79b = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.495 = impl_witness_access constants.%OrderedWith.impl_witness.44e, element0 [concrete = constants.%Optional.as.OrderedWith.impl.Less.79c]
// CHECK:STDOUT:   %bound_method.loc22_12.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.OrderedWith.impl.Less(constants.%facet_value.7bf) [concrete = constants.%Optional.as.OrderedWith.impl.Less.specific_fn]
// CHECK:STDOUT:   %bound_method.loc22_12.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.call: init bool = call %bound_method.loc22_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.OrderedWith.impl.Less.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- user_pointer.carbon = $user_pointer
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.6b6: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.daf: <witness> = impl_witness @ptr.as.EqWith.impl.2e7.%EqWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.e8f: type = ptr_type %T.67d [symbolic]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.61e: <witness> = lookup_impl_witness %ptr.e8f, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.18b: <witness> = lookup_impl_witness %ptr.e8f, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.f86: %Destroy.type = facet_value %ptr.e8f, (%SubobjectDestroy.lookup_impl_witness.61e, %DestroyImpl.lookup_impl_witness.18b) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.3ba: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.f86) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.type.105: type = fn_type @ptr.as.OptionalStorage.impl.Get, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.582: %ptr.as.OptionalStorage.impl.Get.type.105 = struct_value () [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.type.8ee: type = fn_type @ptr.as.OptionalStorage.impl.Has, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.440: %ptr.as.OptionalStorage.impl.Has.type.8ee = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.4d5: <witness> = lookup_impl_witness %MaybeUnformed.3ba, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.43d: <witness> = lookup_impl_witness %MaybeUnformed.3ba, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.06d: %Destroy.type = facet_value %MaybeUnformed.3ba, (%SubobjectDestroy.lookup_impl_witness.4d5, %DestroyImpl.lookup_impl_witness.43d) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.846: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.495: %T.as_type.as.DestroyImpl.impl.Op.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.1: type = fn_type @SubobjectDestroy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.1: %SubobjectDestroy.WithSelf.Op.type.2cb159.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f38: %SubobjectDestroy.type = facet_value %ptr.6b6, (%custom_witness.d60edf.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6ad: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f38) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.c1b: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.224, @ptr.as.OptionalStorage.impl(%C) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.aac: %OptionalStorage.type = facet_value %ptr.6b6, (%OptionalStorage.impl_witness.c1b) [concrete]
// CHECK:STDOUT:   %Optional.6d8: type = class_type @Optional, @Optional(%OptionalStorage.facet.aac) [concrete]
// CHECK:STDOUT:   %pattern_type.85d: type = pattern_type %Optional.6d8 [concrete]
// CHECK:STDOUT:   %a.param_patt.508: %pattern_type.85d = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.01f: %pattern_type.85d = wrapper_binding_pattern a, %a.param_patt.508 [concrete]
// CHECK:STDOUT:   %b.param_patt.ceb: %pattern_type.85d = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.739: %pattern_type.85d = wrapper_binding_pattern b, %b.param_patt.ceb [concrete]
// CHECK:STDOUT:   %SameC.type: type = fn_type @SameC [concrete]
// CHECK:STDOUT:   %SameC: %SameC.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.7b9: type = facet_type <@EqWith, @EqWith(%Optional.6d8)> [concrete]
// CHECK:STDOUT:   %facet_type.585: type = facet_type <@OptionalStorage & @Eq & @Destroy> [concrete]
// CHECK:STDOUT:   %T.809: %facet_type.585 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.79e: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%T.809) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.aaa: %Optional.as.EqWith.impl.Equal.type.79e = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_value.73c: %facet_type.585 = facet_value %ptr.6b6, (%EqWith.impl_witness.daf, %OptionalStorage.impl_witness.c1b, %custom_witness.d60edf.1, %DestroyImpl.impl_witness.6ad) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.99f: <witness> = impl_witness imports.%EqWith.impl_witness_table.cab, @Optional.as.EqWith.impl(%facet_value.73c) [concrete]
// CHECK:STDOUT:   %EqWith.facet.646: %EqWith.type.7b9 = facet_value %Optional.6d8, (%EqWith.impl_witness.99f) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.b47: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.6d8, %EqWith.facet.646) [concrete]
// CHECK:STDOUT:   %.a69: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.b47, %EqWith.facet.646 [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.b2d: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value.73c) [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.be9: %Optional.as.EqWith.impl.Equal.type.b2d = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Optional.as.EqWith.impl.Equal.be9, @Optional.as.EqWith.impl.Equal(%facet_value.73c) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.25a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.06d)]
// CHECK:STDOUT:   %Core.import_ref.2b6 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f8f = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.05b: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has.type (%ptr.as.OptionalStorage.impl.Has.type.8ee) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has (constants.%ptr.as.OptionalStorage.impl.Has.440)]
// CHECK:STDOUT:   %Core.import_ref.8f2: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get.type (%ptr.as.OptionalStorage.impl.Get.type.105) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get (constants.%ptr.as.OptionalStorage.impl.Get.582)]
// CHECK:STDOUT:   %Core.import_ref.906 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.224 = impl_witness_table (%Core.import_ref.25a, %Core.import_ref.2b6, %Core.import_ref.f8f, %Core.import_ref.05b, %Core.import_ref.8f2, %Core.import_ref.906), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.543: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.846) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.495)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.c18 = impl_witness_table (%Core.import_ref.543), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.6b8: @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal.type (%Optional.as.EqWith.impl.Equal.type.79e) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.aaa)]
// CHECK:STDOUT:   %Core.import_ref.df15 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.cab = impl_witness_table (%Core.import_ref.6b8, %Core.import_ref.df15), @Optional.as.EqWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %SameC.decl: %SameC.type = fn_decl @SameC [concrete = constants.%SameC] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.85d = value_param_pattern [concrete = constants.%a.param_patt.508]
// CHECK:STDOUT:     %a.patt: %pattern_type.85d = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.01f]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.85d = value_param_pattern [concrete = constants.%b.param_patt.ceb]
// CHECK:STDOUT:     %b.patt: %pattern_type.85d = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.739]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc16_57.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc16_57.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc16_57.2: Core.Form = init_form %.loc16_57.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.6d8 = value_param call_param0
// CHECK:STDOUT:     %.loc16_29.1: type = splice_block %Optional.loc16_29 [concrete = constants.%Optional.6d8] {
// CHECK:STDOUT:       %Core.ref.loc16_13: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc16_17: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %C.ref.loc16_27: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc16_28: type = ptr_type %C.ref.loc16_27 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:       %OptionalStorage.facet.loc16_29: %OptionalStorage.type = facet_value %ptr.loc16_28, (constants.%OptionalStorage.impl_witness.c1b) [concrete = constants.%OptionalStorage.facet.aac]
// CHECK:STDOUT:       %.loc16_29.2: %OptionalStorage.type = converted %ptr.loc16_28, %OptionalStorage.facet.loc16_29 [concrete = constants.%OptionalStorage.facet.aac]
// CHECK:STDOUT:       %Optional.loc16_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.aac) [concrete = constants.%Optional.6d8]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.6d8 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.6d8 = value_param call_param1
// CHECK:STDOUT:     %.loc16_51.1: type = splice_block %Optional.loc16_51 [concrete = constants.%Optional.6d8] {
// CHECK:STDOUT:       %Core.ref.loc16_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc16_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %C.ref.loc16_49: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc16_50: type = ptr_type %C.ref.loc16_49 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:       %OptionalStorage.facet.loc16_51: %OptionalStorage.type = facet_value %ptr.loc16_50, (constants.%OptionalStorage.impl_witness.c1b) [concrete = constants.%OptionalStorage.facet.aac]
// CHECK:STDOUT:       %.loc16_51.2: %OptionalStorage.type = converted %ptr.loc16_50, %OptionalStorage.facet.loc16_51 [concrete = constants.%OptionalStorage.facet.aac]
// CHECK:STDOUT:       %Optional.loc16_51: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.aac) [concrete = constants.%Optional.6d8]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.6d8 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SameC(%a.param: %Optional.6d8, %b.param: %Optional.6d8) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.6d8 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.6d8 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.a69 = impl_witness_access constants.%EqWith.impl_witness.99f, element0 [concrete = constants.%Optional.as.EqWith.impl.Equal.be9]
// CHECK:STDOUT:   %bound_method.loc17_12.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.EqWith.impl.Equal(constants.%facet_value.73c) [concrete = constants.%Optional.as.EqWith.impl.Equal.specific_fn]
// CHECK:STDOUT:   %bound_method.loc17_12.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc17_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
