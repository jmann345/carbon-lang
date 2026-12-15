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
  SwapAny(ref a, ref b);
}

// --- fail_no_swap.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

fn Test(ref a: Cpp.ns.NoSwap, ref b: Cpp.ns.NoSwap) {
  SwapAny(ref a, ref b);
}

// --- fail_ambiguous.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

fn Test(ref a: Cpp.ns.Ambiguous, ref b: Cpp.ns.Ambiguous) {
  SwapAny(ref a, ref b);
}

// --- fail_deleted.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// One error, for the deleted function.
fn Test(ref a: Cpp.del.Deleted, ref b: Cpp.del.Deleted) {
  SwapAny(ref a, ref b);
}

// --- fail_incomplete.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// An incomplete type does not implement `Core.Swap`, although a `swap` for it
// exists. The witness build does not diagnose the incompleteness.
fn Test(a: Cpp.ns.Incomplete*, b: Cpp.ns.Incomplete*) {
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
  SwapAny(ref a, ref b);
}
