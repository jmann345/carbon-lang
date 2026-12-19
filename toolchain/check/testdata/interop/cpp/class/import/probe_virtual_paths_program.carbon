// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/import/probe_virtual_paths_program.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/import/probe_virtual_paths_program.carbon

// --- paths.h

struct V { int v; };
struct L : virtual V { int l; };
struct R : virtual V { int r; };
struct D : private L, public R { int d; };
struct E : D { int e; };

inline auto TheE() -> E* _Nonnull {
  static E e;
  e.v = 5;
  return &e;
}

inline auto MakeE(int v) -> E {
  E e;
  e.v = v;
  return e;
}

// --- fail_program.carbon

library "[[@TEST_NAME]]";

import Cpp library "paths.h";

fn ReadValue(e: Cpp.E) -> i32 {
  return e.v;
}

fn A() -> i32 {
  let e: Cpp.E* = Cpp.TheE();
  let ev: Cpp.V* = e;
  return ev->v;
}

fn B() -> i32 {
  let e: Cpp.E* = Cpp.TheE();
  let d: Cpp.D* = e;
  let dv: Cpp.V* = d;
  return dv->v;
}

fn C() -> i32 {
  let e: Cpp.E* = Cpp.TheE();
  let r: Cpp.R* = e;
  let rv: Cpp.V* = r;
  return rv->v;
}

fn C2() -> i32 {
  let e: Cpp.E* = Cpp.TheE();
  let r: Cpp.R* = e;
  return r->r;
}

fn F() -> i32 {
  let e: Cpp.E* = Cpp.TheE();
  return e->v;
}

fn F2() -> i32 {
  let e: Cpp.E* = Cpp.TheE();
  return e->d;
}

fn F3() -> i32 {
  let e: Cpp.E* = Cpp.TheE();
  return e->e;
}

fn G() -> i32 {
  let e: Cpp.E* = Cpp.TheE();
  return ReadValue(*e);
}

fn H() -> i32 {
  return Cpp.MakeE(9).v;
}
