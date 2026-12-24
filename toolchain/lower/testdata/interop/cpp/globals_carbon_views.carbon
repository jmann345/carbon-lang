// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/globals_carbon_views.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/globals_carbon_views.carbon

// --- views.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Length {
  var meters: i32;
}

class Distance {
  adapt Length;
}

fn Start() -> i32;

// Carbon initializes `num` when the program starts, so it isn't a constant in
// LLVM, whichever name C++ code meets first.
var num: i32 = Start();
let ref const_num: const i32 = num;

var length: Length;
let ref distance: Distance = length as Distance;

inline Cpp '''c++
template <const int* P> int Read() { return *P; }

int ReadConstNum() { return Carbon::const_num + Read<&Carbon::const_num>(); }
int ReadNum() { return Carbon::num + Read<&Carbon::num>(); }

// The variable has the class of its first view, and the other one is a
// reference to it.
Carbon::Distance* GetDistance() { return &Carbon::distance; }
Carbon::Length* GetLength() { return &Carbon::length; }
''';

// --- import_views.carbon

library "[[@TEST_NAME]]";

import Cpp;
import library "views";

inline Cpp '''c++
int ReadImportedConstNum() { return Carbon::const_num; }
void WriteImportedNum() { Carbon::num = 1; }
''';

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'views.carbon'
// CHECK:STDOUT: source_filename = "views.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.Carbon::Main::Distance" = type { [4 x <1 x i8>] }
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z4ReadIXcvPKiadL_ZN6Carbon4Main3numEEEEiv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cnum.Main = global i32 0, align 4
// CHECK:STDOUT: @_Clength.Main = global %"class.Carbon::Main::Distance" zeroinitializer, align 4
// CHECK:STDOUT: @_ZN6Carbon4MainL6lengthE = internal constant ptr @_Clength.Main, align 8
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress uwtable
// CHECK:STDOUT: define dso_local noundef i32 @_Z12ReadConstNumv() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %0 = load i32, ptr @_Cnum.Main, align 4, !tbaa !3
// CHECK:STDOUT:   %call = call noundef i32 @_Z4ReadIXcvPKiadL_ZN6Carbon4Main3numEEEEiv()
// CHECK:STDOUT:   %add = add nsw i32 %0, %call
// CHECK:STDOUT:   ret i32 %add
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z4ReadIXcvPKiadL_ZN6Carbon4Main3numEEEEiv() #1 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %0 = load i32, ptr @_Cnum.Main, align 4, !tbaa !3
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress uwtable
// CHECK:STDOUT: define dso_local noundef i32 @_Z7ReadNumv() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %0 = load i32, ptr @_Cnum.Main, align 4, !tbaa !3
// CHECK:STDOUT:   %call = call noundef i32 @_Z4ReadIXcvPKiadL_ZN6Carbon4Main3numEEEEiv()
// CHECK:STDOUT:   %add = add nsw i32 %0, %call
// CHECK:STDOUT:   ret i32 %add
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define dso_local noundef ptr @_Z11GetDistancev() #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret ptr @_Clength.Main
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define dso_local noundef ptr @_Z9GetLengthv() #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %0 = load ptr, ptr @_ZN6Carbon4MainL6lengthE, align 8, !tbaa !7, !nonnull !9, !align !10
// CHECK:STDOUT:   ret ptr %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CStart.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #2 !dbg !38 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Start.call = call i32 @_CStart.Main(), !dbg !39
// CHECK:STDOUT:   store i32 %Start.call, ptr @_Cnum.Main, align 4, !dbg !40
// CHECK:STDOUT:   ret void, !dbg !42
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_Cnum.Main, { 1, 2, 0, 3 }
// CHECK:STDOUT: uselistorder ptr @_Clength.Main, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!32}
// CHECK:STDOUT: !llvm.module.flags = !{!43, !44, !45, !46, !13, !14}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!48}
// CHECK:STDOUT:
// CHECK:STDOUT: !0 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !1 = !{!"omnipotent char", !0, i64 0}
// CHECK:STDOUT: !2 = !{!"int", !1, i64 0}
// CHECK:STDOUT: !3 = !{!2, !2, i64 0}
// CHECK:STDOUT: !5 = !{!"any pointer", !1, i64 0}
// CHECK:STDOUT: !6 = !{!"p1 _ZTSN6Carbon4Main6LengthE", !5, i64 0}
// CHECK:STDOUT: !7 = !{!6, !6, i64 0}
// CHECK:STDOUT: !9 = !{}
// CHECK:STDOUT: !10 = !{i64 4}
// CHECK:STDOUT: !13 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !14 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !31 = !DIFile(filename: "views.carbon", directory: "")
// CHECK:STDOUT: !32 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !31, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !36 = !{null}
// CHECK:STDOUT: !37 = !DISubroutineType(types: !36)
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !31, type: !37, spFlags: DISPFlagDefinition, unit: !32)
// CHECK:STDOUT: !39 = !DILocation(line: 18, column: 16, scope: !38)
// CHECK:STDOUT: !40 = !DILocation(line: 18, column: 1, scope: !38)
// CHECK:STDOUT: !42 = !DILocation(line: 0, scope: !38)
// CHECK:STDOUT: !43 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !44 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !45 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !46 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !47 = !{!"__libc_errno", !2, i64 0}
// CHECK:STDOUT: !48 = !{!47, !2, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'import_views.carbon'
// CHECK:STDOUT: source_filename = "import_views.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cnum.Main = external global i32, align 4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define dso_local noundef i32 @_Z20ReadImportedConstNumv() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %0 = load i32, ptr @_Cnum.Main, align 4, !tbaa !3
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define dso_local void @_Z16WriteImportedNumv() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 1, ptr @_Cnum.Main, align 4, !tbaa !3
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!50}
// CHECK:STDOUT: !llvm.module.flags = !{!43, !44, !45, !46, !13, !14}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!48}
// CHECK:STDOUT:
// CHECK:STDOUT: !0 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !1 = !{!"omnipotent char", !0, i64 0}
// CHECK:STDOUT: !2 = !{!"int", !1, i64 0}
// CHECK:STDOUT: !3 = !{!2, !2, i64 0}
// CHECK:STDOUT: !13 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !14 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !43 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !44 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !45 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !46 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !47 = !{!"__libc_errno", !2, i64 0}
// CHECK:STDOUT: !48 = !{!47, !2, i64 0}
// CHECK:STDOUT: !49 = !DIFile(filename: "import_views.carbon", directory: "")
// CHECK:STDOUT: !50 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !49, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT:
