// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --no-debug-info
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/function/declaration/incomplete_param.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/function/declaration/incomplete_param.carbon

// --- library.carbon

library "[[@TEST_NAME]]";

class Param { var n: i32; }
class Result {
  // These return an object in place, through a parameter in LLVM IR.
  fn TakesClass(p: Param) -> Self;
  fn TakesTuple(p: (i32, i32)) -> Self;
  var a: i32;
  var b: i32;
  var c: i32;
}

// --- use_library.carbon

library "[[@TEST_NAME]]";

import library "library";

fn Take[T: type](unused t: T) {}

// This completes the class to find the functions, but it calls none of them. So
// the types of their parameters are not complete here.
fn NameFunctions() {
  Take(Result.TakesClass);
  Take(Result.TakesTuple);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'library.carbon'
// CHECK:STDOUT: source_filename = "library.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CTakesClass.Result.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CTakesTuple.Result.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use_library.carbon'
// CHECK:STDOUT: source_filename = "use_library.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CNameFunctions.Main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CTake.Main.d150926ce4d0ad21()
// CHECK:STDOUT:   call void @_CTake.Main.d150926ce4d0ad21()
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CTakesClass.Result.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CTakesTuple.Result.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CTake.Main.d150926ce4d0ad21() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CTake.Main.d150926ce4d0ad21, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
