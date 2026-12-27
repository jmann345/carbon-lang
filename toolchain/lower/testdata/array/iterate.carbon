// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/array/iterate.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/array/iterate.carbon

fn G(n: i32);

fn F() {
  let a: array(i32, 6) = (1, 2, 3, 4, 5, 6);
  for (n: i32 in a) {
    G(n);
  }
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'iterate.carbon'
// CHECK:STDOUT: source_filename = "iterate.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @array = internal constant [6 x i32] [i32 1, i32 2, i32 3, i32 4, i32 5, i32 6]
// CHECK:STDOUT: @array.loc16_43.22 = internal constant [6 x i32] [i32 1, i32 2, i32 3, i32 4, i32 5, i32 6]
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon = internal constant { ptr, i64 } { ptr @0, i64 57 }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CG.Main(i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CF.Main() #0 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_43.3.temp = alloca [6 x i32], align 4, !dbg !15
// CHECK:STDOUT:   %var = alloca i32, align 4, !dbg !20
// CHECK:STDOUT:   %.loc17_19.1.temp = alloca { i32, i1 }, align 4, !dbg !20
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_43.3.temp), !dbg !15
// CHECK:STDOUT:   %.loc16_43.4.array.index = getelementptr inbounds i8, ptr %.loc16_43.3.temp, i64 0, !dbg !15
// CHECK:STDOUT:   %.loc16_43.7.array.index = getelementptr inbounds i8, ptr %.loc16_43.3.temp, i64 4, !dbg !15
// CHECK:STDOUT:   %.loc16_43.10.array.index = getelementptr inbounds i8, ptr %.loc16_43.3.temp, i64 8, !dbg !15
// CHECK:STDOUT:   %.loc16_43.13.array.index = getelementptr inbounds i8, ptr %.loc16_43.3.temp, i64 12, !dbg !15
// CHECK:STDOUT:   %.loc16_43.16.array.index = getelementptr inbounds i8, ptr %.loc16_43.3.temp, i64 16, !dbg !15
// CHECK:STDOUT:   %.loc16_43.19.array.index = getelementptr inbounds i8, ptr %.loc16_43.3.temp, i64 20, !dbg !15
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc16_43.3.temp, ptr align 4 @array.loc16_43.22, i64 24, i1 false), !dbg !15
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.call = call i32 @"_CNewCursor.Array.f8cad377ed2ce8f7.Core:Iterate.Core.ebb4fb781a0c148d"(ptr @array.loc16_43.22), !dbg !20
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %var), !dbg !20
// CHECK:STDOUT:   store i32 %Array.as.Iterate.impl.NewCursor.call, ptr %var, align 4, !dbg !20
// CHECK:STDOUT:   br label %for.next, !dbg !20
// CHECK:STDOUT:
// CHECK:STDOUT: for.next:                                         ; preds = %for.body, %entry
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc17_19.1.temp), !dbg !20
// CHECK:STDOUT:   call void @"_CNext.Array.f8cad377ed2ce8f7.Core:Iterate.Core.ebb4fb781a0c148d"(ptr %.loc17_19.1.temp, ptr @array.loc16_43.22, ptr %var), !dbg !20
// CHECK:STDOUT:   %Optional.HasValue.call = call i1 @_CHasValue.Optional.Core.e5e6835201579bbe(ptr %.loc17_19.1.temp), !dbg !20
// CHECK:STDOUT:   br i1 %Optional.HasValue.call, label %for.body, label %for.done, !dbg !20
// CHECK:STDOUT:
// CHECK:STDOUT: for.body:                                         ; preds = %for.next
// CHECK:STDOUT:   %Optional.Get.call = call i32 @_CGet.Optional.Core.e5e6835201579bbe(ptr %.loc17_19.1.temp), !dbg !20
// CHECK:STDOUT:   call void @_CG.Main(i32 %Optional.Get.call), !dbg !28
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0607594108ccc03b(ptr %.loc17_19.1.temp), !dbg !20
// CHECK:STDOUT:   br label %for.next, !dbg !29
// CHECK:STDOUT:
// CHECK:STDOUT: for.done:                                         ; preds = %for.next
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0607594108ccc03b(ptr %.loc17_19.1.temp), !dbg !20
// CHECK:STDOUT:   ret void, !dbg !30
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.1eda71fc0903fe87:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !31 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4594fdd5aff444a0(ptr %self), !dbg !33
// CHECK:STDOUT:   ret void, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CNewCursor.Array.f8cad377ed2ce8f7.Core:Iterate.Core.ebb4fb781a0c148d"(ptr %self) #0 !dbg !37 {
// CHECK:STDOUT:   ret i32 0, !dbg !42
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CNext.Array.f8cad377ed2ce8f7.Core:Iterate.Core.ebb4fb781a0c148d"(ptr sret({ i32, i1 }) %return, ptr %self, ptr %cursor) #0 !dbg !44 {
// CHECK:STDOUT:   %1 = load i32, ptr %cursor, align 4, !dbg !51
// CHECK:STDOUT:   %2 = icmp slt i32 %1, 6, !dbg !51
// CHECK:STDOUT:   br i1 %2, label %3, label %8, !dbg !52
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   call void @"_COp.Int.9452f4c51951679b.Core:Inc.Core.be1e879c1ad406d8"(ptr %cursor), !dbg !54
// CHECK:STDOUT:   %4 = load i32, ptr %cursor, align 4, !dbg !56
// CHECK:STDOUT:   %5 = sub i32 %4, 1, !dbg !56
// CHECK:STDOUT:   %6 = sext i32 %5 to i64, !dbg !55
// CHECK:STDOUT:   %array.index = getelementptr inbounds [4 x i8], ptr %self, i64 %6, !dbg !55
// CHECK:STDOUT:   %7 = load i32, ptr %array.index, align 4, !dbg !55
// CHECK:STDOUT:   call void @_CSome.Optional.Core.e5e6835201579bbe(ptr %return, i32 %7), !dbg !57
// CHECK:STDOUT:   ret void, !dbg !60
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %0
// CHECK:STDOUT:   call void @_CNone.Optional.Core.e5e6835201579bbe(ptr %return), !dbg !61
// CHECK:STDOUT:   ret void, !dbg !64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CHasValue.Optional.Core.e5e6835201579bbe(ptr %self) #0 !dbg !69 {
// CHECK:STDOUT:   %1 = call i1 @"_CHas.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.f9b27ffdc70382a9"(ptr %self), !dbg !75
// CHECK:STDOUT:   ret i1 %1, !dbg !76
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Optional.Core.e5e6835201579bbe(ptr %self) #0 !dbg !78 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.e5e6835201579bbe(ptr %self), !dbg !83
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !84
// CHECK:STDOUT:   br i1 %2, label %3, label %5, !dbg !85
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !86
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !86
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !86
// CHECK:STDOUT:   %4 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !86
// CHECK:STDOUT:   call void @abort(), !dbg !86
// CHECK:STDOUT:   br label %5, !dbg !87
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %3, %0
// CHECK:STDOUT:   %6 = call i32 @"_CGet.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.f9b27ffdc70382a9"(ptr %self), !dbg !89
// CHECK:STDOUT:   ret i32 %6, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.0607594108ccc03b(ptr %t) #0 !dbg !93 {
// CHECK:STDOUT:   call void @"_COp.1eda71fc0903fe87:core.SubobjectDestroy.Core"(ptr %t), !dbg !97
// CHECK:STDOUT:   ret void, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4594fdd5aff444a0(ptr %t) #0 !dbg !100 {
// CHECK:STDOUT:   call void @"_COp.DefaultOptionalStorage.535cb57531807375.68f9170c4cf15aab.Core:DestroyImpl.Core.f9b27ffdc70382a9"(ptr %t), !dbg !103
// CHECK:STDOUT:   ret void, !dbg !105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.Int.9452f4c51951679b.Core:Inc.Core.be1e879c1ad406d8"(ptr %self) #0 !dbg !108 {
// CHECK:STDOUT:   call void @"_COp:thunk:AddAssignWith.fe6501836d743dca.Core:Int.9452f4c51951679b.Core:AddAssignWith.8205c6f102d77a32.Core.d1293cca31ac6eb4"(ptr %self, i32 1), !dbg !111
// CHECK:STDOUT:   ret void, !dbg !114
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSome.Optional.Core.e5e6835201579bbe(ptr sret({ i32, i1 }) %return, i32 %value) #0 !dbg !116 {
// CHECK:STDOUT:   call void @"_CSome.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.f9b27ffdc70382a9"(ptr %return, i32 %value), !dbg !121
// CHECK:STDOUT:   ret void, !dbg !122
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CNone.Optional.Core.e5e6835201579bbe(ptr sret({ i32, i1 }) %return) #0 !dbg !124 {
// CHECK:STDOUT:   call void @"_CNone.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.f9b27ffdc70382a9"(ptr %return), !dbg !127
// CHECK:STDOUT:   ret void, !dbg !128
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CHas.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.f9b27ffdc70382a9"(ptr %value) #0 !dbg !129 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %value, i64 4, !dbg !134
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !134
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !134
// CHECK:STDOUT:   ret i1 %2, !dbg !135
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noreturn
// CHECK:STDOUT: declare void @abort() #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CGet.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.f9b27ffdc70382a9"(ptr %value) #0 !dbg !137 {
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw i8, ptr %value, i64 0, !dbg !142
// CHECK:STDOUT:   %1 = load i32, ptr %value1, align 4, !dbg !142
// CHECK:STDOUT:   ret i32 %1, !dbg !143
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.DefaultOptionalStorage.535cb57531807375.68f9170c4cf15aab.Core:DestroyImpl.Core.f9b27ffdc70382a9"(ptr %self) #0 !dbg !145 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !148
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !148
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !148
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !149
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !150
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.af04cf8cc9d15470(ptr %value), !dbg !152
// CHECK:STDOUT:   br label %4, !dbg !153
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %3, %0
// CHECK:STDOUT:   ret void, !dbg !154
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:thunk:AddAssignWith.fe6501836d743dca.Core:Int.9452f4c51951679b.Core:AddAssignWith.8205c6f102d77a32.Core.d1293cca31ac6eb4"(ptr %self, i32 %other) #3 !dbg !156 {
// CHECK:STDOUT:   %1 = call i32 @"_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.119c1493caf6ccef"(i32 %other), !dbg !160
// CHECK:STDOUT:   %2 = load i32, ptr %self, align 4, !dbg !160
// CHECK:STDOUT:   %3 = add i32 %2, %1, !dbg !160
// CHECK:STDOUT:   store i32 %3, ptr %self, align 4, !dbg !160
// CHECK:STDOUT:   ret void, !dbg !160
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CSome.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.f9b27ffdc70382a9"(ptr sret({ i32, i1 }) %return, i32 %self) #0 !dbg !164 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !173
// CHECK:STDOUT:   store i32 %self, ptr %value, align 4, !dbg !173
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !175
// CHECK:STDOUT:   store i8 1, ptr %has_value, align 1, !dbg !175
// CHECK:STDOUT:   ret void, !dbg !176
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CNone.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.f9b27ffdc70382a9"(ptr sret({ i32, i1 }) %return) #0 !dbg !178 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !185
// CHECK:STDOUT:   store i8 0, ptr %has_value, align 1, !dbg !185
// CHECK:STDOUT:   ret void, !dbg !186
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.af04cf8cc9d15470(ptr %t) #0 !dbg !187 {
// CHECK:STDOUT:   ret void, !dbg !192
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.119c1493caf6ccef"(i32 %self) #0 !dbg !194 {
// CHECK:STDOUT:   %1 = call i32 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self), !dbg !199
// CHECK:STDOUT:   ret i32 %1, !dbg !201
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self) #0 !dbg !203 {
// CHECK:STDOUT:   ret i32 %self, !dbg !209
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.0607594108ccc03b, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { noreturn }
// CHECK:STDOUT: attributes #3 = { alwaysinline nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "iterate.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{null, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !{null}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !12 = !{null, !11}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !4, line: 15, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !15 = !DILocation(line: 16, column: 26, scope: !14)
// CHECK:STDOUT: !20 = !DILocation(line: 17, column: 7, scope: !14)
// CHECK:STDOUT: !21 = !{!6, !11}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !23 = !{!11, !11, !6}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !25 = !{!11, !11}
// CHECK:STDOUT: !26 = !DISubroutineType(types: !25)
// CHECK:STDOUT: !28 = !DILocation(line: 18, column: 5, scope: !14)
// CHECK:STDOUT: !29 = !DILocation(line: 17, column: 3, scope: !14)
// CHECK:STDOUT: !30 = !DILocation(line: 15, column: 1, scope: !14)
// CHECK:STDOUT: !31 = distinct !DISubprogram(name: "Op", linkageName: "_COp.1eda71fc0903fe87:core.SubobjectDestroy.Core", scope: null, file: !4, line: 17, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !34)
// CHECK:STDOUT: !32 = !DILocalVariable(arg: 1, scope: !31, type: !11)
// CHECK:STDOUT: !33 = !DILocation(line: 17, column: 7, scope: !31)
// CHECK:STDOUT: !34 = !{!32}
// CHECK:STDOUT: !36 = !DIFile(filename: "{{.*}}/prelude/iterate.carbon", directory: "")
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "NewCursor", linkageName: "_CNewCursor.Array.f8cad377ed2ce8f7.Core:Iterate.Core.ebb4fb781a0c148d", scope: null, file: !36, line: 27, type: !22, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !43)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 1, scope: !37, type: !11)
// CHECK:STDOUT: !42 = !DILocation(line: 27, column: 38, scope: !37)
// CHECK:STDOUT: !43 = !{!38}
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "Next", linkageName: "_CNext.Array.f8cad377ed2ce8f7.Core:Iterate.Core.ebb4fb781a0c148d", scope: null, file: !36, line: 28, type: !24, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !65)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 1, scope: !44, type: !11)
// CHECK:STDOUT: !46 = !DILocalVariable(arg: 2, scope: !44, type: !6)
// CHECK:STDOUT: !51 = !DILocation(line: 29, column: 9, scope: !44)
// CHECK:STDOUT: !52 = !DILocation(line: 29, column: 8, scope: !44)
// CHECK:STDOUT: !54 = !DILocation(line: 30, column: 7, scope: !44)
// CHECK:STDOUT: !55 = !DILocation(line: 31, column: 31, scope: !44)
// CHECK:STDOUT: !56 = !DILocation(line: 31, column: 36, scope: !44)
// CHECK:STDOUT: !57 = !DILocation(line: 31, column: 14, scope: !44)
// CHECK:STDOUT: !58 = !{!11, !6}
// CHECK:STDOUT: !59 = !DISubroutineType(types: !58)
// CHECK:STDOUT: !60 = !DILocation(line: 31, column: 7, scope: !44)
// CHECK:STDOUT: !61 = !DILocation(line: 33, column: 14, scope: !44)
// CHECK:STDOUT: !62 = !{!11}
// CHECK:STDOUT: !63 = !DISubroutineType(types: !62)
// CHECK:STDOUT: !64 = !DILocation(line: 33, column: 7, scope: !44)
// CHECK:STDOUT: !65 = !{!45, !46}
// CHECK:STDOUT: !68 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !69 = distinct !DISubprogram(name: "HasValue", linkageName: "_CHasValue.Optional.Core.e5e6835201579bbe", scope: null, file: !68, line: 37, type: !26, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !77)
// CHECK:STDOUT: !70 = !DILocalVariable(arg: 1, scope: !69, type: !11)
// CHECK:STDOUT: !75 = !DILocation(line: 38, column: 12, scope: !69)
// CHECK:STDOUT: !76 = !DILocation(line: 38, column: 5, scope: !69)
// CHECK:STDOUT: !77 = !{!70}
// CHECK:STDOUT: !78 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Optional.Core.e5e6835201579bbe", scope: null, file: !68, line: 40, type: !22, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !91)
// CHECK:STDOUT: !79 = !DILocalVariable(arg: 1, scope: !78, type: !11)
// CHECK:STDOUT: !83 = !DILocation(line: 370, column: 11, scope: !78)
// CHECK:STDOUT: !84 = !DILocation(line: 370, column: 7, scope: !78)
// CHECK:STDOUT: !85 = !DILocation(line: 370, column: 6, scope: !78)
// CHECK:STDOUT: !86 = !DILocation(line: 371, column: 5, scope: !78)
// CHECK:STDOUT: !87 = !DILocation(line: 370, column: 3, scope: !78)
// CHECK:STDOUT: !89 = !DILocation(line: 373, column: 10, scope: !78)
// CHECK:STDOUT: !90 = !DILocation(line: 373, column: 3, scope: !78)
// CHECK:STDOUT: !91 = !{!79}
// CHECK:STDOUT: !92 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !93 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.0607594108ccc03b", scope: null, file: !92, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !99)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 1, scope: !93, type: !11)
// CHECK:STDOUT: !97 = !DILocation(line: 34, column: 5, scope: !93)
// CHECK:STDOUT: !98 = !DILocation(line: 32, column: 1, scope: !93)
// CHECK:STDOUT: !99 = !{!94}
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4594fdd5aff444a0", scope: null, file: !92, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !106)
// CHECK:STDOUT: !101 = !DILocalVariable(arg: 1, scope: !100, type: !11)
// CHECK:STDOUT: !103 = !DILocation(line: 33, column: 5, scope: !100)
// CHECK:STDOUT: !105 = !DILocation(line: 32, column: 1, scope: !100)
// CHECK:STDOUT: !106 = !{!101}
// CHECK:STDOUT: !107 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !108 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Int.9452f4c51951679b.Core:Inc.Core.be1e879c1ad406d8", scope: null, file: !107, line: 396, type: !8, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !115)
// CHECK:STDOUT: !109 = !DILocalVariable(arg: 1, scope: !108, type: !6)
// CHECK:STDOUT: !111 = !DILocation(line: 398, column: 5, scope: !108)
// CHECK:STDOUT: !112 = !{null, !6, !6}
// CHECK:STDOUT: !113 = !DISubroutineType(types: !112)
// CHECK:STDOUT: !114 = !DILocation(line: 396, column: 3, scope: !108)
// CHECK:STDOUT: !115 = !{!109}
// CHECK:STDOUT: !116 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Optional.Core.e5e6835201579bbe", scope: null, file: !68, line: 34, type: !59, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !123)
// CHECK:STDOUT: !117 = !DILocalVariable(arg: 1, scope: !116, type: !6)
// CHECK:STDOUT: !121 = !DILocation(line: 35, column: 12, scope: !116)
// CHECK:STDOUT: !122 = !DILocation(line: 35, column: 5, scope: !116)
// CHECK:STDOUT: !123 = !{!117}
// CHECK:STDOUT: !124 = distinct !DISubprogram(name: "None", linkageName: "_CNone.Optional.Core.e5e6835201579bbe", scope: null, file: !68, line: 31, type: !63, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !127 = !DILocation(line: 32, column: 12, scope: !124)
// CHECK:STDOUT: !128 = !DILocation(line: 32, column: 5, scope: !124)
// CHECK:STDOUT: !129 = distinct !DISubprogram(name: "Has", linkageName: "_CHas.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.f9b27ffdc70382a9", scope: null, file: !68, line: 164, type: !26, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !136)
// CHECK:STDOUT: !130 = !DILocalVariable(arg: 1, scope: !129, type: !11)
// CHECK:STDOUT: !134 = !DILocation(line: 165, column: 12, scope: !129)
// CHECK:STDOUT: !135 = !DILocation(line: 165, column: 5, scope: !129)
// CHECK:STDOUT: !136 = !{!130}
// CHECK:STDOUT: !137 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.f9b27ffdc70382a9", scope: null, file: !68, line: 167, type: !22, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !144)
// CHECK:STDOUT: !138 = !DILocalVariable(arg: 1, scope: !137, type: !11)
// CHECK:STDOUT: !142 = !DILocation(line: 168, column: 12, scope: !137)
// CHECK:STDOUT: !143 = !DILocation(line: 168, column: 5, scope: !137)
// CHECK:STDOUT: !144 = !{!138}
// CHECK:STDOUT: !145 = distinct !DISubprogram(name: "Op", linkageName: "_COp.DefaultOptionalStorage.535cb57531807375.68f9170c4cf15aab.Core:DestroyImpl.Core.f9b27ffdc70382a9", scope: null, file: !68, line: 352, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !155)
// CHECK:STDOUT: !146 = !DILocalVariable(arg: 1, scope: !145, type: !11)
// CHECK:STDOUT: !148 = !DILocation(line: 353, column: 9, scope: !145)
// CHECK:STDOUT: !149 = !DILocation(line: 353, column: 8, scope: !145)
// CHECK:STDOUT: !150 = !DILocation(line: 354, column: 25, scope: !145)
// CHECK:STDOUT: !152 = !DILocation(line: 354, column: 7, scope: !145)
// CHECK:STDOUT: !153 = !DILocation(line: 353, column: 5, scope: !145)
// CHECK:STDOUT: !154 = !DILocation(line: 352, column: 3, scope: !145)
// CHECK:STDOUT: !155 = !{!146}
// CHECK:STDOUT: !156 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:AddAssignWith.fe6501836d743dca.Core:Int.9452f4c51951679b.Core:AddAssignWith.8205c6f102d77a32.Core.d1293cca31ac6eb4", scope: null, file: !107, line: 331, type: !113, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !163)
// CHECK:STDOUT: !157 = !DILocalVariable(arg: 1, scope: !156, type: !6)
// CHECK:STDOUT: !158 = !DILocalVariable(arg: 2, scope: !156, type: !6)
// CHECK:STDOUT: !160 = !DILocation(line: 331, column: 3, scope: !156)
// CHECK:STDOUT: !161 = !{!6, !6}
// CHECK:STDOUT: !162 = !DISubroutineType(types: !161)
// CHECK:STDOUT: !163 = !{!157, !158}
// CHECK:STDOUT: !164 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.f9b27ffdc70382a9", scope: null, file: !68, line: 154, type: !59, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !177)
// CHECK:STDOUT: !165 = !DILocalVariable(arg: 1, scope: !164, type: !6)
// CHECK:STDOUT: !173 = !DILocation(line: 160, column: 5, scope: !164)
// CHECK:STDOUT: !175 = !DILocation(line: 161, column: 5, scope: !164)
// CHECK:STDOUT: !176 = !DILocation(line: 162, column: 5, scope: !164)
// CHECK:STDOUT: !177 = !{!165}
// CHECK:STDOUT: !178 = distinct !DISubprogram(name: "None", linkageName: "_CNone.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.f9b27ffdc70382a9", scope: null, file: !68, line: 148, type: !63, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !185 = !DILocation(line: 151, column: 5, scope: !178)
// CHECK:STDOUT: !186 = !DILocation(line: 152, column: 5, scope: !178)
// CHECK:STDOUT: !187 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.af04cf8cc9d15470", scope: null, file: !92, line: 32, type: !8, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !193)
// CHECK:STDOUT: !188 = !DILocalVariable(arg: 1, scope: !187, type: !6)
// CHECK:STDOUT: !192 = !DILocation(line: 32, column: 1, scope: !187)
// CHECK:STDOUT: !193 = !{!188}
// CHECK:STDOUT: !194 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.119c1493caf6ccef", scope: null, file: !107, line: 64, type: !162, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !202)
// CHECK:STDOUT: !195 = !DILocalVariable(arg: 1, scope: !194, type: !6)
// CHECK:STDOUT: !199 = !DILocation(line: 66, column: 17, scope: !194)
// CHECK:STDOUT: !201 = !DILocation(line: 66, column: 5, scope: !194)
// CHECK:STDOUT: !202 = !{!195}
// CHECK:STDOUT: !203 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8", scope: null, file: !107, line: 59, type: !162, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !210)
// CHECK:STDOUT: !204 = !DILocalVariable(arg: 1, scope: !203, type: !6)
// CHECK:STDOUT: !209 = !DILocation(line: 59, column: 28, scope: !203)
// CHECK:STDOUT: !210 = !{!204}
// CHECK:STDOUT:
