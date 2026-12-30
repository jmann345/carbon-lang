// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/global/aligned_constant.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/global/aligned_constant.carbon

// --- block.h

struct alignas(64) Block { int n; };
static_assert(sizeof(Block) == 64 && alignof(Block) == 64);
static_assert(!__is_empty(Block));

// --- aligned_constant.carbon

library "[[@TEST_NAME]]";

import Cpp library "block.h";

// The zero-length array preserves Block's alignment. No Block object
// needs to be constructed. Both integers still have live storage.

class Row {
  var first: i32;
  var boundary: array(Cpp.Block, 0);
  var last: i32;
}

alias Single = {.first = 17, .boundary = (), .last = 25} as Row;
alias Rows = ({.first = 5, .boundary = (), .last = 11},
              {.first = 7, .boundary = (), .last = 31}) as array(Row, 2);

// Pass the entire row by value before any field projection.
fn Sum(row: Row) -> i32 {
  return row.first + row.last;
}

fn Use() -> i32 {
  return Sum(Single);
}

// Keep both elements addressable even before optimization.
fn ReadAt(i: i32) -> i32 {
  return Rows[i].last;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'aligned_constant.carbon'
// CHECK:STDOUT: source_filename = "aligned_constant.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Row.val.997 = internal constant <{ <{ i32, [60 x i8] }>, [0 x [64 x i8]], i32, [60 x i8] }> <{ <{ i32, [60 x i8] }> <{ i32 17, [60 x i8] zeroinitializer }>, [0 x [64 x i8]] zeroinitializer, i32 25, [60 x i8] zeroinitializer }>, align 64
// CHECK:STDOUT: @array.553 = internal constant [2 x <{ <{ i32, [60 x i8] }>, [0 x [64 x i8]], i32, [60 x i8] }>] [<{ <{ i32, [60 x i8] }>, [0 x [64 x i8]], i32, [60 x i8] }> <{ <{ i32, [60 x i8] }> <{ i32 5, [60 x i8] zeroinitializer }>, [0 x [64 x i8]] zeroinitializer, i32 11, [60 x i8] zeroinitializer }>, <{ <{ i32, [60 x i8] }>, [0 x [64 x i8]], i32, [60 x i8] }> <{ <{ i32, [60 x i8] }> <{ i32 7, [60 x i8] zeroinitializer }>, [0 x [64 x i8]] zeroinitializer, i32 31, [60 x i8] zeroinitializer }>], align 64
// CHECK:STDOUT: @Row.val.997.loc25 = internal constant <{ <{ i32, [60 x i8] }>, [0 x [64 x i8]], i32, [60 x i8] }> <{ <{ i32, [60 x i8] }> <{ i32 17, [60 x i8] zeroinitializer }>, [0 x [64 x i8]] zeroinitializer, i32 25, [60 x i8] zeroinitializer }>, align 64
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSum.Main(ptr %row) #0 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_13.1.first = getelementptr inbounds nuw i8, ptr %row, i64 0, !dbg !19
// CHECK:STDOUT:   %.loc21_13.2 = load i32, ptr %.loc21_13.1.first, align 4, !dbg !19
// CHECK:STDOUT:   %.loc21_25.1.last = getelementptr inbounds nuw i8, ptr %row, i64 64, !dbg !20
// CHECK:STDOUT:   %.loc21_25.2 = load i32, ptr %.loc21_25.1.last, align 4, !dbg !20
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc21_13.2, %.loc21_25.2, !dbg !19
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !21
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !23 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Sum.call = call i32 @_CSum.Main(ptr @Row.val.997.loc25), !dbg !27
// CHECK:STDOUT:   ret i32 %Sum.call, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadAt.Main(i32 %i) #0 !dbg !29 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc30_16.1 = sext i32 %i to i64, !dbg !34
// CHECK:STDOUT:   %.loc30_16.1.array.index = getelementptr inbounds [128 x i8], ptr @array.553, i64 %.loc30_16.1, !dbg !34
// CHECK:STDOUT:   %.loc30_17.1.last = getelementptr inbounds nuw i8, ptr %.loc30_16.1.array.index, i64 64, !dbg !34
// CHECK:STDOUT:   %.loc30_17.2 = load i32, ptr %.loc30_17.1.last, align 4, !dbg !34
// CHECK:STDOUT:   ret i32 %.loc30_17.2, !dbg !36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!38, !39, !40, !41, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!46}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "aligned_constant.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!6, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!6, !6}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum.Main", scope: null, file: !4, line: 20, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !22)
// CHECK:STDOUT: !15 = !DILocalVariable(arg: 1, scope: !14, type: !7)
// CHECK:STDOUT: !19 = !DILocation(line: 21, column: 10, scope: !14)
// CHECK:STDOUT: !20 = !DILocation(line: 21, column: 22, scope: !14)
// CHECK:STDOUT: !21 = !DILocation(line: 21, column: 3, scope: !14)
// CHECK:STDOUT: !22 = !{!15}
// CHECK:STDOUT: !23 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !4, line: 24, type: !11, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !27 = !DILocation(line: 25, column: 10, scope: !23)
// CHECK:STDOUT: !28 = !DILocation(line: 25, column: 3, scope: !23)
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "ReadAt", linkageName: "_CReadAt.Main", scope: null, file: !4, line: 29, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !37)
// CHECK:STDOUT: !30 = !DILocalVariable(arg: 1, scope: !29, type: !6)
// CHECK:STDOUT: !34 = !DILocation(line: 30, column: 10, scope: !29)
// CHECK:STDOUT: !36 = !DILocation(line: 30, column: 3, scope: !29)
// CHECK:STDOUT: !37 = !{!30}
// CHECK:STDOUT: !38 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !39 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !40 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !41 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !42 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !43 = !{!"omnipotent char", !42, i64 0}
// CHECK:STDOUT: !44 = !{!"int", !43, i64 0}
// CHECK:STDOUT: !45 = !{!"__libc_errno", !44, i64 0}
// CHECK:STDOUT: !46 = !{!45, !44, i64 0}
// CHECK:STDOUT:
