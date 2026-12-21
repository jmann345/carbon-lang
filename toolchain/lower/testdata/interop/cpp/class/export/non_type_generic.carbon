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
// CHECK:STDOUT: %"class.Carbon::Main::Buf" = type { [3 x i32] }
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z9LastInCppPKN6Carbon4Main3BufILi3EEE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @Buf.val.loc14_3.1 = internal constant { [3 x i32] } { [3 x i32] [i32 1, i32 2, i32 42] }
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca { [3 x i32] }, align 4, !dbg !17
// CHECK:STDOUT:   %.loc15_24.2.temp = alloca ptr, align 8, !dbg !22
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !17
// CHECK:STDOUT:   %.loc14_38.2.data = getelementptr inbounds nuw { [3 x i32] }, ptr %b.var, i32 0, i32 0, !dbg !18
// CHECK:STDOUT:   %.loc14_37.3.array.index = getelementptr inbounds [3 x i32], ptr %.loc14_38.2.data, i32 0, i64 0, !dbg !19
// CHECK:STDOUT:   %.loc14_37.6.array.index = getelementptr inbounds [3 x i32], ptr %.loc14_38.2.data, i32 0, i64 1, !dbg !19
// CHECK:STDOUT:   %.loc14_37.9.array.index = getelementptr inbounds [3 x i32], ptr %.loc14_38.2.data, i32 0, i64 2, !dbg !19
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %b.var, ptr align 4 @Buf.val.loc14_3.1, i64 12, i1 false), !dbg !17
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.call = call ptr @"_CConvert.ea416314509b9f57:ImplicitAs.1863e1559591c4e5.Core.8d26a3938a882bee"(ptr %b.var), !dbg !22
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_24.2.temp), !dbg !22
// CHECK:STDOUT:   store ptr %U.as_type.as.ImplicitAs.impl.Convert.call, ptr %.loc15_24.2.temp, align 8, !dbg !22
// CHECK:STDOUT:   %.loc15_24.4 = load ptr, ptr %.loc15_24.2.temp, align 8, !dbg !22
// CHECK:STDOUT:   %LastInCpp.call = call i32 @_Z9LastInCppPKN6Carbon4Main3BufILi3EEE(ptr %.loc15_24.4), !dbg !25
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bbd4b9e2f3b6b324(ptr %.loc15_24.2.temp), !dbg !22
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.69465d231702e215(ptr %b.var), !dbg !17
// CHECK:STDOUT:   ret i32 %LastInCpp.call, !dbg !26
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z9LastInCppPKN6Carbon4Main3BufILi3EEE(ptr noundef %b) #1 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %b, ptr %b.addr, align 8, !tbaa !130
// CHECK:STDOUT:   %0 = load ptr, ptr %b.addr, align 8, !tbaa !130
// CHECK:STDOUT:   %data = getelementptr inbounds nuw %"class.Carbon::Main::Buf", ptr %0, i32 0, i32 0
// CHECK:STDOUT:   %arrayidx = getelementptr inbounds [3 x i32], ptr %data, i64 0, i64 2
// CHECK:STDOUT:   %1 = load i32, ptr %arrayidx, align 4, !tbaa !133
// CHECK:STDOUT:   ret i32 %1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.95c1f38708147abd:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !27 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_3.1.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 2, !dbg !29
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9a03059f269926ed(ptr %.loc14_3.1.array.index), !dbg !29
// CHECK:STDOUT:   %.loc14_3.4.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 1, !dbg !29
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9a03059f269926ed(ptr %.loc14_3.4.array.index), !dbg !29
// CHECK:STDOUT:   %.loc14_3.7.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 0, !dbg !29
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9a03059f269926ed(ptr %.loc14_3.7.array.index), !dbg !29
// CHECK:STDOUT:   ret void, !dbg !29
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.b2c6a8435f1079f3:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !33 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_3.1.data = getelementptr inbounds nuw { [3 x i32] }, ptr %self, i32 0, i32 0, !dbg !35
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c1f9a57dcd9034c0(ptr %.loc14_3.1.data), !dbg !35
// CHECK:STDOUT:   ret void, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e6cd6454cc30e720:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_3.1.data = getelementptr inbounds nuw { [3 x i32] }, ptr %self, i32 0, i32 0, !dbg !39
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c1f9a57dcd9034c0(ptr %.loc14_3.1.data), !dbg !39
// CHECK:STDOUT:   ret void, !dbg !39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CConvert.ea416314509b9f57:ImplicitAs.1863e1559591c4e5.Core.8d26a3938a882bee"(ptr %self) #0 !dbg !45 {
// CHECK:STDOUT:   %1 = call ptr @"_CConvert.56158d26cb64337a:OptionalAs.5cc57aaa5e35eede.Core.f6db8b3cbdc914ae"(ptr %self), !dbg !50
// CHECK:STDOUT:   ret ptr %1, !dbg !51
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.bbd4b9e2f3b6b324(ptr %t) #0 !dbg !54 {
// CHECK:STDOUT:   ret void, !dbg !59
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.69465d231702e215(ptr %t) #0 !dbg !61 {
// CHECK:STDOUT:   call void @"_COp.e6cd6454cc30e720:core.SubobjectDestroy.Core"(ptr %t), !dbg !65
// CHECK:STDOUT:   ret void, !dbg !66
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.9a03059f269926ed(ptr %t) #0 !dbg !68 {
// CHECK:STDOUT:   ret void, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.c1f9a57dcd9034c0(ptr %t) #0 !dbg !75 {
// CHECK:STDOUT:   call void @"_COp.95c1f38708147abd:core.SubobjectDestroy.Core"(ptr %t), !dbg !79
// CHECK:STDOUT:   ret void, !dbg !80
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CConvert.56158d26cb64337a:OptionalAs.5cc57aaa5e35eede.Core.f6db8b3cbdc914ae"(ptr %self) #0 !dbg !82 {
// CHECK:STDOUT:   %temp = alloca ptr, align 8, !dbg !87
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !87
// CHECK:STDOUT:   store ptr %self, ptr %temp, align 8, !dbg !87
// CHECK:STDOUT:   %1 = load ptr, ptr %temp, align 8, !dbg !87
// CHECK:STDOUT:   %2 = call ptr @_CSome.Optional.Core.fc3248a37e333328(ptr %1), !dbg !88
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.49aa3bb14d9dc9a4(ptr %temp), !dbg !87
// CHECK:STDOUT:   ret ptr %2, !dbg !89
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CSome.Optional.Core.fc3248a37e333328(ptr %value) #0 !dbg !91 {
// CHECK:STDOUT:   %1 = call ptr @"_CSome.e8f8f92d3d08d149:OptionalStorage.Core.2b537e6fb94a8af5"(ptr %value), !dbg !96
// CHECK:STDOUT:   ret ptr %1, !dbg !97
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.49aa3bb14d9dc9a4(ptr %t) #0 !dbg !99 {
// CHECK:STDOUT:   ret void, !dbg !104
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CSome.e8f8f92d3d08d149:OptionalStorage.Core.2b537e6fb94a8af5"(ptr %self) #0 !dbg !106 {
// CHECK:STDOUT:   %1 = alloca ptr, align 8, !dbg !111
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !111
// CHECK:STDOUT:   store ptr poison, ptr %1, align 8, !dbg !111
// CHECK:STDOUT:   store ptr %self, ptr %1, align 8, !dbg !115
// CHECK:STDOUT:   %2 = load ptr, ptr %1, align 8, !dbg !113
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.13b3005c5b809504(ptr %1), !dbg !111
// CHECK:STDOUT:   ret ptr %2, !dbg !117
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.13b3005c5b809504(ptr %t) #0 !dbg !119 {
// CHECK:STDOUT:   ret void, !dbg !124
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.9a03059f269926ed, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.c1f9a57dcd9034c0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { inlinehint mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!134, !135, !136, !137, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!139}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "buf.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !12 = !{null, !9}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !4, line: 13, type: !8, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !17 = !DILocation(line: 14, column: 3, scope: !14)
// CHECK:STDOUT: !18 = !DILocation(line: 14, column: 19, scope: !14)
// CHECK:STDOUT: !19 = !DILocation(line: 14, column: 28, scope: !14)
// CHECK:STDOUT: !22 = !DILocation(line: 15, column: 24, scope: !14)
// CHECK:STDOUT: !23 = !{!9, !9}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !25 = !DILocation(line: 15, column: 10, scope: !14)
// CHECK:STDOUT: !26 = !DILocation(line: 15, column: 3, scope: !14)
// CHECK:STDOUT: !27 = distinct !DISubprogram(name: "Op", linkageName: "_COp.95c1f38708147abd:core.SubobjectDestroy.Core", scope: null, file: !4, line: 14, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !32)
// CHECK:STDOUT: !28 = !DILocalVariable(arg: 1, scope: !27, type: !9)
// CHECK:STDOUT: !29 = !DILocation(line: 14, column: 3, scope: !27)
// CHECK:STDOUT: !30 = !{null, !6}
// CHECK:STDOUT: !31 = !DISubroutineType(types: !30)
// CHECK:STDOUT: !32 = !{!28}
// CHECK:STDOUT: !33 = distinct !DISubprogram(name: "Op", linkageName: "_COp.b2c6a8435f1079f3:core.SubobjectDestroy.Core", scope: null, file: !4, line: 14, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !36)
// CHECK:STDOUT: !34 = !DILocalVariable(arg: 1, scope: !33, type: !9)
// CHECK:STDOUT: !35 = !DILocation(line: 14, column: 3, scope: !33)
// CHECK:STDOUT: !36 = !{!34}
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e6cd6454cc30e720:core.SubobjectDestroy.Core", scope: null, file: !4, line: 14, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !40)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 1, scope: !37, type: !9)
// CHECK:STDOUT: !39 = !DILocation(line: 14, column: 3, scope: !37)
// CHECK:STDOUT: !40 = !{!38}
// CHECK:STDOUT: !44 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !45 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.ea416314509b9f57:ImplicitAs.1863e1559591c4e5.Core.8d26a3938a882bee", scope: null, file: !44, line: 128, type: !24, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !52)
// CHECK:STDOUT: !46 = !DILocalVariable(arg: 1, scope: !45, type: !9)
// CHECK:STDOUT: !50 = !DILocation(line: 129, column: 12, scope: !45)
// CHECK:STDOUT: !51 = !DILocation(line: 129, column: 5, scope: !45)
// CHECK:STDOUT: !52 = !{!46}
// CHECK:STDOUT: !53 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.bbd4b9e2f3b6b324", scope: null, file: !53, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !60)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 1, scope: !54, type: !9)
// CHECK:STDOUT: !59 = !DILocation(line: 36, column: 1, scope: !54)
// CHECK:STDOUT: !60 = !{!55}
// CHECK:STDOUT: !61 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.69465d231702e215", scope: null, file: !53, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !67)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 1, scope: !61, type: !9)
// CHECK:STDOUT: !65 = !DILocation(line: 38, column: 5, scope: !61)
// CHECK:STDOUT: !66 = !DILocation(line: 36, column: 1, scope: !61)
// CHECK:STDOUT: !67 = !{!62}
// CHECK:STDOUT: !68 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.9a03059f269926ed", scope: null, file: !53, line: 36, type: !31, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !74)
// CHECK:STDOUT: !69 = !DILocalVariable(arg: 1, scope: !68, type: !6)
// CHECK:STDOUT: !73 = !DILocation(line: 36, column: 1, scope: !68)
// CHECK:STDOUT: !74 = !{!69}
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.c1f9a57dcd9034c0", scope: null, file: !53, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !81)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 1, scope: !75, type: !9)
// CHECK:STDOUT: !79 = !DILocation(line: 38, column: 5, scope: !75)
// CHECK:STDOUT: !80 = !DILocation(line: 36, column: 1, scope: !75)
// CHECK:STDOUT: !81 = !{!76}
// CHECK:STDOUT: !82 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.56158d26cb64337a:OptionalAs.5cc57aaa5e35eede.Core.f6db8b3cbdc914ae", scope: null, file: !44, line: 110, type: !24, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !90)
// CHECK:STDOUT: !83 = !DILocalVariable(arg: 1, scope: !82, type: !9)
// CHECK:STDOUT: !87 = !DILocation(line: 111, column: 29, scope: !82)
// CHECK:STDOUT: !88 = !DILocation(line: 111, column: 12, scope: !82)
// CHECK:STDOUT: !89 = !DILocation(line: 111, column: 5, scope: !82)
// CHECK:STDOUT: !90 = !{!83}
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Optional.Core.fc3248a37e333328", scope: null, file: !44, line: 34, type: !24, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !98)
// CHECK:STDOUT: !92 = !DILocalVariable(arg: 1, scope: !91, type: !9)
// CHECK:STDOUT: !96 = !DILocation(line: 35, column: 12, scope: !91)
// CHECK:STDOUT: !97 = !DILocation(line: 35, column: 5, scope: !91)
// CHECK:STDOUT: !98 = !{!92}
// CHECK:STDOUT: !99 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.49aa3bb14d9dc9a4", scope: null, file: !53, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !105)
// CHECK:STDOUT: !100 = !DILocalVariable(arg: 1, scope: !99, type: !9)
// CHECK:STDOUT: !104 = !DILocation(line: 36, column: 1, scope: !99)
// CHECK:STDOUT: !105 = !{!100}
// CHECK:STDOUT: !106 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.e8f8f92d3d08d149:OptionalStorage.Core.2b537e6fb94a8af5", scope: null, file: !44, line: 189, type: !24, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !118)
// CHECK:STDOUT: !107 = !DILocalVariable(arg: 1, scope: !106, type: !9)
// CHECK:STDOUT: !111 = !DILocation(line: 190, column: 14, scope: !106)
// CHECK:STDOUT: !113 = !DILocation(line: 190, column: 18, scope: !106)
// CHECK:STDOUT: !115 = !DILocation(line: 192, column: 5, scope: !106)
// CHECK:STDOUT: !117 = !DILocation(line: 193, column: 5, scope: !106)
// CHECK:STDOUT: !118 = !{!107}
// CHECK:STDOUT: !119 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.13b3005c5b809504", scope: null, file: !53, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !125)
// CHECK:STDOUT: !120 = !DILocalVariable(arg: 1, scope: !119, type: !9)
// CHECK:STDOUT: !124 = !DILocation(line: 36, column: 1, scope: !119)
// CHECK:STDOUT: !125 = !{!120}
// CHECK:STDOUT: !126 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !127 = !{!"omnipotent char", !126, i64 0}
// CHECK:STDOUT: !128 = !{!"any pointer", !127, i64 0}
// CHECK:STDOUT: !129 = !{!"p1 _ZTSN6Carbon4Main3BufILi3EEE", !128, i64 0}
// CHECK:STDOUT: !130 = !{!129, !129, i64 0}
// CHECK:STDOUT: !132 = !{!"int", !127, i64 0}
// CHECK:STDOUT: !133 = !{!132, !132, i64 0}
// CHECK:STDOUT: !134 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !135 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !136 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !137 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !138 = !{!"__libc_errno", !132, i64 0}
// CHECK:STDOUT: !139 = !{!138, !132, i64 0}
// CHECK:STDOUT:
