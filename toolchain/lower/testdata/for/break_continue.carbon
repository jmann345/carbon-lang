// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/for/break_continue.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/for/break_continue.carbon

fn F() -> bool;
fn G() -> bool;
fn H();

fn For() {
  for (_: i32 in Core.Range(100)) {
    if (F()) { break; }
    if (G()) { continue; }
    H();
  }
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'break_continue.carbon'
// CHECK:STDOUT: source_filename = "break_continue.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon = internal constant { ptr, i64 } { ptr @0, i64 57 }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i1 @_CF.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare i1 @_CG.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CH.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CFor.Main() #0 !dbg !16 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc18_32.1.temp = alloca { i32, i32 }, align 4, !dbg !18
// CHECK:STDOUT:   %var = alloca i32, align 4, !dbg !19
// CHECK:STDOUT:   %.loc18_33.1.temp = alloca { i32, i1 }, align 4, !dbg !19
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc18_32.1.temp), !dbg !18
// CHECK:STDOUT:   call void @_CRange.Core(ptr %.loc18_32.1.temp, i32 100), !dbg !18
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.NewCursor.call = call i32 @"_CNewCursor.IntRange.9452f4c51951679b.Core:Iterate.Core.be1e879c1ad406d8"(ptr %.loc18_32.1.temp), !dbg !19
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %var), !dbg !19
// CHECK:STDOUT:   store i32 %IntRange.as.Iterate.impl.NewCursor.call, ptr %var, align 4, !dbg !19
// CHECK:STDOUT:   br label %for.next, !dbg !19
// CHECK:STDOUT:
// CHECK:STDOUT: for.next:                                         ; preds = %if.else.loc20, %if.then.loc20, %entry
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc18_33.1.temp), !dbg !19
// CHECK:STDOUT:   call void @"_CNext.IntRange.9452f4c51951679b.Core:Iterate.Core.be1e879c1ad406d8"(ptr %.loc18_33.1.temp, ptr %.loc18_32.1.temp, ptr %var), !dbg !19
// CHECK:STDOUT:   %Optional.HasValue.call = call i1 @_CHasValue.Optional.Core.f77c69684811415e(ptr %.loc18_33.1.temp), !dbg !19
// CHECK:STDOUT:   br i1 %Optional.HasValue.call, label %for.body, label %for.done, !dbg !19
// CHECK:STDOUT:
// CHECK:STDOUT: for.body:                                         ; preds = %for.next
// CHECK:STDOUT:   %Optional.Get.call = call i32 @_CGet.Optional.Core.f77c69684811415e(ptr %.loc18_33.1.temp), !dbg !19
// CHECK:STDOUT:   %F.call = call i1 @_CF.Main(), !dbg !26
// CHECK:STDOUT:   br i1 %F.call, label %if.then.loc19, label %if.else.loc19, !dbg !27
// CHECK:STDOUT:
// CHECK:STDOUT: if.then.loc19:                                    ; preds = %for.body
// CHECK:STDOUT:   br label %for.done, !dbg !28
// CHECK:STDOUT:
// CHECK:STDOUT: if.else.loc19:                                    ; preds = %for.body
// CHECK:STDOUT:   %G.call = call i1 @_CG.Main(), !dbg !29
// CHECK:STDOUT:   br i1 %G.call, label %if.then.loc20, label %if.else.loc20, !dbg !30
// CHECK:STDOUT:
// CHECK:STDOUT: if.then.loc20:                                    ; preds = %if.else.loc19
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e87528a40e01b146(ptr %.loc18_33.1.temp), !dbg !19
// CHECK:STDOUT:   br label %for.next, !dbg !31
// CHECK:STDOUT:
// CHECK:STDOUT: if.else.loc20:                                    ; preds = %if.else.loc19
// CHECK:STDOUT:   call void @_CH.Main(), !dbg !32
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e87528a40e01b146(ptr %.loc18_33.1.temp), !dbg !19
// CHECK:STDOUT:   br label %for.next, !dbg !33
// CHECK:STDOUT:
// CHECK:STDOUT: for.done:                                         ; preds = %if.then.loc19, %for.next
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e87528a40e01b146(ptr %.loc18_33.1.temp), !dbg !19
// CHECK:STDOUT:   ret void, !dbg !34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CRange.Core(ptr sret({ i32, i32 }), i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.8b2ac68f05aea700:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !35 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2887b9df473da7c2(ptr %self), !dbg !37
// CHECK:STDOUT:   ret void, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CNewCursor.IntRange.9452f4c51951679b.Core:Iterate.Core.be1e879c1ad406d8"(ptr %self) #0 !dbg !42 {
// CHECK:STDOUT:   %start = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !47
// CHECK:STDOUT:   %1 = load i32, ptr %start, align 4, !dbg !47
// CHECK:STDOUT:   ret i32 %1, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CNext.IntRange.9452f4c51951679b.Core:Iterate.Core.be1e879c1ad406d8"(ptr sret({ i32, i1 }) %return, ptr %self, ptr %cursor) #0 !dbg !50 {
// CHECK:STDOUT:   %1 = alloca i32, align 4, !dbg !57
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !57
// CHECK:STDOUT:   %2 = load i32, ptr %cursor, align 4, !dbg !58
// CHECK:STDOUT:   store i32 %2, ptr %1, align 4, !dbg !57
// CHECK:STDOUT:   %end = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !61
// CHECK:STDOUT:   %3 = load i32, ptr %end, align 4, !dbg !61
// CHECK:STDOUT:   %4 = load i32, ptr %1, align 4, !dbg !60
// CHECK:STDOUT:   %5 = icmp slt i32 %4, %3, !dbg !60
// CHECK:STDOUT:   br i1 %5, label %6, label %8, !dbg !62
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %0
// CHECK:STDOUT:   call void @"_COp.Int.9452f4c51951679b.Core:Inc.Core.be1e879c1ad406d8"(ptr %cursor), !dbg !64
// CHECK:STDOUT:   %7 = load i32, ptr %1, align 4, !dbg !67
// CHECK:STDOUT:   call void @_CSome.Optional.Core.f77c69684811415e(ptr %return, i32 %7), !dbg !68
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.28fc07694a6a49bf(ptr %1), !dbg !57
// CHECK:STDOUT:   ret void, !dbg !69
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %0
// CHECK:STDOUT:   call void @_CNone.Optional.Core.f77c69684811415e(ptr %return), !dbg !70
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.28fc07694a6a49bf(ptr %1), !dbg !57
// CHECK:STDOUT:   ret void, !dbg !71
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CHasValue.Optional.Core.f77c69684811415e(ptr %self) #0 !dbg !77 {
// CHECK:STDOUT:   %1 = call i1 @"_CHas.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.5a88aea72d58f816"(ptr %self), !dbg !83
// CHECK:STDOUT:   ret i1 %1, !dbg !84
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Optional.Core.f77c69684811415e(ptr %self) #0 !dbg !86 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.f77c69684811415e(ptr %self), !dbg !91
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !92
// CHECK:STDOUT:   br i1 %2, label %3, label %5, !dbg !93
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !94
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !94
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !94
// CHECK:STDOUT:   %4 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !94
// CHECK:STDOUT:   call void @abort(), !dbg !94
// CHECK:STDOUT:   br label %5, !dbg !95
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %3, %0
// CHECK:STDOUT:   %6 = call i32 @"_CGet.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.5a88aea72d58f816"(ptr %self), !dbg !97
// CHECK:STDOUT:   ret i32 %6, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.e87528a40e01b146(ptr %t) #0 !dbg !101 {
// CHECK:STDOUT:   call void @"_COp.8b2ac68f05aea700:core.SubobjectDestroy.Core"(ptr %t), !dbg !105
// CHECK:STDOUT:   ret void, !dbg !106
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2887b9df473da7c2(ptr %t) #0 !dbg !108 {
// CHECK:STDOUT:   call void @"_COp.DefaultOptionalStorage.535cb57531807375.68f9170c4cf15aab.Core:DestroyImpl.Core.5a88aea72d58f816"(ptr %t), !dbg !111
// CHECK:STDOUT:   ret void, !dbg !113
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CInclusiveRange.Core(ptr sret({ i32, i32 }), i32, i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.Int.9452f4c51951679b.Core:Inc.Core.be1e879c1ad406d8"(ptr %self) #0 !dbg !116 {
// CHECK:STDOUT:   call void @"_COp:thunk:AddAssignWith.f3dbcb0eb30bf912.Core:Int.9452f4c51951679b.Core:AddAssignWith.8205c6f102d77a32.Core.9f13f11d0f136da9"(ptr %self, i32 1), !dbg !119
// CHECK:STDOUT:   ret void, !dbg !122
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSome.Optional.Core.f77c69684811415e(ptr sret({ i32, i1 }) %return, i32 %value) #0 !dbg !124 {
// CHECK:STDOUT:   call void @"_CSome.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.5a88aea72d58f816"(ptr %return, i32 %value), !dbg !129
// CHECK:STDOUT:   ret void, !dbg !130
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.28fc07694a6a49bf(ptr %t) #0 !dbg !132 {
// CHECK:STDOUT:   ret void, !dbg !137
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CNone.Optional.Core.f77c69684811415e(ptr sret({ i32, i1 }) %return) #0 !dbg !139 {
// CHECK:STDOUT:   call void @"_CNone.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.5a88aea72d58f816"(ptr %return), !dbg !142
// CHECK:STDOUT:   ret void, !dbg !143
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CHas.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.5a88aea72d58f816"(ptr %value) #0 !dbg !144 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %value, i64 4, !dbg !149
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !149
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !149
// CHECK:STDOUT:   ret i1 %2, !dbg !150
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noreturn
// CHECK:STDOUT: declare void @abort() #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CGet.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.5a88aea72d58f816"(ptr %value) #0 !dbg !152 {
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw i8, ptr %value, i64 0, !dbg !157
// CHECK:STDOUT:   %1 = load i32, ptr %value1, align 4, !dbg !157
// CHECK:STDOUT:   ret i32 %1, !dbg !158
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.DefaultOptionalStorage.535cb57531807375.68f9170c4cf15aab.Core:DestroyImpl.Core.5a88aea72d58f816"(ptr %self) #0 !dbg !160 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !163
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !163
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !163
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !164
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !165
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.28fc07694a6a49bf(ptr %value), !dbg !167
// CHECK:STDOUT:   br label %4, !dbg !168
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %3, %0
// CHECK:STDOUT:   ret void, !dbg !169
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:thunk:AddAssignWith.f3dbcb0eb30bf912.Core:Int.9452f4c51951679b.Core:AddAssignWith.8205c6f102d77a32.Core.9f13f11d0f136da9"(ptr %self, i32 %other) #3 !dbg !171 {
// CHECK:STDOUT:   %1 = call i32 @"_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.9384d87dcfe3a43a"(i32 %other), !dbg !175
// CHECK:STDOUT:   %2 = load i32, ptr %self, align 4, !dbg !175
// CHECK:STDOUT:   %3 = add i32 %2, %1, !dbg !175
// CHECK:STDOUT:   store i32 %3, ptr %self, align 4, !dbg !175
// CHECK:STDOUT:   ret void, !dbg !175
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CSome.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.5a88aea72d58f816"(ptr sret({ i32, i1 }) %return, i32 %self) #0 !dbg !179 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !188
// CHECK:STDOUT:   store i32 %self, ptr %value, align 4, !dbg !188
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !190
// CHECK:STDOUT:   store i8 1, ptr %has_value, align 1, !dbg !190
// CHECK:STDOUT:   ret void, !dbg !191
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CNone.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.5a88aea72d58f816"(ptr sret({ i32, i1 }) %return) #0 !dbg !193 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !200
// CHECK:STDOUT:   store i8 0, ptr %has_value, align 1, !dbg !200
// CHECK:STDOUT:   ret void, !dbg !201
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.9384d87dcfe3a43a"(i32 %self) #0 !dbg !202 {
// CHECK:STDOUT:   %1 = call i32 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self), !dbg !207
// CHECK:STDOUT:   ret i32 %1, !dbg !209
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self) #0 !dbg !211 {
// CHECK:STDOUT:   ret i32 %self, !dbg !217
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 3, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.e87528a40e01b146, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.28fc07694a6a49bf, { 0, 2, 1 }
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
// CHECK:STDOUT: !4 = !DIFile(filename: "break_continue.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{null}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!7, !6}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{null, !7}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = distinct !DISubprogram(name: "For", linkageName: "_CFor.Main", scope: null, file: !4, line: 17, type: !11, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !18 = !DILocation(line: 18, column: 18, scope: !16)
// CHECK:STDOUT: !19 = !DILocation(line: 18, column: 7, scope: !16)
// CHECK:STDOUT: !20 = !{!6, !7}
// CHECK:STDOUT: !21 = !DISubroutineType(types: !20)
// CHECK:STDOUT: !22 = !{!7, !7, !6}
// CHECK:STDOUT: !23 = !DISubroutineType(types: !22)
// CHECK:STDOUT: !24 = !{!7, !7}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !26 = !DILocation(line: 19, column: 9, scope: !16)
// CHECK:STDOUT: !27 = !DILocation(line: 19, column: 8, scope: !16)
// CHECK:STDOUT: !28 = !DILocation(line: 19, column: 16, scope: !16)
// CHECK:STDOUT: !29 = !DILocation(line: 20, column: 9, scope: !16)
// CHECK:STDOUT: !30 = !DILocation(line: 20, column: 8, scope: !16)
// CHECK:STDOUT: !31 = !DILocation(line: 20, column: 16, scope: !16)
// CHECK:STDOUT: !32 = !DILocation(line: 21, column: 5, scope: !16)
// CHECK:STDOUT: !33 = !DILocation(line: 18, column: 3, scope: !16)
// CHECK:STDOUT: !34 = !DILocation(line: 17, column: 1, scope: !16)
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8b2ac68f05aea700:core.SubobjectDestroy.Core", scope: null, file: !4, line: 18, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !38)
// CHECK:STDOUT: !36 = !DILocalVariable(arg: 1, scope: !35, type: !7)
// CHECK:STDOUT: !37 = !DILocation(line: 18, column: 7, scope: !35)
// CHECK:STDOUT: !38 = !{!36}
// CHECK:STDOUT: !41 = !DIFile(filename: "{{.*}}/prelude/range.carbon", directory: "")
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "NewCursor", linkageName: "_CNewCursor.IntRange.9452f4c51951679b.Core:Iterate.Core.be1e879c1ad406d8", scope: null, file: !41, line: 19, type: !21, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !49)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 1, scope: !42, type: !7)
// CHECK:STDOUT: !47 = !DILocation(line: 19, column: 43, scope: !42)
// CHECK:STDOUT: !48 = !DILocation(line: 19, column: 36, scope: !42)
// CHECK:STDOUT: !49 = !{!43}
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "Next", linkageName: "_CNext.IntRange.9452f4c51951679b.Core:Iterate.Core.be1e879c1ad406d8", scope: null, file: !41, line: 20, type: !23, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !72)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 1, scope: !50, type: !7)
// CHECK:STDOUT: !52 = !DILocalVariable(arg: 2, scope: !50, type: !6)
// CHECK:STDOUT: !57 = !DILocation(line: 21, column: 7, scope: !50)
// CHECK:STDOUT: !58 = !DILocation(line: 21, column: 27, scope: !50)
// CHECK:STDOUT: !60 = !DILocation(line: 22, column: 11, scope: !50)
// CHECK:STDOUT: !61 = !DILocation(line: 22, column: 19, scope: !50)
// CHECK:STDOUT: !62 = !DILocation(line: 22, column: 10, scope: !50)
// CHECK:STDOUT: !64 = !DILocation(line: 23, column: 9, scope: !50)
// CHECK:STDOUT: !65 = !{null, !6}
// CHECK:STDOUT: !66 = !DISubroutineType(types: !65)
// CHECK:STDOUT: !67 = !DILocation(line: 24, column: 38, scope: !50)
// CHECK:STDOUT: !68 = !DILocation(line: 24, column: 16, scope: !50)
// CHECK:STDOUT: !69 = !DILocation(line: 24, column: 9, scope: !50)
// CHECK:STDOUT: !70 = !DILocation(line: 26, column: 16, scope: !50)
// CHECK:STDOUT: !71 = !DILocation(line: 26, column: 9, scope: !50)
// CHECK:STDOUT: !72 = !{!51, !52}
// CHECK:STDOUT: !76 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !77 = distinct !DISubprogram(name: "HasValue", linkageName: "_CHasValue.Optional.Core.f77c69684811415e", scope: null, file: !76, line: 37, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !85)
// CHECK:STDOUT: !78 = !DILocalVariable(arg: 1, scope: !77, type: !7)
// CHECK:STDOUT: !83 = !DILocation(line: 38, column: 12, scope: !77)
// CHECK:STDOUT: !84 = !DILocation(line: 38, column: 5, scope: !77)
// CHECK:STDOUT: !85 = !{!78}
// CHECK:STDOUT: !86 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Optional.Core.f77c69684811415e", scope: null, file: !76, line: 40, type: !21, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !99)
// CHECK:STDOUT: !87 = !DILocalVariable(arg: 1, scope: !86, type: !7)
// CHECK:STDOUT: !91 = !DILocation(line: 370, column: 11, scope: !86)
// CHECK:STDOUT: !92 = !DILocation(line: 370, column: 7, scope: !86)
// CHECK:STDOUT: !93 = !DILocation(line: 370, column: 6, scope: !86)
// CHECK:STDOUT: !94 = !DILocation(line: 371, column: 5, scope: !86)
// CHECK:STDOUT: !95 = !DILocation(line: 370, column: 3, scope: !86)
// CHECK:STDOUT: !97 = !DILocation(line: 373, column: 10, scope: !86)
// CHECK:STDOUT: !98 = !DILocation(line: 373, column: 3, scope: !86)
// CHECK:STDOUT: !99 = !{!87}
// CHECK:STDOUT: !100 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !101 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.e87528a40e01b146", scope: null, file: !100, line: 32, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !107)
// CHECK:STDOUT: !102 = !DILocalVariable(arg: 1, scope: !101, type: !7)
// CHECK:STDOUT: !105 = !DILocation(line: 34, column: 5, scope: !101)
// CHECK:STDOUT: !106 = !DILocation(line: 32, column: 1, scope: !101)
// CHECK:STDOUT: !107 = !{!102}
// CHECK:STDOUT: !108 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2887b9df473da7c2", scope: null, file: !100, line: 32, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !114)
// CHECK:STDOUT: !109 = !DILocalVariable(arg: 1, scope: !108, type: !7)
// CHECK:STDOUT: !111 = !DILocation(line: 33, column: 5, scope: !108)
// CHECK:STDOUT: !113 = !DILocation(line: 32, column: 1, scope: !108)
// CHECK:STDOUT: !114 = !{!109}
// CHECK:STDOUT: !115 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !116 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Int.9452f4c51951679b.Core:Inc.Core.be1e879c1ad406d8", scope: null, file: !115, line: 396, type: !66, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !123)
// CHECK:STDOUT: !117 = !DILocalVariable(arg: 1, scope: !116, type: !6)
// CHECK:STDOUT: !119 = !DILocation(line: 398, column: 5, scope: !116)
// CHECK:STDOUT: !120 = !{null, !6, !6}
// CHECK:STDOUT: !121 = !DISubroutineType(types: !120)
// CHECK:STDOUT: !122 = !DILocation(line: 396, column: 3, scope: !116)
// CHECK:STDOUT: !123 = !{!117}
// CHECK:STDOUT: !124 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Optional.Core.f77c69684811415e", scope: null, file: !76, line: 34, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !131)
// CHECK:STDOUT: !125 = !DILocalVariable(arg: 1, scope: !124, type: !6)
// CHECK:STDOUT: !129 = !DILocation(line: 35, column: 12, scope: !124)
// CHECK:STDOUT: !130 = !DILocation(line: 35, column: 5, scope: !124)
// CHECK:STDOUT: !131 = !{!125}
// CHECK:STDOUT: !132 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.28fc07694a6a49bf", scope: null, file: !100, line: 32, type: !66, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !138)
// CHECK:STDOUT: !133 = !DILocalVariable(arg: 1, scope: !132, type: !6)
// CHECK:STDOUT: !137 = !DILocation(line: 32, column: 1, scope: !132)
// CHECK:STDOUT: !138 = !{!133}
// CHECK:STDOUT: !139 = distinct !DISubprogram(name: "None", linkageName: "_CNone.Optional.Core.f77c69684811415e", scope: null, file: !76, line: 31, type: !9, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !142 = !DILocation(line: 32, column: 12, scope: !139)
// CHECK:STDOUT: !143 = !DILocation(line: 32, column: 5, scope: !139)
// CHECK:STDOUT: !144 = distinct !DISubprogram(name: "Has", linkageName: "_CHas.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.5a88aea72d58f816", scope: null, file: !76, line: 164, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !151)
// CHECK:STDOUT: !145 = !DILocalVariable(arg: 1, scope: !144, type: !7)
// CHECK:STDOUT: !149 = !DILocation(line: 165, column: 12, scope: !144)
// CHECK:STDOUT: !150 = !DILocation(line: 165, column: 5, scope: !144)
// CHECK:STDOUT: !151 = !{!145}
// CHECK:STDOUT: !152 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.5a88aea72d58f816", scope: null, file: !76, line: 167, type: !21, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !159)
// CHECK:STDOUT: !153 = !DILocalVariable(arg: 1, scope: !152, type: !7)
// CHECK:STDOUT: !157 = !DILocation(line: 168, column: 12, scope: !152)
// CHECK:STDOUT: !158 = !DILocation(line: 168, column: 5, scope: !152)
// CHECK:STDOUT: !159 = !{!153}
// CHECK:STDOUT: !160 = distinct !DISubprogram(name: "Op", linkageName: "_COp.DefaultOptionalStorage.535cb57531807375.68f9170c4cf15aab.Core:DestroyImpl.Core.5a88aea72d58f816", scope: null, file: !76, line: 352, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !170)
// CHECK:STDOUT: !161 = !DILocalVariable(arg: 1, scope: !160, type: !7)
// CHECK:STDOUT: !163 = !DILocation(line: 353, column: 9, scope: !160)
// CHECK:STDOUT: !164 = !DILocation(line: 353, column: 8, scope: !160)
// CHECK:STDOUT: !165 = !DILocation(line: 354, column: 25, scope: !160)
// CHECK:STDOUT: !167 = !DILocation(line: 354, column: 7, scope: !160)
// CHECK:STDOUT: !168 = !DILocation(line: 353, column: 5, scope: !160)
// CHECK:STDOUT: !169 = !DILocation(line: 352, column: 3, scope: !160)
// CHECK:STDOUT: !170 = !{!161}
// CHECK:STDOUT: !171 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:AddAssignWith.f3dbcb0eb30bf912.Core:Int.9452f4c51951679b.Core:AddAssignWith.8205c6f102d77a32.Core.9f13f11d0f136da9", scope: null, file: !115, line: 331, type: !121, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !178)
// CHECK:STDOUT: !172 = !DILocalVariable(arg: 1, scope: !171, type: !6)
// CHECK:STDOUT: !173 = !DILocalVariable(arg: 2, scope: !171, type: !6)
// CHECK:STDOUT: !175 = !DILocation(line: 331, column: 3, scope: !171)
// CHECK:STDOUT: !176 = !{!6, !6}
// CHECK:STDOUT: !177 = !DISubroutineType(types: !176)
// CHECK:STDOUT: !178 = !{!172, !173}
// CHECK:STDOUT: !179 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.5a88aea72d58f816", scope: null, file: !76, line: 154, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !192)
// CHECK:STDOUT: !180 = !DILocalVariable(arg: 1, scope: !179, type: !6)
// CHECK:STDOUT: !188 = !DILocation(line: 160, column: 5, scope: !179)
// CHECK:STDOUT: !190 = !DILocation(line: 161, column: 5, scope: !179)
// CHECK:STDOUT: !191 = !DILocation(line: 162, column: 5, scope: !179)
// CHECK:STDOUT: !192 = !{!180}
// CHECK:STDOUT: !193 = distinct !DISubprogram(name: "None", linkageName: "_CNone.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.5a88aea72d58f816", scope: null, file: !76, line: 148, type: !9, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !200 = !DILocation(line: 151, column: 5, scope: !193)
// CHECK:STDOUT: !201 = !DILocation(line: 152, column: 5, scope: !193)
// CHECK:STDOUT: !202 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.9384d87dcfe3a43a", scope: null, file: !115, line: 64, type: !177, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !210)
// CHECK:STDOUT: !203 = !DILocalVariable(arg: 1, scope: !202, type: !6)
// CHECK:STDOUT: !207 = !DILocation(line: 66, column: 17, scope: !202)
// CHECK:STDOUT: !209 = !DILocation(line: 66, column: 5, scope: !202)
// CHECK:STDOUT: !210 = !{!203}
// CHECK:STDOUT: !211 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8", scope: null, file: !115, line: 59, type: !177, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !218)
// CHECK:STDOUT: !212 = !DILocalVariable(arg: 1, scope: !211, type: !6)
// CHECK:STDOUT: !217 = !DILocation(line: 59, column: 28, scope: !211)
// CHECK:STDOUT: !218 = !{!212}
// CHECK:STDOUT:
