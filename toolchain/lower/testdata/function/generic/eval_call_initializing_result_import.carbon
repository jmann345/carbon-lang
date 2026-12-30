// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/function/generic/eval_call_initializing_result_import.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/function/generic/eval_call_initializing_result_import.carbon

// A generic of a library calls an `eval fn` whose result is initialized in a
// return slot, with an argument that depends on its parameter. The call's
// constant keeps `None` for the return slot argument when another file imports
// it, so that file can make a specific of the generic.

// --- lib.carbon

library "[[@TEST_NAME]]";

eval fn Pair(n: i32) -> (i32, i32) { return (n, n + 1); }

interface HasNumber { let Number: i32; }

fn Second[T: HasNumber](unused x: T) -> i32 { return Pair(T.Number).1; }

// --- use.carbon

library "[[@TEST_NAME]]";

import library "lib";

class Seven { extend impl as HasNumber where .Number = 7 {} }

fn Run() -> i32 { return Second({} as Seven); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'lib.carbon'
// CHECK:STDOUT: source_filename = "lib.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CPair.Main(ptr sret({ i32, i32 }) %return, i32 %n) #0 !dbg !10 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %n, 1, !dbg !16
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !17
// CHECK:STDOUT:   store i32 %n, ptr %tuple.elem0.tuple.elem, align 4, !dbg !17
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !17
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %tuple.elem1.tuple.elem, align 4, !dbg !17
// CHECK:STDOUT:   ret void, !dbg !18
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
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = distinct !DISubprogram(name: "Pair", linkageName: "_CPair.Main", scope: null, file: !4, line: 4, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !19)
// CHECK:STDOUT: !11 = !DILocalVariable(arg: 1, scope: !10, type: !6)
// CHECK:STDOUT: !16 = !DILocation(line: 4, column: 49, scope: !10)
// CHECK:STDOUT: !17 = !DILocation(line: 4, column: 45, scope: !10)
// CHECK:STDOUT: !18 = !DILocation(line: 4, column: 38, scope: !10)
// CHECK:STDOUT: !19 = !{!11}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use.carbon'
// CHECK:STDOUT: source_filename = "use.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Seven.val = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT: @Seven.val.loc8_36.1 = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !24 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_34.2.temp = alloca <{ [1 x i8] }>, align 1, !dbg !27
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc8_34.2.temp), !dbg !27
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %.loc8_34.2.temp, ptr align 1 @Seven.val.loc8_36.1, i64 0, i1 false), !dbg !27
// CHECK:STDOUT:   %Second.call = call i32 @_CSecond.Main.90527f6646cd3416(ptr @Seven.val.loc8_36.1), !dbg !28
// CHECK:STDOUT:   ret i32 %Second.call, !dbg !31
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CPair.Main(ptr sret({ i32, i32 }), i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CSecond.Main.90527f6646cd3416(ptr %x) #0 !dbg !32 {
// CHECK:STDOUT:   %temp = alloca { i32, i32 }, align 4, !dbg !37
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !37
// CHECK:STDOUT:   call void @_CPair.Main(ptr %temp, i32 7), !dbg !37
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %temp, i64 4, !dbg !37
// CHECK:STDOUT:   %1 = load i32, ptr %tuple.elem, align 4, !dbg !37
// CHECK:STDOUT:   ret i32 %1, !dbg !38
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !20 = !DIFile(filename: "use.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !{!6}
// CHECK:STDOUT: !23 = !DISubroutineType(types: !22)
// CHECK:STDOUT: !24 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !20, line: 8, type: !23, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !27 = !DILocation(line: 8, column: 33, scope: !24)
// CHECK:STDOUT: !28 = !DILocation(line: 8, column: 26, scope: !24)
// CHECK:STDOUT: !29 = !{!6, !7}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !31 = !DILocation(line: 8, column: 19, scope: !24)
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "Second", linkageName: "_CSecond.Main.90527f6646cd3416", scope: null, file: !4, line: 8, type: !30, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !39)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 1, scope: !32, type: !7)
// CHECK:STDOUT: !37 = !DILocation(line: 8, column: 54, scope: !32)
// CHECK:STDOUT: !38 = !DILocation(line: 8, column: 47, scope: !32)
// CHECK:STDOUT: !39 = !{!33}
// CHECK:STDOUT:
