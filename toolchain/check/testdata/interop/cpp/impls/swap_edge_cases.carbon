// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/parts/swap.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/impls/swap_edge_cases.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/impls/swap_edge_cases.carbon

// --- edge.h

namespace a {
struct Base { int n; };
void swap(Base& x, Base& y);
}  // namespace a

namespace b {
// Argument-dependent lookup for `Derived` also searches `a`, the namespace of
// its base class.
struct Derived : a::Base {};
}  // namespace b

namespace n {
struct Defaulted {};
void swap(Defaulted& x, Defaulted& y, int count = 1);

template <typename T>
struct Holder {
  friend void swap(Holder& x, Holder& y) {}
};
using NestedHolder = Holder<Holder<int>>;

struct RvalueOnly {};
void swap(RvalueOnly&& x, RvalueOnly&& y);

struct Plain {};
void swap(Plain& x, Plain& y);
}  // namespace n

namespace del {
template <typename T>
struct DelBox {};
template <typename T>
void swap(DelBox<T>& x, DelBox<T>& y) = delete;
using DelInt = DelBox<int>;
}  // namespace del

// --- generic.carbon

library "[[@TEST_NAME]]";

import Core library "prelude/parts/swap";

fn SwapAny[T: Core.Swap](ref a: T, ref b: T) {
  a.(Core.Swap.Op)(ref b);
}

// --- outer.carbon

library "[[@TEST_NAME]]";

import Core library "prelude/parts/swap";
import library "generic";

fn SwapTwice[T: Core.Swap](ref a: T, ref b: T) {
  SwapAny(ref a, ref b);
  SwapAny(ref a, ref b);
}

// --- base_namespace.carbon

library "[[@TEST_NAME]]";

import Core library "prelude/parts/swap";
import Cpp library "edge.h";

fn Test(ref x: Cpp.b.Derived, ref y: Cpp.b.Derived) {
  //@dump-sem-ir-begin
  x.(Core.Swap.Op)(ref y);
  //@dump-sem-ir-end
}

// --- default_arg.carbon

library "[[@TEST_NAME]]";

import Core library "prelude/parts/swap";
import Cpp library "edge.h";

fn Test(ref x: Cpp.n.Defaulted, ref y: Cpp.n.Defaulted) {
  //@dump-sem-ir-begin
  x.(Core.Swap.Op)(ref y);
  //@dump-sem-ir-end
}

// --- nested_generic.carbon

library "[[@TEST_NAME]]";

import library "outer";
import Cpp library "edge.h";

fn Test(ref x: Cpp.n.NestedHolder, ref y: Cpp.n.NestedHolder) {
  SwapTwice(ref x, ref y);
}

// --- fail_rvalue_only.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "edge.h";

fn Test(ref x: Cpp.n.RvalueOnly, ref y: Cpp.n.RvalueOnly) {
  // CHECK:STDERR:        ╭─┤ fail_rvalue_only.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   SwapAny(ref x, ref y);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.n.RvalueOnly` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Swap`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ generic.carbon
  // CHECK:STDERR:        │ fn SwapAny[T: Core.Swap](ref a: T, ref b: T) {
  // CHECK:STDERR:        ·    ───┬───
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  SwapAny(ref x, ref y);
}

// --- fail_deleted_then_recover.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "edge.h";

fn Test(ref x: Cpp.del.DelInt, ref y: Cpp.del.DelInt,
        ref p: Cpp.n.Plain, ref q: Cpp.n.Plain) {
  // CHECK:STDERR:        ╭─┤ fail_deleted_then_recover.carbon:[[@LINE+19]]:23
  // CHECK:STDERR: ->     │   SwapAny(ref x, ref y);
  // CHECK:STDERR:        ·                       ┳
  // CHECK:STDERR:        ·                       ┗━━┫ error: call to deleted function 'swap'
  // CHECK:STDERR:        ·                          ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./edge.h
  // CHECK:STDERR:        │ void swap(DelBox<T>& x, DelBox<T>& y) = delete;
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function [with T = int] has been explicitly deleted
  // CHECK:STDERR:        ·         │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ generic.carbon
  // CHECK:STDERR:        │ fn SwapAny[T: Core.Swap](ref a: T, ref b: T) {
  // CHECK:STDERR:        ·    ───┬───
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  SwapAny(ref x, ref y);
  SwapAny(ref p, ref q);
}

// CHECK:STDOUT: --- base_namespace.carbon = $base_namespace
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %Swap.type: type = facet_type <@Swap> [concrete]
// CHECK:STDOUT:   %Self.6d7: %Swap.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %Swap.WithSelf.Op.type.51d: type = fn_type @Swap.WithSelf.Op, @Swap.WithSelf(%Self.6d7) [symbolic]
// CHECK:STDOUT:   %Swap.WithSelf.Op.586: %Swap.WithSelf.Op.type.51d = struct_value () [symbolic]
// CHECK:STDOUT:   %Swap.assoc_type: type = assoc_entity_type @Swap [concrete]
// CHECK:STDOUT:   %assoc0.bf3: %Swap.assoc_type = assoc_entity element0, imports.%Core.Op.3f3 [concrete]
// CHECK:STDOUT:   %swap.type: type = fn_type @swap [concrete]
// CHECK:STDOUT:   %swap: %swap.type = struct_value () [concrete]
// CHECK:STDOUT:   %swap__carbon_thunk.type: type = fn_type @swap__carbon_thunk [concrete]
// CHECK:STDOUT:   %swap__carbon_thunk: %swap__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Op.type: type = fn_type @Op [concrete]
// CHECK:STDOUT:   %Op: %Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %custom_witness.810: <witness> = custom_witness (%Op), @Swap [concrete]
// CHECK:STDOUT:   %Swap.facet.def: %Swap.type = facet_value %Derived, (%custom_witness.810) [concrete]
// CHECK:STDOUT:   %Swap.WithSelf.Op.type.692: type = fn_type @Swap.WithSelf.Op, @Swap.WithSelf(%Swap.facet.def) [concrete]
// CHECK:STDOUT:   %.07f: type = fn_type_with_self_type %Swap.WithSelf.Op.type.692, %Swap.facet.def [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Swap = %Core.Swap
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/parts/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Swap: type = import_ref Core//prelude/parts/swap, Swap, loaded [concrete = constants.%Swap.type]
// CHECK:STDOUT:   %Core.import_ref.89e: %Swap.assoc_type = import_ref Core//prelude/parts/swap, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc0.bf3]
// CHECK:STDOUT:   %Core.Op.3f3: @Swap.WithSelf.%Swap.WithSelf.Op.type (%Swap.WithSelf.Op.type.51d) = import_ref Core//prelude/parts/swap, Op, loaded [symbolic = @Swap.WithSelf.%Swap.WithSelf.Op (constants.%Swap.WithSelf.Op.586)]
// CHECK:STDOUT:   %swap.decl: %swap.type = fn_decl @swap [concrete = constants.%swap] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %swap__carbon_thunk.decl: %swap__carbon_thunk.type = fn_decl @swap__carbon_thunk [concrete = constants.%swap__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test(%x.param: ref %Derived, %y.param: ref %Derived) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref: ref %Derived = name_ref x, %x
// CHECK:STDOUT:   %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Swap.ref: type = name_ref Swap, imports.%Core.Swap [concrete = constants.%Swap.type]
// CHECK:STDOUT:   %Op.ref.loc9_15: %Swap.assoc_type = name_ref Op, imports.%Core.import_ref.89e [concrete = constants.%assoc0.bf3]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.07f = impl_witness_access constants.%custom_witness.810, element0 [concrete = constants.%Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %x.ref, %impl.elem0
// CHECK:STDOUT:   %y.ref: ref %Derived = name_ref y, %y
// CHECK:STDOUT:   %.loc9_20: %Derived = ref_tag %y.ref
// CHECK:STDOUT:   %Op.ref.loc9_25: %swap.type = name_ref Op, imports.%swap.decl [concrete = constants.%swap]
// CHECK:STDOUT:   %.loc9_3.1: ref %Base = class_element_access %x.ref, element0
// CHECK:STDOUT:   %.loc9_3.2: ref %Base = converted %x.ref, %.loc9_3.1
// CHECK:STDOUT:   %.loc9_24.1: ref %Base = class_element_access %y.ref, element0
// CHECK:STDOUT:   %.loc9_24.2: ref %Base = converted %y.ref, %.loc9_24.1
// CHECK:STDOUT:   %swap__carbon_thunk.call: init %empty_tuple.type = call imports.%swap__carbon_thunk.decl(%.loc9_3.2, %.loc9_24.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- default_arg.carbon = $default_arg
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Defaulted: type = class_type @Defaulted [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Swap.type: type = facet_type <@Swap> [concrete]
// CHECK:STDOUT:   %Self.6d7: %Swap.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %Swap.WithSelf.Op.type.51d: type = fn_type @Swap.WithSelf.Op, @Swap.WithSelf(%Self.6d7) [symbolic]
// CHECK:STDOUT:   %Swap.WithSelf.Op.586: %Swap.WithSelf.Op.type.51d = struct_value () [symbolic]
// CHECK:STDOUT:   %Swap.assoc_type: type = assoc_entity_type @Swap [concrete]
// CHECK:STDOUT:   %assoc0.bf3: %Swap.assoc_type = assoc_entity element0, imports.%Core.Op.3f3 [concrete]
// CHECK:STDOUT:   %swap.type: type = fn_type @swap [concrete]
// CHECK:STDOUT:   %swap: %swap.type = struct_value () [concrete]
// CHECK:STDOUT:   %swap__carbon_thunk.type: type = fn_type @swap__carbon_thunk [concrete]
// CHECK:STDOUT:   %swap__carbon_thunk: %swap__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Op.type: type = fn_type @Op [concrete]
// CHECK:STDOUT:   %Op: %Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %custom_witness.397: <witness> = custom_witness (%Op), @Swap [concrete]
// CHECK:STDOUT:   %Swap.facet.021: %Swap.type = facet_value %Defaulted, (%custom_witness.397) [concrete]
// CHECK:STDOUT:   %Swap.WithSelf.Op.type.70d: type = fn_type @Swap.WithSelf.Op, @Swap.WithSelf(%Swap.facet.021) [concrete]
// CHECK:STDOUT:   %.1fd: type = fn_type_with_self_type %Swap.WithSelf.Op.type.70d, %Swap.facet.021 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Swap = %Core.Swap
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Swap: type = import_ref Core//prelude/parts/swap, Swap, loaded [concrete = constants.%Swap.type]
// CHECK:STDOUT:   %Core.import_ref.89e: %Swap.assoc_type = import_ref Core//prelude/parts/swap, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc0.bf3]
// CHECK:STDOUT:   %Core.Op.3f3: @Swap.WithSelf.%Swap.WithSelf.Op.type (%Swap.WithSelf.Op.type.51d) = import_ref Core//prelude/parts/swap, Op, loaded [symbolic = @Swap.WithSelf.%Swap.WithSelf.Op (constants.%Swap.WithSelf.Op.586)]
// CHECK:STDOUT:   %swap.decl: %swap.type = fn_decl @swap [concrete = constants.%swap] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %swap__carbon_thunk.decl: %swap__carbon_thunk.type = fn_decl @swap__carbon_thunk [concrete = constants.%swap__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test(%x.param: ref %Defaulted, %y.param: ref %Defaulted) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref: ref %Defaulted = name_ref x, %x
// CHECK:STDOUT:   %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Swap.ref: type = name_ref Swap, imports.%Core.Swap [concrete = constants.%Swap.type]
// CHECK:STDOUT:   %Op.ref.loc9_15: %Swap.assoc_type = name_ref Op, imports.%Core.import_ref.89e [concrete = constants.%assoc0.bf3]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.1fd = impl_witness_access constants.%custom_witness.397, element0 [concrete = constants.%Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %x.ref, %impl.elem0
// CHECK:STDOUT:   %y.ref: ref %Defaulted = name_ref y, %y
// CHECK:STDOUT:   %.loc9: %Defaulted = ref_tag %y.ref
// CHECK:STDOUT:   %Op.ref.loc9_25: %swap.type = name_ref Op, imports.%swap.decl [concrete = constants.%swap]
// CHECK:STDOUT:   %swap__carbon_thunk.call: init %empty_tuple.type = call imports.%swap__carbon_thunk.decl(%x.ref, %y.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
