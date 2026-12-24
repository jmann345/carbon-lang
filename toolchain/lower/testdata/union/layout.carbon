// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/union/layout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/union/layout.carbon

// The lowered storage and stores follow the layout rule: `Wide` is
// `[8 x i8]` aligned to 8 with both fields stored at offset 0; `Odd` is
// `[4 x i8]` aligned to 2.

// --- wide.carbon
library "[[@TEST_NAME]]";

union Wide {
  var lo: i32;
  var both: i64;
}

fn UseWide() -> i32 {
  var w: Wide;
  w.both = 5;
  w.lo = 7;
  return w.lo;
}

// --- odd.carbon
library "[[@TEST_NAME]]";

union Odd {
  var a: i8;
  var b: i16;
  var c: array(i8, 3);
}

fn UseOdd() -> i16 {
  var o: Odd;
  o.b = 3;
  return o.b;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'wide.carbon'
// CHECK:STDOUT: source_filename = "wide.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseWide.Main() #0 !dbg !10 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %w.var = alloca [8 x i8], align 8, !dbg !13
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %w.var), !dbg !13
// CHECK:STDOUT:   %.loc10_4.both = getelementptr inbounds nuw i8, ptr %w.var, i64 0, !dbg !15
// CHECK:STDOUT:   store i64 5, ptr %.loc10_4.both, align 8, !dbg !15
// CHECK:STDOUT:   %.loc11_4.lo = getelementptr inbounds nuw i8, ptr %w.var, i64 0, !dbg !16
// CHECK:STDOUT:   store i32 7, ptr %.loc11_4.lo, align 4, !dbg !16
// CHECK:STDOUT:   %.loc12_11.1.lo = getelementptr inbounds nuw i8, ptr %w.var, i64 0, !dbg !17
// CHECK:STDOUT:   %.loc12_11.2 = load i32, ptr %.loc12_11.1.lo, align 4, !dbg !17
// CHECK:STDOUT:   ret i32 %.loc12_11.2, !dbg !18
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "wide.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !{!6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = distinct !DISubprogram(name: "UseWide", linkageName: "_CUseWide.Main", scope: null, file: !4, line: 8, type: !9, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !13 = !DILocation(line: 9, column: 3, scope: !10)
// CHECK:STDOUT: !15 = !DILocation(line: 10, column: 3, scope: !10)
// CHECK:STDOUT: !16 = !DILocation(line: 11, column: 3, scope: !10)
// CHECK:STDOUT: !17 = !DILocation(line: 12, column: 10, scope: !10)
// CHECK:STDOUT: !18 = !DILocation(line: 12, column: 3, scope: !10)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'odd.carbon'
// CHECK:STDOUT: source_filename = "odd.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i16 @_CUseOdd.Main() #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca [4 x i8], align 2, !dbg !28
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !28
// CHECK:STDOUT:   %.loc11_4.b = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !30
// CHECK:STDOUT:   store i16 3, ptr %.loc11_4.b, align 2, !dbg !30
// CHECK:STDOUT:   %.loc12_11.1.b = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !31
// CHECK:STDOUT:   %.loc12_11.2 = load i16, ptr %.loc12_11.1.b, align 2, !dbg !31
// CHECK:STDOUT:   ret i16 %.loc12_11.2, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!20}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !19 = !DIFile(filename: "odd.carbon", directory: "")
// CHECK:STDOUT: !20 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !19, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 16, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !{!22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "UseOdd", linkageName: "_CUseOdd.Main", scope: null, file: !19, line: 9, type: !24, spFlags: DISPFlagDefinition, unit: !20)
// CHECK:STDOUT: !28 = !DILocation(line: 10, column: 3, scope: !25)
// CHECK:STDOUT: !30 = !DILocation(line: 11, column: 3, scope: !25)
// CHECK:STDOUT: !31 = !DILocation(line: 12, column: 10, scope: !25)
// CHECK:STDOUT: !32 = !DILocation(line: 12, column: 3, scope: !25)
// CHECK:STDOUT:
