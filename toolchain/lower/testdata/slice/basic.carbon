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
// CHECK:STDOUT:
// CHECK:STDOUT: @array.loc21_3.1 = internal constant [4 x i32] [i32 1, i32 2, i32 3, i32 4]
// CHECK:STDOUT: @0 = private unnamed_addr constant [53 x i8] c"carbon: Core.Slice index out of bounds; terminating\0A\00", align 1
// CHECK:STDOUT: @1 = private unnamed_addr constant [62 x i8] c"carbon: Core.Slice.Subslice range out of bounds; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon = internal constant { ptr, i64 } { ptr @0, i64 52 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CF.Main() #0 !dbg !15 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.var = alloca [4 x i32], align 4, !dbg !18
// CHECK:STDOUT:   %.loc22_56.3.temp = alloca { ptr, i64 }, align 8, !dbg !23
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %a.var), !dbg !18
// CHECK:STDOUT:   %.loc21_37.3.array.index = getelementptr inbounds [4 x i32], ptr %a.var, i32 0, i64 0, !dbg !19
// CHECK:STDOUT:   %.loc21_37.6.array.index = getelementptr inbounds [4 x i32], ptr %a.var, i32 0, i64 1, !dbg !19
// CHECK:STDOUT:   %.loc21_37.9.array.index = getelementptr inbounds [4 x i32], ptr %a.var, i32 0, i64 2, !dbg !19
// CHECK:STDOUT:   %.loc21_37.12.array.index = getelementptr inbounds [4 x i32], ptr %a.var, i32 0, i64 3, !dbg !19
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %a.var, ptr align 4 @array.loc21_3.1, i64 16, i1 false), !dbg !18
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc22_56.3.temp), !dbg !23
// CHECK:STDOUT:   call void @_CFromArray.Slice.Core.fc373472c287100a(ptr %.loc22_56.3.temp, ptr %a.var), !dbg !23
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.call = call ptr @"_CRef.Slice.b30481ddd22ae53e.Core:IndirectIndexWith.91c23f20d9f8e694.Core.b21e3f34d194eaf5"(ptr %.loc22_56.3.temp, i64 1), !dbg !28
// CHECK:STDOUT:   %.loc23_13 = load i32, ptr %Slice.as.IndirectIndexWith.impl.Ref.call, align 4, !dbg !28
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ea4a98445e3da1d2(ptr %.loc22_56.3.temp), !dbg !23
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.74a1f892059422e4(ptr %a.var), !dbg !18
// CHECK:STDOUT:   ret i32 %.loc23_13, !dbg !31
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.0f76165e3856263b:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc22_56.1.size = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 1, !dbg !34
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a666593c198d3006(ptr %.loc22_56.1.size), !dbg !34
// CHECK:STDOUT:   %.loc22_56.4.ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !34
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5da679f5f4cb5255(ptr %.loc22_56.4.ptr), !dbg !34
// CHECK:STDOUT:   ret void, !dbg !34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a613bb5e8044fb51:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !38 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc22_56.1.size = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 1, !dbg !40
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a666593c198d3006(ptr %.loc22_56.1.size), !dbg !40
// CHECK:STDOUT:   %.loc22_56.4.ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !40
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5da679f5f4cb5255(ptr %.loc22_56.4.ptr), !dbg !40
// CHECK:STDOUT:   ret void, !dbg !40
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f09a8402c9d45995:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_3.1.array.index = getelementptr inbounds [4 x i32], ptr %self, i32 0, i64 3, !dbg !44
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9a03059f269926ed(ptr %.loc21_3.1.array.index), !dbg !44
// CHECK:STDOUT:   %.loc21_3.4.array.index = getelementptr inbounds [4 x i32], ptr %self, i32 0, i64 2, !dbg !44
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9a03059f269926ed(ptr %.loc21_3.4.array.index), !dbg !44
// CHECK:STDOUT:   %.loc21_3.7.array.index = getelementptr inbounds [4 x i32], ptr %self, i32 0, i64 1, !dbg !44
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9a03059f269926ed(ptr %.loc21_3.7.array.index), !dbg !44
// CHECK:STDOUT:   %.loc21_3.10.array.index = getelementptr inbounds [4 x i32], ptr %self, i32 0, i64 0, !dbg !44
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9a03059f269926ed(ptr %.loc21_3.10.array.index), !dbg !44
// CHECK:STDOUT:   ret void, !dbg !44
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CG.Main(ptr %s, i64 %i) #0 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Slice.as.IndirectIndexWith.impl.Ref.call = call ptr @"_CRef.Slice.b30481ddd22ae53e.Core:IndirectIndexWith.91c23f20d9f8e694.Core.b21e3f34d194eaf5"(ptr %s, i64 %i), !dbg !55
// CHECK:STDOUT:   %.loc27 = load i32, ptr %Slice.as.IndirectIndexWith.impl.Ref.call, align 4, !dbg !55
// CHECK:STDOUT:   ret i32 %.loc27, !dbg !57
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFromArray.Slice.Core.fc373472c287100a(ptr sret({ ptr, i64 }) %return, ptr %p) #0 !dbg !61 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %return, i32 0, i32 0, !dbg !68
// CHECK:STDOUT:   store ptr %p, ptr %ptr, align 8, !dbg !68
// CHECK:STDOUT:   %size = getelementptr inbounds nuw { ptr, i64 }, ptr %return, i32 0, i32 1, !dbg !68
// CHECK:STDOUT:   store i64 4, ptr %size, align 8, !dbg !68
// CHECK:STDOUT:   ret void, !dbg !69
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CRef.Slice.b30481ddd22ae53e.Core:IndirectIndexWith.91c23f20d9f8e694.Core.b21e3f34d194eaf5"(ptr %self, i64 %subscript) #0 !dbg !71 {
// CHECK:STDOUT:   %1 = icmp slt i64 %subscript, 0, !dbg !78
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !78
// CHECK:STDOUT:   br i1 %2, label %3, label %6, !dbg !78
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %4 = call i64 @_CSize.Slice.Core.b21e3f34d194eaf5(ptr %self), !dbg !80
// CHECK:STDOUT:   %5 = icmp sge i64 %subscript, %4, !dbg !79
// CHECK:STDOUT:   br label %6, !dbg !78
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %3, %0
// CHECK:STDOUT:   %7 = phi i1 [ true, %0 ], [ %5, %3 ]
// CHECK:STDOUT:   br i1 %7, label %8, label %10, !dbg !83
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !84
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !84
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !84
// CHECK:STDOUT:   %9 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !84
// CHECK:STDOUT:   call void @abort(), !dbg !84
// CHECK:STDOUT:   br label %10, !dbg !85
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %8, %6
// CHECK:STDOUT:   %11 = call ptr @_CData.Slice.Core.b21e3f34d194eaf5(ptr %self), !dbg !86
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds i32, ptr %11, i64 %subscript, !dbg !88
// CHECK:STDOUT:   ret ptr %ptr.offset, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ea4a98445e3da1d2(ptr %t) #0 !dbg !93 {
// CHECK:STDOUT:   call void @"_COp.a613bb5e8044fb51:core.SubobjectDestroy.Core"(ptr %t), !dbg !97
// CHECK:STDOUT:   ret void, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.74a1f892059422e4(ptr %t) #0 !dbg !100 {
// CHECK:STDOUT:   call void @"_COp.f09a8402c9d45995:core.SubobjectDestroy.Core"(ptr %t), !dbg !104
// CHECK:STDOUT:   ret void, !dbg !105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a666593c198d3006(ptr %t) #0 !dbg !107 {
// CHECK:STDOUT:   ret void, !dbg !112
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.5da679f5f4cb5255(ptr %t) #0 !dbg !114 {
// CHECK:STDOUT:   ret void, !dbg !119
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.9a03059f269926ed(ptr %t) #0 !dbg !121 {
// CHECK:STDOUT:   ret void, !dbg !126
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSize.Slice.Core.b21e3f34d194eaf5(ptr %self) #0 !dbg !128 {
// CHECK:STDOUT:   %size = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 1, !dbg !133
// CHECK:STDOUT:   %1 = load i64, ptr %size, align 8, !dbg !133
// CHECK:STDOUT:   ret i64 %1, !dbg !134
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noreturn
// CHECK:STDOUT: declare void @abort() #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CData.Slice.Core.b21e3f34d194eaf5(ptr %self) #0 !dbg !136 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !141
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !141
// CHECK:STDOUT:   ret ptr %1, !dbg !142
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CRef.Slice.b30481ddd22ae53e.Core:IndirectIndexWith.91c23f20d9f8e694.Core.b21e3f34d194eaf5", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.a666593c198d3006, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.5da679f5f4cb5255, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.9a03059f269926ed, { 3, 2, 1, 0 }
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
// CHECK:STDOUT: !11 = !{null, !10}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = !{!6, !10, !7}
// CHECK:STDOUT: !14 = !DISubroutineType(types: !13)
// CHECK:STDOUT: !15 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !4, line: 20, type: !9, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !18 = !DILocation(line: 21, column: 3, scope: !15)
// CHECK:STDOUT: !19 = !DILocation(line: 21, column: 26, scope: !15)
// CHECK:STDOUT: !23 = !DILocation(line: 22, column: 28, scope: !15)
// CHECK:STDOUT: !24 = !{!10, !10}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !28 = !DILocation(line: 23, column: 10, scope: !15)
// CHECK:STDOUT: !29 = !{!10, !10, !7}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !31 = !DILocation(line: 23, column: 3, scope: !15)
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "Op", linkageName: "_COp.0f76165e3856263b:core.SubobjectDestroy.Core", scope: null, file: !4, line: 22, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !37)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 1, scope: !32, type: !10)
// CHECK:STDOUT: !34 = !DILocation(line: 22, column: 28, scope: !32)
// CHECK:STDOUT: !35 = !{null, !7}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = !{!33}
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a613bb5e8044fb51:core.SubobjectDestroy.Core", scope: null, file: !4, line: 22, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !41)
// CHECK:STDOUT: !39 = !DILocalVariable(arg: 1, scope: !38, type: !10)
// CHECK:STDOUT: !40 = !DILocation(line: 22, column: 28, scope: !38)
// CHECK:STDOUT: !41 = !{!39}
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f09a8402c9d45995:core.SubobjectDestroy.Core", scope: null, file: !4, line: 21, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !47)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 1, scope: !42, type: !10)
// CHECK:STDOUT: !44 = !DILocation(line: 21, column: 3, scope: !42)
// CHECK:STDOUT: !45 = !{null, !6}
// CHECK:STDOUT: !46 = !DISubroutineType(types: !45)
// CHECK:STDOUT: !47 = !{!43}
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main", scope: null, file: !4, line: 26, type: !14, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !58)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 1, scope: !48, type: !10)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 2, scope: !48, type: !7)
// CHECK:STDOUT: !55 = !DILocation(line: 27, column: 10, scope: !48)
// CHECK:STDOUT: !57 = !DILocation(line: 27, column: 3, scope: !48)
// CHECK:STDOUT: !58 = !{!49, !50}
// CHECK:STDOUT: !60 = !DIFile(filename: "{{.*}}/prelude/types/slice.carbon", directory: "")
// CHECK:STDOUT: !61 = distinct !DISubprogram(name: "FromArray", linkageName: "_CFromArray.Slice.Core.fc373472c287100a", scope: null, file: !60, line: 27, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !70)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 1, scope: !61, type: !10)
// CHECK:STDOUT: !68 = !DILocation(line: 28, column: 12, scope: !61)
// CHECK:STDOUT: !69 = !DILocation(line: 28, column: 5, scope: !61)
// CHECK:STDOUT: !70 = !{!62}
// CHECK:STDOUT: !71 = distinct !DISubprogram(name: "Ref", linkageName: "_CRef.Slice.b30481ddd22ae53e.Core:IndirectIndexWith.91c23f20d9f8e694.Core.b21e3f34d194eaf5", scope: null, file: !60, line: 77, type: !30, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !91)
// CHECK:STDOUT: !72 = !DILocalVariable(arg: 1, scope: !71, type: !10)
// CHECK:STDOUT: !73 = !DILocalVariable(arg: 2, scope: !71, type: !7)
// CHECK:STDOUT: !78 = !DILocation(line: 78, column: 9, scope: !71)
// CHECK:STDOUT: !79 = !DILocation(line: 78, column: 26, scope: !71)
// CHECK:STDOUT: !80 = !DILocation(line: 78, column: 39, scope: !71)
// CHECK:STDOUT: !81 = !{!7, !10}
// CHECK:STDOUT: !82 = !DISubroutineType(types: !81)
// CHECK:STDOUT: !83 = !DILocation(line: 78, column: 8, scope: !71)
// CHECK:STDOUT: !84 = !DILocation(line: 79, column: 7, scope: !71)
// CHECK:STDOUT: !85 = !DILocation(line: 78, column: 5, scope: !71)
// CHECK:STDOUT: !86 = !DILocation(line: 81, column: 27, scope: !71)
// CHECK:STDOUT: !88 = !DILocation(line: 81, column: 13, scope: !71)
// CHECK:STDOUT: !90 = !DILocation(line: 81, column: 5, scope: !71)
// CHECK:STDOUT: !91 = !{!72, !73}
// CHECK:STDOUT: !92 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !93 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ea4a98445e3da1d2", scope: null, file: !92, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !99)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 1, scope: !93, type: !10)
// CHECK:STDOUT: !97 = !DILocation(line: 38, column: 5, scope: !93)
// CHECK:STDOUT: !98 = !DILocation(line: 36, column: 1, scope: !93)
// CHECK:STDOUT: !99 = !{!94}
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.74a1f892059422e4", scope: null, file: !92, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !106)
// CHECK:STDOUT: !101 = !DILocalVariable(arg: 1, scope: !100, type: !10)
// CHECK:STDOUT: !104 = !DILocation(line: 38, column: 5, scope: !100)
// CHECK:STDOUT: !105 = !DILocation(line: 36, column: 1, scope: !100)
// CHECK:STDOUT: !106 = !{!101}
// CHECK:STDOUT: !107 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a666593c198d3006", scope: null, file: !92, line: 36, type: !36, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !113)
// CHECK:STDOUT: !108 = !DILocalVariable(arg: 1, scope: !107, type: !7)
// CHECK:STDOUT: !112 = !DILocation(line: 36, column: 1, scope: !107)
// CHECK:STDOUT: !113 = !{!108}
// CHECK:STDOUT: !114 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.5da679f5f4cb5255", scope: null, file: !92, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !120)
// CHECK:STDOUT: !115 = !DILocalVariable(arg: 1, scope: !114, type: !10)
// CHECK:STDOUT: !119 = !DILocation(line: 36, column: 1, scope: !114)
// CHECK:STDOUT: !120 = !{!115}
// CHECK:STDOUT: !121 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.9a03059f269926ed", scope: null, file: !92, line: 36, type: !46, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !127)
// CHECK:STDOUT: !122 = !DILocalVariable(arg: 1, scope: !121, type: !6)
// CHECK:STDOUT: !126 = !DILocation(line: 36, column: 1, scope: !121)
// CHECK:STDOUT: !127 = !{!122}
// CHECK:STDOUT: !128 = distinct !DISubprogram(name: "Size", linkageName: "_CSize.Slice.Core.b21e3f34d194eaf5", scope: null, file: !60, line: 35, type: !82, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !135)
// CHECK:STDOUT: !129 = !DILocalVariable(arg: 1, scope: !128, type: !10)
// CHECK:STDOUT: !133 = !DILocation(line: 35, column: 33, scope: !128)
// CHECK:STDOUT: !134 = !DILocation(line: 35, column: 26, scope: !128)
// CHECK:STDOUT: !135 = !{!129}
// CHECK:STDOUT: !136 = distinct !DISubprogram(name: "Data", linkageName: "_CData.Slice.Core.b21e3f34d194eaf5", scope: null, file: !60, line: 38, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !143)
// CHECK:STDOUT: !137 = !DILocalVariable(arg: 1, scope: !136, type: !10)
// CHECK:STDOUT: !141 = !DILocation(line: 38, column: 32, scope: !136)
// CHECK:STDOUT: !142 = !DILocation(line: 38, column: 25, scope: !136)
// CHECK:STDOUT: !143 = !{!137}
// CHECK:STDOUT:
