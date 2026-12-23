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
// CHECK:STDOUT:   call void @"_CLow:cpp_thunk.Wide.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CLow.Wide.Main(ptr %self) #2 !dbg !21 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_36.1.lo = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !26
// CHECK:STDOUT:   %.loc8_36.2 = load i32, ptr %.loc8_36.1.lo, align 4, !dbg !26
// CHECK:STDOUT:   ret i32 %.loc8_36.2, !dbg !27
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CLow:cpp_thunk.Wide.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !29 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Wide.Low.call = call i32 @_CLow.Wide.Main(ptr %self), !dbg !32
// CHECK:STDOUT:   store i32 %Wide.Low.call, ptr %_, align 4, !dbg !32
// CHECK:STDOUT:   ret void, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallUse.Main() #2 !dbg !34 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %w.var = alloca [8 x i8], align 8, !dbg !37
// CHECK:STDOUT:   %.loc20_18.2.temp = alloca ptr, align 8, !dbg !41
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %w.var), !dbg !37
// CHECK:STDOUT:   %.loc19_27.3.both = getelementptr inbounds nuw i8, ptr %w.var, i64 0, !dbg !38
// CHECK:STDOUT:   store i64 5, ptr %.loc19_27.3.both, align 8, !dbg !38
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.call = call ptr @"_CConvert.752ec898ade35397:ImplicitAs.47352180cd2d848b.Core.dbe998fd473f3d27"(ptr %w.var), !dbg !41
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_18.2.temp), !dbg !41
// CHECK:STDOUT:   store ptr %U.as_type.as.ImplicitAs.impl.Convert.call, ptr %.loc20_18.2.temp, align 8, !dbg !41
// CHECK:STDOUT:   %.loc20_18.4 = load ptr, ptr %.loc20_18.2.temp, align 8, !dbg !41
// CHECK:STDOUT:   %Use.call = call i32 @_Z3UsePN6Carbon4Main4WideE(ptr %.loc20_18.4), !dbg !44
// CHECK:STDOUT:   ret i32 %Use.call, !dbg !45
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CConvert.752ec898ade35397:ImplicitAs.47352180cd2d848b.Core.dbe998fd473f3d27"(ptr %self) #2 !dbg !49 {
// CHECK:STDOUT:   %1 = call ptr @"_CConvert.18526aade141e8a9:OptionalAs.1b3606060c17f4d6.b42febb4cd7fd655.Core.60e2c6389cc37825"(ptr %self), !dbg !54
// CHECK:STDOUT:   ret ptr %1, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CConvert.18526aade141e8a9:OptionalAs.1b3606060c17f4d6.b42febb4cd7fd655.Core.60e2c6389cc37825"(ptr %self) #2 !dbg !57 {
// CHECK:STDOUT:   %1 = call ptr @_CSome.Optional.Core.60e2c6389cc37825(ptr %self), !dbg !63
// CHECK:STDOUT:   ret ptr %1, !dbg !64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CSome.Optional.Core.60e2c6389cc37825(ptr %value) #2 !dbg !66 {
// CHECK:STDOUT:   %1 = call ptr @"_CSome.e8f8f92d3d08d149:OptionalStorage.c656064457a306c5.Core.995c1960e4244e9e"(ptr %value), !dbg !71
// CHECK:STDOUT:   ret ptr %1, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CSome.e8f8f92d3d08d149:OptionalStorage.c656064457a306c5.Core.995c1960e4244e9e"(ptr %self) #2 !dbg !74 {
// CHECK:STDOUT:   %1 = alloca ptr, align 8, !dbg !79
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !79
// CHECK:STDOUT:   store ptr poison, ptr %1, align 8, !dbg !79
// CHECK:STDOUT:   store ptr %self, ptr %1, align 8, !dbg !83
// CHECK:STDOUT:   %2 = load ptr, ptr %1, align 8, !dbg !81
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c6e8d60fddc9ac60(ptr %1), !dbg !79
// CHECK:STDOUT:   ret ptr %2, !dbg !87
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.c6e8d60fddc9ac60(ptr %t) #2 !dbg !90 {
// CHECK:STDOUT:   ret void, !dbg !95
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
// CHECK:STDOUT: !llvm.module.flags = !{!98, !99, !100, !101, !8, !9}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!103}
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
// CHECK:STDOUT: !14 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !15 = !{!12, !14}
// CHECK:STDOUT: !16 = !DISubroutineType(types: !15)
// CHECK:STDOUT: !17 = !{null, !14, !12}
// CHECK:STDOUT: !18 = !DISubroutineType(types: !17)
// CHECK:STDOUT: !19 = !{!12}
// CHECK:STDOUT: !20 = !DISubroutineType(types: !19)
// CHECK:STDOUT: !21 = distinct !DISubprogram(name: "Low", linkageName: "_CLow.Wide.Main", scope: null, file: !10, line: 8, type: !16, spFlags: DISPFlagDefinition, unit: !11, retainedNodes: !28)
// CHECK:STDOUT: !22 = !DILocalVariable(arg: 1, scope: !21, type: !14)
// CHECK:STDOUT: !26 = !DILocation(line: 8, column: 32, scope: !21)
// CHECK:STDOUT: !27 = !DILocation(line: 8, column: 25, scope: !21)
// CHECK:STDOUT: !28 = !{!22}
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "Low", linkageName: "_CLow:cpp_thunk.Wide.Main", scope: null, file: !10, line: 8, type: !18, spFlags: DISPFlagDefinition, unit: !11, retainedNodes: !33)
// CHECK:STDOUT: !30 = !DILocalVariable(arg: 1, scope: !29, type: !14)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 2, scope: !29, type: !12)
// CHECK:STDOUT: !32 = !DILocation(line: 8, column: 3, scope: !29)
// CHECK:STDOUT: !33 = !{!30, !31}
// CHECK:STDOUT: !34 = distinct !DISubprogram(name: "CallUse", linkageName: "_CCallUse.Main", scope: null, file: !10, line: 18, type: !20, spFlags: DISPFlagDefinition, unit: !11)
// CHECK:STDOUT: !37 = !DILocation(line: 19, column: 3, scope: !34)
// CHECK:STDOUT: !38 = !DILocation(line: 19, column: 17, scope: !34)
// CHECK:STDOUT: !41 = !DILocation(line: 20, column: 18, scope: !34)
// CHECK:STDOUT: !42 = !{!14, !14}
// CHECK:STDOUT: !43 = !DISubroutineType(types: !42)
// CHECK:STDOUT: !44 = !DILocation(line: 20, column: 10, scope: !34)
// CHECK:STDOUT: !45 = !DILocation(line: 20, column: 3, scope: !34)
// CHECK:STDOUT: !48 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.752ec898ade35397:ImplicitAs.47352180cd2d848b.Core.dbe998fd473f3d27", scope: null, file: !48, line: 128, type: !43, spFlags: DISPFlagDefinition, unit: !11, retainedNodes: !56)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 1, scope: !49, type: !14)
// CHECK:STDOUT: !54 = !DILocation(line: 129, column: 12, scope: !49)
// CHECK:STDOUT: !55 = !DILocation(line: 129, column: 5, scope: !49)
// CHECK:STDOUT: !56 = !{!50}
// CHECK:STDOUT: !57 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.18526aade141e8a9:OptionalAs.1b3606060c17f4d6.b42febb4cd7fd655.Core.60e2c6389cc37825", scope: null, file: !48, line: 103, type: !43, spFlags: DISPFlagDefinition, unit: !11, retainedNodes: !65)
// CHECK:STDOUT: !58 = !DILocalVariable(arg: 1, scope: !57, type: !14)
// CHECK:STDOUT: !63 = !DILocation(line: 104, column: 12, scope: !57)
// CHECK:STDOUT: !64 = !DILocation(line: 104, column: 5, scope: !57)
// CHECK:STDOUT: !65 = !{!58}
// CHECK:STDOUT: !66 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Optional.Core.60e2c6389cc37825", scope: null, file: !48, line: 34, type: !43, spFlags: DISPFlagDefinition, unit: !11, retainedNodes: !73)
// CHECK:STDOUT: !67 = !DILocalVariable(arg: 1, scope: !66, type: !14)
// CHECK:STDOUT: !71 = !DILocation(line: 35, column: 12, scope: !66)
// CHECK:STDOUT: !72 = !DILocation(line: 35, column: 5, scope: !66)
// CHECK:STDOUT: !73 = !{!67}
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.e8f8f92d3d08d149:OptionalStorage.c656064457a306c5.Core.995c1960e4244e9e", scope: null, file: !48, line: 189, type: !43, spFlags: DISPFlagDefinition, unit: !11, retainedNodes: !88)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !14)
// CHECK:STDOUT: !79 = !DILocation(line: 190, column: 14, scope: !74)
// CHECK:STDOUT: !81 = !DILocation(line: 190, column: 18, scope: !74)
// CHECK:STDOUT: !83 = !DILocation(line: 192, column: 5, scope: !74)
// CHECK:STDOUT: !85 = !{null, !14}
// CHECK:STDOUT: !86 = !DISubroutineType(types: !85)
// CHECK:STDOUT: !87 = !DILocation(line: 193, column: 5, scope: !74)
// CHECK:STDOUT: !88 = !{!75}
// CHECK:STDOUT: !89 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !90 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.c6e8d60fddc9ac60", scope: null, file: !89, line: 32, type: !86, spFlags: DISPFlagDefinition, unit: !11, retainedNodes: !96)
// CHECK:STDOUT: !91 = !DILocalVariable(arg: 1, scope: !90, type: !14)
// CHECK:STDOUT: !95 = !DILocation(line: 32, column: 1, scope: !90)
// CHECK:STDOUT: !96 = !{!91}
// CHECK:STDOUT: !97 = !{!"int", !1, i64 0}
// CHECK:STDOUT: !98 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !99 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !100 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !101 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !102 = !{!"__libc_errno", !97, i64 0}
// CHECK:STDOUT: !103 = !{!102, !97, i64 0}
// CHECK:STDOUT:
