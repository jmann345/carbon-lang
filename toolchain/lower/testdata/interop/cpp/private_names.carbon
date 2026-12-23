// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/private_names.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/private_names.carbon

// C++ code that names a private variable or function of one library doesn't get
// the one of another library, and neither does the Carbon code of the file.

// --- a.carbon

library "[[@TEST_NAME]]";

private var v: i32 = 1;
alias v_a = v;

private fn F() {}
alias F_a = F;

// --- b.carbon

library "[[@TEST_NAME]]";

private var v: i32 = 2;
alias v_b = v;

private fn F() {}
alias F_b = F;

// --- use_variable.carbon

library "[[@TEST_NAME]]";

import Cpp;
import library "a";
import library "b";

inline Cpp '''
template <int* P> int Read() { return *P; }
int ReadA() { return Read<&Carbon::v_a>(); }
''';

fn ReadB() -> i32 { return v_b; }

// --- use_function.carbon

library "[[@TEST_NAME]]";

import Cpp;
import library "a";
import library "b";

inline Cpp '''
void Call() {
  Carbon::F_a();
  Carbon::F_b();
}
''';

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'a.carbon'
// CHECK:STDOUT: source_filename = "a.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cv.Main.2447a9cd2b044588 = global i32 0
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CF.Main.4482a4d0796132e0() #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !26
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !27 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 1, ptr @_Cv.Main.2447a9cd2b044588, align 4, !dbg !28
// CHECK:STDOUT:   ret void, !dbg !29
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "a.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !23 = !{null}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.4482a4d0796132e0", scope: null, file: !20, line: 7, type: !24, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !26 = !DILocation(line: 7, column: 1, scope: !25)
// CHECK:STDOUT: !27 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !20, type: !24, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !28 = !DILocation(line: 4, column: 9, scope: !27)
// CHECK:STDOUT: !29 = !DILocation(line: 0, scope: !27)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'b.carbon'
// CHECK:STDOUT: source_filename = "b.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cv.Main.c324683a75437c9e = global i32 0
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CF.Main.afaa03906b2659d9() #0 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !34 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 2, ptr @_Cv.Main.c324683a75437c9e, align 4, !dbg !35
// CHECK:STDOUT:   ret void, !dbg !36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!31}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !23 = !{null}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !30 = !DIFile(filename: "b.carbon", directory: "")
// CHECK:STDOUT: !31 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !30, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.afaa03906b2659d9", scope: null, file: !30, line: 7, type: !24, spFlags: DISPFlagDefinition, unit: !31)
// CHECK:STDOUT: !33 = !DILocation(line: 7, column: 1, scope: !32)
// CHECK:STDOUT: !34 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !30, type: !24, spFlags: DISPFlagDefinition, unit: !31)
// CHECK:STDOUT: !35 = !DILocation(line: 4, column: 9, scope: !34)
// CHECK:STDOUT: !36 = !DILocation(line: 0, scope: !34)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use_variable.carbon'
// CHECK:STDOUT: source_filename = "use_variable.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z4ReadIXadL_ZN6Carbon4Main1vB23private2447a9cd2b044588EEEEiv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cv.Main.2447a9cd2b044588 = external global i32, align 4
// CHECK:STDOUT: @_Cv.Main.c324683a75437c9e = external global i32
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress uwtable
// CHECK:STDOUT: define dso_local noundef i32 @_Z5ReadAv() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %call = call noundef i32 @_Z4ReadIXadL_ZN6Carbon4Main1vB23private2447a9cd2b044588EEEEiv()
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z4ReadIXadL_ZN6Carbon4Main1vB23private2447a9cd2b044588EEEEiv() #1 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %0 = load i32, ptr @_Cv.Main.2447a9cd2b044588, align 4, !tbaa !49
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadB.Main() #2 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_28 = load i32, ptr @_Cv.Main.c324683a75437c9e, align 4, !dbg !44
// CHECK:STDOUT:   ret i32 %.loc13_28, !dbg !45
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!38}
// CHECK:STDOUT: !llvm.module.flags = !{!50, !51, !52, !53, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!55}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !37 = !DIFile(filename: "use_variable.carbon", directory: "")
// CHECK:STDOUT: !38 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !37, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !39 = !{!22}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "ReadB", linkageName: "_CReadB.Main", scope: null, file: !37, line: 13, type: !40, spFlags: DISPFlagDefinition, unit: !38)
// CHECK:STDOUT: !44 = !DILocation(line: 13, column: 28, scope: !41)
// CHECK:STDOUT: !45 = !DILocation(line: 13, column: 21, scope: !41)
// CHECK:STDOUT: !46 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !47 = !{!"omnipotent char", !46, i64 0}
// CHECK:STDOUT: !48 = !{!"int", !47, i64 0}
// CHECK:STDOUT: !49 = !{!48, !48, i64 0}
// CHECK:STDOUT: !50 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !51 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !52 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !53 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !54 = !{!"__libc_errno", !48, i64 0}
// CHECK:STDOUT: !55 = !{!54, !48, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use_function.carbon'
// CHECK:STDOUT: source_filename = "use_function.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress uwtable
// CHECK:STDOUT: define dso_local void @_Z4Callv() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_ZN6Carbon4MainL1FB23private4482a4d0796132e0Ev()
// CHECK:STDOUT:   call void @_ZN6Carbon4MainL1FB23privateafaa03906b2659d9Ev()
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4MainL1FB23private4482a4d0796132e0Ev() #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_CF:cpp_thunk.Main.4482a4d0796132e0"()
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4MainL1FB23privateafaa03906b2659d9Ev() #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_CF:cpp_thunk.Main.afaa03906b2659d9"()
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CF.Main.4482a4d0796132e0()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CF:cpp_thunk.Main.4482a4d0796132e0"() #2 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Main.4482a4d0796132e0(), !dbg !59
// CHECK:STDOUT:   ret void, !dbg !59
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CF.Main.afaa03906b2659d9()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CF:cpp_thunk.Main.afaa03906b2659d9"() #2 !dbg !60 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Main.afaa03906b2659d9(), !dbg !61
// CHECK:STDOUT:   ret void, !dbg !61
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!57}
// CHECK:STDOUT: !llvm.module.flags = !{!50, !51, !52, !53, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!55}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "a.carbon", directory: "")
// CHECK:STDOUT: !23 = !{null}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !30 = !DIFile(filename: "b.carbon", directory: "")
// CHECK:STDOUT: !46 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !47 = !{!"omnipotent char", !46, i64 0}
// CHECK:STDOUT: !48 = !{!"int", !47, i64 0}
// CHECK:STDOUT: !50 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !51 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !52 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !53 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !54 = !{!"__libc_errno", !48, i64 0}
// CHECK:STDOUT: !55 = !{!54, !48, i64 0}
// CHECK:STDOUT: !56 = !DIFile(filename: "use_function.carbon", directory: "")
// CHECK:STDOUT: !57 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !56, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "F", linkageName: "_CF:cpp_thunk.Main.4482a4d0796132e0", scope: null, file: !20, line: 8, type: !24, spFlags: DISPFlagDefinition, unit: !57)
// CHECK:STDOUT: !59 = !DILocation(line: 7, column: 1, scope: !58)
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "F", linkageName: "_CF:cpp_thunk.Main.afaa03906b2659d9", scope: null, file: !30, line: 8, type: !24, spFlags: DISPFlagDefinition, unit: !57)
// CHECK:STDOUT: !61 = !DILocation(line: 7, column: 1, scope: !60)
// CHECK:STDOUT:
