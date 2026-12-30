// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/for/for.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/for/for.carbon

fn F();
fn G();
fn H();

fn For() {
  F();
  for (_: i32 in Core.Range(100)) {
    G();
  }
  H();
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'for.carbon'
// CHECK:STDOUT: source_filename = "for.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @int_1.68a = internal constant i32 1
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon = internal constant { ptr, i64 } { ptr @0, i64 57 }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CF.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CG.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CH.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CFor.Main() #0 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_32.1.temp = alloca { i32, i32 }, align 4, !dbg !17
// CHECK:STDOUT:   %var = alloca i32, align 4, !dbg !18
// CHECK:STDOUT:   %.loc19_33.1.temp = alloca { i32, i1 }, align 4, !dbg !18
// CHECK:STDOUT:   call void @_CF.Main(), !dbg !15
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc19_32.1.temp), !dbg !17
// CHECK:STDOUT:   call void @_CRange.Core(ptr %.loc19_32.1.temp, i32 100), !dbg !17
// CHECK:STDOUT:   %IntRange.as.Iterate.impl.NewCursor.call = call i32 @"_CNewCursor.IntRange.e1be0ef58f3b95bf.Core:Iterate.Core.be1e879c1ad406d8"(ptr %.loc19_32.1.temp), !dbg !18
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %var), !dbg !18
// CHECK:STDOUT:   store i32 %IntRange.as.Iterate.impl.NewCursor.call, ptr %var, align 4, !dbg !18
// CHECK:STDOUT:   br label %for.next, !dbg !18
// CHECK:STDOUT:
// CHECK:STDOUT: for.next:                                         ; preds = %for.body, %entry
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc19_33.1.temp), !dbg !18
// CHECK:STDOUT:   call void @"_CNext.IntRange.e1be0ef58f3b95bf.Core:Iterate.Core.be1e879c1ad406d8"(ptr %.loc19_33.1.temp, ptr %.loc19_32.1.temp, ptr %var), !dbg !18
// CHECK:STDOUT:   %Optional.HasValue.call = call i1 @_CHasValue.Optional.Core.411349b5e666600c(ptr %.loc19_33.1.temp), !dbg !18
// CHECK:STDOUT:   br i1 %Optional.HasValue.call, label %for.body, label %for.done, !dbg !18
// CHECK:STDOUT:
// CHECK:STDOUT: for.body:                                         ; preds = %for.next
// CHECK:STDOUT:   %Optional.Get.call = call i32 @_CGet.Optional.Core.411349b5e666600c(ptr %.loc19_33.1.temp), !dbg !18
// CHECK:STDOUT:   call void @_CG.Main(), !dbg !25
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.55429db2a035d362(ptr %.loc19_33.1.temp), !dbg !18
// CHECK:STDOUT:   br label %for.next, !dbg !26
// CHECK:STDOUT:
// CHECK:STDOUT: for.done:                                         ; preds = %for.next
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.55429db2a035d362(ptr %.loc19_33.1.temp), !dbg !18
// CHECK:STDOUT:   call void @_CH.Main(), !dbg !27
// CHECK:STDOUT:   ret void, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CRange.Core(ptr sret({ i32, i32 }), i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.bc7fb165ecf5b789:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !29 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9a928ac2b74919d0(ptr %self), !dbg !31
// CHECK:STDOUT:   ret void, !dbg !31
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CNewCursor.IntRange.e1be0ef58f3b95bf.Core:Iterate.Core.be1e879c1ad406d8"(ptr %self) #0 !dbg !36 {
// CHECK:STDOUT:   %start = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !41
// CHECK:STDOUT:   %1 = load i32, ptr %start, align 4, !dbg !41
// CHECK:STDOUT:   ret i32 %1, !dbg !42
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CNext.IntRange.e1be0ef58f3b95bf.Core:Iterate.Core.be1e879c1ad406d8"(ptr sret({ i32, i1 }) %return, ptr %self, ptr %cursor) #0 !dbg !44 {
// CHECK:STDOUT:   %1 = alloca i32, align 4, !dbg !51
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !51
// CHECK:STDOUT:   %2 = load i32, ptr %cursor, align 4, !dbg !52
// CHECK:STDOUT:   store i32 %2, ptr %1, align 4, !dbg !51
// CHECK:STDOUT:   %end = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !55
// CHECK:STDOUT:   %3 = load i32, ptr %end, align 4, !dbg !55
// CHECK:STDOUT:   %4 = load i32, ptr %1, align 4, !dbg !54
// CHECK:STDOUT:   %5 = icmp slt i32 %4, %3, !dbg !54
// CHECK:STDOUT:   br i1 %5, label %6, label %8, !dbg !56
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %0
// CHECK:STDOUT:   call void @"_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.be1e879c1ad406d8"(ptr %cursor), !dbg !58
// CHECK:STDOUT:   %7 = load i32, ptr %1, align 4, !dbg !61
// CHECK:STDOUT:   call void @_CSome.Optional.Core.411349b5e666600c(ptr %return, i32 %7), !dbg !62
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %1), !dbg !51
// CHECK:STDOUT:   ret void, !dbg !63
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %0
// CHECK:STDOUT:   call void @_CNone.Optional.Core.411349b5e666600c(ptr %return), !dbg !64
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %1), !dbg !51
// CHECK:STDOUT:   ret void, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CHasValue.Optional.Core.411349b5e666600c(ptr %self) #0 !dbg !73 {
// CHECK:STDOUT:   %1 = call i1 @"_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e"(ptr %self), !dbg !79
// CHECK:STDOUT:   ret i1 %1, !dbg !80
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Optional.Core.411349b5e666600c(ptr %self) #0 !dbg !82 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.411349b5e666600c(ptr %self), !dbg !87
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !88
// CHECK:STDOUT:   br i1 %2, label %3, label %5, !dbg !89
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !90
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !90
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !90
// CHECK:STDOUT:   %4 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !90
// CHECK:STDOUT:   call void @abort(), !dbg !90
// CHECK:STDOUT:   br label %5, !dbg !91
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %3, %0
// CHECK:STDOUT:   %6 = call i32 @"_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e"(ptr %self), !dbg !93
// CHECK:STDOUT:   ret i32 %6, !dbg !94
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.55429db2a035d362(ptr %t) #0 !dbg !97 {
// CHECK:STDOUT:   call void @"_COp.bc7fb165ecf5b789:core.SubobjectDestroy.Core"(ptr %t), !dbg !101
// CHECK:STDOUT:   ret void, !dbg !102
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.9a928ac2b74919d0(ptr %t) #0 !dbg !104 {
// CHECK:STDOUT:   call void @"_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.3fa9c6de9f27f94e"(ptr %t), !dbg !107
// CHECK:STDOUT:   ret void, !dbg !109
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CInclusiveRange.Core(ptr sret({ i32, i32 }), i32, i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.be1e879c1ad406d8"(ptr %self) #0 !dbg !112 {
// CHECK:STDOUT:   %temp = alloca i32, align 4, !dbg !116
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !116
// CHECK:STDOUT:   store i32 1, ptr %temp, align 4, !dbg !116
// CHECK:STDOUT:   call void @"_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.0c3b49f69866960a"(ptr %self, i32 1), !dbg !115
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %temp), !dbg !116
// CHECK:STDOUT:   ret void, !dbg !119
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSome.Optional.Core.411349b5e666600c(ptr sret({ i32, i1 }) %return, i32 %value) #0 !dbg !121 {
// CHECK:STDOUT:   call void @"_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e"(ptr %return, i32 %value), !dbg !126
// CHECK:STDOUT:   ret void, !dbg !127
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %t) #0 !dbg !129 {
// CHECK:STDOUT:   ret void, !dbg !134
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CNone.Optional.Core.411349b5e666600c(ptr sret({ i32, i1 }) %return) #0 !dbg !136 {
// CHECK:STDOUT:   call void @"_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e"(ptr %return), !dbg !139
// CHECK:STDOUT:   ret void, !dbg !140
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e"(ptr %value) #0 !dbg !141 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %value, i64 4, !dbg !146
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !146
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !146
// CHECK:STDOUT:   ret i1 %2, !dbg !147
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noreturn
// CHECK:STDOUT: declare void @abort() #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e"(ptr %value) #0 !dbg !149 {
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw i8, ptr %value, i64 0, !dbg !154
// CHECK:STDOUT:   %1 = load i32, ptr %value1, align 4, !dbg !154
// CHECK:STDOUT:   ret i32 %1, !dbg !155
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.3fa9c6de9f27f94e"(ptr %self) #0 !dbg !157 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !160
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !160
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !160
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !161
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !162
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %value), !dbg !164
// CHECK:STDOUT:   br label %4, !dbg !165
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %3, %0
// CHECK:STDOUT:   ret void, !dbg !166
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.0c3b49f69866960a"(ptr %self, i32 %other) #3 !dbg !168 {
// CHECK:STDOUT:   %temp = alloca i32, align 4, !dbg !172
// CHECK:STDOUT:   %1 = call i32 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.63bd6fc28158f701"(i32 %other), !dbg !172
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !172
// CHECK:STDOUT:   store i32 %1, ptr %temp, align 4, !dbg !172
// CHECK:STDOUT:   %2 = load i32, ptr %temp, align 4, !dbg !172
// CHECK:STDOUT:   %3 = load i32, ptr %self, align 4, !dbg !172
// CHECK:STDOUT:   %4 = add i32 %3, %2, !dbg !172
// CHECK:STDOUT:   store i32 %4, ptr %self, align 4, !dbg !172
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %temp), !dbg !172
// CHECK:STDOUT:   ret void, !dbg !172
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e"(ptr sret({ i32, i1 }) %return, i32 %self) #0 !dbg !176 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !185
// CHECK:STDOUT:   store i32 %self, ptr %value, align 4, !dbg !185
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !187
// CHECK:STDOUT:   store i8 1, ptr %has_value, align 1, !dbg !187
// CHECK:STDOUT:   ret void, !dbg !188
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e"(ptr sret({ i32, i1 }) %return) #0 !dbg !190 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !197
// CHECK:STDOUT:   store i8 0, ptr %has_value, align 1, !dbg !197
// CHECK:STDOUT:   ret void, !dbg !198
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.63bd6fc28158f701"(i32 %self) #0 !dbg !199 {
// CHECK:STDOUT:   %temp = alloca i32, align 4, !dbg !204
// CHECK:STDOUT:   %1 = call i32 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self), !dbg !204
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !204
// CHECK:STDOUT:   store i32 %1, ptr %temp, align 4, !dbg !204
// CHECK:STDOUT:   %2 = load i32, ptr %temp, align 4, !dbg !204
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %temp), !dbg !204
// CHECK:STDOUT:   ret i32 %2, !dbg !206
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self) #0 !dbg !208 {
// CHECK:STDOUT:   ret i32 %self, !dbg !214
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 2, 3, 6, 5, 4 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.55429db2a035d362, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ff96e1fc24ffe9c2, { 0, 1, 2, 5, 4, 3 }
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
// CHECK:STDOUT: !4 = !DIFile(filename: "for.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{null}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!9, !6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !9}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = distinct !DISubprogram(name: "For", linkageName: "_CFor.Main", scope: null, file: !4, line: 17, type: !8, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !15 = !DILocation(line: 18, column: 3, scope: !14)
// CHECK:STDOUT: !17 = !DILocation(line: 19, column: 18, scope: !14)
// CHECK:STDOUT: !18 = !DILocation(line: 19, column: 7, scope: !14)
// CHECK:STDOUT: !19 = !{!6, !9}
// CHECK:STDOUT: !20 = !DISubroutineType(types: !19)
// CHECK:STDOUT: !21 = !{!9, !9, !6}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !23 = !{!9, !9}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !25 = !DILocation(line: 20, column: 5, scope: !14)
// CHECK:STDOUT: !26 = !DILocation(line: 19, column: 3, scope: !14)
// CHECK:STDOUT: !27 = !DILocation(line: 22, column: 3, scope: !14)
// CHECK:STDOUT: !28 = !DILocation(line: 17, column: 1, scope: !14)
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "Op", linkageName: "_COp.bc7fb165ecf5b789:core.SubobjectDestroy.Core", scope: null, file: !4, line: 19, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !32)
// CHECK:STDOUT: !30 = !DILocalVariable(arg: 1, scope: !29, type: !9)
// CHECK:STDOUT: !31 = !DILocation(line: 19, column: 7, scope: !29)
// CHECK:STDOUT: !32 = !{!30}
// CHECK:STDOUT: !35 = !DIFile(filename: "{{.*}}/prelude/range.carbon", directory: "")
// CHECK:STDOUT: !36 = distinct !DISubprogram(name: "NewCursor", linkageName: "_CNewCursor.IntRange.e1be0ef58f3b95bf.Core:Iterate.Core.be1e879c1ad406d8", scope: null, file: !35, line: 19, type: !20, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !43)
// CHECK:STDOUT: !37 = !DILocalVariable(arg: 1, scope: !36, type: !9)
// CHECK:STDOUT: !41 = !DILocation(line: 19, column: 43, scope: !36)
// CHECK:STDOUT: !42 = !DILocation(line: 19, column: 36, scope: !36)
// CHECK:STDOUT: !43 = !{!37}
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "Next", linkageName: "_CNext.IntRange.e1be0ef58f3b95bf.Core:Iterate.Core.be1e879c1ad406d8", scope: null, file: !35, line: 20, type: !22, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !68)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 1, scope: !44, type: !9)
// CHECK:STDOUT: !46 = !DILocalVariable(arg: 2, scope: !44, type: !6)
// CHECK:STDOUT: !51 = !DILocation(line: 21, column: 7, scope: !44)
// CHECK:STDOUT: !52 = !DILocation(line: 21, column: 27, scope: !44)
// CHECK:STDOUT: !54 = !DILocation(line: 22, column: 11, scope: !44)
// CHECK:STDOUT: !55 = !DILocation(line: 22, column: 19, scope: !44)
// CHECK:STDOUT: !56 = !DILocation(line: 22, column: 10, scope: !44)
// CHECK:STDOUT: !58 = !DILocation(line: 23, column: 9, scope: !44)
// CHECK:STDOUT: !59 = !{null, !6}
// CHECK:STDOUT: !60 = !DISubroutineType(types: !59)
// CHECK:STDOUT: !61 = !DILocation(line: 24, column: 38, scope: !44)
// CHECK:STDOUT: !62 = !DILocation(line: 24, column: 16, scope: !44)
// CHECK:STDOUT: !63 = !DILocation(line: 24, column: 9, scope: !44)
// CHECK:STDOUT: !64 = !DILocation(line: 26, column: 16, scope: !44)
// CHECK:STDOUT: !65 = !{!9}
// CHECK:STDOUT: !66 = !DISubroutineType(types: !65)
// CHECK:STDOUT: !67 = !DILocation(line: 26, column: 9, scope: !44)
// CHECK:STDOUT: !68 = !{!45, !46}
// CHECK:STDOUT: !72 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !73 = distinct !DISubprogram(name: "HasValue", linkageName: "_CHasValue.Optional.Core.411349b5e666600c", scope: null, file: !72, line: 37, type: !24, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !81)
// CHECK:STDOUT: !74 = !DILocalVariable(arg: 1, scope: !73, type: !9)
// CHECK:STDOUT: !79 = !DILocation(line: 38, column: 12, scope: !73)
// CHECK:STDOUT: !80 = !DILocation(line: 38, column: 5, scope: !73)
// CHECK:STDOUT: !81 = !{!74}
// CHECK:STDOUT: !82 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Optional.Core.411349b5e666600c", scope: null, file: !72, line: 40, type: !20, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !95)
// CHECK:STDOUT: !83 = !DILocalVariable(arg: 1, scope: !82, type: !9)
// CHECK:STDOUT: !87 = !DILocation(line: 370, column: 11, scope: !82)
// CHECK:STDOUT: !88 = !DILocation(line: 370, column: 7, scope: !82)
// CHECK:STDOUT: !89 = !DILocation(line: 370, column: 6, scope: !82)
// CHECK:STDOUT: !90 = !DILocation(line: 371, column: 5, scope: !82)
// CHECK:STDOUT: !91 = !DILocation(line: 370, column: 3, scope: !82)
// CHECK:STDOUT: !93 = !DILocation(line: 373, column: 10, scope: !82)
// CHECK:STDOUT: !94 = !DILocation(line: 373, column: 3, scope: !82)
// CHECK:STDOUT: !95 = !{!83}
// CHECK:STDOUT: !96 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !97 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.55429db2a035d362", scope: null, file: !96, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !103)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 1, scope: !97, type: !9)
// CHECK:STDOUT: !101 = !DILocation(line: 34, column: 5, scope: !97)
// CHECK:STDOUT: !102 = !DILocation(line: 32, column: 1, scope: !97)
// CHECK:STDOUT: !103 = !{!98}
// CHECK:STDOUT: !104 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.9a928ac2b74919d0", scope: null, file: !96, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !110)
// CHECK:STDOUT: !105 = !DILocalVariable(arg: 1, scope: !104, type: !9)
// CHECK:STDOUT: !107 = !DILocation(line: 33, column: 5, scope: !104)
// CHECK:STDOUT: !109 = !DILocation(line: 32, column: 1, scope: !104)
// CHECK:STDOUT: !110 = !{!105}
// CHECK:STDOUT: !111 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !112 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.be1e879c1ad406d8", scope: null, file: !111, line: 396, type: !60, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !120)
// CHECK:STDOUT: !113 = !DILocalVariable(arg: 1, scope: !112, type: !6)
// CHECK:STDOUT: !115 = !DILocation(line: 398, column: 5, scope: !112)
// CHECK:STDOUT: !116 = !DILocation(line: 398, column: 13, scope: !112)
// CHECK:STDOUT: !117 = !{null, !6, !6}
// CHECK:STDOUT: !118 = !DISubroutineType(types: !117)
// CHECK:STDOUT: !119 = !DILocation(line: 396, column: 3, scope: !112)
// CHECK:STDOUT: !120 = !{!113}
// CHECK:STDOUT: !121 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Optional.Core.411349b5e666600c", scope: null, file: !72, line: 34, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !128)
// CHECK:STDOUT: !122 = !DILocalVariable(arg: 1, scope: !121, type: !6)
// CHECK:STDOUT: !126 = !DILocation(line: 35, column: 12, scope: !121)
// CHECK:STDOUT: !127 = !DILocation(line: 35, column: 5, scope: !121)
// CHECK:STDOUT: !128 = !{!122}
// CHECK:STDOUT: !129 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ff96e1fc24ffe9c2", scope: null, file: !96, line: 32, type: !60, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !135)
// CHECK:STDOUT: !130 = !DILocalVariable(arg: 1, scope: !129, type: !6)
// CHECK:STDOUT: !134 = !DILocation(line: 32, column: 1, scope: !129)
// CHECK:STDOUT: !135 = !{!130}
// CHECK:STDOUT: !136 = distinct !DISubprogram(name: "None", linkageName: "_CNone.Optional.Core.411349b5e666600c", scope: null, file: !72, line: 31, type: !66, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !139 = !DILocation(line: 32, column: 12, scope: !136)
// CHECK:STDOUT: !140 = !DILocation(line: 32, column: 5, scope: !136)
// CHECK:STDOUT: !141 = distinct !DISubprogram(name: "Has", linkageName: "_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e", scope: null, file: !72, line: 164, type: !24, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !148)
// CHECK:STDOUT: !142 = !DILocalVariable(arg: 1, scope: !141, type: !9)
// CHECK:STDOUT: !146 = !DILocation(line: 165, column: 12, scope: !141)
// CHECK:STDOUT: !147 = !DILocation(line: 165, column: 5, scope: !141)
// CHECK:STDOUT: !148 = !{!142}
// CHECK:STDOUT: !149 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e", scope: null, file: !72, line: 167, type: !20, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !156)
// CHECK:STDOUT: !150 = !DILocalVariable(arg: 1, scope: !149, type: !9)
// CHECK:STDOUT: !154 = !DILocation(line: 168, column: 12, scope: !149)
// CHECK:STDOUT: !155 = !DILocation(line: 168, column: 5, scope: !149)
// CHECK:STDOUT: !156 = !{!150}
// CHECK:STDOUT: !157 = distinct !DISubprogram(name: "Op", linkageName: "_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.3fa9c6de9f27f94e", scope: null, file: !72, line: 352, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !167)
// CHECK:STDOUT: !158 = !DILocalVariable(arg: 1, scope: !157, type: !9)
// CHECK:STDOUT: !160 = !DILocation(line: 353, column: 9, scope: !157)
// CHECK:STDOUT: !161 = !DILocation(line: 353, column: 8, scope: !157)
// CHECK:STDOUT: !162 = !DILocation(line: 354, column: 25, scope: !157)
// CHECK:STDOUT: !164 = !DILocation(line: 354, column: 7, scope: !157)
// CHECK:STDOUT: !165 = !DILocation(line: 353, column: 5, scope: !157)
// CHECK:STDOUT: !166 = !DILocation(line: 352, column: 3, scope: !157)
// CHECK:STDOUT: !167 = !{!158}
// CHECK:STDOUT: !168 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.0c3b49f69866960a", scope: null, file: !111, line: 331, type: !118, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !175)
// CHECK:STDOUT: !169 = !DILocalVariable(arg: 1, scope: !168, type: !6)
// CHECK:STDOUT: !170 = !DILocalVariable(arg: 2, scope: !168, type: !6)
// CHECK:STDOUT: !172 = !DILocation(line: 331, column: 3, scope: !168)
// CHECK:STDOUT: !173 = !{!6, !6}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !175 = !{!169, !170}
// CHECK:STDOUT: !176 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e", scope: null, file: !72, line: 154, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !189)
// CHECK:STDOUT: !177 = !DILocalVariable(arg: 1, scope: !176, type: !6)
// CHECK:STDOUT: !185 = !DILocation(line: 160, column: 5, scope: !176)
// CHECK:STDOUT: !187 = !DILocation(line: 161, column: 5, scope: !176)
// CHECK:STDOUT: !188 = !DILocation(line: 162, column: 5, scope: !176)
// CHECK:STDOUT: !189 = !{!177}
// CHECK:STDOUT: !190 = distinct !DISubprogram(name: "None", linkageName: "_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e", scope: null, file: !72, line: 148, type: !66, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !197 = !DILocation(line: 151, column: 5, scope: !190)
// CHECK:STDOUT: !198 = !DILocation(line: 152, column: 5, scope: !190)
// CHECK:STDOUT: !199 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.63bd6fc28158f701", scope: null, file: !111, line: 64, type: !174, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !207)
// CHECK:STDOUT: !200 = !DILocalVariable(arg: 1, scope: !199, type: !6)
// CHECK:STDOUT: !204 = !DILocation(line: 66, column: 17, scope: !199)
// CHECK:STDOUT: !206 = !DILocation(line: 66, column: 5, scope: !199)
// CHECK:STDOUT: !207 = !{!200}
// CHECK:STDOUT: !208 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8", scope: null, file: !111, line: 59, type: !174, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !215)
// CHECK:STDOUT: !209 = !DILocalVariable(arg: 1, scope: !208, type: !6)
// CHECK:STDOUT: !214 = !DILocation(line: 59, column: 28, scope: !208)
// CHECK:STDOUT: !215 = !{!209}
// CHECK:STDOUT:
