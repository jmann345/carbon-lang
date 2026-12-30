// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/for/bindings.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/for/bindings.carbon

class EmptyRange(T: Core.Copy & Core.Destroy) {
  impl as Core.Iterate where .CursorType = {} and .ElementType = T {
    fn NewCursor(unused self) -> {} {
      return {};
    }
    fn Next(unused self, ref _: {}) -> Core.Optional(T) {
      return Core.Optional(T).None();
    }
  }
}

fn F(m: i32, n: i32*);

fn For() {
  var r: EmptyRange((i32, i32)) = {};

  for ((m: i32, var n: i32) in r) {
    F(m, &n);
  }
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'bindings.carbon'
// CHECK:STDOUT: source_filename = "bindings.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @EmptyRange.val.loc27_3 = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon = internal constant { ptr, i64 } { ptr @0, i64 57 }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CF.Main(i32, ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CFor.Main() #0 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %r.var = alloca <{ [1 x i8] }>, align 1, !dbg !15
// CHECK:STDOUT:   %n.var = alloca i32, align 4, !dbg !17
// CHECK:STDOUT:   %var = alloca {}, align 1, !dbg !20
// CHECK:STDOUT:   %.loc29_33.1.temp = alloca { { i32, i32 }, i1 }, align 4, !dbg !20
// CHECK:STDOUT:   %.loc29_33.8.temp = alloca { i32, i32 }, align 4, !dbg !20
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %r.var), !dbg !15
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %r.var, ptr align 1 @EmptyRange.val.loc27_3, i64 0, i1 false), !dbg !15
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %n.var), !dbg !17
// CHECK:STDOUT:   call void @"_CNewCursor.EmptyRange.bb44557d40faee25.Main:Iterate.Core.591b078d0fab2796"(ptr %r.var), !dbg !20
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %var), !dbg !20
// CHECK:STDOUT:   br label %for.next, !dbg !20
// CHECK:STDOUT:
// CHECK:STDOUT: for.next:                                         ; preds = %for.body, %entry
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc29_33.1.temp), !dbg !20
// CHECK:STDOUT:   call void @"_CNext.EmptyRange.bb44557d40faee25.Main:Iterate.Core.591b078d0fab2796"(ptr %.loc29_33.1.temp, ptr %r.var, ptr %var), !dbg !20
// CHECK:STDOUT:   %Optional.HasValue.call = call i1 @_CHasValue.Optional.Core.df123d8b5d7e0396(ptr %.loc29_33.1.temp), !dbg !20
// CHECK:STDOUT:   br i1 %Optional.HasValue.call, label %for.body, label %for.done, !dbg !20
// CHECK:STDOUT:
// CHECK:STDOUT: for.body:                                         ; preds = %for.next
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc29_33.8.temp), !dbg !20
// CHECK:STDOUT:   call void @_CGet.Optional.Core.df123d8b5d7e0396(ptr %.loc29_33.8.temp, ptr %.loc29_33.1.temp), !dbg !20
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc29_33.8.temp, i64 0, !dbg !20
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc29_33.8.temp, i64 4, !dbg !20
// CHECK:STDOUT:   %.loc29_33.11 = load i32, ptr %tuple.elem0.tuple.elem, align 4, !dbg !20
// CHECK:STDOUT:   %.loc29_33.12 = load i32, ptr %tuple.elem1.tuple.elem, align 4, !dbg !20
// CHECK:STDOUT:   store i32 %.loc29_33.12, ptr %n.var, align 4, !dbg !17
// CHECK:STDOUT:   call void @_CF.Main(i32 %.loc29_33.11, ptr %n.var), !dbg !30
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.1817932076eb471b(ptr %.loc29_33.1.temp), !dbg !20
// CHECK:STDOUT:   br label %for.next, !dbg !31
// CHECK:STDOUT:
// CHECK:STDOUT: for.done:                                         ; preds = %for.next
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.1817932076eb471b(ptr %.loc29_33.1.temp), !dbg !20
// CHECK:STDOUT:   ret void, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.7ed7b50cc66f97ba:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !33 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f420bd6ca2b89226(ptr %self), !dbg !35
// CHECK:STDOUT:   ret void, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CNewCursor.EmptyRange.bb44557d40faee25.Main:Iterate.Core.591b078d0fab2796"(ptr %self) #0 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !42
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CNext.EmptyRange.bb44557d40faee25.Main:Iterate.Core.591b078d0fab2796"(ptr sret({ { i32, i32 }, i1 }) %return, ptr %self, ptr %_) #0 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CNone.Optional.Core.df123d8b5d7e0396(ptr %return), !dbg !51
// CHECK:STDOUT:   ret void, !dbg !54
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CHasValue.Optional.Core.df123d8b5d7e0396(ptr %self) #0 !dbg !60 {
// CHECK:STDOUT:   %1 = call i1 @"_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.591b078d0fab2796"(ptr %self), !dbg !66
// CHECK:STDOUT:   ret i1 %1, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CGet.Optional.Core.df123d8b5d7e0396(ptr sret({ i32, i32 }) %return, ptr %self) #0 !dbg !69 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.df123d8b5d7e0396(ptr %self), !dbg !74
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !75
// CHECK:STDOUT:   br i1 %2, label %3, label %5, !dbg !76
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !77
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !77
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !77
// CHECK:STDOUT:   %4 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !77
// CHECK:STDOUT:   call void @abort(), !dbg !77
// CHECK:STDOUT:   br label %5, !dbg !78
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %3, %0
// CHECK:STDOUT:   call void @"_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.591b078d0fab2796"(ptr %return, ptr %self), !dbg !80
// CHECK:STDOUT:   ret void, !dbg !81
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.1817932076eb471b(ptr %t) #0 !dbg !84 {
// CHECK:STDOUT:   call void @"_COp.7ed7b50cc66f97ba:core.SubobjectDestroy.Core"(ptr %t), !dbg !88
// CHECK:STDOUT:   ret void, !dbg !89
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f420bd6ca2b89226(ptr %t) #0 !dbg !91 {
// CHECK:STDOUT:   call void @"_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.591b078d0fab2796"(ptr %t), !dbg !94
// CHECK:STDOUT:   ret void, !dbg !96
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CNone.Optional.Core.df123d8b5d7e0396(ptr sret({ { i32, i32 }, i1 }) %return) #0 !dbg !98 {
// CHECK:STDOUT:   call void @"_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.591b078d0fab2796"(ptr %return), !dbg !101
// CHECK:STDOUT:   ret void, !dbg !102
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.591b078d0fab2796"(ptr %value) #0 !dbg !103 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %value, i64 8, !dbg !108
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !108
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !108
// CHECK:STDOUT:   ret i1 %2, !dbg !109
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noreturn
// CHECK:STDOUT: declare void @abort() #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.591b078d0fab2796"(ptr sret({ i32, i32 }) %return, ptr %value) #0 !dbg !111 {
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw i8, ptr %value, i64 0, !dbg !116
// CHECK:STDOUT:   call void @"_COp.89fe4563a782929c:Copy.Core.9ee2ac50b5dc2eb0"(ptr %return, ptr %value1), !dbg !116
// CHECK:STDOUT:   ret void, !dbg !117
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.591b078d0fab2796"(ptr %self) #0 !dbg !119 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !122
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !122
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !122
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !123
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !124
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.15c9dcf53f38f780(ptr %value), !dbg !126
// CHECK:STDOUT:   br label %4, !dbg !127
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %3, %0
// CHECK:STDOUT:   ret void, !dbg !128
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.591b078d0fab2796"(ptr sret({ { i32, i32 }, i1 }) %return) #0 !dbg !130 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !137
// CHECK:STDOUT:   store i8 0, ptr %has_value, align 1, !dbg !137
// CHECK:STDOUT:   ret void, !dbg !138
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.89fe4563a782929c:Copy.Core.9ee2ac50b5dc2eb0"(ptr sret({ i32, i32 }) %return, ptr %self) #0 !dbg !140 {
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds i8, ptr %self, i64 0, !dbg !150
// CHECK:STDOUT:   %pack.elem.load = load i32, ptr %pack.elem, align 4, !dbg !150
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !150
// CHECK:STDOUT:   store i32 %pack.elem.load, ptr %tuple.elem, align 4, !dbg !150
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds i8, ptr %self, i64 4, !dbg !150
// CHECK:STDOUT:   %pack.elem.load2 = load i32, ptr %pack.elem1, align 4, !dbg !150
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !150
// CHECK:STDOUT:   store i32 %pack.elem.load2, ptr %tuple.elem3, align 4, !dbg !150
// CHECK:STDOUT:   ret void, !dbg !151
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.15c9dcf53f38f780(ptr %t) #0 !dbg !153 {
// CHECK:STDOUT:   ret void, !dbg !158
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.1817932076eb471b, { 1, 0 }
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
// CHECK:STDOUT: !4 = !DIFile(filename: "bindings.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{null}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = distinct !DISubprogram(name: "For", linkageName: "_CFor.Main", scope: null, file: !4, line: 26, type: !11, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !15 = !DILocation(line: 27, column: 3, scope: !14)
// CHECK:STDOUT: !17 = !DILocation(line: 29, column: 17, scope: !14)
// CHECK:STDOUT: !20 = !DILocation(line: 29, column: 7, scope: !14)
// CHECK:STDOUT: !21 = !{!7, !7, !7}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !23 = !{!7, !7}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !30 = !DILocation(line: 30, column: 5, scope: !14)
// CHECK:STDOUT: !31 = !DILocation(line: 29, column: 3, scope: !14)
// CHECK:STDOUT: !32 = !DILocation(line: 26, column: 1, scope: !14)
// CHECK:STDOUT: !33 = distinct !DISubprogram(name: "Op", linkageName: "_COp.7ed7b50cc66f97ba:core.SubobjectDestroy.Core", scope: null, file: !4, line: 29, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !36)
// CHECK:STDOUT: !34 = !DILocalVariable(arg: 1, scope: !33, type: !7)
// CHECK:STDOUT: !35 = !DILocation(line: 29, column: 7, scope: !33)
// CHECK:STDOUT: !36 = !{!34}
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "NewCursor", linkageName: "_CNewCursor.EmptyRange.bb44557d40faee25.Main:Iterate.Core.591b078d0fab2796", scope: null, file: !4, line: 15, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !43)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 1, scope: !37, type: !7)
// CHECK:STDOUT: !42 = !DILocation(line: 16, column: 7, scope: !37)
// CHECK:STDOUT: !43 = !{!38}
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "Next", linkageName: "_CNext.EmptyRange.bb44557d40faee25.Main:Iterate.Core.591b078d0fab2796", scope: null, file: !4, line: 18, type: !22, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !55)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 1, scope: !44, type: !7)
// CHECK:STDOUT: !46 = !DILocalVariable(arg: 2, scope: !44, type: !7)
// CHECK:STDOUT: !51 = !DILocation(line: 19, column: 14, scope: !44)
// CHECK:STDOUT: !52 = !{!7}
// CHECK:STDOUT: !53 = !DISubroutineType(types: !52)
// CHECK:STDOUT: !54 = !DILocation(line: 19, column: 7, scope: !44)
// CHECK:STDOUT: !55 = !{!45, !46}
// CHECK:STDOUT: !59 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "HasValue", linkageName: "_CHasValue.Optional.Core.df123d8b5d7e0396", scope: null, file: !59, line: 37, type: !24, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !68)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !7)
// CHECK:STDOUT: !66 = !DILocation(line: 38, column: 12, scope: !60)
// CHECK:STDOUT: !67 = !DILocation(line: 38, column: 5, scope: !60)
// CHECK:STDOUT: !68 = !{!61}
// CHECK:STDOUT: !69 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Optional.Core.df123d8b5d7e0396", scope: null, file: !59, line: 40, type: !24, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !82)
// CHECK:STDOUT: !70 = !DILocalVariable(arg: 1, scope: !69, type: !7)
// CHECK:STDOUT: !74 = !DILocation(line: 370, column: 11, scope: !69)
// CHECK:STDOUT: !75 = !DILocation(line: 370, column: 7, scope: !69)
// CHECK:STDOUT: !76 = !DILocation(line: 370, column: 6, scope: !69)
// CHECK:STDOUT: !77 = !DILocation(line: 371, column: 5, scope: !69)
// CHECK:STDOUT: !78 = !DILocation(line: 370, column: 3, scope: !69)
// CHECK:STDOUT: !80 = !DILocation(line: 373, column: 10, scope: !69)
// CHECK:STDOUT: !81 = !DILocation(line: 373, column: 3, scope: !69)
// CHECK:STDOUT: !82 = !{!70}
// CHECK:STDOUT: !83 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.1817932076eb471b", scope: null, file: !83, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !90)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 1, scope: !84, type: !7)
// CHECK:STDOUT: !88 = !DILocation(line: 34, column: 5, scope: !84)
// CHECK:STDOUT: !89 = !DILocation(line: 32, column: 1, scope: !84)
// CHECK:STDOUT: !90 = !{!85}
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f420bd6ca2b89226", scope: null, file: !83, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !97)
// CHECK:STDOUT: !92 = !DILocalVariable(arg: 1, scope: !91, type: !7)
// CHECK:STDOUT: !94 = !DILocation(line: 33, column: 5, scope: !91)
// CHECK:STDOUT: !96 = !DILocation(line: 32, column: 1, scope: !91)
// CHECK:STDOUT: !97 = !{!92}
// CHECK:STDOUT: !98 = distinct !DISubprogram(name: "None", linkageName: "_CNone.Optional.Core.df123d8b5d7e0396", scope: null, file: !59, line: 31, type: !53, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !101 = !DILocation(line: 32, column: 12, scope: !98)
// CHECK:STDOUT: !102 = !DILocation(line: 32, column: 5, scope: !98)
// CHECK:STDOUT: !103 = distinct !DISubprogram(name: "Has", linkageName: "_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.591b078d0fab2796", scope: null, file: !59, line: 164, type: !24, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !110)
// CHECK:STDOUT: !104 = !DILocalVariable(arg: 1, scope: !103, type: !7)
// CHECK:STDOUT: !108 = !DILocation(line: 165, column: 12, scope: !103)
// CHECK:STDOUT: !109 = !DILocation(line: 165, column: 5, scope: !103)
// CHECK:STDOUT: !110 = !{!104}
// CHECK:STDOUT: !111 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.591b078d0fab2796", scope: null, file: !59, line: 167, type: !24, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !118)
// CHECK:STDOUT: !112 = !DILocalVariable(arg: 1, scope: !111, type: !7)
// CHECK:STDOUT: !116 = !DILocation(line: 168, column: 12, scope: !111)
// CHECK:STDOUT: !117 = !DILocation(line: 168, column: 5, scope: !111)
// CHECK:STDOUT: !118 = !{!112}
// CHECK:STDOUT: !119 = distinct !DISubprogram(name: "Op", linkageName: "_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.591b078d0fab2796", scope: null, file: !59, line: 352, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !129)
// CHECK:STDOUT: !120 = !DILocalVariable(arg: 1, scope: !119, type: !7)
// CHECK:STDOUT: !122 = !DILocation(line: 353, column: 9, scope: !119)
// CHECK:STDOUT: !123 = !DILocation(line: 353, column: 8, scope: !119)
// CHECK:STDOUT: !124 = !DILocation(line: 354, column: 25, scope: !119)
// CHECK:STDOUT: !126 = !DILocation(line: 354, column: 7, scope: !119)
// CHECK:STDOUT: !127 = !DILocation(line: 353, column: 5, scope: !119)
// CHECK:STDOUT: !128 = !DILocation(line: 352, column: 3, scope: !119)
// CHECK:STDOUT: !129 = !{!120}
// CHECK:STDOUT: !130 = distinct !DISubprogram(name: "None", linkageName: "_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.591b078d0fab2796", scope: null, file: !59, line: 148, type: !53, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !137 = !DILocation(line: 151, column: 5, scope: !130)
// CHECK:STDOUT: !138 = !DILocation(line: 152, column: 5, scope: !130)
// CHECK:STDOUT: !139 = !DIFile(filename: "{{.*}}/prelude/copy.carbon", directory: "")
// CHECK:STDOUT: !140 = distinct !DISubprogram(name: "Op", linkageName: "_COp.89fe4563a782929c:Copy.Core.9ee2ac50b5dc2eb0", scope: null, file: !139, line: 51, type: !24, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !152)
// CHECK:STDOUT: !141 = !DILocalVariable(arg: 1, scope: !140, type: !7)
// CHECK:STDOUT: !150 = !DILocation(line: 53, column: 12, scope: !140)
// CHECK:STDOUT: !151 = !DILocation(line: 53, column: 5, scope: !140)
// CHECK:STDOUT: !152 = !{!141}
// CHECK:STDOUT: !153 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.15c9dcf53f38f780", scope: null, file: !83, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !159)
// CHECK:STDOUT: !154 = !DILocalVariable(arg: 1, scope: !153, type: !7)
// CHECK:STDOUT: !158 = !DILocation(line: 32, column: 1, scope: !153)
// CHECK:STDOUT: !159 = !{!154}
// CHECK:STDOUT:
