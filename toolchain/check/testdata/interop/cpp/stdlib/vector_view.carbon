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
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.846: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.495: %T.as_type.as.DestroyImpl.impl.Op.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %TrivialDestroy.type: type = facet_type <@TrivialDestroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_51.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f89: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_51.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %custom_witness.447: <witness> = custom_witness (), @TrivialDestroyImpl [concrete]
// CHECK:STDOUT:   %TrivialDestroy.facet: %TrivialDestroy.type = facet_value %i32, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.f89, %custom_witness.447) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.3df: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.95a, @const.as.DestroyImpl.impl.d4c(%TrivialDestroy.facet) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.879: <witness> = impl_witness imports.%Copy.impl_witness_table.936, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.ef2: %Copy.type = facet_value %i32, (%Copy.impl_witness.879) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.362: <witness> = impl_witness imports.%Copy.impl_witness_table.88e, @const.as.Copy.impl(%Copy.facet.ef2) [concrete]
// CHECK:STDOUT:   %facet_value.c50: %facet_type.130 = facet_value %const.003, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.3df, %Copy.impl_witness.362) [concrete]
// CHECK:STDOUT:   %Slice.f5d: type = class_type @Slice, @Slice(%facet_value.c50) [concrete]
// CHECK:STDOUT:   %.2ce: Core.Form = init_form %Slice.f5d [concrete]
// CHECK:STDOUT:   %pattern_type.fbd: type = pattern_type %Slice.f5d [concrete]
// CHECK:STDOUT:   %return.param_patt.f65: %pattern_type.fbd = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.45e: %pattern_type.fbd = return_slot_pattern %return.param_patt.f65, %Slice.f5d [concrete]
// CHECK:STDOUT:   %View.type: type = fn_type @View [concrete]
// CHECK:STDOUT:   %View: %View.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.75b: type = ptr_type %const.003 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.e24: type = facet_type <@ImplicitAs, @ImplicitAs(%Slice.f5d)> [concrete]
// CHECK:STDOUT:   %From.fe9: Core.IntLiteral = symbolic_binding From, 0 [symbolic]
// CHECK:STDOUT:   %CppContiguous.type: type = facet_type <@CppContiguous> [concrete]
// CHECK:STDOUT:   %.Self.503: %CppContiguous.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %CppContiguousRange.lookup_impl_witness.83f: <witness> = lookup_impl_witness %.Self.503, @CppContiguousRange [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.bbc: type = impl_witness_access %CppContiguousRange.lookup_impl_witness.83f, element0 [symbolic_self]
// CHECK:STDOUT:   %CppDataPointer.lookup_impl_witness.371: <witness> = lookup_impl_witness %impl.elem0.bbc, @CppDataPointer [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.dbe: type = impl_witness_access %CppDataPointer.lookup_impl_witness.371, element0 [symbolic_self]
// CHECK:STDOUT:   %CppContiguous_where.type.a2c: type = facet_type <@CppContiguous where %impl.elem0.dbe impls @Copy and %impl.elem0.dbe impls @Destroy> [concrete]
// CHECK:STDOUT:   %C: %CppContiguous_where.type.a2c = symbolic_binding C, 0 [symbolic]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.type.ca9: type = fn_type @C.as_type.as.ImplicitAs.impl.Convert, @C.as_type.as.ImplicitAs.impl(%C) [symbolic]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.ac2: %C.as_type.as.ImplicitAs.impl.Convert.type.ca9 = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.18b: <witness> = lookup_impl_witness %ptr.e8f, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.61e: <witness> = lookup_impl_witness %ptr.e8f, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.f86: %Destroy.type = facet_value %ptr.e8f, (%SubobjectDestroy.lookup_impl_witness.61e, %DestroyImpl.lookup_impl_witness.18b) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.3ba: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.f86) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.type.105: type = fn_type @ptr.as.OptionalStorage.impl.Get, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.582: %ptr.as.OptionalStorage.impl.Get.type.105 = struct_value () [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.type.8ee: type = fn_type @ptr.as.OptionalStorage.impl.Has, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.440: %ptr.as.OptionalStorage.impl.Has.type.8ee = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.43d: <witness> = lookup_impl_witness %MaybeUnformed.3ba, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.4d5: <witness> = lookup_impl_witness %MaybeUnformed.3ba, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.06d: %Destroy.type = facet_value %MaybeUnformed.3ba, (%SubobjectDestroy.lookup_impl_witness.4d5, %DestroyImpl.lookup_impl_witness.43d) [symbolic]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.CppDataPointer.impl.Raw.type.c47: type = fn_type @Optional.as.CppDataPointer.impl.Raw, @Optional.as.CppDataPointer.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %Optional.as.CppDataPointer.impl.Raw.50d: %Optional.as.CppDataPointer.impl.Raw.type.c47 = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.eda: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.224, @ptr.as.OptionalStorage.impl(%const.003) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.fd7: %OptionalStorage.type = facet_value %ptr.75b, (%OptionalStorage.impl_witness.eda) [concrete]
// CHECK:STDOUT:   %Optional.22f: type = class_type @Optional, @Optional(%OptionalStorage.facet.fd7) [concrete]
// CHECK:STDOUT:   %UInt.type: type = parameterized_class_name_type @UInt [concrete]
// CHECK:STDOUT:   %UInt.generic: %UInt.type = struct_value () [concrete]
// CHECK:STDOUT:   %u64: type = class_type @UInt, @UInt(%int_64) [concrete]
// CHECK:STDOUT:   %u64.builtin: type = int_type unsigned, %int_64 [concrete]
// CHECK:STDOUT:   %VectorLike.Data.type: type = fn_type @VectorLike.Data [concrete]
// CHECK:STDOUT:   %VectorLike.Data: %VectorLike.Data.type = struct_value () [concrete]
// CHECK:STDOUT:   %VectorLike.Size.type: type = fn_type @VectorLike.Size [concrete]
// CHECK:STDOUT:   %VectorLike.Size: %VectorLike.Size.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.15d: <witness> = custom_witness (%Optional.22f, %u64, %VectorLike.Data, %VectorLike.Size), @CppContiguousRange [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc20_11.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d8b: %SubobjectDestroy.type = facet_value %u64, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1b1: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d8b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.11d: type = facet_type <@ImplicitAs, @ImplicitAs(%u64)> [concrete]
// CHECK:STDOUT:   %T.a59: %ImplicitAs.type.11d = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.CppSizeToI64.impl.Op.type.bea: type = fn_type @T.as_type.as.CppSizeToI64.impl.Op, @T.as_type.as.CppSizeToI64.impl(%T.a59) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.CppSizeToI64.impl.Op.e36: %T.as_type.as.CppSizeToI64.impl.Op.type.bea = struct_value () [symbolic]
// CHECK:STDOUT:   %UInt.f423d4.2: type = class_type @UInt, @UInt(%To.fe9) [symbolic]
// CHECK:STDOUT:   %UInt.f423d4.3: type = class_type @UInt, @UInt(%From.fe9) [symbolic]
// CHECK:STDOUT:   %FromUInt.type.93d: type = facet_type <@FromUInt, @FromUInt(%UInt.f423d4.3)> [symbolic]
// CHECK:STDOUT:   %To.f0e: %FromUInt.type.93d = symbolic_binding To, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.ImplicitAs.impl.Convert.type.4af: type = fn_type @UInt.as.ImplicitAs.impl.Convert.2, @UInt.as.ImplicitAs.impl.8b6(%From.fe9, %To.f0e) [symbolic]
// CHECK:STDOUT:   %UInt.as.ImplicitAs.impl.Convert.c6b: %UInt.as.ImplicitAs.impl.Convert.type.4af = struct_value () [symbolic]
// CHECK:STDOUT:   %FromUInt.type.737: type = facet_type <@FromUInt, @FromUInt(%u64)> [concrete]
// CHECK:STDOUT:   %facet_type.af1: type = facet_type <@IntFitsIn, @IntFitsIn(%UInt.f423d4.2) & @AnyUInt> [symbolic]
// CHECK:STDOUT:   %From.5c6: %facet_type.af1 = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.FromUInt.impl.Convert.type.b06: type = fn_type @UInt.as.FromUInt.impl.Convert, @UInt.as.FromUInt.impl(%To.fe9, %From.5c6) [symbolic]
// CHECK:STDOUT:   %UInt.as.FromUInt.impl.Convert.adc: %UInt.as.FromUInt.impl.Convert.type.b06 = struct_value () [symbolic]
// CHECK:STDOUT:   %UInt.as.AnyUInt.impl.AsUInt.type.a14: type = fn_type @UInt.as.AnyUInt.impl.AsUInt, @UInt.as.AnyUInt.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %UInt.as.AnyUInt.impl.AsUInt.408: %UInt.as.AnyUInt.impl.AsUInt.type.a14 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.cd5: type = facet_type <@IntFitsIn, @IntFitsIn(%u64) & @AnyUInt> [concrete]
// CHECK:STDOUT:   %custom_witness.f22: <witness> = custom_witness (), @IntFitsIn, @IntFitsIn(%u64) [concrete]
// CHECK:STDOUT:   %AnyUInt.impl_witness.f3b: <witness> = impl_witness imports.%AnyUInt.impl_witness_table, @UInt.as.AnyUInt.impl(%int_64) [concrete]
// CHECK:STDOUT:   %facet_value.17b: %facet_type.cd5 = facet_value %u64, (%custom_witness.f22, %AnyUInt.impl_witness.f3b) [concrete]
// CHECK:STDOUT:   %FromUInt.impl_witness.9c8: <witness> = impl_witness imports.%FromUInt.impl_witness_table.4e9, @UInt.as.FromUInt.impl(%int_64, %facet_value.17b) [concrete]
// CHECK:STDOUT:   %FromUInt.facet: %FromUInt.type.737 = facet_value %u64, (%FromUInt.impl_witness.9c8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.a12: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.42a, @UInt.as.ImplicitAs.impl.8b6(%int_64, %FromUInt.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.7fd: %ImplicitAs.type.11d = facet_value %u64, (%ImplicitAs.impl_witness.a12) [concrete]
// CHECK:STDOUT:   %CppSizeToI64.impl_witness.259: <witness> = impl_witness imports.%CppSizeToI64.impl_witness_table, @T.as_type.as.CppSizeToI64.impl(%ImplicitAs.facet.7fd) [concrete]
// CHECK:STDOUT:   %CppDataPointer.impl_witness.73c: <witness> = impl_witness imports.%CppDataPointer.impl_witness_table.2e3, @Optional.as.CppDataPointer.impl(%const.003) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc20_11.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.8da: %SubobjectDestroy.type = facet_value %Optional.22f, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6aa: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.8da) [concrete]
// CHECK:STDOUT:   %facet_value.3eb: %CppContiguous_where.type.a2c = facet_value %VectorLike, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.1b1, %CppSizeToI64.impl_witness.259, %custom_witness.d60edf.3, %DestroyImpl.impl_witness.3df, %Copy.impl_witness.362, %custom_witness.d60edf.9, %DestroyImpl.impl_witness.6aa, %CppDataPointer.impl_witness.73c, %custom_witness.15d) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.992: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.76b, @C.as_type.as.ImplicitAs.impl(%facet_value.3eb) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.9a2: %ImplicitAs.type.e24 = facet_value %VectorLike, (%ImplicitAs.impl_witness.992) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.8de: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Slice.f5d, %ImplicitAs.facet.9a2) [concrete]
// CHECK:STDOUT:   %.d4f: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.8de, %ImplicitAs.facet.9a2 [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.type.9ae: type = fn_type @C.as_type.as.ImplicitAs.impl.Convert, @C.as_type.as.ImplicitAs.impl(%facet_value.3eb) [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.72a: %C.as_type.as.ImplicitAs.impl.Convert.type.9ae = struct_value () [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %C.as_type.as.ImplicitAs.impl.Convert.72a, @C.as_type.as.ImplicitAs.impl.Convert(%facet_value.3eb) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.543: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.846) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.495)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.c18 = impl_witness_table (%Core.import_ref.543), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.8f1 = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.95a = impl_witness_table (%Core.import_ref.8f1), @const.as.DestroyImpl.impl.d4c [concrete]
// CHECK:STDOUT:   %Core.import_ref.325 = import_ref Core//prelude/copy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.88e = impl_witness_table (%Core.import_ref.325), @const.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.19b = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.936 = impl_witness_table (%Core.import_ref.19b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.06c: @C.as_type.as.ImplicitAs.impl.%C.as_type.as.ImplicitAs.impl.Convert.type (%C.as_type.as.ImplicitAs.impl.Convert.type.ca9) = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, loaded [symbolic = @C.as_type.as.ImplicitAs.impl.%C.as_type.as.ImplicitAs.impl.Convert (constants.%C.as_type.as.ImplicitAs.impl.Convert.ac2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.76b = impl_witness_table (%Core.import_ref.06c), @C.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.04a3: %Destroy.type = import_ref Core//prelude/types/cpp/slice, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.06d)]
// CHECK:STDOUT:   %Core.import_ref.f13 = import_ref Core//prelude/types/cpp/slice, inst{{[0-9A-F]+}} [indirect], unloaded
// CHECK:STDOUT:   %Core.import_ref.ef7 = import_ref Core//prelude/types/cpp/slice, inst{{[0-9A-F]+}} [indirect], unloaded
// CHECK:STDOUT:   %Core.import_ref.622: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has.type (%ptr.as.OptionalStorage.impl.Has.type.8ee) = import_ref Core//prelude/types/cpp/slice, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has (constants.%ptr.as.OptionalStorage.impl.Has.440)]
// CHECK:STDOUT:   %Core.import_ref.bec: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get.type (%ptr.as.OptionalStorage.impl.Get.type.105) = import_ref Core//prelude/types/cpp/slice, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get (constants.%ptr.as.OptionalStorage.impl.Get.582)]
// CHECK:STDOUT:   %Core.import_ref.e24 = import_ref Core//prelude/types/cpp/slice, inst{{[0-9A-F]+}} [indirect], unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.224 = impl_witness_table (%Core.import_ref.04a3, %Core.import_ref.f13, %Core.import_ref.ef7, %Core.import_ref.622, %Core.import_ref.bec, %Core.import_ref.e24), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f1: type = import_ref Core//prelude/types/cpp/slice, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.CppDataPointer.impl.%T (constants.%T.67d)]
// CHECK:STDOUT:   %Core.import_ref.cd4: @Optional.as.CppDataPointer.impl.%Optional.as.CppDataPointer.impl.Raw.type (%Optional.as.CppDataPointer.impl.Raw.type.c47) = import_ref Core//prelude/types/cpp/slice, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.CppDataPointer.impl.%Optional.as.CppDataPointer.impl.Raw (constants.%Optional.as.CppDataPointer.impl.Raw.50d)]
// CHECK:STDOUT:   %CppDataPointer.impl_witness_table.2e3 = impl_witness_table (%Core.import_ref.6f1, %Core.import_ref.cd4), @Optional.as.CppDataPointer.impl [concrete]
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.UInt: %UInt.type = import_ref Core//prelude/types/uint, UInt, loaded [concrete = constants.%UInt.generic]
// CHECK:STDOUT:   %Core.import_ref.3ea: @T.as_type.as.CppSizeToI64.impl.%T.as_type.as.CppSizeToI64.impl.Op.type (%T.as_type.as.CppSizeToI64.impl.Op.type.bea) = import_ref Core//prelude/types/cpp/slice, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.CppSizeToI64.impl.%T.as_type.as.CppSizeToI64.impl.Op (constants.%T.as_type.as.CppSizeToI64.impl.Op.e36)]
// CHECK:STDOUT:   %CppSizeToI64.impl_witness_table = impl_witness_table (%Core.import_ref.3ea), @T.as_type.as.CppSizeToI64.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.2bb: @UInt.as.ImplicitAs.impl.8b6.%UInt.as.ImplicitAs.impl.Convert.type (%UInt.as.ImplicitAs.impl.Convert.type.4af) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.ImplicitAs.impl.8b6.%UInt.as.ImplicitAs.impl.Convert (constants.%UInt.as.ImplicitAs.impl.Convert.c6b)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.42a = impl_witness_table (%Core.import_ref.2bb), @UInt.as.ImplicitAs.impl.8b6 [concrete]
// CHECK:STDOUT:   %Core.import_ref.e8e: @UInt.as.FromUInt.impl.%UInt.as.FromUInt.impl.Convert.type (%UInt.as.FromUInt.impl.Convert.type.b06) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.FromUInt.impl.%UInt.as.FromUInt.impl.Convert (constants.%UInt.as.FromUInt.impl.Convert.adc)]
// CHECK:STDOUT:   %FromUInt.impl_witness_table.4e9 = impl_witness_table (%Core.import_ref.e8e), @UInt.as.FromUInt.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.47b: Core.IntLiteral = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.AnyUInt.impl.%N (constants.%N.fe9)]
// CHECK:STDOUT:   %Core.import_ref.571e: @UInt.as.AnyUInt.impl.%UInt.as.AnyUInt.impl.AsUInt.type (%UInt.as.AnyUInt.impl.AsUInt.type.a14) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.AnyUInt.impl.%UInt.as.AnyUInt.impl.AsUInt (constants.%UInt.as.AnyUInt.impl.AsUInt.408)]
// CHECK:STDOUT:   %AnyUInt.impl_witness_table = impl_witness_table (%Core.import_ref.47b, %Core.import_ref.571e), @UInt.as.AnyUInt.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %View.decl: %View.type = fn_decl @View [concrete = constants.%View] {
// CHECK:STDOUT:     %v.param_patt: %pattern_type.62c = value_param_pattern [concrete = constants.%v.param_patt]
// CHECK:STDOUT:     %v.patt: %pattern_type.62c = wrapper_binding_pattern v, %v.param_patt [concrete = constants.%v.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.fbd = out_param_pattern [concrete = constants.%return.param_patt.f65]
// CHECK:STDOUT:     %return.patt: %pattern_type.fbd = return_slot_pattern %return.param_patt, %Slice [concrete = constants.%return.patt.45e]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Slice.ref: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %const: type = const_type %i32 [concrete = constants.%const.003]
// CHECK:STDOUT:     %facet_value: %facet_type.130 = facet_value %const, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.3df, constants.%Copy.impl_witness.362) [concrete = constants.%facet_value.c50]
// CHECK:STDOUT:     %.loc19_51.2: %facet_type.130 = converted %const, %facet_value [concrete = constants.%facet_value.c50]
// CHECK:STDOUT:     %Slice: type = class_type @Slice, @Slice(constants.%facet_value.c50) [concrete = constants.%Slice.f5d]
// CHECK:STDOUT:     %.loc19_51.3: Core.Form = init_form %Slice [concrete = constants.%.2ce]
// CHECK:STDOUT:     %v.param: %VectorLike = value_param call_param0
// CHECK:STDOUT:     %.loc19_15: type = splice_block %VectorLike.ref [concrete = constants.%VectorLike] {
// CHECK:STDOUT:       %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %VectorLike.ref: type = name_ref VectorLike, imports.%VectorLike.decl [concrete = constants.%VectorLike]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %v: %VectorLike = wrapper_binding v, %v.param
// CHECK:STDOUT:     %return.param: ref %Slice.f5d = out_param call_param1
// CHECK:STDOUT:     %return: ref %Slice.f5d = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_51.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_51.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_51.3(%self.param: ref %const.003) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @View(%v.param: %VectorLike) -> out %return.param: %Slice.f5d {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %v.ref: %VectorLike = name_ref v, %v
// CHECK:STDOUT:   %impl.elem0: %.d4f = impl_witness_access constants.%ImplicitAs.impl_witness.992, element0 [concrete = constants.%C.as_type.as.ImplicitAs.impl.Convert.72a]
// CHECK:STDOUT:   %bound_method.loc20_11.1: <bound method> = bound_method %v.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @C.as_type.as.ImplicitAs.impl.Convert(constants.%facet_value.3eb) [concrete = constants.%C.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc20_11.2: <bound method> = bound_method %v.ref, %specific_fn
// CHECK:STDOUT:   %.loc19_51.1: ref %Slice.f5d = splice_block %return.param {}
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.call: init %Slice.f5d to %.loc19_51.1 = call %bound_method.loc20_11.2(%v.ref)
// CHECK:STDOUT:   %.loc20: init %Slice.f5d = converted %v.ref, %C.as_type.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   return %.loc20 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_11.1(%self.param: ref %u64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_11.2(%self.param: ref %u64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_11.3(%self.param: ref %Optional.22f) = "no_op";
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
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.846: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.495: %T.as_type.as.DestroyImpl.impl.Op.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %TrivialDestroy.type: type = facet_type <@TrivialDestroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_59.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f89: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_59.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %custom_witness.447: <witness> = custom_witness (), @TrivialDestroyImpl [concrete]
// CHECK:STDOUT:   %TrivialDestroy.facet: %TrivialDestroy.type = facet_value %i32, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.f89, %custom_witness.447) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.3df: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.95a, @const.as.DestroyImpl.impl.d4c(%TrivialDestroy.facet) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.879: <witness> = impl_witness imports.%Copy.impl_witness_table.936, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.ef2: %Copy.type = facet_value %i32, (%Copy.impl_witness.879) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.362: <witness> = impl_witness imports.%Copy.impl_witness_table.88e, @const.as.Copy.impl(%Copy.facet.ef2) [concrete]
// CHECK:STDOUT:   %facet_value.c50: %facet_type.130 = facet_value %const.003, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.3df, %Copy.impl_witness.362) [concrete]
// CHECK:STDOUT:   %Slice.f5d: type = class_type @Slice, @Slice(%facet_value.c50) [concrete]
// CHECK:STDOUT:   %.2ce: Core.Form = init_form %Slice.f5d [concrete]
// CHECK:STDOUT:   %pattern_type.fbd: type = pattern_type %Slice.f5d [concrete]
// CHECK:STDOUT:   %return.param_patt.f65: %pattern_type.fbd = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.45e: %pattern_type.fbd = return_slot_pattern %return.param_patt.f65, %Slice.f5d [concrete]
// CHECK:STDOUT:   %ViewNonNull.type: type = fn_type @ViewNonNull [concrete]
// CHECK:STDOUT:   %ViewNonNull: %ViewNonNull.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.75b: type = ptr_type %const.003 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.e24: type = facet_type <@ImplicitAs, @ImplicitAs(%Slice.f5d)> [concrete]
// CHECK:STDOUT:   %From.fe9: Core.IntLiteral = symbolic_binding From, 0 [symbolic]
// CHECK:STDOUT:   %CppContiguous.type: type = facet_type <@CppContiguous> [concrete]
// CHECK:STDOUT:   %.Self.503: %CppContiguous.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %CppContiguousRange.lookup_impl_witness.83f: <witness> = lookup_impl_witness %.Self.503, @CppContiguousRange [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.bbc: type = impl_witness_access %CppContiguousRange.lookup_impl_witness.83f, element0 [symbolic_self]
// CHECK:STDOUT:   %CppDataPointer.lookup_impl_witness.371: <witness> = lookup_impl_witness %impl.elem0.bbc, @CppDataPointer [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.dbe: type = impl_witness_access %CppDataPointer.lookup_impl_witness.371, element0 [symbolic_self]
// CHECK:STDOUT:   %CppContiguous_where.type.a2c: type = facet_type <@CppContiguous where %impl.elem0.dbe impls @Copy and %impl.elem0.dbe impls @Destroy> [concrete]
// CHECK:STDOUT:   %C: %CppContiguous_where.type.a2c = symbolic_binding C, 0 [symbolic]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.type.ca9: type = fn_type @C.as_type.as.ImplicitAs.impl.Convert, @C.as_type.as.ImplicitAs.impl(%C) [symbolic]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.ac2: %C.as_type.as.ImplicitAs.impl.Convert.type.ca9 = struct_value () [symbolic]
// CHECK:STDOUT:   %ptr.as.CppDataPointer.impl.Raw.type.699: type = fn_type @ptr.as.CppDataPointer.impl.Raw, @ptr.as.CppDataPointer.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.CppDataPointer.impl.Raw.a29: %ptr.as.CppDataPointer.impl.Raw.type.699 = struct_value () [symbolic]
// CHECK:STDOUT:   %UInt.type: type = parameterized_class_name_type @UInt [concrete]
// CHECK:STDOUT:   %UInt.generic: %UInt.type = struct_value () [concrete]
// CHECK:STDOUT:   %u64: type = class_type @UInt, @UInt(%int_64) [concrete]
// CHECK:STDOUT:   %u64.builtin: type = int_type unsigned, %int_64 [concrete]
// CHECK:STDOUT:   %NonNullLike.Data.type: type = fn_type @NonNullLike.Data [concrete]
// CHECK:STDOUT:   %NonNullLike.Data: %NonNullLike.Data.type = struct_value () [concrete]
// CHECK:STDOUT:   %NonNullLike.Size.type: type = fn_type @NonNullLike.Size [concrete]
// CHECK:STDOUT:   %NonNullLike.Size: %NonNullLike.Size.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.45e: <witness> = custom_witness (%ptr.75b, %u64, %NonNullLike.Data, %NonNullLike.Size), @CppContiguousRange [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc11_11.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.5: %SubobjectDestroy.WithSelf.Op.type.2cb159.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d8b: %SubobjectDestroy.type = facet_value %u64, (%custom_witness.d60edf.5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1b1: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d8b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.11d: type = facet_type <@ImplicitAs, @ImplicitAs(%u64)> [concrete]
// CHECK:STDOUT:   %T.a59: %ImplicitAs.type.11d = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.CppSizeToI64.impl.Op.type.bea: type = fn_type @T.as_type.as.CppSizeToI64.impl.Op, @T.as_type.as.CppSizeToI64.impl(%T.a59) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.CppSizeToI64.impl.Op.e36: %T.as_type.as.CppSizeToI64.impl.Op.type.bea = struct_value () [symbolic]
// CHECK:STDOUT:   %UInt.f423d4.2: type = class_type @UInt, @UInt(%To.fe9) [symbolic]
// CHECK:STDOUT:   %UInt.f423d4.3: type = class_type @UInt, @UInt(%From.fe9) [symbolic]
// CHECK:STDOUT:   %FromUInt.type.93d: type = facet_type <@FromUInt, @FromUInt(%UInt.f423d4.3)> [symbolic]
// CHECK:STDOUT:   %To.f0e: %FromUInt.type.93d = symbolic_binding To, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.ImplicitAs.impl.Convert.type.4af: type = fn_type @UInt.as.ImplicitAs.impl.Convert.2, @UInt.as.ImplicitAs.impl.8b6(%From.fe9, %To.f0e) [symbolic]
// CHECK:STDOUT:   %UInt.as.ImplicitAs.impl.Convert.c6b: %UInt.as.ImplicitAs.impl.Convert.type.4af = struct_value () [symbolic]
// CHECK:STDOUT:   %FromUInt.type.737: type = facet_type <@FromUInt, @FromUInt(%u64)> [concrete]
// CHECK:STDOUT:   %facet_type.af1: type = facet_type <@IntFitsIn, @IntFitsIn(%UInt.f423d4.2) & @AnyUInt> [symbolic]
// CHECK:STDOUT:   %From.5c6: %facet_type.af1 = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.FromUInt.impl.Convert.type.b06: type = fn_type @UInt.as.FromUInt.impl.Convert, @UInt.as.FromUInt.impl(%To.fe9, %From.5c6) [symbolic]
// CHECK:STDOUT:   %UInt.as.FromUInt.impl.Convert.adc: %UInt.as.FromUInt.impl.Convert.type.b06 = struct_value () [symbolic]
// CHECK:STDOUT:   %UInt.as.AnyUInt.impl.AsUInt.type.a14: type = fn_type @UInt.as.AnyUInt.impl.AsUInt, @UInt.as.AnyUInt.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %UInt.as.AnyUInt.impl.AsUInt.408: %UInt.as.AnyUInt.impl.AsUInt.type.a14 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.cd5: type = facet_type <@IntFitsIn, @IntFitsIn(%u64) & @AnyUInt> [concrete]
// CHECK:STDOUT:   %custom_witness.f22: <witness> = custom_witness (), @IntFitsIn, @IntFitsIn(%u64) [concrete]
// CHECK:STDOUT:   %AnyUInt.impl_witness.f3b: <witness> = impl_witness imports.%AnyUInt.impl_witness_table, @UInt.as.AnyUInt.impl(%int_64) [concrete]
// CHECK:STDOUT:   %facet_value.17b: %facet_type.cd5 = facet_value %u64, (%custom_witness.f22, %AnyUInt.impl_witness.f3b) [concrete]
// CHECK:STDOUT:   %FromUInt.impl_witness.9c8: <witness> = impl_witness imports.%FromUInt.impl_witness_table.4e9, @UInt.as.FromUInt.impl(%int_64, %facet_value.17b) [concrete]
// CHECK:STDOUT:   %FromUInt.facet: %FromUInt.type.737 = facet_value %u64, (%FromUInt.impl_witness.9c8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.a12: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.42a, @UInt.as.ImplicitAs.impl.8b6(%int_64, %FromUInt.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.7fd: %ImplicitAs.type.11d = facet_value %u64, (%ImplicitAs.impl_witness.a12) [concrete]
// CHECK:STDOUT:   %CppSizeToI64.impl_witness.259: <witness> = impl_witness imports.%CppSizeToI64.impl_witness_table, @T.as_type.as.CppSizeToI64.impl(%ImplicitAs.facet.7fd) [concrete]
// CHECK:STDOUT:   %CppDataPointer.impl_witness.d12: <witness> = impl_witness imports.%CppDataPointer.impl_witness_table.51c, @ptr.as.CppDataPointer.impl(%const.003) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc11_11.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.6: %SubobjectDestroy.WithSelf.Op.type.2cb159.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.09b: %SubobjectDestroy.type = facet_value %ptr.75b, (%custom_witness.d60edf.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ddb: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.09b) [concrete]
// CHECK:STDOUT:   %facet_value.629: %CppContiguous_where.type.a2c = facet_value %NonNullLike, (%custom_witness.d60edf.5, %DestroyImpl.impl_witness.1b1, %CppSizeToI64.impl_witness.259, %custom_witness.d60edf.3, %DestroyImpl.impl_witness.3df, %Copy.impl_witness.362, %custom_witness.d60edf.6, %DestroyImpl.impl_witness.ddb, %CppDataPointer.impl_witness.d12, %custom_witness.45e) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.087: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.76b, @C.as_type.as.ImplicitAs.impl(%facet_value.629) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.7c8: %ImplicitAs.type.e24 = facet_value %NonNullLike, (%ImplicitAs.impl_witness.087) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.8ec: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Slice.f5d, %ImplicitAs.facet.7c8) [concrete]
// CHECK:STDOUT:   %.e4c: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.8ec, %ImplicitAs.facet.7c8 [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.type.029: type = fn_type @C.as_type.as.ImplicitAs.impl.Convert, @C.as_type.as.ImplicitAs.impl(%facet_value.629) [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.d51: %C.as_type.as.ImplicitAs.impl.Convert.type.029 = struct_value () [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %C.as_type.as.ImplicitAs.impl.Convert.d51, @C.as_type.as.ImplicitAs.impl.Convert(%facet_value.629) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.543: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.846) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.495)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.c18 = impl_witness_table (%Core.import_ref.543), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.8f1 = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.95a = impl_witness_table (%Core.import_ref.8f1), @const.as.DestroyImpl.impl.d4c [concrete]
// CHECK:STDOUT:   %Core.import_ref.325 = import_ref Core//prelude/copy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.88e = impl_witness_table (%Core.import_ref.325), @const.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.19b = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.936 = impl_witness_table (%Core.import_ref.19b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.06c: @C.as_type.as.ImplicitAs.impl.%C.as_type.as.ImplicitAs.impl.Convert.type (%C.as_type.as.ImplicitAs.impl.Convert.type.ca9) = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, loaded [symbolic = @C.as_type.as.ImplicitAs.impl.%C.as_type.as.ImplicitAs.impl.Convert (constants.%C.as_type.as.ImplicitAs.impl.Convert.ac2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.76b = impl_witness_table (%Core.import_ref.06c), @C.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f1: type = import_ref Core//prelude/types/cpp/slice, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.CppDataPointer.impl.%T (constants.%T.67d)]
// CHECK:STDOUT:   %Core.import_ref.abf: @ptr.as.CppDataPointer.impl.%ptr.as.CppDataPointer.impl.Raw.type (%ptr.as.CppDataPointer.impl.Raw.type.699) = import_ref Core//prelude/types/cpp/slice, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.CppDataPointer.impl.%ptr.as.CppDataPointer.impl.Raw (constants.%ptr.as.CppDataPointer.impl.Raw.a29)]
// CHECK:STDOUT:   %CppDataPointer.impl_witness_table.51c = impl_witness_table (%Core.import_ref.6f1, %Core.import_ref.abf), @ptr.as.CppDataPointer.impl [concrete]
// CHECK:STDOUT:   %Core.UInt: %UInt.type = import_ref Core//prelude/types/uint, UInt, loaded [concrete = constants.%UInt.generic]
// CHECK:STDOUT:   %Core.import_ref.3ea: @T.as_type.as.CppSizeToI64.impl.%T.as_type.as.CppSizeToI64.impl.Op.type (%T.as_type.as.CppSizeToI64.impl.Op.type.bea) = import_ref Core//prelude/types/cpp/slice, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.CppSizeToI64.impl.%T.as_type.as.CppSizeToI64.impl.Op (constants.%T.as_type.as.CppSizeToI64.impl.Op.e36)]
// CHECK:STDOUT:   %CppSizeToI64.impl_witness_table = impl_witness_table (%Core.import_ref.3ea), @T.as_type.as.CppSizeToI64.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.2bb: @UInt.as.ImplicitAs.impl.8b6.%UInt.as.ImplicitAs.impl.Convert.type (%UInt.as.ImplicitAs.impl.Convert.type.4af) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.ImplicitAs.impl.8b6.%UInt.as.ImplicitAs.impl.Convert (constants.%UInt.as.ImplicitAs.impl.Convert.c6b)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.42a = impl_witness_table (%Core.import_ref.2bb), @UInt.as.ImplicitAs.impl.8b6 [concrete]
// CHECK:STDOUT:   %Core.import_ref.e8e: @UInt.as.FromUInt.impl.%UInt.as.FromUInt.impl.Convert.type (%UInt.as.FromUInt.impl.Convert.type.b06) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.FromUInt.impl.%UInt.as.FromUInt.impl.Convert (constants.%UInt.as.FromUInt.impl.Convert.adc)]
// CHECK:STDOUT:   %FromUInt.impl_witness_table.4e9 = impl_witness_table (%Core.import_ref.e8e), @UInt.as.FromUInt.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.47b: Core.IntLiteral = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.AnyUInt.impl.%N (constants.%N.fe9)]
// CHECK:STDOUT:   %Core.import_ref.571e: @UInt.as.AnyUInt.impl.%UInt.as.AnyUInt.impl.AsUInt.type (%UInt.as.AnyUInt.impl.AsUInt.type.a14) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.AnyUInt.impl.%UInt.as.AnyUInt.impl.AsUInt (constants.%UInt.as.AnyUInt.impl.AsUInt.408)]
// CHECK:STDOUT:   %AnyUInt.impl_witness_table = impl_witness_table (%Core.import_ref.47b, %Core.import_ref.571e), @UInt.as.AnyUInt.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %ViewNonNull.decl: %ViewNonNull.type = fn_decl @ViewNonNull [concrete = constants.%ViewNonNull] {
// CHECK:STDOUT:     %v.param_patt: %pattern_type.c6d = value_param_pattern [concrete = constants.%v.param_patt]
// CHECK:STDOUT:     %v.patt: %pattern_type.c6d = wrapper_binding_pattern v, %v.param_patt [concrete = constants.%v.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.fbd = out_param_pattern [concrete = constants.%return.param_patt.f65]
// CHECK:STDOUT:     %return.patt: %pattern_type.fbd = return_slot_pattern %return.param_patt, %Slice [concrete = constants.%return.patt.45e]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Slice.ref: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %const: type = const_type %i32 [concrete = constants.%const.003]
// CHECK:STDOUT:     %facet_value: %facet_type.130 = facet_value %const, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.3df, constants.%Copy.impl_witness.362) [concrete = constants.%facet_value.c50]
// CHECK:STDOUT:     %.loc10_59.2: %facet_type.130 = converted %const, %facet_value [concrete = constants.%facet_value.c50]
// CHECK:STDOUT:     %Slice: type = class_type @Slice, @Slice(constants.%facet_value.c50) [concrete = constants.%Slice.f5d]
// CHECK:STDOUT:     %.loc10_59.3: Core.Form = init_form %Slice [concrete = constants.%.2ce]
// CHECK:STDOUT:     %v.param: %NonNullLike = value_param call_param0
// CHECK:STDOUT:     %.loc10_22: type = splice_block %NonNullLike.ref [concrete = constants.%NonNullLike] {
// CHECK:STDOUT:       %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %NonNullLike.ref: type = name_ref NonNullLike, imports.%NonNullLike.decl [concrete = constants.%NonNullLike]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %v: %NonNullLike = wrapper_binding v, %v.param
// CHECK:STDOUT:     %return.param: ref %Slice.f5d = out_param call_param1
// CHECK:STDOUT:     %return: ref %Slice.f5d = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_59.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_59.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_59.3(%self.param: ref %const.003) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @ViewNonNull(%v.param: %NonNullLike) -> out %return.param: %Slice.f5d {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %v.ref: %NonNullLike = name_ref v, %v
// CHECK:STDOUT:   %impl.elem0: %.e4c = impl_witness_access constants.%ImplicitAs.impl_witness.087, element0 [concrete = constants.%C.as_type.as.ImplicitAs.impl.Convert.d51]
// CHECK:STDOUT:   %bound_method.loc11_11.1: <bound method> = bound_method %v.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @C.as_type.as.ImplicitAs.impl.Convert(constants.%facet_value.629) [concrete = constants.%C.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_11.2: <bound method> = bound_method %v.ref, %specific_fn
// CHECK:STDOUT:   %.loc10_59.1: ref %Slice.f5d = splice_block %return.param {}
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.call: init %Slice.f5d to %.loc10_59.1 = call %bound_method.loc11_11.2(%v.ref)
// CHECK:STDOUT:   %.loc11: init %Slice.f5d = converted %v.ref, %C.as_type.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   return %.loc11 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_11.1(%self.param: ref %u64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_11.2(%self.param: ref %u64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_11.3(%self.param: ref %ptr.75b) = "no_op";
// CHECK:STDOUT:
