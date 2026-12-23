// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/stdlib/vector_view.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/stdlib/vector_view.carbon

// Fork (SL-2, fork/slices/plan.md §4.B; D-SL-9): owning C++ container ->
// `Core.Slice` view through the prelude's blanket
// `impl forall [C: CppContiguous ...] C as ImplicitAs(Slice(C.Element))`
// (core/prelude/types/slice.carbon, beside `Slice`, over the helpers of
// core/prelude/types/cpp/slice.carbon) and the synthesized
// `CppContiguousRange` witness. The header mocks the member shape of
// `std::vector<int>` (D-SL-14; the real one is the conformance program's),
// nullability-complete so that the dump carries no Clang warning. `--target`
// pins `std::size_t` to `unsigned long`, which imports as `u64` on
// x86_64-linux-gnu (`uint64_t` is `unsigned long` there, import.cpp
// `MapBuiltinIntegerType`; `Core.CppCompat.ULong64` is its Darwin import).
// Positives only.
//
// The projection `C.Element` in the interface argument is the shape of
// impl/lookup/access.carbon (`impl forall [T: Z where .Z1 impls Y] T as
// X(T.Z1.(Y.Y1))`, a concrete query resolving through two nested
// `ImplWitnessAccess`es), so the deducible-parameter spelling of review fold
// rev B B9 is not needed (plan R-9, amended at the round-1 fix).

// --- vector_like.h

namespace std {
  using size_t = __SIZE_TYPE__;
}

class VectorLike {
 public:
  const int* _Nullable data() const;
  int* _Nullable data();
  std::size_t size() const;
};

class NonNullLike {
 public:
  const int* _Nonnull data() const;
  std::size_t size() const;
};

// --- view.carbon

library "[[@TEST_NAME]]";

import Cpp library "vector_like.h";

// Predicted: the blanket `ImplicitAs` witness over the synthesized
// `CppContiguousRange` witness (a `custom_witness` constant naming the `data`
// and `size` function decls); `data() const` is selected by the const filter
// and returns `Optional(const i32*)`, so `CppDataPointer` is the
// `Optional(T*)` impl and `Element` is `const i32`; the size (`u64` under the
// `--target` pin) converts through `CppSizeToI64` -- `u64 as ImplicitAs(u64)`,
// which the first two fills showed resolving to uint.carbon's `UInt(From) as
// ImplicitAs(To)` over `FromUInt(u64)` (`AnyUInt & IntFitsIn(u64)`), not to
// as.carbon's `T: Copy` identity -- then `u64 as As(i64)` (uint.carbon's final
// impl); on Darwin the first step would be cpp/int.carbon's `final impl
// CppCompat.ULong64 as ImplicitAs(u64)`. The `Data()`/`Size()` temporaries
// destroy through the `CppContiguous` constraint's `Destroy` requirements.
//@dump-sem-ir-begin
fn View(v: Cpp.VectorLike) -> Core.Slice(const i32) {
  return v;
}
//@dump-sem-ir-end

// --- nonnull_data.carbon

library "[[@TEST_NAME]]";

import Cpp library "vector_like.h";

// Predicted: `data()` returns `const i32*` (a `_Nonnull` pointer imports
// without `Optional`), so `CppDataPointer` is the `T*` impl; otherwise as
// `view.carbon`.
//@dump-sem-ir-begin
fn ViewNonNull(v: Cpp.NonNullLike) -> Core.Slice(const i32) {
  return v;
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- view.carbon = $view
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %VectorLike: type = class_type @VectorLike [concrete]
// CHECK:STDOUT:   %pattern_type.62c: type = pattern_type %VectorLike [concrete]
// CHECK:STDOUT:   %v.param_patt: %pattern_type.62c = value_param_pattern [concrete]
// CHECK:STDOUT:   %v.patt: %pattern_type.62c = wrapper_binding_pattern v, %v.param_patt [concrete]
// CHECK:STDOUT:   %Slice.type: type = parameterized_class_name_type @Slice [concrete]
// CHECK:STDOUT:   %Slice.generic: %Slice.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.e8f: type = ptr_type %T.67d [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %const.003: type = const_type %i32 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %TrivialDestroy.type: type = facet_type <@TrivialDestroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_51.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_51.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %custom_witness.447: <witness> = custom_witness (), @TrivialDestroyImpl [concrete]
// CHECK:STDOUT:   %TrivialDestroy.facet: %TrivialDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc, %custom_witness.447) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.a35: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.2e5, @const.as.DestroyImpl.impl.783(%TrivialDestroy.facet) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.745: <witness> = impl_witness imports.%Copy.impl_witness_table.567, @const.as.Copy.impl(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %facet_value.e21: %facet_type.130 = facet_value %const.003, (%custom_witness.b80ef6.3, %DestroyImpl.impl_witness.a35, %Copy.impl_witness.745) [concrete]
// CHECK:STDOUT:   %Slice.725: type = class_type @Slice, @Slice(%facet_value.e21) [concrete]
// CHECK:STDOUT:   %.68d: Core.Form = init_form %Slice.725 [concrete]
// CHECK:STDOUT:   %pattern_type.56d: type = pattern_type %Slice.725 [concrete]
// CHECK:STDOUT:   %return.param_patt.ee5: %pattern_type.56d = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c9f: %pattern_type.56d = return_slot_pattern %return.param_patt.ee5, %Slice.725 [concrete]
// CHECK:STDOUT:   %View.type: type = fn_type @View [concrete]
// CHECK:STDOUT:   %View: %View.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.75b: type = ptr_type %const.003 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.a2d: type = facet_type <@ImplicitAs, @ImplicitAs(%Slice.725)> [concrete]
// CHECK:STDOUT:   %From.fe9: Core.IntLiteral = symbolic_binding From, 0 [symbolic]
// CHECK:STDOUT:   %CppContiguous.type: type = facet_type <@CppContiguous> [concrete]
// CHECK:STDOUT:   %.Self.503: %CppContiguous.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %CppContiguousRange.lookup_impl_witness.83f: <witness> = lookup_impl_witness %.Self.503, @CppContiguousRange [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.bbc: type = impl_witness_access %CppContiguousRange.lookup_impl_witness.83f, element0 [symbolic_self]
// CHECK:STDOUT:   %CppDataPointer.lookup_impl_witness.371: <witness> = lookup_impl_witness %impl.elem0.bbc, @CppDataPointer [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.dbe: type = impl_witness_access %CppDataPointer.lookup_impl_witness.371, element0 [symbolic_self]
// CHECK:STDOUT:   %CppContiguous_where.type.a2c: type = facet_type <@CppContiguous where %impl.elem0.dbe impls @Copy and %impl.elem0.dbe impls @Destroy> [concrete]
// CHECK:STDOUT:   %C: %CppContiguous_where.type.a2c = symbolic_binding C, 0 [symbolic]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.type.4b2: type = fn_type @C.as_type.as.ImplicitAs.impl.Convert, @C.as_type.as.ImplicitAs.impl(%C) [symbolic]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.f66: %C.as_type.as.ImplicitAs.impl.Convert.type.4b2 = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.18b: <witness> = lookup_impl_witness %ptr.e8f, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.61e: <witness> = lookup_impl_witness %ptr.e8f, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.f86: %Destroy.type = facet_value %ptr.e8f, (%SubobjectDestroy.lookup_impl_witness.61e, %DestroyImpl.lookup_impl_witness.18b) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.3ba: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.f86) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.type.42a: type = fn_type @ptr.as.OptionalStorage.impl.Get, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.2b0: %ptr.as.OptionalStorage.impl.Get.type.42a = struct_value () [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.type.a44: type = fn_type @ptr.as.OptionalStorage.impl.Has, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.203: %ptr.as.OptionalStorage.impl.Has.type.a44 = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.43d: <witness> = lookup_impl_witness %MaybeUnformed.3ba, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.4d5: <witness> = lookup_impl_witness %MaybeUnformed.3ba, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.06d: %Destroy.type = facet_value %MaybeUnformed.3ba, (%SubobjectDestroy.lookup_impl_witness.4d5, %DestroyImpl.lookup_impl_witness.43d) [symbolic]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.CppDataPointer.impl.Raw.type.821: type = fn_type @Optional.as.CppDataPointer.impl.Raw, @Optional.as.CppDataPointer.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %Optional.as.CppDataPointer.impl.Raw.129: %Optional.as.CppDataPointer.impl.Raw.type.821 = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.5e7: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.e91, @ptr.as.OptionalStorage.impl(%const.003) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.060: %OptionalStorage.type = facet_value %ptr.75b, (%OptionalStorage.impl_witness.5e7) [concrete]
// CHECK:STDOUT:   %Optional.1e4: type = class_type @Optional, @Optional(%OptionalStorage.facet.060) [concrete]
// CHECK:STDOUT:   %UInt.type: type = parameterized_class_name_type @UInt [concrete]
// CHECK:STDOUT:   %UInt.generic: %UInt.type = struct_value () [concrete]
// CHECK:STDOUT:   %u64: type = class_type @UInt, @UInt(%int_64) [concrete]
// CHECK:STDOUT:   %u64.builtin: type = int_type unsigned, %int_64 [concrete]
// CHECK:STDOUT:   %VectorLike.Data.type: type = fn_type @VectorLike.Data [concrete]
// CHECK:STDOUT:   %VectorLike.Data: %VectorLike.Data.type = struct_value () [concrete]
// CHECK:STDOUT:   %VectorLike.Size.type: type = fn_type @VectorLike.Size [concrete]
// CHECK:STDOUT:   %VectorLike.Size: %VectorLike.Size.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.8b1: <witness> = custom_witness (%Optional.1e4, %u64, %VectorLike.Data, %VectorLike.Size), @CppContiguousRange [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc20_11.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b18: %SubobjectDestroy.type = facet_value %u64, (%custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d34: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b18) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.11d: type = facet_type <@ImplicitAs, @ImplicitAs(%u64)> [concrete]
// CHECK:STDOUT:   %T.a59: %ImplicitAs.type.11d = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.CppSizeToI64.impl.Op.type.acb: type = fn_type @T.as_type.as.CppSizeToI64.impl.Op, @T.as_type.as.CppSizeToI64.impl(%T.a59) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.CppSizeToI64.impl.Op.c1b: %T.as_type.as.CppSizeToI64.impl.Op.type.acb = struct_value () [symbolic]
// CHECK:STDOUT:   %UInt.f423d4.2: type = class_type @UInt, @UInt(%To.fe9) [symbolic]
// CHECK:STDOUT:   %UInt.f423d4.3: type = class_type @UInt, @UInt(%From.fe9) [symbolic]
// CHECK:STDOUT:   %FromUInt.type.c48: type = facet_type <@FromUInt, @FromUInt(%UInt.f423d4.3)> [symbolic]
// CHECK:STDOUT:   %To.f72: %FromUInt.type.c48 = symbolic_binding To, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.ImplicitAs.impl.Convert.type.ea2: type = fn_type @UInt.as.ImplicitAs.impl.Convert.2, @UInt.as.ImplicitAs.impl.985(%From.fe9, %To.f72) [symbolic]
// CHECK:STDOUT:   %UInt.as.ImplicitAs.impl.Convert.3f4: %UInt.as.ImplicitAs.impl.Convert.type.ea2 = struct_value () [symbolic]
// CHECK:STDOUT:   %FromUInt.type.547: type = facet_type <@FromUInt, @FromUInt(%u64)> [concrete]
// CHECK:STDOUT:   %facet_type.5fa: type = facet_type <@IntFitsIn, @IntFitsIn(%UInt.f423d4.2) & @AnyUInt> [symbolic]
// CHECK:STDOUT:   %From.ceb: %facet_type.5fa = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.FromUInt.impl.Convert.type.16c: type = fn_type @UInt.as.FromUInt.impl.Convert, @UInt.as.FromUInt.impl(%To.fe9, %From.ceb) [symbolic]
// CHECK:STDOUT:   %UInt.as.FromUInt.impl.Convert.6f9: %UInt.as.FromUInt.impl.Convert.type.16c = struct_value () [symbolic]
// CHECK:STDOUT:   %UInt.as.AnyUInt.impl.AsUInt.type.19e: type = fn_type @UInt.as.AnyUInt.impl.AsUInt, @UInt.as.AnyUInt.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %UInt.as.AnyUInt.impl.AsUInt.6ea: %UInt.as.AnyUInt.impl.AsUInt.type.19e = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.a75: type = facet_type <@IntFitsIn, @IntFitsIn(%u64) & @AnyUInt> [concrete]
// CHECK:STDOUT:   %custom_witness.f22: <witness> = custom_witness (), @IntFitsIn, @IntFitsIn(%u64) [concrete]
// CHECK:STDOUT:   %AnyUInt.impl_witness.934: <witness> = impl_witness imports.%AnyUInt.impl_witness_table, @UInt.as.AnyUInt.impl(%int_64) [concrete]
// CHECK:STDOUT:   %facet_value.7d4: %facet_type.a75 = facet_value %u64, (%custom_witness.f22, %AnyUInt.impl_witness.934) [concrete]
// CHECK:STDOUT:   %FromUInt.impl_witness.f88: <witness> = impl_witness imports.%FromUInt.impl_witness_table.e2b, @UInt.as.FromUInt.impl(%int_64, %facet_value.7d4) [concrete]
// CHECK:STDOUT:   %FromUInt.facet: %FromUInt.type.547 = facet_value %u64, (%FromUInt.impl_witness.f88) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.1f8: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.b67, @UInt.as.ImplicitAs.impl.985(%int_64, %FromUInt.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.02f: %ImplicitAs.type.11d = facet_value %u64, (%ImplicitAs.impl_witness.1f8) [concrete]
// CHECK:STDOUT:   %CppSizeToI64.impl_witness.3ae: <witness> = impl_witness imports.%CppSizeToI64.impl_witness_table, @T.as_type.as.CppSizeToI64.impl(%ImplicitAs.facet.02f) [concrete]
// CHECK:STDOUT:   %CppDataPointer.impl_witness.cc1: <witness> = impl_witness imports.%CppDataPointer.impl_witness_table.269, @Optional.as.CppDataPointer.impl(%const.003) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc20_11.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.9: %SubobjectDestroy.WithSelf.Op.type.6870fd.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.3ad: %SubobjectDestroy.type = facet_value %Optional.1e4, (%custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.7b6: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.3ad) [concrete]
// CHECK:STDOUT:   %facet_value.4e7: %CppContiguous_where.type.a2c = facet_value %VectorLike, (%custom_witness.b80ef6.8, %DestroyImpl.impl_witness.d34, %CppSizeToI64.impl_witness.3ae, %custom_witness.b80ef6.3, %DestroyImpl.impl_witness.a35, %Copy.impl_witness.745, %custom_witness.b80ef6.9, %DestroyImpl.impl_witness.7b6, %CppDataPointer.impl_witness.cc1, %custom_witness.8b1) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.df0: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.38d, @C.as_type.as.ImplicitAs.impl(%facet_value.4e7) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.3d3: %ImplicitAs.type.a2d = facet_value %VectorLike, (%ImplicitAs.impl_witness.df0) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3f2: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Slice.725, %ImplicitAs.facet.3d3) [concrete]
// CHECK:STDOUT:   %.282: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3f2, %ImplicitAs.facet.3d3 [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.type.8e9: type = fn_type @C.as_type.as.ImplicitAs.impl.Convert, @C.as_type.as.ImplicitAs.impl(%facet_value.4e7) [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.1b3: %C.as_type.as.ImplicitAs.impl.Convert.type.8e9 = struct_value () [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %C.as_type.as.ImplicitAs.impl.Convert.1b3, @C.as_type.as.ImplicitAs.impl.Convert(%facet_value.4e7) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Slice = %Core.Slice
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .UInt = %Core.UInt
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .VectorLike = %VectorLike.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %VectorLike.decl: type = class_decl @VectorLike [concrete = constants.%VectorLike] {} {}
// CHECK:STDOUT:   %Core.Slice: %Slice.type = import_ref Core//prelude/types/slice, Slice, loaded [concrete = constants.%Slice.generic]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cb7 = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.2e5 = impl_witness_table (%Core.import_ref.cb7), @const.as.DestroyImpl.impl.783 [concrete]
// CHECK:STDOUT:   %Core.import_ref.81b = import_ref Core//prelude/copy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.567 = impl_witness_table (%Core.import_ref.81b), @const.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.56a = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.56a), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.ae5: @C.as_type.as.ImplicitAs.impl.%C.as_type.as.ImplicitAs.impl.Convert.type (%C.as_type.as.ImplicitAs.impl.Convert.type.4b2) = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, loaded [symbolic = @C.as_type.as.ImplicitAs.impl.%C.as_type.as.ImplicitAs.impl.Convert (constants.%C.as_type.as.ImplicitAs.impl.Convert.f66)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.38d = impl_witness_table (%Core.import_ref.ae5), @C.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.04a3: %Destroy.type = import_ref Core//prelude/types/cpp/slice, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.06d)]
// CHECK:STDOUT:   %Core.import_ref.e1a = import_ref Core//prelude/types/cpp/slice, inst{{[0-9A-F]+}} [indirect], unloaded
// CHECK:STDOUT:   %Core.import_ref.969 = import_ref Core//prelude/types/cpp/slice, inst{{[0-9A-F]+}} [indirect], unloaded
// CHECK:STDOUT:   %Core.import_ref.f3d: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has.type (%ptr.as.OptionalStorage.impl.Has.type.a44) = import_ref Core//prelude/types/cpp/slice, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has (constants.%ptr.as.OptionalStorage.impl.Has.203)]
// CHECK:STDOUT:   %Core.import_ref.9de: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get.type (%ptr.as.OptionalStorage.impl.Get.type.42a) = import_ref Core//prelude/types/cpp/slice, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get (constants.%ptr.as.OptionalStorage.impl.Get.2b0)]
// CHECK:STDOUT:   %Core.import_ref.008 = import_ref Core//prelude/types/cpp/slice, inst{{[0-9A-F]+}} [indirect], unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.e91 = impl_witness_table (%Core.import_ref.04a3, %Core.import_ref.e1a, %Core.import_ref.969, %Core.import_ref.f3d, %Core.import_ref.9de, %Core.import_ref.008), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f1: type = import_ref Core//prelude/types/cpp/slice, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.CppDataPointer.impl.%T (constants.%T.67d)]
// CHECK:STDOUT:   %Core.import_ref.da3: @Optional.as.CppDataPointer.impl.%Optional.as.CppDataPointer.impl.Raw.type (%Optional.as.CppDataPointer.impl.Raw.type.821) = import_ref Core//prelude/types/cpp/slice, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.CppDataPointer.impl.%Optional.as.CppDataPointer.impl.Raw (constants.%Optional.as.CppDataPointer.impl.Raw.129)]
// CHECK:STDOUT:   %CppDataPointer.impl_witness_table.269 = impl_witness_table (%Core.import_ref.6f1, %Core.import_ref.da3), @Optional.as.CppDataPointer.impl [concrete]
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.UInt: %UInt.type = import_ref Core//prelude/types/uint, UInt, loaded [concrete = constants.%UInt.generic]
// CHECK:STDOUT:   %Core.import_ref.d0db: @T.as_type.as.CppSizeToI64.impl.%T.as_type.as.CppSizeToI64.impl.Op.type (%T.as_type.as.CppSizeToI64.impl.Op.type.acb) = import_ref Core//prelude/types/cpp/slice, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.CppSizeToI64.impl.%T.as_type.as.CppSizeToI64.impl.Op (constants.%T.as_type.as.CppSizeToI64.impl.Op.c1b)]
// CHECK:STDOUT:   %CppSizeToI64.impl_witness_table = impl_witness_table (%Core.import_ref.d0db), @T.as_type.as.CppSizeToI64.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.2343: @UInt.as.ImplicitAs.impl.985.%UInt.as.ImplicitAs.impl.Convert.type (%UInt.as.ImplicitAs.impl.Convert.type.ea2) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.ImplicitAs.impl.985.%UInt.as.ImplicitAs.impl.Convert (constants.%UInt.as.ImplicitAs.impl.Convert.3f4)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.b67 = impl_witness_table (%Core.import_ref.2343), @UInt.as.ImplicitAs.impl.985 [concrete]
// CHECK:STDOUT:   %Core.import_ref.03d: @UInt.as.FromUInt.impl.%UInt.as.FromUInt.impl.Convert.type (%UInt.as.FromUInt.impl.Convert.type.16c) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.FromUInt.impl.%UInt.as.FromUInt.impl.Convert (constants.%UInt.as.FromUInt.impl.Convert.6f9)]
// CHECK:STDOUT:   %FromUInt.impl_witness_table.e2b = impl_witness_table (%Core.import_ref.03d), @UInt.as.FromUInt.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.47b: Core.IntLiteral = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.AnyUInt.impl.%N (constants.%N.fe9)]
// CHECK:STDOUT:   %Core.import_ref.11d: @UInt.as.AnyUInt.impl.%UInt.as.AnyUInt.impl.AsUInt.type (%UInt.as.AnyUInt.impl.AsUInt.type.19e) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.AnyUInt.impl.%UInt.as.AnyUInt.impl.AsUInt (constants.%UInt.as.AnyUInt.impl.AsUInt.6ea)]
// CHECK:STDOUT:   %AnyUInt.impl_witness_table = impl_witness_table (%Core.import_ref.47b, %Core.import_ref.11d), @UInt.as.AnyUInt.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %View.decl: %View.type = fn_decl @View [concrete = constants.%View] {
// CHECK:STDOUT:     %v.param_patt: %pattern_type.62c = value_param_pattern [concrete = constants.%v.param_patt]
// CHECK:STDOUT:     %v.patt: %pattern_type.62c = wrapper_binding_pattern v, %v.param_patt [concrete = constants.%v.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.56d = out_param_pattern [concrete = constants.%return.param_patt.ee5]
// CHECK:STDOUT:     %return.patt: %pattern_type.56d = return_slot_pattern %return.param_patt, %Slice [concrete = constants.%return.patt.c9f]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Slice.ref: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %const: type = const_type %i32 [concrete = constants.%const.003]
// CHECK:STDOUT:     %facet_value.loc19: %facet_type.130 = facet_value %const, (constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.a35, constants.%Copy.impl_witness.745) [concrete = constants.%facet_value.e21]
// CHECK:STDOUT:     %.loc19_51.2: %facet_type.130 = converted %const, %facet_value.loc19 [concrete = constants.%facet_value.e21]
// CHECK:STDOUT:     %Slice: type = class_type @Slice, @Slice(constants.%facet_value.e21) [concrete = constants.%Slice.725]
// CHECK:STDOUT:     %.loc19_51.3: Core.Form = init_form %Slice [concrete = constants.%.68d]
// CHECK:STDOUT:     %v.param: %VectorLike = value_param call_param0
// CHECK:STDOUT:     %.loc19_15: type = splice_block %VectorLike.ref [concrete = constants.%VectorLike] {
// CHECK:STDOUT:       %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %VectorLike.ref: type = name_ref VectorLike, imports.%VectorLike.decl [concrete = constants.%VectorLike]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %v: %VectorLike = wrapper_binding v, %v.param
// CHECK:STDOUT:     %return.param: ref %Slice.725 = out_param call_param1
// CHECK:STDOUT:     %return: ref %Slice.725 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_51.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_51.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_51.3(%self.param: ref %const.003) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @View(%v.param: %VectorLike) -> out %return.param: %Slice.725 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %v.ref: %VectorLike = name_ref v, %v
// CHECK:STDOUT:   %impl.elem0: %.282 = impl_witness_access constants.%ImplicitAs.impl_witness.df0, element0 [concrete = constants.%C.as_type.as.ImplicitAs.impl.Convert.1b3]
// CHECK:STDOUT:   %bound_method.loc20_11.1: <bound method> = bound_method %v.ref, %impl.elem0
// CHECK:STDOUT:   %facet_value.loc20_11.1: %CppContiguous_where.type.a2c = facet_value constants.%VectorLike, (constants.%custom_witness.b80ef6.8, constants.%DestroyImpl.impl_witness.d34, constants.%CppSizeToI64.impl_witness.3ae, constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.a35, constants.%Copy.impl_witness.745, constants.%custom_witness.b80ef6.9, constants.%DestroyImpl.impl_witness.7b6, constants.%CppDataPointer.impl_witness.cc1, constants.%custom_witness.8b1) [concrete = constants.%facet_value.4e7]
// CHECK:STDOUT:   %.loc20_11.1: %CppContiguous_where.type.a2c = converted constants.%VectorLike, %facet_value.loc20_11.1 [concrete = constants.%facet_value.4e7]
// CHECK:STDOUT:   %facet_value.loc20_11.2: %CppContiguous_where.type.a2c = facet_value constants.%VectorLike, (constants.%custom_witness.b80ef6.8, constants.%DestroyImpl.impl_witness.d34, constants.%CppSizeToI64.impl_witness.3ae, constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.a35, constants.%Copy.impl_witness.745, constants.%custom_witness.b80ef6.9, constants.%DestroyImpl.impl_witness.7b6, constants.%CppDataPointer.impl_witness.cc1, constants.%custom_witness.8b1) [concrete = constants.%facet_value.4e7]
// CHECK:STDOUT:   %.loc20_11.2: %CppContiguous_where.type.a2c = converted constants.%VectorLike, %facet_value.loc20_11.2 [concrete = constants.%facet_value.4e7]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @C.as_type.as.ImplicitAs.impl.Convert(constants.%facet_value.4e7) [concrete = constants.%C.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc20_11.2: <bound method> = bound_method %v.ref, %specific_fn
// CHECK:STDOUT:   %.loc19_51.1: ref %Slice.725 = splice_block %return.param {}
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.call: init %Slice.725 to %.loc19_51.1 = call %bound_method.loc20_11.2(%v.ref)
// CHECK:STDOUT:   %.loc20_11.3: init %Slice.725 = converted %v.ref, %C.as_type.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   return %.loc20_11.3 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_11.1(%self.param: ref %u64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_11.2(%self.param: ref %u64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_11.3(%self.param: ref %Optional.1e4) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- nonnull_data.carbon = $nonnull_data
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %NonNullLike: type = class_type @NonNullLike [concrete]
// CHECK:STDOUT:   %pattern_type.c6d: type = pattern_type %NonNullLike [concrete]
// CHECK:STDOUT:   %v.param_patt: %pattern_type.c6d = value_param_pattern [concrete]
// CHECK:STDOUT:   %v.patt: %pattern_type.c6d = wrapper_binding_pattern v, %v.param_patt [concrete]
// CHECK:STDOUT:   %Slice.type: type = parameterized_class_name_type @Slice [concrete]
// CHECK:STDOUT:   %Slice.generic: %Slice.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %const.003: type = const_type %i32 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %TrivialDestroy.type: type = facet_type <@TrivialDestroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_59.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_59.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %custom_witness.447: <witness> = custom_witness (), @TrivialDestroyImpl [concrete]
// CHECK:STDOUT:   %TrivialDestroy.facet: %TrivialDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc, %custom_witness.447) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.a35: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.2e5, @const.as.DestroyImpl.impl.783(%TrivialDestroy.facet) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.745: <witness> = impl_witness imports.%Copy.impl_witness_table.567, @const.as.Copy.impl(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %facet_value.e21: %facet_type.130 = facet_value %const.003, (%custom_witness.b80ef6.3, %DestroyImpl.impl_witness.a35, %Copy.impl_witness.745) [concrete]
// CHECK:STDOUT:   %Slice.725: type = class_type @Slice, @Slice(%facet_value.e21) [concrete]
// CHECK:STDOUT:   %.68d: Core.Form = init_form %Slice.725 [concrete]
// CHECK:STDOUT:   %pattern_type.56d: type = pattern_type %Slice.725 [concrete]
// CHECK:STDOUT:   %return.param_patt.ee5: %pattern_type.56d = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c9f: %pattern_type.56d = return_slot_pattern %return.param_patt.ee5, %Slice.725 [concrete]
// CHECK:STDOUT:   %ViewNonNull.type: type = fn_type @ViewNonNull [concrete]
// CHECK:STDOUT:   %ViewNonNull: %ViewNonNull.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.75b: type = ptr_type %const.003 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.a2d: type = facet_type <@ImplicitAs, @ImplicitAs(%Slice.725)> [concrete]
// CHECK:STDOUT:   %From.fe9: Core.IntLiteral = symbolic_binding From, 0 [symbolic]
// CHECK:STDOUT:   %CppContiguous.type: type = facet_type <@CppContiguous> [concrete]
// CHECK:STDOUT:   %.Self.503: %CppContiguous.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %CppContiguousRange.lookup_impl_witness.83f: <witness> = lookup_impl_witness %.Self.503, @CppContiguousRange [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.bbc: type = impl_witness_access %CppContiguousRange.lookup_impl_witness.83f, element0 [symbolic_self]
// CHECK:STDOUT:   %CppDataPointer.lookup_impl_witness.371: <witness> = lookup_impl_witness %impl.elem0.bbc, @CppDataPointer [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.dbe: type = impl_witness_access %CppDataPointer.lookup_impl_witness.371, element0 [symbolic_self]
// CHECK:STDOUT:   %CppContiguous_where.type.a2c: type = facet_type <@CppContiguous where %impl.elem0.dbe impls @Copy and %impl.elem0.dbe impls @Destroy> [concrete]
// CHECK:STDOUT:   %C: %CppContiguous_where.type.a2c = symbolic_binding C, 0 [symbolic]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.type.4b2: type = fn_type @C.as_type.as.ImplicitAs.impl.Convert, @C.as_type.as.ImplicitAs.impl(%C) [symbolic]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.f66: %C.as_type.as.ImplicitAs.impl.Convert.type.4b2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ptr.as.CppDataPointer.impl.Raw.type.cdf: type = fn_type @ptr.as.CppDataPointer.impl.Raw, @ptr.as.CppDataPointer.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.CppDataPointer.impl.Raw.b54: %ptr.as.CppDataPointer.impl.Raw.type.cdf = struct_value () [symbolic]
// CHECK:STDOUT:   %UInt.type: type = parameterized_class_name_type @UInt [concrete]
// CHECK:STDOUT:   %UInt.generic: %UInt.type = struct_value () [concrete]
// CHECK:STDOUT:   %u64: type = class_type @UInt, @UInt(%int_64) [concrete]
// CHECK:STDOUT:   %u64.builtin: type = int_type unsigned, %int_64 [concrete]
// CHECK:STDOUT:   %NonNullLike.Data.type: type = fn_type @NonNullLike.Data [concrete]
// CHECK:STDOUT:   %NonNullLike.Data: %NonNullLike.Data.type = struct_value () [concrete]
// CHECK:STDOUT:   %NonNullLike.Size.type: type = fn_type @NonNullLike.Size [concrete]
// CHECK:STDOUT:   %NonNullLike.Size: %NonNullLike.Size.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.91c: <witness> = custom_witness (%ptr.75b, %u64, %NonNullLike.Data, %NonNullLike.Size), @CppContiguousRange [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc11_11.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.5: %SubobjectDestroy.WithSelf.Op.type.6870fd.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b18: %SubobjectDestroy.type = facet_value %u64, (%custom_witness.b80ef6.5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d34: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b18) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.11d: type = facet_type <@ImplicitAs, @ImplicitAs(%u64)> [concrete]
// CHECK:STDOUT:   %T.a59: %ImplicitAs.type.11d = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.CppSizeToI64.impl.Op.type.acb: type = fn_type @T.as_type.as.CppSizeToI64.impl.Op, @T.as_type.as.CppSizeToI64.impl(%T.a59) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.CppSizeToI64.impl.Op.c1b: %T.as_type.as.CppSizeToI64.impl.Op.type.acb = struct_value () [symbolic]
// CHECK:STDOUT:   %UInt.f423d4.2: type = class_type @UInt, @UInt(%To.fe9) [symbolic]
// CHECK:STDOUT:   %UInt.f423d4.3: type = class_type @UInt, @UInt(%From.fe9) [symbolic]
// CHECK:STDOUT:   %FromUInt.type.c48: type = facet_type <@FromUInt, @FromUInt(%UInt.f423d4.3)> [symbolic]
// CHECK:STDOUT:   %To.f72: %FromUInt.type.c48 = symbolic_binding To, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.ImplicitAs.impl.Convert.type.ea2: type = fn_type @UInt.as.ImplicitAs.impl.Convert.2, @UInt.as.ImplicitAs.impl.985(%From.fe9, %To.f72) [symbolic]
// CHECK:STDOUT:   %UInt.as.ImplicitAs.impl.Convert.3f4: %UInt.as.ImplicitAs.impl.Convert.type.ea2 = struct_value () [symbolic]
// CHECK:STDOUT:   %FromUInt.type.547: type = facet_type <@FromUInt, @FromUInt(%u64)> [concrete]
// CHECK:STDOUT:   %facet_type.5fa: type = facet_type <@IntFitsIn, @IntFitsIn(%UInt.f423d4.2) & @AnyUInt> [symbolic]
// CHECK:STDOUT:   %From.ceb: %facet_type.5fa = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.FromUInt.impl.Convert.type.16c: type = fn_type @UInt.as.FromUInt.impl.Convert, @UInt.as.FromUInt.impl(%To.fe9, %From.ceb) [symbolic]
// CHECK:STDOUT:   %UInt.as.FromUInt.impl.Convert.6f9: %UInt.as.FromUInt.impl.Convert.type.16c = struct_value () [symbolic]
// CHECK:STDOUT:   %UInt.as.AnyUInt.impl.AsUInt.type.19e: type = fn_type @UInt.as.AnyUInt.impl.AsUInt, @UInt.as.AnyUInt.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %UInt.as.AnyUInt.impl.AsUInt.6ea: %UInt.as.AnyUInt.impl.AsUInt.type.19e = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.a75: type = facet_type <@IntFitsIn, @IntFitsIn(%u64) & @AnyUInt> [concrete]
// CHECK:STDOUT:   %custom_witness.f22: <witness> = custom_witness (), @IntFitsIn, @IntFitsIn(%u64) [concrete]
// CHECK:STDOUT:   %AnyUInt.impl_witness.934: <witness> = impl_witness imports.%AnyUInt.impl_witness_table, @UInt.as.AnyUInt.impl(%int_64) [concrete]
// CHECK:STDOUT:   %facet_value.7d4: %facet_type.a75 = facet_value %u64, (%custom_witness.f22, %AnyUInt.impl_witness.934) [concrete]
// CHECK:STDOUT:   %FromUInt.impl_witness.f88: <witness> = impl_witness imports.%FromUInt.impl_witness_table.e2b, @UInt.as.FromUInt.impl(%int_64, %facet_value.7d4) [concrete]
// CHECK:STDOUT:   %FromUInt.facet: %FromUInt.type.547 = facet_value %u64, (%FromUInt.impl_witness.f88) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.1f8: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.b67, @UInt.as.ImplicitAs.impl.985(%int_64, %FromUInt.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.02f: %ImplicitAs.type.11d = facet_value %u64, (%ImplicitAs.impl_witness.1f8) [concrete]
// CHECK:STDOUT:   %CppSizeToI64.impl_witness.3ae: <witness> = impl_witness imports.%CppSizeToI64.impl_witness_table, @T.as_type.as.CppSizeToI64.impl(%ImplicitAs.facet.02f) [concrete]
// CHECK:STDOUT:   %CppDataPointer.impl_witness.11c: <witness> = impl_witness imports.%CppDataPointer.impl_witness_table.4c5, @ptr.as.CppDataPointer.impl(%const.003) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc11_11.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.9ba: %SubobjectDestroy.type = facet_value %ptr.75b, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.372: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.9ba) [concrete]
// CHECK:STDOUT:   %facet_value.964: %CppContiguous_where.type.a2c = facet_value %NonNullLike, (%custom_witness.b80ef6.5, %DestroyImpl.impl_witness.d34, %CppSizeToI64.impl_witness.3ae, %custom_witness.b80ef6.3, %DestroyImpl.impl_witness.a35, %Copy.impl_witness.745, %custom_witness.b80ef6.6, %DestroyImpl.impl_witness.372, %CppDataPointer.impl_witness.11c, %custom_witness.91c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.731: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.38d, @C.as_type.as.ImplicitAs.impl(%facet_value.964) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.aab: %ImplicitAs.type.a2d = facet_value %NonNullLike, (%ImplicitAs.impl_witness.731) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6f4: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Slice.725, %ImplicitAs.facet.aab) [concrete]
// CHECK:STDOUT:   %.ec0: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6f4, %ImplicitAs.facet.aab [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.type.5a0: type = fn_type @C.as_type.as.ImplicitAs.impl.Convert, @C.as_type.as.ImplicitAs.impl(%facet_value.964) [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.776: %C.as_type.as.ImplicitAs.impl.Convert.type.5a0 = struct_value () [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %C.as_type.as.ImplicitAs.impl.Convert.776, @C.as_type.as.ImplicitAs.impl.Convert(%facet_value.964) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Slice = %Core.Slice
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .UInt = %Core.UInt
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .NonNullLike = %NonNullLike.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %NonNullLike.decl: type = class_decl @NonNullLike [concrete = constants.%NonNullLike] {} {}
// CHECK:STDOUT:   %Core.Slice: %Slice.type = import_ref Core//prelude/types/slice, Slice, loaded [concrete = constants.%Slice.generic]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cb7 = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.2e5 = impl_witness_table (%Core.import_ref.cb7), @const.as.DestroyImpl.impl.783 [concrete]
// CHECK:STDOUT:   %Core.import_ref.81b = import_ref Core//prelude/copy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.567 = impl_witness_table (%Core.import_ref.81b), @const.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.56a = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.56a), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.ae5: @C.as_type.as.ImplicitAs.impl.%C.as_type.as.ImplicitAs.impl.Convert.type (%C.as_type.as.ImplicitAs.impl.Convert.type.4b2) = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, loaded [symbolic = @C.as_type.as.ImplicitAs.impl.%C.as_type.as.ImplicitAs.impl.Convert (constants.%C.as_type.as.ImplicitAs.impl.Convert.f66)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.38d = impl_witness_table (%Core.import_ref.ae5), @C.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f1: type = import_ref Core//prelude/types/cpp/slice, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.CppDataPointer.impl.%T (constants.%T.67d)]
// CHECK:STDOUT:   %Core.import_ref.938: @ptr.as.CppDataPointer.impl.%ptr.as.CppDataPointer.impl.Raw.type (%ptr.as.CppDataPointer.impl.Raw.type.cdf) = import_ref Core//prelude/types/cpp/slice, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.CppDataPointer.impl.%ptr.as.CppDataPointer.impl.Raw (constants.%ptr.as.CppDataPointer.impl.Raw.b54)]
// CHECK:STDOUT:   %CppDataPointer.impl_witness_table.4c5 = impl_witness_table (%Core.import_ref.6f1, %Core.import_ref.938), @ptr.as.CppDataPointer.impl [concrete]
// CHECK:STDOUT:   %Core.UInt: %UInt.type = import_ref Core//prelude/types/uint, UInt, loaded [concrete = constants.%UInt.generic]
// CHECK:STDOUT:   %Core.import_ref.d0db: @T.as_type.as.CppSizeToI64.impl.%T.as_type.as.CppSizeToI64.impl.Op.type (%T.as_type.as.CppSizeToI64.impl.Op.type.acb) = import_ref Core//prelude/types/cpp/slice, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.CppSizeToI64.impl.%T.as_type.as.CppSizeToI64.impl.Op (constants.%T.as_type.as.CppSizeToI64.impl.Op.c1b)]
// CHECK:STDOUT:   %CppSizeToI64.impl_witness_table = impl_witness_table (%Core.import_ref.d0db), @T.as_type.as.CppSizeToI64.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.2343: @UInt.as.ImplicitAs.impl.985.%UInt.as.ImplicitAs.impl.Convert.type (%UInt.as.ImplicitAs.impl.Convert.type.ea2) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.ImplicitAs.impl.985.%UInt.as.ImplicitAs.impl.Convert (constants.%UInt.as.ImplicitAs.impl.Convert.3f4)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.b67 = impl_witness_table (%Core.import_ref.2343), @UInt.as.ImplicitAs.impl.985 [concrete]
// CHECK:STDOUT:   %Core.import_ref.03d: @UInt.as.FromUInt.impl.%UInt.as.FromUInt.impl.Convert.type (%UInt.as.FromUInt.impl.Convert.type.16c) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.FromUInt.impl.%UInt.as.FromUInt.impl.Convert (constants.%UInt.as.FromUInt.impl.Convert.6f9)]
// CHECK:STDOUT:   %FromUInt.impl_witness_table.e2b = impl_witness_table (%Core.import_ref.03d), @UInt.as.FromUInt.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.47b: Core.IntLiteral = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.AnyUInt.impl.%N (constants.%N.fe9)]
// CHECK:STDOUT:   %Core.import_ref.11d: @UInt.as.AnyUInt.impl.%UInt.as.AnyUInt.impl.AsUInt.type (%UInt.as.AnyUInt.impl.AsUInt.type.19e) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.AnyUInt.impl.%UInt.as.AnyUInt.impl.AsUInt (constants.%UInt.as.AnyUInt.impl.AsUInt.6ea)]
// CHECK:STDOUT:   %AnyUInt.impl_witness_table = impl_witness_table (%Core.import_ref.47b, %Core.import_ref.11d), @UInt.as.AnyUInt.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %ViewNonNull.decl: %ViewNonNull.type = fn_decl @ViewNonNull [concrete = constants.%ViewNonNull] {
// CHECK:STDOUT:     %v.param_patt: %pattern_type.c6d = value_param_pattern [concrete = constants.%v.param_patt]
// CHECK:STDOUT:     %v.patt: %pattern_type.c6d = wrapper_binding_pattern v, %v.param_patt [concrete = constants.%v.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.56d = out_param_pattern [concrete = constants.%return.param_patt.ee5]
// CHECK:STDOUT:     %return.patt: %pattern_type.56d = return_slot_pattern %return.param_patt, %Slice [concrete = constants.%return.patt.c9f]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Slice.ref: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %const: type = const_type %i32 [concrete = constants.%const.003]
// CHECK:STDOUT:     %facet_value.loc10: %facet_type.130 = facet_value %const, (constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.a35, constants.%Copy.impl_witness.745) [concrete = constants.%facet_value.e21]
// CHECK:STDOUT:     %.loc10_59.2: %facet_type.130 = converted %const, %facet_value.loc10 [concrete = constants.%facet_value.e21]
// CHECK:STDOUT:     %Slice: type = class_type @Slice, @Slice(constants.%facet_value.e21) [concrete = constants.%Slice.725]
// CHECK:STDOUT:     %.loc10_59.3: Core.Form = init_form %Slice [concrete = constants.%.68d]
// CHECK:STDOUT:     %v.param: %NonNullLike = value_param call_param0
// CHECK:STDOUT:     %.loc10_22: type = splice_block %NonNullLike.ref [concrete = constants.%NonNullLike] {
// CHECK:STDOUT:       %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %NonNullLike.ref: type = name_ref NonNullLike, imports.%NonNullLike.decl [concrete = constants.%NonNullLike]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %v: %NonNullLike = wrapper_binding v, %v.param
// CHECK:STDOUT:     %return.param: ref %Slice.725 = out_param call_param1
// CHECK:STDOUT:     %return: ref %Slice.725 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_59.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_59.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_59.3(%self.param: ref %const.003) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @ViewNonNull(%v.param: %NonNullLike) -> out %return.param: %Slice.725 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %v.ref: %NonNullLike = name_ref v, %v
// CHECK:STDOUT:   %impl.elem0: %.ec0 = impl_witness_access constants.%ImplicitAs.impl_witness.731, element0 [concrete = constants.%C.as_type.as.ImplicitAs.impl.Convert.776]
// CHECK:STDOUT:   %bound_method.loc11_11.1: <bound method> = bound_method %v.ref, %impl.elem0
// CHECK:STDOUT:   %facet_value.loc11_11.1: %CppContiguous_where.type.a2c = facet_value constants.%NonNullLike, (constants.%custom_witness.b80ef6.5, constants.%DestroyImpl.impl_witness.d34, constants.%CppSizeToI64.impl_witness.3ae, constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.a35, constants.%Copy.impl_witness.745, constants.%custom_witness.b80ef6.6, constants.%DestroyImpl.impl_witness.372, constants.%CppDataPointer.impl_witness.11c, constants.%custom_witness.91c) [concrete = constants.%facet_value.964]
// CHECK:STDOUT:   %.loc11_11.1: %CppContiguous_where.type.a2c = converted constants.%NonNullLike, %facet_value.loc11_11.1 [concrete = constants.%facet_value.964]
// CHECK:STDOUT:   %facet_value.loc11_11.2: %CppContiguous_where.type.a2c = facet_value constants.%NonNullLike, (constants.%custom_witness.b80ef6.5, constants.%DestroyImpl.impl_witness.d34, constants.%CppSizeToI64.impl_witness.3ae, constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.a35, constants.%Copy.impl_witness.745, constants.%custom_witness.b80ef6.6, constants.%DestroyImpl.impl_witness.372, constants.%CppDataPointer.impl_witness.11c, constants.%custom_witness.91c) [concrete = constants.%facet_value.964]
// CHECK:STDOUT:   %.loc11_11.2: %CppContiguous_where.type.a2c = converted constants.%NonNullLike, %facet_value.loc11_11.2 [concrete = constants.%facet_value.964]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @C.as_type.as.ImplicitAs.impl.Convert(constants.%facet_value.964) [concrete = constants.%C.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_11.2: <bound method> = bound_method %v.ref, %specific_fn
// CHECK:STDOUT:   %.loc10_59.1: ref %Slice.725 = splice_block %return.param {}
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.call: init %Slice.725 to %.loc10_59.1 = call %bound_method.loc11_11.2(%v.ref)
// CHECK:STDOUT:   %.loc11_11.3: init %Slice.725 = converted %v.ref, %C.as_type.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   return %.loc11_11.3 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_11.1(%self.param: ref %u64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_11.2(%self.param: ref %u64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_11.3(%self.param: ref %ptr.75b) = "no_op";
// CHECK:STDOUT:
