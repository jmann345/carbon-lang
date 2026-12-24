// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/operators/overloaded_assign.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/operators/overloaded_assign.carbon

class Counter {
  var n: i32;
}

impl Counter as Core.AssignWith(i32) {
  fn Op(ref self, other: i32) { self.n = other; }
}

// Calls `Op`.
fn Set(ref c: Counter, n: i32) {
  c = n;
}

// Stores the fields directly: `Counter` has no impl for a struct literal.
fn Reset(ref c: Counter) {
  c = {.n = 0};
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'overloaded_assign.carbon'
// CHECK:STDOUT: source_filename = "overloaded_assign.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Counter.val.loc28_5.2 = internal constant { i32 } zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Counter.Main:AssignWith.55456748a8a2eb70.Core"(ptr %self, i32 %other) #0 !dbg !12 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc18.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !17
// CHECK:STDOUT:   store i32 %other, ptr %.loc18.n, align 4, !dbg !17
// CHECK:STDOUT:   ret void, !dbg !19
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CSet.Main(ptr %c, i32 %n) #0 !dbg !21 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.Counter.Main:AssignWith.55456748a8a2eb70.Core"(ptr %c, i32 %n), !dbg !26
// CHECK:STDOUT:   ret void, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CReset.Main(ptr %c) #0 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc28_5.1.assign.temp = alloca { i32 }, align 4, !dbg !33
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc28_5.1.assign.temp), !dbg !33
// CHECK:STDOUT:   %.loc28_14.3.n = getelementptr inbounds nuw i8, ptr %.loc28_5.1.assign.temp, i64 0, !dbg !34
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc28_5.1.assign.temp, ptr align 4 @Counter.val.loc28_5.2, i64 4, i1 false), !dbg !33
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %c, ptr align 4 %.loc28_5.1.assign.temp, i64 4, i1 false), !dbg !33
// CHECK:STDOUT:   ret void, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "overloaded_assign.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{null, !7, !6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{null, !7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Counter.Main:AssignWith.55456748a8a2eb70.Core", scope: null, file: !4, line: 18, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !20)
// CHECK:STDOUT: !13 = !DILocalVariable(arg: 1, scope: !12, type: !7)
// CHECK:STDOUT: !14 = !DILocalVariable(arg: 2, scope: !12, type: !6)
// CHECK:STDOUT: !17 = !DILocation(line: 18, column: 33, scope: !12)
// CHECK:STDOUT: !19 = !DILocation(line: 18, column: 3, scope: !12)
// CHECK:STDOUT: !20 = !{!13, !14}
// CHECK:STDOUT: !21 = distinct !DISubprogram(name: "Set", linkageName: "_CSet.Main", scope: null, file: !4, line: 22, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !29)
// CHECK:STDOUT: !22 = !DILocalVariable(arg: 1, scope: !21, type: !7)
// CHECK:STDOUT: !23 = !DILocalVariable(arg: 2, scope: !21, type: !6)
// CHECK:STDOUT: !26 = !DILocation(line: 23, column: 3, scope: !21)
// CHECK:STDOUT: !28 = !DILocation(line: 22, column: 1, scope: !21)
// CHECK:STDOUT: !29 = !{!22, !23}
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "Reset", linkageName: "_CReset.Main", scope: null, file: !4, line: 27, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !36)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 1, scope: !30, type: !7)
// CHECK:STDOUT: !33 = !DILocation(line: 28, column: 3, scope: !30)
// CHECK:STDOUT: !34 = !DILocation(line: 28, column: 7, scope: !30)
// CHECK:STDOUT: !35 = !DILocation(line: 27, column: 1, scope: !30)
// CHECK:STDOUT: !36 = !{!31}
// CHECK:STDOUT:
