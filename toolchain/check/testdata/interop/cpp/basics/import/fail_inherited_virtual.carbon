// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/basics/import/fail_inherited_virtual.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/basics/import/fail_inherited_virtual.carbon

// --- root.h
#ifndef ROOT_H_
#define ROOT_H_
struct Root {
  // CHECK:STDERR:        ╷ ╭── imported from: fail_todo_inherited_virtual.carbon [InImport]
  // CHECK:STDERR:        │ ├── included from: layer.carbon [InCppInclude]
  // CHECK:STDERR:        ├─┤ ./root.h:[[@LINE+9]]:15
  // CHECK:STDERR: ->     │   virtual int Id() { return 4; }
  // CHECK:STDERR:        ·               ┳
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual int Id() { return 4; }
};
inline int Read(Root& x) { return x.Id(); }
#endif

// --- layer.carbon
library "layer";
import Cpp library "root.h";

base class Layer(T: type) {
  extend base: Cpp.Root;
  var field: T;
}

// --- fail_todo_inherited_virtual.carbon
library "client";
import Cpp library "root.h";
import library "layer";

// Conversion to Root& completes Layer(i32) in this file. Importing the
// inherited method currently fails with independent C++ syntax trees.
fn Inspect(ref x: Layer(i32)) -> i32 { return Cpp.Read(ref x); }
