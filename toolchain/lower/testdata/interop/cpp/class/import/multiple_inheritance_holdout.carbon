// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/import/multiple_inheritance_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/import/multiple_inheritance_holdout.carbon

// --- bases.h

struct A { int a; };
struct B { int b; };
struct C : A, B {};
struct D : C {};

template <typename T> struct Holder { T v; };
struct TwoHolders : Holder<int>, Holder<short> {};

// --- ext.carbon

library "[[@TEST_NAME]]";

import Cpp library "bases.h";

base class Ext {
  extend base: Cpp.C;
}

// --- cross_file.carbon

library "[[@TEST_NAME]]";

import Cpp library "bases.h";
import library "ext";

fn ExtToB(p: Ext*) -> Cpp.B* {
  return p;
}

fn ReadExtB(e: Ext) -> i32 {
  return e.b;
}

// --- two_steps.carbon

library "[[@TEST_NAME]]";

import Cpp library "bases.h";

fn DToB(p: Cpp.D*) -> Cpp.B* {
  return p;
}

fn ConstCToB(p: const Cpp.C*) -> const Cpp.B* {
  return p;
}

fn CopyB(c: Cpp.C) -> Cpp.B {
  return c;
}

// --- template_bases.carbon

library "[[@TEST_NAME]]";

import Cpp library "bases.h";

fn ToIntHolder(p: Cpp.TwoHolders*) -> Cpp.Holder(i32)* {
  return p;
}

fn ToShortHolder(p: Cpp.TwoHolders*) -> Cpp.Holder(i16)* {
  return p;
}

fn ReadShort(t: Cpp.TwoHolders) -> i16 {
  return (t as Cpp.Holder(i16)).v;
}
