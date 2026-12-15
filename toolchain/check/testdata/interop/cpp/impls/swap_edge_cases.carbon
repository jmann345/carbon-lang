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
  SwapAny(ref x, ref y);
}

// --- fail_deleted_then_recover.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "edge.h";

fn Test(ref x: Cpp.del.DelInt, ref y: Cpp.del.DelInt,
        ref p: Cpp.n.Plain, ref q: Cpp.n.Plain) {
  SwapAny(ref x, ref y);
  SwapAny(ref p, ref q);
}
