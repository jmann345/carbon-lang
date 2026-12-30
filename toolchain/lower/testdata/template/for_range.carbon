// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/for_range.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/for_range.carbon

// --- range_param_called_array.carbon
library "[[@TEST_NAME]]";

fn Sum[template T: type](a: T) -> i32 {
  var s: i32 = 0;
  for (x: i32 in a) {
    s += x;
  }
  return s;
}

fn Use(a: array(i32, 3)) -> i32 {
  return Sum(a);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'range_param_called_array.carbon'
// CHECK:STDOUT: source_filename = "range_param_called_array.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @const = internal constant i32 1
// CHECK:STDOUT: @const.1 = internal constant i64 1
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon = internal constant { ptr, i64 } { ptr @0, i64 57 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %a) #0 !dbg !12 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Sum.call = call i32 @_CSum.Main.706e3454b5f1c0c7(ptr %a), !dbg !18
// CHECK:STDOUT:   ret i32 %Sum.call, !dbg !19
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.bc7fb165ecf5b789:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !21 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9a928ac2b74919d0(ptr %self), !dbg !23
// CHECK:STDOUT:   ret void, !dbg !23
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CSum.Main.706e3454b5f1c0c7(ptr %a) #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %s.var = alloca i32, align 4, !dbg !30
// CHECK:STDOUT:   %var = alloca i32, align 4, !dbg !34
// CHECK:STDOUT:   %.960.temp = alloca { i32, i1 }, align 4, !dbg !34
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %s.var), !dbg !30
// CHECK:STDOUT:   store i32 0, ptr %s.var, align 4, !dbg !30
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %var), !dbg !34
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.call = call i32 @"_CNewCursor.Array.bf8e1a1b849f0170.Core:Iterate.Core.f2fdd12df18b4320"(ptr %a), !dbg !34
// CHECK:STDOUT:   store i32 %Array.as.Iterate.impl.NewCursor.call, ptr %var, align 4, !dbg !34
// CHECK:STDOUT:   br label %for.next, !dbg !34
// CHECK:STDOUT:
// CHECK:STDOUT: for.next:                                         ; preds = %for.body, %entry
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.960.temp), !dbg !34
// CHECK:STDOUT:   call void @"_CNext.Array.bf8e1a1b849f0170.Core:Iterate.Core.f2fdd12df18b4320"(ptr %.960.temp, ptr %a, ptr %var), !dbg !34
// CHECK:STDOUT:   %Optional.HasValue.call = call i1 @_CHasValue.Optional.Core.411349b5e666600c(ptr %.960.temp), !dbg !34
// CHECK:STDOUT:   br i1 %Optional.HasValue.call, label %for.body, label %for.done, !dbg !34
// CHECK:STDOUT:
// CHECK:STDOUT: for.body:                                         ; preds = %for.next
// CHECK:STDOUT:   %Optional.Get.call = call i32 @_CGet.Optional.Core.411349b5e666600c(ptr %.960.temp), !dbg !34
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.call = load i32, ptr %s.var, align 4, !dbg !39
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.call1 = add i32 %Int.as.AddAssignWith.impl.Op.call, %Optional.Get.call, !dbg !39
// CHECK:STDOUT:   store i32 %Int.as.AddAssignWith.impl.Op.call1, ptr %s.var, align 4, !dbg !39
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.55429db2a035d362(ptr %.960.temp), !dbg !34
// CHECK:STDOUT:   br label %for.next, !dbg !41
// CHECK:STDOUT:
// CHECK:STDOUT: for.done:                                         ; preds = %for.next
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.55429db2a035d362(ptr %.960.temp), !dbg !34
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %var), !dbg !34
// CHECK:STDOUT:   %.loc8 = load i32, ptr %s.var, align 4, !dbg !44
// CHECK:STDOUT:   ret i32 %.loc8, !dbg !45
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.9a928ac2b74919d0(ptr %t) #0 !dbg !48 {
// CHECK:STDOUT:   call void @"_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.3fa9c6de9f27f94e"(ptr %t), !dbg !51
// CHECK:STDOUT:   ret void, !dbg !53
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CNewCursor.Array.bf8e1a1b849f0170.Core:Iterate.Core.f2fdd12df18b4320"(ptr %self) #0 !dbg !57 {
// CHECK:STDOUT:   ret i32 0, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CNext.Array.bf8e1a1b849f0170.Core:Iterate.Core.f2fdd12df18b4320"(ptr sret({ i32, i1 }) %return, ptr %self, ptr %cursor) #0 !dbg !64 {
// CHECK:STDOUT:   %1 = load i32, ptr %cursor, align 4, !dbg !71
// CHECK:STDOUT:   %2 = icmp slt i32 %1, 3, !dbg !71
// CHECK:STDOUT:   br i1 %2, label %3, label %8, !dbg !72
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   call void @"_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.be1e879c1ad406d8"(ptr %cursor), !dbg !74
// CHECK:STDOUT:   %4 = load i32, ptr %cursor, align 4, !dbg !76
// CHECK:STDOUT:   %5 = sub i32 %4, 1, !dbg !76
// CHECK:STDOUT:   %6 = sext i32 %5 to i64, !dbg !75
// CHECK:STDOUT:   %array.index = getelementptr inbounds [4 x i8], ptr %self, i64 %6, !dbg !75
// CHECK:STDOUT:   %7 = load i32, ptr %array.index, align 4, !dbg !75
// CHECK:STDOUT:   call void @_CSome.Optional.Core.411349b5e666600c(ptr %return, i32 %7), !dbg !77
// CHECK:STDOUT:   ret void, !dbg !80
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %0
// CHECK:STDOUT:   call void @_CNone.Optional.Core.411349b5e666600c(ptr %return), !dbg !81
// CHECK:STDOUT:   ret void, !dbg !84
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CHasValue.Optional.Core.411349b5e666600c(ptr %self) #0 !dbg !89 {
// CHECK:STDOUT:   %1 = call i1 @"_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e"(ptr %self), !dbg !95
// CHECK:STDOUT:   ret i1 %1, !dbg !96
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Optional.Core.411349b5e666600c(ptr %self) #0 !dbg !98 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.411349b5e666600c(ptr %self), !dbg !103
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !104
// CHECK:STDOUT:   br i1 %2, label %3, label %5, !dbg !105
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !106
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !106
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !106
// CHECK:STDOUT:   %4 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !106
// CHECK:STDOUT:   call void @abort(), !dbg !106
// CHECK:STDOUT:   br label %5, !dbg !107
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %3, %0
// CHECK:STDOUT:   %6 = call i32 @"_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e"(ptr %self), !dbg !109
// CHECK:STDOUT:   ret i32 %6, !dbg !110
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.55429db2a035d362(ptr %t) #0 !dbg !112 {
// CHECK:STDOUT:   call void @"_COp.bc7fb165ecf5b789:core.SubobjectDestroy.Core"(ptr %t), !dbg !116
// CHECK:STDOUT:   ret void, !dbg !117
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %t) #0 !dbg !119 {
// CHECK:STDOUT:   ret void, !dbg !124
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.3fa9c6de9f27f94e"(ptr %self) #0 !dbg !126 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !129
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !129
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !129
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !130
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !131
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %value), !dbg !133
// CHECK:STDOUT:   br label %4, !dbg !134
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %3, %0
// CHECK:STDOUT:   ret void, !dbg !135
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.be1e879c1ad406d8"(ptr %self) #0 !dbg !138 {
// CHECK:STDOUT:   %temp = alloca i32, align 4, !dbg !142
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !142
// CHECK:STDOUT:   store i32 1, ptr %temp, align 4, !dbg !142
// CHECK:STDOUT:   call void @"_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.0c3b49f69866960a"(ptr %self, i32 1), !dbg !141
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.532282f4172ef384(ptr %temp), !dbg !142
// CHECK:STDOUT:   ret void, !dbg !145
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSome.Optional.Core.411349b5e666600c(ptr sret({ i32, i1 }) %return, i32 %value) #0 !dbg !147 {
// CHECK:STDOUT:   call void @"_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e"(ptr %return, i32 %value), !dbg !152
// CHECK:STDOUT:   ret void, !dbg !153
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CNone.Optional.Core.411349b5e666600c(ptr sret({ i32, i1 }) %return) #0 !dbg !155 {
// CHECK:STDOUT:   call void @"_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e"(ptr %return), !dbg !158
// CHECK:STDOUT:   ret void, !dbg !159
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e"(ptr %value) #0 !dbg !160 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %value, i64 4, !dbg !165
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !165
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !165
// CHECK:STDOUT:   ret i1 %2, !dbg !166
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noreturn
// CHECK:STDOUT: declare void @abort() #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e"(ptr %value) #0 !dbg !168 {
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw i8, ptr %value, i64 0, !dbg !173
// CHECK:STDOUT:   %1 = load i32, ptr %value1, align 4, !dbg !173
// CHECK:STDOUT:   ret i32 %1, !dbg !174
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.0c3b49f69866960a"(ptr %self, i32 %other) #3 !dbg !176 {
// CHECK:STDOUT:   %temp = alloca i32, align 4, !dbg !180
// CHECK:STDOUT:   %1 = call i32 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.63bd6fc28158f701"(i32 %other), !dbg !180
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !180
// CHECK:STDOUT:   store i32 %1, ptr %temp, align 4, !dbg !180
// CHECK:STDOUT:   %2 = load i32, ptr %temp, align 4, !dbg !180
// CHECK:STDOUT:   %3 = load i32, ptr %self, align 4, !dbg !180
// CHECK:STDOUT:   %4 = add i32 %3, %2, !dbg !180
// CHECK:STDOUT:   store i32 %4, ptr %self, align 4, !dbg !180
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.532282f4172ef384(ptr %temp), !dbg !180
// CHECK:STDOUT:   ret void, !dbg !180
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.532282f4172ef384(ptr %t) #0 !dbg !184 {
// CHECK:STDOUT:   ret void, !dbg !189
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e"(ptr sret({ i32, i1 }) %return, i32 %self) #0 !dbg !191 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !200
// CHECK:STDOUT:   store i32 %self, ptr %value, align 4, !dbg !200
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !202
// CHECK:STDOUT:   store i8 1, ptr %has_value, align 1, !dbg !202
// CHECK:STDOUT:   ret void, !dbg !203
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e"(ptr sret({ i32, i1 }) %return) #0 !dbg !205 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !212
// CHECK:STDOUT:   store i8 0, ptr %has_value, align 1, !dbg !212
// CHECK:STDOUT:   ret void, !dbg !213
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.63bd6fc28158f701"(i32 %self) #0 !dbg !214 {
// CHECK:STDOUT:   %temp = alloca i32, align 4, !dbg !219
// CHECK:STDOUT:   %1 = call i32 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self), !dbg !219
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !219
// CHECK:STDOUT:   store i32 %1, ptr %temp, align 4, !dbg !219
// CHECK:STDOUT:   %2 = load i32, ptr %temp, align 4, !dbg !219
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.532282f4172ef384(ptr %temp), !dbg !219
// CHECK:STDOUT:   ret i32 %2, !dbg !221
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self) #0 !dbg !223 {
// CHECK:STDOUT:   ret i32 %self, !dbg !229
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 2, 5, 4, 3 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.55429db2a035d362, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.532282f4172ef384, { 0, 2, 1 }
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
// CHECK:STDOUT: !4 = !DIFile(filename: "range_param_called_array.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!6, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{null, !7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !4, line: 11, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !20)
// CHECK:STDOUT: !13 = !DILocalVariable(arg: 1, scope: !12, type: !7)
// CHECK:STDOUT: !18 = !DILocation(line: 12, column: 10, scope: !12)
// CHECK:STDOUT: !19 = !DILocation(line: 12, column: 3, scope: !12)
// CHECK:STDOUT: !20 = !{!13}
// CHECK:STDOUT: !21 = distinct !DISubprogram(name: "Op", linkageName: "_COp.bc7fb165ecf5b789:core.SubobjectDestroy.Core", scope: null, file: !4, line: 5, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !24)
// CHECK:STDOUT: !22 = !DILocalVariable(arg: 1, scope: !21, type: !7)
// CHECK:STDOUT: !23 = !DILocation(line: 5, column: 7, scope: !21)
// CHECK:STDOUT: !24 = !{!22}
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum.Main.706e3454b5f1c0c7", scope: null, file: !4, line: 3, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !46)
// CHECK:STDOUT: !26 = !DILocalVariable(arg: 1, scope: !25, type: !7)
// CHECK:STDOUT: !30 = !DILocation(line: 4, column: 3, scope: !25)
// CHECK:STDOUT: !34 = !DILocation(line: 5, column: 7, scope: !25)
// CHECK:STDOUT: !35 = !{!7, !7, !6}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = !{!7, !7}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !39 = !DILocation(line: 6, column: 5, scope: !25)
// CHECK:STDOUT: !41 = !DILocation(line: 5, column: 3, scope: !25)
// CHECK:STDOUT: !42 = !{null, !6}
// CHECK:STDOUT: !43 = !DISubroutineType(types: !42)
// CHECK:STDOUT: !44 = !DILocation(line: 8, column: 10, scope: !25)
// CHECK:STDOUT: !45 = !DILocation(line: 8, column: 3, scope: !25)
// CHECK:STDOUT: !46 = !{!26}
// CHECK:STDOUT: !47 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.9a928ac2b74919d0", scope: null, file: !47, line: 32, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !54)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 1, scope: !48, type: !7)
// CHECK:STDOUT: !51 = !DILocation(line: 33, column: 5, scope: !48)
// CHECK:STDOUT: !53 = !DILocation(line: 32, column: 1, scope: !48)
// CHECK:STDOUT: !54 = !{!49}
// CHECK:STDOUT: !56 = !DIFile(filename: "{{.*}}/prelude/iterate.carbon", directory: "")
// CHECK:STDOUT: !57 = distinct !DISubprogram(name: "NewCursor", linkageName: "_CNewCursor.Array.bf8e1a1b849f0170.Core:Iterate.Core.f2fdd12df18b4320", scope: null, file: !56, line: 29, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !63)
// CHECK:STDOUT: !58 = !DILocalVariable(arg: 1, scope: !57, type: !7)
// CHECK:STDOUT: !62 = !DILocation(line: 29, column: 38, scope: !57)
// CHECK:STDOUT: !63 = !{!58}
// CHECK:STDOUT: !64 = distinct !DISubprogram(name: "Next", linkageName: "_CNext.Array.bf8e1a1b849f0170.Core:Iterate.Core.f2fdd12df18b4320", scope: null, file: !56, line: 30, type: !36, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !85)
// CHECK:STDOUT: !65 = !DILocalVariable(arg: 1, scope: !64, type: !7)
// CHECK:STDOUT: !66 = !DILocalVariable(arg: 2, scope: !64, type: !6)
// CHECK:STDOUT: !71 = !DILocation(line: 31, column: 9, scope: !64)
// CHECK:STDOUT: !72 = !DILocation(line: 31, column: 8, scope: !64)
// CHECK:STDOUT: !74 = !DILocation(line: 32, column: 7, scope: !64)
// CHECK:STDOUT: !75 = !DILocation(line: 33, column: 31, scope: !64)
// CHECK:STDOUT: !76 = !DILocation(line: 33, column: 36, scope: !64)
// CHECK:STDOUT: !77 = !DILocation(line: 33, column: 14, scope: !64)
// CHECK:STDOUT: !78 = !{!7, !6}
// CHECK:STDOUT: !79 = !DISubroutineType(types: !78)
// CHECK:STDOUT: !80 = !DILocation(line: 33, column: 7, scope: !64)
// CHECK:STDOUT: !81 = !DILocation(line: 35, column: 14, scope: !64)
// CHECK:STDOUT: !82 = !{!7}
// CHECK:STDOUT: !83 = !DISubroutineType(types: !82)
// CHECK:STDOUT: !84 = !DILocation(line: 35, column: 7, scope: !64)
// CHECK:STDOUT: !85 = !{!65, !66}
// CHECK:STDOUT: !88 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !89 = distinct !DISubprogram(name: "HasValue", linkageName: "_CHasValue.Optional.Core.411349b5e666600c", scope: null, file: !88, line: 37, type: !38, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !97)
// CHECK:STDOUT: !90 = !DILocalVariable(arg: 1, scope: !89, type: !7)
// CHECK:STDOUT: !95 = !DILocation(line: 38, column: 12, scope: !89)
// CHECK:STDOUT: !96 = !DILocation(line: 38, column: 5, scope: !89)
// CHECK:STDOUT: !97 = !{!90}
// CHECK:STDOUT: !98 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Optional.Core.411349b5e666600c", scope: null, file: !88, line: 40, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !111)
// CHECK:STDOUT: !99 = !DILocalVariable(arg: 1, scope: !98, type: !7)
// CHECK:STDOUT: !103 = !DILocation(line: 370, column: 11, scope: !98)
// CHECK:STDOUT: !104 = !DILocation(line: 370, column: 7, scope: !98)
// CHECK:STDOUT: !105 = !DILocation(line: 370, column: 6, scope: !98)
// CHECK:STDOUT: !106 = !DILocation(line: 371, column: 5, scope: !98)
// CHECK:STDOUT: !107 = !DILocation(line: 370, column: 3, scope: !98)
// CHECK:STDOUT: !109 = !DILocation(line: 373, column: 10, scope: !98)
// CHECK:STDOUT: !110 = !DILocation(line: 373, column: 3, scope: !98)
// CHECK:STDOUT: !111 = !{!99}
// CHECK:STDOUT: !112 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.55429db2a035d362", scope: null, file: !47, line: 32, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !118)
// CHECK:STDOUT: !113 = !DILocalVariable(arg: 1, scope: !112, type: !7)
// CHECK:STDOUT: !116 = !DILocation(line: 34, column: 5, scope: !112)
// CHECK:STDOUT: !117 = !DILocation(line: 32, column: 1, scope: !112)
// CHECK:STDOUT: !118 = !{!113}
// CHECK:STDOUT: !119 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ff96e1fc24ffe9c2", scope: null, file: !47, line: 32, type: !43, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !125)
// CHECK:STDOUT: !120 = !DILocalVariable(arg: 1, scope: !119, type: !6)
// CHECK:STDOUT: !124 = !DILocation(line: 32, column: 1, scope: !119)
// CHECK:STDOUT: !125 = !{!120}
// CHECK:STDOUT: !126 = distinct !DISubprogram(name: "Op", linkageName: "_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.3fa9c6de9f27f94e", scope: null, file: !88, line: 352, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !136)
// CHECK:STDOUT: !127 = !DILocalVariable(arg: 1, scope: !126, type: !7)
// CHECK:STDOUT: !129 = !DILocation(line: 353, column: 9, scope: !126)
// CHECK:STDOUT: !130 = !DILocation(line: 353, column: 8, scope: !126)
// CHECK:STDOUT: !131 = !DILocation(line: 354, column: 25, scope: !126)
// CHECK:STDOUT: !133 = !DILocation(line: 354, column: 7, scope: !126)
// CHECK:STDOUT: !134 = !DILocation(line: 353, column: 5, scope: !126)
// CHECK:STDOUT: !135 = !DILocation(line: 352, column: 3, scope: !126)
// CHECK:STDOUT: !136 = !{!127}
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !138 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.be1e879c1ad406d8", scope: null, file: !137, line: 396, type: !43, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !146)
// CHECK:STDOUT: !139 = !DILocalVariable(arg: 1, scope: !138, type: !6)
// CHECK:STDOUT: !141 = !DILocation(line: 398, column: 5, scope: !138)
// CHECK:STDOUT: !142 = !DILocation(line: 398, column: 13, scope: !138)
// CHECK:STDOUT: !143 = !{null, !6, !6}
// CHECK:STDOUT: !144 = !DISubroutineType(types: !143)
// CHECK:STDOUT: !145 = !DILocation(line: 396, column: 3, scope: !138)
// CHECK:STDOUT: !146 = !{!139}
// CHECK:STDOUT: !147 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Optional.Core.411349b5e666600c", scope: null, file: !88, line: 34, type: !79, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !154)
// CHECK:STDOUT: !148 = !DILocalVariable(arg: 1, scope: !147, type: !6)
// CHECK:STDOUT: !152 = !DILocation(line: 35, column: 12, scope: !147)
// CHECK:STDOUT: !153 = !DILocation(line: 35, column: 5, scope: !147)
// CHECK:STDOUT: !154 = !{!148}
// CHECK:STDOUT: !155 = distinct !DISubprogram(name: "None", linkageName: "_CNone.Optional.Core.411349b5e666600c", scope: null, file: !88, line: 31, type: !83, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !158 = !DILocation(line: 32, column: 12, scope: !155)
// CHECK:STDOUT: !159 = !DILocation(line: 32, column: 5, scope: !155)
// CHECK:STDOUT: !160 = distinct !DISubprogram(name: "Has", linkageName: "_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e", scope: null, file: !88, line: 164, type: !38, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !167)
// CHECK:STDOUT: !161 = !DILocalVariable(arg: 1, scope: !160, type: !7)
// CHECK:STDOUT: !165 = !DILocation(line: 165, column: 12, scope: !160)
// CHECK:STDOUT: !166 = !DILocation(line: 165, column: 5, scope: !160)
// CHECK:STDOUT: !167 = !{!161}
// CHECK:STDOUT: !168 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e", scope: null, file: !88, line: 167, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !175)
// CHECK:STDOUT: !169 = !DILocalVariable(arg: 1, scope: !168, type: !7)
// CHECK:STDOUT: !173 = !DILocation(line: 168, column: 12, scope: !168)
// CHECK:STDOUT: !174 = !DILocation(line: 168, column: 5, scope: !168)
// CHECK:STDOUT: !175 = !{!169}
// CHECK:STDOUT: !176 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.0c3b49f69866960a", scope: null, file: !137, line: 331, type: !144, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !183)
// CHECK:STDOUT: !177 = !DILocalVariable(arg: 1, scope: !176, type: !6)
// CHECK:STDOUT: !178 = !DILocalVariable(arg: 2, scope: !176, type: !6)
// CHECK:STDOUT: !180 = !DILocation(line: 331, column: 3, scope: !176)
// CHECK:STDOUT: !181 = !{!6, !6}
// CHECK:STDOUT: !182 = !DISubroutineType(types: !181)
// CHECK:STDOUT: !183 = !{!177, !178}
// CHECK:STDOUT: !184 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.532282f4172ef384", scope: null, file: !47, line: 32, type: !43, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !190)
// CHECK:STDOUT: !185 = !DILocalVariable(arg: 1, scope: !184, type: !6)
// CHECK:STDOUT: !189 = !DILocation(line: 32, column: 1, scope: !184)
// CHECK:STDOUT: !190 = !{!185}
// CHECK:STDOUT: !191 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e", scope: null, file: !88, line: 154, type: !79, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !204)
// CHECK:STDOUT: !192 = !DILocalVariable(arg: 1, scope: !191, type: !6)
// CHECK:STDOUT: !200 = !DILocation(line: 160, column: 5, scope: !191)
// CHECK:STDOUT: !202 = !DILocation(line: 161, column: 5, scope: !191)
// CHECK:STDOUT: !203 = !DILocation(line: 162, column: 5, scope: !191)
// CHECK:STDOUT: !204 = !{!192}
// CHECK:STDOUT: !205 = distinct !DISubprogram(name: "None", linkageName: "_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e", scope: null, file: !88, line: 148, type: !83, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !212 = !DILocation(line: 151, column: 5, scope: !205)
// CHECK:STDOUT: !213 = !DILocation(line: 152, column: 5, scope: !205)
// CHECK:STDOUT: !214 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.63bd6fc28158f701", scope: null, file: !137, line: 64, type: !182, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !222)
// CHECK:STDOUT: !215 = !DILocalVariable(arg: 1, scope: !214, type: !6)
// CHECK:STDOUT: !219 = !DILocation(line: 66, column: 17, scope: !214)
// CHECK:STDOUT: !221 = !DILocation(line: 66, column: 5, scope: !214)
// CHECK:STDOUT: !222 = !{!215}
// CHECK:STDOUT: !223 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8", scope: null, file: !137, line: 59, type: !182, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !230)
// CHECK:STDOUT: !224 = !DILocalVariable(arg: 1, scope: !223, type: !6)
// CHECK:STDOUT: !229 = !DILocation(line: 59, column: 28, scope: !223)
// CHECK:STDOUT: !230 = !{!224}
// CHECK:STDOUT:
