// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/import/adapter_across_libraries.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/import/adapter_across_libraries.carbon

// --- point.h
struct Point {
  int x, y;
};

// --- shapes.carbon
library "shapes";

import Cpp library "point.h";

// The fixed adapter's witness names the C++ record's custom layout.
// The generic adapter's witness names its type parameter.
class Pixel { adapt Cpp.Point; }
class Box(T: type) { adapt T; }

fn MakePixel() -> Pixel;
fn ReadPixel(p: Pixel) -> i32;
fn MakeBox() -> Box(Cpp.Point);
fn ReadBox(p: Box(Cpp.Point)) -> i32;

// --- use.carbon
import Cpp library "point.h";
import library "shapes";

// Both calls need storage for a Point in the importing file.
fn Fixed() -> i32 { return ReadPixel(MakePixel()); }
fn Parametric() -> i32 { return ReadBox(MakeBox()); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'shapes.carbon'
// CHECK:STDOUT: source_filename = "shapes.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakePixel.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CReadPixel.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakeBox.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CReadBox.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!9, !10, !11, !12, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!17}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "shapes.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !9 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !10 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !11 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !12 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !13 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !14 = !{!"omnipotent char", !13, i64 0}
// CHECK:STDOUT: !15 = !{!"int", !14, i64 0}
// CHECK:STDOUT: !16 = !{!"__libc_errno", !15, i64 0}
// CHECK:STDOUT: !17 = !{!16, !15, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use.carbon'
// CHECK:STDOUT: source_filename = "use.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CFixed.Main() #0 !dbg !27 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_48.1.temp = alloca [8 x i8], align 4, !dbg !30
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc5_48.1.temp), !dbg !30
// CHECK:STDOUT:   call void @_CMakePixel.Main(ptr %.loc5_48.1.temp), !dbg !30
// CHECK:STDOUT:   %ReadPixel.call = call i32 @_CReadPixel.Main(ptr %.loc5_48.1.temp), !dbg !31
// CHECK:STDOUT:   ret i32 %ReadPixel.call, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CReadPixel.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakePixel.Main(ptr sret([8 x i8]))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CParametric.Main() #0 !dbg !33 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_49.1.temp = alloca [8 x i8], align 4, !dbg !36
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc6_49.1.temp), !dbg !36
// CHECK:STDOUT:   call void @_CMakeBox.Main(ptr %.loc6_49.1.temp), !dbg !36
// CHECK:STDOUT:   %ReadBox.call = call i32 @_CReadBox.Main(ptr %.loc6_49.1.temp), !dbg !37
// CHECK:STDOUT:   ret i32 %ReadBox.call, !dbg !38
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CReadBox.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakeBox.Main(ptr sret([8 x i8]))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!19}
// CHECK:STDOUT: !llvm.module.flags = !{!9, !10, !11, !12, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!17}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !10 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !11 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !12 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !13 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !14 = !{!"omnipotent char", !13, i64 0}
// CHECK:STDOUT: !15 = !{!"int", !14, i64 0}
// CHECK:STDOUT: !16 = !{!"__libc_errno", !15, i64 0}
// CHECK:STDOUT: !17 = !{!16, !15, i64 0}
// CHECK:STDOUT: !18 = !DIFile(filename: "use.carbon", directory: "")
// CHECK:STDOUT: !19 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !18, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !20 = !{!6}
// CHECK:STDOUT: !21 = !DISubroutineType(types: !20)
// CHECK:STDOUT: !27 = distinct !DISubprogram(name: "Fixed", linkageName: "_CFixed.Main", scope: null, file: !18, line: 5, type: !21, spFlags: DISPFlagDefinition, unit: !19)
// CHECK:STDOUT: !30 = !DILocation(line: 5, column: 38, scope: !27)
// CHECK:STDOUT: !31 = !DILocation(line: 5, column: 28, scope: !27)
// CHECK:STDOUT: !32 = !DILocation(line: 5, column: 21, scope: !27)
// CHECK:STDOUT: !33 = distinct !DISubprogram(name: "Parametric", linkageName: "_CParametric.Main", scope: null, file: !18, line: 6, type: !21, spFlags: DISPFlagDefinition, unit: !19)
// CHECK:STDOUT: !36 = !DILocation(line: 6, column: 41, scope: !33)
// CHECK:STDOUT: !37 = !DILocation(line: 6, column: 33, scope: !33)
// CHECK:STDOUT: !38 = !DILocation(line: 6, column: 26, scope: !33)
// CHECK:STDOUT:
