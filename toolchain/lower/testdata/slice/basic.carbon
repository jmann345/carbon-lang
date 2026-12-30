// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/slice/basic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/slice/basic.carbon

// Fork (SL-1, fork/slices/plan.md §4.A): the D-SL-4 arbiter at the IR level.
// Predicted in the `Get` specific: `icmp slt i64 %i, 0`, `icmp sge i64 %i,
// %size`, an `or i1`, `br i1`, the `write` + `abort` calls in the fail block,
// and `getelementptr inbounds i32` + `load i32` on the success path; in `F`
// the `FromArray` specific stores the array address and `i64 4` into the
// slice's `{ptr, i64}` storage.

fn F() -> i32 {
  var a: array(i32, 4) = (1, 2, 3, 4);
  let s: Core.Slice(i32) = Core.Slice(i32).FromArray(&a);
  return s[1];
}

fn G(s: Core.Slice(i32), i: i64) -> i32 {
  return s[i];
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'basic.carbon'
// CHECK:STDOUT: source_filename = "basic.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @array.loc21_3 = internal constant [4 x i32] [i32 1, i32 2, i32 3, i32 4]
// CHECK:STDOUT: @0 = private unnamed_addr constant [53 x i8] c"carbon: Core.Slice index out of bounds; terminating\0A\00", align 1
// CHECK:STDOUT: @1 = private unnamed_addr constant [62 x i8] c"carbon: Core.Slice.Subslice range out of bounds; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon = internal constant { ptr, i64 } { ptr @0, i64 52 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CF.Main() #0 !dbg !13 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.var = alloca [4 x i32], align 4, !dbg !16
// CHECK:STDOUT:   %.loc22_56.1.temp = alloca { ptr, i64 }, align 8, !dbg !21
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %a.var), !dbg !16
// CHECK:STDOUT:   %.loc21_37.3.array.index = getelementptr inbounds i8, ptr %a.var, i64 0, !dbg !17
// CHECK:STDOUT:   %.loc21_37.6.array.index = getelementptr inbounds i8, ptr %a.var, i64 4, !dbg !17
// CHECK:STDOUT:   %.loc21_37.9.array.index = getelementptr inbounds i8, ptr %a.var, i64 8, !dbg !17
// CHECK:STDOUT:   %.loc21_37.12.array.index = getelementptr inbounds i8, ptr %a.var, i64 12, !dbg !17
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %a.var, ptr align 4 @array.loc21_3, i64 16, i1 false), !dbg !16
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc22_56.1.temp), !dbg !21
// CHECK:STDOUT:   call void @_CFromArray.Slice.Core.7468ebbb5c81e4e1(ptr %.loc22_56.1.temp, ptr %a.var), !dbg !21
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.call = call ptr @"_CRef.Slice.bb44557d40faee25.Core:IndirectIndexWith.91c23f20d9f8e694.Core.3fa9c6de9f27f94e"(ptr %.loc22_56.1.temp, i64 1), !dbg !26
// CHECK:STDOUT:   %.loc23_13 = load i32, ptr %Slice.as.IndirectIndexWith.impl.Ref.call, align 4, !dbg !26
// CHECK:STDOUT:   ret i32 %.loc23_13, !dbg !29
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CG.Main(ptr %s, i64 %i) #0 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.call = call ptr @"_CRef.Slice.bb44557d40faee25.Core:IndirectIndexWith.91c23f20d9f8e694.Core.3fa9c6de9f27f94e"(ptr %s, i64 %i), !dbg !37
// CHECK:STDOUT:   %.loc27 = load i32, ptr %Slice.as.IndirectIndexWith.impl.Ref.call, align 4, !dbg !37
// CHECK:STDOUT:   ret i32 %.loc27, !dbg !39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFromArray.Slice.Core.7468ebbb5c81e4e1(ptr sret({ ptr, i64 }) %return, ptr %p) #0 !dbg !43 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !50
// CHECK:STDOUT:   store ptr %p, ptr %ptr, align 8, !dbg !50
// CHECK:STDOUT:   %size = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !50
// CHECK:STDOUT:   store i64 4, ptr %size, align 8, !dbg !50
// CHECK:STDOUT:   ret void, !dbg !51
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CRef.Slice.bb44557d40faee25.Core:IndirectIndexWith.91c23f20d9f8e694.Core.3fa9c6de9f27f94e"(ptr %self, i64 %subscript) #0 !dbg !53 {
// CHECK:STDOUT:   %temp = alloca ptr, align 8, !dbg !68
// CHECK:STDOUT:   %temp1 = alloca ptr, align 8, !dbg !70
// CHECK:STDOUT:   %1 = icmp slt i64 %subscript, 0, !dbg !60
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !60
// CHECK:STDOUT:   br i1 %2, label %3, label %6, !dbg !60
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %4 = call i64 @_CSize.Slice.Core.3fa9c6de9f27f94e(ptr %self), !dbg !62
// CHECK:STDOUT:   %5 = icmp sge i64 %subscript, %4, !dbg !61
// CHECK:STDOUT:   br label %6, !dbg !60
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %3, %0
// CHECK:STDOUT:   %7 = phi i1 [ true, %0 ], [ %5, %3 ]
// CHECK:STDOUT:   br i1 %7, label %8, label %10, !dbg !65
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !66
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !66
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !66
// CHECK:STDOUT:   %9 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !66
// CHECK:STDOUT:   call void @abort(), !dbg !66
// CHECK:STDOUT:   br label %10, !dbg !67
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %8, %6
// CHECK:STDOUT:   %11 = call ptr @_CData.Slice.Core.3fa9c6de9f27f94e(ptr %self), !dbg !68
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !68
// CHECK:STDOUT:   store ptr %11, ptr %temp, align 8, !dbg !68
// CHECK:STDOUT:   %12 = load ptr, ptr %temp, align 8, !dbg !68
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds [4 x i8], ptr %12, i64 %subscript, !dbg !70
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp1), !dbg !70
// CHECK:STDOUT:   store ptr %ptr.offset, ptr %temp1, align 8, !dbg !70
// CHECK:STDOUT:   %13 = load ptr, ptr %temp1, align 8, !dbg !70
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c489faf8d662cf57(ptr %temp1), !dbg !70
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c489faf8d662cf57(ptr %temp), !dbg !68
// CHECK:STDOUT:   ret ptr %13, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSize.Slice.Core.3fa9c6de9f27f94e(ptr %self) #0 !dbg !76 {
// CHECK:STDOUT:   %size = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !81
// CHECK:STDOUT:   %1 = load i64, ptr %size, align 8, !dbg !81
// CHECK:STDOUT:   ret i64 %1, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noreturn
// CHECK:STDOUT: declare void @abort() #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CData.Slice.Core.3fa9c6de9f27f94e(ptr %self) #0 !dbg !84 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !89
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !89
// CHECK:STDOUT:   ret ptr %1, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.c489faf8d662cf57(ptr %t) #0 !dbg !93 {
// CHECK:STDOUT:   ret void, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @"_CRef.Slice.bb44557d40faee25.Core:IndirectIndexWith.91c23f20d9f8e694.Core.3fa9c6de9f27f94e", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.c489faf8d662cf57, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { noreturn }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "basic.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !{!6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !11 = !{!6, !10, !7}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !4, line: 20, type: !9, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !16 = !DILocation(line: 21, column: 3, scope: !13)
// CHECK:STDOUT: !17 = !DILocation(line: 21, column: 26, scope: !13)
// CHECK:STDOUT: !21 = !DILocation(line: 22, column: 28, scope: !13)
// CHECK:STDOUT: !22 = !{!10, !10}
// CHECK:STDOUT: !23 = !DISubroutineType(types: !22)
// CHECK:STDOUT: !26 = !DILocation(line: 23, column: 10, scope: !13)
// CHECK:STDOUT: !27 = !{!10, !10, !7}
// CHECK:STDOUT: !28 = !DISubroutineType(types: !27)
// CHECK:STDOUT: !29 = !DILocation(line: 23, column: 3, scope: !13)
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main", scope: null, file: !4, line: 26, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !40)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 1, scope: !30, type: !10)
// CHECK:STDOUT: !32 = !DILocalVariable(arg: 2, scope: !30, type: !7)
// CHECK:STDOUT: !37 = !DILocation(line: 27, column: 10, scope: !30)
// CHECK:STDOUT: !39 = !DILocation(line: 27, column: 3, scope: !30)
// CHECK:STDOUT: !40 = !{!31, !32}
// CHECK:STDOUT: !42 = !DIFile(filename: "{{.*}}/prelude/types/slice.carbon", directory: "")
// CHECK:STDOUT: !43 = distinct !DISubprogram(name: "FromArray", linkageName: "_CFromArray.Slice.Core.7468ebbb5c81e4e1", scope: null, file: !42, line: 26, type: !23, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !52)
// CHECK:STDOUT: !44 = !DILocalVariable(arg: 1, scope: !43, type: !10)
// CHECK:STDOUT: !50 = !DILocation(line: 27, column: 12, scope: !43)
// CHECK:STDOUT: !51 = !DILocation(line: 27, column: 5, scope: !43)
// CHECK:STDOUT: !52 = !{!44}
// CHECK:STDOUT: !53 = distinct !DISubprogram(name: "Ref", linkageName: "_CRef.Slice.bb44557d40faee25.Core:IndirectIndexWith.91c23f20d9f8e694.Core.3fa9c6de9f27f94e", scope: null, file: !42, line: 76, type: !28, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !75)
// CHECK:STDOUT: !54 = !DILocalVariable(arg: 1, scope: !53, type: !10)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 2, scope: !53, type: !7)
// CHECK:STDOUT: !60 = !DILocation(line: 77, column: 9, scope: !53)
// CHECK:STDOUT: !61 = !DILocation(line: 77, column: 26, scope: !53)
// CHECK:STDOUT: !62 = !DILocation(line: 77, column: 39, scope: !53)
// CHECK:STDOUT: !63 = !{!7, !10}
// CHECK:STDOUT: !64 = !DISubroutineType(types: !63)
// CHECK:STDOUT: !65 = !DILocation(line: 77, column: 8, scope: !53)
// CHECK:STDOUT: !66 = !DILocation(line: 78, column: 7, scope: !53)
// CHECK:STDOUT: !67 = !DILocation(line: 77, column: 5, scope: !53)
// CHECK:STDOUT: !68 = !DILocation(line: 80, column: 27, scope: !53)
// CHECK:STDOUT: !70 = !DILocation(line: 80, column: 13, scope: !53)
// CHECK:STDOUT: !72 = !{null, !10}
// CHECK:STDOUT: !73 = !DISubroutineType(types: !72)
// CHECK:STDOUT: !74 = !DILocation(line: 80, column: 5, scope: !53)
// CHECK:STDOUT: !75 = !{!54, !55}
// CHECK:STDOUT: !76 = distinct !DISubprogram(name: "Size", linkageName: "_CSize.Slice.Core.3fa9c6de9f27f94e", scope: null, file: !42, line: 34, type: !64, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !83)
// CHECK:STDOUT: !77 = !DILocalVariable(arg: 1, scope: !76, type: !10)
// CHECK:STDOUT: !81 = !DILocation(line: 34, column: 33, scope: !76)
// CHECK:STDOUT: !82 = !DILocation(line: 34, column: 26, scope: !76)
// CHECK:STDOUT: !83 = !{!77}
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "Data", linkageName: "_CData.Slice.Core.3fa9c6de9f27f94e", scope: null, file: !42, line: 37, type: !23, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !91)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 1, scope: !84, type: !10)
// CHECK:STDOUT: !89 = !DILocation(line: 37, column: 32, scope: !84)
// CHECK:STDOUT: !90 = !DILocation(line: 37, column: 25, scope: !84)
// CHECK:STDOUT: !91 = !{!85}
// CHECK:STDOUT: !92 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !93 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.c489faf8d662cf57", scope: null, file: !92, line: 32, type: !73, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !99)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 1, scope: !93, type: !10)
// CHECK:STDOUT: !98 = !DILocation(line: 32, column: 1, scope: !93)
// CHECK:STDOUT: !99 = !{!94}
// CHECK:STDOUT:
