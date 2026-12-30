// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/class/adapt_init_in_place.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/class/adapt_init_in_place.carbon

// An initializer of a class initializes a variable of a generic adapter of the
// class, `const` or not, in place, so the fields are initialized through the
// adapter's storage.

class C {
  var id: i32;
  var padding: i64;
}

class Adapter(T: type) {
  adapt T;
}

fn Make(n: i32) -> i32 {
  var a: Adapter(C) = ({.id = n, .padding = 0} as C) as Adapter(C);
  return (a as C).id;
}

fn MakeConst(n: i32) -> i32 {
  var a: const Adapter(C) = ({.id = n, .padding = 0} as C) as const Adapter(C);
  return (a as const C).id;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'adapt_init_in_place.carbon'
// CHECK:STDOUT: source_filename = "adapt_init_in_place.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CMake.Main(i32 %n) #0 !dbg !10 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.var = alloca { i32, i64 }, align 8, !dbg !15
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %a.var), !dbg !15
// CHECK:STDOUT:   %.loc27_46.1.id = getelementptr inbounds nuw i8, ptr %a.var, i64 0, !dbg !17
// CHECK:STDOUT:   store i32 %n, ptr %.loc27_46.1.id, align 4, !dbg !17
// CHECK:STDOUT:   %.loc27_46.5.padding = getelementptr inbounds nuw i8, ptr %a.var, i64 8, !dbg !17
// CHECK:STDOUT:   store i64 0, ptr %.loc27_46.5.padding, align 8, !dbg !17
// CHECK:STDOUT:   %.loc28_18.1.id = getelementptr inbounds nuw i8, ptr %a.var, i64 0, !dbg !21
// CHECK:STDOUT:   %.loc28_18.2 = load i32, ptr %.loc28_18.1.id, align 4, !dbg !21
// CHECK:STDOUT:   ret i32 %.loc28_18.2, !dbg !22
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CMakeConst.Main(i32 %n) #0 !dbg !24 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.var = alloca { i32, i64 }, align 8, !dbg !29
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %a.var), !dbg !29
// CHECK:STDOUT:   %.loc32_52.1.id = getelementptr inbounds nuw i8, ptr %a.var, i64 0, !dbg !31
// CHECK:STDOUT:   store i32 %n, ptr %.loc32_52.1.id, align 4, !dbg !31
// CHECK:STDOUT:   %.loc32_52.5.padding = getelementptr inbounds nuw i8, ptr %a.var, i64 8, !dbg !31
// CHECK:STDOUT:   store i64 0, ptr %.loc32_52.5.padding, align 8, !dbg !31
// CHECK:STDOUT:   %.loc33_24.id = getelementptr inbounds nuw i8, ptr %a.var, i64 0, !dbg !35
// CHECK:STDOUT:   %.loc33_27.3 = load i32, ptr %.loc33_24.id, align 4, !dbg !36
// CHECK:STDOUT:   ret i32 %.loc33_27.3, !dbg !36
// CHECK:STDOUT: }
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "adapt_init_in_place.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !{!6, !6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main", scope: null, file: !4, line: 26, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !23)
// CHECK:STDOUT: !11 = !DILocalVariable(arg: 1, scope: !10, type: !6)
// CHECK:STDOUT: !15 = !DILocation(line: 27, column: 3, scope: !10)
// CHECK:STDOUT: !17 = !DILocation(line: 27, column: 24, scope: !10)
// CHECK:STDOUT: !21 = !DILocation(line: 28, column: 10, scope: !10)
// CHECK:STDOUT: !22 = !DILocation(line: 28, column: 3, scope: !10)
// CHECK:STDOUT: !23 = !{!11}
// CHECK:STDOUT: !24 = distinct !DISubprogram(name: "MakeConst", linkageName: "_CMakeConst.Main", scope: null, file: !4, line: 31, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !37)
// CHECK:STDOUT: !25 = !DILocalVariable(arg: 1, scope: !24, type: !6)
// CHECK:STDOUT: !29 = !DILocation(line: 32, column: 3, scope: !24)
// CHECK:STDOUT: !31 = !DILocation(line: 32, column: 30, scope: !24)
// CHECK:STDOUT: !35 = !DILocation(line: 33, column: 10, scope: !24)
// CHECK:STDOUT: !36 = !DILocation(line: 33, column: 3, scope: !24)
// CHECK:STDOUT: !37 = !{!25}
// CHECK:STDOUT:
