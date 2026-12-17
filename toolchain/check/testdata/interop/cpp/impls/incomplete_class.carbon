// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-std=c++20 --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/impls/incomplete_class.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/impls/incomplete_class.carbon

// --- uninstantiated_specialization.carbon
library "[[@TEST_NAME]]";

// Nothing instantiates these specializations before the interfaces are
// required, so the witnesses complete them first.
import Cpp inline '''c++
template <typename T>
class D {
 public:
  D();
};
using DInt = D<int>;

template <typename T>
class Ptr {
 public:
  auto operator*() const -> T&;
};
using PtrInt = Ptr<int>;

template <typename T>
class S {
 public:
  ~S();
};
using SInt = S<int>;
''';

fn NeedDefault(generic _: Core.Default) {}
fn NeedDeref(generic _: Core.CppUnsafeDeref) {}
fn NeedSubobjectDestroy(generic _: Core.SubobjectDestroy) {}
fn NeedDestroy(generic _: Core.Destroy) {}

fn F() {
  NeedDefault(Cpp.DInt);
  NeedDeref(Cpp.PtrInt);
  NeedSubobjectDestroy(Cpp.SInt);
  NeedDestroy(Cpp.SInt);
}

// --- fail_forward_declared.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
class Fwd;
''';

fn NeedDefault(generic _: Core.Default) {}
fn NeedDeref(generic _: Core.CppUnsafeDeref) {}
fn NeedSubobjectDestroy(generic _: Core.SubobjectDestroy) {}
fn NeedDestroy(generic _: Core.Destroy) {}

fn F() {
  NeedDefault(Cpp.Fwd);
  NeedDeref(Cpp.Fwd);
  NeedSubobjectDestroy(Cpp.Fwd);
  NeedDestroy(Cpp.Fwd);
}

// --- fail_ill_formed_instantiation.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
template <typename T>
class Bad {
  static_assert(sizeof(T) == 0);

 public:
  Bad();
};
using BadInt = Bad<int>;
''';

fn NeedDefault(generic _: Core.Default) {}

fn F() {
  NeedDefault(Cpp.BadInt);
}
