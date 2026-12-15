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
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %facet_type.bd0e00.1: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.f84392.1: %facet_type.bd0e00.1 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.476: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.18e: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.463: %T.as_type.as.OptionalStorage.impl.Has.type.18e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.74b: <witness> = lookup_impl_witness %DefaultOptionalStorage.476, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.5f7: <witness> = lookup_impl_witness %DefaultOptionalStorage.476, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.34d: %Destroy.type = facet_value %DefaultOptionalStorage.476, (%SubobjectDestroy.lookup_impl_witness.74b, %DestroyImpl.lookup_impl_witness.5f7) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.521: %facet_type.bd0e00.1 = facet_value %i32, (%custom_witness.b80ef6.1, %DestroyImpl.impl_witness.077, %Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.78c: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.1c4, @T.as_type.as.OptionalStorage.impl(%facet_value.521) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.072: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.78c) [concrete]
// CHECK:STDOUT:   %Optional.561: type = class_type @Optional, @Optional(%OptionalStorage.facet.072) [concrete]
// CHECK:STDOUT:   %pattern_type.ac2: type = pattern_type %Optional.561 [concrete]
// CHECK:STDOUT:   %a.param_patt.8ea: %pattern_type.ac2 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.402: %pattern_type.ac2 = wrapper_binding_pattern a, %a.param_patt.8ea [concrete]
// CHECK:STDOUT:   %b.param_patt.f35: %pattern_type.ac2 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.97a: %pattern_type.ac2 = wrapper_binding_pattern b, %b.param_patt.f35 [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %IsEq.type: type = fn_type @IsEq [concrete]
// CHECK:STDOUT:   %IsEq: %IsEq.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.140: type = facet_type <@EqWith, @EqWith(%Optional.561)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.b6f: type = fn_type @Int.as.EqWith.impl.NotEqual.1, @Int.as.EqWith.impl.add(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.b50: %Int.as.EqWith.impl.NotEqual.type.b6f = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.802: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.c0a: %Int.as.EqWith.impl.Equal.type.802 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.c2ff1f.1: type = facet_type <@OptionalStorage & @Destroy & @Eq> [concrete]
// CHECK:STDOUT:   %T.220e40.2: %facet_type.c2ff1f.1 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.type.b6b: type = fn_type @Optional.as.EqWith.impl.NotEqual, @Optional.as.EqWith.impl(%T.220e40.2) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.a18: %Optional.as.EqWith.impl.NotEqual.type.b6b = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.f40: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%T.220e40.2) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.96a: %Optional.as.EqWith.impl.Equal.type.f40 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.9a0: <witness> = impl_witness imports.%EqWith.impl_witness_table.b09, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %facet_value.94f: %facet_type.c2ff1f.1 = facet_value %i32, (%OptionalStorage.impl_witness.78c, %custom_witness.b80ef6.1, %DestroyImpl.impl_witness.077, %EqWith.impl_witness.9a0) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.8b6: <witness> = impl_witness imports.%EqWith.impl_witness_table.bf6, @Optional.as.EqWith.impl(%facet_value.94f) [concrete]
// CHECK:STDOUT:   %EqWith.facet.a4b: %EqWith.type.140 = facet_value %Optional.561, (%EqWith.impl_witness.8b6) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.793: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.561, %EqWith.facet.a4b) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.b56: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%Optional.561, %EqWith.facet.a4b) [concrete]
// CHECK:STDOUT:   %.d5f: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.793, %EqWith.facet.a4b [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.1eb: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value.94f) [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.d4b: %Optional.as.EqWith.impl.Equal.type.1eb = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.type.797: type = fn_type @Optional.as.EqWith.impl.NotEqual, @Optional.as.EqWith.impl(%facet_value.94f) [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.dde: %Optional.as.EqWith.impl.NotEqual.type.797 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Optional.as.EqWith.impl.Equal.d4b, @Optional.as.EqWith.impl.Equal(%facet_value.94f) [concrete]
// CHECK:STDOUT:   %IsNe.type: type = fn_type @IsNe [concrete]
// CHECK:STDOUT:   %IsNe: %IsNe.type = struct_value () [concrete]
// CHECK:STDOUT:   %.99c: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.b56, %EqWith.facet.a4b [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.specific_fn: <specific function> = specific_function %Optional.as.EqWith.impl.NotEqual.dde, @Optional.as.EqWith.impl.NotEqual(%facet_value.94f) [concrete]
// CHECK:STDOUT:   %IsLt.type: type = fn_type @IsLt [concrete]
// CHECK:STDOUT:   %IsLt: %IsLt.type = struct_value () [concrete]
// CHECK:STDOUT:   %OrderedWith.type.ad8: type = generic_interface_type @OrderedWith [concrete]
// CHECK:STDOUT:   %OrderedWith.generic: %OrderedWith.type.ad8 = struct_value () [concrete]
// CHECK:STDOUT:   %OrderedWith.type.af0: type = facet_type <@OrderedWith, @OrderedWith(%Optional.561)> [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.GreaterOrEquivalent.type.33f: type = fn_type @Int.as.OrderedWith.impl.GreaterOrEquivalent.1, @Int.as.OrderedWith.impl.97c(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.GreaterOrEquivalent.b72: %Int.as.OrderedWith.impl.GreaterOrEquivalent.type.33f = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.96e: type = fn_type @Int.as.OrderedWith.impl.Greater.1, @Int.as.OrderedWith.impl.97c(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.f04: %Int.as.OrderedWith.impl.Greater.type.96e = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.LessOrEquivalent.type.970: type = fn_type @Int.as.OrderedWith.impl.LessOrEquivalent.1, @Int.as.OrderedWith.impl.97c(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.LessOrEquivalent.dec: %Int.as.OrderedWith.impl.LessOrEquivalent.type.970 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.type.a29: type = fn_type @Int.as.OrderedWith.impl.Less.1, @Int.as.OrderedWith.impl.97c(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.245: %Int.as.OrderedWith.impl.Less.type.a29 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.c2ff1f.2: type = facet_type <@OptionalStorage & @Destroy & @Ordered> [concrete]
// CHECK:STDOUT:   %T.220e40.3: %facet_type.c2ff1f.2 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.type.20b: type = fn_type @Optional.as.OrderedWith.impl.GreaterOrEquivalent, @Optional.as.OrderedWith.impl(%T.220e40.3) [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.a52: %Optional.as.OrderedWith.impl.GreaterOrEquivalent.type.20b = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.type.d1c: type = fn_type @Optional.as.OrderedWith.impl.Greater, @Optional.as.OrderedWith.impl(%T.220e40.3) [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.9f1: %Optional.as.OrderedWith.impl.Greater.type.d1c = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.type.f3e: type = fn_type @Optional.as.OrderedWith.impl.LessOrEquivalent, @Optional.as.OrderedWith.impl(%T.220e40.3) [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.a24: %Optional.as.OrderedWith.impl.LessOrEquivalent.type.f3e = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.type.5a5: type = fn_type @Optional.as.OrderedWith.impl.Less, @Optional.as.OrderedWith.impl(%T.220e40.3) [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.35a: %Optional.as.OrderedWith.impl.Less.type.5a5 = struct_value () [symbolic]
// CHECK:STDOUT:   %OrderedWith.impl_witness.3c6: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.ef8, @Int.as.OrderedWith.impl.97c(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %facet_value.7a0: %facet_type.c2ff1f.2 = facet_value %i32, (%OptionalStorage.impl_witness.78c, %custom_witness.b80ef6.1, %DestroyImpl.impl_witness.077, %OrderedWith.impl_witness.3c6) [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.ad1: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.591, @Optional.as.OrderedWith.impl(%facet_value.7a0) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.085: %OrderedWith.type.af0 = facet_value %Optional.561, (%OrderedWith.impl_witness.ad1) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.498: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%Optional.561, %OrderedWith.facet.085) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type.23a: type = fn_type @OrderedWith.WithSelf.LessOrEquivalent, @OrderedWith.WithSelf(%Optional.561, %OrderedWith.facet.085) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.358: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(%Optional.561, %OrderedWith.facet.085) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type.504: type = fn_type @OrderedWith.WithSelf.GreaterOrEquivalent, @OrderedWith.WithSelf(%Optional.561, %OrderedWith.facet.085) [concrete]
// CHECK:STDOUT:   %.db9: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.498, %OrderedWith.facet.085 [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.type.316: type = fn_type @Optional.as.OrderedWith.impl.Less, @Optional.as.OrderedWith.impl(%facet_value.7a0) [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.f17: %Optional.as.OrderedWith.impl.Less.type.316 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.type.8a5: type = fn_type @Optional.as.OrderedWith.impl.LessOrEquivalent, @Optional.as.OrderedWith.impl(%facet_value.7a0) [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.cec: %Optional.as.OrderedWith.impl.LessOrEquivalent.type.8a5 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.type.03b: type = fn_type @Optional.as.OrderedWith.impl.Greater, @Optional.as.OrderedWith.impl(%facet_value.7a0) [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.e7b: %Optional.as.OrderedWith.impl.Greater.type.03b = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.type.295: type = fn_type @Optional.as.OrderedWith.impl.GreaterOrEquivalent, @Optional.as.OrderedWith.impl(%facet_value.7a0) [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.e80: %Optional.as.OrderedWith.impl.GreaterOrEquivalent.type.295 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.specific_fn: <specific function> = specific_function %Optional.as.OrderedWith.impl.Less.f17, @Optional.as.OrderedWith.impl.Less(%facet_value.7a0) [concrete]
// CHECK:STDOUT:   %IsLe.type: type = fn_type @IsLe [concrete]
// CHECK:STDOUT:   %IsLe: %IsLe.type = struct_value () [concrete]
// CHECK:STDOUT:   %.29a: type = fn_type_with_self_type %OrderedWith.WithSelf.LessOrEquivalent.type.23a, %OrderedWith.facet.085 [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.specific_fn: <specific function> = specific_function %Optional.as.OrderedWith.impl.LessOrEquivalent.cec, @Optional.as.OrderedWith.impl.LessOrEquivalent(%facet_value.7a0) [concrete]
// CHECK:STDOUT:   %IsGt.type: type = fn_type @IsGt [concrete]
// CHECK:STDOUT:   %IsGt: %IsGt.type = struct_value () [concrete]
// CHECK:STDOUT:   %.a98: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.358, %OrderedWith.facet.085 [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.specific_fn: <specific function> = specific_function %Optional.as.OrderedWith.impl.Greater.e7b, @Optional.as.OrderedWith.impl.Greater(%facet_value.7a0) [concrete]
// CHECK:STDOUT:   %IsGe.type: type = fn_type @IsGe [concrete]
// CHECK:STDOUT:   %IsGe: %IsGe.type = struct_value () [concrete]
// CHECK:STDOUT:   %.aca: type = fn_type_with_self_type %OrderedWith.WithSelf.GreaterOrEquivalent.type.504, %OrderedWith.facet.085 [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.specific_fn: <specific function> = specific_function %Optional.as.OrderedWith.impl.GreaterOrEquivalent.e80, @Optional.as.OrderedWith.impl.GreaterOrEquivalent(%facet_value.7a0) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .OrderedWith = %Core.OrderedWith
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.e6b: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.34d)]
// CHECK:STDOUT:   %Core.import_ref.138 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.e46 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.801: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.18e) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.463)]
// CHECK:STDOUT:   %Core.import_ref.79d = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.a6a = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.1c4 = impl_witness_table (%Core.import_ref.e6b, %Core.import_ref.138, %Core.import_ref.e46, %Core.import_ref.801, %Core.import_ref.79d, %Core.import_ref.a6a), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.import_ref.74d0: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a5e = impl_witness_table (%Core.import_ref.74d0), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.6e2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.6e2), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.35a: @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.802) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.c0a)]
// CHECK:STDOUT:   %Core.import_ref.3cf: @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.NotEqual.type (%Int.as.EqWith.impl.NotEqual.type.b6f) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.NotEqual (constants.%Int.as.EqWith.impl.NotEqual.b50)]
// CHECK:STDOUT:   %EqWith.impl_witness_table.b09 = impl_witness_table (%Core.import_ref.35a, %Core.import_ref.3cf), @Int.as.EqWith.impl.add [concrete]
// CHECK:STDOUT:   %Core.import_ref.8a1: @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal.type (%Optional.as.EqWith.impl.Equal.type.f40) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.96a)]
// CHECK:STDOUT:   %Core.import_ref.c3d: @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.NotEqual.type (%Optional.as.EqWith.impl.NotEqual.type.b6b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.NotEqual (constants.%Optional.as.EqWith.impl.NotEqual.a18)]
// CHECK:STDOUT:   %EqWith.impl_witness_table.bf6 = impl_witness_table (%Core.import_ref.8a1, %Core.import_ref.c3d), @Optional.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Core.OrderedWith: %OrderedWith.type.ad8 = import_ref Core//prelude/operators/comparison, OrderedWith, loaded [concrete = constants.%OrderedWith.generic]
// CHECK:STDOUT:   %Core.import_ref.03e: @Int.as.OrderedWith.impl.97c.%Int.as.OrderedWith.impl.Less.type (%Int.as.OrderedWith.impl.Less.type.a29) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.97c.%Int.as.OrderedWith.impl.Less (constants.%Int.as.OrderedWith.impl.Less.245)]
// CHECK:STDOUT:   %Core.import_ref.5c2: @Int.as.OrderedWith.impl.97c.%Int.as.OrderedWith.impl.LessOrEquivalent.type (%Int.as.OrderedWith.impl.LessOrEquivalent.type.970) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.97c.%Int.as.OrderedWith.impl.LessOrEquivalent (constants.%Int.as.OrderedWith.impl.LessOrEquivalent.dec)]
// CHECK:STDOUT:   %Core.import_ref.133: @Int.as.OrderedWith.impl.97c.%Int.as.OrderedWith.impl.Greater.type (%Int.as.OrderedWith.impl.Greater.type.96e) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.97c.%Int.as.OrderedWith.impl.Greater (constants.%Int.as.OrderedWith.impl.Greater.f04)]
// CHECK:STDOUT:   %Core.import_ref.1bb: @Int.as.OrderedWith.impl.97c.%Int.as.OrderedWith.impl.GreaterOrEquivalent.type (%Int.as.OrderedWith.impl.GreaterOrEquivalent.type.33f) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.97c.%Int.as.OrderedWith.impl.GreaterOrEquivalent (constants.%Int.as.OrderedWith.impl.GreaterOrEquivalent.b72)]
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.ef8 = impl_witness_table (%Core.import_ref.03e, %Core.import_ref.5c2, %Core.import_ref.133, %Core.import_ref.1bb), @Int.as.OrderedWith.impl.97c [concrete]
// CHECK:STDOUT:   %Core.import_ref.fea: @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Less.type (%Optional.as.OrderedWith.impl.Less.type.5a5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Less (constants.%Optional.as.OrderedWith.impl.Less.35a)]
// CHECK:STDOUT:   %Core.import_ref.365: @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.LessOrEquivalent.type (%Optional.as.OrderedWith.impl.LessOrEquivalent.type.f3e) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.LessOrEquivalent (constants.%Optional.as.OrderedWith.impl.LessOrEquivalent.a24)]
// CHECK:STDOUT:   %Core.import_ref.13f: @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Greater.type (%Optional.as.OrderedWith.impl.Greater.type.d1c) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Greater (constants.%Optional.as.OrderedWith.impl.Greater.9f1)]
// CHECK:STDOUT:   %Core.import_ref.a44: @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.GreaterOrEquivalent.type (%Optional.as.OrderedWith.impl.GreaterOrEquivalent.type.20b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.GreaterOrEquivalent (constants.%Optional.as.OrderedWith.impl.GreaterOrEquivalent.a52)]
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.591 = impl_witness_table (%Core.import_ref.fea, %Core.import_ref.365, %Core.import_ref.13f, %Core.import_ref.a44), @Optional.as.OrderedWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %IsEq.decl: %IsEq.type = fn_decl @IsEq [concrete = constants.%IsEq] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.ac2 = value_param_pattern [concrete = constants.%a.param_patt.8ea]
// CHECK:STDOUT:     %a.patt: %pattern_type.ac2 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.402]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.ac2 = value_param_pattern [concrete = constants.%b.param_patt.f35]
// CHECK:STDOUT:     %b.patt: %pattern_type.ac2 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.97a]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc5_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc5_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc5_58.2: Core.Form = init_form %.loc5_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.561 = value_param call_param0
// CHECK:STDOUT:     %.loc5_29.1: type = splice_block %Optional.loc5_29 [concrete = constants.%Optional.561] {
// CHECK:STDOUT:       %Core.ref.loc5_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc5_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc5_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc5_29: %OptionalStorage.type = facet_value %i32.loc5_26, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %.loc5_29.2: %OptionalStorage.type = converted %i32.loc5_26, %OptionalStorage.facet.loc5_29 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %Optional.loc5_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.561]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.561 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.561 = value_param call_param1
// CHECK:STDOUT:     %.loc5_52.1: type = splice_block %Optional.loc5_52 [concrete = constants.%Optional.561] {
// CHECK:STDOUT:       %Core.ref.loc5_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc5_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc5_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc5_52: %OptionalStorage.type = facet_value %i32.loc5_49, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %.loc5_52.2: %OptionalStorage.type = converted %i32.loc5_49, %OptionalStorage.facet.loc5_52 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %Optional.loc5_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.561]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.561 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsNe.decl: %IsNe.type = fn_decl @IsNe [concrete = constants.%IsNe] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.ac2 = value_param_pattern [concrete = constants.%a.param_patt.8ea]
// CHECK:STDOUT:     %a.patt: %pattern_type.ac2 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.402]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.ac2 = value_param_pattern [concrete = constants.%b.param_patt.f35]
// CHECK:STDOUT:     %b.patt: %pattern_type.ac2 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.97a]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc6_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc6_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc6_58.2: Core.Form = init_form %.loc6_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.561 = value_param call_param0
// CHECK:STDOUT:     %.loc6_29.1: type = splice_block %Optional.loc6_29 [concrete = constants.%Optional.561] {
// CHECK:STDOUT:       %Core.ref.loc6_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc6_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc6_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc6_29: %OptionalStorage.type = facet_value %i32.loc6_26, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %.loc6_29.2: %OptionalStorage.type = converted %i32.loc6_26, %OptionalStorage.facet.loc6_29 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %Optional.loc6_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.561]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.561 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.561 = value_param call_param1
// CHECK:STDOUT:     %.loc6_52.1: type = splice_block %Optional.loc6_52 [concrete = constants.%Optional.561] {
// CHECK:STDOUT:       %Core.ref.loc6_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc6_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc6_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc6_52: %OptionalStorage.type = facet_value %i32.loc6_49, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %.loc6_52.2: %OptionalStorage.type = converted %i32.loc6_49, %OptionalStorage.facet.loc6_52 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %Optional.loc6_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.561]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.561 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsLt.decl: %IsLt.type = fn_decl @IsLt [concrete = constants.%IsLt] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.ac2 = value_param_pattern [concrete = constants.%a.param_patt.8ea]
// CHECK:STDOUT:     %a.patt: %pattern_type.ac2 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.402]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.ac2 = value_param_pattern [concrete = constants.%b.param_patt.f35]
// CHECK:STDOUT:     %b.patt: %pattern_type.ac2 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.97a]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc7_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc7_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc7_58.2: Core.Form = init_form %.loc7_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.561 = value_param call_param0
// CHECK:STDOUT:     %.loc7_29.1: type = splice_block %Optional.loc7_29 [concrete = constants.%Optional.561] {
// CHECK:STDOUT:       %Core.ref.loc7_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc7_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc7_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc7_29: %OptionalStorage.type = facet_value %i32.loc7_26, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %.loc7_29.2: %OptionalStorage.type = converted %i32.loc7_26, %OptionalStorage.facet.loc7_29 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %Optional.loc7_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.561]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.561 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.561 = value_param call_param1
// CHECK:STDOUT:     %.loc7_52.1: type = splice_block %Optional.loc7_52 [concrete = constants.%Optional.561] {
// CHECK:STDOUT:       %Core.ref.loc7_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc7_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc7_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc7_52: %OptionalStorage.type = facet_value %i32.loc7_49, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %.loc7_52.2: %OptionalStorage.type = converted %i32.loc7_49, %OptionalStorage.facet.loc7_52 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %Optional.loc7_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.561]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.561 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsLe.decl: %IsLe.type = fn_decl @IsLe [concrete = constants.%IsLe] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.ac2 = value_param_pattern [concrete = constants.%a.param_patt.8ea]
// CHECK:STDOUT:     %a.patt: %pattern_type.ac2 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.402]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.ac2 = value_param_pattern [concrete = constants.%b.param_patt.f35]
// CHECK:STDOUT:     %b.patt: %pattern_type.ac2 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.97a]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc8_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc8_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc8_58.2: Core.Form = init_form %.loc8_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.561 = value_param call_param0
// CHECK:STDOUT:     %.loc8_29.1: type = splice_block %Optional.loc8_29 [concrete = constants.%Optional.561] {
// CHECK:STDOUT:       %Core.ref.loc8_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc8_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc8_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc8_29: %OptionalStorage.type = facet_value %i32.loc8_26, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %.loc8_29.2: %OptionalStorage.type = converted %i32.loc8_26, %OptionalStorage.facet.loc8_29 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %Optional.loc8_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.561]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.561 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.561 = value_param call_param1
// CHECK:STDOUT:     %.loc8_52.1: type = splice_block %Optional.loc8_52 [concrete = constants.%Optional.561] {
// CHECK:STDOUT:       %Core.ref.loc8_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc8_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc8_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc8_52: %OptionalStorage.type = facet_value %i32.loc8_49, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %.loc8_52.2: %OptionalStorage.type = converted %i32.loc8_49, %OptionalStorage.facet.loc8_52 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %Optional.loc8_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.561]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.561 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsGt.decl: %IsGt.type = fn_decl @IsGt [concrete = constants.%IsGt] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.ac2 = value_param_pattern [concrete = constants.%a.param_patt.8ea]
// CHECK:STDOUT:     %a.patt: %pattern_type.ac2 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.402]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.ac2 = value_param_pattern [concrete = constants.%b.param_patt.f35]
// CHECK:STDOUT:     %b.patt: %pattern_type.ac2 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.97a]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc9_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc9_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc9_58.2: Core.Form = init_form %.loc9_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.561 = value_param call_param0
// CHECK:STDOUT:     %.loc9_29.1: type = splice_block %Optional.loc9_29 [concrete = constants.%Optional.561] {
// CHECK:STDOUT:       %Core.ref.loc9_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc9_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc9_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc9_29: %OptionalStorage.type = facet_value %i32.loc9_26, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %.loc9_29.2: %OptionalStorage.type = converted %i32.loc9_26, %OptionalStorage.facet.loc9_29 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %Optional.loc9_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.561]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.561 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.561 = value_param call_param1
// CHECK:STDOUT:     %.loc9_52.1: type = splice_block %Optional.loc9_52 [concrete = constants.%Optional.561] {
// CHECK:STDOUT:       %Core.ref.loc9_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc9_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc9_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc9_52: %OptionalStorage.type = facet_value %i32.loc9_49, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %.loc9_52.2: %OptionalStorage.type = converted %i32.loc9_49, %OptionalStorage.facet.loc9_52 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %Optional.loc9_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.561]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.561 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsGe.decl: %IsGe.type = fn_decl @IsGe [concrete = constants.%IsGe] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.ac2 = value_param_pattern [concrete = constants.%a.param_patt.8ea]
// CHECK:STDOUT:     %a.patt: %pattern_type.ac2 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.402]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.ac2 = value_param_pattern [concrete = constants.%b.param_patt.f35]
// CHECK:STDOUT:     %b.patt: %pattern_type.ac2 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.97a]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc10_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc10_58.2: Core.Form = init_form %.loc10_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.561 = value_param call_param0
// CHECK:STDOUT:     %.loc10_29.1: type = splice_block %Optional.loc10_29 [concrete = constants.%Optional.561] {
// CHECK:STDOUT:       %Core.ref.loc10_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc10_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc10_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc10_29: %OptionalStorage.type = facet_value %i32.loc10_26, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %.loc10_29.2: %OptionalStorage.type = converted %i32.loc10_26, %OptionalStorage.facet.loc10_29 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %Optional.loc10_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.561]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.561 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.561 = value_param call_param1
// CHECK:STDOUT:     %.loc10_52.1: type = splice_block %Optional.loc10_52 [concrete = constants.%Optional.561] {
// CHECK:STDOUT:       %Core.ref.loc10_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc10_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc10_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc10_52: %OptionalStorage.type = facet_value %i32.loc10_49, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %.loc10_52.2: %OptionalStorage.type = converted %i32.loc10_49, %OptionalStorage.facet.loc10_52 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %Optional.loc10_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.561]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.561 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsEq(%a.param: %Optional.561, %b.param: %Optional.561) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.561 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.561 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.d5f = impl_witness_access constants.%EqWith.impl_witness.8b6, element0 [concrete = constants.%Optional.as.EqWith.impl.Equal.d4b]
// CHECK:STDOUT:   %bound_method.loc5_74.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %facet_value.loc5_74.1: %facet_type.c2ff1f.1 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%EqWith.impl_witness.9a0) [concrete = constants.%facet_value.94f]
// CHECK:STDOUT:   %.loc5_74.1: %facet_type.c2ff1f.1 = converted constants.%i32, %facet_value.loc5_74.1 [concrete = constants.%facet_value.94f]
// CHECK:STDOUT:   %facet_value.loc5_74.2: %facet_type.c2ff1f.1 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%EqWith.impl_witness.9a0) [concrete = constants.%facet_value.94f]
// CHECK:STDOUT:   %.loc5_74.2: %facet_type.c2ff1f.1 = converted constants.%i32, %facet_value.loc5_74.2 [concrete = constants.%facet_value.94f]
// CHECK:STDOUT:   %facet_value.loc5_74.3: %facet_type.c2ff1f.1 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%EqWith.impl_witness.9a0) [concrete = constants.%facet_value.94f]
// CHECK:STDOUT:   %.loc5_74.3: %facet_type.c2ff1f.1 = converted constants.%i32, %facet_value.loc5_74.3 [concrete = constants.%facet_value.94f]
// CHECK:STDOUT:   %facet_value.loc5_74.4: %facet_type.c2ff1f.1 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%EqWith.impl_witness.9a0) [concrete = constants.%facet_value.94f]
// CHECK:STDOUT:   %.loc5_74.4: %facet_type.c2ff1f.1 = converted constants.%i32, %facet_value.loc5_74.4 [concrete = constants.%facet_value.94f]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.EqWith.impl.Equal(constants.%facet_value.94f) [concrete = constants.%Optional.as.EqWith.impl.Equal.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc5_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsNe(%a.param: %Optional.561, %b.param: %Optional.561) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.561 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.561 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1: %.99c = impl_witness_access constants.%EqWith.impl_witness.8b6, element1 [concrete = constants.%Optional.as.EqWith.impl.NotEqual.dde]
// CHECK:STDOUT:   %bound_method.loc6_74.1: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   %facet_value.loc6_74.1: %facet_type.c2ff1f.1 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%EqWith.impl_witness.9a0) [concrete = constants.%facet_value.94f]
// CHECK:STDOUT:   %.loc6_74.1: %facet_type.c2ff1f.1 = converted constants.%i32, %facet_value.loc6_74.1 [concrete = constants.%facet_value.94f]
// CHECK:STDOUT:   %facet_value.loc6_74.2: %facet_type.c2ff1f.1 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%EqWith.impl_witness.9a0) [concrete = constants.%facet_value.94f]
// CHECK:STDOUT:   %.loc6_74.2: %facet_type.c2ff1f.1 = converted constants.%i32, %facet_value.loc6_74.2 [concrete = constants.%facet_value.94f]
// CHECK:STDOUT:   %facet_value.loc6_74.3: %facet_type.c2ff1f.1 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%EqWith.impl_witness.9a0) [concrete = constants.%facet_value.94f]
// CHECK:STDOUT:   %.loc6_74.3: %facet_type.c2ff1f.1 = converted constants.%i32, %facet_value.loc6_74.3 [concrete = constants.%facet_value.94f]
// CHECK:STDOUT:   %facet_value.loc6_74.4: %facet_type.c2ff1f.1 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%EqWith.impl_witness.9a0) [concrete = constants.%facet_value.94f]
// CHECK:STDOUT:   %.loc6_74.4: %facet_type.c2ff1f.1 = converted constants.%i32, %facet_value.loc6_74.4 [concrete = constants.%facet_value.94f]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem1, @Optional.as.EqWith.impl.NotEqual(constants.%facet_value.94f) [concrete = constants.%Optional.as.EqWith.impl.NotEqual.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.call: init bool = call %bound_method.loc6_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.EqWith.impl.NotEqual.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsLt(%a.param: %Optional.561, %b.param: %Optional.561) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.561 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.561 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.db9 = impl_witness_access constants.%OrderedWith.impl_witness.ad1, element0 [concrete = constants.%Optional.as.OrderedWith.impl.Less.f17]
// CHECK:STDOUT:   %bound_method.loc7_74.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %facet_value.loc7_74.1: %facet_type.c2ff1f.2 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%OrderedWith.impl_witness.3c6) [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %.loc7_74.1: %facet_type.c2ff1f.2 = converted constants.%i32, %facet_value.loc7_74.1 [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %facet_value.loc7_74.2: %facet_type.c2ff1f.2 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%OrderedWith.impl_witness.3c6) [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %.loc7_74.2: %facet_type.c2ff1f.2 = converted constants.%i32, %facet_value.loc7_74.2 [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %facet_value.loc7_74.3: %facet_type.c2ff1f.2 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%OrderedWith.impl_witness.3c6) [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %.loc7_74.3: %facet_type.c2ff1f.2 = converted constants.%i32, %facet_value.loc7_74.3 [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %facet_value.loc7_74.4: %facet_type.c2ff1f.2 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%OrderedWith.impl_witness.3c6) [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %.loc7_74.4: %facet_type.c2ff1f.2 = converted constants.%i32, %facet_value.loc7_74.4 [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.OrderedWith.impl.Less(constants.%facet_value.7a0) [concrete = constants.%Optional.as.OrderedWith.impl.Less.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.call: init bool = call %bound_method.loc7_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.OrderedWith.impl.Less.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsLe(%a.param: %Optional.561, %b.param: %Optional.561) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.561 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.561 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1: %.29a = impl_witness_access constants.%OrderedWith.impl_witness.ad1, element1 [concrete = constants.%Optional.as.OrderedWith.impl.LessOrEquivalent.cec]
// CHECK:STDOUT:   %bound_method.loc8_74.1: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   %facet_value.loc8_74.1: %facet_type.c2ff1f.2 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%OrderedWith.impl_witness.3c6) [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %.loc8_74.1: %facet_type.c2ff1f.2 = converted constants.%i32, %facet_value.loc8_74.1 [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %facet_value.loc8_74.2: %facet_type.c2ff1f.2 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%OrderedWith.impl_witness.3c6) [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %.loc8_74.2: %facet_type.c2ff1f.2 = converted constants.%i32, %facet_value.loc8_74.2 [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %facet_value.loc8_74.3: %facet_type.c2ff1f.2 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%OrderedWith.impl_witness.3c6) [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %.loc8_74.3: %facet_type.c2ff1f.2 = converted constants.%i32, %facet_value.loc8_74.3 [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %facet_value.loc8_74.4: %facet_type.c2ff1f.2 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%OrderedWith.impl_witness.3c6) [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %.loc8_74.4: %facet_type.c2ff1f.2 = converted constants.%i32, %facet_value.loc8_74.4 [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem1, @Optional.as.OrderedWith.impl.LessOrEquivalent(constants.%facet_value.7a0) [concrete = constants.%Optional.as.OrderedWith.impl.LessOrEquivalent.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.call: init bool = call %bound_method.loc8_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.OrderedWith.impl.LessOrEquivalent.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsGt(%a.param: %Optional.561, %b.param: %Optional.561) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.561 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.561 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem2: %.a98 = impl_witness_access constants.%OrderedWith.impl_witness.ad1, element2 [concrete = constants.%Optional.as.OrderedWith.impl.Greater.e7b]
// CHECK:STDOUT:   %bound_method.loc9_74.1: <bound method> = bound_method %a.ref, %impl.elem2
// CHECK:STDOUT:   %facet_value.loc9_74.1: %facet_type.c2ff1f.2 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%OrderedWith.impl_witness.3c6) [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %.loc9_74.1: %facet_type.c2ff1f.2 = converted constants.%i32, %facet_value.loc9_74.1 [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %facet_value.loc9_74.2: %facet_type.c2ff1f.2 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%OrderedWith.impl_witness.3c6) [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %.loc9_74.2: %facet_type.c2ff1f.2 = converted constants.%i32, %facet_value.loc9_74.2 [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %facet_value.loc9_74.3: %facet_type.c2ff1f.2 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%OrderedWith.impl_witness.3c6) [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %.loc9_74.3: %facet_type.c2ff1f.2 = converted constants.%i32, %facet_value.loc9_74.3 [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %facet_value.loc9_74.4: %facet_type.c2ff1f.2 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%OrderedWith.impl_witness.3c6) [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %.loc9_74.4: %facet_type.c2ff1f.2 = converted constants.%i32, %facet_value.loc9_74.4 [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem2, @Optional.as.OrderedWith.impl.Greater(constants.%facet_value.7a0) [concrete = constants.%Optional.as.OrderedWith.impl.Greater.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.call: init bool = call %bound_method.loc9_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.OrderedWith.impl.Greater.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsGe(%a.param: %Optional.561, %b.param: %Optional.561) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.561 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.561 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem3: %.aca = impl_witness_access constants.%OrderedWith.impl_witness.ad1, element3 [concrete = constants.%Optional.as.OrderedWith.impl.GreaterOrEquivalent.e80]
// CHECK:STDOUT:   %bound_method.loc10_74.1: <bound method> = bound_method %a.ref, %impl.elem3
// CHECK:STDOUT:   %facet_value.loc10_74.1: %facet_type.c2ff1f.2 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%OrderedWith.impl_witness.3c6) [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %.loc10_74.1: %facet_type.c2ff1f.2 = converted constants.%i32, %facet_value.loc10_74.1 [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %facet_value.loc10_74.2: %facet_type.c2ff1f.2 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%OrderedWith.impl_witness.3c6) [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %.loc10_74.2: %facet_type.c2ff1f.2 = converted constants.%i32, %facet_value.loc10_74.2 [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %facet_value.loc10_74.3: %facet_type.c2ff1f.2 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%OrderedWith.impl_witness.3c6) [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %.loc10_74.3: %facet_type.c2ff1f.2 = converted constants.%i32, %facet_value.loc10_74.3 [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %facet_value.loc10_74.4: %facet_type.c2ff1f.2 = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%OrderedWith.impl_witness.3c6) [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %.loc10_74.4: %facet_type.c2ff1f.2 = converted constants.%i32, %facet_value.loc10_74.4 [concrete = constants.%facet_value.7a0]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem3, @Optional.as.OrderedWith.impl.GreaterOrEquivalent(constants.%facet_value.7a0) [concrete = constants.%Optional.as.OrderedWith.impl.GreaterOrEquivalent.specific_fn]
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
// CHECK:STDOUT:   %EqWith.type.686: type = facet_type <@EqWith, @EqWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.bd1: %EqWith.type.686 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.92e: type = assoc_entity_type @EqWith, @EqWith(%Other) [symbolic]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.4e5: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Other, %Self.bd1) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.74d: %EqWith.WithSelf.Equal.type.4e5 = struct_value () [symbolic]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %BitAndWith.type.a06: type = generic_interface_type @BitAndWith [concrete]
// CHECK:STDOUT:   %BitAndWith.generic: %BitAndWith.type.a06 = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndWith.type.7f7: type = facet_type <@BitAndWith, @BitAndWith(type)> [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness: <witness> = impl_witness imports.%BitAndWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %BitAndWith.facet: %BitAndWith.type.7f7 = facet_value type, (%BitAndWith.impl_witness) [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.1a6: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(type, %BitAndWith.facet) [concrete]
// CHECK:STDOUT:   %.b4e: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.1a6, %BitAndWith.facet [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.type: type = fn_type @type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op: %type.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound.7a5: <bound method> = bound_method %Eq.type, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type.bd0e00.1: type = facet_type <@Copy & @Eq> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound.e6a: <bound method> = bound_method %facet_type.bd0e00.1, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type.bd0e00.2: type = facet_type <@Copy & @Eq & @Destroy> [concrete]
// CHECK:STDOUT:   %pattern_type.e81def.1: type = pattern_type %facet_type.bd0e00.2 [concrete]
// CHECK:STDOUT:   %T.patt.fe60cd.1: %pattern_type.e81def.1 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.f84392.1: %facet_type.bd0e00.2 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %facet_type.bd0e00.3: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.f84392.2: %facet_type.bd0e00.3 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.476: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.f84392.2) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.18e: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.f84392.2) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.463: %T.as_type.as.OptionalStorage.impl.Has.type.18e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.74b: <witness> = lookup_impl_witness %DefaultOptionalStorage.476, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.5f7: <witness> = lookup_impl_witness %DefaultOptionalStorage.476, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.00c: %Destroy.type = facet_value %DefaultOptionalStorage.476, (%DestroyImpl.lookup_impl_witness.5f7, %SubobjectDestroy.lookup_impl_witness.74b) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.c1cc3e.2: type = facet_access_type %T.f84392.1 [symbolic]
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness.5c1: <witness> = lookup_impl_witness %T.f84392.1, @OptionalStorage [symbolic]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.bf276c.2: <witness> = lookup_impl_witness %T.f84392.1, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.70f32c.2: <witness> = lookup_impl_witness %T.f84392.1, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %OptionalStorage.facet.c01: %OptionalStorage.type = facet_value %T.as_type.c1cc3e.2, (%OptionalStorage.lookup_impl_witness.5c1) [symbolic]
// CHECK:STDOUT:   %Optional.ab2: type = class_type @Optional, @Optional(%OptionalStorage.facet.c01) [symbolic]
// CHECK:STDOUT:   %pattern_type.80a: type = pattern_type %Optional.ab2 [symbolic]
// CHECK:STDOUT:   %a.param_patt.1b3: %pattern_type.80a = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.93c: %pattern_type.80a = wrapper_binding_pattern a, %a.param_patt.1b3 [symbolic]
// CHECK:STDOUT:   %b.param_patt.83d: %pattern_type.80a = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.e50: %pattern_type.80a = wrapper_binding_pattern b, %b.param_patt.83d [symbolic]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Same.type: type = fn_type @Same [concrete]
// CHECK:STDOUT:   %Same: %Same.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.e50: <witness> = require_complete_type %Optional.ab2 [symbolic]
// CHECK:STDOUT:   %EqWith.type.0c8: type = facet_type <@EqWith, @EqWith(%Optional.ab2)> [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.46d: type = assoc_entity_type @EqWith, @EqWith(%Optional.ab2) [symbolic]
// CHECK:STDOUT:   %assoc0.d99: %EqWith.assoc_type.46d = assoc_entity element0, imports.%Core.import_ref.def [symbolic]
// CHECK:STDOUT:   %require_complete.64c: <witness> = require_complete_type %EqWith.type.0c8 [symbolic]
// CHECK:STDOUT:   %assoc0.485f43.3: %EqWith.assoc_type.92e = assoc_entity element0, imports.%Core.import_ref.a05e82.3 [symbolic]
// CHECK:STDOUT:   %facet_type.c2f: type = facet_type <@OptionalStorage & @Eq & @Destroy> [concrete]
// CHECK:STDOUT:   %T.220e40.2: %facet_type.c2f = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.f40: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%T.220e40.2) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.96a: %Optional.as.EqWith.impl.Equal.type.f40 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness.d25: <witness> = lookup_impl_witness %T.f84392.1, @EqWith, @EqWith(%T.as_type.c1cc3e.2) [symbolic]
// CHECK:STDOUT:   %facet_value.36b: %facet_type.c2f = facet_value %T.as_type.c1cc3e.2, (%EqWith.lookup_impl_witness.d25, %DestroyImpl.lookup_impl_witness.bf276c.2, %SubobjectDestroy.lookup_impl_witness.70f32c.2, %OptionalStorage.lookup_impl_witness.5c1) [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.b55: <witness> = impl_witness imports.%EqWith.impl_witness_table.bf6, @Optional.as.EqWith.impl(%facet_value.36b) [symbolic]
// CHECK:STDOUT:   %EqWith.facet.d5e: %EqWith.type.0c8 = facet_value %Optional.ab2, (%EqWith.impl_witness.b55) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.9e1: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.ab2, %EqWith.facet.d5e) [symbolic]
// CHECK:STDOUT:   %.9ab: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.9e1, %EqWith.facet.d5e [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.87c: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value.36b) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.97d: %Optional.as.EqWith.impl.Equal.type.87c = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn.29f: <specific function> = specific_function %Optional.as.EqWith.impl.Equal.97d, @Optional.as.EqWith.impl.Equal(%facet_value.36b) [symbolic]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.ecc: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.0fb: %SubobjectDestroy.type = facet_value %i64, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.92e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.0fb) [concrete]
// CHECK:STDOUT:   %facet_value.3bb: %facet_type.bd0e00.3 = facet_value %i64, (%Copy.impl_witness.ecc, %DestroyImpl.impl_witness.92e, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.ba7: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.3bb) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.0af: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.1c4, @T.as_type.as.OptionalStorage.impl(%facet_value.3bb) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.74e: %OptionalStorage.type = facet_value %i64, (%OptionalStorage.impl_witness.0af) [concrete]
// CHECK:STDOUT:   %Optional.091: type = class_type @Optional, @Optional(%OptionalStorage.facet.74e) [concrete]
// CHECK:STDOUT:   %pattern_type.1498: type = pattern_type %Optional.091 [concrete]
// CHECK:STDOUT:   %a.param_patt.e18: %pattern_type.1498 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.81a: %pattern_type.1498 = wrapper_binding_pattern a, %a.param_patt.e18 [concrete]
// CHECK:STDOUT:   %UseSame.type: type = fn_type @UseSame [concrete]
// CHECK:STDOUT:   %UseSame: %UseSame.type = struct_value () [concrete]
// CHECK:STDOUT:   %complete_type.cef: <witness> = complete_type_witness %DefaultOptionalStorage.ba7 [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.802: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.c0a: %Int.as.EqWith.impl.Equal.type.802 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.9f5: <witness> = impl_witness imports.%EqWith.impl_witness_table.b09, @Int.as.EqWith.impl.add(%int_64, %int_64) [concrete]
// CHECK:STDOUT:   %facet_value.c05: %facet_type.bd0e00.2 = facet_value %i64, (%EqWith.impl_witness.9f5, %Copy.impl_witness.ecc, %DestroyImpl.impl_witness.92e, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %b.param_patt.4b4: %pattern_type.1498 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.e21: %pattern_type.1498 = wrapper_binding_pattern b, %b.param_patt.4b4 [concrete]
// CHECK:STDOUT:   %Same.specific_fn: <specific function> = specific_function %Same, @Same(%facet_value.c05) [concrete]
// CHECK:STDOUT:   %EqWith.type.a24: type = facet_type <@EqWith, @EqWith(%Optional.091)> [concrete]
// CHECK:STDOUT:   %EqWith.assoc_type.fbf: type = assoc_entity_type @EqWith, @EqWith(%Optional.091) [concrete]
// CHECK:STDOUT:   %assoc0.9f7: %EqWith.assoc_type.fbf = assoc_entity element0, imports.%Core.import_ref.def [concrete]
// CHECK:STDOUT:   %complete_type.658: <witness> = complete_type_witness %EqWith.type.a24 [concrete]
// CHECK:STDOUT:   %facet_value.408: %facet_type.c2f = facet_value %i64, (%EqWith.impl_witness.9f5, %DestroyImpl.impl_witness.92e, %custom_witness.b80ef6.2, %OptionalStorage.impl_witness.0af) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.4fd: <witness> = impl_witness imports.%EqWith.impl_witness_table.bf6, @Optional.as.EqWith.impl(%facet_value.408) [concrete]
// CHECK:STDOUT:   %EqWith.facet.d52: %EqWith.type.a24 = facet_value %Optional.091, (%EqWith.impl_witness.4fd) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ef6: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.091, %EqWith.facet.d52) [concrete]
// CHECK:STDOUT:   %.0c8: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ef6, %EqWith.facet.d52 [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.89d: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value.408) [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.7e3: %Optional.as.EqWith.impl.Equal.type.89d = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn.f68: <specific function> = specific_function %Optional.as.EqWith.impl.Equal.7e3, @Optional.as.EqWith.impl.Equal(%facet_value.408) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Eq = %Core.Eq
// CHECK:STDOUT:     .Copy = %Core.Copy.e5d
// CHECK:STDOUT:     .BitAndWith = %Core.BitAndWith
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Eq: type = import_ref Core//prelude/operators/comparison, Eq, loaded [concrete = constants.%Eq.type]
// CHECK:STDOUT:   %Core.import_ref.f86: @EqWith.WithSelf.%EqWith.assoc_type (%EqWith.assoc_type.92e) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%assoc0 (constants.%assoc0.485f43.3)]
// CHECK:STDOUT:   %Core.import_ref.def: @EqWith.WithSelf.%EqWith.WithSelf.Equal.type (%EqWith.WithSelf.Equal.type.4e5) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%EqWith.WithSelf.Equal (constants.%EqWith.WithSelf.Equal.74d)]
// CHECK:STDOUT:   %Core.Copy.e5d: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.BitAndWith: %BitAndWith.type.a06 = import_ref Core//prelude/operators/bitwise, BitAndWith, loaded [concrete = constants.%BitAndWith.generic]
// CHECK:STDOUT:   %Core.import_ref.05b = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9c34: %type.as.BitAndWith.impl.Op.type = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table = impl_witness_table (%Core.import_ref.05b, %Core.import_ref.9c34), @type.as.BitAndWith.impl [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.e6b: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.00c)]
// CHECK:STDOUT:   %Core.import_ref.138 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.e46 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.801: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.18e) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.463)]
// CHECK:STDOUT:   %Core.import_ref.79d = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.a6a = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.1c4 = impl_witness_table (%Core.import_ref.e6b, %Core.import_ref.138, %Core.import_ref.e46, %Core.import_ref.801, %Core.import_ref.79d, %Core.import_ref.a6a), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d0: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a5e = impl_witness_table (%Core.import_ref.74d0), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.a05e82.3 = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.8a1: @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal.type (%Optional.as.EqWith.impl.Equal.type.f40) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.96a)]
// CHECK:STDOUT:   %Core.import_ref.d9c3 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.bf6 = impl_witness_table (%Core.import_ref.8a1, %Core.import_ref.d9c3), @Optional.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.import_ref.6e2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.6e2), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.35a: @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.802) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.c0a)]
// CHECK:STDOUT:   %Core.import_ref.6f7 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.b09 = impl_witness_table (%Core.import_ref.35a, %Core.import_ref.6f7), @Int.as.EqWith.impl.add [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Same.decl: %Same.type = fn_decl @Same [concrete = constants.%Same] {
// CHECK:STDOUT:     %T.patt.loc5_10.1: %pattern_type.e81def.1 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_10.2 (constants.%T.patt.fe60cd.1)]
// CHECK:STDOUT:     %a.param_patt.loc5_49.1: @Same.%pattern_type (%pattern_type.80a) = value_param_pattern [symbolic = %a.param_patt.loc5_49.2 (constants.%a.param_patt.1b3)]
// CHECK:STDOUT:     %a.patt.loc5_49.1: @Same.%pattern_type (%pattern_type.80a) = wrapper_binding_pattern a, %a.param_patt.loc5_49.1 [symbolic = %a.patt.loc5_49.2 (constants.%a.patt.93c)]
// CHECK:STDOUT:     %b.param_patt.loc6_49.1: @Same.%pattern_type (%pattern_type.80a) = value_param_pattern [symbolic = %b.param_patt.loc6_49.2 (constants.%b.param_patt.83d)]
// CHECK:STDOUT:     %b.patt.loc6_49.1: @Same.%pattern_type (%pattern_type.80a) = wrapper_binding_pattern b, %b.param_patt.loc6_49.1 [symbolic = %b.patt.loc6_49.2 (constants.%b.patt.e50)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc6_72.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc6_72.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc6_72.2: Core.Form = init_form %.loc6_72.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %.loc5_32.1: type = splice_block %.loc5_32.3 [concrete = constants.%facet_type.bd0e00.2] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref.loc5_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Eq.ref: type = name_ref Eq, imports.%Core.Eq [concrete = constants.%Eq.type]
// CHECK:STDOUT:       %Core.ref.loc5_22: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy.e5d [concrete = constants.%Copy.type]
// CHECK:STDOUT:       %impl.elem1.loc5_20: %.b4e = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method.loc5_20: <bound method> = bound_method %Eq.ref, %impl.elem1.loc5_20 [concrete = constants.%type.as.BitAndWith.impl.Op.bound.7a5]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call.loc5_20: init type = call %bound_method.loc5_20(%Eq.ref, %Copy.ref) [concrete = constants.%facet_type.bd0e00.1]
// CHECK:STDOUT:       %Core.ref.loc5_34: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Destroy.ref: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:       %impl.elem1.loc5_32: %.b4e = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method.loc5_32: <bound method> = bound_method %type.as.BitAndWith.impl.Op.call.loc5_20, %impl.elem1.loc5_32 [concrete = constants.%type.as.BitAndWith.impl.Op.bound.e6a]
// CHECK:STDOUT:       %.loc5_20.1: type = value_of_initializer %type.as.BitAndWith.impl.Op.call.loc5_20 [concrete = constants.%facet_type.bd0e00.1]
// CHECK:STDOUT:       %.loc5_20.2: type = converted %type.as.BitAndWith.impl.Op.call.loc5_20, %.loc5_20.1 [concrete = constants.%facet_type.bd0e00.1]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call.loc5_32: init type = call %bound_method.loc5_32(%.loc5_20.2, %Destroy.ref) [concrete = constants.%facet_type.bd0e00.2]
// CHECK:STDOUT:       %.loc5_32.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call.loc5_32 [concrete = constants.%facet_type.bd0e00.2]
// CHECK:STDOUT:       %.loc5_32.3: type = converted %type.as.BitAndWith.impl.Op.call.loc5_32, %.loc5_32.2 [concrete = constants.%facet_type.bd0e00.2]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc5_10.2: %facet_type.bd0e00.2 = symbolic_binding T, 0 [symbolic = %T.loc5_10.1 (constants.%T.f84392.1)]
// CHECK:STDOUT:     %a.param: @Same.%Optional.loc5_66.1 (%Optional.ab2) = value_param call_param0
// CHECK:STDOUT:     %.loc5_66.1: type = splice_block %Optional.loc5_66.2 [symbolic = %Optional.loc5_66.1 (constants.%Optional.ab2)] {
// CHECK:STDOUT:       %Core.ref.loc5_51: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc5: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %T.ref.loc5: %facet_type.bd0e00.2 = name_ref T, %T.loc5_10.2 [symbolic = %T.loc5_10.1 (constants.%T.f84392.1)]
// CHECK:STDOUT:       %T.as_type.loc5_66.2: type = facet_access_type %T.ref.loc5 [symbolic = %T.as_type.loc5_66.1 (constants.%T.as_type.c1cc3e.2)]
// CHECK:STDOUT:       %OptionalStorage.facet.loc5_66.2: %OptionalStorage.type = facet_value %T.as_type.loc5_66.2, (constants.%OptionalStorage.lookup_impl_witness.5c1) [symbolic = %OptionalStorage.facet.loc5_66.1 (constants.%OptionalStorage.facet.c01)]
// CHECK:STDOUT:       %.loc5_66.2: %OptionalStorage.type = converted %T.ref.loc5, %OptionalStorage.facet.loc5_66.2 [symbolic = %OptionalStorage.facet.loc5_66.1 (constants.%OptionalStorage.facet.c01)]
// CHECK:STDOUT:       %Optional.loc5_66.2: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.c01) [symbolic = %Optional.loc5_66.1 (constants.%Optional.ab2)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: @Same.%Optional.loc5_66.1 (%Optional.ab2) = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: @Same.%Optional.loc5_66.1 (%Optional.ab2) = value_param call_param1
// CHECK:STDOUT:     %.loc6_66.1: type = splice_block %Optional.loc6 [symbolic = %Optional.loc5_66.1 (constants.%Optional.ab2)] {
// CHECK:STDOUT:       %Core.ref.loc6: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc6: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %T.ref.loc6: %facet_type.bd0e00.2 = name_ref T, %T.loc5_10.2 [symbolic = %T.loc5_10.1 (constants.%T.f84392.1)]
// CHECK:STDOUT:       %T.as_type.loc6: type = facet_access_type %T.ref.loc6 [symbolic = %T.as_type.loc5_66.1 (constants.%T.as_type.c1cc3e.2)]
// CHECK:STDOUT:       %OptionalStorage.facet.loc6: %OptionalStorage.type = facet_value %T.as_type.loc6, (constants.%OptionalStorage.lookup_impl_witness.5c1) [symbolic = %OptionalStorage.facet.loc5_66.1 (constants.%OptionalStorage.facet.c01)]
// CHECK:STDOUT:       %.loc6_66.2: %OptionalStorage.type = converted %T.ref.loc6, %OptionalStorage.facet.loc6 [symbolic = %OptionalStorage.facet.loc5_66.1 (constants.%OptionalStorage.facet.c01)]
// CHECK:STDOUT:       %Optional.loc6: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.c01) [symbolic = %Optional.loc5_66.1 (constants.%Optional.ab2)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: @Same.%Optional.loc5_66.1 (%Optional.ab2) = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %UseSame.decl: %UseSame.type = fn_decl @UseSame [concrete = constants.%UseSame] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.1498 = value_param_pattern [concrete = constants.%a.param_patt.e18]
// CHECK:STDOUT:     %a.patt: %pattern_type.1498 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.81a]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc10_38.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_38.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc10_38.2: Core.Form = init_form %.loc10_38.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.091 = value_param call_param0
// CHECK:STDOUT:     %.loc10_32.1: type = splice_block %Optional [concrete = constants.%Optional.091] {
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %OptionalStorage.facet: %OptionalStorage.type = facet_value %i64, (constants.%OptionalStorage.impl_witness.0af) [concrete = constants.%OptionalStorage.facet.74e]
// CHECK:STDOUT:       %.loc10_32.2: %OptionalStorage.type = converted %i64, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.74e]
// CHECK:STDOUT:       %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.74e) [concrete = constants.%Optional.091]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.091 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param1
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Same(%T.loc5_10.2: %facet_type.bd0e00.2) {
// CHECK:STDOUT:   %T.patt.loc5_10.2: %pattern_type.e81def.1 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_10.2 (constants.%T.patt.fe60cd.1)]
// CHECK:STDOUT:   %T.loc5_10.1: %facet_type.bd0e00.2 = symbolic_binding T, 0 [symbolic = %T.loc5_10.1 (constants.%T.f84392.1)]
// CHECK:STDOUT:   %T.as_type.loc5_66.1: type = facet_access_type %T.loc5_10.1 [symbolic = %T.as_type.loc5_66.1 (constants.%T.as_type.c1cc3e.2)]
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_10.1, @OptionalStorage [symbolic = %OptionalStorage.lookup_impl_witness (constants.%OptionalStorage.lookup_impl_witness.5c1)]
// CHECK:STDOUT:   %OptionalStorage.facet.loc5_66.1: %OptionalStorage.type = facet_value %T.as_type.loc5_66.1, (%OptionalStorage.lookup_impl_witness) [symbolic = %OptionalStorage.facet.loc5_66.1 (constants.%OptionalStorage.facet.c01)]
// CHECK:STDOUT:   %Optional.loc5_66.1: type = class_type @Optional, @Optional(%OptionalStorage.facet.loc5_66.1) [symbolic = %Optional.loc5_66.1 (constants.%Optional.ab2)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Optional.loc5_66.1 [symbolic = %pattern_type (constants.%pattern_type.80a)]
// CHECK:STDOUT:   %a.param_patt.loc5_49.2: @Same.%pattern_type (%pattern_type.80a) = value_param_pattern [symbolic = %a.param_patt.loc5_49.2 (constants.%a.param_patt.1b3)]
// CHECK:STDOUT:   %a.patt.loc5_49.2: @Same.%pattern_type (%pattern_type.80a) = wrapper_binding_pattern a, %a.param_patt.loc5_49.2 [symbolic = %a.patt.loc5_49.2 (constants.%a.patt.93c)]
// CHECK:STDOUT:   %b.param_patt.loc6_49.2: @Same.%pattern_type (%pattern_type.80a) = value_param_pattern [symbolic = %b.param_patt.loc6_49.2 (constants.%b.param_patt.83d)]
// CHECK:STDOUT:   %b.patt.loc6_49.2: @Same.%pattern_type (%pattern_type.80a) = wrapper_binding_pattern b, %b.param_patt.loc6_49.2 [symbolic = %b.patt.loc6_49.2 (constants.%b.patt.e50)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5: <witness> = require_complete_type %Optional.loc5_66.1 [symbolic = %require_complete.loc5 (constants.%require_complete.e50)]
// CHECK:STDOUT:   %EqWith.type.loc7_12.2: type = facet_type <@EqWith, @EqWith(%Optional.loc5_66.1)> [symbolic = %EqWith.type.loc7_12.2 (constants.%EqWith.type.0c8)]
// CHECK:STDOUT:   %require_complete.loc7: <witness> = require_complete_type %EqWith.type.loc7_12.2 [symbolic = %require_complete.loc7 (constants.%require_complete.64c)]
// CHECK:STDOUT:   %EqWith.assoc_type: type = assoc_entity_type @EqWith, @EqWith(%Optional.loc5_66.1) [symbolic = %EqWith.assoc_type (constants.%EqWith.assoc_type.46d)]
// CHECK:STDOUT:   %assoc0: @Same.%EqWith.assoc_type (%EqWith.assoc_type.46d) = assoc_entity element0, imports.%Core.import_ref.def [symbolic = %assoc0 (constants.%assoc0.d99)]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_10.1, @EqWith, @EqWith(%T.as_type.loc5_66.1) [symbolic = %EqWith.lookup_impl_witness (constants.%EqWith.lookup_impl_witness.d25)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_10.1, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.bf276c.2)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_10.1, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.70f32c.2)]
// CHECK:STDOUT:   %facet_value.loc7_12.5: %facet_type.c2f = facet_value %T.as_type.loc5_66.1, (%EqWith.lookup_impl_witness, %DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness, %OptionalStorage.lookup_impl_witness) [symbolic = %facet_value.loc7_12.5 (constants.%facet_value.36b)]
// CHECK:STDOUT:   %EqWith.impl_witness: <witness> = impl_witness imports.%EqWith.impl_witness_table.bf6, @Optional.as.EqWith.impl(%facet_value.loc7_12.5) [symbolic = %EqWith.impl_witness (constants.%EqWith.impl_witness.b55)]
// CHECK:STDOUT:   %EqWith.facet: @Same.%EqWith.type.loc7_12.2 (%EqWith.type.0c8) = facet_value %Optional.loc5_66.1, (%EqWith.impl_witness) [symbolic = %EqWith.facet (constants.%EqWith.facet.d5e)]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.loc5_66.1, %EqWith.facet) [symbolic = %EqWith.WithSelf.Equal.type (constants.%EqWith.WithSelf.Equal.type.9e1)]
// CHECK:STDOUT:   %.loc7_12.6: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type, %EqWith.facet [symbolic = %.loc7_12.6 (constants.%.9ab)]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value.loc7_12.5) [symbolic = %Optional.as.EqWith.impl.Equal.type (constants.%Optional.as.EqWith.impl.Equal.type.87c)]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal: @Same.%Optional.as.EqWith.impl.Equal.type (%Optional.as.EqWith.impl.Equal.type.87c) = struct_value () [symbolic = %Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.97d)]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl.Equal(%facet_value.loc7_12.5) [symbolic = %Optional.as.EqWith.impl.Equal.specific_fn (constants.%Optional.as.EqWith.impl.Equal.specific_fn.29f)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @Same.%Optional.loc5_66.1 (%Optional.ab2), %b.param: @Same.%Optional.loc5_66.1 (%Optional.ab2)) -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @Same.%Optional.loc5_66.1 (%Optional.ab2) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @Same.%Optional.loc5_66.1 (%Optional.ab2) = name_ref b, %b
// CHECK:STDOUT:     %EqWith.type.loc7_12.1: type = facet_type <@EqWith, @EqWith(constants.%Optional.ab2)> [symbolic = %EqWith.type.loc7_12.2 (constants.%EqWith.type.0c8)]
// CHECK:STDOUT:     %.loc7_12.1: @Same.%EqWith.assoc_type (%EqWith.assoc_type.46d) = specific_constant imports.%Core.import_ref.f86, @EqWith.WithSelf(constants.%Optional.ab2, constants.%Self.bd1) [symbolic = %assoc0 (constants.%assoc0.d99)]
// CHECK:STDOUT:     %Equal.ref: @Same.%EqWith.assoc_type (%EqWith.assoc_type.46d) = name_ref Equal, %.loc7_12.1 [symbolic = %assoc0 (constants.%assoc0.d99)]
// CHECK:STDOUT:     %impl.elem0: @Same.%.loc7_12.6 (%.9ab) = impl_witness_access constants.%EqWith.impl_witness.b55, element0 [symbolic = %Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.97d)]
// CHECK:STDOUT:     %bound_method.loc7_12.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:     %facet_value.loc7_12.1: %facet_type.c2f = facet_value constants.%T.as_type.c1cc3e.2, (constants.%EqWith.lookup_impl_witness.d25, constants.%DestroyImpl.lookup_impl_witness.bf276c.2, constants.%SubobjectDestroy.lookup_impl_witness.70f32c.2, constants.%OptionalStorage.lookup_impl_witness.5c1) [symbolic = %facet_value.loc7_12.5 (constants.%facet_value.36b)]
// CHECK:STDOUT:     %.loc7_12.2: %facet_type.c2f = converted constants.%T.as_type.c1cc3e.2, %facet_value.loc7_12.1 [symbolic = %facet_value.loc7_12.5 (constants.%facet_value.36b)]
// CHECK:STDOUT:     %facet_value.loc7_12.2: %facet_type.c2f = facet_value constants.%T.as_type.c1cc3e.2, (constants.%EqWith.lookup_impl_witness.d25, constants.%DestroyImpl.lookup_impl_witness.bf276c.2, constants.%SubobjectDestroy.lookup_impl_witness.70f32c.2, constants.%OptionalStorage.lookup_impl_witness.5c1) [symbolic = %facet_value.loc7_12.5 (constants.%facet_value.36b)]
// CHECK:STDOUT:     %.loc7_12.3: %facet_type.c2f = converted constants.%T.as_type.c1cc3e.2, %facet_value.loc7_12.2 [symbolic = %facet_value.loc7_12.5 (constants.%facet_value.36b)]
// CHECK:STDOUT:     %facet_value.loc7_12.3: %facet_type.c2f = facet_value constants.%T.as_type.c1cc3e.2, (constants.%EqWith.lookup_impl_witness.d25, constants.%DestroyImpl.lookup_impl_witness.bf276c.2, constants.%SubobjectDestroy.lookup_impl_witness.70f32c.2, constants.%OptionalStorage.lookup_impl_witness.5c1) [symbolic = %facet_value.loc7_12.5 (constants.%facet_value.36b)]
// CHECK:STDOUT:     %.loc7_12.4: %facet_type.c2f = converted constants.%T.as_type.c1cc3e.2, %facet_value.loc7_12.3 [symbolic = %facet_value.loc7_12.5 (constants.%facet_value.36b)]
// CHECK:STDOUT:     %facet_value.loc7_12.4: %facet_type.c2f = facet_value constants.%T.as_type.c1cc3e.2, (constants.%EqWith.lookup_impl_witness.d25, constants.%DestroyImpl.lookup_impl_witness.bf276c.2, constants.%SubobjectDestroy.lookup_impl_witness.70f32c.2, constants.%OptionalStorage.lookup_impl_witness.5c1) [symbolic = %facet_value.loc7_12.5 (constants.%facet_value.36b)]
// CHECK:STDOUT:     %.loc7_12.5: %facet_type.c2f = converted constants.%T.as_type.c1cc3e.2, %facet_value.loc7_12.4 [symbolic = %facet_value.loc7_12.5 (constants.%facet_value.36b)]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.EqWith.impl.Equal(constants.%facet_value.36b) [symbolic = %Optional.as.EqWith.impl.Equal.specific_fn (constants.%Optional.as.EqWith.impl.Equal.specific_fn.29f)]
// CHECK:STDOUT:     %bound_method.loc7_12.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:     %Optional.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc7_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:     return %Optional.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @UseSame(%a.param: %Optional.091) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Same.ref: %Same.type = name_ref Same, file.%Same.decl [concrete = constants.%Same]
// CHECK:STDOUT:   %a.ref.loc10_57: %Optional.091 = name_ref a, %a
// CHECK:STDOUT:   %a.ref.loc10_60: %Optional.091 = name_ref a, %a
// CHECK:STDOUT:   %facet_value.loc10_61.1: %facet_type.bd0e00.2 = facet_value constants.%i64, (constants.%EqWith.impl_witness.9f5, constants.%Copy.impl_witness.ecc, constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.2) [concrete = constants.%facet_value.c05]
// CHECK:STDOUT:   %.loc10_61.1: %facet_type.bd0e00.2 = converted constants.%i64, %facet_value.loc10_61.1 [concrete = constants.%facet_value.c05]
// CHECK:STDOUT:   %facet_value.loc10_61.2: %facet_type.bd0e00.2 = facet_value constants.%i64, (constants.%EqWith.impl_witness.9f5, constants.%Copy.impl_witness.ecc, constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.2) [concrete = constants.%facet_value.c05]
// CHECK:STDOUT:   %.loc10_61.2: %facet_type.bd0e00.2 = converted constants.%i64, %facet_value.loc10_61.2 [concrete = constants.%facet_value.c05]
// CHECK:STDOUT:   %facet_value.loc10_61.3: %facet_type.bd0e00.2 = facet_value constants.%i64, (constants.%EqWith.impl_witness.9f5, constants.%Copy.impl_witness.ecc, constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.2) [concrete = constants.%facet_value.c05]
// CHECK:STDOUT:   %.loc10_61.3: %facet_type.bd0e00.2 = converted constants.%i64, %facet_value.loc10_61.3 [concrete = constants.%facet_value.c05]
// CHECK:STDOUT:   %facet_value.loc10_61.4: %facet_type.bd0e00.2 = facet_value constants.%i64, (constants.%EqWith.impl_witness.9f5, constants.%Copy.impl_witness.ecc, constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.2) [concrete = constants.%facet_value.c05]
// CHECK:STDOUT:   %.loc10_61.4: %facet_type.bd0e00.2 = converted constants.%i64, %facet_value.loc10_61.4 [concrete = constants.%facet_value.c05]
// CHECK:STDOUT:   %Same.specific_fn: <specific function> = specific_function %Same.ref, @Same(constants.%facet_value.c05) [concrete = constants.%Same.specific_fn]
// CHECK:STDOUT:   %Same.call: init bool = call %Same.specific_fn(%a.ref.loc10_57, %a.ref.loc10_60)
// CHECK:STDOUT:   return %Same.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Same(constants.%T.f84392.1) {
// CHECK:STDOUT:   %T.patt.loc5_10.2 => constants.%T.patt.fe60cd.1
// CHECK:STDOUT:   %T.loc5_10.1 => constants.%T.f84392.1
// CHECK:STDOUT:   %T.as_type.loc5_66.1 => constants.%T.as_type.c1cc3e.2
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness => constants.%OptionalStorage.lookup_impl_witness.5c1
// CHECK:STDOUT:   %OptionalStorage.facet.loc5_66.1 => constants.%OptionalStorage.facet.c01
// CHECK:STDOUT:   %Optional.loc5_66.1 => constants.%Optional.ab2
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.80a
// CHECK:STDOUT:   %a.param_patt.loc5_49.2 => constants.%a.param_patt.1b3
// CHECK:STDOUT:   %a.patt.loc5_49.2 => constants.%a.patt.93c
// CHECK:STDOUT:   %b.param_patt.loc6_49.2 => constants.%b.param_patt.83d
// CHECK:STDOUT:   %b.patt.loc6_49.2 => constants.%b.patt.e50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Same(constants.%facet_value.c05) {
// CHECK:STDOUT:   %T.patt.loc5_10.2 => constants.%T.patt.fe60cd.1
// CHECK:STDOUT:   %T.loc5_10.1 => constants.%facet_value.c05
// CHECK:STDOUT:   %T.as_type.loc5_66.1 => constants.%i64
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness => constants.%OptionalStorage.impl_witness.0af
// CHECK:STDOUT:   %OptionalStorage.facet.loc5_66.1 => constants.%OptionalStorage.facet.74e
// CHECK:STDOUT:   %Optional.loc5_66.1 => constants.%Optional.091
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.1498
// CHECK:STDOUT:   %a.param_patt.loc5_49.2 => constants.%a.param_patt.e18
// CHECK:STDOUT:   %a.patt.loc5_49.2 => constants.%a.patt.81a
// CHECK:STDOUT:   %b.param_patt.loc6_49.2 => constants.%b.param_patt.4b4
// CHECK:STDOUT:   %b.patt.loc6_49.2 => constants.%b.patt.e21
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5 => constants.%complete_type.cef
// CHECK:STDOUT:   %EqWith.type.loc7_12.2 => constants.%EqWith.type.a24
// CHECK:STDOUT:   %require_complete.loc7 => constants.%complete_type.658
// CHECK:STDOUT:   %EqWith.assoc_type => constants.%EqWith.assoc_type.fbf
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.9f7
// CHECK:STDOUT:   %EqWith.lookup_impl_witness => constants.%EqWith.impl_witness.9f5
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.impl_witness.92e
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%custom_witness.b80ef6.2
// CHECK:STDOUT:   %facet_value.loc7_12.5 => constants.%facet_value.408
// CHECK:STDOUT:   %EqWith.impl_witness => constants.%EqWith.impl_witness.4fd
// CHECK:STDOUT:   %EqWith.facet => constants.%EqWith.facet.d52
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type => constants.%EqWith.WithSelf.Equal.type.ef6
// CHECK:STDOUT:   %.loc7_12.6 => constants.%.0c8
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type => constants.%Optional.as.EqWith.impl.Equal.type.89d
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal => constants.%Optional.as.EqWith.impl.Equal.7e3
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn => constants.%Optional.as.EqWith.impl.Equal.specific_fn.f68
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- ordered_only.carbon = $ordered_only
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Rank: type = class_type @Rank [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Rank.elem: type = unbound_element_type %Rank, %i32 [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.d00: <witness> = impl_witness @Rank.as.Copy.impl.%Copy.impl_witness_table [concrete]
// CHECK:STDOUT:   %struct_type.v: type = struct_type {.v: %i32} [concrete]
// CHECK:STDOUT:   %OrderedWith.type.ad8: type = generic_interface_type @OrderedWith [concrete]
// CHECK:STDOUT:   %OrderedWith.generic: %OrderedWith.type.ad8 = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.585: <witness> = impl_witness @Rank.as.OrderedWith.impl.%OrderedWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.bd0e00.1: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.f84392.2: %facet_type.bd0e00.1 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.476: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.f84392.2) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.18e: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.f84392.2) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.463: %T.as_type.as.OptionalStorage.impl.Has.type.18e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.74b: <witness> = lookup_impl_witness %DefaultOptionalStorage.476, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.5f7: <witness> = lookup_impl_witness %DefaultOptionalStorage.476, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.34d: %Destroy.type = facet_value %DefaultOptionalStorage.476, (%SubobjectDestroy.lookup_impl_witness.74b, %DestroyImpl.lookup_impl_witness.5f7) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_34.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.046: %Destroy.type = facet_value %i32, (%custom_witness.b80ef6.1, %DestroyImpl.impl_witness.077) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_34.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.444: %SubobjectDestroy.type = facet_value %Rank, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.5fe: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.444) [concrete]
// CHECK:STDOUT:   %facet_value.558: %facet_type.bd0e00.1 = facet_value %Rank, (%Copy.impl_witness.d00, %custom_witness.b80ef6.3, %DestroyImpl.impl_witness.5fe) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.061: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.1c4, @T.as_type.as.OptionalStorage.impl(%facet_value.558) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.10a: %OptionalStorage.type = facet_value %Rank, (%OptionalStorage.impl_witness.061) [concrete]
// CHECK:STDOUT:   %Optional.43c: type = class_type @Optional, @Optional(%OptionalStorage.facet.10a) [concrete]
// CHECK:STDOUT:   %pattern_type.5d6: type = pattern_type %Optional.43c [concrete]
// CHECK:STDOUT:   %a.param_patt.d67: %pattern_type.5d6 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.eb8: %pattern_type.5d6 = wrapper_binding_pattern a, %a.param_patt.d67 [concrete]
// CHECK:STDOUT:   %b.param_patt.166: %pattern_type.5d6 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.444: %pattern_type.5d6 = wrapper_binding_pattern b, %b.param_patt.166 [concrete]
// CHECK:STDOUT:   %RankLess.type: type = fn_type @RankLess [concrete]
// CHECK:STDOUT:   %RankLess: %RankLess.type = struct_value () [concrete]
// CHECK:STDOUT:   %OrderedWith.type.8ba: type = facet_type <@OrderedWith, @OrderedWith(%Optional.43c)> [concrete]
// CHECK:STDOUT:   %facet_type.c2f: type = facet_type <@OptionalStorage & @Ordered & @Destroy> [concrete]
// CHECK:STDOUT:   %T.220e40.2: %facet_type.c2f = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.type.5a5: type = fn_type @Optional.as.OrderedWith.impl.Less, @Optional.as.OrderedWith.impl(%T.220e40.2) [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.35a: %Optional.as.OrderedWith.impl.Less.type.5a5 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_value.1c7: %facet_type.c2f = facet_value %Rank, (%OrderedWith.impl_witness.585, %OptionalStorage.impl_witness.061, %custom_witness.b80ef6.3, %DestroyImpl.impl_witness.5fe) [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.e56: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.591, @Optional.as.OrderedWith.impl(%facet_value.1c7) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.bc7: %OrderedWith.type.8ba = facet_value %Optional.43c, (%OrderedWith.impl_witness.e56) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.a82: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%Optional.43c, %OrderedWith.facet.bc7) [concrete]
// CHECK:STDOUT:   %.a41: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.a82, %OrderedWith.facet.bc7 [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.type.8d5: type = fn_type @Optional.as.OrderedWith.impl.Less, @Optional.as.OrderedWith.impl(%facet_value.1c7) [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.970: %Optional.as.OrderedWith.impl.Less.type.8d5 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.specific_fn: <specific function> = specific_function %Optional.as.OrderedWith.impl.Less.970, @Optional.as.OrderedWith.impl.Less(%facet_value.1c7) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Copy = %Core.Copy.e5d
// CHECK:STDOUT:     .OrderedWith = %Core.OrderedWith
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Copy.e5d: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.OrderedWith: %OrderedWith.type.ad8 = import_ref Core//prelude/operators/comparison, OrderedWith, loaded [concrete = constants.%OrderedWith.generic]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.e6b: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.34d)]
// CHECK:STDOUT:   %Core.import_ref.138 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.e46 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.801: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.18e) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.463)]
// CHECK:STDOUT:   %Core.import_ref.79d = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.a6a = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.1c4 = impl_witness_table (%Core.import_ref.e6b, %Core.import_ref.138, %Core.import_ref.e46, %Core.import_ref.801, %Core.import_ref.79d, %Core.import_ref.a6a), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.74d0: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a5e = impl_witness_table (%Core.import_ref.74d0), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.fea: @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Less.type (%Optional.as.OrderedWith.impl.Less.type.5a5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Less (constants.%Optional.as.OrderedWith.impl.Less.35a)]
// CHECK:STDOUT:   %Core.import_ref.55f = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f45 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.bac = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.591 = impl_witness_table (%Core.import_ref.fea, %Core.import_ref.55f, %Core.import_ref.f45, %Core.import_ref.bac), @Optional.as.OrderedWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %RankLess.decl: %RankLess.type = fn_decl @RankLess [concrete = constants.%RankLess] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.5d6 = value_param_pattern [concrete = constants.%a.param_patt.d67]
// CHECK:STDOUT:     %a.patt: %pattern_type.5d6 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.eb8]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.5d6 = value_param_pattern [concrete = constants.%b.param_patt.166]
// CHECK:STDOUT:     %b.patt: %pattern_type.5d6 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.444]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc21_64.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc21_64.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc21_64.2: Core.Form = init_form %.loc21_64.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.43c = value_param call_param0
// CHECK:STDOUT:     %.loc21_34.1: type = splice_block %Optional.loc21_34 [concrete = constants.%Optional.43c] {
// CHECK:STDOUT:       %Core.ref.loc21_16: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc21_20: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %Rank.ref.loc21_30: type = name_ref Rank, file.%Rank.decl [concrete = constants.%Rank]
// CHECK:STDOUT:       %OptionalStorage.facet.loc21_34: %OptionalStorage.type = facet_value %Rank.ref.loc21_30, (constants.%OptionalStorage.impl_witness.061) [concrete = constants.%OptionalStorage.facet.10a]
// CHECK:STDOUT:       %.loc21_34.2: %OptionalStorage.type = converted %Rank.ref.loc21_30, %OptionalStorage.facet.loc21_34 [concrete = constants.%OptionalStorage.facet.10a]
// CHECK:STDOUT:       %Optional.loc21_34: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.10a) [concrete = constants.%Optional.43c]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.43c = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.43c = value_param call_param1
// CHECK:STDOUT:     %.loc21_58.1: type = splice_block %Optional.loc21_58 [concrete = constants.%Optional.43c] {
// CHECK:STDOUT:       %Core.ref.loc21_40: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc21_44: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %Rank.ref.loc21_54: type = name_ref Rank, file.%Rank.decl [concrete = constants.%Rank]
// CHECK:STDOUT:       %OptionalStorage.facet.loc21_58: %OptionalStorage.type = facet_value %Rank.ref.loc21_54, (constants.%OptionalStorage.impl_witness.061) [concrete = constants.%OptionalStorage.facet.10a]
// CHECK:STDOUT:       %.loc21_58.2: %OptionalStorage.type = converted %Rank.ref.loc21_54, %OptionalStorage.facet.loc21_58 [concrete = constants.%OptionalStorage.facet.10a]
// CHECK:STDOUT:       %Optional.loc21_58: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.10a) [concrete = constants.%Optional.43c]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.43c = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_34.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_34.2(%self.param: ref %struct_type.v) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc21_34.1: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc21_34.1: %Destroy.type = facet_value constants.%i32, (constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077) [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:   %.loc21_34.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc21_34.1 [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:   %Destroy.facet.loc21_34.2: %Destroy.type = facet_value constants.%i32, (constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077) [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:   %.loc21_34.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc21_34.2 [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc21_34.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_34.3(%self.param: ref %Rank) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %v.ref: %Rank.elem = name_ref v, @Rank.%field_decl [concrete = @Rank.%field_decl]
// CHECK:STDOUT:   %.loc21_34.1: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc21_34.1: %Destroy.type = facet_value constants.%i32, (constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077) [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:   %.loc21_34.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc21_34.1 [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:   %Destroy.facet.loc21_34.2: %Destroy.type = facet_value constants.%i32, (constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077) [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:   %.loc21_34.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc21_34.2 [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc21_34.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @RankLess(%a.param: %Optional.43c, %b.param: %Optional.43c) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.43c = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.43c = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.a41 = impl_witness_access constants.%OrderedWith.impl_witness.e56, element0 [concrete = constants.%Optional.as.OrderedWith.impl.Less.970]
// CHECK:STDOUT:   %bound_method.loc22_12.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %facet_value.loc22_12.1: %facet_type.c2f = facet_value constants.%Rank, (constants.%OrderedWith.impl_witness.585, constants.%OptionalStorage.impl_witness.061, constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.5fe) [concrete = constants.%facet_value.1c7]
// CHECK:STDOUT:   %.loc22_12.1: %facet_type.c2f = converted constants.%Rank, %facet_value.loc22_12.1 [concrete = constants.%facet_value.1c7]
// CHECK:STDOUT:   %facet_value.loc22_12.2: %facet_type.c2f = facet_value constants.%Rank, (constants.%OrderedWith.impl_witness.585, constants.%OptionalStorage.impl_witness.061, constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.5fe) [concrete = constants.%facet_value.1c7]
// CHECK:STDOUT:   %.loc22_12.2: %facet_type.c2f = converted constants.%Rank, %facet_value.loc22_12.2 [concrete = constants.%facet_value.1c7]
// CHECK:STDOUT:   %facet_value.loc22_12.3: %facet_type.c2f = facet_value constants.%Rank, (constants.%OrderedWith.impl_witness.585, constants.%OptionalStorage.impl_witness.061, constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.5fe) [concrete = constants.%facet_value.1c7]
// CHECK:STDOUT:   %.loc22_12.3: %facet_type.c2f = converted constants.%Rank, %facet_value.loc22_12.3 [concrete = constants.%facet_value.1c7]
// CHECK:STDOUT:   %facet_value.loc22_12.4: %facet_type.c2f = facet_value constants.%Rank, (constants.%OrderedWith.impl_witness.585, constants.%OptionalStorage.impl_witness.061, constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.5fe) [concrete = constants.%facet_value.1c7]
// CHECK:STDOUT:   %.loc22_12.4: %facet_type.c2f = converted constants.%Rank, %facet_value.loc22_12.4 [concrete = constants.%facet_value.1c7]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.OrderedWith.impl.Less(constants.%facet_value.1c7) [concrete = constants.%Optional.as.OrderedWith.impl.Less.specific_fn]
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
// CHECK:STDOUT:   %EqWith.impl_witness.55e: <witness> = impl_witness @ptr.as.EqWith.impl.2b3.%EqWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.e8f: type = ptr_type %T.67d [symbolic]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.61e: <witness> = lookup_impl_witness %ptr.e8f, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.18b: <witness> = lookup_impl_witness %ptr.e8f, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.5f3: %Destroy.type = facet_value %ptr.e8f, (%SubobjectDestroy.lookup_impl_witness.61e, %DestroyImpl.lookup_impl_witness.18b) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.dac: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.5f3) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.type.790: type = fn_type @ptr.as.OptionalStorage.impl.Get, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.50b: %ptr.as.OptionalStorage.impl.Get.type.790 = struct_value () [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.type.be6: type = fn_type @ptr.as.OptionalStorage.impl.Has, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.bff: %ptr.as.OptionalStorage.impl.Has.type.be6 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.b24: <witness> = lookup_impl_witness %MaybeUnformed.dac, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.9d7: <witness> = lookup_impl_witness %MaybeUnformed.dac, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.3db: %Destroy.type = facet_value %MaybeUnformed.dac, (%SubobjectDestroy.lookup_impl_witness.b24, %DestroyImpl.lookup_impl_witness.9d7) [symbolic]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.e65: %SubobjectDestroy.type = facet_value %ptr.6b6, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f6e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.e65) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.b09: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.110, @ptr.as.OptionalStorage.impl(%C) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.46b: %OptionalStorage.type = facet_value %ptr.6b6, (%OptionalStorage.impl_witness.b09) [concrete]
// CHECK:STDOUT:   %Optional.67a: type = class_type @Optional, @Optional(%OptionalStorage.facet.46b) [concrete]
// CHECK:STDOUT:   %pattern_type.7dc: type = pattern_type %Optional.67a [concrete]
// CHECK:STDOUT:   %a.param_patt.b9b: %pattern_type.7dc = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.084: %pattern_type.7dc = wrapper_binding_pattern a, %a.param_patt.b9b [concrete]
// CHECK:STDOUT:   %b.param_patt.432: %pattern_type.7dc = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.5fe: %pattern_type.7dc = wrapper_binding_pattern b, %b.param_patt.432 [concrete]
// CHECK:STDOUT:   %SameC.type: type = fn_type @SameC [concrete]
// CHECK:STDOUT:   %SameC: %SameC.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.008: type = facet_type <@EqWith, @EqWith(%Optional.67a)> [concrete]
// CHECK:STDOUT:   %facet_type.c2f: type = facet_type <@OptionalStorage & @Eq & @Destroy> [concrete]
// CHECK:STDOUT:   %T.220e40.2: %facet_type.c2f = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.f40: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%T.220e40.2) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.96a: %Optional.as.EqWith.impl.Equal.type.f40 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_value.cb8: %facet_type.c2f = facet_value %ptr.6b6, (%EqWith.impl_witness.55e, %OptionalStorage.impl_witness.b09, %custom_witness.b80ef6.1, %DestroyImpl.impl_witness.f6e) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.dcf: <witness> = impl_witness imports.%EqWith.impl_witness_table.bf6, @Optional.as.EqWith.impl(%facet_value.cb8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.7bb: %EqWith.type.008 = facet_value %Optional.67a, (%EqWith.impl_witness.dcf) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.95b: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.67a, %EqWith.facet.7bb) [concrete]
// CHECK:STDOUT:   %.da4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.95b, %EqWith.facet.7bb [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.b20: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value.cb8) [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.034: %Optional.as.EqWith.impl.Equal.type.b20 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Optional.as.EqWith.impl.Equal.034, @Optional.as.EqWith.impl.Equal(%facet_value.cb8) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.11c: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.3db)]
// CHECK:STDOUT:   %Core.import_ref.814 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.a1a = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.8ea: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has.type (%ptr.as.OptionalStorage.impl.Has.type.be6) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has (constants.%ptr.as.OptionalStorage.impl.Has.bff)]
// CHECK:STDOUT:   %Core.import_ref.5c0: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get.type (%ptr.as.OptionalStorage.impl.Get.type.790) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get (constants.%ptr.as.OptionalStorage.impl.Get.50b)]
// CHECK:STDOUT:   %Core.import_ref.713 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.110 = impl_witness_table (%Core.import_ref.11c, %Core.import_ref.814, %Core.import_ref.a1a, %Core.import_ref.8ea, %Core.import_ref.5c0, %Core.import_ref.713), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d0: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d0), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.8a1: @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal.type (%Optional.as.EqWith.impl.Equal.type.f40) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.96a)]
// CHECK:STDOUT:   %Core.import_ref.d9c3 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.bf6 = impl_witness_table (%Core.import_ref.8a1, %Core.import_ref.d9c3), @Optional.as.EqWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %SameC.decl: %SameC.type = fn_decl @SameC [concrete = constants.%SameC] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.7dc = value_param_pattern [concrete = constants.%a.param_patt.b9b]
// CHECK:STDOUT:     %a.patt: %pattern_type.7dc = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.084]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.7dc = value_param_pattern [concrete = constants.%b.param_patt.432]
// CHECK:STDOUT:     %b.patt: %pattern_type.7dc = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.5fe]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc16_57.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc16_57.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc16_57.2: Core.Form = init_form %.loc16_57.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.67a = value_param call_param0
// CHECK:STDOUT:     %.loc16_29.1: type = splice_block %Optional.loc16_29 [concrete = constants.%Optional.67a] {
// CHECK:STDOUT:       %Core.ref.loc16_13: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc16_17: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %C.ref.loc16_27: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc16_28: type = ptr_type %C.ref.loc16_27 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:       %OptionalStorage.facet.loc16_29: %OptionalStorage.type = facet_value %ptr.loc16_28, (constants.%OptionalStorage.impl_witness.b09) [concrete = constants.%OptionalStorage.facet.46b]
// CHECK:STDOUT:       %.loc16_29.2: %OptionalStorage.type = converted %ptr.loc16_28, %OptionalStorage.facet.loc16_29 [concrete = constants.%OptionalStorage.facet.46b]
// CHECK:STDOUT:       %Optional.loc16_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.46b) [concrete = constants.%Optional.67a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.67a = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.67a = value_param call_param1
// CHECK:STDOUT:     %.loc16_51.1: type = splice_block %Optional.loc16_51 [concrete = constants.%Optional.67a] {
// CHECK:STDOUT:       %Core.ref.loc16_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc16_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %C.ref.loc16_49: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc16_50: type = ptr_type %C.ref.loc16_49 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:       %OptionalStorage.facet.loc16_51: %OptionalStorage.type = facet_value %ptr.loc16_50, (constants.%OptionalStorage.impl_witness.b09) [concrete = constants.%OptionalStorage.facet.46b]
// CHECK:STDOUT:       %.loc16_51.2: %OptionalStorage.type = converted %ptr.loc16_50, %OptionalStorage.facet.loc16_51 [concrete = constants.%OptionalStorage.facet.46b]
// CHECK:STDOUT:       %Optional.loc16_51: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.46b) [concrete = constants.%Optional.67a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.67a = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SameC(%a.param: %Optional.67a, %b.param: %Optional.67a) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.67a = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.67a = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.da4 = impl_witness_access constants.%EqWith.impl_witness.dcf, element0 [concrete = constants.%Optional.as.EqWith.impl.Equal.034]
// CHECK:STDOUT:   %bound_method.loc17_12.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %facet_value.loc17_12.1: %facet_type.c2f = facet_value constants.%ptr.6b6, (constants.%EqWith.impl_witness.55e, constants.%OptionalStorage.impl_witness.b09, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.f6e) [concrete = constants.%facet_value.cb8]
// CHECK:STDOUT:   %.loc17_12.1: %facet_type.c2f = converted constants.%ptr.6b6, %facet_value.loc17_12.1 [concrete = constants.%facet_value.cb8]
// CHECK:STDOUT:   %facet_value.loc17_12.2: %facet_type.c2f = facet_value constants.%ptr.6b6, (constants.%EqWith.impl_witness.55e, constants.%OptionalStorage.impl_witness.b09, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.f6e) [concrete = constants.%facet_value.cb8]
// CHECK:STDOUT:   %.loc17_12.2: %facet_type.c2f = converted constants.%ptr.6b6, %facet_value.loc17_12.2 [concrete = constants.%facet_value.cb8]
// CHECK:STDOUT:   %facet_value.loc17_12.3: %facet_type.c2f = facet_value constants.%ptr.6b6, (constants.%EqWith.impl_witness.55e, constants.%OptionalStorage.impl_witness.b09, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.f6e) [concrete = constants.%facet_value.cb8]
// CHECK:STDOUT:   %.loc17_12.3: %facet_type.c2f = converted constants.%ptr.6b6, %facet_value.loc17_12.3 [concrete = constants.%facet_value.cb8]
// CHECK:STDOUT:   %facet_value.loc17_12.4: %facet_type.c2f = facet_value constants.%ptr.6b6, (constants.%EqWith.impl_witness.55e, constants.%OptionalStorage.impl_witness.b09, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.f6e) [concrete = constants.%facet_value.cb8]
// CHECK:STDOUT:   %.loc17_12.4: %facet_type.c2f = converted constants.%ptr.6b6, %facet_value.loc17_12.4 [concrete = constants.%facet_value.cb8]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.EqWith.impl.Equal(constants.%facet_value.cb8) [concrete = constants.%Optional.as.EqWith.impl.Equal.specific_fn]
// CHECK:STDOUT:   %bound_method.loc17_12.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc17_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
