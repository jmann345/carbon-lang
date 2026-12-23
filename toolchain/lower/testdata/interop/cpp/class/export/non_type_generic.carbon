// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/non_type_generic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/non_type_generic.carbon

// --- buf.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Buf(N: i32) {
  var data: array(i32, N);
}

inline Cpp '''
inline int LastInCpp(const Carbon::Buf<3>* b) { return b->data[2]; }
''';

fn Run() -> i32 {
  var b: Buf(3) = {.data = (1, 2, 42)};
  return Cpp.LastInCpp(&b);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'buf.carbon'
// CHECK:STDOUT: source_filename = "buf.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z9LastInCppPKN6Carbon4Main3BufILi3EEE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @Buf.val.loc14_3 = internal constant { [3 x i32] } { [3 x i32] [i32 1, i32 2, i32 42] }
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !12 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca { [3 x i32] }, align 4, !dbg !15
// CHECK:STDOUT:   %.loc15_24.2.temp = alloca ptr, align 8, !dbg !20
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !15
// CHECK:STDOUT:   %.loc14_38.2.data = getelementptr inbounds nuw i8, ptr %b.var, i64 0, !dbg !16
// CHECK:STDOUT:   %.loc14_37.3.array.index = getelementptr inbounds i8, ptr %.loc14_38.2.data, i64 0, !dbg !17
// CHECK:STDOUT:   %.loc14_37.6.array.index = getelementptr inbounds i8, ptr %.loc14_38.2.data, i64 4, !dbg !17
// CHECK:STDOUT:   %.loc14_37.9.array.index = getelementptr inbounds i8, ptr %.loc14_38.2.data, i64 8, !dbg !17
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %b.var, ptr align 4 @Buf.val.loc14_3, i64 12, i1 false), !dbg !15
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.call = call ptr @"_CConvert.752ec898ade35397:ImplicitAs.47352180cd2d848b.Core.21b39dd7316320a4"(ptr %b.var), !dbg !20
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_24.2.temp), !dbg !20
// CHECK:STDOUT:   store ptr %U.as_type.as.ImplicitAs.impl.Convert.call, ptr %.loc15_24.2.temp, align 8, !dbg !20
// CHECK:STDOUT:   %.loc15_24.4 = load ptr, ptr %.loc15_24.2.temp, align 8, !dbg !20
// CHECK:STDOUT:   %LastInCpp.call = call i32 @_Z9LastInCppPKN6Carbon4Main3BufILi3EEE(ptr %.loc15_24.4), !dbg !23
// CHECK:STDOUT:   ret i32 %LastInCpp.call, !dbg !24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z9LastInCppPKN6Carbon4Main3BufILi3EEE(ptr noundef %b) #1 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %b, ptr %b.addr, align 8, !tbaa !88
// CHECK:STDOUT:   %0 = load ptr, ptr %b.addr, align 8, !tbaa !88
// CHECK:STDOUT:   %data = getelementptr inbounds nuw i8, ptr %0, i64 0
// CHECK:STDOUT:   %arrayidx = getelementptr inbounds i8, ptr %data, i64 8
// CHECK:STDOUT:   %1 = load i32, ptr %arrayidx, align 4, !tbaa !91
// CHECK:STDOUT:   ret i32 %1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CConvert.752ec898ade35397:ImplicitAs.47352180cd2d848b.Core.21b39dd7316320a4"(ptr %self) #0 !dbg !29 {
// CHECK:STDOUT:   %1 = call ptr @"_CConvert.f963c396df0315dd:OptionalAs.657f1cfe1090e0d7.b42febb4cd7fd655.Core.0451bbfb6ee6f1a0"(ptr %self), !dbg !34
// CHECK:STDOUT:   ret ptr %1, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CConvert.f963c396df0315dd:OptionalAs.657f1cfe1090e0d7.b42febb4cd7fd655.Core.0451bbfb6ee6f1a0"(ptr %self) #0 !dbg !37 {
// CHECK:STDOUT:   %temp = alloca ptr, align 8, !dbg !42
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !42
// CHECK:STDOUT:   store ptr %self, ptr %temp, align 8, !dbg !42
// CHECK:STDOUT:   %1 = load ptr, ptr %temp, align 8, !dbg !42
// CHECK:STDOUT:   %2 = call ptr @_CSome.Optional.Core.7e7d84ce47e2e1ed(ptr %1), !dbg !43
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.051be40d09bf2bc8(ptr %temp), !dbg !42
// CHECK:STDOUT:   ret ptr %2, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CSome.Optional.Core.7e7d84ce47e2e1ed(ptr %value) #0 !dbg !48 {
// CHECK:STDOUT:   %1 = call ptr @"_CSome.e8f8f92d3d08d149:OptionalStorage.c656064457a306c5.Core.2b537e6fb94a8af5"(ptr %value), !dbg !53
// CHECK:STDOUT:   ret ptr %1, !dbg !54
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.051be40d09bf2bc8(ptr %t) #0 !dbg !57 {
// CHECK:STDOUT:   ret void, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CSome.e8f8f92d3d08d149:OptionalStorage.c656064457a306c5.Core.2b537e6fb94a8af5"(ptr %self) #0 !dbg !64 {
// CHECK:STDOUT:   %1 = alloca ptr, align 8, !dbg !69
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !69
// CHECK:STDOUT:   store ptr poison, ptr %1, align 8, !dbg !69
// CHECK:STDOUT:   store ptr %self, ptr %1, align 8, !dbg !73
// CHECK:STDOUT:   %2 = load ptr, ptr %1, align 8, !dbg !71
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.90d0d004c3810aaf(ptr %1), !dbg !69
// CHECK:STDOUT:   ret ptr %2, !dbg !75
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.90d0d004c3810aaf(ptr %t) #0 !dbg !77 {
// CHECK:STDOUT:   ret void, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 3, 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { inlinehint mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!92, !93, !94, !95, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!97}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "buf.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !12 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !4, line: 13, type: !8, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !15 = !DILocation(line: 14, column: 3, scope: !12)
// CHECK:STDOUT: !16 = !DILocation(line: 14, column: 19, scope: !12)
// CHECK:STDOUT: !17 = !DILocation(line: 14, column: 28, scope: !12)
// CHECK:STDOUT: !20 = !DILocation(line: 15, column: 24, scope: !12)
// CHECK:STDOUT: !21 = !{!9, !9}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !23 = !DILocation(line: 15, column: 10, scope: !12)
// CHECK:STDOUT: !24 = !DILocation(line: 15, column: 3, scope: !12)
// CHECK:STDOUT: !28 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.752ec898ade35397:ImplicitAs.47352180cd2d848b.Core.21b39dd7316320a4", scope: null, file: !28, line: 128, type: !22, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !36)
// CHECK:STDOUT: !30 = !DILocalVariable(arg: 1, scope: !29, type: !9)
// CHECK:STDOUT: !34 = !DILocation(line: 129, column: 12, scope: !29)
// CHECK:STDOUT: !35 = !DILocation(line: 129, column: 5, scope: !29)
// CHECK:STDOUT: !36 = !{!30}
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.f963c396df0315dd:OptionalAs.657f1cfe1090e0d7.b42febb4cd7fd655.Core.0451bbfb6ee6f1a0", scope: null, file: !28, line: 110, type: !22, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !47)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 1, scope: !37, type: !9)
// CHECK:STDOUT: !42 = !DILocation(line: 111, column: 29, scope: !37)
// CHECK:STDOUT: !43 = !DILocation(line: 111, column: 12, scope: !37)
// CHECK:STDOUT: !44 = !{null, !9}
// CHECK:STDOUT: !45 = !DISubroutineType(types: !44)
// CHECK:STDOUT: !46 = !DILocation(line: 111, column: 5, scope: !37)
// CHECK:STDOUT: !47 = !{!38}
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Optional.Core.7e7d84ce47e2e1ed", scope: null, file: !28, line: 34, type: !22, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !55)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 1, scope: !48, type: !9)
// CHECK:STDOUT: !53 = !DILocation(line: 35, column: 12, scope: !48)
// CHECK:STDOUT: !54 = !DILocation(line: 35, column: 5, scope: !48)
// CHECK:STDOUT: !55 = !{!49}
// CHECK:STDOUT: !56 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !57 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.051be40d09bf2bc8", scope: null, file: !56, line: 32, type: !45, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !63)
// CHECK:STDOUT: !58 = !DILocalVariable(arg: 1, scope: !57, type: !9)
// CHECK:STDOUT: !62 = !DILocation(line: 32, column: 1, scope: !57)
// CHECK:STDOUT: !63 = !{!58}
// CHECK:STDOUT: !64 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.e8f8f92d3d08d149:OptionalStorage.c656064457a306c5.Core.2b537e6fb94a8af5", scope: null, file: !28, line: 189, type: !22, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !76)
// CHECK:STDOUT: !65 = !DILocalVariable(arg: 1, scope: !64, type: !9)
// CHECK:STDOUT: !69 = !DILocation(line: 190, column: 14, scope: !64)
// CHECK:STDOUT: !71 = !DILocation(line: 190, column: 18, scope: !64)
// CHECK:STDOUT: !73 = !DILocation(line: 192, column: 5, scope: !64)
// CHECK:STDOUT: !75 = !DILocation(line: 193, column: 5, scope: !64)
// CHECK:STDOUT: !76 = !{!65}
// CHECK:STDOUT: !77 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.90d0d004c3810aaf", scope: null, file: !56, line: 32, type: !45, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !83)
// CHECK:STDOUT: !78 = !DILocalVariable(arg: 1, scope: !77, type: !9)
// CHECK:STDOUT: !82 = !DILocation(line: 32, column: 1, scope: !77)
// CHECK:STDOUT: !83 = !{!78}
// CHECK:STDOUT: !84 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !85 = !{!"omnipotent char", !84, i64 0}
// CHECK:STDOUT: !86 = !{!"any pointer", !85, i64 0}
// CHECK:STDOUT: !87 = !{!"p1 _ZTSN6Carbon4Main3BufILi3EEE", !86, i64 0}
// CHECK:STDOUT: !88 = !{!87, !87, i64 0}
// CHECK:STDOUT: !90 = !{!"int", !85, i64 0}
// CHECK:STDOUT: !91 = !{!90, !90, i64 0}
// CHECK:STDOUT: !92 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !93 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !94 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !95 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !96 = !{!"__libc_errno", !90, i64 0}
// CHECK:STDOUT: !97 = !{!96, !90, i64 0}
// CHECK:STDOUT:
