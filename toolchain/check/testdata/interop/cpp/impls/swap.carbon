// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/parts/swap.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/impls/swap.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/impls/swap.carbon

// --- types.h

namespace ns {

struct Adl {};
void swap(Adl& a, Adl& b);

class Friend {
  friend void swap(Friend& a, Friend& b);
};

template <typename T>
struct Pair {
  T first;
  T second;
};
template <typename T>
void swap(Pair<T>& a, Pair<T>& b);
using IntPair = Pair<int>;

// The hidden `friend` exists only once `Holder<int>` is instantiated.
template <typename T>
struct Holder {
  friend void swap(Holder& a, Holder& b) {}
};
using IntHolder = Holder<int>;

enum class Tag { A, B };
void swap(Tag& a, Tag& b);

struct Both {
  void swap(Both& other);
  friend void swap(Both& a, Both& b);
};

struct MemberOnly {
  void swap(MemberOnly& other);
};

struct NoSwap {};

struct Ambiguous {};
void swap(Ambiguous& a, Ambiguous& b, int = 0);
void swap(Ambiguous& a, Ambiguous& b, char = 0);

struct Incomplete;
void swap(Incomplete& a, Incomplete& b);

struct NonVoid {};
auto swap(NonVoid& a, NonVoid& b) -> int;

}  // namespace ns

// In a namespace of its own, so that argument-dependent lookup finds only the
// deleted candidate.
namespace del {

struct Deleted {};
void swap(Deleted& a, Deleted& b) = delete;

}  // namespace del

// --- generic.carbon

library "[[@TEST_NAME]]";

import Core library "prelude/parts/swap";

fn SwapAny[T: Core.Swap](ref a: T, ref b: T) {
  a.(Core.Swap.Op)(ref b);
}

// --- adl.carbon

library "[[@TEST_NAME]]";

import Core library "prelude/parts/swap";
import Cpp library "types.h";

fn Namespace(ref a: Cpp.ns.Adl, ref b: Cpp.ns.Adl) {
  //@dump-sem-ir-begin
  a.(Core.Swap.Op)(ref b);
  //@dump-sem-ir-end
}

fn HiddenFriend(ref a: Cpp.ns.Friend, ref b: Cpp.ns.Friend) {
  a.(Core.Swap.Op)(ref b);
}

fn FunctionTemplate(ref a: Cpp.ns.IntPair, ref b: Cpp.ns.IntPair) {
  a.(Core.Swap.Op)(ref b);
}

fn ClassTemplateFriend(ref a: Cpp.ns.IntHolder, ref b: Cpp.ns.IntHolder) {
  a.(Core.Swap.Op)(ref b);
}

fn ScopedEnum(ref a: Cpp.ns.Tag, ref b: Cpp.ns.Tag) {
  a.(Core.Swap.Op)(ref b);
}

// --- friend_and_member.carbon

library "[[@TEST_NAME]]";

import Core library "prelude/parts/swap";
import Cpp library "types.h";

// The `friend` is used, not the member.
fn Both(ref a: Cpp.ns.Both, ref b: Cpp.ns.Both) {
  //@dump-sem-ir-begin
  a.(Core.Swap.Op)(ref b);
  //@dump-sem-ir-end
}

// --- carbon_impl.carbon

library "[[@TEST_NAME]]";

import Core library "prelude/parts/swap";
import library "generic";

class C {
  impl as Core.Swap {
    fn Op(unused ref self, unused ref other: Self) {}
  }
}

fn Test(ref a: C, ref b: C) {
  SwapAny(ref a, ref b);
}

// --- use_generic.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

fn Test(ref a: Cpp.ns.Adl, ref b: Cpp.ns.Adl, ref t: Cpp.ns.Tag,
        ref u: Cpp.ns.Tag) {
  //@dump-sem-ir-begin
  SwapAny(ref a, ref b);
  //@dump-sem-ir-end
  SwapAny(ref t, ref u);
}

// --- fail_member_only.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// A member `swap` is not consulted.
fn Test(ref a: Cpp.ns.MemberOnly, ref b: Cpp.ns.MemberOnly) {
  // CHECK:STDERR:        ╭─┤ fail_member_only.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   SwapAny(ref a, ref b);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.ns.MemberOnly` into type implementing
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
  SwapAny(ref a, ref b);
}

// --- fail_no_swap.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

fn Test(ref a: Cpp.ns.NoSwap, ref b: Cpp.ns.NoSwap) {
  // CHECK:STDERR:        ╭─┤ fail_no_swap.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   SwapAny(ref a, ref b);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.ns.NoSwap` into type implementing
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
  SwapAny(ref a, ref b);
}

// --- fail_ambiguous.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

fn Test(ref a: Cpp.ns.Ambiguous, ref b: Cpp.ns.Ambiguous) {
  // CHECK:STDERR:        ╭─┤ fail_ambiguous.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   SwapAny(ref a, ref b);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.ns.Ambiguous` into type implementing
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
  SwapAny(ref a, ref b);
}

// --- fail_deleted.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// One error, for the deleted function.
fn Test(ref a: Cpp.del.Deleted, ref b: Cpp.del.Deleted) {
  // CHECK:STDERR:        ╭─┤ fail_deleted.carbon:[[@LINE+18]]:23
  // CHECK:STDERR: ->     │   SwapAny(ref a, ref b);
  // CHECK:STDERR:        ·                       ┳
  // CHECK:STDERR:        ·                       ┗━━┫ error: call to deleted function 'swap'
  // CHECK:STDERR:        ·                          ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./types.h
  // CHECK:STDERR:        │ void swap(Deleted& a, Deleted& b) = delete;
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function has been explicitly deleted [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ generic.carbon
  // CHECK:STDERR:        │ fn SwapAny[T: Core.Swap](ref a: T, ref b: T) {
  // CHECK:STDERR:        ·    ───┬───
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  SwapAny(ref a, ref b);
}

// --- fail_incomplete.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// An incomplete type does not implement `Core.Swap`, although a `swap` for it
// exists. The witness build does not diagnose the incompleteness.
fn Test(a: Cpp.ns.Incomplete*, b: Cpp.ns.Incomplete*) {
  // CHECK:STDERR:        ╭─┤ fail_incomplete.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   SwapAny(ref *a, ref *b);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.ns.Incomplete` into type implementing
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
  SwapAny(ref *a, ref *b);
}

// --- fail_todo_non_void.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// `Core.Swap.Op` returns `()`, so a `swap` that returns a value is not used,
// and the type does not implement `Core.Swap`. TODO: Use it and discard the
// result, as `std::ranges::swap` does.
fn Test(ref a: Cpp.ns.NonVoid, ref b: Cpp.ns.NonVoid) {
  // CHECK:STDERR:        ╭─┤ fail_todo_non_void.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   SwapAny(ref a, ref b);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.ns.NonVoid` into type implementing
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
  SwapAny(ref a, ref b);
}

// CHECK:STDOUT: --- adl.carbon = $adl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Adl: type = class_type @Adl [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Swap.type: type = facet_type <@Swap> [concrete]
// CHECK:STDOUT:   %Self.6d7: %Swap.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %Swap.WithSelf.Op.type.51d: type = fn_type @Swap.WithSelf.Op, @Swap.WithSelf(%Self.6d7) [symbolic]
// CHECK:STDOUT:   %Swap.WithSelf.Op.586: %Swap.WithSelf.Op.type.51d = struct_value () [symbolic]
// CHECK:STDOUT:   %Swap.assoc_type: type = assoc_entity_type @Swap [concrete]
// CHECK:STDOUT:   %assoc0.bf3: %Swap.assoc_type = assoc_entity element0, imports.%Core.Op.3f3 [concrete]
// CHECK:STDOUT:   %swap.type.40fede.1: type = fn_type @swap.1 [concrete]
// CHECK:STDOUT:   %swap.462d58.1: %swap.type.40fede.1 = struct_value () [concrete]
// CHECK:STDOUT:   %swap__carbon_thunk.type.7bf792.1: type = fn_type @swap__carbon_thunk.1 [concrete]
// CHECK:STDOUT:   %swap__carbon_thunk.ecba6b.1: %swap__carbon_thunk.type.7bf792.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Op.type.ca6261.1: type = fn_type @Op.1 [concrete]
// CHECK:STDOUT:   %Op.743f40.1: %Op.type.ca6261.1 = struct_value () [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %custom_witness.a77876.1: <witness> = custom_witness (%Op.743f40.1), @Swap [concrete]
// CHECK:STDOUT:   %Swap.facet.d80: %Swap.type = facet_value %Adl, (%custom_witness.a77876.1) [concrete]
// CHECK:STDOUT:   %Swap.WithSelf.Op.type.285: type = fn_type @Swap.WithSelf.Op, @Swap.WithSelf(%Swap.facet.d80) [concrete]
// CHECK:STDOUT:   %.d34: type = fn_type_with_self_type %Swap.WithSelf.Op.type.285, %Swap.facet.d80 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Swap = %Core.Swap
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Swap: type = import_ref Core//prelude/parts/swap, Swap, loaded [concrete = constants.%Swap.type]
// CHECK:STDOUT:   %Core.import_ref.89e: %Swap.assoc_type = import_ref Core//prelude/parts/swap, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc0.bf3]
// CHECK:STDOUT:   %Core.Op.3f3: @Swap.WithSelf.%Swap.WithSelf.Op.type (%Swap.WithSelf.Op.type.51d) = import_ref Core//prelude/parts/swap, Op, loaded [symbolic = @Swap.WithSelf.%Swap.WithSelf.Op (constants.%Swap.WithSelf.Op.586)]
// CHECK:STDOUT:   %swap.decl.11f6cd.1: %swap.type.40fede.1 = fn_decl @swap.1 [concrete = constants.%swap.462d58.1] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %swap__carbon_thunk.decl.9c9550.1: %swap__carbon_thunk.type.7bf792.1 = fn_decl @swap__carbon_thunk.1 [concrete = constants.%swap__carbon_thunk.ecba6b.1] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/parts/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Namespace(%a.param: ref %Adl, %b.param: ref %Adl) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: ref %Adl = name_ref a, %a
// CHECK:STDOUT:   %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Swap.ref: type = name_ref Swap, imports.%Core.Swap [concrete = constants.%Swap.type]
// CHECK:STDOUT:   %Op.ref.loc9_15: %Swap.assoc_type = name_ref Op, imports.%Core.import_ref.89e [concrete = constants.%assoc0.bf3]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.d34 = impl_witness_access constants.%custom_witness.a77876.1, element0 [concrete = constants.%Op.743f40.1]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %b.ref: ref %Adl = name_ref b, %b
// CHECK:STDOUT:   %.loc9: %Adl = ref_tag %b.ref
// CHECK:STDOUT:   %Op.ref.loc9_25: %swap.type.40fede.1 = name_ref Op, imports.%swap.decl.11f6cd.1 [concrete = constants.%swap.462d58.1]
// CHECK:STDOUT:   %swap__carbon_thunk.call: init %empty_tuple.type = call imports.%swap__carbon_thunk.decl.9c9550.1(%a.ref, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- friend_and_member.carbon = $friend_and_member
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Both.d8e: type = class_type @Both.1 [concrete]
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
// CHECK:STDOUT:   %custom_witness.a77: <witness> = custom_witness (%Op), @Swap [concrete]
// CHECK:STDOUT:   %Swap.facet.5b2: %Swap.type = facet_value %Both.d8e, (%custom_witness.a77) [concrete]
// CHECK:STDOUT:   %Swap.WithSelf.Op.type.bc4: type = fn_type @Swap.WithSelf.Op, @Swap.WithSelf(%Swap.facet.5b2) [concrete]
// CHECK:STDOUT:   %.d1a: type = fn_type_with_self_type %Swap.WithSelf.Op.type.bc4, %Swap.facet.5b2 [concrete]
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
// CHECK:STDOUT: fn @Both.loc8(%a.param: ref %Both.d8e, %b.param: ref %Both.d8e) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: ref %Both.d8e = name_ref a, %a
// CHECK:STDOUT:   %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Swap.ref: type = name_ref Swap, imports.%Core.Swap [concrete = constants.%Swap.type]
// CHECK:STDOUT:   %Op.ref.loc10_15: %Swap.assoc_type = name_ref Op, imports.%Core.import_ref.89e [concrete = constants.%assoc0.bf3]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.d1a = impl_witness_access constants.%custom_witness.a77, element0 [concrete = constants.%Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %b.ref: ref %Both.d8e = name_ref b, %b
// CHECK:STDOUT:   %.loc10: %Both.d8e = ref_tag %b.ref
// CHECK:STDOUT:   %Op.ref.loc10_25: %swap.type = name_ref Op, imports.%swap.decl [concrete = constants.%swap]
// CHECK:STDOUT:   %swap__carbon_thunk.call: init %empty_tuple.type = call imports.%swap__carbon_thunk.decl(%a.ref, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- use_generic.carbon = $use_generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Adl: type = class_type @Adl [concrete]
// CHECK:STDOUT:   %Tag: type = class_type @Tag [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %SwapAny.type: type = fn_type @SwapAny [concrete]
// CHECK:STDOUT:   %SwapAny: %SwapAny.type = struct_value () [concrete]
// CHECK:STDOUT:   %Swap.type: type = facet_type <@Swap> [concrete]
// CHECK:STDOUT:   %Op.type.ca6261.1: type = fn_type @Op.1 [concrete]
// CHECK:STDOUT:   %Op.743f40.1: %Op.type.ca6261.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.a77876.1: <witness> = custom_witness (%Op.743f40.1), @Swap [concrete]
// CHECK:STDOUT:   %Swap.facet.d80: %Swap.type = facet_value %Adl, (%custom_witness.a77876.1) [concrete]
// CHECK:STDOUT:   %SwapAny.specific_fn.775: <specific function> = specific_function %SwapAny, @SwapAny(%Swap.facet.d80) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.SwapAny: %SwapAny.type = import_ref Main//generic, SwapAny, loaded [concrete = constants.%SwapAny]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test(%a.param: ref %Adl, %b.param: ref %Adl, %t.param: ref %Tag, %u.param: ref %Tag) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %SwapAny.ref.loc10: %SwapAny.type = name_ref SwapAny, imports.%Main.SwapAny [concrete = constants.%SwapAny]
// CHECK:STDOUT:   %a.ref: ref %Adl = name_ref a, %a
// CHECK:STDOUT:   %.loc10_11: %Adl = ref_tag %a.ref
// CHECK:STDOUT:   %b.ref: ref %Adl = name_ref b, %b
// CHECK:STDOUT:   %.loc10_18: %Adl = ref_tag %b.ref
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Swap.facet.loc10_23.1: %Swap.type = facet_value constants.%Adl, (constants.%custom_witness.a77876.1) [concrete = constants.%Swap.facet.d80]
// CHECK:STDOUT:   %.loc10_23.1: %Swap.type = converted constants.%Adl, %Swap.facet.loc10_23.1 [concrete = constants.%Swap.facet.d80]
// CHECK:STDOUT:   %Swap.facet.loc10_23.2: %Swap.type = facet_value constants.%Adl, (constants.%custom_witness.a77876.1) [concrete = constants.%Swap.facet.d80]
// CHECK:STDOUT:   %.loc10_23.2: %Swap.type = converted constants.%Adl, %Swap.facet.loc10_23.2 [concrete = constants.%Swap.facet.d80]
// CHECK:STDOUT:   %Swap.facet.loc10_23.3: %Swap.type = facet_value constants.%Adl, (constants.%custom_witness.a77876.1) [concrete = constants.%Swap.facet.d80]
// CHECK:STDOUT:   %.loc10_23.3: %Swap.type = converted constants.%Adl, %Swap.facet.loc10_23.3 [concrete = constants.%Swap.facet.d80]
// CHECK:STDOUT:   %Swap.facet.loc10_23.4: %Swap.type = facet_value constants.%Adl, (constants.%custom_witness.a77876.1) [concrete = constants.%Swap.facet.d80]
// CHECK:STDOUT:   %.loc10_23.4: %Swap.type = converted constants.%Adl, %Swap.facet.loc10_23.4 [concrete = constants.%Swap.facet.d80]
// CHECK:STDOUT:   %SwapAny.specific_fn.loc10: <specific function> = specific_function %SwapAny.ref.loc10, @SwapAny(constants.%Swap.facet.d80) [concrete = constants.%SwapAny.specific_fn.775]
// CHECK:STDOUT:   %SwapAny.call.loc10: init %empty_tuple.type = call %SwapAny.specific_fn.loc10(%a.ref, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
