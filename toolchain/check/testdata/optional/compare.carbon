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
// CHECK:STDOUT:   %DefaultOptionalStorage.0b9: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.579: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.6a5: %T.as_type.as.OptionalStorage.impl.Has.type.579 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.e22: <witness> = lookup_impl_witness %DefaultOptionalStorage.0b9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.dd6: <witness> = lookup_impl_witness %DefaultOptionalStorage.0b9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.75f: %Destroy.type = facet_value %DefaultOptionalStorage.0b9, (%SubobjectDestroy.lookup_impl_witness.e22, %DestroyImpl.lookup_impl_witness.dd6) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc5_29.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.57f: %facet_type.130 = facet_value %i32, (%custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.617: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.36f, @T.as_type.as.OptionalStorage.impl(%facet_value.57f) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.fef: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.617) [concrete]
// CHECK:STDOUT:   %Optional.23a: type = class_type @Optional, @Optional(%OptionalStorage.facet.fef) [concrete]
// CHECK:STDOUT:   %pattern_type.84d: type = pattern_type %Optional.23a [concrete]
// CHECK:STDOUT:   %a.param_patt.adb: %pattern_type.84d = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.2ed: %pattern_type.84d = wrapper_binding_pattern a, %a.param_patt.adb [concrete]
// CHECK:STDOUT:   %b.param_patt.974: %pattern_type.84d = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.6af: %pattern_type.84d = wrapper_binding_pattern b, %b.param_patt.974 [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %IsEq.type: type = fn_type @IsEq [concrete]
// CHECK:STDOUT:   %IsEq: %IsEq.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.b74: type = facet_type <@EqWith, @EqWith(%Optional.23a)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.77f: type = fn_type @Int.as.EqWith.impl.NotEqual.1, @Int.as.EqWith.impl.6da(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.978: %Int.as.EqWith.impl.NotEqual.type.77f = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.1cb: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.6da(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.4d5: %Int.as.EqWith.impl.Equal.type.1cb = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.a10: type = facet_type <@OptionalStorage & @Destroy & @Eq> [concrete]
// CHECK:STDOUT:   %T.85f: %facet_type.a10 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.type.12f: type = fn_type @Optional.as.EqWith.impl.NotEqual, @Optional.as.EqWith.impl(%T.85f) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.dcb: %Optional.as.EqWith.impl.NotEqual.type.12f = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.09b: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%T.85f) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.a76: %Optional.as.EqWith.impl.Equal.type.09b = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.5b6: <witness> = impl_witness imports.%EqWith.impl_witness_table.a10, @Int.as.EqWith.impl.6da(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %facet_value.e74: %facet_type.a10 = facet_value %i32, (%OptionalStorage.impl_witness.617, %custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc, %EqWith.impl_witness.5b6) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.c5b: <witness> = impl_witness imports.%EqWith.impl_witness_table.9e9, @Optional.as.EqWith.impl(%facet_value.e74) [concrete]
// CHECK:STDOUT:   %EqWith.facet.e7b: %EqWith.type.b74 = facet_value %Optional.23a, (%EqWith.impl_witness.c5b) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.d7a: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.23a, %EqWith.facet.e7b) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.77c: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%Optional.23a, %EqWith.facet.e7b) [concrete]
// CHECK:STDOUT:   %.055: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.d7a, %EqWith.facet.e7b [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.f78: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value.e74) [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.f92: %Optional.as.EqWith.impl.Equal.type.f78 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.type.acc: type = fn_type @Optional.as.EqWith.impl.NotEqual, @Optional.as.EqWith.impl(%facet_value.e74) [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.4c9: %Optional.as.EqWith.impl.NotEqual.type.acc = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Optional.as.EqWith.impl.Equal.f92, @Optional.as.EqWith.impl.Equal(%facet_value.e74) [concrete]
// CHECK:STDOUT:   %IsNe.type: type = fn_type @IsNe [concrete]
// CHECK:STDOUT:   %IsNe: %IsNe.type = struct_value () [concrete]
// CHECK:STDOUT:   %.a0f: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.77c, %EqWith.facet.e7b [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.specific_fn: <specific function> = specific_function %Optional.as.EqWith.impl.NotEqual.4c9, @Optional.as.EqWith.impl.NotEqual(%facet_value.e74) [concrete]
// CHECK:STDOUT:   %IsLt.type: type = fn_type @IsLt [concrete]
// CHECK:STDOUT:   %IsLt: %IsLt.type = struct_value () [concrete]
// CHECK:STDOUT:   %OrderedWith.type.ad8: type = generic_interface_type @OrderedWith [concrete]
// CHECK:STDOUT:   %OrderedWith.generic: %OrderedWith.type.ad8 = struct_value () [concrete]
// CHECK:STDOUT:   %OrderedWith.type.09e: type = facet_type <@OrderedWith, @OrderedWith(%Optional.23a)> [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.GreaterOrEquivalent.type.309: type = fn_type @Int.as.OrderedWith.impl.GreaterOrEquivalent.1, @Int.as.OrderedWith.impl.e5c(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.GreaterOrEquivalent.dae: %Int.as.OrderedWith.impl.GreaterOrEquivalent.type.309 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.4ab: type = fn_type @Int.as.OrderedWith.impl.Greater.1, @Int.as.OrderedWith.impl.e5c(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.168: %Int.as.OrderedWith.impl.Greater.type.4ab = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.LessOrEquivalent.type.0f8: type = fn_type @Int.as.OrderedWith.impl.LessOrEquivalent.1, @Int.as.OrderedWith.impl.e5c(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.LessOrEquivalent.628: %Int.as.OrderedWith.impl.LessOrEquivalent.type.0f8 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.type.5a5: type = fn_type @Int.as.OrderedWith.impl.Less.1, @Int.as.OrderedWith.impl.e5c(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.24b: %Int.as.OrderedWith.impl.Less.type.5a5 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.041: type = facet_type <@OptionalStorage & @Destroy & @Ordered> [concrete]
// CHECK:STDOUT:   %T.002: %facet_type.041 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.type.0f2: type = fn_type @Optional.as.OrderedWith.impl.GreaterOrEquivalent, @Optional.as.OrderedWith.impl(%T.002) [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.093: %Optional.as.OrderedWith.impl.GreaterOrEquivalent.type.0f2 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.type.4ff: type = fn_type @Optional.as.OrderedWith.impl.Greater, @Optional.as.OrderedWith.impl(%T.002) [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.11d: %Optional.as.OrderedWith.impl.Greater.type.4ff = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.type.783: type = fn_type @Optional.as.OrderedWith.impl.LessOrEquivalent, @Optional.as.OrderedWith.impl(%T.002) [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.e28: %Optional.as.OrderedWith.impl.LessOrEquivalent.type.783 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.type.83a: type = fn_type @Optional.as.OrderedWith.impl.Less, @Optional.as.OrderedWith.impl(%T.002) [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.170: %Optional.as.OrderedWith.impl.Less.type.83a = struct_value () [symbolic]
// CHECK:STDOUT:   %OrderedWith.impl_witness.51a: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.bca, @Int.as.OrderedWith.impl.e5c(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %facet_value.05b: %facet_type.041 = facet_value %i32, (%OptionalStorage.impl_witness.617, %custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc, %OrderedWith.impl_witness.51a) [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.eac: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.359, @Optional.as.OrderedWith.impl(%facet_value.05b) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.473: %OrderedWith.type.09e = facet_value %Optional.23a, (%OrderedWith.impl_witness.eac) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.272: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%Optional.23a, %OrderedWith.facet.473) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type.2f6: type = fn_type @OrderedWith.WithSelf.LessOrEquivalent, @OrderedWith.WithSelf(%Optional.23a, %OrderedWith.facet.473) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.277: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(%Optional.23a, %OrderedWith.facet.473) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type.065: type = fn_type @OrderedWith.WithSelf.GreaterOrEquivalent, @OrderedWith.WithSelf(%Optional.23a, %OrderedWith.facet.473) [concrete]
// CHECK:STDOUT:   %.2f8: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.272, %OrderedWith.facet.473 [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.type.7df: type = fn_type @Optional.as.OrderedWith.impl.Less, @Optional.as.OrderedWith.impl(%facet_value.05b) [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.76c: %Optional.as.OrderedWith.impl.Less.type.7df = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.type.ec3: type = fn_type @Optional.as.OrderedWith.impl.LessOrEquivalent, @Optional.as.OrderedWith.impl(%facet_value.05b) [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.556: %Optional.as.OrderedWith.impl.LessOrEquivalent.type.ec3 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.type.524: type = fn_type @Optional.as.OrderedWith.impl.Greater, @Optional.as.OrderedWith.impl(%facet_value.05b) [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.b2f: %Optional.as.OrderedWith.impl.Greater.type.524 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.type.d1d: type = fn_type @Optional.as.OrderedWith.impl.GreaterOrEquivalent, @Optional.as.OrderedWith.impl(%facet_value.05b) [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.967: %Optional.as.OrderedWith.impl.GreaterOrEquivalent.type.d1d = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.specific_fn: <specific function> = specific_function %Optional.as.OrderedWith.impl.Less.76c, @Optional.as.OrderedWith.impl.Less(%facet_value.05b) [concrete]
// CHECK:STDOUT:   %IsLe.type: type = fn_type @IsLe [concrete]
// CHECK:STDOUT:   %IsLe: %IsLe.type = struct_value () [concrete]
// CHECK:STDOUT:   %.392: type = fn_type_with_self_type %OrderedWith.WithSelf.LessOrEquivalent.type.2f6, %OrderedWith.facet.473 [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.specific_fn: <specific function> = specific_function %Optional.as.OrderedWith.impl.LessOrEquivalent.556, @Optional.as.OrderedWith.impl.LessOrEquivalent(%facet_value.05b) [concrete]
// CHECK:STDOUT:   %IsGt.type: type = fn_type @IsGt [concrete]
// CHECK:STDOUT:   %IsGt: %IsGt.type = struct_value () [concrete]
// CHECK:STDOUT:   %.53f: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.277, %OrderedWith.facet.473 [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.specific_fn: <specific function> = specific_function %Optional.as.OrderedWith.impl.Greater.b2f, @Optional.as.OrderedWith.impl.Greater(%facet_value.05b) [concrete]
// CHECK:STDOUT:   %IsGe.type: type = fn_type @IsGe [concrete]
// CHECK:STDOUT:   %IsGe: %IsGe.type = struct_value () [concrete]
// CHECK:STDOUT:   %.f74: type = fn_type_with_self_type %OrderedWith.WithSelf.GreaterOrEquivalent.type.065, %OrderedWith.facet.473 [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.specific_fn: <specific function> = specific_function %Optional.as.OrderedWith.impl.GreaterOrEquivalent.967, @Optional.as.OrderedWith.impl.GreaterOrEquivalent(%facet_value.05b) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.ee6: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.75f)]
// CHECK:STDOUT:   %Core.import_ref.ef8 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.16e = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.1ea: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.579) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.6a5)]
// CHECK:STDOUT:   %Core.import_ref.3cf = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.0cd = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.36f = impl_witness_table (%Core.import_ref.ee6, %Core.import_ref.ef8, %Core.import_ref.16e, %Core.import_ref.1ea, %Core.import_ref.3cf, %Core.import_ref.0cd), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.56a = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.56a), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.b6c: @Int.as.EqWith.impl.6da.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.1cb) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.6da.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.4d5)]
// CHECK:STDOUT:   %Core.import_ref.d1b: @Int.as.EqWith.impl.6da.%Int.as.EqWith.impl.NotEqual.type (%Int.as.EqWith.impl.NotEqual.type.77f) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.6da.%Int.as.EqWith.impl.NotEqual (constants.%Int.as.EqWith.impl.NotEqual.978)]
// CHECK:STDOUT:   %EqWith.impl_witness_table.a10 = impl_witness_table (%Core.import_ref.b6c, %Core.import_ref.d1b), @Int.as.EqWith.impl.6da [concrete]
// CHECK:STDOUT:   %Core.import_ref.a61: @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal.type (%Optional.as.EqWith.impl.Equal.type.09b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.a76)]
// CHECK:STDOUT:   %Core.import_ref.355e: @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.NotEqual.type (%Optional.as.EqWith.impl.NotEqual.type.12f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.NotEqual (constants.%Optional.as.EqWith.impl.NotEqual.dcb)]
// CHECK:STDOUT:   %EqWith.impl_witness_table.9e9 = impl_witness_table (%Core.import_ref.a61, %Core.import_ref.355e), @Optional.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Core.OrderedWith: %OrderedWith.type.ad8 = import_ref Core//prelude/operators/comparison, OrderedWith, loaded [concrete = constants.%OrderedWith.generic]
// CHECK:STDOUT:   %Core.import_ref.792: @Int.as.OrderedWith.impl.e5c.%Int.as.OrderedWith.impl.Less.type (%Int.as.OrderedWith.impl.Less.type.5a5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.e5c.%Int.as.OrderedWith.impl.Less (constants.%Int.as.OrderedWith.impl.Less.24b)]
// CHECK:STDOUT:   %Core.import_ref.77cc: @Int.as.OrderedWith.impl.e5c.%Int.as.OrderedWith.impl.LessOrEquivalent.type (%Int.as.OrderedWith.impl.LessOrEquivalent.type.0f8) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.e5c.%Int.as.OrderedWith.impl.LessOrEquivalent (constants.%Int.as.OrderedWith.impl.LessOrEquivalent.628)]
// CHECK:STDOUT:   %Core.import_ref.3322: @Int.as.OrderedWith.impl.e5c.%Int.as.OrderedWith.impl.Greater.type (%Int.as.OrderedWith.impl.Greater.type.4ab) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.e5c.%Int.as.OrderedWith.impl.Greater (constants.%Int.as.OrderedWith.impl.Greater.168)]
// CHECK:STDOUT:   %Core.import_ref.13c: @Int.as.OrderedWith.impl.e5c.%Int.as.OrderedWith.impl.GreaterOrEquivalent.type (%Int.as.OrderedWith.impl.GreaterOrEquivalent.type.309) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.e5c.%Int.as.OrderedWith.impl.GreaterOrEquivalent (constants.%Int.as.OrderedWith.impl.GreaterOrEquivalent.dae)]
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.bca = impl_witness_table (%Core.import_ref.792, %Core.import_ref.77cc, %Core.import_ref.3322, %Core.import_ref.13c), @Int.as.OrderedWith.impl.e5c [concrete]
// CHECK:STDOUT:   %Core.import_ref.629: @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Less.type (%Optional.as.OrderedWith.impl.Less.type.83a) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Less (constants.%Optional.as.OrderedWith.impl.Less.170)]
// CHECK:STDOUT:   %Core.import_ref.b19: @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.LessOrEquivalent.type (%Optional.as.OrderedWith.impl.LessOrEquivalent.type.783) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.LessOrEquivalent (constants.%Optional.as.OrderedWith.impl.LessOrEquivalent.e28)]
// CHECK:STDOUT:   %Core.import_ref.e2d: @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Greater.type (%Optional.as.OrderedWith.impl.Greater.type.4ff) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Greater (constants.%Optional.as.OrderedWith.impl.Greater.11d)]
// CHECK:STDOUT:   %Core.import_ref.6b6: @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.GreaterOrEquivalent.type (%Optional.as.OrderedWith.impl.GreaterOrEquivalent.type.0f2) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.GreaterOrEquivalent (constants.%Optional.as.OrderedWith.impl.GreaterOrEquivalent.093)]
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.359 = impl_witness_table (%Core.import_ref.629, %Core.import_ref.b19, %Core.import_ref.e2d, %Core.import_ref.6b6), @Optional.as.OrderedWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %IsEq.decl: %IsEq.type = fn_decl @IsEq [concrete = constants.%IsEq] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.84d = value_param_pattern [concrete = constants.%a.param_patt.adb]
// CHECK:STDOUT:     %a.patt: %pattern_type.84d = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.2ed]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.84d = value_param_pattern [concrete = constants.%b.param_patt.974]
// CHECK:STDOUT:     %b.patt: %pattern_type.84d = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.6af]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc5_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc5_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc5_58.2: Core.Form = init_form %.loc5_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.23a = value_param call_param0
// CHECK:STDOUT:     %.loc5_29.1: type = splice_block %Optional.loc5_29 [concrete = constants.%Optional.23a] {
// CHECK:STDOUT:       %Core.ref.loc5_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc5_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc5_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc5_29: %OptionalStorage.type = facet_value %i32.loc5_26, (constants.%OptionalStorage.impl_witness.617) [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %.loc5_29.2: %OptionalStorage.type = converted %i32.loc5_26, %OptionalStorage.facet.loc5_29 [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %Optional.loc5_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.fef) [concrete = constants.%Optional.23a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.23a = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.23a = value_param call_param1
// CHECK:STDOUT:     %.loc5_52.1: type = splice_block %Optional.loc5_52 [concrete = constants.%Optional.23a] {
// CHECK:STDOUT:       %Core.ref.loc5_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc5_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc5_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc5_52: %OptionalStorage.type = facet_value %i32.loc5_49, (constants.%OptionalStorage.impl_witness.617) [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %.loc5_52.2: %OptionalStorage.type = converted %i32.loc5_49, %OptionalStorage.facet.loc5_52 [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %Optional.loc5_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.fef) [concrete = constants.%Optional.23a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.23a = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsNe.decl: %IsNe.type = fn_decl @IsNe [concrete = constants.%IsNe] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.84d = value_param_pattern [concrete = constants.%a.param_patt.adb]
// CHECK:STDOUT:     %a.patt: %pattern_type.84d = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.2ed]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.84d = value_param_pattern [concrete = constants.%b.param_patt.974]
// CHECK:STDOUT:     %b.patt: %pattern_type.84d = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.6af]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc6_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc6_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc6_58.2: Core.Form = init_form %.loc6_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.23a = value_param call_param0
// CHECK:STDOUT:     %.loc6_29.1: type = splice_block %Optional.loc6_29 [concrete = constants.%Optional.23a] {
// CHECK:STDOUT:       %Core.ref.loc6_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc6_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc6_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc6_29: %OptionalStorage.type = facet_value %i32.loc6_26, (constants.%OptionalStorage.impl_witness.617) [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %.loc6_29.2: %OptionalStorage.type = converted %i32.loc6_26, %OptionalStorage.facet.loc6_29 [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %Optional.loc6_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.fef) [concrete = constants.%Optional.23a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.23a = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.23a = value_param call_param1
// CHECK:STDOUT:     %.loc6_52.1: type = splice_block %Optional.loc6_52 [concrete = constants.%Optional.23a] {
// CHECK:STDOUT:       %Core.ref.loc6_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc6_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc6_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc6_52: %OptionalStorage.type = facet_value %i32.loc6_49, (constants.%OptionalStorage.impl_witness.617) [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %.loc6_52.2: %OptionalStorage.type = converted %i32.loc6_49, %OptionalStorage.facet.loc6_52 [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %Optional.loc6_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.fef) [concrete = constants.%Optional.23a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.23a = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsLt.decl: %IsLt.type = fn_decl @IsLt [concrete = constants.%IsLt] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.84d = value_param_pattern [concrete = constants.%a.param_patt.adb]
// CHECK:STDOUT:     %a.patt: %pattern_type.84d = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.2ed]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.84d = value_param_pattern [concrete = constants.%b.param_patt.974]
// CHECK:STDOUT:     %b.patt: %pattern_type.84d = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.6af]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc7_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc7_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc7_58.2: Core.Form = init_form %.loc7_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.23a = value_param call_param0
// CHECK:STDOUT:     %.loc7_29.1: type = splice_block %Optional.loc7_29 [concrete = constants.%Optional.23a] {
// CHECK:STDOUT:       %Core.ref.loc7_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc7_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc7_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc7_29: %OptionalStorage.type = facet_value %i32.loc7_26, (constants.%OptionalStorage.impl_witness.617) [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %.loc7_29.2: %OptionalStorage.type = converted %i32.loc7_26, %OptionalStorage.facet.loc7_29 [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %Optional.loc7_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.fef) [concrete = constants.%Optional.23a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.23a = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.23a = value_param call_param1
// CHECK:STDOUT:     %.loc7_52.1: type = splice_block %Optional.loc7_52 [concrete = constants.%Optional.23a] {
// CHECK:STDOUT:       %Core.ref.loc7_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc7_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc7_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc7_52: %OptionalStorage.type = facet_value %i32.loc7_49, (constants.%OptionalStorage.impl_witness.617) [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %.loc7_52.2: %OptionalStorage.type = converted %i32.loc7_49, %OptionalStorage.facet.loc7_52 [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %Optional.loc7_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.fef) [concrete = constants.%Optional.23a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.23a = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsLe.decl: %IsLe.type = fn_decl @IsLe [concrete = constants.%IsLe] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.84d = value_param_pattern [concrete = constants.%a.param_patt.adb]
// CHECK:STDOUT:     %a.patt: %pattern_type.84d = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.2ed]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.84d = value_param_pattern [concrete = constants.%b.param_patt.974]
// CHECK:STDOUT:     %b.patt: %pattern_type.84d = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.6af]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc8_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc8_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc8_58.2: Core.Form = init_form %.loc8_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.23a = value_param call_param0
// CHECK:STDOUT:     %.loc8_29.1: type = splice_block %Optional.loc8_29 [concrete = constants.%Optional.23a] {
// CHECK:STDOUT:       %Core.ref.loc8_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc8_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc8_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc8_29: %OptionalStorage.type = facet_value %i32.loc8_26, (constants.%OptionalStorage.impl_witness.617) [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %.loc8_29.2: %OptionalStorage.type = converted %i32.loc8_26, %OptionalStorage.facet.loc8_29 [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %Optional.loc8_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.fef) [concrete = constants.%Optional.23a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.23a = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.23a = value_param call_param1
// CHECK:STDOUT:     %.loc8_52.1: type = splice_block %Optional.loc8_52 [concrete = constants.%Optional.23a] {
// CHECK:STDOUT:       %Core.ref.loc8_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc8_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc8_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc8_52: %OptionalStorage.type = facet_value %i32.loc8_49, (constants.%OptionalStorage.impl_witness.617) [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %.loc8_52.2: %OptionalStorage.type = converted %i32.loc8_49, %OptionalStorage.facet.loc8_52 [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %Optional.loc8_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.fef) [concrete = constants.%Optional.23a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.23a = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsGt.decl: %IsGt.type = fn_decl @IsGt [concrete = constants.%IsGt] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.84d = value_param_pattern [concrete = constants.%a.param_patt.adb]
// CHECK:STDOUT:     %a.patt: %pattern_type.84d = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.2ed]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.84d = value_param_pattern [concrete = constants.%b.param_patt.974]
// CHECK:STDOUT:     %b.patt: %pattern_type.84d = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.6af]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc9_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc9_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc9_58.2: Core.Form = init_form %.loc9_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.23a = value_param call_param0
// CHECK:STDOUT:     %.loc9_29.1: type = splice_block %Optional.loc9_29 [concrete = constants.%Optional.23a] {
// CHECK:STDOUT:       %Core.ref.loc9_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc9_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc9_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc9_29: %OptionalStorage.type = facet_value %i32.loc9_26, (constants.%OptionalStorage.impl_witness.617) [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %.loc9_29.2: %OptionalStorage.type = converted %i32.loc9_26, %OptionalStorage.facet.loc9_29 [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %Optional.loc9_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.fef) [concrete = constants.%Optional.23a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.23a = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.23a = value_param call_param1
// CHECK:STDOUT:     %.loc9_52.1: type = splice_block %Optional.loc9_52 [concrete = constants.%Optional.23a] {
// CHECK:STDOUT:       %Core.ref.loc9_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc9_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc9_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc9_52: %OptionalStorage.type = facet_value %i32.loc9_49, (constants.%OptionalStorage.impl_witness.617) [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %.loc9_52.2: %OptionalStorage.type = converted %i32.loc9_49, %OptionalStorage.facet.loc9_52 [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %Optional.loc9_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.fef) [concrete = constants.%Optional.23a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.23a = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsGe.decl: %IsGe.type = fn_decl @IsGe [concrete = constants.%IsGe] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.84d = value_param_pattern [concrete = constants.%a.param_patt.adb]
// CHECK:STDOUT:     %a.patt: %pattern_type.84d = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.2ed]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.84d = value_param_pattern [concrete = constants.%b.param_patt.974]
// CHECK:STDOUT:     %b.patt: %pattern_type.84d = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.6af]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc10_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc10_58.2: Core.Form = init_form %.loc10_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.23a = value_param call_param0
// CHECK:STDOUT:     %.loc10_29.1: type = splice_block %Optional.loc10_29 [concrete = constants.%Optional.23a] {
// CHECK:STDOUT:       %Core.ref.loc10_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc10_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc10_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc10_29: %OptionalStorage.type = facet_value %i32.loc10_26, (constants.%OptionalStorage.impl_witness.617) [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %.loc10_29.2: %OptionalStorage.type = converted %i32.loc10_26, %OptionalStorage.facet.loc10_29 [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %Optional.loc10_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.fef) [concrete = constants.%Optional.23a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.23a = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.23a = value_param call_param1
// CHECK:STDOUT:     %.loc10_52.1: type = splice_block %Optional.loc10_52 [concrete = constants.%Optional.23a] {
// CHECK:STDOUT:       %Core.ref.loc10_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc10_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc10_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc10_52: %OptionalStorage.type = facet_value %i32.loc10_49, (constants.%OptionalStorage.impl_witness.617) [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %.loc10_52.2: %OptionalStorage.type = converted %i32.loc10_49, %OptionalStorage.facet.loc10_52 [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:       %Optional.loc10_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.fef) [concrete = constants.%Optional.23a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.23a = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_29.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_29.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsEq(%a.param: %Optional.23a, %b.param: %Optional.23a) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.23a = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.23a = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.055 = impl_witness_access constants.%EqWith.impl_witness.c5b, element0 [concrete = constants.%Optional.as.EqWith.impl.Equal.f92]
// CHECK:STDOUT:   %bound_method.loc5_74.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %facet_value.loc5_74.1: %facet_type.a10 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%EqWith.impl_witness.5b6) [concrete = constants.%facet_value.e74]
// CHECK:STDOUT:   %.loc5_74.1: %facet_type.a10 = converted constants.%i32, %facet_value.loc5_74.1 [concrete = constants.%facet_value.e74]
// CHECK:STDOUT:   %facet_value.loc5_74.2: %facet_type.a10 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%EqWith.impl_witness.5b6) [concrete = constants.%facet_value.e74]
// CHECK:STDOUT:   %.loc5_74.2: %facet_type.a10 = converted constants.%i32, %facet_value.loc5_74.2 [concrete = constants.%facet_value.e74]
// CHECK:STDOUT:   %facet_value.loc5_74.3: %facet_type.a10 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%EqWith.impl_witness.5b6) [concrete = constants.%facet_value.e74]
// CHECK:STDOUT:   %.loc5_74.3: %facet_type.a10 = converted constants.%i32, %facet_value.loc5_74.3 [concrete = constants.%facet_value.e74]
// CHECK:STDOUT:   %facet_value.loc5_74.4: %facet_type.a10 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%EqWith.impl_witness.5b6) [concrete = constants.%facet_value.e74]
// CHECK:STDOUT:   %.loc5_74.4: %facet_type.a10 = converted constants.%i32, %facet_value.loc5_74.4 [concrete = constants.%facet_value.e74]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.EqWith.impl.Equal(constants.%facet_value.e74) [concrete = constants.%Optional.as.EqWith.impl.Equal.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc5_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsNe(%a.param: %Optional.23a, %b.param: %Optional.23a) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.23a = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.23a = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1: %.a0f = impl_witness_access constants.%EqWith.impl_witness.c5b, element1 [concrete = constants.%Optional.as.EqWith.impl.NotEqual.4c9]
// CHECK:STDOUT:   %bound_method.loc6_74.1: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   %facet_value.loc6_74.1: %facet_type.a10 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%EqWith.impl_witness.5b6) [concrete = constants.%facet_value.e74]
// CHECK:STDOUT:   %.loc6_74.1: %facet_type.a10 = converted constants.%i32, %facet_value.loc6_74.1 [concrete = constants.%facet_value.e74]
// CHECK:STDOUT:   %facet_value.loc6_74.2: %facet_type.a10 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%EqWith.impl_witness.5b6) [concrete = constants.%facet_value.e74]
// CHECK:STDOUT:   %.loc6_74.2: %facet_type.a10 = converted constants.%i32, %facet_value.loc6_74.2 [concrete = constants.%facet_value.e74]
// CHECK:STDOUT:   %facet_value.loc6_74.3: %facet_type.a10 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%EqWith.impl_witness.5b6) [concrete = constants.%facet_value.e74]
// CHECK:STDOUT:   %.loc6_74.3: %facet_type.a10 = converted constants.%i32, %facet_value.loc6_74.3 [concrete = constants.%facet_value.e74]
// CHECK:STDOUT:   %facet_value.loc6_74.4: %facet_type.a10 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%EqWith.impl_witness.5b6) [concrete = constants.%facet_value.e74]
// CHECK:STDOUT:   %.loc6_74.4: %facet_type.a10 = converted constants.%i32, %facet_value.loc6_74.4 [concrete = constants.%facet_value.e74]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem1, @Optional.as.EqWith.impl.NotEqual(constants.%facet_value.e74) [concrete = constants.%Optional.as.EqWith.impl.NotEqual.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.call: init bool = call %bound_method.loc6_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.EqWith.impl.NotEqual.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsLt(%a.param: %Optional.23a, %b.param: %Optional.23a) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.23a = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.23a = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.2f8 = impl_witness_access constants.%OrderedWith.impl_witness.eac, element0 [concrete = constants.%Optional.as.OrderedWith.impl.Less.76c]
// CHECK:STDOUT:   %bound_method.loc7_74.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %facet_value.loc7_74.1: %facet_type.041 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%OrderedWith.impl_witness.51a) [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %.loc7_74.1: %facet_type.041 = converted constants.%i32, %facet_value.loc7_74.1 [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %facet_value.loc7_74.2: %facet_type.041 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%OrderedWith.impl_witness.51a) [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %.loc7_74.2: %facet_type.041 = converted constants.%i32, %facet_value.loc7_74.2 [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %facet_value.loc7_74.3: %facet_type.041 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%OrderedWith.impl_witness.51a) [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %.loc7_74.3: %facet_type.041 = converted constants.%i32, %facet_value.loc7_74.3 [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %facet_value.loc7_74.4: %facet_type.041 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%OrderedWith.impl_witness.51a) [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %.loc7_74.4: %facet_type.041 = converted constants.%i32, %facet_value.loc7_74.4 [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.OrderedWith.impl.Less(constants.%facet_value.05b) [concrete = constants.%Optional.as.OrderedWith.impl.Less.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.call: init bool = call %bound_method.loc7_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.OrderedWith.impl.Less.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsLe(%a.param: %Optional.23a, %b.param: %Optional.23a) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.23a = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.23a = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1: %.392 = impl_witness_access constants.%OrderedWith.impl_witness.eac, element1 [concrete = constants.%Optional.as.OrderedWith.impl.LessOrEquivalent.556]
// CHECK:STDOUT:   %bound_method.loc8_74.1: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   %facet_value.loc8_74.1: %facet_type.041 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%OrderedWith.impl_witness.51a) [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %.loc8_74.1: %facet_type.041 = converted constants.%i32, %facet_value.loc8_74.1 [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %facet_value.loc8_74.2: %facet_type.041 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%OrderedWith.impl_witness.51a) [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %.loc8_74.2: %facet_type.041 = converted constants.%i32, %facet_value.loc8_74.2 [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %facet_value.loc8_74.3: %facet_type.041 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%OrderedWith.impl_witness.51a) [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %.loc8_74.3: %facet_type.041 = converted constants.%i32, %facet_value.loc8_74.3 [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %facet_value.loc8_74.4: %facet_type.041 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%OrderedWith.impl_witness.51a) [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %.loc8_74.4: %facet_type.041 = converted constants.%i32, %facet_value.loc8_74.4 [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem1, @Optional.as.OrderedWith.impl.LessOrEquivalent(constants.%facet_value.05b) [concrete = constants.%Optional.as.OrderedWith.impl.LessOrEquivalent.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.call: init bool = call %bound_method.loc8_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.OrderedWith.impl.LessOrEquivalent.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsGt(%a.param: %Optional.23a, %b.param: %Optional.23a) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.23a = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.23a = name_ref b, %b
// CHECK:STDOUT:   %impl.elem2: %.53f = impl_witness_access constants.%OrderedWith.impl_witness.eac, element2 [concrete = constants.%Optional.as.OrderedWith.impl.Greater.b2f]
// CHECK:STDOUT:   %bound_method.loc9_74.1: <bound method> = bound_method %a.ref, %impl.elem2
// CHECK:STDOUT:   %facet_value.loc9_74.1: %facet_type.041 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%OrderedWith.impl_witness.51a) [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %.loc9_74.1: %facet_type.041 = converted constants.%i32, %facet_value.loc9_74.1 [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %facet_value.loc9_74.2: %facet_type.041 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%OrderedWith.impl_witness.51a) [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %.loc9_74.2: %facet_type.041 = converted constants.%i32, %facet_value.loc9_74.2 [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %facet_value.loc9_74.3: %facet_type.041 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%OrderedWith.impl_witness.51a) [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %.loc9_74.3: %facet_type.041 = converted constants.%i32, %facet_value.loc9_74.3 [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %facet_value.loc9_74.4: %facet_type.041 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%OrderedWith.impl_witness.51a) [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %.loc9_74.4: %facet_type.041 = converted constants.%i32, %facet_value.loc9_74.4 [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem2, @Optional.as.OrderedWith.impl.Greater(constants.%facet_value.05b) [concrete = constants.%Optional.as.OrderedWith.impl.Greater.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.call: init bool = call %bound_method.loc9_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.OrderedWith.impl.Greater.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsGe(%a.param: %Optional.23a, %b.param: %Optional.23a) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.23a = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.23a = name_ref b, %b
// CHECK:STDOUT:   %impl.elem3: %.f74 = impl_witness_access constants.%OrderedWith.impl_witness.eac, element3 [concrete = constants.%Optional.as.OrderedWith.impl.GreaterOrEquivalent.967]
// CHECK:STDOUT:   %bound_method.loc10_74.1: <bound method> = bound_method %a.ref, %impl.elem3
// CHECK:STDOUT:   %facet_value.loc10_74.1: %facet_type.041 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%OrderedWith.impl_witness.51a) [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %.loc10_74.1: %facet_type.041 = converted constants.%i32, %facet_value.loc10_74.1 [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %facet_value.loc10_74.2: %facet_type.041 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%OrderedWith.impl_witness.51a) [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %.loc10_74.2: %facet_type.041 = converted constants.%i32, %facet_value.loc10_74.2 [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %facet_value.loc10_74.3: %facet_type.041 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%OrderedWith.impl_witness.51a) [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %.loc10_74.3: %facet_type.041 = converted constants.%i32, %facet_value.loc10_74.3 [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %facet_value.loc10_74.4: %facet_type.041 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.617, constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%OrderedWith.impl_witness.51a) [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %.loc10_74.4: %facet_type.041 = converted constants.%i32, %facet_value.loc10_74.4 [concrete = constants.%facet_value.05b]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem3, @Optional.as.OrderedWith.impl.GreaterOrEquivalent(constants.%facet_value.05b) [concrete = constants.%Optional.as.OrderedWith.impl.GreaterOrEquivalent.specific_fn]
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
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.740: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Other, %Self.98a) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.c66: %EqWith.WithSelf.Equal.type.740 = struct_value () [symbolic]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %BitAndWith.type.a06: type = generic_interface_type @BitAndWith [concrete]
// CHECK:STDOUT:   %BitAndWith.generic: %BitAndWith.type.a06 = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndWith.type.968: type = facet_type <@BitAndWith, @BitAndWith(type)> [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness: <witness> = impl_witness imports.%BitAndWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %BitAndWith.facet: %BitAndWith.type.968 = facet_value type, (%BitAndWith.impl_witness) [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.d49: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(type, %BitAndWith.facet) [concrete]
// CHECK:STDOUT:   %.c76: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.d49, %BitAndWith.facet [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.type: type = fn_type @type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op: %type.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound.a7e: <bound method> = bound_method %Eq.type, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type.2d2: type = facet_type <@Copy & @Eq> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound.953: <bound method> = bound_method %facet_type.2d2, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type.3ac: type = facet_type <@Copy & @Eq & @Destroy> [concrete]
// CHECK:STDOUT:   %pattern_type.94d: type = pattern_type %facet_type.3ac [concrete]
// CHECK:STDOUT:   %T.patt.441: %pattern_type.94d = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.995: %facet_type.3ac = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.0b9: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.579: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.6a5: %T.as_type.as.OptionalStorage.impl.Has.type.579 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.e22: <witness> = lookup_impl_witness %DefaultOptionalStorage.0b9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.dd6: <witness> = lookup_impl_witness %DefaultOptionalStorage.0b9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.272: %Destroy.type = facet_value %DefaultOptionalStorage.0b9, (%DestroyImpl.lookup_impl_witness.dd6, %SubobjectDestroy.lookup_impl_witness.e22) [symbolic]
// CHECK:STDOUT:   %T.as_type.3cd: type = facet_access_type %T.995 [symbolic]
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness.5df: <witness> = lookup_impl_witness %T.995, @OptionalStorage [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.6ab: <witness> = lookup_impl_witness %T.995, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.82d: <witness> = lookup_impl_witness %T.995, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %OptionalStorage.facet.968: %OptionalStorage.type = facet_value %T.as_type.3cd, (%OptionalStorage.lookup_impl_witness.5df) [symbolic]
// CHECK:STDOUT:   %Optional.eac: type = class_type @Optional, @Optional(%OptionalStorage.facet.968) [symbolic]
// CHECK:STDOUT:   %pattern_type.58f: type = pattern_type %Optional.eac [symbolic]
// CHECK:STDOUT:   %a.param_patt.f44: %pattern_type.58f = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.0a2: %pattern_type.58f = wrapper_binding_pattern a, %a.param_patt.f44 [symbolic]
// CHECK:STDOUT:   %b.param_patt.d04: %pattern_type.58f = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.a4b: %pattern_type.58f = wrapper_binding_pattern b, %b.param_patt.d04 [symbolic]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Same.type: type = fn_type @Same [concrete]
// CHECK:STDOUT:   %Same: %Same.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.b1c: <witness> = require_complete_type %Optional.eac [symbolic]
// CHECK:STDOUT:   %EqWith.type.26e: type = facet_type <@EqWith, @EqWith(%Optional.eac)> [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.279: type = assoc_entity_type @EqWith, @EqWith(%Optional.eac) [symbolic]
// CHECK:STDOUT:   %assoc0.d3e: %EqWith.assoc_type.279 = assoc_entity element0, imports.%Core.import_ref.73d [symbolic]
// CHECK:STDOUT:   %require_complete.c92: <witness> = require_complete_type %EqWith.type.26e [symbolic]
// CHECK:STDOUT:   %assoc0.1aa893.3: %EqWith.assoc_type.92e = assoc_entity element0, imports.%Core.import_ref.743162.3 [symbolic]
// CHECK:STDOUT:   %facet_type.4db: type = facet_type <@OptionalStorage & @Eq & @Destroy> [concrete]
// CHECK:STDOUT:   %T.d3ec: %facet_type.4db = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.61e: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%T.d3ec) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.5f8: %Optional.as.EqWith.impl.Equal.type.61e = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness.557: <witness> = lookup_impl_witness %T.995, @EqWith, @EqWith(%T.as_type.3cd) [symbolic]
// CHECK:STDOUT:   %facet_value.fed: %facet_type.4db = facet_value %T.as_type.3cd, (%EqWith.lookup_impl_witness.557, %DestroyImpl.lookup_impl_witness.6ab, %SubobjectDestroy.lookup_impl_witness.82d, %OptionalStorage.lookup_impl_witness.5df) [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.25f: <witness> = impl_witness imports.%EqWith.impl_witness_table.0fa, @Optional.as.EqWith.impl(%facet_value.fed) [symbolic]
// CHECK:STDOUT:   %EqWith.facet.216: %EqWith.type.26e = facet_value %Optional.eac, (%EqWith.impl_witness.25f) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ab0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.eac, %EqWith.facet.216) [symbolic]
// CHECK:STDOUT:   %.d8d5: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ab0, %EqWith.facet.216 [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.ff8: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value.fed) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.280: %Optional.as.EqWith.impl.Equal.type.ff8 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn.6e1: <specific function> = specific_function %Optional.as.EqWith.impl.Equal.280, @Optional.as.EqWith.impl.Equal(%facet_value.fed) [symbolic]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.30c: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_32.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.db6: %SubobjectDestroy.type = facet_value %i64, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.625: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.db6) [concrete]
// CHECK:STDOUT:   %facet_value.e77: %facet_type.130 = facet_value %i64, (%Copy.impl_witness.30c, %DestroyImpl.impl_witness.625, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.d6a: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.e77) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.756: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.36f, @T.as_type.as.OptionalStorage.impl(%facet_value.e77) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.186: %OptionalStorage.type = facet_value %i64, (%OptionalStorage.impl_witness.756) [concrete]
// CHECK:STDOUT:   %Optional.640: type = class_type @Optional, @Optional(%OptionalStorage.facet.186) [concrete]
// CHECK:STDOUT:   %pattern_type.197: type = pattern_type %Optional.640 [concrete]
// CHECK:STDOUT:   %a.param_patt.0b2: %pattern_type.197 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.8b5: %pattern_type.197 = wrapper_binding_pattern a, %a.param_patt.0b2 [concrete]
// CHECK:STDOUT:   %UseSame.type: type = fn_type @UseSame [concrete]
// CHECK:STDOUT:   %UseSame: %UseSame.type = struct_value () [concrete]
// CHECK:STDOUT:   %complete_type.1a4: <witness> = complete_type_witness %DefaultOptionalStorage.d6a [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.1cb: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.6da(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.4d5: %Int.as.EqWith.impl.Equal.type.1cb = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.3c5: <witness> = impl_witness imports.%EqWith.impl_witness_table.a10, @Int.as.EqWith.impl.6da(%int_64, %int_64) [concrete]
// CHECK:STDOUT:   %facet_value.c8f: %facet_type.3ac = facet_value %i64, (%EqWith.impl_witness.3c5, %Copy.impl_witness.30c, %DestroyImpl.impl_witness.625, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %b.param_patt.4e2: %pattern_type.197 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.489: %pattern_type.197 = wrapper_binding_pattern b, %b.param_patt.4e2 [concrete]
// CHECK:STDOUT:   %Same.specific_fn: <specific function> = specific_function %Same, @Same(%facet_value.c8f) [concrete]
// CHECK:STDOUT:   %EqWith.type.498: type = facet_type <@EqWith, @EqWith(%Optional.640)> [concrete]
// CHECK:STDOUT:   %EqWith.assoc_type.32c: type = assoc_entity_type @EqWith, @EqWith(%Optional.640) [concrete]
// CHECK:STDOUT:   %assoc0.f5d: %EqWith.assoc_type.32c = assoc_entity element0, imports.%Core.import_ref.73d [concrete]
// CHECK:STDOUT:   %complete_type.94d: <witness> = complete_type_witness %EqWith.type.498 [concrete]
// CHECK:STDOUT:   %facet_value.4aa: %facet_type.4db = facet_value %i64, (%EqWith.impl_witness.3c5, %DestroyImpl.impl_witness.625, %custom_witness.b80ef6.3, %OptionalStorage.impl_witness.756) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.5f9: <witness> = impl_witness imports.%EqWith.impl_witness_table.0fa, @Optional.as.EqWith.impl(%facet_value.4aa) [concrete]
// CHECK:STDOUT:   %EqWith.facet.0cd: %EqWith.type.498 = facet_value %Optional.640, (%EqWith.impl_witness.5f9) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.8a8: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.640, %EqWith.facet.0cd) [concrete]
// CHECK:STDOUT:   %.dac: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.8a8, %EqWith.facet.0cd [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.eb1: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value.4aa) [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.38f: %Optional.as.EqWith.impl.Equal.type.eb1 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn.a2c: <specific function> = specific_function %Optional.as.EqWith.impl.Equal.38f, @Optional.as.EqWith.impl.Equal(%facet_value.4aa) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.fc7: @EqWith.WithSelf.%EqWith.assoc_type (%EqWith.assoc_type.92e) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%assoc0 (constants.%assoc0.1aa893.3)]
// CHECK:STDOUT:   %Core.import_ref.73d: @EqWith.WithSelf.%EqWith.WithSelf.Equal.type (%EqWith.WithSelf.Equal.type.740) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%EqWith.WithSelf.Equal (constants.%EqWith.WithSelf.Equal.c66)]
// CHECK:STDOUT:   %Core.Copy.e5d: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.BitAndWith: %BitAndWith.type.a06 = import_ref Core//prelude/operators/bitwise, BitAndWith, loaded [concrete = constants.%BitAndWith.generic]
// CHECK:STDOUT:   %Core.import_ref.992 = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9c3: %type.as.BitAndWith.impl.Op.type = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table = impl_witness_table (%Core.import_ref.992, %Core.import_ref.9c3), @type.as.BitAndWith.impl [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.ee6: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.272)]
// CHECK:STDOUT:   %Core.import_ref.ef8 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.16e = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.1ea: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.579) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.6a5)]
// CHECK:STDOUT:   %Core.import_ref.3cf = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.0cd = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.36f = impl_witness_table (%Core.import_ref.ee6, %Core.import_ref.ef8, %Core.import_ref.16e, %Core.import_ref.1ea, %Core.import_ref.3cf, %Core.import_ref.0cd), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.743162.3 = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.041: @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal.type (%Optional.as.EqWith.impl.Equal.type.61e) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.5f8)]
// CHECK:STDOUT:   %Core.import_ref.cc6 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.0fa = impl_witness_table (%Core.import_ref.041, %Core.import_ref.cc6), @Optional.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.import_ref.56a = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.56a), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.b6c: @Int.as.EqWith.impl.6da.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.1cb) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.6da.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.4d5)]
// CHECK:STDOUT:   %Core.import_ref.07d = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a10 = impl_witness_table (%Core.import_ref.b6c, %Core.import_ref.07d), @Int.as.EqWith.impl.6da [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Same.decl: %Same.type = fn_decl @Same [concrete = constants.%Same] {
// CHECK:STDOUT:     %T.patt.loc5_10.1: %pattern_type.94d = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_10.2 (constants.%T.patt.441)]
// CHECK:STDOUT:     %a.param_patt.loc5_49.1: @Same.%pattern_type (%pattern_type.58f) = value_param_pattern [symbolic = %a.param_patt.loc5_49.2 (constants.%a.param_patt.f44)]
// CHECK:STDOUT:     %a.patt.loc5_49.1: @Same.%pattern_type (%pattern_type.58f) = wrapper_binding_pattern a, %a.param_patt.loc5_49.1 [symbolic = %a.patt.loc5_49.2 (constants.%a.patt.0a2)]
// CHECK:STDOUT:     %b.param_patt.loc6_49.1: @Same.%pattern_type (%pattern_type.58f) = value_param_pattern [symbolic = %b.param_patt.loc6_49.2 (constants.%b.param_patt.d04)]
// CHECK:STDOUT:     %b.patt.loc6_49.1: @Same.%pattern_type (%pattern_type.58f) = wrapper_binding_pattern b, %b.param_patt.loc6_49.1 [symbolic = %b.patt.loc6_49.2 (constants.%b.patt.a4b)]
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
// CHECK:STDOUT:       %impl.elem1.loc5_20: %.c76 = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method.loc5_20: <bound method> = bound_method %Eq.ref, %impl.elem1.loc5_20 [concrete = constants.%type.as.BitAndWith.impl.Op.bound.a7e]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call.loc5_20: init type = call %bound_method.loc5_20(%Eq.ref, %Copy.ref) [concrete = constants.%facet_type.2d2]
// CHECK:STDOUT:       %Core.ref.loc5_34: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Destroy.ref: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:       %impl.elem1.loc5_32: %.c76 = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method.loc5_32: <bound method> = bound_method %type.as.BitAndWith.impl.Op.call.loc5_20, %impl.elem1.loc5_32 [concrete = constants.%type.as.BitAndWith.impl.Op.bound.953]
// CHECK:STDOUT:       %.loc5_20.1: type = value_of_initializer %type.as.BitAndWith.impl.Op.call.loc5_20 [concrete = constants.%facet_type.2d2]
// CHECK:STDOUT:       %.loc5_20.2: type = converted %type.as.BitAndWith.impl.Op.call.loc5_20, %.loc5_20.1 [concrete = constants.%facet_type.2d2]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call.loc5_32: init type = call %bound_method.loc5_32(%.loc5_20.2, %Destroy.ref) [concrete = constants.%facet_type.3ac]
// CHECK:STDOUT:       %.loc5_32.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call.loc5_32 [concrete = constants.%facet_type.3ac]
// CHECK:STDOUT:       %.loc5_32.3: type = converted %type.as.BitAndWith.impl.Op.call.loc5_32, %.loc5_32.2 [concrete = constants.%facet_type.3ac]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc5_10.2: %facet_type.3ac = symbolic_binding T, 0 [symbolic = %T.loc5_10.1 (constants.%T.995)]
// CHECK:STDOUT:     %a.param: @Same.%Optional.loc5_66.1 (%Optional.eac) = value_param call_param0
// CHECK:STDOUT:     %.loc5_66.1: type = splice_block %Optional.loc5_66.2 [symbolic = %Optional.loc5_66.1 (constants.%Optional.eac)] {
// CHECK:STDOUT:       %Core.ref.loc5_51: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc5: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %T.ref.loc5: %facet_type.3ac = name_ref T, %T.loc5_10.2 [symbolic = %T.loc5_10.1 (constants.%T.995)]
// CHECK:STDOUT:       %T.as_type.loc5_66.2: type = facet_access_type %T.ref.loc5 [symbolic = %T.as_type.loc5_66.1 (constants.%T.as_type.3cd)]
// CHECK:STDOUT:       %OptionalStorage.facet.loc5_66.2: %OptionalStorage.type = facet_value %T.as_type.loc5_66.2, (constants.%OptionalStorage.lookup_impl_witness.5df) [symbolic = %OptionalStorage.facet.loc5_66.1 (constants.%OptionalStorage.facet.968)]
// CHECK:STDOUT:       %.loc5_66.2: %OptionalStorage.type = converted %T.ref.loc5, %OptionalStorage.facet.loc5_66.2 [symbolic = %OptionalStorage.facet.loc5_66.1 (constants.%OptionalStorage.facet.968)]
// CHECK:STDOUT:       %Optional.loc5_66.2: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.968) [symbolic = %Optional.loc5_66.1 (constants.%Optional.eac)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: @Same.%Optional.loc5_66.1 (%Optional.eac) = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: @Same.%Optional.loc5_66.1 (%Optional.eac) = value_param call_param1
// CHECK:STDOUT:     %.loc6_66.1: type = splice_block %Optional.loc6 [symbolic = %Optional.loc5_66.1 (constants.%Optional.eac)] {
// CHECK:STDOUT:       %Core.ref.loc6: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc6: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %T.ref.loc6: %facet_type.3ac = name_ref T, %T.loc5_10.2 [symbolic = %T.loc5_10.1 (constants.%T.995)]
// CHECK:STDOUT:       %T.as_type.loc6: type = facet_access_type %T.ref.loc6 [symbolic = %T.as_type.loc5_66.1 (constants.%T.as_type.3cd)]
// CHECK:STDOUT:       %OptionalStorage.facet.loc6: %OptionalStorage.type = facet_value %T.as_type.loc6, (constants.%OptionalStorage.lookup_impl_witness.5df) [symbolic = %OptionalStorage.facet.loc5_66.1 (constants.%OptionalStorage.facet.968)]
// CHECK:STDOUT:       %.loc6_66.2: %OptionalStorage.type = converted %T.ref.loc6, %OptionalStorage.facet.loc6 [symbolic = %OptionalStorage.facet.loc5_66.1 (constants.%OptionalStorage.facet.968)]
// CHECK:STDOUT:       %Optional.loc6: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.968) [symbolic = %Optional.loc5_66.1 (constants.%Optional.eac)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: @Same.%Optional.loc5_66.1 (%Optional.eac) = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %UseSame.decl: %UseSame.type = fn_decl @UseSame [concrete = constants.%UseSame] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.197 = value_param_pattern [concrete = constants.%a.param_patt.0b2]
// CHECK:STDOUT:     %a.patt: %pattern_type.197 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.8b5]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc10_38.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_38.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc10_38.2: Core.Form = init_form %.loc10_38.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.640 = value_param call_param0
// CHECK:STDOUT:     %.loc10_32.1: type = splice_block %Optional [concrete = constants.%Optional.640] {
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %OptionalStorage.facet: %OptionalStorage.type = facet_value %i64, (constants.%OptionalStorage.impl_witness.756) [concrete = constants.%OptionalStorage.facet.186]
// CHECK:STDOUT:       %.loc10_32.2: %OptionalStorage.type = converted %i64, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.186]
// CHECK:STDOUT:       %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.186) [concrete = constants.%Optional.640]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.640 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param1
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Same(%T.loc5_10.2: %facet_type.3ac) {
// CHECK:STDOUT:   %T.patt.loc5_10.2: %pattern_type.94d = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_10.2 (constants.%T.patt.441)]
// CHECK:STDOUT:   %T.loc5_10.1: %facet_type.3ac = symbolic_binding T, 0 [symbolic = %T.loc5_10.1 (constants.%T.995)]
// CHECK:STDOUT:   %T.as_type.loc5_66.1: type = facet_access_type %T.loc5_10.1 [symbolic = %T.as_type.loc5_66.1 (constants.%T.as_type.3cd)]
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_10.1, @OptionalStorage [symbolic = %OptionalStorage.lookup_impl_witness (constants.%OptionalStorage.lookup_impl_witness.5df)]
// CHECK:STDOUT:   %OptionalStorage.facet.loc5_66.1: %OptionalStorage.type = facet_value %T.as_type.loc5_66.1, (%OptionalStorage.lookup_impl_witness) [symbolic = %OptionalStorage.facet.loc5_66.1 (constants.%OptionalStorage.facet.968)]
// CHECK:STDOUT:   %Optional.loc5_66.1: type = class_type @Optional, @Optional(%OptionalStorage.facet.loc5_66.1) [symbolic = %Optional.loc5_66.1 (constants.%Optional.eac)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Optional.loc5_66.1 [symbolic = %pattern_type (constants.%pattern_type.58f)]
// CHECK:STDOUT:   %a.param_patt.loc5_49.2: @Same.%pattern_type (%pattern_type.58f) = value_param_pattern [symbolic = %a.param_patt.loc5_49.2 (constants.%a.param_patt.f44)]
// CHECK:STDOUT:   %a.patt.loc5_49.2: @Same.%pattern_type (%pattern_type.58f) = wrapper_binding_pattern a, %a.param_patt.loc5_49.2 [symbolic = %a.patt.loc5_49.2 (constants.%a.patt.0a2)]
// CHECK:STDOUT:   %b.param_patt.loc6_49.2: @Same.%pattern_type (%pattern_type.58f) = value_param_pattern [symbolic = %b.param_patt.loc6_49.2 (constants.%b.param_patt.d04)]
// CHECK:STDOUT:   %b.patt.loc6_49.2: @Same.%pattern_type (%pattern_type.58f) = wrapper_binding_pattern b, %b.param_patt.loc6_49.2 [symbolic = %b.patt.loc6_49.2 (constants.%b.patt.a4b)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5: <witness> = require_complete_type %Optional.loc5_66.1 [symbolic = %require_complete.loc5 (constants.%require_complete.b1c)]
// CHECK:STDOUT:   %EqWith.type.loc7_12.2: type = facet_type <@EqWith, @EqWith(%Optional.loc5_66.1)> [symbolic = %EqWith.type.loc7_12.2 (constants.%EqWith.type.26e)]
// CHECK:STDOUT:   %require_complete.loc7: <witness> = require_complete_type %EqWith.type.loc7_12.2 [symbolic = %require_complete.loc7 (constants.%require_complete.c92)]
// CHECK:STDOUT:   %EqWith.assoc_type: type = assoc_entity_type @EqWith, @EqWith(%Optional.loc5_66.1) [symbolic = %EqWith.assoc_type (constants.%EqWith.assoc_type.279)]
// CHECK:STDOUT:   %assoc0: @Same.%EqWith.assoc_type (%EqWith.assoc_type.279) = assoc_entity element0, imports.%Core.import_ref.73d [symbolic = %assoc0 (constants.%assoc0.d3e)]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_10.1, @EqWith, @EqWith(%T.as_type.loc5_66.1) [symbolic = %EqWith.lookup_impl_witness (constants.%EqWith.lookup_impl_witness.557)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_10.1, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.6ab)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_10.1, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.82d)]
// CHECK:STDOUT:   %facet_value.loc7_12.5: %facet_type.4db = facet_value %T.as_type.loc5_66.1, (%EqWith.lookup_impl_witness, %DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness, %OptionalStorage.lookup_impl_witness) [symbolic = %facet_value.loc7_12.5 (constants.%facet_value.fed)]
// CHECK:STDOUT:   %EqWith.impl_witness: <witness> = impl_witness imports.%EqWith.impl_witness_table.0fa, @Optional.as.EqWith.impl(%facet_value.loc7_12.5) [symbolic = %EqWith.impl_witness (constants.%EqWith.impl_witness.25f)]
// CHECK:STDOUT:   %EqWith.facet: @Same.%EqWith.type.loc7_12.2 (%EqWith.type.26e) = facet_value %Optional.loc5_66.1, (%EqWith.impl_witness) [symbolic = %EqWith.facet (constants.%EqWith.facet.216)]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.loc5_66.1, %EqWith.facet) [symbolic = %EqWith.WithSelf.Equal.type (constants.%EqWith.WithSelf.Equal.type.ab0)]
// CHECK:STDOUT:   %.loc7_12.6: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type, %EqWith.facet [symbolic = %.loc7_12.6 (constants.%.d8d5)]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value.loc7_12.5) [symbolic = %Optional.as.EqWith.impl.Equal.type (constants.%Optional.as.EqWith.impl.Equal.type.ff8)]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal: @Same.%Optional.as.EqWith.impl.Equal.type (%Optional.as.EqWith.impl.Equal.type.ff8) = struct_value () [symbolic = %Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.280)]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl.Equal(%facet_value.loc7_12.5) [symbolic = %Optional.as.EqWith.impl.Equal.specific_fn (constants.%Optional.as.EqWith.impl.Equal.specific_fn.6e1)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @Same.%Optional.loc5_66.1 (%Optional.eac), %b.param: @Same.%Optional.loc5_66.1 (%Optional.eac)) -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @Same.%Optional.loc5_66.1 (%Optional.eac) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @Same.%Optional.loc5_66.1 (%Optional.eac) = name_ref b, %b
// CHECK:STDOUT:     %EqWith.type.loc7_12.1: type = facet_type <@EqWith, @EqWith(constants.%Optional.eac)> [symbolic = %EqWith.type.loc7_12.2 (constants.%EqWith.type.26e)]
// CHECK:STDOUT:     %.loc7_12.1: @Same.%EqWith.assoc_type (%EqWith.assoc_type.279) = specific_constant imports.%Core.import_ref.fc7, @EqWith.WithSelf(constants.%Optional.eac, constants.%Self.98a) [symbolic = %assoc0 (constants.%assoc0.d3e)]
// CHECK:STDOUT:     %Equal.ref: @Same.%EqWith.assoc_type (%EqWith.assoc_type.279) = name_ref Equal, %.loc7_12.1 [symbolic = %assoc0 (constants.%assoc0.d3e)]
// CHECK:STDOUT:     %impl.elem0: @Same.%.loc7_12.6 (%.d8d5) = impl_witness_access constants.%EqWith.impl_witness.25f, element0 [symbolic = %Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.280)]
// CHECK:STDOUT:     %bound_method.loc7_12.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:     %facet_value.loc7_12.1: %facet_type.4db = facet_value constants.%T.as_type.3cd, (constants.%EqWith.lookup_impl_witness.557, constants.%DestroyImpl.lookup_impl_witness.6ab, constants.%SubobjectDestroy.lookup_impl_witness.82d, constants.%OptionalStorage.lookup_impl_witness.5df) [symbolic = %facet_value.loc7_12.5 (constants.%facet_value.fed)]
// CHECK:STDOUT:     %.loc7_12.2: %facet_type.4db = converted constants.%T.as_type.3cd, %facet_value.loc7_12.1 [symbolic = %facet_value.loc7_12.5 (constants.%facet_value.fed)]
// CHECK:STDOUT:     %facet_value.loc7_12.2: %facet_type.4db = facet_value constants.%T.as_type.3cd, (constants.%EqWith.lookup_impl_witness.557, constants.%DestroyImpl.lookup_impl_witness.6ab, constants.%SubobjectDestroy.lookup_impl_witness.82d, constants.%OptionalStorage.lookup_impl_witness.5df) [symbolic = %facet_value.loc7_12.5 (constants.%facet_value.fed)]
// CHECK:STDOUT:     %.loc7_12.3: %facet_type.4db = converted constants.%T.as_type.3cd, %facet_value.loc7_12.2 [symbolic = %facet_value.loc7_12.5 (constants.%facet_value.fed)]
// CHECK:STDOUT:     %facet_value.loc7_12.3: %facet_type.4db = facet_value constants.%T.as_type.3cd, (constants.%EqWith.lookup_impl_witness.557, constants.%DestroyImpl.lookup_impl_witness.6ab, constants.%SubobjectDestroy.lookup_impl_witness.82d, constants.%OptionalStorage.lookup_impl_witness.5df) [symbolic = %facet_value.loc7_12.5 (constants.%facet_value.fed)]
// CHECK:STDOUT:     %.loc7_12.4: %facet_type.4db = converted constants.%T.as_type.3cd, %facet_value.loc7_12.3 [symbolic = %facet_value.loc7_12.5 (constants.%facet_value.fed)]
// CHECK:STDOUT:     %facet_value.loc7_12.4: %facet_type.4db = facet_value constants.%T.as_type.3cd, (constants.%EqWith.lookup_impl_witness.557, constants.%DestroyImpl.lookup_impl_witness.6ab, constants.%SubobjectDestroy.lookup_impl_witness.82d, constants.%OptionalStorage.lookup_impl_witness.5df) [symbolic = %facet_value.loc7_12.5 (constants.%facet_value.fed)]
// CHECK:STDOUT:     %.loc7_12.5: %facet_type.4db = converted constants.%T.as_type.3cd, %facet_value.loc7_12.4 [symbolic = %facet_value.loc7_12.5 (constants.%facet_value.fed)]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.EqWith.impl.Equal(constants.%facet_value.fed) [symbolic = %Optional.as.EqWith.impl.Equal.specific_fn (constants.%Optional.as.EqWith.impl.Equal.specific_fn.6e1)]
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
// CHECK:STDOUT: fn @UseSame(%a.param: %Optional.640) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Same.ref: %Same.type = name_ref Same, file.%Same.decl [concrete = constants.%Same]
// CHECK:STDOUT:   %a.ref.loc10_57: %Optional.640 = name_ref a, %a
// CHECK:STDOUT:   %a.ref.loc10_60: %Optional.640 = name_ref a, %a
// CHECK:STDOUT:   %facet_value.loc10_61.1: %facet_type.3ac = facet_value constants.%i64, (constants.%EqWith.impl_witness.3c5, constants.%Copy.impl_witness.30c, constants.%DestroyImpl.impl_witness.625, constants.%custom_witness.b80ef6.3) [concrete = constants.%facet_value.c8f]
// CHECK:STDOUT:   %.loc10_61.1: %facet_type.3ac = converted constants.%i64, %facet_value.loc10_61.1 [concrete = constants.%facet_value.c8f]
// CHECK:STDOUT:   %facet_value.loc10_61.2: %facet_type.3ac = facet_value constants.%i64, (constants.%EqWith.impl_witness.3c5, constants.%Copy.impl_witness.30c, constants.%DestroyImpl.impl_witness.625, constants.%custom_witness.b80ef6.3) [concrete = constants.%facet_value.c8f]
// CHECK:STDOUT:   %.loc10_61.2: %facet_type.3ac = converted constants.%i64, %facet_value.loc10_61.2 [concrete = constants.%facet_value.c8f]
// CHECK:STDOUT:   %facet_value.loc10_61.3: %facet_type.3ac = facet_value constants.%i64, (constants.%EqWith.impl_witness.3c5, constants.%Copy.impl_witness.30c, constants.%DestroyImpl.impl_witness.625, constants.%custom_witness.b80ef6.3) [concrete = constants.%facet_value.c8f]
// CHECK:STDOUT:   %.loc10_61.3: %facet_type.3ac = converted constants.%i64, %facet_value.loc10_61.3 [concrete = constants.%facet_value.c8f]
// CHECK:STDOUT:   %facet_value.loc10_61.4: %facet_type.3ac = facet_value constants.%i64, (constants.%EqWith.impl_witness.3c5, constants.%Copy.impl_witness.30c, constants.%DestroyImpl.impl_witness.625, constants.%custom_witness.b80ef6.3) [concrete = constants.%facet_value.c8f]
// CHECK:STDOUT:   %.loc10_61.4: %facet_type.3ac = converted constants.%i64, %facet_value.loc10_61.4 [concrete = constants.%facet_value.c8f]
// CHECK:STDOUT:   %Same.specific_fn: <specific function> = specific_function %Same.ref, @Same(constants.%facet_value.c8f) [concrete = constants.%Same.specific_fn]
// CHECK:STDOUT:   %Same.call: init bool = call %Same.specific_fn(%a.ref.loc10_57, %a.ref.loc10_60)
// CHECK:STDOUT:   return %Same.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Same(constants.%T.995) {
// CHECK:STDOUT:   %T.patt.loc5_10.2 => constants.%T.patt.441
// CHECK:STDOUT:   %T.loc5_10.1 => constants.%T.995
// CHECK:STDOUT:   %T.as_type.loc5_66.1 => constants.%T.as_type.3cd
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness => constants.%OptionalStorage.lookup_impl_witness.5df
// CHECK:STDOUT:   %OptionalStorage.facet.loc5_66.1 => constants.%OptionalStorage.facet.968
// CHECK:STDOUT:   %Optional.loc5_66.1 => constants.%Optional.eac
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.58f
// CHECK:STDOUT:   %a.param_patt.loc5_49.2 => constants.%a.param_patt.f44
// CHECK:STDOUT:   %a.patt.loc5_49.2 => constants.%a.patt.0a2
// CHECK:STDOUT:   %b.param_patt.loc6_49.2 => constants.%b.param_patt.d04
// CHECK:STDOUT:   %b.patt.loc6_49.2 => constants.%b.patt.a4b
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Same(constants.%facet_value.c8f) {
// CHECK:STDOUT:   %T.patt.loc5_10.2 => constants.%T.patt.441
// CHECK:STDOUT:   %T.loc5_10.1 => constants.%facet_value.c8f
// CHECK:STDOUT:   %T.as_type.loc5_66.1 => constants.%i64
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness => constants.%OptionalStorage.impl_witness.756
// CHECK:STDOUT:   %OptionalStorage.facet.loc5_66.1 => constants.%OptionalStorage.facet.186
// CHECK:STDOUT:   %Optional.loc5_66.1 => constants.%Optional.640
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.197
// CHECK:STDOUT:   %a.param_patt.loc5_49.2 => constants.%a.param_patt.0b2
// CHECK:STDOUT:   %a.patt.loc5_49.2 => constants.%a.patt.8b5
// CHECK:STDOUT:   %b.param_patt.loc6_49.2 => constants.%b.param_patt.4e2
// CHECK:STDOUT:   %b.patt.loc6_49.2 => constants.%b.patt.489
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5 => constants.%complete_type.1a4
// CHECK:STDOUT:   %EqWith.type.loc7_12.2 => constants.%EqWith.type.498
// CHECK:STDOUT:   %require_complete.loc7 => constants.%complete_type.94d
// CHECK:STDOUT:   %EqWith.assoc_type => constants.%EqWith.assoc_type.32c
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.f5d
// CHECK:STDOUT:   %EqWith.lookup_impl_witness => constants.%EqWith.impl_witness.3c5
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.impl_witness.625
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%custom_witness.b80ef6.3
// CHECK:STDOUT:   %facet_value.loc7_12.5 => constants.%facet_value.4aa
// CHECK:STDOUT:   %EqWith.impl_witness => constants.%EqWith.impl_witness.5f9
// CHECK:STDOUT:   %EqWith.facet => constants.%EqWith.facet.0cd
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type => constants.%EqWith.WithSelf.Equal.type.8a8
// CHECK:STDOUT:   %.loc7_12.6 => constants.%.dac
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type => constants.%Optional.as.EqWith.impl.Equal.type.eb1
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal => constants.%Optional.as.EqWith.impl.Equal.38f
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn => constants.%Optional.as.EqWith.impl.Equal.specific_fn.a2c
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
// CHECK:STDOUT:   %Copy.impl_witness.a0c: <witness> = impl_witness @Rank.as.Copy.impl.%Copy.impl_witness_table [concrete]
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
// CHECK:STDOUT:   %DefaultOptionalStorage.0b9: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.579: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.6a5: %T.as_type.as.OptionalStorage.impl.Has.type.579 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.e22: <witness> = lookup_impl_witness %DefaultOptionalStorage.0b9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.dd6: <witness> = lookup_impl_witness %DefaultOptionalStorage.0b9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.75f: %Destroy.type = facet_value %DefaultOptionalStorage.0b9, (%SubobjectDestroy.lookup_impl_witness.e22, %DestroyImpl.lookup_impl_witness.dd6) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_34.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.900: %SubobjectDestroy.type = facet_value %Rank, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.de6: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.900) [concrete]
// CHECK:STDOUT:   %facet_value.464: %facet_type.130 = facet_value %Rank, (%Copy.impl_witness.a0c, %custom_witness.b80ef6.4, %DestroyImpl.impl_witness.de6) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.128: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.36f, @T.as_type.as.OptionalStorage.impl(%facet_value.464) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.9d1: %OptionalStorage.type = facet_value %Rank, (%OptionalStorage.impl_witness.128) [concrete]
// CHECK:STDOUT:   %Optional.6c0: type = class_type @Optional, @Optional(%OptionalStorage.facet.9d1) [concrete]
// CHECK:STDOUT:   %pattern_type.f48: type = pattern_type %Optional.6c0 [concrete]
// CHECK:STDOUT:   %a.param_patt.6a5: %pattern_type.f48 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.0bd: %pattern_type.f48 = wrapper_binding_pattern a, %a.param_patt.6a5 [concrete]
// CHECK:STDOUT:   %b.param_patt.074: %pattern_type.f48 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.837: %pattern_type.f48 = wrapper_binding_pattern b, %b.param_patt.074 [concrete]
// CHECK:STDOUT:   %RankLess.type: type = fn_type @RankLess [concrete]
// CHECK:STDOUT:   %RankLess: %RankLess.type = struct_value () [concrete]
// CHECK:STDOUT:   %OrderedWith.type.61f: type = facet_type <@OrderedWith, @OrderedWith(%Optional.6c0)> [concrete]
// CHECK:STDOUT:   %facet_type.ec3: type = facet_type <@OptionalStorage & @Ordered & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ff4: %facet_type.ec3 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.type.3d8: type = fn_type @Optional.as.OrderedWith.impl.Less, @Optional.as.OrderedWith.impl(%T.ff4) [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.e30: %Optional.as.OrderedWith.impl.Less.type.3d8 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_value.0dc: %facet_type.ec3 = facet_value %Rank, (%OrderedWith.impl_witness.61b, %OptionalStorage.impl_witness.128, %custom_witness.b80ef6.4, %DestroyImpl.impl_witness.de6) [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.a7b: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.062, @Optional.as.OrderedWith.impl(%facet_value.0dc) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.32d: %OrderedWith.type.61f = facet_value %Optional.6c0, (%OrderedWith.impl_witness.a7b) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.62c: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%Optional.6c0, %OrderedWith.facet.32d) [concrete]
// CHECK:STDOUT:   %.e3a: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.62c, %OrderedWith.facet.32d [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.type.75e: type = fn_type @Optional.as.OrderedWith.impl.Less, @Optional.as.OrderedWith.impl(%facet_value.0dc) [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.9e0: %Optional.as.OrderedWith.impl.Less.type.75e = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.specific_fn: <specific function> = specific_function %Optional.as.OrderedWith.impl.Less.9e0, @Optional.as.OrderedWith.impl.Less(%facet_value.0dc) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.ee6: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.75f)]
// CHECK:STDOUT:   %Core.import_ref.ef8 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.16e = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.1ea: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.579) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.6a5)]
// CHECK:STDOUT:   %Core.import_ref.3cf = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.0cd = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.36f = impl_witness_table (%Core.import_ref.ee6, %Core.import_ref.ef8, %Core.import_ref.16e, %Core.import_ref.1ea, %Core.import_ref.3cf, %Core.import_ref.0cd), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.38b: @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Less.type (%Optional.as.OrderedWith.impl.Less.type.3d8) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Less (constants.%Optional.as.OrderedWith.impl.Less.e30)]
// CHECK:STDOUT:   %Core.import_ref.cdb = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.ae2 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.612 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.062 = impl_witness_table (%Core.import_ref.38b, %Core.import_ref.cdb, %Core.import_ref.ae2, %Core.import_ref.612), @Optional.as.OrderedWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %RankLess.decl: %RankLess.type = fn_decl @RankLess [concrete = constants.%RankLess] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.f48 = value_param_pattern [concrete = constants.%a.param_patt.6a5]
// CHECK:STDOUT:     %a.patt: %pattern_type.f48 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.0bd]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.f48 = value_param_pattern [concrete = constants.%b.param_patt.074]
// CHECK:STDOUT:     %b.patt: %pattern_type.f48 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.837]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc21_64.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc21_64.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc21_64.2: Core.Form = init_form %.loc21_64.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.6c0 = value_param call_param0
// CHECK:STDOUT:     %.loc21_34.1: type = splice_block %Optional.loc21_34 [concrete = constants.%Optional.6c0] {
// CHECK:STDOUT:       %Core.ref.loc21_16: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc21_20: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %Rank.ref.loc21_30: type = name_ref Rank, file.%Rank.decl [concrete = constants.%Rank]
// CHECK:STDOUT:       %OptionalStorage.facet.loc21_34: %OptionalStorage.type = facet_value %Rank.ref.loc21_30, (constants.%OptionalStorage.impl_witness.128) [concrete = constants.%OptionalStorage.facet.9d1]
// CHECK:STDOUT:       %.loc21_34.2: %OptionalStorage.type = converted %Rank.ref.loc21_30, %OptionalStorage.facet.loc21_34 [concrete = constants.%OptionalStorage.facet.9d1]
// CHECK:STDOUT:       %Optional.loc21_34: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.9d1) [concrete = constants.%Optional.6c0]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.6c0 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.6c0 = value_param call_param1
// CHECK:STDOUT:     %.loc21_58.1: type = splice_block %Optional.loc21_58 [concrete = constants.%Optional.6c0] {
// CHECK:STDOUT:       %Core.ref.loc21_40: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc21_44: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %Rank.ref.loc21_54: type = name_ref Rank, file.%Rank.decl [concrete = constants.%Rank]
// CHECK:STDOUT:       %OptionalStorage.facet.loc21_58: %OptionalStorage.type = facet_value %Rank.ref.loc21_54, (constants.%OptionalStorage.impl_witness.128) [concrete = constants.%OptionalStorage.facet.9d1]
// CHECK:STDOUT:       %.loc21_58.2: %OptionalStorage.type = converted %Rank.ref.loc21_54, %OptionalStorage.facet.loc21_58 [concrete = constants.%OptionalStorage.facet.9d1]
// CHECK:STDOUT:       %Optional.loc21_58: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.9d1) [concrete = constants.%Optional.6c0]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.6c0 = wrapper_binding b, %b.param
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
// CHECK:STDOUT: fn @RankLess(%a.param: %Optional.6c0, %b.param: %Optional.6c0) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.6c0 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.6c0 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.e3a = impl_witness_access constants.%OrderedWith.impl_witness.a7b, element0 [concrete = constants.%Optional.as.OrderedWith.impl.Less.9e0]
// CHECK:STDOUT:   %bound_method.loc22_12.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %facet_value.loc22_12.1: %facet_type.ec3 = facet_value constants.%Rank, (constants.%OrderedWith.impl_witness.61b, constants.%OptionalStorage.impl_witness.128, constants.%custom_witness.b80ef6.4, constants.%DestroyImpl.impl_witness.de6) [concrete = constants.%facet_value.0dc]
// CHECK:STDOUT:   %.loc22_12.1: %facet_type.ec3 = converted constants.%Rank, %facet_value.loc22_12.1 [concrete = constants.%facet_value.0dc]
// CHECK:STDOUT:   %facet_value.loc22_12.2: %facet_type.ec3 = facet_value constants.%Rank, (constants.%OrderedWith.impl_witness.61b, constants.%OptionalStorage.impl_witness.128, constants.%custom_witness.b80ef6.4, constants.%DestroyImpl.impl_witness.de6) [concrete = constants.%facet_value.0dc]
// CHECK:STDOUT:   %.loc22_12.2: %facet_type.ec3 = converted constants.%Rank, %facet_value.loc22_12.2 [concrete = constants.%facet_value.0dc]
// CHECK:STDOUT:   %facet_value.loc22_12.3: %facet_type.ec3 = facet_value constants.%Rank, (constants.%OrderedWith.impl_witness.61b, constants.%OptionalStorage.impl_witness.128, constants.%custom_witness.b80ef6.4, constants.%DestroyImpl.impl_witness.de6) [concrete = constants.%facet_value.0dc]
// CHECK:STDOUT:   %.loc22_12.3: %facet_type.ec3 = converted constants.%Rank, %facet_value.loc22_12.3 [concrete = constants.%facet_value.0dc]
// CHECK:STDOUT:   %facet_value.loc22_12.4: %facet_type.ec3 = facet_value constants.%Rank, (constants.%OrderedWith.impl_witness.61b, constants.%OptionalStorage.impl_witness.128, constants.%custom_witness.b80ef6.4, constants.%DestroyImpl.impl_witness.de6) [concrete = constants.%facet_value.0dc]
// CHECK:STDOUT:   %.loc22_12.4: %facet_type.ec3 = converted constants.%Rank, %facet_value.loc22_12.4 [concrete = constants.%facet_value.0dc]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.OrderedWith.impl.Less(constants.%facet_value.0dc) [concrete = constants.%Optional.as.OrderedWith.impl.Less.specific_fn]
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
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.type.42a: type = fn_type @ptr.as.OptionalStorage.impl.Get, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.2b0: %ptr.as.OptionalStorage.impl.Get.type.42a = struct_value () [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.type.a44: type = fn_type @ptr.as.OptionalStorage.impl.Has, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.203: %ptr.as.OptionalStorage.impl.Has.type.a44 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.4d5: <witness> = lookup_impl_witness %MaybeUnformed.3ba, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.43d: <witness> = lookup_impl_witness %MaybeUnformed.3ba, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.06d: %Destroy.type = facet_value %MaybeUnformed.3ba, (%SubobjectDestroy.lookup_impl_witness.4d5, %DestroyImpl.lookup_impl_witness.43d) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.5b3: %SubobjectDestroy.type = facet_value %ptr.6b6, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.66b: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.5b3) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.db7: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.e91, @ptr.as.OptionalStorage.impl(%C) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.a63: %OptionalStorage.type = facet_value %ptr.6b6, (%OptionalStorage.impl_witness.db7) [concrete]
// CHECK:STDOUT:   %Optional.41d: type = class_type @Optional, @Optional(%OptionalStorage.facet.a63) [concrete]
// CHECK:STDOUT:   %pattern_type.5dc: type = pattern_type %Optional.41d [concrete]
// CHECK:STDOUT:   %a.param_patt.386: %pattern_type.5dc = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.86c: %pattern_type.5dc = wrapper_binding_pattern a, %a.param_patt.386 [concrete]
// CHECK:STDOUT:   %b.param_patt.adc: %pattern_type.5dc = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.00c: %pattern_type.5dc = wrapper_binding_pattern b, %b.param_patt.adc [concrete]
// CHECK:STDOUT:   %SameC.type: type = fn_type @SameC [concrete]
// CHECK:STDOUT:   %SameC: %SameC.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.af5: type = facet_type <@EqWith, @EqWith(%Optional.41d)> [concrete]
// CHECK:STDOUT:   %facet_type.4db: type = facet_type <@OptionalStorage & @Eq & @Destroy> [concrete]
// CHECK:STDOUT:   %T.d3ec: %facet_type.4db = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.61e: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%T.d3ec) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.5f8: %Optional.as.EqWith.impl.Equal.type.61e = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_value.463: %facet_type.4db = facet_value %ptr.6b6, (%EqWith.impl_witness.daf, %OptionalStorage.impl_witness.db7, %custom_witness.b80ef6.1, %DestroyImpl.impl_witness.66b) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.179: <witness> = impl_witness imports.%EqWith.impl_witness_table.0fa, @Optional.as.EqWith.impl(%facet_value.463) [concrete]
// CHECK:STDOUT:   %EqWith.facet.266: %EqWith.type.af5 = facet_value %Optional.41d, (%EqWith.impl_witness.179) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.de0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.41d, %EqWith.facet.266) [concrete]
// CHECK:STDOUT:   %.187: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.de0, %EqWith.facet.266 [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.ef7: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value.463) [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.581: %Optional.as.EqWith.impl.Equal.type.ef7 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Optional.as.EqWith.impl.Equal.581, @Optional.as.EqWith.impl.Equal(%facet_value.463) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.f36 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.570 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.0dc: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has.type (%ptr.as.OptionalStorage.impl.Has.type.a44) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has (constants.%ptr.as.OptionalStorage.impl.Has.203)]
// CHECK:STDOUT:   %Core.import_ref.0ae: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get.type (%ptr.as.OptionalStorage.impl.Get.type.42a) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get (constants.%ptr.as.OptionalStorage.impl.Get.2b0)]
// CHECK:STDOUT:   %Core.import_ref.76a = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.e91 = impl_witness_table (%Core.import_ref.25a, %Core.import_ref.f36, %Core.import_ref.570, %Core.import_ref.0dc, %Core.import_ref.0ae, %Core.import_ref.76a), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.041: @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal.type (%Optional.as.EqWith.impl.Equal.type.61e) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.5f8)]
// CHECK:STDOUT:   %Core.import_ref.cc6 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.0fa = impl_witness_table (%Core.import_ref.041, %Core.import_ref.cc6), @Optional.as.EqWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %SameC.decl: %SameC.type = fn_decl @SameC [concrete = constants.%SameC] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.5dc = value_param_pattern [concrete = constants.%a.param_patt.386]
// CHECK:STDOUT:     %a.patt: %pattern_type.5dc = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.86c]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.5dc = value_param_pattern [concrete = constants.%b.param_patt.adc]
// CHECK:STDOUT:     %b.patt: %pattern_type.5dc = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.00c]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc16_57.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc16_57.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc16_57.2: Core.Form = init_form %.loc16_57.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.41d = value_param call_param0
// CHECK:STDOUT:     %.loc16_29.1: type = splice_block %Optional.loc16_29 [concrete = constants.%Optional.41d] {
// CHECK:STDOUT:       %Core.ref.loc16_13: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc16_17: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %C.ref.loc16_27: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc16_28: type = ptr_type %C.ref.loc16_27 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:       %OptionalStorage.facet.loc16_29: %OptionalStorage.type = facet_value %ptr.loc16_28, (constants.%OptionalStorage.impl_witness.db7) [concrete = constants.%OptionalStorage.facet.a63]
// CHECK:STDOUT:       %.loc16_29.2: %OptionalStorage.type = converted %ptr.loc16_28, %OptionalStorage.facet.loc16_29 [concrete = constants.%OptionalStorage.facet.a63]
// CHECK:STDOUT:       %Optional.loc16_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.a63) [concrete = constants.%Optional.41d]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.41d = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.41d = value_param call_param1
// CHECK:STDOUT:     %.loc16_51.1: type = splice_block %Optional.loc16_51 [concrete = constants.%Optional.41d] {
// CHECK:STDOUT:       %Core.ref.loc16_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc16_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %C.ref.loc16_49: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc16_50: type = ptr_type %C.ref.loc16_49 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:       %OptionalStorage.facet.loc16_51: %OptionalStorage.type = facet_value %ptr.loc16_50, (constants.%OptionalStorage.impl_witness.db7) [concrete = constants.%OptionalStorage.facet.a63]
// CHECK:STDOUT:       %.loc16_51.2: %OptionalStorage.type = converted %ptr.loc16_50, %OptionalStorage.facet.loc16_51 [concrete = constants.%OptionalStorage.facet.a63]
// CHECK:STDOUT:       %Optional.loc16_51: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.a63) [concrete = constants.%Optional.41d]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.41d = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SameC(%a.param: %Optional.41d, %b.param: %Optional.41d) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.41d = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.41d = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.187 = impl_witness_access constants.%EqWith.impl_witness.179, element0 [concrete = constants.%Optional.as.EqWith.impl.Equal.581]
// CHECK:STDOUT:   %bound_method.loc17_12.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %facet_value.loc17_12.1: %facet_type.4db = facet_value constants.%ptr.6b6, (constants.%EqWith.impl_witness.daf, constants.%OptionalStorage.impl_witness.db7, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.66b) [concrete = constants.%facet_value.463]
// CHECK:STDOUT:   %.loc17_12.1: %facet_type.4db = converted constants.%ptr.6b6, %facet_value.loc17_12.1 [concrete = constants.%facet_value.463]
// CHECK:STDOUT:   %facet_value.loc17_12.2: %facet_type.4db = facet_value constants.%ptr.6b6, (constants.%EqWith.impl_witness.daf, constants.%OptionalStorage.impl_witness.db7, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.66b) [concrete = constants.%facet_value.463]
// CHECK:STDOUT:   %.loc17_12.2: %facet_type.4db = converted constants.%ptr.6b6, %facet_value.loc17_12.2 [concrete = constants.%facet_value.463]
// CHECK:STDOUT:   %facet_value.loc17_12.3: %facet_type.4db = facet_value constants.%ptr.6b6, (constants.%EqWith.impl_witness.daf, constants.%OptionalStorage.impl_witness.db7, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.66b) [concrete = constants.%facet_value.463]
// CHECK:STDOUT:   %.loc17_12.3: %facet_type.4db = converted constants.%ptr.6b6, %facet_value.loc17_12.3 [concrete = constants.%facet_value.463]
// CHECK:STDOUT:   %facet_value.loc17_12.4: %facet_type.4db = facet_value constants.%ptr.6b6, (constants.%EqWith.impl_witness.daf, constants.%OptionalStorage.impl_witness.db7, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.66b) [concrete = constants.%facet_value.463]
// CHECK:STDOUT:   %.loc17_12.4: %facet_type.4db = converted constants.%ptr.6b6, %facet_value.loc17_12.4 [concrete = constants.%facet_value.463]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.EqWith.impl.Equal(constants.%facet_value.463) [concrete = constants.%Optional.as.EqWith.impl.Equal.specific_fn]
// CHECK:STDOUT:   %bound_method.loc17_12.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc17_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
