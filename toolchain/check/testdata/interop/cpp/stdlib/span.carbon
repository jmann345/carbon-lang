// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/stdlib/span.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/stdlib/span.carbon

// Fork (SL-2, fork/slices/plan.md §4.B; D-SL-8, D-SL-14): the dynamic-extent
// `std::span<T>` imports as `Core.Slice(T')`; a static extent stays a class.
// The header MOCKS `std::span` (as string_view.carbon mocks
// `basic_string_view`) so the golden is hermetic and pins the exact layout
// premise; `--target` pins the mock's `size_t` field to `unsigned long`, which
// imports as `u64` on x86_64-linux-gnu (`uint64_t` is `unsigned long` there;
// `Core.CppCompat.ULong64` is Darwin's import of it), where the class import's
// layout reaches the dump. Positives only.

// --- span.h

namespace std {
  using size_t = __SIZE_TYPE__;

  inline namespace __1 {
    inline constexpr size_t dynamic_extent = static_cast<size_t>(-1);

    // The layout premise (fork/slices/plan.md D-SL-1, R-6): a pointer, then a
    // size. The converting constructor is the real one's same-extent subset.
    template <typename T, size_t Extent = dynamic_extent>
    class span {
     public:
      span() = default;
      template <typename U>
      span(const span<U, Extent>& other)
          : data_(other.data()), size_(other.size()) {}
      T* data() const { return data_; }
      size_t size() const { return size_; }

     private:
      T* data_;
      size_t size_;
    };
  }
}

auto Consume(std::span<const int> s) -> void;
auto Produce() -> std::span<int>;
auto ConsumeStatic(std::span<int, 3> s) -> void;
using IntSpan3 = std::span<int, 3>;

// --- pass_and_return.carbon

library "[[@TEST_NAME]]";

import Cpp library "span.h";

// Predicted: `Cpp.Consume`'s imported parameter type is the
// `Core.Slice(const i32)` specific (no imported `span` CLASS anywhere in the
// dump); the `Slice(i32)` argument converts through the out-of-class
// `impl forall [T] Slice(T) as ImplicitAs(Slice(const T))` witness
// (`@Slice.as.ImplicitAs.impl`); the call names `Consume__carbon_thunk`
// (string_view.carbon's `Consume__carbon_thunk` shape: the `span` is not a
// simple ABI type, so the thunk takes the slice's address).
//@dump-sem-ir-begin
fn F(s: Core.Slice(i32)) {
  Cpp.Consume(s);
}
//@dump-sem-ir-end

// Predicted: `G` returns the `Core.Slice(i32)` specific through the
// out-pointer thunk form (`Produce__carbon_thunk`).
//@dump-sem-ir-begin
fn G() -> Core.Slice(i32) {
  return Cpp.Produce();
}
//@dump-sem-ir-end

// --- static_extent_is_a_class.carbon

library "[[@TEST_NAME]]";

import Cpp library "span.h";

// `std::span<int, 3>` (named through the header's `IntSpan3` alias, the
// class/import/template.carbon `using Ai32 = A<int>` spelling) fails the
// `DynamicExtent` matcher. Predicted: an imported CLASS (`class_type @span`,
// completed by the by-value parameter) and NOT a `Slice` specific anywhere in
// the dump. The mock keeps `{T*, size_t}` for every extent -- the real
// static-extent span is a pointer only -- which is immaterial here: the split
// asserts only "a class, not a `Slice`".
//@dump-sem-ir-begin
fn H(unused p: Cpp.IntSpan3) {}
//@dump-sem-ir-end

// --- noncopyable_element_is_a_class.carbon

library "[[@TEST_NAME]]";

import Cpp;

// `Slice(T)` requires `T: Copy & Destroy` (slice.carbon). A Carbon class with
// no `Copy` impl does not satisfy the bound, so `std::span<Carbon::NoCopy>` is
// NOT mapped -- the element is tested against `Slice`'s own binding without
// diagnostics (import.cpp `SliceElementSatisfiesBound`) -- and imports as an
// ordinary class. Predicted: a `class_type @span` for `Cpp.NoCopySpan` and no
// diagnostic at the inline C++'s `span` declaration. The Carbon class is
// declared before the inline C++ that names `Carbon::NoCopy` (the
// class/export/base.carbon `struct A : Carbon::Final {}` shape).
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
      T* data() const { return data_; }
      size_t size() const { return size_; }
     private:
      T* data_;
      size_t size_;
    };
  }
}

using NoCopySpan = std::span<Carbon::NoCopy>;
''';

//@dump-sem-ir-begin
fn K(unused p: Cpp.NoCopySpan*) {}
//@dump-sem-ir-end

// CHECK:STDOUT: --- pass_and_return.carbon = $pass_and_return
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Slice.type: type = parameterized_class_name_type @Slice [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Slice.generic: %Slice.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %facet_type.bd0: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.f84392.1: %facet_type.bd0 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.c1cc3e.1: type = facet_access_type %T.f84392.1 [symbolic]
// CHECK:STDOUT:   %ptr.215: type = ptr_type %T.as_type.c1cc3e.1 [symbolic]
// CHECK:STDOUT:   %Slice.410: type = class_type @Slice, @Slice(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %Slice.elem.906: type = unbound_element_type %Slice.410, %i64 [symbolic]
// CHECK:STDOUT:   %Slice.elem.359: type = unbound_element_type %Slice.410, %ptr.215 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.521: %facet_type.bd0 = facet_value %i32, (%custom_witness.b80ef6.1, %DestroyImpl.impl_witness.077, %Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Slice.679: type = class_type @Slice, @Slice(%facet_value.521) [concrete]
// CHECK:STDOUT:   %pattern_type.a9e: type = pattern_type %Slice.679 [concrete]
// CHECK:STDOUT:   %s.param_patt.98f: %pattern_type.a9e = value_param_pattern [concrete]
// CHECK:STDOUT:   %s.patt.428: %pattern_type.a9e = wrapper_binding_pattern s, %s.param_patt.98f [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %Consume.cpp_overload_set.type: type = cpp_overload_set_type @Consume.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Consume.cpp_overload_set.value: %Consume.cpp_overload_set.type = cpp_overload_set_value @Consume.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const.003: type = const_type %i32 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.7d5: %SubobjectDestroy.type = facet_value %const.003, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e17: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.7d5) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.526: <witness> = impl_witness imports.%Copy.impl_witness_table.aca, @const.as.Copy.impl(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %facet_value.c96: %facet_type.bd0 = facet_value %const.003, (%custom_witness.b80ef6.2, %DestroyImpl.impl_witness.e17, %Copy.impl_witness.526) [concrete]
// CHECK:STDOUT:   %Slice.fdf: type = class_type @Slice, @Slice(%facet_value.c96) [concrete]
// CHECK:STDOUT:   %ptr.520: type = ptr_type %Slice.fdf [concrete]
// CHECK:STDOUT:   %Consume__carbon_thunk.type: type = fn_type @Consume__carbon_thunk [concrete]
// CHECK:STDOUT:   %Consume__carbon_thunk: %Consume__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.75b: type = ptr_type %const.003 [concrete]
// CHECK:STDOUT:   %Slice.elem.1d9: type = unbound_element_type %Slice.fdf, %ptr.75b [concrete]
// CHECK:STDOUT:   %Slice.elem.ae7: type = unbound_element_type %Slice.fdf, %i64 [concrete]
// CHECK:STDOUT:   %struct_type.ptr.size.132: type = struct_type {.ptr: %ptr.75b, .size: %i64} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.1ae: type = facet_type <@ImplicitAs, @ImplicitAs(%Slice.fdf)> [concrete]
// CHECK:STDOUT:   %Slice.as.ImplicitAs.impl.Convert.type.21c: type = fn_type @Slice.as.ImplicitAs.impl.Convert, @Slice.as.ImplicitAs.impl(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %Slice.as.ImplicitAs.impl.Convert.819: %Slice.as.ImplicitAs.impl.Convert.type.21c = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.81c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.0ea, @Slice.as.ImplicitAs.impl(%facet_value.521) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.1ae = facet_value %Slice.679, (%ImplicitAs.impl_witness.81c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.1e5: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Slice.fdf, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.594: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.1e5, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Slice.as.ImplicitAs.impl.Convert.type.42e: type = fn_type @Slice.as.ImplicitAs.impl.Convert, @Slice.as.ImplicitAs.impl(%facet_value.521) [concrete]
// CHECK:STDOUT:   %Slice.as.ImplicitAs.impl.Convert.aac: %Slice.as.ImplicitAs.impl.Convert.type.42e = struct_value () [concrete]
// CHECK:STDOUT:   %Slice.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Slice.as.ImplicitAs.impl.Convert.aac, @Slice.as.ImplicitAs.impl.Convert(%facet_value.521) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_15.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_15.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.0fb: %SubobjectDestroy.type = facet_value %i64, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.92e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.0fb) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e95: %Destroy.type = facet_value %i64, (%custom_witness.b80ef6.4, %DestroyImpl.impl_witness.92e) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.905: %SubobjectDestroy.type = facet_value %ptr.75b, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.a06: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.905) [concrete]
// CHECK:STDOUT:   %Destroy.facet.6a3: %Destroy.type = facet_value %ptr.75b, (%custom_witness.b80ef6.3, %DestroyImpl.impl_witness.a06) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_15.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a72: %SubobjectDestroy.type = facet_value %Slice.fdf, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f4c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a72) [concrete]
// CHECK:STDOUT:   %Destroy.facet.850: %Destroy.type = facet_value %Slice.fdf, (%custom_witness.b80ef6.6, %DestroyImpl.impl_witness.f4c) [concrete]
// CHECK:STDOUT:   %.4c4: Core.Form = init_form %Slice.679 [concrete]
// CHECK:STDOUT:   %return.param_patt.719: %pattern_type.a9e = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.9d5: %pattern_type.a9e = return_slot_pattern %return.param_patt.719, %Slice.679 [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %Produce.cpp_overload_set.type: type = cpp_overload_set_type @Produce.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Produce.cpp_overload_set.value: %Produce.cpp_overload_set.type = cpp_overload_set_value @Produce.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.8d0: type = ptr_type %Slice.679 [concrete]
// CHECK:STDOUT:   %Produce__carbon_thunk.type: type = fn_type @Produce__carbon_thunk [concrete]
// CHECK:STDOUT:   %Produce__carbon_thunk: %Produce__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Slice = %Core.Slice
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Consume = %Consume.cpp_overload_set.value
// CHECK:STDOUT:     .Produce = %Produce.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Slice: %Slice.type = import_ref Core//prelude/types/slice, Slice, loaded [concrete = constants.%Slice.generic]
// CHECK:STDOUT:   %Core.import_ref.35e: @Slice.%Slice.elem.1 (%Slice.elem.359) = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, loaded [concrete = %field_decl.cd9]
// CHECK:STDOUT:   %Core.import_ref.7ef: @Slice.%Slice.elem.2 (%Slice.elem.906) = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, loaded [concrete = %field_decl.75d]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.49d = import_ref Core//prelude/copy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.aca = impl_witness_table (%Core.import_ref.49d), @const.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.6e2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.6e2), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Consume.cpp_overload_set.value: %Consume.cpp_overload_set.type = cpp_overload_set_value @Consume.cpp_overload_set [concrete = constants.%Consume.cpp_overload_set.value]
// CHECK:STDOUT:   %Consume__carbon_thunk.decl: %Consume__carbon_thunk.type = fn_decl @Consume__carbon_thunk [concrete = constants.%Consume__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.7b8: @Slice.as.ImplicitAs.impl.%Slice.as.ImplicitAs.impl.Convert.type (%Slice.as.ImplicitAs.impl.Convert.type.21c) = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, loaded [symbolic = @Slice.as.ImplicitAs.impl.%Slice.as.ImplicitAs.impl.Convert (constants.%Slice.as.ImplicitAs.impl.Convert.819)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.0ea = impl_witness_table (%Core.import_ref.7b8), @Slice.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.6ab = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %field_decl.75d: @Slice.%Slice.elem.2 (%Slice.elem.906) = field_decl size, element1, %Core.import_ref.6ab in [concrete] {}
// CHECK:STDOUT:   %Core.import_ref.c86 = import_ref Core//prelude/types/slice, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %field_decl.cd9: @Slice.%Slice.elem.1 (%Slice.elem.359) = field_decl ptr, element0, %Core.import_ref.c86 in [concrete] {}
// CHECK:STDOUT:   %Produce.cpp_overload_set.value: %Produce.cpp_overload_set.type = cpp_overload_set_value @Produce.cpp_overload_set [concrete = constants.%Produce.cpp_overload_set.value]
// CHECK:STDOUT:   %Produce__carbon_thunk.decl: %Produce__carbon_thunk.type = fn_decl @Produce__carbon_thunk [concrete = constants.%Produce__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %s.param_patt: %pattern_type.a9e = value_param_pattern [concrete = constants.%s.param_patt.98f]
// CHECK:STDOUT:     %s.patt: %pattern_type.a9e = wrapper_binding_pattern s, %s.param_patt [concrete = constants.%s.patt.428]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %s.param: %Slice.679 = value_param call_param0
// CHECK:STDOUT:     %.loc14_23.1: type = splice_block %Slice.loc14 [concrete = constants.%Slice.679] {
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Slice.ref: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:       %i32.loc14: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %facet_value.loc14: %facet_type.bd0 = facet_value %i32.loc14, (constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%Copy.impl_witness.8af) [concrete = constants.%facet_value.521]
// CHECK:STDOUT:       %.loc14_23.2: %facet_type.bd0 = converted %i32.loc14, %facet_value.loc14 [concrete = constants.%facet_value.521]
// CHECK:STDOUT:       %Slice.loc14: type = class_type @Slice, @Slice(constants.%facet_value.521) [concrete = constants.%Slice.679]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %s: %Slice.679 = wrapper_binding s, %s.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.a9e = out_param_pattern [concrete = constants.%return.param_patt.719]
// CHECK:STDOUT:     %return.patt: %pattern_type.a9e = return_slot_pattern %return.param_patt, %Slice.loc22 [concrete = constants.%return.patt.9d5]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Slice.ref: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:     %i32.loc22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %facet_value.loc22: %facet_type.bd0 = facet_value %i32.loc22, (constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%Copy.impl_witness.8af) [concrete = constants.%facet_value.521]
// CHECK:STDOUT:     %.loc22_25.2: %facet_type.bd0 = converted %i32.loc22, %facet_value.loc22 [concrete = constants.%facet_value.521]
// CHECK:STDOUT:     %Slice.loc22: type = class_type @Slice, @Slice(constants.%facet_value.521) [concrete = constants.%Slice.679]
// CHECK:STDOUT:     %.loc22_25.3: Core.Form = init_form %Slice.loc22 [concrete = constants.%.4c4]
// CHECK:STDOUT:     %return.param: ref %Slice.679 = out_param call_param0
// CHECK:STDOUT:     %return: ref %Slice.679 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%s.param: %Slice.679) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Consume.ref: %Consume.cpp_overload_set.type = name_ref Consume, imports.%Consume.cpp_overload_set.value [concrete = constants.%Consume.cpp_overload_set.value]
// CHECK:STDOUT:   %s.ref: %Slice.679 = name_ref s, %s
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.594 = impl_witness_access constants.%ImplicitAs.impl_witness.81c, element0 [concrete = constants.%Slice.as.ImplicitAs.impl.Convert.aac]
// CHECK:STDOUT:   %bound_method.loc15_15.1: <bound method> = bound_method %s.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Slice.as.ImplicitAs.impl.Convert(constants.%facet_value.521) [concrete = constants.%Slice.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_15.2: <bound method> = bound_method %s.ref, %specific_fn
// CHECK:STDOUT:   %.loc15_15.1: ref %Slice.fdf = temporary_storage
// CHECK:STDOUT:   %Slice.as.ImplicitAs.impl.Convert.call: init %Slice.fdf to %.loc15_15.1 = call %bound_method.loc15_15.2(%s.ref)
// CHECK:STDOUT:   %.loc15_15.2: init %Slice.fdf = converted %s.ref, %Slice.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc15_15.3: ref %Slice.fdf = temporary %.loc15_15.1, %.loc15_15.2
// CHECK:STDOUT:   %.loc15_15.4: %Slice.fdf = acquire_value %.loc15_15.3
// CHECK:STDOUT:   %.loc15_15.5: ref %Slice.fdf = value_as_ref %.loc15_15.4
// CHECK:STDOUT:   %addr: %ptr.520 = addr_of %.loc15_15.5
// CHECK:STDOUT:   %Consume__carbon_thunk.call: init %empty_tuple.type = call imports.%Consume__carbon_thunk.decl(%addr)
// CHECK:STDOUT:   %Destroy.facet.loc15_15.1: %Destroy.type = facet_value constants.%Slice.fdf, (constants.%custom_witness.b80ef6.6, constants.%DestroyImpl.impl_witness.f4c) [concrete = constants.%Destroy.facet.850]
// CHECK:STDOUT:   %.loc15_15.6: %Destroy.type = converted constants.%Slice.fdf, %Destroy.facet.loc15_15.1 [concrete = constants.%Destroy.facet.850]
// CHECK:STDOUT:   %Destroy.facet.loc15_15.2: %Destroy.type = facet_value constants.%Slice.fdf, (constants.%custom_witness.b80ef6.6, constants.%DestroyImpl.impl_witness.f4c) [concrete = constants.%Destroy.facet.850]
// CHECK:STDOUT:   %.loc15_15.7: %Destroy.type = converted constants.%Slice.fdf, %Destroy.facet.loc15_15.2 [concrete = constants.%Destroy.facet.850]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc15_15.3)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_15.1(%self.param: ref %ptr.75b) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_15.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_15.3(%self.param: ref %struct_type.ptr.size.132) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc15_15.1: ref %i64 = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc15_15.1: %Destroy.type = facet_value constants.%i64, (constants.%custom_witness.b80ef6.4, constants.%DestroyImpl.impl_witness.92e) [concrete = constants.%Destroy.facet.e95]
// CHECK:STDOUT:   %.loc15_15.2: %Destroy.type = converted constants.%i64, %Destroy.facet.loc15_15.1 [concrete = constants.%Destroy.facet.e95]
// CHECK:STDOUT:   %Destroy.facet.loc15_15.2: %Destroy.type = facet_value constants.%i64, (constants.%custom_witness.b80ef6.4, constants.%DestroyImpl.impl_witness.92e) [concrete = constants.%Destroy.facet.e95]
// CHECK:STDOUT:   %.loc15_15.3: %Destroy.type = converted constants.%i64, %Destroy.facet.loc15_15.2 [concrete = constants.%Destroy.facet.e95]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc15_15.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc15_15.1)
// CHECK:STDOUT:   %.loc15_15.4: ref %ptr.75b = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc15_15.3: %Destroy.type = facet_value constants.%ptr.75b, (constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.a06) [concrete = constants.%Destroy.facet.6a3]
// CHECK:STDOUT:   %.loc15_15.5: %Destroy.type = converted constants.%ptr.75b, %Destroy.facet.loc15_15.3 [concrete = constants.%Destroy.facet.6a3]
// CHECK:STDOUT:   %Destroy.facet.loc15_15.4: %Destroy.type = facet_value constants.%ptr.75b, (constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.a06) [concrete = constants.%Destroy.facet.6a3]
// CHECK:STDOUT:   %.loc15_15.6: %Destroy.type = converted constants.%ptr.75b, %Destroy.facet.loc15_15.4 [concrete = constants.%Destroy.facet.6a3]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc15_15.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc15_15.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_15.4(%self.param: ref %Slice.fdf) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %size.ref: %Slice.elem.ae7 = name_ref size, imports.%Core.import_ref.7ef [concrete = imports.%field_decl.75d]
// CHECK:STDOUT:   %.loc15_15.1: ref %i64 = class_element_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc15_15.1: %Destroy.type = facet_value constants.%i64, (constants.%custom_witness.b80ef6.4, constants.%DestroyImpl.impl_witness.92e) [concrete = constants.%Destroy.facet.e95]
// CHECK:STDOUT:   %.loc15_15.2: %Destroy.type = converted constants.%i64, %Destroy.facet.loc15_15.1 [concrete = constants.%Destroy.facet.e95]
// CHECK:STDOUT:   %Destroy.facet.loc15_15.2: %Destroy.type = facet_value constants.%i64, (constants.%custom_witness.b80ef6.4, constants.%DestroyImpl.impl_witness.92e) [concrete = constants.%Destroy.facet.e95]
// CHECK:STDOUT:   %.loc15_15.3: %Destroy.type = converted constants.%i64, %Destroy.facet.loc15_15.2 [concrete = constants.%Destroy.facet.e95]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc15_15.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc15_15.1)
// CHECK:STDOUT:   %ptr.ref: %Slice.elem.1d9 = name_ref ptr, imports.%Core.import_ref.35e [concrete = imports.%field_decl.cd9]
// CHECK:STDOUT:   %.loc15_15.4: ref %ptr.75b = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc15_15.3: %Destroy.type = facet_value constants.%ptr.75b, (constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.a06) [concrete = constants.%Destroy.facet.6a3]
// CHECK:STDOUT:   %.loc15_15.5: %Destroy.type = converted constants.%ptr.75b, %Destroy.facet.loc15_15.3 [concrete = constants.%Destroy.facet.6a3]
// CHECK:STDOUT:   %Destroy.facet.loc15_15.4: %Destroy.type = facet_value constants.%ptr.75b, (constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.a06) [concrete = constants.%Destroy.facet.6a3]
// CHECK:STDOUT:   %.loc15_15.6: %Destroy.type = converted constants.%ptr.75b, %Destroy.facet.loc15_15.4 [concrete = constants.%Destroy.facet.6a3]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc15_15.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc15_15.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G() -> out %return.param: %Slice.679 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Produce.ref: %Produce.cpp_overload_set.type = name_ref Produce, imports.%Produce.cpp_overload_set.value [concrete = constants.%Produce.cpp_overload_set.value]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc22_25.1: ref %Slice.679 = splice_block %return.param {}
// CHECK:STDOUT:   %addr: %ptr.8d0 = addr_of %.loc22_25.1
// CHECK:STDOUT:   %Produce__carbon_thunk.call: init %empty_tuple.type = call imports.%Produce__carbon_thunk.decl(%addr)
// CHECK:STDOUT:   %.loc23: init %Slice.679 to %.loc22_25.1 = mark_in_place_init %Produce__carbon_thunk.call
// CHECK:STDOUT:   return %.loc23 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- static_extent_is_a_class.carbon = $static_extent_is_a_class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %span: type = class_type @span [concrete]
// CHECK:STDOUT:   %pattern_type.1c2: type = pattern_type %span [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.1c2 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.1c2 = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %H.type: type = fn_type @H [concrete]
// CHECK:STDOUT:   %H: %H.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .IntSpan3 = %span.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %span.decl: type = class_decl @span [concrete = constants.%span] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %H.decl: %H.type = fn_decl @H [concrete = constants.%H] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.1c2 = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.1c2 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %p.param: %span = value_param call_param0
// CHECK:STDOUT:     %.loc14: type = splice_block %IntSpan3.ref [concrete = constants.%span] {
// CHECK:STDOUT:       %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %IntSpan3.ref: type = name_ref IntSpan3, imports.%span.decl [concrete = constants.%span]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %span = wrapper_binding p, %p.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @H(%p.param: %span) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- noncopyable_element_is_a_class.carbon = $noncopyable_element_is_a_class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %span: type = class_type @span [concrete]
// CHECK:STDOUT:   %ptr.f6a: type = ptr_type %span [concrete]
// CHECK:STDOUT:   %pattern_type.063: type = pattern_type %ptr.f6a [concrete]
// CHECK:STDOUT:   %p.param_patt.5f5: %pattern_type.063 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt.fda: %pattern_type.063 = wrapper_binding_pattern p, %p.param_patt.5f5 [concrete]
// CHECK:STDOUT:   %K.type: type = fn_type @K [concrete]
// CHECK:STDOUT:   %K: %K.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .NoCopySpan = %span.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %span.decl: type = class_decl @span [concrete = constants.%span] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %K.decl: %K.type = fn_decl @K [concrete = constants.%K] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.063 = value_param_pattern [concrete = constants.%p.param_patt.5f5]
// CHECK:STDOUT:     %p.patt: %pattern_type.063 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt.fda]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %p.param: %ptr.f6a = value_param call_param0
// CHECK:STDOUT:     %.loc38: type = splice_block %ptr [concrete = constants.%ptr.f6a] {
// CHECK:STDOUT:       %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %NoCopySpan.ref: type = name_ref NoCopySpan, imports.%span.decl [concrete = constants.%span]
// CHECK:STDOUT:       %ptr: type = ptr_type %NoCopySpan.ref [concrete = constants.%ptr.f6a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.f6a = wrapper_binding p, %p.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @K(%p.param: %ptr.f6a) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
