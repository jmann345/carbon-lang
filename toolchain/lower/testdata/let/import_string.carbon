// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/let/import_string.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/let/import_string.carbon

// A file-scope `let` of type `str` with a constant initializer is a constant
// whose `string_literal` refers to the library's string literal values. A file
// that imports it copies the string into its own values and emits its own copy
// of the bytes.

// --- lib.carbon

library "[[@TEST_NAME]]";

let greeting: str = "abc";
let pair: (str, i32) = ("xy", 5);

// --- use.carbon

library "[[@TEST_NAME]]";

import library "lib";

fn F(s: str);

fn UseGreeting() -> i64 {
  F(greeting);
  return greeting.Size();
}

fn UsePair() {
  F(pair.0);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'lib.carbon'
// CHECK:STDOUT: source_filename = "lib.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [4 x i8] c"abc\00", align 1
// CHECK:STDOUT: @1 = private unnamed_addr constant [3 x i8] c"xy\00", align 1
// CHECK:STDOUT: @_Cgreeting.Main = constant ptr @String.val.38a.greeting
// CHECK:STDOUT: @String.val.38a.greeting = internal constant { ptr, i64 } { ptr @0, i64 3 }
// CHECK:STDOUT: @_Cpair.Main = constant ptr @tuple.9ab.pair
// CHECK:STDOUT: @String.val.73c.pair = internal constant { ptr, i64 } { ptr @1, i64 2 }
// CHECK:STDOUT: @tuple.9ab.pair = internal constant { ptr, i32 } { ptr @String.val.73c.pair, i32 5 }
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !11 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !9 = !{null}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !4, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !12 = !DILocation(line: 0, scope: !11)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use.carbon'
// CHECK:STDOUT: source_filename = "use.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [4 x i8] c"abc\00", align 1
// CHECK:STDOUT: @1 = private unnamed_addr constant [3 x i8] c"xy\00", align 1
// CHECK:STDOUT: @String.val.38a.greeting.ref.loc9 = internal constant { ptr, i64 } { ptr @0, i64 3 }
// CHECK:STDOUT: @String.val.73c.tuple.elem0 = internal constant { ptr, i64 } { ptr @1, i64 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CF.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CUseGreeting.Main() #0 !dbg !22 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Main(ptr @String.val.38a.greeting.ref.loc9), !dbg !25
// CHECK:STDOUT:   %String.Size.call = call i64 @_CSize.String.Core(ptr @String.val.38a.greeting.ref.loc9), !dbg !26
// CHECK:STDOUT:   ret i64 %String.Size.call, !dbg !27
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @_CSize.String.Core(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUsePair.Main() #0 !dbg !28 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Main(ptr @String.val.73c.tuple.elem0), !dbg !29
// CHECK:STDOUT:   ret void, !dbg !30
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!14}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !{null}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !13 = !DIFile(filename: "use.carbon", directory: "")
// CHECK:STDOUT: !14 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !13, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !18 = !{!6}
// CHECK:STDOUT: !19 = !DISubroutineType(types: !18)
// CHECK:STDOUT: !22 = distinct !DISubprogram(name: "UseGreeting", linkageName: "_CUseGreeting.Main", scope: null, file: !13, line: 8, type: !19, spFlags: DISPFlagDefinition, unit: !14)
// CHECK:STDOUT: !25 = !DILocation(line: 9, column: 3, scope: !22)
// CHECK:STDOUT: !26 = !DILocation(line: 10, column: 10, scope: !22)
// CHECK:STDOUT: !27 = !DILocation(line: 10, column: 3, scope: !22)
// CHECK:STDOUT: !28 = distinct !DISubprogram(name: "UsePair", linkageName: "_CUsePair.Main", scope: null, file: !13, line: 13, type: !10, spFlags: DISPFlagDefinition, unit: !14)
// CHECK:STDOUT: !29 = !DILocation(line: 14, column: 3, scope: !28)
// CHECK:STDOUT: !30 = !DILocation(line: 13, column: 1, scope: !28)
// CHECK:STDOUT:
