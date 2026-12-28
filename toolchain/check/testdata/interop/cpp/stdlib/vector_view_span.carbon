// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/stdlib/vector_view_span.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/stdlib/vector_view_span.carbon

// Fork (SL-2 round 4, fork/slices/plan.md §4.B; D-SL-9): the owning -> view
// conversion when the TU ALSO declares `std::span` -- the hosted conformance
// shape (cpp_span_view.carbon includes `<span>` and `<vector>`), which
// vector_view.carbon's header does not reach. With `std::span` in the TU,
// `MapToCppType(Core.Slice(const i32))` is `std::span<const int>`, so the
// `ImplicitAs` lookup first asks Clang for a C++ conversion
// (operators.cpp `LookupCppConversion`), and Clang's initialization sequence
// selects `span`'s RANGE CONSTRUCTOR for a `VecLike<int>` source. That
// constructor belongs to a class the importer maps to a Carbon type -- the
// specialization's `ClangDecl` inst is the `Core.Slice(const i32)`
// `ClassType`, not a `ClassDecl` -- and importing it was the round-4 ICE
// (`Casting inst {kind: ClassType ...} to wrong kind ClassDecl`, import.cpp
// `GetFunctionName`). `LookupCppConversion` now declines constructors of
// classes whose registered inst is not a `ClassDecl`, and the conversion
// falls through to the prelude's blanket impl over the synthesized
// `CppContiguousRange` witness, exactly as without `<span>`. The container is
// a class TEMPLATE specialization (the real `std::vector<int>` shape), named
// through a header alias (the class/import/template.carbon `using Ai32 =
// A<int>` spelling), so the witness is built over a specialization. The mock
// `span` is span.carbon's (D-SL-14) plus the range constructor, with the REAL
// header's parameter, a forwarding reference `R&&` (round 5): a parameter
// binding `v` is a Carbon value, invented as a C++ PRVALUE (type_mapping.cpp
// `InventPrimitiveClangArg`), which the round-4 mock's `R&` could not bind,
// so the lookup declined before the constructor was ever selected and the
// gate went unexercised. `--target` pins `unsigned long` to `u64`. The first
// three splits are positives; the fourth pins the constructor of a `span`
// that imports as an ordinary CLASS (round 5).

// --- span_vec_like.h

namespace std {
  using size_t = __SIZE_TYPE__;

  inline namespace __1 {
    inline constexpr size_t dynamic_extent = static_cast<size_t>(-1);

    template <typename T, size_t Extent = dynamic_extent>
    class span {
     public:
      span() = default;
      template <typename U>
      span(const span<U, Extent>& other)
          : data_(other.data()), size_(other.size()) {}
      // The real one's range constructor: a forwarding reference, so it binds
      // a prvalue (a Carbon value, the parameter splits) and an lvalue (a
      // Carbon `var`, the conformance program) alike; `explicit(Extent !=
      // dynamic_extent)` there, so implicit here. What Clang selects for a
      // container source.
      template <typename R>
      span(R&& r) : data_(r.data()), size_(r.size()) {}
      // CHECK:STDERR:        ╷ ╭── included from: view.carbon [InCppInclude]
      // CHECK:STDERR:        ├─┤ ./span_vec_like.h:[[@LINE+44]]:8
      // CHECK:STDERR: ->     │       T* data() const { return data_; }
      // CHECK:STDERR:        ·        ╻╷
      // CHECK:STDERR:        ·        ┗━━━┫ warning: pointer is missing a nullability type specifier (_Nonnull,
      // CHECK:STDERR:        ·        ││  ┃          _Nullable, or _Null_unspecified)
      // CHECK:STDERR:        ·        ││  ┃          [CppInteropParseWarning]
      // CHECK:STDERR:        ·        ╰─────┤ insert '_Nullable' if the pointer may be null
      // CHECK:STDERR:        ·        ││    │ [CppInteropParseNote]
      // CHECK:STDERR:        ·        ╰───────┤ insert '_Nonnull' if the pointer should never be null
      // CHECK:STDERR:        ·         │      │ [CppInteropParseNote]
      // CHECK:STDERR:        ·         ╰────────┤ insert ` _Nullable` here [CppInteropFixItInsertion]
      // CHECK:STDERR:        ·         ╰──────────┤ insert ` _Nonnull` here [CppInteropFixItInsertion]
      // CHECK:STDERR:        ╰────
      // CHECK:STDERR:
      // CHECK:STDERR:        ╷ ╭── included from: var_source.carbon [InCppInclude]
      // CHECK:STDERR:        ├─┤ ./span_vec_like.h:[[@LINE+29]]:8
      // CHECK:STDERR: ->     │       T* data() const { return data_; }
      // CHECK:STDERR:        ·        ╻╷
      // CHECK:STDERR:        ·        ┗━━━┫ warning: pointer is missing a nullability type specifier (_Nonnull,
      // CHECK:STDERR:        ·        ││  ┃          _Nullable, or _Null_unspecified)
      // CHECK:STDERR:        ·        ││  ┃          [CppInteropParseWarning]
      // CHECK:STDERR:        ·        ╰─────┤ insert '_Nullable' if the pointer may be null
      // CHECK:STDERR:        ·        ││    │ [CppInteropParseNote]
      // CHECK:STDERR:        ·        ╰───────┤ insert '_Nonnull' if the pointer should never be null
      // CHECK:STDERR:        ·         │      │ [CppInteropParseNote]
      // CHECK:STDERR:        ·         ╰────────┤ insert ` _Nullable` here [CppInteropFixItInsertion]
      // CHECK:STDERR:        ·         ╰──────────┤ insert ` _Nonnull` here [CppInteropFixItInsertion]
      // CHECK:STDERR:        ╰────
      // CHECK:STDERR:
      // CHECK:STDERR:        ╷ ╭── included from: argument.carbon [InCppInclude]
      // CHECK:STDERR:        ├─┤ ./span_vec_like.h:[[@LINE+14]]:8
      // CHECK:STDERR: ->     │       T* data() const { return data_; }
      // CHECK:STDERR:        ·        ╻╷
      // CHECK:STDERR:        ·        ┗━━━┫ warning: pointer is missing a nullability type specifier (_Nonnull,
      // CHECK:STDERR:        ·        ││  ┃          _Nullable, or _Null_unspecified)
      // CHECK:STDERR:        ·        ││  ┃          [CppInteropParseWarning]
      // CHECK:STDERR:        ·        ╰─────┤ insert '_Nullable' if the pointer may be null
      // CHECK:STDERR:        ·        ││    │ [CppInteropParseNote]
      // CHECK:STDERR:        ·        ╰───────┤ insert '_Nonnull' if the pointer should never be null
      // CHECK:STDERR:        ·         │      │ [CppInteropParseNote]
      // CHECK:STDERR:        ·         ╰────────┤ insert ` _Nullable` here [CppInteropFixItInsertion]
      // CHECK:STDERR:        ·         ╰──────────┤ insert ` _Nonnull` here [CppInteropFixItInsertion]
      // CHECK:STDERR:        ╰────
      // CHECK:STDERR:
      T* data() const { return data_; }
      size_t size() const { return size_; }

     private:
      T* data_;
      size_t size_;
    };
  }
}

template <typename T>
struct VecLike {
  const T* _Nullable data() const;
  T* _Nullable data();
  unsigned long size() const;
};
using VecLikeInt = VecLike<int>;

auto MakeVecLike() -> VecLikeInt;
auto Consume(std::span<const int> s) -> void;

// --- view.carbon

library "[[@TEST_NAME]]";

import Cpp library "span_vec_like.h";

// The source is a parameter binding: a Carbon VALUE, a C++ prvalue, bound by
// `R&&` with `R = VecLike<int>`. Without the gate the range constructor
// imports and `GetFunctionName` ICEs on the `Core.Slice(const i32)`
// `ClassType`. Predicted: the range constructor IS selected and declined; no
// `span` constructor anywhere in the dump; the blanket `ImplicitAs` witness
// over a `custom_witness (%Optional..., %u64, %VecLike.Data, %VecLike.Size),
// @CppContiguousRange` for the `VecLike<int>` specialization
// (vector_view.carbon's `view` shape, over a template specialization); `view`
// is the `Core.Slice(const i32)` specific.
//@dump-sem-ir-begin
fn View(v: Cpp.VecLikeInt) -> Core.Slice(const i32) {
  let view: Core.Slice(const i32) = v;
  return view;
}
//@dump-sem-ir-end

// --- var_source.carbon

library "[[@TEST_NAME]]";

import Cpp library "span_vec_like.h";

// The conformance program's exact category: a `var` source is a durable
// reference, a C++ LVALUE, bound by `R&&` with `R = VecLike<int>&`. Predicted:
// the same decline and the same blanket-impl witness as `view`, over
// `%v.ref`; `Cpp.MakeVecLike()` is the ordinary by-value class return.
//@dump-sem-ir-begin
fn ViewVar() {
  var v: Cpp.VecLikeInt = Cpp.MakeVecLike();
  let unused view: Core.Slice(const i32) = v;
}
//@dump-sem-ir-end

// --- argument.carbon

library "[[@TEST_NAME]]";

import Cpp library "span_vec_like.h";

// Predicted: `Consume`'s parameter imports as the `Core.Slice(const i32)`
// specific; the argument converts through the same blanket impl (the
// conformance program's `Cpp.SumSpan(v)` shape), and the call names
// `Consume__carbon_thunk` with the slice temporary's address
// (span.carbon's `pass_and_return` shape).
//@dump-sem-ir-begin
fn Pass(v: Cpp.VecLikeInt) {
  Cpp.Consume(v);
}
//@dump-sem-ir-end

// --- noncopyable_element_class_constructor.carbon

library "[[@TEST_NAME]]";

import Cpp;

// The gate keys on the IMPORTER's decision, not the `std::span` matcher's
// (round 5). A Carbon class with no `Copy` impl fails `Slice`'s `T: Copy &
// Destroy` bound, so `std::span<Carbon::NoCopy>` imports as an ordinary
// class (span.carbon's `noncopyable_element_is_a_class`, D-SL-24); its
// `ClangDecl` inst IS a `ClassDecl`, and its range constructor imports and
// is called as any converting constructor (impls/as.carbon's `s as Cpp.Dest2`
// shape). The round-4 gate, keyed on the matcher, declined it and turned this
// working conversion into `cannot implicitly convert`. Predicted: no
// diagnostic; `Cpp.NoCopySpan` is a `class_type @span`, its range constructor
// imports as a member named `span` with a `ref` parameter (`R = VecLike<
// Carbon::NoCopy>&`, passing mode by reference), and the `let` is a
// `__carbon_thunk` call with `%v.ref` and the span's address; no
// `CppContiguousRange` witness anywhere in the dump.
class NoCopy {}

inline Cpp '''
namespace std {
  using size_t = __SIZE_TYPE__;
  inline namespace __1 {
    inline constexpr size_t dynamic_extent = static_cast<size_t>(-1);
    template <typename T, size_t Extent = dynamic_extent>
    class span {
     public:
      span() = default;
      template <typename R>
      span(R&& r) : data_(r.data()), size_(r.size()) {}
      T* _Nullable data() const { return data_; }
      size_t size() const { return size_; }
     private:
      T* _Nullable data_;
      size_t size_;
    };
  }
}

template <typename T>
struct VecLike {
  const T* _Nullable data() const;
  T* _Nullable data();
  unsigned long size() const;
};

using NoCopySpan = std::span<Carbon::NoCopy>;
using NoCopyVec = VecLike<Carbon::NoCopy>;

auto MakeNoCopyVec() -> NoCopyVec;
''';

//@dump-sem-ir-begin
fn L() {
  var v: Cpp.NoCopyVec = Cpp.MakeNoCopyVec();
  let unused s: Cpp.NoCopySpan = v;
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- view.carbon = $view
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %VecLike: type = class_type @VecLike [concrete]
// CHECK:STDOUT:   %pattern_type.efe: type = pattern_type %VecLike [concrete]
// CHECK:STDOUT:   %v.param_patt: %pattern_type.efe = value_param_pattern [concrete]
// CHECK:STDOUT:   %v.patt: %pattern_type.efe = wrapper_binding_pattern v, %v.param_patt [concrete]
// CHECK:STDOUT:   %Slice.type: type = parameterized_class_name_type @Slice [concrete]
// CHECK:STDOUT:   %Slice.generic: %Slice.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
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
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_51.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f89: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_51.3 [concrete]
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
// CHECK:STDOUT:   %struct_type.ptr.size.132: type = struct_type {.ptr: %ptr.75b, .size: %i64} [concrete]
// CHECK:STDOUT:   %view.patt: %pattern_type.fbd = value_binding_pattern view [concrete]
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
// CHECK:STDOUT:   %VecLike.Data.type: type = fn_type @VecLike.Data [concrete]
// CHECK:STDOUT:   %VecLike.Data: %VecLike.Data.type = struct_value () [concrete]
// CHECK:STDOUT:   %VecLike.Size.type: type = fn_type @VecLike.Size [concrete]
// CHECK:STDOUT:   %VecLike.Size: %VecLike.Size.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.7a8: <witness> = custom_witness (%Optional.22f, %u64, %VecLike.Data, %VecLike.Size), @CppContiguousRange [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_37.2 [concrete]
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
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_37.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.8da: %SubobjectDestroy.type = facet_value %Optional.22f, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6aa: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.8da) [concrete]
// CHECK:STDOUT:   %facet_value.974: %CppContiguous_where.type.a2c = facet_value %VecLike, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.1b1, %CppSizeToI64.impl_witness.259, %custom_witness.d60edf.3, %DestroyImpl.impl_witness.3df, %Copy.impl_witness.362, %custom_witness.d60edf.9, %DestroyImpl.impl_witness.6aa, %CppDataPointer.impl_witness.73c, %custom_witness.7a8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.5dc: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.76b, @C.as_type.as.ImplicitAs.impl(%facet_value.974) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.93b: %ImplicitAs.type.e24 = facet_value %VecLike, (%ImplicitAs.impl_witness.5dc) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.91b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Slice.f5d, %ImplicitAs.facet.93b) [concrete]
// CHECK:STDOUT:   %.ecb: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.91b, %ImplicitAs.facet.93b [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.type.67b: type = fn_type @C.as_type.as.ImplicitAs.impl.Convert, @C.as_type.as.ImplicitAs.impl(%facet_value.974) [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.eb9: %C.as_type.as.ImplicitAs.impl.Convert.type.67b = struct_value () [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %C.as_type.as.ImplicitAs.impl.Convert.eb9, @C.as_type.as.ImplicitAs.impl.Convert(%facet_value.974) [concrete]
// CHECK:STDOUT:   %Slice.as.Copy.impl.Op.type.620: type = fn_type @Slice.as.Copy.impl.Op, @Slice.as.Copy.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Slice.as.Copy.impl.Op.ab5: %Slice.as.Copy.impl.Op.type.620 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.6c4: <witness> = impl_witness imports.%Copy.impl_witness_table.323, @Slice.as.Copy.impl(%facet_value.c50) [concrete]
// CHECK:STDOUT:   %Copy.facet.351: %Copy.type = facet_value %Slice.f5d, (%Copy.impl_witness.6c4) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.a04: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.351) [concrete]
// CHECK:STDOUT:   %.639: type = fn_type_with_self_type %Copy.WithSelf.Op.type.a04, %Copy.facet.351 [concrete]
// CHECK:STDOUT:   %Slice.as.Copy.impl.Op.type.f94: type = fn_type @Slice.as.Copy.impl.Op, @Slice.as.Copy.impl(%facet_value.c50) [concrete]
// CHECK:STDOUT:   %Slice.as.Copy.impl.Op.5dc: %Slice.as.Copy.impl.Op.type.f94 = struct_value () [concrete]
// CHECK:STDOUT:   %Slice.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Slice.as.Copy.impl.Op.5dc, @Slice.as.Copy.impl.Op(%facet_value.c50) [concrete]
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
// CHECK:STDOUT:     .Copy = %Core.Copy.e5d
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .VecLikeInt = %VecLike.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %VecLike.decl: type = class_decl @VecLike [concrete = constants.%VecLike] {} {}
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
// CHECK:STDOUT:   %Core.Copy.e5d: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.import_ref.2f2: @Slice.as.Copy.impl.%Slice.as.Copy.impl.Op.type (%Slice.as.Copy.impl.Op.type.620) = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, loaded [symbolic = @Slice.as.Copy.impl.%Slice.as.Copy.impl.Op (constants.%Slice.as.Copy.impl.Op.ab5)]
// CHECK:STDOUT:   %Copy.impl_witness_table.323 = impl_witness_table (%Core.import_ref.2f2), @Slice.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %View.decl: %View.type = fn_decl @View [concrete = constants.%View] {
// CHECK:STDOUT:     %v.param_patt: %pattern_type.efe = value_param_pattern [concrete = constants.%v.param_patt]
// CHECK:STDOUT:     %v.patt: %pattern_type.efe = wrapper_binding_pattern v, %v.param_patt [concrete = constants.%v.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.fbd = out_param_pattern [concrete = constants.%return.param_patt.f65]
// CHECK:STDOUT:     %return.patt: %pattern_type.fbd = return_slot_pattern %return.param_patt, %Slice.loc16 [concrete = constants.%return.patt.45e]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc16: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Slice.ref.loc16: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:     %i32.loc16: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %const.loc16: type = const_type %i32.loc16 [concrete = constants.%const.003]
// CHECK:STDOUT:     %facet_value.loc16: %facet_type.130 = facet_value %const.loc16, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.3df, constants.%Copy.impl_witness.362) [concrete = constants.%facet_value.c50]
// CHECK:STDOUT:     %.loc16_51.2: %facet_type.130 = converted %const.loc16, %facet_value.loc16 [concrete = constants.%facet_value.c50]
// CHECK:STDOUT:     %Slice.loc16: type = class_type @Slice, @Slice(constants.%facet_value.c50) [concrete = constants.%Slice.f5d]
// CHECK:STDOUT:     %.loc16_51.3: Core.Form = init_form %Slice.loc16 [concrete = constants.%.2ce]
// CHECK:STDOUT:     %v.param: %VecLike = value_param call_param0
// CHECK:STDOUT:     %.loc16_15: type = splice_block %VecLikeInt.ref [concrete = constants.%VecLike] {
// CHECK:STDOUT:       %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %VecLikeInt.ref: type = name_ref VecLikeInt, imports.%VecLike.decl [concrete = constants.%VecLike]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %v: %VecLike = wrapper_binding v, %v.param
// CHECK:STDOUT:     %return.param: ref %Slice.f5d = out_param call_param1
// CHECK:STDOUT:     %return: ref %Slice.f5d = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_51.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_51.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_51.3(%self.param: ref %const.003) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @View(%v.param: %VecLike) -> out %return.param: %Slice.f5d {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %v.ref: %VecLike = name_ref v, %v
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0.loc17: %.ecb = impl_witness_access constants.%ImplicitAs.impl_witness.5dc, element0 [concrete = constants.%C.as_type.as.ImplicitAs.impl.Convert.eb9]
// CHECK:STDOUT:   %bound_method.loc17_37.1: <bound method> = bound_method %v.ref, %impl.elem0.loc17
// CHECK:STDOUT:   %specific_fn.loc17: <specific function> = specific_function %impl.elem0.loc17, @C.as_type.as.ImplicitAs.impl.Convert(constants.%facet_value.974) [concrete = constants.%C.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc17_37.2: <bound method> = bound_method %v.ref, %specific_fn.loc17
// CHECK:STDOUT:   %.loc17_37.1: ref %Slice.f5d = temporary_storage
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.call: init %Slice.f5d to %.loc17_37.1 = call %bound_method.loc17_37.2(%v.ref)
// CHECK:STDOUT:   %.loc17_37.2: init %Slice.f5d = converted %v.ref, %C.as_type.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc17_37.3: ref %Slice.f5d = temporary %.loc17_37.1, %.loc17_37.2
// CHECK:STDOUT:   %.loc17_37.4: %Slice.f5d = acquire_value %.loc17_37.3
// CHECK:STDOUT:   %.loc17_33.1: type = splice_block %Slice.loc17 [concrete = constants.%Slice.f5d] {
// CHECK:STDOUT:     %Core.ref.loc17: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Slice.ref.loc17: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:     %i32.loc17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %const.loc17: type = const_type %i32.loc17 [concrete = constants.%const.003]
// CHECK:STDOUT:     %facet_value.loc17: %facet_type.130 = facet_value %const.loc17, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.3df, constants.%Copy.impl_witness.362) [concrete = constants.%facet_value.c50]
// CHECK:STDOUT:     %.loc17_33.2: %facet_type.130 = converted %const.loc17, %facet_value.loc17 [concrete = constants.%facet_value.c50]
// CHECK:STDOUT:     %Slice.loc17: type = class_type @Slice, @Slice(constants.%facet_value.c50) [concrete = constants.%Slice.f5d]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %view: %Slice.f5d = wrapper_binding view, %.loc17_37.4
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %view.patt: %pattern_type.fbd = value_binding_pattern view [concrete = constants.%view.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %view.ref: %Slice.f5d = name_ref view, %view
// CHECK:STDOUT:   %impl.elem0.loc18: %.639 = impl_witness_access constants.%Copy.impl_witness.6c4, element0 [concrete = constants.%Slice.as.Copy.impl.Op.5dc]
// CHECK:STDOUT:   %bound_method.loc18_10.1: <bound method> = bound_method %view.ref, %impl.elem0.loc18
// CHECK:STDOUT:   %specific_fn.loc18: <specific function> = specific_function %impl.elem0.loc18, @Slice.as.Copy.impl.Op(constants.%facet_value.c50) [concrete = constants.%Slice.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc18_10.2: <bound method> = bound_method %view.ref, %specific_fn.loc18
// CHECK:STDOUT:   %.loc16_51.1: ref %Slice.f5d = splice_block %return.param {}
// CHECK:STDOUT:   %Slice.as.Copy.impl.Op.call: init %Slice.f5d to %.loc16_51.1 = call %bound_method.loc18_10.2(%view.ref)
// CHECK:STDOUT:   return %Slice.as.Copy.impl.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_37.1(%self.param: ref %u64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_37.2(%self.param: ref %u64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_37.3(%self.param: ref %Optional.22f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_37.4(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_37.5(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_37.6(%self.param: ref %struct_type.ptr.size.132) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_37.7(%self.param: ref %Slice.f5d) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- var_source.carbon = $var_source
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %ViewVar.type: type = fn_type @ViewVar [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %ViewVar: %ViewVar.type = struct_value () [concrete]
// CHECK:STDOUT:   %VecLike: type = class_type @VecLike [concrete]
// CHECK:STDOUT:   %pattern_type.efe: type = pattern_type %VecLike [concrete]
// CHECK:STDOUT:   %v.patt: %pattern_type.efe = ref_binding_pattern v [concrete]
// CHECK:STDOUT:   %v.var_patt: %pattern_type.efe = var_pattern %v.patt [concrete]
// CHECK:STDOUT:   %MakeVecLike.cpp_overload_set.type: type = cpp_overload_set_type @MakeVecLike.cpp_overload_set [concrete]
// CHECK:STDOUT:   %MakeVecLike.cpp_overload_set.value: %MakeVecLike.cpp_overload_set.type = cpp_overload_set_value @MakeVecLike.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.47b: type = ptr_type %VecLike [concrete]
// CHECK:STDOUT:   %MakeVecLike__carbon_thunk.type: type = fn_type @MakeVecLike__carbon_thunk [concrete]
// CHECK:STDOUT:   %MakeVecLike__carbon_thunk: %MakeVecLike__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Slice.type: type = parameterized_class_name_type @Slice [concrete]
// CHECK:STDOUT:   %Slice.generic: %Slice.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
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
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_40.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f89: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_40.3 [concrete]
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
// CHECK:STDOUT:   %ptr.75b: type = ptr_type %const.003 [concrete]
// CHECK:STDOUT:   %struct_type.ptr.size.132: type = struct_type {.ptr: %ptr.75b, .size: %i64} [concrete]
// CHECK:STDOUT:   %pattern_type.fbd: type = pattern_type %Slice.f5d [concrete]
// CHECK:STDOUT:   %view.patt: %pattern_type.fbd = value_binding_pattern view [concrete]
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
// CHECK:STDOUT:   %VecLike.Data.type: type = fn_type @VecLike.Data [concrete]
// CHECK:STDOUT:   %VecLike.Data: %VecLike.Data.type = struct_value () [concrete]
// CHECK:STDOUT:   %VecLike.Size.type: type = fn_type @VecLike.Size [concrete]
// CHECK:STDOUT:   %VecLike.Size: %VecLike.Size.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.7a8: <witness> = custom_witness (%Optional.22f, %u64, %VecLike.Data, %VecLike.Size), @CppContiguousRange [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_44.2 [concrete]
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
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_44.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.8da: %SubobjectDestroy.type = facet_value %Optional.22f, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6aa: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.8da) [concrete]
// CHECK:STDOUT:   %facet_value.974: %CppContiguous_where.type.a2c = facet_value %VecLike, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.1b1, %CppSizeToI64.impl_witness.259, %custom_witness.d60edf.3, %DestroyImpl.impl_witness.3df, %Copy.impl_witness.362, %custom_witness.d60edf.9, %DestroyImpl.impl_witness.6aa, %CppDataPointer.impl_witness.73c, %custom_witness.7a8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.5dc: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.76b, @C.as_type.as.ImplicitAs.impl(%facet_value.974) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.93b: %ImplicitAs.type.e24 = facet_value %VecLike, (%ImplicitAs.impl_witness.5dc) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.91b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Slice.f5d, %ImplicitAs.facet.93b) [concrete]
// CHECK:STDOUT:   %.ecb: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.91b, %ImplicitAs.facet.93b [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.type.67b: type = fn_type @C.as_type.as.ImplicitAs.impl.Convert, @C.as_type.as.ImplicitAs.impl(%facet_value.974) [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.eb9: %C.as_type.as.ImplicitAs.impl.Convert.type.67b = struct_value () [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %C.as_type.as.ImplicitAs.impl.Convert.eb9, @C.as_type.as.ImplicitAs.impl.Convert(%facet_value.974) [concrete]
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
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .VecLikeInt = %VecLike.decl
// CHECK:STDOUT:     .MakeVecLike = %MakeVecLike.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %VecLike.decl: type = class_decl @VecLike [concrete = constants.%VecLike] {} {}
// CHECK:STDOUT:   %MakeVecLike.cpp_overload_set.value: %MakeVecLike.cpp_overload_set.type = cpp_overload_set_value @MakeVecLike.cpp_overload_set [concrete = constants.%MakeVecLike.cpp_overload_set.value]
// CHECK:STDOUT:   %MakeVecLike__carbon_thunk.decl: %MakeVecLike__carbon_thunk.type = fn_decl @MakeVecLike__carbon_thunk [concrete = constants.%MakeVecLike__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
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
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %ViewVar.decl: %ViewVar.type = fn_decl @ViewVar [concrete = constants.%ViewVar] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @ViewVar() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %v.var: ref %VecLike = var_storage %v.var_patt
// CHECK:STDOUT:   %Cpp.ref.loc12_27: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %MakeVecLike.ref: %MakeVecLike.cpp_overload_set.type = name_ref MakeVecLike, imports.%MakeVecLike.cpp_overload_set.value [concrete = constants.%MakeVecLike.cpp_overload_set.value]
// CHECK:STDOUT:   %.loc12_3: ref %VecLike = splice_block %v.var {}
// CHECK:STDOUT:   %addr: %ptr.47b = addr_of %.loc12_3
// CHECK:STDOUT:   %MakeVecLike__carbon_thunk.call: init %empty_tuple.type = call imports.%MakeVecLike__carbon_thunk.decl(%addr)
// CHECK:STDOUT:   %.loc12_43: init %VecLike to %.loc12_3 = mark_in_place_init %MakeVecLike__carbon_thunk.call
// CHECK:STDOUT:   assign %v.var, %.loc12_43
// CHECK:STDOUT:   %.loc12_13: type = splice_block %VecLikeInt.ref [concrete = constants.%VecLike] {
// CHECK:STDOUT:     %Cpp.ref.loc12_10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %VecLikeInt.ref: type = name_ref VecLikeInt, imports.%VecLike.decl [concrete = constants.%VecLike]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %v: ref %VecLike = wrapper_binding v, %v.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.efe = ref_binding_pattern v [concrete = constants.%v.patt]
// CHECK:STDOUT:     %v.var_patt: %pattern_type.efe = var_pattern %v.patt [concrete = constants.%v.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %v.ref: ref %VecLike = name_ref v, %v
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.ecb = impl_witness_access constants.%ImplicitAs.impl_witness.5dc, element0 [concrete = constants.%C.as_type.as.ImplicitAs.impl.Convert.eb9]
// CHECK:STDOUT:   %bound_method.loc13_44.1: <bound method> = bound_method %v.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @C.as_type.as.ImplicitAs.impl.Convert(constants.%facet_value.974) [concrete = constants.%C.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_44.2: <bound method> = bound_method %v.ref, %specific_fn
// CHECK:STDOUT:   %.loc13_44.1: ref %Slice.f5d = temporary_storage
// CHECK:STDOUT:   %.loc13_44.2: %VecLike = acquire_value %v.ref
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.call: init %Slice.f5d to %.loc13_44.1 = call %bound_method.loc13_44.2(%.loc13_44.2)
// CHECK:STDOUT:   %.loc13_44.3: init %Slice.f5d = converted %v.ref, %C.as_type.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc13_44.4: ref %Slice.f5d = temporary %.loc13_44.1, %.loc13_44.3
// CHECK:STDOUT:   %.loc13_44.5: %Slice.f5d = acquire_value %.loc13_44.4
// CHECK:STDOUT:   %.loc13_40.1: type = splice_block %Slice.loc13 [concrete = constants.%Slice.f5d] {
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Slice.ref: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:     %i32.loc13: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %const: type = const_type %i32.loc13 [concrete = constants.%const.003]
// CHECK:STDOUT:     %facet_value.loc13: %facet_type.130 = facet_value %const, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.3df, constants.%Copy.impl_witness.362) [concrete = constants.%facet_value.c50]
// CHECK:STDOUT:     %.loc13_40.2: %facet_type.130 = converted %const, %facet_value.loc13 [concrete = constants.%facet_value.c50]
// CHECK:STDOUT:     %Slice.loc13: type = class_type @Slice, @Slice(constants.%facet_value.c50) [concrete = constants.%Slice.f5d]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %view: %Slice.f5d = wrapper_binding view, %.loc13_44.5
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %view.patt: %pattern_type.fbd = value_binding_pattern view [concrete = constants.%view.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_40.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_40.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_40.3(%self.param: ref %const.003) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_44.1(%self.param: ref %u64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_44.2(%self.param: ref %u64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_44.3(%self.param: ref %Optional.22f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_44.4(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_44.5(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_44.6(%self.param: ref %struct_type.ptr.size.132) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_44.7(%self.param: ref %Slice.f5d) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- argument.carbon = $argument
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %VecLike: type = class_type @VecLike [concrete]
// CHECK:STDOUT:   %pattern_type.efe: type = pattern_type %VecLike [concrete]
// CHECK:STDOUT:   %v.param_patt: %pattern_type.efe = value_param_pattern [concrete]
// CHECK:STDOUT:   %v.patt: %pattern_type.efe = wrapper_binding_pattern v, %v.param_patt [concrete]
// CHECK:STDOUT:   %Pass.type: type = fn_type @Pass [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Pass: %Pass.type = struct_value () [concrete]
// CHECK:STDOUT:   %Consume.cpp_overload_set.type: type = cpp_overload_set_type @Consume.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Consume.cpp_overload_set.value: %Consume.cpp_overload_set.type = cpp_overload_set_value @Consume.cpp_overload_set [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %const.003: type = const_type %i32 [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %ptr.e8f: type = ptr_type %T.67d [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.846: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.495: %T.as_type.as.DestroyImpl.impl.Op.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %TrivialDestroy.type: type = facet_type <@TrivialDestroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f89: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.4 [concrete]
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
// CHECK:STDOUT:   %ptr.2ff: type = ptr_type %Slice.f5d [concrete]
// CHECK:STDOUT:   %Consume__carbon_thunk.type: type = fn_type @Consume__carbon_thunk [concrete]
// CHECK:STDOUT:   %Consume__carbon_thunk: %Consume__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.75b: type = ptr_type %const.003 [concrete]
// CHECK:STDOUT:   %struct_type.ptr.size.132: type = struct_type {.ptr: %ptr.75b, .size: %i64} [concrete]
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
// CHECK:STDOUT:   %Optional.as.CppDataPointer.impl.Raw.type.c47: type = fn_type @Optional.as.CppDataPointer.impl.Raw, @Optional.as.CppDataPointer.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %Optional.as.CppDataPointer.impl.Raw.50d: %Optional.as.CppDataPointer.impl.Raw.type.c47 = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.eda: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.224, @ptr.as.OptionalStorage.impl(%const.003) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.fd7: %OptionalStorage.type = facet_value %ptr.75b, (%OptionalStorage.impl_witness.eda) [concrete]
// CHECK:STDOUT:   %Optional.22f: type = class_type @Optional, @Optional(%OptionalStorage.facet.fd7) [concrete]
// CHECK:STDOUT:   %u64: type = class_type @UInt, @UInt(%int_64) [concrete]
// CHECK:STDOUT:   %u64.builtin: type = int_type unsigned, %int_64 [concrete]
// CHECK:STDOUT:   %VecLike.Data.type: type = fn_type @VecLike.Data [concrete]
// CHECK:STDOUT:   %VecLike.Data: %VecLike.Data.type = struct_value () [concrete]
// CHECK:STDOUT:   %VecLike.Size.type: type = fn_type @VecLike.Size [concrete]
// CHECK:STDOUT:   %VecLike.Size: %VecLike.Size.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.7a8: <witness> = custom_witness (%Optional.22f, %u64, %VecLike.Data, %VecLike.Size), @CppContiguousRange [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_15.2 [concrete]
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
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_15.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.8da: %SubobjectDestroy.type = facet_value %Optional.22f, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6aa: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.8da) [concrete]
// CHECK:STDOUT:   %facet_value.974: %CppContiguous_where.type.a2c = facet_value %VecLike, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.1b1, %CppSizeToI64.impl_witness.259, %custom_witness.d60edf.3, %DestroyImpl.impl_witness.3df, %Copy.impl_witness.362, %custom_witness.d60edf.9, %DestroyImpl.impl_witness.6aa, %CppDataPointer.impl_witness.73c, %custom_witness.7a8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.5dc: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.76b, @C.as_type.as.ImplicitAs.impl(%facet_value.974) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.93b: %ImplicitAs.type.e24 = facet_value %VecLike, (%ImplicitAs.impl_witness.5dc) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.91b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Slice.f5d, %ImplicitAs.facet.93b) [concrete]
// CHECK:STDOUT:   %.ecb: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.91b, %ImplicitAs.facet.93b [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.type.67b: type = fn_type @C.as_type.as.ImplicitAs.impl.Convert, @C.as_type.as.ImplicitAs.impl(%facet_value.974) [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.eb9: %C.as_type.as.ImplicitAs.impl.Convert.type.67b = struct_value () [concrete]
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %C.as_type.as.ImplicitAs.impl.Convert.eb9, @C.as_type.as.ImplicitAs.impl.Convert(%facet_value.974) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .VecLikeInt = %VecLike.decl
// CHECK:STDOUT:     .Consume = %Consume.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %VecLike.decl: type = class_decl @VecLike [concrete = constants.%VecLike] {} {}
// CHECK:STDOUT:   %Consume.cpp_overload_set.value: %Consume.cpp_overload_set.type = cpp_overload_set_value @Consume.cpp_overload_set [concrete = constants.%Consume.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.import_ref.543: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.846) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.495)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.c18 = impl_witness_table (%Core.import_ref.543), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.8f1 = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.95a = impl_witness_table (%Core.import_ref.8f1), @const.as.DestroyImpl.impl.d4c [concrete]
// CHECK:STDOUT:   %Core.import_ref.325 = import_ref Core//prelude/copy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.88e = impl_witness_table (%Core.import_ref.325), @const.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.19b = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.936 = impl_witness_table (%Core.import_ref.19b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Consume__carbon_thunk.decl: %Consume__carbon_thunk.type = fn_decl @Consume__carbon_thunk [concrete = constants.%Consume__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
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
// CHECK:STDOUT:   %Pass.decl: %Pass.type = fn_decl @Pass [concrete = constants.%Pass] {
// CHECK:STDOUT:     %v.param_patt: %pattern_type.efe = value_param_pattern [concrete = constants.%v.param_patt]
// CHECK:STDOUT:     %v.patt: %pattern_type.efe = wrapper_binding_pattern v, %v.param_patt [concrete = constants.%v.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %v.param: %VecLike = value_param call_param0
// CHECK:STDOUT:     %.loc12: type = splice_block %VecLikeInt.ref [concrete = constants.%VecLike] {
// CHECK:STDOUT:       %Cpp.ref.loc12: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %VecLikeInt.ref: type = name_ref VecLikeInt, imports.%VecLike.decl [concrete = constants.%VecLike]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %v: %VecLike = wrapper_binding v, %v.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Pass(%v.param: %VecLike) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref.loc13: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Consume.ref: %Consume.cpp_overload_set.type = name_ref Consume, imports.%Consume.cpp_overload_set.value [concrete = constants.%Consume.cpp_overload_set.value]
// CHECK:STDOUT:   %v.ref: %VecLike = name_ref v, %v
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.ecb = impl_witness_access constants.%ImplicitAs.impl_witness.5dc, element0 [concrete = constants.%C.as_type.as.ImplicitAs.impl.Convert.eb9]
// CHECK:STDOUT:   %bound_method.loc13_15.1: <bound method> = bound_method %v.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @C.as_type.as.ImplicitAs.impl.Convert(constants.%facet_value.974) [concrete = constants.%C.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_15.2: <bound method> = bound_method %v.ref, %specific_fn
// CHECK:STDOUT:   %.loc13_15.1: ref %Slice.f5d = temporary_storage
// CHECK:STDOUT:   %C.as_type.as.ImplicitAs.impl.Convert.call: init %Slice.f5d to %.loc13_15.1 = call %bound_method.loc13_15.2(%v.ref)
// CHECK:STDOUT:   %.loc13_15.2: init %Slice.f5d = converted %v.ref, %C.as_type.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc13_15.3: ref %Slice.f5d = temporary %.loc13_15.1, %.loc13_15.2
// CHECK:STDOUT:   %.loc13_15.4: %Slice.f5d = acquire_value %.loc13_15.3
// CHECK:STDOUT:   %.loc13_15.5: ref %Slice.f5d = value_as_ref %.loc13_15.4
// CHECK:STDOUT:   %addr: %ptr.2ff = addr_of %.loc13_15.5
// CHECK:STDOUT:   %Consume__carbon_thunk.call: init %empty_tuple.type = call imports.%Consume__carbon_thunk.decl(%addr)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_15.1(%self.param: ref %u64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_15.2(%self.param: ref %u64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_15.3(%self.param: ref %Optional.22f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_15.4(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_15.5(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_15.6(%self.param: ref %struct_type.ptr.size.132) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_15.7(%self.param: ref %Slice.f5d) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- noncopyable_element_class_constructor.carbon = $noncopyable_element_class_constructor
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %L.type: type = fn_type @L [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %L: %L.type = struct_value () [concrete]
// CHECK:STDOUT:   %VecLike: type = class_type @VecLike [concrete]
// CHECK:STDOUT:   %pattern_type.344: type = pattern_type %VecLike [concrete]
// CHECK:STDOUT:   %v.patt: %pattern_type.344 = ref_binding_pattern v [concrete]
// CHECK:STDOUT:   %v.var_patt: %pattern_type.344 = var_pattern %v.patt [concrete]
// CHECK:STDOUT:   %MakeNoCopyVec.cpp_overload_set.type: type = cpp_overload_set_type @MakeNoCopyVec.cpp_overload_set [concrete]
// CHECK:STDOUT:   %MakeNoCopyVec.cpp_overload_set.value: %MakeNoCopyVec.cpp_overload_set.type = cpp_overload_set_value @MakeNoCopyVec.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.644: type = ptr_type %VecLike [concrete]
// CHECK:STDOUT:   %MakeNoCopyVec__carbon_thunk.type: type = fn_type @MakeNoCopyVec__carbon_thunk [concrete]
// CHECK:STDOUT:   %MakeNoCopyVec__carbon_thunk: %MakeNoCopyVec__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %span: type = class_type @span [concrete]
// CHECK:STDOUT:   %pattern_type.2d8: type = pattern_type %span [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.2d8 = value_binding_pattern s [concrete]
// CHECK:STDOUT:   %ptr.f6a: type = ptr_type %span [concrete]
// CHECK:STDOUT:   %span__carbon_thunk.type: type = fn_type @span__carbon_thunk [concrete]
// CHECK:STDOUT:   %span__carbon_thunk: %span__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .NoCopyVec = %VecLike.decl
// CHECK:STDOUT:     .MakeNoCopyVec = %MakeNoCopyVec.cpp_overload_set.value
// CHECK:STDOUT:     .NoCopySpan = %span.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %VecLike.decl: type = class_decl @VecLike [concrete = constants.%VecLike] {} {}
// CHECK:STDOUT:   %MakeNoCopyVec.cpp_overload_set.value: %MakeNoCopyVec.cpp_overload_set.type = cpp_overload_set_value @MakeNoCopyVec.cpp_overload_set [concrete = constants.%MakeNoCopyVec.cpp_overload_set.value]
// CHECK:STDOUT:   %MakeNoCopyVec__carbon_thunk.decl: %MakeNoCopyVec__carbon_thunk.type = fn_decl @MakeNoCopyVec__carbon_thunk [concrete = constants.%MakeNoCopyVec__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %span.decl: type = class_decl @span [concrete = constants.%span] {} {}
// CHECK:STDOUT:   %span__carbon_thunk.decl: %span__carbon_thunk.type = fn_decl @span__carbon_thunk [concrete = constants.%span__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %L.decl: %L.type = fn_decl @L [concrete = constants.%L] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @L() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %v.var: ref %VecLike = var_storage %v.var_patt
// CHECK:STDOUT:   %Cpp.ref.loc56_26: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %MakeNoCopyVec.ref: %MakeNoCopyVec.cpp_overload_set.type = name_ref MakeNoCopyVec, imports.%MakeNoCopyVec.cpp_overload_set.value [concrete = constants.%MakeNoCopyVec.cpp_overload_set.value]
// CHECK:STDOUT:   %.loc56_3: ref %VecLike = splice_block %v.var {}
// CHECK:STDOUT:   %addr.loc56: %ptr.644 = addr_of %.loc56_3
// CHECK:STDOUT:   %MakeNoCopyVec__carbon_thunk.call: init %empty_tuple.type = call imports.%MakeNoCopyVec__carbon_thunk.decl(%addr.loc56)
// CHECK:STDOUT:   %.loc56_44: init %VecLike to %.loc56_3 = mark_in_place_init %MakeNoCopyVec__carbon_thunk.call
// CHECK:STDOUT:   assign %v.var, %.loc56_44
// CHECK:STDOUT:   %.loc56_13: type = splice_block %NoCopyVec.ref [concrete = constants.%VecLike] {
// CHECK:STDOUT:     %Cpp.ref.loc56_10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %NoCopyVec.ref: type = name_ref NoCopyVec, imports.%VecLike.decl [concrete = constants.%VecLike]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %v: ref %VecLike = wrapper_binding v, %v.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.344 = ref_binding_pattern v [concrete = constants.%v.patt]
// CHECK:STDOUT:     %v.var_patt: %pattern_type.344 = var_pattern %v.patt [concrete = constants.%v.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %v.ref: ref %VecLike = name_ref v, %v
// CHECK:STDOUT:   %.loc57_34.1: ref %span = temporary_storage
// CHECK:STDOUT:   %addr.loc57: %ptr.f6a = addr_of %.loc57_34.1
// CHECK:STDOUT:   %span__carbon_thunk.call: init %empty_tuple.type = call imports.%span__carbon_thunk.decl(%v.ref, %addr.loc57)
// CHECK:STDOUT:   %.loc57_34.2: init %span to %.loc57_34.1 = mark_in_place_init %span__carbon_thunk.call
// CHECK:STDOUT:   %.loc57_34.3: init %span = converted %v.ref, %.loc57_34.2
// CHECK:STDOUT:   %.loc57_34.4: ref %span = temporary %.loc57_34.1, %.loc57_34.3
// CHECK:STDOUT:   %.loc57_34.5: %span = acquire_value %.loc57_34.4
// CHECK:STDOUT:   %.loc57_20: type = splice_block %NoCopySpan.ref [concrete = constants.%span] {
// CHECK:STDOUT:     %Cpp.ref.loc57: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %NoCopySpan.ref: type = name_ref NoCopySpan, imports.%span.decl [concrete = constants.%span]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %s: %span = wrapper_binding s, %.loc57_34.5
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %s.patt: %pattern_type.2d8 = value_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
