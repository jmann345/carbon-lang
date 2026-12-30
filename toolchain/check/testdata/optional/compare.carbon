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
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.6f0: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.8aa: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.8ed: %T.as_type.as.OptionalStorage.impl.Has.type.8aa = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.c3c: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.103: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.020: %Destroy.type = facet_value %DefaultOptionalStorage.6f0, (%SubobjectDestroy.lookup_impl_witness.c3c, %DestroyImpl.lookup_impl_witness.103) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc5_29.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.2: type = fn_type @DestroyImpl.WithSelf.Op.loc5_29.2 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.2: %DestroyImpl.WithSelf.Op.type.dc99b6.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.2: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.2), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.0dd: %facet_type.130 = facet_value %i32, (%custom_witness.d60edf.2, %custom_witness.07e1bc.2, %Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.bb2: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.0dd) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.ada: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.bb2) [concrete]
// CHECK:STDOUT:   %Optional.a52: type = class_type @Optional, @Optional(%OptionalStorage.facet.ada) [concrete]
// CHECK:STDOUT:   %pattern_type.acc: type = pattern_type %Optional.a52 [concrete]
// CHECK:STDOUT:   %a.param_patt.022: %pattern_type.acc = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.569: %pattern_type.acc = wrapper_binding_pattern a, %a.param_patt.022 [concrete]
// CHECK:STDOUT:   %b.param_patt.d37: %pattern_type.acc = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.a0d: %pattern_type.acc = wrapper_binding_pattern b, %b.param_patt.d37 [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %IsEq.type: type = fn_type @IsEq [concrete]
// CHECK:STDOUT:   %IsEq: %IsEq.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.167: type = facet_type <@EqWith, @EqWith(%Optional.a52)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.185: type = fn_type @Int.as.EqWith.impl.NotEqual.1, @Int.as.EqWith.impl.da0(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.66d: %Int.as.EqWith.impl.NotEqual.type.185 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.777: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.da0(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.7d0: %Int.as.EqWith.impl.Equal.type.777 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.fa0: type = facet_type <@OptionalStorage & @Destroy & @Eq> [concrete]
// CHECK:STDOUT:   %T.93e: %facet_type.fa0 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.type.4d2: type = fn_type @Optional.as.EqWith.impl.NotEqual, @Optional.as.EqWith.impl(%T.93e) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.f4b: %Optional.as.EqWith.impl.NotEqual.type.4d2 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.af5: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%T.93e) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.e28: %Optional.as.EqWith.impl.Equal.type.af5 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.027: <witness> = impl_witness imports.%EqWith.impl_witness_table.6ce, @Int.as.EqWith.impl.da0(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %facet_value.765: %facet_type.fa0 = facet_value %i32, (%OptionalStorage.impl_witness.bb2, %custom_witness.d60edf.2, %custom_witness.07e1bc.2, %EqWith.impl_witness.027) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.09c: <witness> = impl_witness imports.%EqWith.impl_witness_table.c1a, @Optional.as.EqWith.impl(%facet_value.765) [concrete]
// CHECK:STDOUT:   %EqWith.facet.97e: %EqWith.type.167 = facet_value %Optional.a52, (%EqWith.impl_witness.09c) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.a10: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.a52, %EqWith.facet.97e) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.23e: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%Optional.a52, %EqWith.facet.97e) [concrete]
// CHECK:STDOUT:   %.8bd: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.a10, %EqWith.facet.97e [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.94e: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value.765) [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.ac9: %Optional.as.EqWith.impl.Equal.type.94e = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.type.84f: type = fn_type @Optional.as.EqWith.impl.NotEqual, @Optional.as.EqWith.impl(%facet_value.765) [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.1a2: %Optional.as.EqWith.impl.NotEqual.type.84f = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Optional.as.EqWith.impl.Equal.ac9, @Optional.as.EqWith.impl.Equal(%facet_value.765) [concrete]
// CHECK:STDOUT:   %IsNe.type: type = fn_type @IsNe [concrete]
// CHECK:STDOUT:   %IsNe: %IsNe.type = struct_value () [concrete]
// CHECK:STDOUT:   %.3f8: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.23e, %EqWith.facet.97e [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.specific_fn: <specific function> = specific_function %Optional.as.EqWith.impl.NotEqual.1a2, @Optional.as.EqWith.impl.NotEqual(%facet_value.765) [concrete]
// CHECK:STDOUT:   %IsLt.type: type = fn_type @IsLt [concrete]
// CHECK:STDOUT:   %IsLt: %IsLt.type = struct_value () [concrete]
// CHECK:STDOUT:   %OrderedWith.type.ad8: type = generic_interface_type @OrderedWith [concrete]
// CHECK:STDOUT:   %OrderedWith.generic: %OrderedWith.type.ad8 = struct_value () [concrete]
// CHECK:STDOUT:   %OrderedWith.type.bc5: type = facet_type <@OrderedWith, @OrderedWith(%Optional.a52)> [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.GreaterOrEquivalent.type.300: type = fn_type @Int.as.OrderedWith.impl.GreaterOrEquivalent.1, @Int.as.OrderedWith.impl.99e(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.GreaterOrEquivalent.871: %Int.as.OrderedWith.impl.GreaterOrEquivalent.type.300 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.95a: type = fn_type @Int.as.OrderedWith.impl.Greater.1, @Int.as.OrderedWith.impl.99e(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.944: %Int.as.OrderedWith.impl.Greater.type.95a = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.LessOrEquivalent.type.9b4: type = fn_type @Int.as.OrderedWith.impl.LessOrEquivalent.1, @Int.as.OrderedWith.impl.99e(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.LessOrEquivalent.092: %Int.as.OrderedWith.impl.LessOrEquivalent.type.9b4 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.type.a27: type = fn_type @Int.as.OrderedWith.impl.Less.1, @Int.as.OrderedWith.impl.99e(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.71d: %Int.as.OrderedWith.impl.Less.type.a27 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.2ab: type = facet_type <@OptionalStorage & @Destroy & @Ordered> [concrete]
// CHECK:STDOUT:   %T.72a: %facet_type.2ab = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.type.112: type = fn_type @Optional.as.OrderedWith.impl.GreaterOrEquivalent, @Optional.as.OrderedWith.impl(%T.72a) [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.f59: %Optional.as.OrderedWith.impl.GreaterOrEquivalent.type.112 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.type.cb1: type = fn_type @Optional.as.OrderedWith.impl.Greater, @Optional.as.OrderedWith.impl(%T.72a) [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.a38: %Optional.as.OrderedWith.impl.Greater.type.cb1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.type.a6c: type = fn_type @Optional.as.OrderedWith.impl.LessOrEquivalent, @Optional.as.OrderedWith.impl(%T.72a) [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.c8c: %Optional.as.OrderedWith.impl.LessOrEquivalent.type.a6c = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.type.7b9: type = fn_type @Optional.as.OrderedWith.impl.Less, @Optional.as.OrderedWith.impl(%T.72a) [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.756: %Optional.as.OrderedWith.impl.Less.type.7b9 = struct_value () [symbolic]
// CHECK:STDOUT:   %OrderedWith.impl_witness.03d: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.f47, @Int.as.OrderedWith.impl.99e(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %facet_value.752: %facet_type.2ab = facet_value %i32, (%OptionalStorage.impl_witness.bb2, %custom_witness.d60edf.2, %custom_witness.07e1bc.2, %OrderedWith.impl_witness.03d) [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.b71: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.d9d, @Optional.as.OrderedWith.impl(%facet_value.752) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.99b: %OrderedWith.type.bc5 = facet_value %Optional.a52, (%OrderedWith.impl_witness.b71) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.950: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%Optional.a52, %OrderedWith.facet.99b) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type.75a: type = fn_type @OrderedWith.WithSelf.LessOrEquivalent, @OrderedWith.WithSelf(%Optional.a52, %OrderedWith.facet.99b) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.90d: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(%Optional.a52, %OrderedWith.facet.99b) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type.71a: type = fn_type @OrderedWith.WithSelf.GreaterOrEquivalent, @OrderedWith.WithSelf(%Optional.a52, %OrderedWith.facet.99b) [concrete]
// CHECK:STDOUT:   %.cad: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.950, %OrderedWith.facet.99b [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.type.4d3: type = fn_type @Optional.as.OrderedWith.impl.Less, @Optional.as.OrderedWith.impl(%facet_value.752) [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.ba8: %Optional.as.OrderedWith.impl.Less.type.4d3 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.type.35a: type = fn_type @Optional.as.OrderedWith.impl.LessOrEquivalent, @Optional.as.OrderedWith.impl(%facet_value.752) [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.818: %Optional.as.OrderedWith.impl.LessOrEquivalent.type.35a = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.type.43f: type = fn_type @Optional.as.OrderedWith.impl.Greater, @Optional.as.OrderedWith.impl(%facet_value.752) [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.19c: %Optional.as.OrderedWith.impl.Greater.type.43f = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.type.73c: type = fn_type @Optional.as.OrderedWith.impl.GreaterOrEquivalent, @Optional.as.OrderedWith.impl(%facet_value.752) [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.e21: %Optional.as.OrderedWith.impl.GreaterOrEquivalent.type.73c = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.specific_fn: <specific function> = specific_function %Optional.as.OrderedWith.impl.Less.ba8, @Optional.as.OrderedWith.impl.Less(%facet_value.752) [concrete]
// CHECK:STDOUT:   %IsLe.type: type = fn_type @IsLe [concrete]
// CHECK:STDOUT:   %IsLe: %IsLe.type = struct_value () [concrete]
// CHECK:STDOUT:   %.679: type = fn_type_with_self_type %OrderedWith.WithSelf.LessOrEquivalent.type.75a, %OrderedWith.facet.99b [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.specific_fn: <specific function> = specific_function %Optional.as.OrderedWith.impl.LessOrEquivalent.818, @Optional.as.OrderedWith.impl.LessOrEquivalent(%facet_value.752) [concrete]
// CHECK:STDOUT:   %IsGt.type: type = fn_type @IsGt [concrete]
// CHECK:STDOUT:   %IsGt: %IsGt.type = struct_value () [concrete]
// CHECK:STDOUT:   %.651: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.90d, %OrderedWith.facet.99b [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.specific_fn: <specific function> = specific_function %Optional.as.OrderedWith.impl.Greater.19c, @Optional.as.OrderedWith.impl.Greater(%facet_value.752) [concrete]
// CHECK:STDOUT:   %IsGe.type: type = fn_type @IsGe [concrete]
// CHECK:STDOUT:   %IsGe: %IsGe.type = struct_value () [concrete]
// CHECK:STDOUT:   %.9db: type = fn_type_with_self_type %OrderedWith.WithSelf.GreaterOrEquivalent.type.71a, %OrderedWith.facet.99b [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.specific_fn: <specific function> = specific_function %Optional.as.OrderedWith.impl.GreaterOrEquivalent.e21, @Optional.as.OrderedWith.impl.GreaterOrEquivalent(%facet_value.752) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.d9a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.020)]
// CHECK:STDOUT:   %Core.import_ref.75e = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.37f = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f49: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.8aa) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.8ed)]
// CHECK:STDOUT:   %Core.import_ref.a8a = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.1cf = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.f67 = impl_witness_table (%Core.import_ref.d9a, %Core.import_ref.75e, %Core.import_ref.37f, %Core.import_ref.f49, %Core.import_ref.a8a, %Core.import_ref.1cf), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.240 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.240), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.760: @Int.as.EqWith.impl.da0.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.777) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.da0.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.7d0)]
// CHECK:STDOUT:   %Core.import_ref.eb4: @Int.as.EqWith.impl.da0.%Int.as.EqWith.impl.NotEqual.type (%Int.as.EqWith.impl.NotEqual.type.185) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.da0.%Int.as.EqWith.impl.NotEqual (constants.%Int.as.EqWith.impl.NotEqual.66d)]
// CHECK:STDOUT:   %EqWith.impl_witness_table.6ce = impl_witness_table (%Core.import_ref.760, %Core.import_ref.eb4), @Int.as.EqWith.impl.da0 [concrete]
// CHECK:STDOUT:   %Core.import_ref.498: @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal.type (%Optional.as.EqWith.impl.Equal.type.af5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.e28)]
// CHECK:STDOUT:   %Core.import_ref.790: @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.NotEqual.type (%Optional.as.EqWith.impl.NotEqual.type.4d2) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.NotEqual (constants.%Optional.as.EqWith.impl.NotEqual.f4b)]
// CHECK:STDOUT:   %EqWith.impl_witness_table.c1a = impl_witness_table (%Core.import_ref.498, %Core.import_ref.790), @Optional.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Core.OrderedWith: %OrderedWith.type.ad8 = import_ref Core//prelude/operators/comparison, OrderedWith, loaded [concrete = constants.%OrderedWith.generic]
// CHECK:STDOUT:   %Core.import_ref.b6c: @Int.as.OrderedWith.impl.99e.%Int.as.OrderedWith.impl.Less.type (%Int.as.OrderedWith.impl.Less.type.a27) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.99e.%Int.as.OrderedWith.impl.Less (constants.%Int.as.OrderedWith.impl.Less.71d)]
// CHECK:STDOUT:   %Core.import_ref.291: @Int.as.OrderedWith.impl.99e.%Int.as.OrderedWith.impl.LessOrEquivalent.type (%Int.as.OrderedWith.impl.LessOrEquivalent.type.9b4) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.99e.%Int.as.OrderedWith.impl.LessOrEquivalent (constants.%Int.as.OrderedWith.impl.LessOrEquivalent.092)]
// CHECK:STDOUT:   %Core.import_ref.f9c: @Int.as.OrderedWith.impl.99e.%Int.as.OrderedWith.impl.Greater.type (%Int.as.OrderedWith.impl.Greater.type.95a) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.99e.%Int.as.OrderedWith.impl.Greater (constants.%Int.as.OrderedWith.impl.Greater.944)]
// CHECK:STDOUT:   %Core.import_ref.9c1: @Int.as.OrderedWith.impl.99e.%Int.as.OrderedWith.impl.GreaterOrEquivalent.type (%Int.as.OrderedWith.impl.GreaterOrEquivalent.type.300) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.99e.%Int.as.OrderedWith.impl.GreaterOrEquivalent (constants.%Int.as.OrderedWith.impl.GreaterOrEquivalent.871)]
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.f47 = impl_witness_table (%Core.import_ref.b6c, %Core.import_ref.291, %Core.import_ref.f9c, %Core.import_ref.9c1), @Int.as.OrderedWith.impl.99e [concrete]
// CHECK:STDOUT:   %Core.import_ref.e37: @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Less.type (%Optional.as.OrderedWith.impl.Less.type.7b9) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Less (constants.%Optional.as.OrderedWith.impl.Less.756)]
// CHECK:STDOUT:   %Core.import_ref.857: @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.LessOrEquivalent.type (%Optional.as.OrderedWith.impl.LessOrEquivalent.type.a6c) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.LessOrEquivalent (constants.%Optional.as.OrderedWith.impl.LessOrEquivalent.c8c)]
// CHECK:STDOUT:   %Core.import_ref.d4a9: @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Greater.type (%Optional.as.OrderedWith.impl.Greater.type.cb1) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Greater (constants.%Optional.as.OrderedWith.impl.Greater.a38)]
// CHECK:STDOUT:   %Core.import_ref.d65: @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.GreaterOrEquivalent.type (%Optional.as.OrderedWith.impl.GreaterOrEquivalent.type.112) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.GreaterOrEquivalent (constants.%Optional.as.OrderedWith.impl.GreaterOrEquivalent.f59)]
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.d9d = impl_witness_table (%Core.import_ref.e37, %Core.import_ref.857, %Core.import_ref.d4a9, %Core.import_ref.d65), @Optional.as.OrderedWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %IsEq.decl: %IsEq.type = fn_decl @IsEq [concrete = constants.%IsEq] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.acc = value_param_pattern [concrete = constants.%a.param_patt.022]
// CHECK:STDOUT:     %a.patt: %pattern_type.acc = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.569]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.acc = value_param_pattern [concrete = constants.%b.param_patt.d37]
// CHECK:STDOUT:     %b.patt: %pattern_type.acc = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.a0d]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc5_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc5_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc5_58.2: Core.Form = init_form %.loc5_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.a52 = value_param call_param0
// CHECK:STDOUT:     %.loc5_29.1: type = splice_block %Optional.loc5_29 [concrete = constants.%Optional.a52] {
// CHECK:STDOUT:       %Core.ref.loc5_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc5_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc5_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc5_29: %OptionalStorage.type = facet_value %i32.loc5_26, (constants.%OptionalStorage.impl_witness.bb2) [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %.loc5_29.2: %OptionalStorage.type = converted %i32.loc5_26, %OptionalStorage.facet.loc5_29 [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %Optional.loc5_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.a52]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.a52 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.a52 = value_param call_param1
// CHECK:STDOUT:     %.loc5_52.1: type = splice_block %Optional.loc5_52 [concrete = constants.%Optional.a52] {
// CHECK:STDOUT:       %Core.ref.loc5_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc5_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc5_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc5_52: %OptionalStorage.type = facet_value %i32.loc5_49, (constants.%OptionalStorage.impl_witness.bb2) [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %.loc5_52.2: %OptionalStorage.type = converted %i32.loc5_49, %OptionalStorage.facet.loc5_52 [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %Optional.loc5_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.a52]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.a52 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsNe.decl: %IsNe.type = fn_decl @IsNe [concrete = constants.%IsNe] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.acc = value_param_pattern [concrete = constants.%a.param_patt.022]
// CHECK:STDOUT:     %a.patt: %pattern_type.acc = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.569]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.acc = value_param_pattern [concrete = constants.%b.param_patt.d37]
// CHECK:STDOUT:     %b.patt: %pattern_type.acc = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.a0d]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc6_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc6_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc6_58.2: Core.Form = init_form %.loc6_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.a52 = value_param call_param0
// CHECK:STDOUT:     %.loc6_29.1: type = splice_block %Optional.loc6_29 [concrete = constants.%Optional.a52] {
// CHECK:STDOUT:       %Core.ref.loc6_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc6_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc6_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc6_29: %OptionalStorage.type = facet_value %i32.loc6_26, (constants.%OptionalStorage.impl_witness.bb2) [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %.loc6_29.2: %OptionalStorage.type = converted %i32.loc6_26, %OptionalStorage.facet.loc6_29 [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %Optional.loc6_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.a52]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.a52 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.a52 = value_param call_param1
// CHECK:STDOUT:     %.loc6_52.1: type = splice_block %Optional.loc6_52 [concrete = constants.%Optional.a52] {
// CHECK:STDOUT:       %Core.ref.loc6_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc6_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc6_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc6_52: %OptionalStorage.type = facet_value %i32.loc6_49, (constants.%OptionalStorage.impl_witness.bb2) [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %.loc6_52.2: %OptionalStorage.type = converted %i32.loc6_49, %OptionalStorage.facet.loc6_52 [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %Optional.loc6_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.a52]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.a52 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsLt.decl: %IsLt.type = fn_decl @IsLt [concrete = constants.%IsLt] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.acc = value_param_pattern [concrete = constants.%a.param_patt.022]
// CHECK:STDOUT:     %a.patt: %pattern_type.acc = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.569]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.acc = value_param_pattern [concrete = constants.%b.param_patt.d37]
// CHECK:STDOUT:     %b.patt: %pattern_type.acc = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.a0d]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc7_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc7_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc7_58.2: Core.Form = init_form %.loc7_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.a52 = value_param call_param0
// CHECK:STDOUT:     %.loc7_29.1: type = splice_block %Optional.loc7_29 [concrete = constants.%Optional.a52] {
// CHECK:STDOUT:       %Core.ref.loc7_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc7_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc7_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc7_29: %OptionalStorage.type = facet_value %i32.loc7_26, (constants.%OptionalStorage.impl_witness.bb2) [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %.loc7_29.2: %OptionalStorage.type = converted %i32.loc7_26, %OptionalStorage.facet.loc7_29 [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %Optional.loc7_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.a52]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.a52 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.a52 = value_param call_param1
// CHECK:STDOUT:     %.loc7_52.1: type = splice_block %Optional.loc7_52 [concrete = constants.%Optional.a52] {
// CHECK:STDOUT:       %Core.ref.loc7_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc7_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc7_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc7_52: %OptionalStorage.type = facet_value %i32.loc7_49, (constants.%OptionalStorage.impl_witness.bb2) [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %.loc7_52.2: %OptionalStorage.type = converted %i32.loc7_49, %OptionalStorage.facet.loc7_52 [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %Optional.loc7_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.a52]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.a52 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsLe.decl: %IsLe.type = fn_decl @IsLe [concrete = constants.%IsLe] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.acc = value_param_pattern [concrete = constants.%a.param_patt.022]
// CHECK:STDOUT:     %a.patt: %pattern_type.acc = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.569]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.acc = value_param_pattern [concrete = constants.%b.param_patt.d37]
// CHECK:STDOUT:     %b.patt: %pattern_type.acc = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.a0d]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc8_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc8_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc8_58.2: Core.Form = init_form %.loc8_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.a52 = value_param call_param0
// CHECK:STDOUT:     %.loc8_29.1: type = splice_block %Optional.loc8_29 [concrete = constants.%Optional.a52] {
// CHECK:STDOUT:       %Core.ref.loc8_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc8_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc8_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc8_29: %OptionalStorage.type = facet_value %i32.loc8_26, (constants.%OptionalStorage.impl_witness.bb2) [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %.loc8_29.2: %OptionalStorage.type = converted %i32.loc8_26, %OptionalStorage.facet.loc8_29 [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %Optional.loc8_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.a52]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.a52 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.a52 = value_param call_param1
// CHECK:STDOUT:     %.loc8_52.1: type = splice_block %Optional.loc8_52 [concrete = constants.%Optional.a52] {
// CHECK:STDOUT:       %Core.ref.loc8_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc8_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc8_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc8_52: %OptionalStorage.type = facet_value %i32.loc8_49, (constants.%OptionalStorage.impl_witness.bb2) [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %.loc8_52.2: %OptionalStorage.type = converted %i32.loc8_49, %OptionalStorage.facet.loc8_52 [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %Optional.loc8_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.a52]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.a52 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsGt.decl: %IsGt.type = fn_decl @IsGt [concrete = constants.%IsGt] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.acc = value_param_pattern [concrete = constants.%a.param_patt.022]
// CHECK:STDOUT:     %a.patt: %pattern_type.acc = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.569]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.acc = value_param_pattern [concrete = constants.%b.param_patt.d37]
// CHECK:STDOUT:     %b.patt: %pattern_type.acc = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.a0d]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc9_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc9_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc9_58.2: Core.Form = init_form %.loc9_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.a52 = value_param call_param0
// CHECK:STDOUT:     %.loc9_29.1: type = splice_block %Optional.loc9_29 [concrete = constants.%Optional.a52] {
// CHECK:STDOUT:       %Core.ref.loc9_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc9_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc9_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc9_29: %OptionalStorage.type = facet_value %i32.loc9_26, (constants.%OptionalStorage.impl_witness.bb2) [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %.loc9_29.2: %OptionalStorage.type = converted %i32.loc9_26, %OptionalStorage.facet.loc9_29 [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %Optional.loc9_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.a52]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.a52 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.a52 = value_param call_param1
// CHECK:STDOUT:     %.loc9_52.1: type = splice_block %Optional.loc9_52 [concrete = constants.%Optional.a52] {
// CHECK:STDOUT:       %Core.ref.loc9_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc9_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc9_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc9_52: %OptionalStorage.type = facet_value %i32.loc9_49, (constants.%OptionalStorage.impl_witness.bb2) [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %.loc9_52.2: %OptionalStorage.type = converted %i32.loc9_49, %OptionalStorage.facet.loc9_52 [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %Optional.loc9_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.a52]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.a52 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsGe.decl: %IsGe.type = fn_decl @IsGe [concrete = constants.%IsGe] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.acc = value_param_pattern [concrete = constants.%a.param_patt.022]
// CHECK:STDOUT:     %a.patt: %pattern_type.acc = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.569]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.acc = value_param_pattern [concrete = constants.%b.param_patt.d37]
// CHECK:STDOUT:     %b.patt: %pattern_type.acc = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.a0d]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc10_58.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_58.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc10_58.2: Core.Form = init_form %.loc10_58.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.a52 = value_param call_param0
// CHECK:STDOUT:     %.loc10_29.1: type = splice_block %Optional.loc10_29 [concrete = constants.%Optional.a52] {
// CHECK:STDOUT:       %Core.ref.loc10_12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc10_16: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc10_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc10_29: %OptionalStorage.type = facet_value %i32.loc10_26, (constants.%OptionalStorage.impl_witness.bb2) [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %.loc10_29.2: %OptionalStorage.type = converted %i32.loc10_26, %OptionalStorage.facet.loc10_29 [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %Optional.loc10_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.a52]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.a52 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.a52 = value_param call_param1
// CHECK:STDOUT:     %.loc10_52.1: type = splice_block %Optional.loc10_52 [concrete = constants.%Optional.a52] {
// CHECK:STDOUT:       %Core.ref.loc10_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc10_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc10_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc10_52: %OptionalStorage.type = facet_value %i32.loc10_49, (constants.%OptionalStorage.impl_witness.bb2) [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %.loc10_52.2: %OptionalStorage.type = converted %i32.loc10_49, %OptionalStorage.facet.loc10_52 [concrete = constants.%OptionalStorage.facet.ada]
// CHECK:STDOUT:       %Optional.loc10_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.a52]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.a52 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_29.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc5_29.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_29.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc5_29.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsEq(%a.param: %Optional.a52, %b.param: %Optional.a52) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.a52 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.a52 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.8bd = impl_witness_access constants.%EqWith.impl_witness.09c, element0 [concrete = constants.%Optional.as.EqWith.impl.Equal.ac9]
// CHECK:STDOUT:   %bound_method.loc5_74.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.EqWith.impl.Equal(constants.%facet_value.765) [concrete = constants.%Optional.as.EqWith.impl.Equal.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc5_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsNe(%a.param: %Optional.a52, %b.param: %Optional.a52) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.a52 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.a52 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1: %.3f8 = impl_witness_access constants.%EqWith.impl_witness.09c, element1 [concrete = constants.%Optional.as.EqWith.impl.NotEqual.1a2]
// CHECK:STDOUT:   %bound_method.loc6_74.1: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem1, @Optional.as.EqWith.impl.NotEqual(constants.%facet_value.765) [concrete = constants.%Optional.as.EqWith.impl.NotEqual.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.call: init bool = call %bound_method.loc6_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.EqWith.impl.NotEqual.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsLt(%a.param: %Optional.a52, %b.param: %Optional.a52) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.a52 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.a52 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.cad = impl_witness_access constants.%OrderedWith.impl_witness.b71, element0 [concrete = constants.%Optional.as.OrderedWith.impl.Less.ba8]
// CHECK:STDOUT:   %bound_method.loc7_74.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.OrderedWith.impl.Less(constants.%facet_value.752) [concrete = constants.%Optional.as.OrderedWith.impl.Less.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.call: init bool = call %bound_method.loc7_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.OrderedWith.impl.Less.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsLe(%a.param: %Optional.a52, %b.param: %Optional.a52) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.a52 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.a52 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1: %.679 = impl_witness_access constants.%OrderedWith.impl_witness.b71, element1 [concrete = constants.%Optional.as.OrderedWith.impl.LessOrEquivalent.818]
// CHECK:STDOUT:   %bound_method.loc8_74.1: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem1, @Optional.as.OrderedWith.impl.LessOrEquivalent(constants.%facet_value.752) [concrete = constants.%Optional.as.OrderedWith.impl.LessOrEquivalent.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.call: init bool = call %bound_method.loc8_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.OrderedWith.impl.LessOrEquivalent.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsGt(%a.param: %Optional.a52, %b.param: %Optional.a52) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.a52 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.a52 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem2: %.651 = impl_witness_access constants.%OrderedWith.impl_witness.b71, element2 [concrete = constants.%Optional.as.OrderedWith.impl.Greater.19c]
// CHECK:STDOUT:   %bound_method.loc9_74.1: <bound method> = bound_method %a.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem2, @Optional.as.OrderedWith.impl.Greater(constants.%facet_value.752) [concrete = constants.%Optional.as.OrderedWith.impl.Greater.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_74.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.call: init bool = call %bound_method.loc9_74.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.OrderedWith.impl.Greater.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsGe(%a.param: %Optional.a52, %b.param: %Optional.a52) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.a52 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.a52 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem3: %.9db = impl_witness_access constants.%OrderedWith.impl_witness.b71, element3 [concrete = constants.%Optional.as.OrderedWith.impl.GreaterOrEquivalent.e21]
// CHECK:STDOUT:   %bound_method.loc10_74.1: <bound method> = bound_method %a.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem3, @Optional.as.OrderedWith.impl.GreaterOrEquivalent(constants.%facet_value.752) [concrete = constants.%Optional.as.OrderedWith.impl.GreaterOrEquivalent.specific_fn]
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
// CHECK:STDOUT:   %EqWith.type.189: type = facet_type <@EqWith, @EqWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.cc6: %EqWith.type.189 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.7bd: type = assoc_entity_type @EqWith, @EqWith(%Other) [symbolic]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %assoc0.946: %EqWith.assoc_type.7bd = assoc_entity element0, imports.%Core.Equal.52a [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ccb: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Other, %Self.cc6) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.972: %EqWith.WithSelf.Equal.type.ccb = struct_value () [symbolic]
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
// CHECK:STDOUT:   %T.patt.bf3: %pattern_type.94d = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.dbe: %facet_type.3ac = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.6f0: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.8aa: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.8ed: %T.as_type.as.OptionalStorage.impl.Has.type.8aa = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.c3c: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.103: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.667: %Destroy.type = facet_value %DefaultOptionalStorage.6f0, (%DestroyImpl.lookup_impl_witness.103, %SubobjectDestroy.lookup_impl_witness.c3c) [symbolic]
// CHECK:STDOUT:   %T.as_type.ddf: type = facet_access_type %T.dbe [symbolic]
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness.147: <witness> = lookup_impl_witness %T.dbe, @OptionalStorage [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.fab: <witness> = lookup_impl_witness %T.dbe, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.251: <witness> = lookup_impl_witness %T.dbe, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %OptionalStorage.facet.4e7: %OptionalStorage.type = facet_value %T.as_type.ddf, (%OptionalStorage.lookup_impl_witness.147) [symbolic]
// CHECK:STDOUT:   %Optional.c84: type = class_type @Optional, @Optional(%OptionalStorage.facet.4e7) [symbolic]
// CHECK:STDOUT:   %pattern_type.a034: type = pattern_type %Optional.c84 [symbolic]
// CHECK:STDOUT:   %a.param_patt.132: %pattern_type.a034 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.f5c: %pattern_type.a034 = wrapper_binding_pattern a, %a.param_patt.132 [symbolic]
// CHECK:STDOUT:   %b.param_patt.773: %pattern_type.a034 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.acb: %pattern_type.a034 = wrapper_binding_pattern b, %b.param_patt.773 [symbolic]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Same.type: type = fn_type @Same [concrete]
// CHECK:STDOUT:   %Same: %Same.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.5f8: <witness> = require_complete_type %Optional.c84 [symbolic]
// CHECK:STDOUT:   %EqWith.type.24f: type = facet_type <@EqWith, @EqWith(%Optional.c84)> [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.3df: type = assoc_entity_type @EqWith, @EqWith(%Optional.c84) [symbolic]
// CHECK:STDOUT:   %assoc0.648: %EqWith.assoc_type.3df = assoc_entity element0, imports.%Core.Equal.52a [symbolic]
// CHECK:STDOUT:   %require_complete.d57: <witness> = require_complete_type %EqWith.type.24f [symbolic]
// CHECK:STDOUT:   %facet_type.585: type = facet_type <@OptionalStorage & @Eq & @Destroy> [concrete]
// CHECK:STDOUT:   %T.c3a: %facet_type.585 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.078: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%T.c3a) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.942: %Optional.as.EqWith.impl.Equal.type.078 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness.3ef: <witness> = lookup_impl_witness %T.dbe, @EqWith, @EqWith(%T.as_type.ddf) [symbolic]
// CHECK:STDOUT:   %facet_value.11b: %facet_type.585 = facet_value %T.as_type.ddf, (%EqWith.lookup_impl_witness.3ef, %DestroyImpl.lookup_impl_witness.251, %SubobjectDestroy.lookup_impl_witness.fab, %OptionalStorage.lookup_impl_witness.147) [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.186: <witness> = impl_witness imports.%EqWith.impl_witness_table.c1a, @Optional.as.EqWith.impl(%facet_value.11b) [symbolic]
// CHECK:STDOUT:   %EqWith.facet.461: %EqWith.type.24f = facet_value %Optional.c84, (%EqWith.impl_witness.186) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.d8a: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.c84, %EqWith.facet.461) [symbolic]
// CHECK:STDOUT:   %.1a4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.d8a, %EqWith.facet.461 [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.ced: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value.11b) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.6c4: %Optional.as.EqWith.impl.Equal.type.ced = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn.c5e: <specific function> = specific_function %Optional.as.EqWith.impl.Equal.6c4, @Optional.as.EqWith.impl.Equal(%facet_value.11b) [symbolic]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.705: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_32.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.3: type = fn_type @DestroyImpl.WithSelf.Op.loc10_32.2 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.3: %DestroyImpl.WithSelf.Op.type.dc99b6.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.3: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.3), @DestroyImpl [concrete]
// CHECK:STDOUT:   %facet_value.f4d: %facet_type.130 = facet_value %i64, (%Copy.impl_witness.705, %custom_witness.07e1bc.3, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.a23: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.f4d) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.25b: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.f4d) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.22a: %OptionalStorage.type = facet_value %i64, (%OptionalStorage.impl_witness.25b) [concrete]
// CHECK:STDOUT:   %Optional.25c: type = class_type @Optional, @Optional(%OptionalStorage.facet.22a) [concrete]
// CHECK:STDOUT:   %pattern_type.5b5: type = pattern_type %Optional.25c [concrete]
// CHECK:STDOUT:   %a.param_patt.852: %pattern_type.5b5 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.354: %pattern_type.5b5 = wrapper_binding_pattern a, %a.param_patt.852 [concrete]
// CHECK:STDOUT:   %UseSame.type: type = fn_type @UseSame [concrete]
// CHECK:STDOUT:   %UseSame: %UseSame.type = struct_value () [concrete]
// CHECK:STDOUT:   %complete_type.a85: <witness> = complete_type_witness %DefaultOptionalStorage.a23 [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.777: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.da0(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.7d0: %Int.as.EqWith.impl.Equal.type.777 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.f10: <witness> = impl_witness imports.%EqWith.impl_witness_table.6ce, @Int.as.EqWith.impl.da0(%int_64, %int_64) [concrete]
// CHECK:STDOUT:   %facet_value.c91: %facet_type.3ac = facet_value %i64, (%EqWith.impl_witness.f10, %Copy.impl_witness.705, %custom_witness.07e1bc.3, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %b.param_patt.c83: %pattern_type.5b5 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.b7a: %pattern_type.5b5 = wrapper_binding_pattern b, %b.param_patt.c83 [concrete]
// CHECK:STDOUT:   %Same.specific_fn: <specific function> = specific_function %Same, @Same(%facet_value.c91) [concrete]
// CHECK:STDOUT:   %EqWith.type.91c: type = facet_type <@EqWith, @EqWith(%Optional.25c)> [concrete]
// CHECK:STDOUT:   %EqWith.assoc_type.25a: type = assoc_entity_type @EqWith, @EqWith(%Optional.25c) [concrete]
// CHECK:STDOUT:   %assoc0.4fb: %EqWith.assoc_type.25a = assoc_entity element0, imports.%Core.Equal.52a [concrete]
// CHECK:STDOUT:   %complete_type.2da: <witness> = complete_type_witness %EqWith.type.91c [concrete]
// CHECK:STDOUT:   %facet_value.a15: %facet_type.585 = facet_value %i64, (%EqWith.impl_witness.f10, %custom_witness.07e1bc.3, %custom_witness.d60edf.3, %OptionalStorage.impl_witness.25b) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.e06: <witness> = impl_witness imports.%EqWith.impl_witness_table.c1a, @Optional.as.EqWith.impl(%facet_value.a15) [concrete]
// CHECK:STDOUT:   %EqWith.facet.02c: %EqWith.type.91c = facet_value %Optional.25c, (%EqWith.impl_witness.e06) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.0e8: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.25c, %EqWith.facet.02c) [concrete]
// CHECK:STDOUT:   %.513: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.0e8, %EqWith.facet.02c [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.2e7: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value.a15) [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.679: %Optional.as.EqWith.impl.Equal.type.2e7 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn.501: <specific function> = specific_function %Optional.as.EqWith.impl.Equal.679, @Optional.as.EqWith.impl.Equal(%facet_value.a15) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.266: @EqWith.WithSelf.%EqWith.assoc_type (%EqWith.assoc_type.7bd) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%assoc0 (constants.%assoc0.946)]
// CHECK:STDOUT:   %Core.Equal.52a: @EqWith.WithSelf.%EqWith.WithSelf.Equal.type (%EqWith.WithSelf.Equal.type.ccb) = import_ref Core//prelude/operators/comparison, Equal, loaded [symbolic = @EqWith.WithSelf.%EqWith.WithSelf.Equal (constants.%EqWith.WithSelf.Equal.972)]
// CHECK:STDOUT:   %Core.Copy.e5d: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.BitAndWith: %BitAndWith.type.a06 = import_ref Core//prelude/operators/bitwise, BitAndWith, loaded [concrete = constants.%BitAndWith.generic]
// CHECK:STDOUT:   %Core.import_ref.992 = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.ed7: %type.as.BitAndWith.impl.Op.type = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table = impl_witness_table (%Core.import_ref.992, %Core.import_ref.ed7), @type.as.BitAndWith.impl [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.d9a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.667)]
// CHECK:STDOUT:   %Core.import_ref.75e = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.37f = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f49: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.8aa) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.8ed)]
// CHECK:STDOUT:   %Core.import_ref.a8a = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.1cf = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.f67 = impl_witness_table (%Core.import_ref.d9a, %Core.import_ref.75e, %Core.import_ref.37f, %Core.import_ref.f49, %Core.import_ref.a8a, %Core.import_ref.1cf), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.215: @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal.type (%Optional.as.EqWith.impl.Equal.type.078) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.942)]
// CHECK:STDOUT:   %Core.import_ref.60f = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.c1a = impl_witness_table (%Core.import_ref.215, %Core.import_ref.60f), @Optional.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.import_ref.240 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.240), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.760: @Int.as.EqWith.impl.da0.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.777) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.da0.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.7d0)]
// CHECK:STDOUT:   %Core.import_ref.2b8 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.6ce = impl_witness_table (%Core.import_ref.760, %Core.import_ref.2b8), @Int.as.EqWith.impl.da0 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Same.decl: %Same.type = fn_decl @Same [concrete = constants.%Same] {
// CHECK:STDOUT:     %T.patt.loc5_10.1: %pattern_type.94d = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_10.2 (constants.%T.patt.bf3)]
// CHECK:STDOUT:     %a.param_patt.loc5_49.1: @Same.%pattern_type (%pattern_type.a034) = value_param_pattern [symbolic = %a.param_patt.loc5_49.2 (constants.%a.param_patt.132)]
// CHECK:STDOUT:     %a.patt.loc5_49.1: @Same.%pattern_type (%pattern_type.a034) = wrapper_binding_pattern a, %a.param_patt.loc5_49.1 [symbolic = %a.patt.loc5_49.2 (constants.%a.patt.f5c)]
// CHECK:STDOUT:     %b.param_patt.loc6_49.1: @Same.%pattern_type (%pattern_type.a034) = value_param_pattern [symbolic = %b.param_patt.loc6_49.2 (constants.%b.param_patt.773)]
// CHECK:STDOUT:     %b.patt.loc6_49.1: @Same.%pattern_type (%pattern_type.a034) = wrapper_binding_pattern b, %b.param_patt.loc6_49.1 [symbolic = %b.patt.loc6_49.2 (constants.%b.patt.acb)]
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
// CHECK:STDOUT:     %T.loc5_10.2: %facet_type.3ac = symbolic_binding T, 0 [symbolic = %T.loc5_10.1 (constants.%T.dbe)]
// CHECK:STDOUT:     %a.param: @Same.%Optional.loc5_66.1 (%Optional.c84) = value_param call_param0
// CHECK:STDOUT:     %.loc5_66.1: type = splice_block %Optional.loc5_66.2 [symbolic = %Optional.loc5_66.1 (constants.%Optional.c84)] {
// CHECK:STDOUT:       %Core.ref.loc5_51: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc5: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %T.ref.loc5: %facet_type.3ac = name_ref T, %T.loc5_10.2 [symbolic = %T.loc5_10.1 (constants.%T.dbe)]
// CHECK:STDOUT:       %T.as_type.loc5_66.2: type = facet_access_type %T.ref.loc5 [symbolic = %T.as_type.loc5_66.1 (constants.%T.as_type.ddf)]
// CHECK:STDOUT:       %OptionalStorage.facet.loc5_66.2: %OptionalStorage.type = facet_value %T.as_type.loc5_66.2, (constants.%OptionalStorage.lookup_impl_witness.147) [symbolic = %OptionalStorage.facet.loc5_66.1 (constants.%OptionalStorage.facet.4e7)]
// CHECK:STDOUT:       %.loc5_66.2: %OptionalStorage.type = converted %T.ref.loc5, %OptionalStorage.facet.loc5_66.2 [symbolic = %OptionalStorage.facet.loc5_66.1 (constants.%OptionalStorage.facet.4e7)]
// CHECK:STDOUT:       %Optional.loc5_66.2: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.4e7) [symbolic = %Optional.loc5_66.1 (constants.%Optional.c84)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: @Same.%Optional.loc5_66.1 (%Optional.c84) = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: @Same.%Optional.loc5_66.1 (%Optional.c84) = value_param call_param1
// CHECK:STDOUT:     %.loc6_66.1: type = splice_block %Optional.loc6 [symbolic = %Optional.loc5_66.1 (constants.%Optional.c84)] {
// CHECK:STDOUT:       %Core.ref.loc6: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc6: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %T.ref.loc6: %facet_type.3ac = name_ref T, %T.loc5_10.2 [symbolic = %T.loc5_10.1 (constants.%T.dbe)]
// CHECK:STDOUT:       %T.as_type.loc6: type = facet_access_type %T.ref.loc6 [symbolic = %T.as_type.loc5_66.1 (constants.%T.as_type.ddf)]
// CHECK:STDOUT:       %OptionalStorage.facet.loc6: %OptionalStorage.type = facet_value %T.as_type.loc6, (constants.%OptionalStorage.lookup_impl_witness.147) [symbolic = %OptionalStorage.facet.loc5_66.1 (constants.%OptionalStorage.facet.4e7)]
// CHECK:STDOUT:       %.loc6_66.2: %OptionalStorage.type = converted %T.ref.loc6, %OptionalStorage.facet.loc6 [symbolic = %OptionalStorage.facet.loc5_66.1 (constants.%OptionalStorage.facet.4e7)]
// CHECK:STDOUT:       %Optional.loc6: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.4e7) [symbolic = %Optional.loc5_66.1 (constants.%Optional.c84)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: @Same.%Optional.loc5_66.1 (%Optional.c84) = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %UseSame.decl: %UseSame.type = fn_decl @UseSame [concrete = constants.%UseSame] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.5b5 = value_param_pattern [concrete = constants.%a.param_patt.852]
// CHECK:STDOUT:     %a.patt: %pattern_type.5b5 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.354]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc10_38.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_38.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc10_38.2: Core.Form = init_form %.loc10_38.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.25c = value_param call_param0
// CHECK:STDOUT:     %.loc10_32.1: type = splice_block %Optional [concrete = constants.%Optional.25c] {
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %OptionalStorage.facet: %OptionalStorage.type = facet_value %i64, (constants.%OptionalStorage.impl_witness.25b) [concrete = constants.%OptionalStorage.facet.22a]
// CHECK:STDOUT:       %.loc10_32.2: %OptionalStorage.type = converted %i64, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.22a]
// CHECK:STDOUT:       %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.22a) [concrete = constants.%Optional.25c]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.25c = wrapper_binding a, %a.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param1
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Same(%T.loc5_10.2: %facet_type.3ac) {
// CHECK:STDOUT:   %T.patt.loc5_10.2: %pattern_type.94d = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_10.2 (constants.%T.patt.bf3)]
// CHECK:STDOUT:   %T.loc5_10.1: %facet_type.3ac = symbolic_binding T, 0 [symbolic = %T.loc5_10.1 (constants.%T.dbe)]
// CHECK:STDOUT:   %T.as_type.loc5_66.1: type = facet_access_type %T.loc5_10.1 [symbolic = %T.as_type.loc5_66.1 (constants.%T.as_type.ddf)]
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_10.1, @OptionalStorage [symbolic = %OptionalStorage.lookup_impl_witness (constants.%OptionalStorage.lookup_impl_witness.147)]
// CHECK:STDOUT:   %OptionalStorage.facet.loc5_66.1: %OptionalStorage.type = facet_value %T.as_type.loc5_66.1, (%OptionalStorage.lookup_impl_witness) [symbolic = %OptionalStorage.facet.loc5_66.1 (constants.%OptionalStorage.facet.4e7)]
// CHECK:STDOUT:   %Optional.loc5_66.1: type = class_type @Optional, @Optional(%OptionalStorage.facet.loc5_66.1) [symbolic = %Optional.loc5_66.1 (constants.%Optional.c84)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Optional.loc5_66.1 [symbolic = %pattern_type (constants.%pattern_type.a034)]
// CHECK:STDOUT:   %a.param_patt.loc5_49.2: @Same.%pattern_type (%pattern_type.a034) = value_param_pattern [symbolic = %a.param_patt.loc5_49.2 (constants.%a.param_patt.132)]
// CHECK:STDOUT:   %a.patt.loc5_49.2: @Same.%pattern_type (%pattern_type.a034) = wrapper_binding_pattern a, %a.param_patt.loc5_49.2 [symbolic = %a.patt.loc5_49.2 (constants.%a.patt.f5c)]
// CHECK:STDOUT:   %b.param_patt.loc6_49.2: @Same.%pattern_type (%pattern_type.a034) = value_param_pattern [symbolic = %b.param_patt.loc6_49.2 (constants.%b.param_patt.773)]
// CHECK:STDOUT:   %b.patt.loc6_49.2: @Same.%pattern_type (%pattern_type.a034) = wrapper_binding_pattern b, %b.param_patt.loc6_49.2 [symbolic = %b.patt.loc6_49.2 (constants.%b.patt.acb)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5: <witness> = require_complete_type %Optional.loc5_66.1 [symbolic = %require_complete.loc5 (constants.%require_complete.5f8)]
// CHECK:STDOUT:   %EqWith.type.loc7_12.2: type = facet_type <@EqWith, @EqWith(%Optional.loc5_66.1)> [symbolic = %EqWith.type.loc7_12.2 (constants.%EqWith.type.24f)]
// CHECK:STDOUT:   %require_complete.loc7: <witness> = require_complete_type %EqWith.type.loc7_12.2 [symbolic = %require_complete.loc7 (constants.%require_complete.d57)]
// CHECK:STDOUT:   %EqWith.assoc_type: type = assoc_entity_type @EqWith, @EqWith(%Optional.loc5_66.1) [symbolic = %EqWith.assoc_type (constants.%EqWith.assoc_type.3df)]
// CHECK:STDOUT:   %assoc0: @Same.%EqWith.assoc_type (%EqWith.assoc_type.3df) = assoc_entity element0, imports.%Core.Equal.52a [symbolic = %assoc0 (constants.%assoc0.648)]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_10.1, @EqWith, @EqWith(%T.as_type.loc5_66.1) [symbolic = %EqWith.lookup_impl_witness (constants.%EqWith.lookup_impl_witness.3ef)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_10.1, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.251)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_10.1, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.fab)]
// CHECK:STDOUT:   %facet_value: %facet_type.585 = facet_value %T.as_type.loc5_66.1, (%EqWith.lookup_impl_witness, %DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness, %OptionalStorage.lookup_impl_witness) [symbolic = %facet_value (constants.%facet_value.11b)]
// CHECK:STDOUT:   %EqWith.impl_witness: <witness> = impl_witness imports.%EqWith.impl_witness_table.c1a, @Optional.as.EqWith.impl(%facet_value) [symbolic = %EqWith.impl_witness (constants.%EqWith.impl_witness.186)]
// CHECK:STDOUT:   %EqWith.facet: @Same.%EqWith.type.loc7_12.2 (%EqWith.type.24f) = facet_value %Optional.loc5_66.1, (%EqWith.impl_witness) [symbolic = %EqWith.facet (constants.%EqWith.facet.461)]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.loc5_66.1, %EqWith.facet) [symbolic = %EqWith.WithSelf.Equal.type (constants.%EqWith.WithSelf.Equal.type.d8a)]
// CHECK:STDOUT:   %.loc7_12.2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type, %EqWith.facet [symbolic = %.loc7_12.2 (constants.%.1a4)]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value) [symbolic = %Optional.as.EqWith.impl.Equal.type (constants.%Optional.as.EqWith.impl.Equal.type.ced)]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal: @Same.%Optional.as.EqWith.impl.Equal.type (%Optional.as.EqWith.impl.Equal.type.ced) = struct_value () [symbolic = %Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.6c4)]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl.Equal(%facet_value) [symbolic = %Optional.as.EqWith.impl.Equal.specific_fn (constants.%Optional.as.EqWith.impl.Equal.specific_fn.c5e)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @Same.%Optional.loc5_66.1 (%Optional.c84), %b.param: @Same.%Optional.loc5_66.1 (%Optional.c84)) -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @Same.%Optional.loc5_66.1 (%Optional.c84) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @Same.%Optional.loc5_66.1 (%Optional.c84) = name_ref b, %b
// CHECK:STDOUT:     %EqWith.type.loc7_12.1: type = facet_type <@EqWith, @EqWith(constants.%Optional.c84)> [symbolic = %EqWith.type.loc7_12.2 (constants.%EqWith.type.24f)]
// CHECK:STDOUT:     %.loc7_12.1: @Same.%EqWith.assoc_type (%EqWith.assoc_type.3df) = specific_constant imports.%Core.import_ref.266, @EqWith.WithSelf(constants.%Optional.c84, constants.%Self.cc6) [symbolic = %assoc0 (constants.%assoc0.648)]
// CHECK:STDOUT:     %Equal.ref: @Same.%EqWith.assoc_type (%EqWith.assoc_type.3df) = name_ref Equal, %.loc7_12.1 [symbolic = %assoc0 (constants.%assoc0.648)]
// CHECK:STDOUT:     %impl.elem0: @Same.%.loc7_12.2 (%.1a4) = impl_witness_access constants.%EqWith.impl_witness.186, element0 [symbolic = %Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.6c4)]
// CHECK:STDOUT:     %bound_method.loc7_12.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.EqWith.impl.Equal(constants.%facet_value.11b) [symbolic = %Optional.as.EqWith.impl.Equal.specific_fn (constants.%Optional.as.EqWith.impl.Equal.specific_fn.c5e)]
// CHECK:STDOUT:     %bound_method.loc7_12.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:     %Optional.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc7_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:     return %Optional.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_32.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc10_32.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_32.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc10_32.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @UseSame(%a.param: %Optional.25c) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Same.ref: %Same.type = name_ref Same, file.%Same.decl [concrete = constants.%Same]
// CHECK:STDOUT:   %a.ref.loc10_57: %Optional.25c = name_ref a, %a
// CHECK:STDOUT:   %a.ref.loc10_60: %Optional.25c = name_ref a, %a
// CHECK:STDOUT:   %facet_value.loc10_61.1: %facet_type.3ac = facet_value constants.%i64, (constants.%EqWith.impl_witness.f10, constants.%Copy.impl_witness.705, constants.%custom_witness.07e1bc.3, constants.%custom_witness.d60edf.3) [concrete = constants.%facet_value.c91]
// CHECK:STDOUT:   %.loc10_61.1: %facet_type.3ac = converted constants.%i64, %facet_value.loc10_61.1 [concrete = constants.%facet_value.c91]
// CHECK:STDOUT:   %facet_value.loc10_61.2: %facet_type.3ac = facet_value constants.%i64, (constants.%EqWith.impl_witness.f10, constants.%Copy.impl_witness.705, constants.%custom_witness.07e1bc.3, constants.%custom_witness.d60edf.3) [concrete = constants.%facet_value.c91]
// CHECK:STDOUT:   %.loc10_61.2: %facet_type.3ac = converted constants.%i64, %facet_value.loc10_61.2 [concrete = constants.%facet_value.c91]
// CHECK:STDOUT:   %facet_value.loc10_61.3: %facet_type.3ac = facet_value constants.%i64, (constants.%EqWith.impl_witness.f10, constants.%Copy.impl_witness.705, constants.%custom_witness.07e1bc.3, constants.%custom_witness.d60edf.3) [concrete = constants.%facet_value.c91]
// CHECK:STDOUT:   %.loc10_61.3: %facet_type.3ac = converted constants.%i64, %facet_value.loc10_61.3 [concrete = constants.%facet_value.c91]
// CHECK:STDOUT:   %facet_value.loc10_61.4: %facet_type.3ac = facet_value constants.%i64, (constants.%EqWith.impl_witness.f10, constants.%Copy.impl_witness.705, constants.%custom_witness.07e1bc.3, constants.%custom_witness.d60edf.3) [concrete = constants.%facet_value.c91]
// CHECK:STDOUT:   %.loc10_61.4: %facet_type.3ac = converted constants.%i64, %facet_value.loc10_61.4 [concrete = constants.%facet_value.c91]
// CHECK:STDOUT:   %Same.specific_fn: <specific function> = specific_function %Same.ref, @Same(constants.%facet_value.c91) [concrete = constants.%Same.specific_fn]
// CHECK:STDOUT:   %Same.call: init bool = call %Same.specific_fn(%a.ref.loc10_57, %a.ref.loc10_60)
// CHECK:STDOUT:   return %Same.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Same(constants.%T.dbe) {
// CHECK:STDOUT:   %T.patt.loc5_10.2 => constants.%T.patt.bf3
// CHECK:STDOUT:   %T.loc5_10.1 => constants.%T.dbe
// CHECK:STDOUT:   %T.as_type.loc5_66.1 => constants.%T.as_type.ddf
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness => constants.%OptionalStorage.lookup_impl_witness.147
// CHECK:STDOUT:   %OptionalStorage.facet.loc5_66.1 => constants.%OptionalStorage.facet.4e7
// CHECK:STDOUT:   %Optional.loc5_66.1 => constants.%Optional.c84
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.a034
// CHECK:STDOUT:   %a.param_patt.loc5_49.2 => constants.%a.param_patt.132
// CHECK:STDOUT:   %a.patt.loc5_49.2 => constants.%a.patt.f5c
// CHECK:STDOUT:   %b.param_patt.loc6_49.2 => constants.%b.param_patt.773
// CHECK:STDOUT:   %b.patt.loc6_49.2 => constants.%b.patt.acb
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Same(constants.%facet_value.c91) {
// CHECK:STDOUT:   %T.patt.loc5_10.2 => constants.%T.patt.bf3
// CHECK:STDOUT:   %T.loc5_10.1 => constants.%facet_value.c91
// CHECK:STDOUT:   %T.as_type.loc5_66.1 => constants.%i64
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness => constants.%OptionalStorage.impl_witness.25b
// CHECK:STDOUT:   %OptionalStorage.facet.loc5_66.1 => constants.%OptionalStorage.facet.22a
// CHECK:STDOUT:   %Optional.loc5_66.1 => constants.%Optional.25c
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.5b5
// CHECK:STDOUT:   %a.param_patt.loc5_49.2 => constants.%a.param_patt.852
// CHECK:STDOUT:   %a.patt.loc5_49.2 => constants.%a.patt.354
// CHECK:STDOUT:   %b.param_patt.loc6_49.2 => constants.%b.param_patt.c83
// CHECK:STDOUT:   %b.patt.loc6_49.2 => constants.%b.patt.b7a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5 => constants.%complete_type.a85
// CHECK:STDOUT:   %EqWith.type.loc7_12.2 => constants.%EqWith.type.91c
// CHECK:STDOUT:   %require_complete.loc7 => constants.%complete_type.2da
// CHECK:STDOUT:   %EqWith.assoc_type => constants.%EqWith.assoc_type.25a
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.4fb
// CHECK:STDOUT:   %EqWith.lookup_impl_witness => constants.%EqWith.impl_witness.f10
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%custom_witness.07e1bc.3
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%custom_witness.d60edf.3
// CHECK:STDOUT:   %facet_value => constants.%facet_value.a15
// CHECK:STDOUT:   %EqWith.impl_witness => constants.%EqWith.impl_witness.e06
// CHECK:STDOUT:   %EqWith.facet => constants.%EqWith.facet.02c
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type => constants.%EqWith.WithSelf.Equal.type.0e8
// CHECK:STDOUT:   %.loc7_12.2 => constants.%.513
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type => constants.%Optional.as.EqWith.impl.Equal.type.2e7
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal => constants.%Optional.as.EqWith.impl.Equal.679
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn => constants.%Optional.as.EqWith.impl.Equal.specific_fn.501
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
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.6f0: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.8aa: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.8ed: %T.as_type.as.OptionalStorage.impl.Has.type.8aa = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.c3c: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.103: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.020: %Destroy.type = facet_value %DefaultOptionalStorage.6f0, (%SubobjectDestroy.lookup_impl_witness.c3c, %DestroyImpl.lookup_impl_witness.103) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_34.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.3: type = fn_type @DestroyImpl.WithSelf.Op.loc21_34.3 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.3: %DestroyImpl.WithSelf.Op.type.dc99b6.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.3: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.3), @DestroyImpl [concrete]
// CHECK:STDOUT:   %facet_value.c49: %facet_type.130 = facet_value %Rank, (%Copy.impl_witness.356, %custom_witness.d60edf.3, %custom_witness.07e1bc.3) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.823: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.c49) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.556: %OptionalStorage.type = facet_value %Rank, (%OptionalStorage.impl_witness.823) [concrete]
// CHECK:STDOUT:   %Optional.7a3: type = class_type @Optional, @Optional(%OptionalStorage.facet.556) [concrete]
// CHECK:STDOUT:   %pattern_type.999: type = pattern_type %Optional.7a3 [concrete]
// CHECK:STDOUT:   %a.param_patt.11e: %pattern_type.999 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.4aa: %pattern_type.999 = wrapper_binding_pattern a, %a.param_patt.11e [concrete]
// CHECK:STDOUT:   %b.param_patt.f66: %pattern_type.999 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.bc8: %pattern_type.999 = wrapper_binding_pattern b, %b.param_patt.f66 [concrete]
// CHECK:STDOUT:   %RankLess.type: type = fn_type @RankLess [concrete]
// CHECK:STDOUT:   %RankLess: %RankLess.type = struct_value () [concrete]
// CHECK:STDOUT:   %OrderedWith.type.fcc: type = facet_type <@OrderedWith, @OrderedWith(%Optional.7a3)> [concrete]
// CHECK:STDOUT:   %facet_type.1ef: type = facet_type <@OptionalStorage & @Ordered & @Destroy> [concrete]
// CHECK:STDOUT:   %T.212: %facet_type.1ef = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.type.3d7: type = fn_type @Optional.as.OrderedWith.impl.Less, @Optional.as.OrderedWith.impl(%T.212) [symbolic]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.94d: %Optional.as.OrderedWith.impl.Less.type.3d7 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_value.807: %facet_type.1ef = facet_value %Rank, (%OrderedWith.impl_witness.61b, %OptionalStorage.impl_witness.823, %custom_witness.d60edf.3, %custom_witness.07e1bc.3) [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.2ca: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.d9d, @Optional.as.OrderedWith.impl(%facet_value.807) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.8ee: %OrderedWith.type.fcc = facet_value %Optional.7a3, (%OrderedWith.impl_witness.2ca) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.21a: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%Optional.7a3, %OrderedWith.facet.8ee) [concrete]
// CHECK:STDOUT:   %.c65: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.21a, %OrderedWith.facet.8ee [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.type.236: type = fn_type @Optional.as.OrderedWith.impl.Less, @Optional.as.OrderedWith.impl(%facet_value.807) [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.d24: %Optional.as.OrderedWith.impl.Less.type.236 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.specific_fn: <specific function> = specific_function %Optional.as.OrderedWith.impl.Less.d24, @Optional.as.OrderedWith.impl.Less(%facet_value.807) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.d9a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.020)]
// CHECK:STDOUT:   %Core.import_ref.75e = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.37f = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f49: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.8aa) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.8ed)]
// CHECK:STDOUT:   %Core.import_ref.a8a = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.1cf = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.f67 = impl_witness_table (%Core.import_ref.d9a, %Core.import_ref.75e, %Core.import_ref.37f, %Core.import_ref.f49, %Core.import_ref.a8a, %Core.import_ref.1cf), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.b78: @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Less.type (%Optional.as.OrderedWith.impl.Less.type.3d7) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.OrderedWith.impl.%Optional.as.OrderedWith.impl.Less (constants.%Optional.as.OrderedWith.impl.Less.94d)]
// CHECK:STDOUT:   %Core.import_ref.5d6 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.b2a = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9fa = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.d9d = impl_witness_table (%Core.import_ref.b78, %Core.import_ref.5d6, %Core.import_ref.b2a, %Core.import_ref.9fa), @Optional.as.OrderedWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %RankLess.decl: %RankLess.type = fn_decl @RankLess [concrete = constants.%RankLess] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.999 = value_param_pattern [concrete = constants.%a.param_patt.11e]
// CHECK:STDOUT:     %a.patt: %pattern_type.999 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.4aa]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.999 = value_param_pattern [concrete = constants.%b.param_patt.f66]
// CHECK:STDOUT:     %b.patt: %pattern_type.999 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.bc8]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc21_64.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc21_64.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc21_64.2: Core.Form = init_form %.loc21_64.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.7a3 = value_param call_param0
// CHECK:STDOUT:     %.loc21_34.1: type = splice_block %Optional.loc21_34 [concrete = constants.%Optional.7a3] {
// CHECK:STDOUT:       %Core.ref.loc21_16: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc21_20: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %Rank.ref.loc21_30: type = name_ref Rank, file.%Rank.decl [concrete = constants.%Rank]
// CHECK:STDOUT:       %OptionalStorage.facet.loc21_34: %OptionalStorage.type = facet_value %Rank.ref.loc21_30, (constants.%OptionalStorage.impl_witness.823) [concrete = constants.%OptionalStorage.facet.556]
// CHECK:STDOUT:       %.loc21_34.2: %OptionalStorage.type = converted %Rank.ref.loc21_30, %OptionalStorage.facet.loc21_34 [concrete = constants.%OptionalStorage.facet.556]
// CHECK:STDOUT:       %Optional.loc21_34: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.556) [concrete = constants.%Optional.7a3]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.7a3 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.7a3 = value_param call_param1
// CHECK:STDOUT:     %.loc21_58.1: type = splice_block %Optional.loc21_58 [concrete = constants.%Optional.7a3] {
// CHECK:STDOUT:       %Core.ref.loc21_40: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc21_44: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %Rank.ref.loc21_54: type = name_ref Rank, file.%Rank.decl [concrete = constants.%Rank]
// CHECK:STDOUT:       %OptionalStorage.facet.loc21_58: %OptionalStorage.type = facet_value %Rank.ref.loc21_54, (constants.%OptionalStorage.impl_witness.823) [concrete = constants.%OptionalStorage.facet.556]
// CHECK:STDOUT:       %.loc21_58.2: %OptionalStorage.type = converted %Rank.ref.loc21_54, %OptionalStorage.facet.loc21_58 [concrete = constants.%OptionalStorage.facet.556]
// CHECK:STDOUT:       %Optional.loc21_58: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.556) [concrete = constants.%Optional.7a3]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.7a3 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_34.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc21_34.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_34.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc21_34.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_34.3(%self.param: ref %Rank) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc21_34.3(%self.param: ref %Rank) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @RankLess(%a.param: %Optional.7a3, %b.param: %Optional.7a3) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.7a3 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.7a3 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.c65 = impl_witness_access constants.%OrderedWith.impl_witness.2ca, element0 [concrete = constants.%Optional.as.OrderedWith.impl.Less.d24]
// CHECK:STDOUT:   %bound_method.loc22_12.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.OrderedWith.impl.Less(constants.%facet_value.807) [concrete = constants.%Optional.as.OrderedWith.impl.Less.specific_fn]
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
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T.d9f [symbolic]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.a84: <witness> = lookup_impl_witness %ptr.4f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.753: <witness> = lookup_impl_witness %ptr.4f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.e77: %Destroy.type = facet_value %ptr.4f0, (%SubobjectDestroy.lookup_impl_witness.a84, %DestroyImpl.lookup_impl_witness.753) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.923: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.e77) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.type.435: type = fn_type @ptr.as.OptionalStorage.impl.Get, @ptr.as.OptionalStorage.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.84d: %ptr.as.OptionalStorage.impl.Get.type.435 = struct_value () [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.type.0db: type = fn_type @ptr.as.OptionalStorage.impl.Has, @ptr.as.OptionalStorage.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.83a: %ptr.as.OptionalStorage.impl.Has.type.0db = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.f09: <witness> = lookup_impl_witness %MaybeUnformed.923, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.6c3: <witness> = lookup_impl_witness %MaybeUnformed.923, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.001: %Destroy.type = facet_value %MaybeUnformed.923, (%SubobjectDestroy.lookup_impl_witness.f09, %DestroyImpl.lookup_impl_witness.6c3) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.1: type = fn_type @SubobjectDestroy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.1: %SubobjectDestroy.WithSelf.Op.type.2cb159.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.1: type = fn_type @DestroyImpl.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.1: %DestroyImpl.WithSelf.Op.type.dc99b6.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.1: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.1), @DestroyImpl [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.0b3: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%C) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.df2: %OptionalStorage.type = facet_value %ptr.6b6, (%OptionalStorage.impl_witness.0b3) [concrete]
// CHECK:STDOUT:   %Optional.bea: type = class_type @Optional, @Optional(%OptionalStorage.facet.df2) [concrete]
// CHECK:STDOUT:   %pattern_type.836: type = pattern_type %Optional.bea [concrete]
// CHECK:STDOUT:   %a.param_patt.0f9: %pattern_type.836 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.df7: %pattern_type.836 = wrapper_binding_pattern a, %a.param_patt.0f9 [concrete]
// CHECK:STDOUT:   %b.param_patt.5c8: %pattern_type.836 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.a6d: %pattern_type.836 = wrapper_binding_pattern b, %b.param_patt.5c8 [concrete]
// CHECK:STDOUT:   %SameC.type: type = fn_type @SameC [concrete]
// CHECK:STDOUT:   %SameC: %SameC.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.07f: type = facet_type <@EqWith, @EqWith(%Optional.bea)> [concrete]
// CHECK:STDOUT:   %facet_type.585: type = facet_type <@OptionalStorage & @Eq & @Destroy> [concrete]
// CHECK:STDOUT:   %T.c3a: %facet_type.585 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.078: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%T.c3a) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.942: %Optional.as.EqWith.impl.Equal.type.078 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_value.bbf: %facet_type.585 = facet_value %ptr.6b6, (%EqWith.impl_witness.daf, %OptionalStorage.impl_witness.0b3, %custom_witness.d60edf.1, %custom_witness.07e1bc.1) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.972: <witness> = impl_witness imports.%EqWith.impl_witness_table.c1a, @Optional.as.EqWith.impl(%facet_value.bbf) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3dd: %EqWith.type.07f = facet_value %Optional.bea, (%EqWith.impl_witness.972) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.18f: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.bea, %EqWith.facet.3dd) [concrete]
// CHECK:STDOUT:   %.3a0: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.18f, %EqWith.facet.3dd [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.207: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value.bbf) [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.28f: %Optional.as.EqWith.impl.Equal.type.207 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Optional.as.EqWith.impl.Equal.28f, @Optional.as.EqWith.impl.Equal(%facet_value.bbf) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.99a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.001)]
// CHECK:STDOUT:   %Core.import_ref.e84 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.48b = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.32b: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has.type (%ptr.as.OptionalStorage.impl.Has.type.0db) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has (constants.%ptr.as.OptionalStorage.impl.Has.83a)]
// CHECK:STDOUT:   %Core.import_ref.6d8: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get.type (%ptr.as.OptionalStorage.impl.Get.type.435) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get (constants.%ptr.as.OptionalStorage.impl.Get.84d)]
// CHECK:STDOUT:   %Core.import_ref.969 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.c1b = impl_witness_table (%Core.import_ref.99a, %Core.import_ref.e84, %Core.import_ref.48b, %Core.import_ref.32b, %Core.import_ref.6d8, %Core.import_ref.969), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.215: @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal.type (%Optional.as.EqWith.impl.Equal.type.078) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.942)]
// CHECK:STDOUT:   %Core.import_ref.60f = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.c1a = impl_witness_table (%Core.import_ref.215, %Core.import_ref.60f), @Optional.as.EqWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %SameC.decl: %SameC.type = fn_decl @SameC [concrete = constants.%SameC] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.836 = value_param_pattern [concrete = constants.%a.param_patt.0f9]
// CHECK:STDOUT:     %a.patt: %pattern_type.836 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.df7]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.836 = value_param_pattern [concrete = constants.%b.param_patt.5c8]
// CHECK:STDOUT:     %b.patt: %pattern_type.836 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.a6d]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc16_57.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc16_57.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc16_57.2: Core.Form = init_form %.loc16_57.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.bea = value_param call_param0
// CHECK:STDOUT:     %.loc16_29.1: type = splice_block %Optional.loc16_29 [concrete = constants.%Optional.bea] {
// CHECK:STDOUT:       %Core.ref.loc16_13: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc16_17: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %C.ref.loc16_27: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc16_28: type = ptr_type %C.ref.loc16_27 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:       %OptionalStorage.facet.loc16_29: %OptionalStorage.type = facet_value %ptr.loc16_28, (constants.%OptionalStorage.impl_witness.0b3) [concrete = constants.%OptionalStorage.facet.df2]
// CHECK:STDOUT:       %.loc16_29.2: %OptionalStorage.type = converted %ptr.loc16_28, %OptionalStorage.facet.loc16_29 [concrete = constants.%OptionalStorage.facet.df2]
// CHECK:STDOUT:       %Optional.loc16_29: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.df2) [concrete = constants.%Optional.bea]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.bea = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.bea = value_param call_param1
// CHECK:STDOUT:     %.loc16_51.1: type = splice_block %Optional.loc16_51 [concrete = constants.%Optional.bea] {
// CHECK:STDOUT:       %Core.ref.loc16_35: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc16_39: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %C.ref.loc16_49: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc16_50: type = ptr_type %C.ref.loc16_49 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:       %OptionalStorage.facet.loc16_51: %OptionalStorage.type = facet_value %ptr.loc16_50, (constants.%OptionalStorage.impl_witness.0b3) [concrete = constants.%OptionalStorage.facet.df2]
// CHECK:STDOUT:       %.loc16_51.2: %OptionalStorage.type = converted %ptr.loc16_50, %OptionalStorage.facet.loc16_51 [concrete = constants.%OptionalStorage.facet.df2]
// CHECK:STDOUT:       %Optional.loc16_51: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.df2) [concrete = constants.%Optional.bea]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.bea = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SameC(%a.param: %Optional.bea, %b.param: %Optional.bea) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.bea = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.bea = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.3a0 = impl_witness_access constants.%EqWith.impl_witness.972, element0 [concrete = constants.%Optional.as.EqWith.impl.Equal.28f]
// CHECK:STDOUT:   %bound_method.loc17_12.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.EqWith.impl.Equal(constants.%facet_value.bbf) [concrete = constants.%Optional.as.EqWith.impl.Equal.specific_fn]
// CHECK:STDOUT:   %bound_method.loc17_12.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc17_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
