// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-w64-windows-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/let/global_dllimport.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/let/global_dllimport.carbon

import Cpp inline '''c++
struct Block {
  int first;
  int rest[7];
};
extern __declspec(dllimport) Block block;
''';

// The address of a variable of a DLL is known only when the program runs, so
// `__global_init` stores it.
let b: Cpp.Block = Cpp.block;

fn ReadB() -> i32 { return b.first; }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'global_dllimport.carbon'
// CHECK:STDOUT: source_filename = "global_dllimport.carbon"
// CHECK:STDOUT: target datalayout = "e-m:w-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-w64-windows-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.Block = type { i32, [7 x i32] }
// CHECK:STDOUT:
// CHECK:STDOUT: @block = external dllimport global %struct.Block, align 4
// CHECK:STDOUT: @_Cb.Main = global ptr null
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadB.Main() #0 !dbg !11 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.global_ref = load ptr, ptr @_Cb.Main, align 8, !dbg !14
// CHECK:STDOUT:   %.loc26_29.1.first = getelementptr inbounds nuw i8, ptr %b.global_ref, i64 0, !dbg !14
// CHECK:STDOUT:   %.loc26_29.2 = load i32, ptr %.loc26_29.1.first, align 4, !dbg !14
// CHECK:STDOUT:   ret i32 %.loc26_29.2, !dbg !15
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !18 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store ptr @block, ptr @_Cb.Main, align 8, !dbg !20
// CHECK:STDOUT:   ret void, !dbg !21
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1, !7}
// CHECK:STDOUT: !llvm.module.flags = !{!5, !22, !23, !24, !25, !26, !4}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!31}
// CHECK:STDOUT:
// CHECK:STDOUT: !0 = !DIFile(filename: "<carbon Cpp imports>", directory: "")
// CHECK:STDOUT: !1 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus_14, file: !0, isOptimized: true, runtimeVersion: 0, emissionKind: NoDebug, splitDebugInlining: false, nameTableKind: None)
// CHECK:STDOUT: !4 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !5 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIFile(filename: "global_dllimport.carbon", directory: "")
// CHECK:STDOUT: !7 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !6, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !8 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !{!8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = distinct !DISubprogram(name: "ReadB", linkageName: "_CReadB.Main", scope: null, file: !6, line: 26, type: !10, spFlags: DISPFlagDefinition, unit: !7)
// CHECK:STDOUT: !14 = !DILocation(line: 26, column: 28, scope: !11)
// CHECK:STDOUT: !15 = !DILocation(line: 26, column: 21, scope: !11)
// CHECK:STDOUT: !16 = !{null}
// CHECK:STDOUT: !17 = !DISubroutineType(types: !16)
// CHECK:STDOUT: !18 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !6, type: !17, spFlags: DISPFlagDefinition, unit: !7)
// CHECK:STDOUT: !20 = !DILocation(line: 24, column: 5, scope: !18)
// CHECK:STDOUT: !21 = !DILocation(line: 0, scope: !18)
// CHECK:STDOUT: !22 = !{i32 1, !"exception-model", !"wineh"}
// CHECK:STDOUT: !23 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !24 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !25 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !26 = !{i32 1, !"MaxTLSAlign", i32 65536}
// CHECK:STDOUT: !27 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !28 = !{!"omnipotent char", !27, i64 0}
// CHECK:STDOUT: !29 = !{!"int", !28, i64 0}
// CHECK:STDOUT: !30 = !{!"__libc_errno", !29, i64 0}
// CHECK:STDOUT: !31 = !{!30, !29, i64 0}
// CHECK:STDOUT:
