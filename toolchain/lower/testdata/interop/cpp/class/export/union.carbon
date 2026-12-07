// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/union.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/union.carbon

// An exported Carbon union in lowering (fork/unions/plan.md UN-2, §4.B): the
// union's storage is `[8 x i8]`, the exported method thunk and the C++ `Use`
// both read `lo` at offset zero, and the designated initializer is a plain
// store through a byte-offset GEP.

// --- export.carbon
library "[[@TEST_NAME]]";

import Cpp;

union Wide {
  var lo: i32;
  var both: i64;
  fn Low(self) -> i32 { return self.lo; }
}

inline Cpp '''
int Use(Carbon::Wide* w) {
  w->lo = 3;
  return w->Low();
}
''';

fn CallUse() -> i32 {
  var w: Wide = {.both = 5};
  return Cpp.Use(&w);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'export.carbon'
// CHECK:STDOUT: source_filename = "export.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define dso_local noundef i32 @_Z3UsePN6Carbon4Main4WideE(ptr noundef %w) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %w.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %w, ptr %w.addr, align 8, !tbaa !4
// CHECK:STDOUT:   %0 = load ptr, ptr %w.addr, align 8, !tbaa !4
// CHECK:STDOUT:   store i32 3, ptr %0, align 8, !tbaa !5
// CHECK:STDOUT:   %1 = load ptr, ptr %w.addr, align 8, !tbaa !4
// CHECK:STDOUT:   %call = call noundef i32 @_ZNK6Carbon4Main4Wide3LowEv(ptr noundef nonnull align 8 dereferenceable(8) %1)
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main4Wide3LowEv(ptr noundef nonnull align 8 dereferenceable(8) %this) #1 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !4
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_CLow__carbon_thunk.Wide.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CLow.Wide.Main(ptr %self) #2 !dbg !23 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_36.1.lo = getelementptr inbounds nuw [8 x i8], ptr %self, i32 0, i32 0, !dbg !28
// CHECK:STDOUT:   %.loc8_36.2 = load i32, ptr %.loc8_36.1.lo, align 4, !dbg !28
// CHECK:STDOUT:   ret i32 %.loc8_36.2, !dbg !29
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CLow__carbon_thunk.Wide.Main(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !31 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Wide.Low.call = call i32 @_CLow.Wide.Main(ptr %self), !dbg !34
// CHECK:STDOUT:   store i32 %Wide.Low.call, ptr %_, align 4, !dbg !34
// CHECK:STDOUT:   ret void, !dbg !34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallUse.Main() #2 !dbg !36 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %w.var = alloca [8 x i8], align 8, !dbg !39
// CHECK:STDOUT:   %.loc20_18.2.temp = alloca ptr, align 8, !dbg !43
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %w.var), !dbg !39
// CHECK:STDOUT:   %.loc19_27.3.both = getelementptr inbounds nuw [8 x i8], ptr %w.var, i32 0, i32 0, !dbg !40
// CHECK:STDOUT:   store i64 5, ptr %.loc19_27.3.both, align 8, !dbg !40
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.call = call ptr @"_CConvert.ea416314509b9f57:ImplicitAs.1863e1559591c4e5.Core.c66ef263dc3b6816"(ptr %w.var), !dbg !43
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_18.2.temp), !dbg !43
// CHECK:STDOUT:   store ptr %U.as_type.as.ImplicitAs.impl.Convert.call, ptr %.loc20_18.2.temp, align 8, !dbg !43
// CHECK:STDOUT:   %.loc20_18.4 = load ptr, ptr %.loc20_18.2.temp, align 8, !dbg !43
// CHECK:STDOUT:   %Use.call = call i32 @_Z3UsePN6Carbon4Main4WideE(ptr %.loc20_18.4), !dbg !46
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b44c931a4fb1712d(ptr %.loc20_18.2.temp), !dbg !43
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9770774013a1b313(ptr %w.var), !dbg !39
// CHECK:STDOUT:   ret i32 %Use.call, !dbg !47
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.277fc9c21f5e7024:core.SubobjectDestroy.Core"(ptr %self) #2 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.90d5c1783df5d1b7:core.SubobjectDestroy.Core"(ptr %self) #2 !dbg !52 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_3.1.both = getelementptr inbounds nuw [8 x i8], ptr %self, i32 0, i32 0, !dbg !54
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a666593c198d3006(ptr %.loc19_3.1.both), !dbg !54
// CHECK:STDOUT:   %.loc19_3.4.lo = getelementptr inbounds nuw [8 x i8], ptr %self, i32 0, i32 0, !dbg !54
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9a03059f269926ed(ptr %.loc19_3.4.lo), !dbg !54
// CHECK:STDOUT:   ret void, !dbg !54
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CConvert.ea416314509b9f57:ImplicitAs.1863e1559591c4e5.Core.c66ef263dc3b6816"(ptr %self) #2 !dbg !63 {
// CHECK:STDOUT:   %1 = call ptr @"_CConvert.9fdaf39d07a1dc4e:OptionalAs.24b7347a93330e68.Core.8af1ce1638599f79"(ptr %self), !dbg !68
// CHECK:STDOUT:   ret ptr %1, !dbg !69
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.b44c931a4fb1712d(ptr %t) #2 !dbg !72 {
// CHECK:STDOUT:   ret void, !dbg !77
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.9770774013a1b313(ptr %t) #2 !dbg !79 {
// CHECK:STDOUT:   call void @"_COp.90d5c1783df5d1b7:core.SubobjectDestroy.Core"(ptr %t), !dbg !83
// CHECK:STDOUT:   ret void, !dbg !84
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a666593c198d3006(ptr %t) #2 !dbg !86 {
// CHECK:STDOUT:   ret void, !dbg !91
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.9a03059f269926ed(ptr %t) #2 !dbg !93 {
// CHECK:STDOUT:   ret void, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CConvert.9fdaf39d07a1dc4e:OptionalAs.24b7347a93330e68.Core.8af1ce1638599f79"(ptr %self) #2 !dbg !100 {
// CHECK:STDOUT:   %1 = call ptr @_CSome.Optional.Core.8af1ce1638599f79(ptr %self), !dbg !106
// CHECK:STDOUT:   ret ptr %1, !dbg !107
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CSome.Optional.Core.8af1ce1638599f79(ptr %value) #2 !dbg !109 {
// CHECK:STDOUT:   %1 = call ptr @"_CSome.e8f8f92d3d08d149:OptionalStorage.Core.995c1960e4244e9e"(ptr %value), !dbg !114
// CHECK:STDOUT:   ret ptr %1, !dbg !115
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CSome.e8f8f92d3d08d149:OptionalStorage.Core.995c1960e4244e9e"(ptr %self) #2 !dbg !117 {
// CHECK:STDOUT:   %1 = alloca ptr, align 8, !dbg !122
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !122
// CHECK:STDOUT:   store ptr poison, ptr %1, align 8, !dbg !122
// CHECK:STDOUT:   store ptr %self, ptr %1, align 8, !dbg !126
// CHECK:STDOUT:   %2 = load ptr, ptr %1, align 8, !dbg !124
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9f81a129b0a3dc59(ptr %1), !dbg !122
// CHECK:STDOUT:   ret ptr %2, !dbg !128
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.9f81a129b0a3dc59(ptr %t) #2 !dbg !130 {
// CHECK:STDOUT:   ret void, !dbg !135
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 2, 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!11}
// CHECK:STDOUT: !llvm.module.flags = !{!138, !139, !140, !141, !8, !9}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!143}
// CHECK:STDOUT:
// CHECK:STDOUT: !0 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !1 = !{!"omnipotent char", !0, i64 0}
// CHECK:STDOUT: !2 = !{!"any pointer", !1, i64 0}
// CHECK:STDOUT: !3 = !{!"p1 _ZTSN6Carbon4Main4WideE", !2, i64 0}
// CHECK:STDOUT: !4 = !{!3, !3, i64 0}
// CHECK:STDOUT: !5 = !{!1, !1, i64 0}
// CHECK:STDOUT: !8 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !9 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !10 = !DIFile(filename: "export.carbon", directory: "")
// CHECK:STDOUT: !11 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !10, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !12 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !13 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !14 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !15 = !{!12, !14}
// CHECK:STDOUT: !16 = !DISubroutineType(types: !15)
// CHECK:STDOUT: !17 = !{null, !14, !12}
// CHECK:STDOUT: !18 = !DISubroutineType(types: !17)
// CHECK:STDOUT: !19 = !{!12}
// CHECK:STDOUT: !20 = !DISubroutineType(types: !19)
// CHECK:STDOUT: !21 = !{null, !14}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !23 = distinct !DISubprogram(name: "Low", linkageName: "_CLow.Wide.Main", scope: null, file: !10, line: 8, type: !16, spFlags: DISPFlagDefinition, unit: !11, retainedNodes: !30)
// CHECK:STDOUT: !24 = !DILocalVariable(arg: 1, scope: !23, type: !14)
// CHECK:STDOUT: !28 = !DILocation(line: 8, column: 32, scope: !23)
// CHECK:STDOUT: !29 = !DILocation(line: 8, column: 25, scope: !23)
// CHECK:STDOUT: !30 = !{!24}
// CHECK:STDOUT: !31 = distinct !DISubprogram(name: "Low__carbon_thunk", linkageName: "_CLow__carbon_thunk.Wide.Main", scope: null, file: !10, line: 8, type: !18, spFlags: DISPFlagDefinition, unit: !11, retainedNodes: !35)
// CHECK:STDOUT: !32 = !DILocalVariable(arg: 1, scope: !31, type: !14)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 2, scope: !31, type: !12)
// CHECK:STDOUT: !34 = !DILocation(line: 8, column: 3, scope: !31)
// CHECK:STDOUT: !35 = !{!32, !33}
// CHECK:STDOUT: !36 = distinct !DISubprogram(name: "CallUse", linkageName: "_CCallUse.Main", scope: null, file: !10, line: 18, type: !20, spFlags: DISPFlagDefinition, unit: !11)
// CHECK:STDOUT: !39 = !DILocation(line: 19, column: 3, scope: !36)
// CHECK:STDOUT: !40 = !DILocation(line: 19, column: 17, scope: !36)
// CHECK:STDOUT: !43 = !DILocation(line: 20, column: 18, scope: !36)
// CHECK:STDOUT: !44 = !{!14, !14}
// CHECK:STDOUT: !45 = !DISubroutineType(types: !44)
// CHECK:STDOUT: !46 = !DILocation(line: 20, column: 10, scope: !36)
// CHECK:STDOUT: !47 = !DILocation(line: 20, column: 3, scope: !36)
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "Op", linkageName: "_COp.277fc9c21f5e7024:core.SubobjectDestroy.Core", scope: null, file: !10, line: 19, type: !22, spFlags: DISPFlagDefinition, unit: !11, retainedNodes: !51)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 1, scope: !48, type: !14)
// CHECK:STDOUT: !50 = !DILocation(line: 19, column: 3, scope: !48)
// CHECK:STDOUT: !51 = !{!49}
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "Op", linkageName: "_COp.90d5c1783df5d1b7:core.SubobjectDestroy.Core", scope: null, file: !10, line: 19, type: !22, spFlags: DISPFlagDefinition, unit: !11, retainedNodes: !59)
// CHECK:STDOUT: !53 = !DILocalVariable(arg: 1, scope: !52, type: !14)
// CHECK:STDOUT: !54 = !DILocation(line: 19, column: 3, scope: !52)
// CHECK:STDOUT: !55 = !{null, !13}
// CHECK:STDOUT: !56 = !DISubroutineType(types: !55)
// CHECK:STDOUT: !57 = !{null, !12}
// CHECK:STDOUT: !58 = !DISubroutineType(types: !57)
// CHECK:STDOUT: !59 = !{!53}
// CHECK:STDOUT: !62 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !63 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.ea416314509b9f57:ImplicitAs.1863e1559591c4e5.Core.c66ef263dc3b6816", scope: null, file: !62, line: 130, type: !45, spFlags: DISPFlagDefinition, unit: !11, retainedNodes: !70)
// CHECK:STDOUT: !64 = !DILocalVariable(arg: 1, scope: !63, type: !14)
// CHECK:STDOUT: !68 = !DILocation(line: 131, column: 12, scope: !63)
// CHECK:STDOUT: !69 = !DILocation(line: 131, column: 5, scope: !63)
// CHECK:STDOUT: !70 = !{!64}
// CHECK:STDOUT: !71 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !72 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.b44c931a4fb1712d", scope: null, file: !71, line: 36, type: !22, spFlags: DISPFlagDefinition, unit: !11, retainedNodes: !78)
// CHECK:STDOUT: !73 = !DILocalVariable(arg: 1, scope: !72, type: !14)
// CHECK:STDOUT: !77 = !DILocation(line: 36, column: 1, scope: !72)
// CHECK:STDOUT: !78 = !{!73}
// CHECK:STDOUT: !79 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.9770774013a1b313", scope: null, file: !71, line: 36, type: !22, spFlags: DISPFlagDefinition, unit: !11, retainedNodes: !85)
// CHECK:STDOUT: !80 = !DILocalVariable(arg: 1, scope: !79, type: !14)
// CHECK:STDOUT: !83 = !DILocation(line: 38, column: 5, scope: !79)
// CHECK:STDOUT: !84 = !DILocation(line: 36, column: 1, scope: !79)
// CHECK:STDOUT: !85 = !{!80}
// CHECK:STDOUT: !86 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a666593c198d3006", scope: null, file: !71, line: 36, type: !56, spFlags: DISPFlagDefinition, unit: !11, retainedNodes: !92)
// CHECK:STDOUT: !87 = !DILocalVariable(arg: 1, scope: !86, type: !13)
// CHECK:STDOUT: !91 = !DILocation(line: 36, column: 1, scope: !86)
// CHECK:STDOUT: !92 = !{!87}
// CHECK:STDOUT: !93 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.9a03059f269926ed", scope: null, file: !71, line: 36, type: !58, spFlags: DISPFlagDefinition, unit: !11, retainedNodes: !99)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 1, scope: !93, type: !12)
// CHECK:STDOUT: !98 = !DILocation(line: 36, column: 1, scope: !93)
// CHECK:STDOUT: !99 = !{!94}
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.9fdaf39d07a1dc4e:OptionalAs.24b7347a93330e68.Core.8af1ce1638599f79", scope: null, file: !62, line: 105, type: !45, spFlags: DISPFlagDefinition, unit: !11, retainedNodes: !108)
// CHECK:STDOUT: !101 = !DILocalVariable(arg: 1, scope: !100, type: !14)
// CHECK:STDOUT: !106 = !DILocation(line: 106, column: 12, scope: !100)
// CHECK:STDOUT: !107 = !DILocation(line: 106, column: 5, scope: !100)
// CHECK:STDOUT: !108 = !{!101}
// CHECK:STDOUT: !109 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Optional.Core.8af1ce1638599f79", scope: null, file: !62, line: 34, type: !45, spFlags: DISPFlagDefinition, unit: !11, retainedNodes: !116)
// CHECK:STDOUT: !110 = !DILocalVariable(arg: 1, scope: !109, type: !14)
// CHECK:STDOUT: !114 = !DILocation(line: 35, column: 12, scope: !109)
// CHECK:STDOUT: !115 = !DILocation(line: 35, column: 5, scope: !109)
// CHECK:STDOUT: !116 = !{!110}
// CHECK:STDOUT: !117 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.e8f8f92d3d08d149:OptionalStorage.Core.995c1960e4244e9e", scope: null, file: !62, line: 191, type: !45, spFlags: DISPFlagDefinition, unit: !11, retainedNodes: !129)
// CHECK:STDOUT: !118 = !DILocalVariable(arg: 1, scope: !117, type: !14)
// CHECK:STDOUT: !122 = !DILocation(line: 192, column: 14, scope: !117)
// CHECK:STDOUT: !124 = !DILocation(line: 192, column: 18, scope: !117)
// CHECK:STDOUT: !126 = !DILocation(line: 194, column: 5, scope: !117)
// CHECK:STDOUT: !128 = !DILocation(line: 195, column: 5, scope: !117)
// CHECK:STDOUT: !129 = !{!118}
// CHECK:STDOUT: !130 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.9f81a129b0a3dc59", scope: null, file: !71, line: 36, type: !22, spFlags: DISPFlagDefinition, unit: !11, retainedNodes: !136)
// CHECK:STDOUT: !131 = !DILocalVariable(arg: 1, scope: !130, type: !14)
// CHECK:STDOUT: !135 = !DILocation(line: 36, column: 1, scope: !130)
// CHECK:STDOUT: !136 = !{!131}
// CHECK:STDOUT: !137 = !{!"int", !1, i64 0}
// CHECK:STDOUT: !138 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !139 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !140 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !141 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !142 = !{!"__libc_errno", !137, i64 0}
// CHECK:STDOUT: !143 = !{!142, !137, i64 0}
// CHECK:STDOUT:
