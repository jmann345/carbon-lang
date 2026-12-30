// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/slice/write_through.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/slice/write_through.carbon

fn Write(s: Core.Slice(i32), i: i64) {
  s[i] = 5;
}

fn Read(s: Core.Slice(i32)) -> i32 {
  return s[1];
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'write_through.carbon'
// CHECK:STDOUT: source_filename = "write_through.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [53 x i8] c"carbon: Core.Slice index out of bounds; terminating\0A\00", align 1
// CHECK:STDOUT: @1 = private unnamed_addr constant [62 x i8] c"carbon: Core.Slice.Subslice range out of bounds; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon = internal constant { ptr, i64 } { ptr @0, i64 52 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CWrite.Main(ptr %s, i64 %i) #0 !dbg !13 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.call = call ptr @"_CRef.Slice.bb44557d40faee25.Core:IndirectIndexWith.91c23f20d9f8e694.Core.3fa9c6de9f27f94e"(ptr %s, i64 %i), !dbg !18
// CHECK:STDOUT:   store i32 5, ptr %Slice.as.IndirectIndexWith.impl.Ref.call, align 4, !dbg !18
// CHECK:STDOUT:   ret void, !dbg !22
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRead.Main(ptr %s) #0 !dbg !24 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.call = call ptr @"_CRef.Slice.bb44557d40faee25.Core:IndirectIndexWith.91c23f20d9f8e694.Core.3fa9c6de9f27f94e"(ptr %s, i64 1), !dbg !29
// CHECK:STDOUT:   %.loc18_13 = load i32, ptr %Slice.as.IndirectIndexWith.impl.Ref.call, align 4, !dbg !29
// CHECK:STDOUT:   ret i32 %.loc18_13, !dbg !30
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CRef.Slice.bb44557d40faee25.Core:IndirectIndexWith.91c23f20d9f8e694.Core.3fa9c6de9f27f94e"(ptr %self, i64 %subscript) #0 !dbg !34 {
// CHECK:STDOUT:   %temp = alloca ptr, align 8, !dbg !49
// CHECK:STDOUT:   %temp1 = alloca ptr, align 8, !dbg !53
// CHECK:STDOUT:   %1 = icmp slt i64 %subscript, 0, !dbg !41
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !41
// CHECK:STDOUT:   br i1 %2, label %3, label %6, !dbg !41
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %4 = call i64 @_CSize.Slice.Core.3fa9c6de9f27f94e(ptr %self), !dbg !43
// CHECK:STDOUT:   %5 = icmp sge i64 %subscript, %4, !dbg !42
// CHECK:STDOUT:   br label %6, !dbg !41
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %3, %0
// CHECK:STDOUT:   %7 = phi i1 [ true, %0 ], [ %5, %3 ]
// CHECK:STDOUT:   br i1 %7, label %8, label %10, !dbg !46
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !47
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !47
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !47
// CHECK:STDOUT:   %9 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !47
// CHECK:STDOUT:   call void @abort(), !dbg !47
// CHECK:STDOUT:   br label %10, !dbg !48
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %8, %6
// CHECK:STDOUT:   %11 = call ptr @_CData.Slice.Core.3fa9c6de9f27f94e(ptr %self), !dbg !49
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !49
// CHECK:STDOUT:   store ptr %11, ptr %temp, align 8, !dbg !49
// CHECK:STDOUT:   %12 = load ptr, ptr %temp, align 8, !dbg !49
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds [4 x i8], ptr %12, i64 %subscript, !dbg !53
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp1), !dbg !53
// CHECK:STDOUT:   store ptr %ptr.offset, ptr %temp1, align 8, !dbg !53
// CHECK:STDOUT:   %13 = load ptr, ptr %temp1, align 8, !dbg !53
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c489faf8d662cf57(ptr %temp1), !dbg !53
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c489faf8d662cf57(ptr %temp), !dbg !49
// CHECK:STDOUT:   ret ptr %13, !dbg !57
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSize.Slice.Core.3fa9c6de9f27f94e(ptr %self) #0 !dbg !59 {
// CHECK:STDOUT:   %size = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !64
// CHECK:STDOUT:   %1 = load i64, ptr %size, align 8, !dbg !64
// CHECK:STDOUT:   ret i64 %1, !dbg !65
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noreturn
// CHECK:STDOUT: declare void @abort() #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CData.Slice.Core.3fa9c6de9f27f94e(ptr %self) #0 !dbg !67 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !72
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !72
// CHECK:STDOUT:   ret ptr %1, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.c489faf8d662cf57(ptr %t) #0 !dbg !76 {
// CHECK:STDOUT:   ret void, !dbg !81
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @"_CRef.Slice.bb44557d40faee25.Core:IndirectIndexWith.91c23f20d9f8e694.Core.3fa9c6de9f27f94e", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.c489faf8d662cf57, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { noreturn }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "write_through.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{null, !8, !7}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = !{!6, !8}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "Write", linkageName: "_CWrite.Main", scope: null, file: !4, line: 13, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !23)
// CHECK:STDOUT: !14 = !DILocalVariable(arg: 1, scope: !13, type: !8)
// CHECK:STDOUT: !15 = !DILocalVariable(arg: 2, scope: !13, type: !7)
// CHECK:STDOUT: !18 = !DILocation(line: 14, column: 3, scope: !13)
// CHECK:STDOUT: !20 = !{!8, !8, !7}
// CHECK:STDOUT: !21 = !DISubroutineType(types: !20)
// CHECK:STDOUT: !22 = !DILocation(line: 13, column: 1, scope: !13)
// CHECK:STDOUT: !23 = !{!14, !15}
// CHECK:STDOUT: !24 = distinct !DISubprogram(name: "Read", linkageName: "_CRead.Main", scope: null, file: !4, line: 17, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !31)
// CHECK:STDOUT: !25 = !DILocalVariable(arg: 1, scope: !24, type: !8)
// CHECK:STDOUT: !29 = !DILocation(line: 18, column: 10, scope: !24)
// CHECK:STDOUT: !30 = !DILocation(line: 18, column: 3, scope: !24)
// CHECK:STDOUT: !31 = !{!25}
// CHECK:STDOUT: !33 = !DIFile(filename: "{{.*}}/prelude/types/slice.carbon", directory: "")
// CHECK:STDOUT: !34 = distinct !DISubprogram(name: "Ref", linkageName: "_CRef.Slice.bb44557d40faee25.Core:IndirectIndexWith.91c23f20d9f8e694.Core.3fa9c6de9f27f94e", scope: null, file: !33, line: 76, type: !21, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !58)
// CHECK:STDOUT: !35 = !DILocalVariable(arg: 1, scope: !34, type: !8)
// CHECK:STDOUT: !36 = !DILocalVariable(arg: 2, scope: !34, type: !7)
// CHECK:STDOUT: !41 = !DILocation(line: 77, column: 9, scope: !34)
// CHECK:STDOUT: !42 = !DILocation(line: 77, column: 26, scope: !34)
// CHECK:STDOUT: !43 = !DILocation(line: 77, column: 39, scope: !34)
// CHECK:STDOUT: !44 = !{!7, !8}
// CHECK:STDOUT: !45 = !DISubroutineType(types: !44)
// CHECK:STDOUT: !46 = !DILocation(line: 77, column: 8, scope: !34)
// CHECK:STDOUT: !47 = !DILocation(line: 78, column: 7, scope: !34)
// CHECK:STDOUT: !48 = !DILocation(line: 77, column: 5, scope: !34)
// CHECK:STDOUT: !49 = !DILocation(line: 80, column: 27, scope: !34)
// CHECK:STDOUT: !50 = !{!8, !8}
// CHECK:STDOUT: !51 = !DISubroutineType(types: !50)
// CHECK:STDOUT: !53 = !DILocation(line: 80, column: 13, scope: !34)
// CHECK:STDOUT: !55 = !{null, !8}
// CHECK:STDOUT: !56 = !DISubroutineType(types: !55)
// CHECK:STDOUT: !57 = !DILocation(line: 80, column: 5, scope: !34)
// CHECK:STDOUT: !58 = !{!35, !36}
// CHECK:STDOUT: !59 = distinct !DISubprogram(name: "Size", linkageName: "_CSize.Slice.Core.3fa9c6de9f27f94e", scope: null, file: !33, line: 34, type: !45, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !66)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 1, scope: !59, type: !8)
// CHECK:STDOUT: !64 = !DILocation(line: 34, column: 33, scope: !59)
// CHECK:STDOUT: !65 = !DILocation(line: 34, column: 26, scope: !59)
// CHECK:STDOUT: !66 = !{!60}
// CHECK:STDOUT: !67 = distinct !DISubprogram(name: "Data", linkageName: "_CData.Slice.Core.3fa9c6de9f27f94e", scope: null, file: !33, line: 37, type: !51, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !74)
// CHECK:STDOUT: !68 = !DILocalVariable(arg: 1, scope: !67, type: !8)
// CHECK:STDOUT: !72 = !DILocation(line: 37, column: 32, scope: !67)
// CHECK:STDOUT: !73 = !DILocation(line: 37, column: 25, scope: !67)
// CHECK:STDOUT: !74 = !{!68}
// CHECK:STDOUT: !75 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !76 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.c489faf8d662cf57", scope: null, file: !75, line: 32, type: !56, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !82)
// CHECK:STDOUT: !77 = !DILocalVariable(arg: 1, scope: !76, type: !8)
// CHECK:STDOUT: !81 = !DILocation(line: 32, column: 1, scope: !76)
// CHECK:STDOUT: !82 = !{!77}
// CHECK:STDOUT:
