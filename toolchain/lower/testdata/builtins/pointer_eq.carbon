// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/bool.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/builtins/pointer_eq.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/builtins/pointer_eq.carbon

fn Eq[T: type](a: T*, b: T*) -> bool = "pointer.eq";
fn Neq[T: type](a: T*, b: T*) -> bool = "pointer.neq";

class C {}

fn Same(a: C*, b: C*) -> bool {
  return Eq(a, b);
}

fn Different(a: C*, b: C*) -> bool {
  return Neq(a, b);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'pointer_eq.carbon'
// CHECK:STDOUT: source_filename = "pointer_eq.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CSame.Main(ptr %a, ptr %b) #0 !dbg !21 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Eq.call = icmp eq ptr %a, %b, !dbg !30
// CHECK:STDOUT:   ret i1 %Eq.call, !dbg !31
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CDifferent.Main(ptr %a, ptr %b) #0 !dbg !33 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Neq.call = icmp ne ptr %a, %b, !dbg !42
// CHECK:STDOUT:   ret i1 %Neq.call, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!17}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !16 = !DIFile(filename: "pointer_eq.carbon", directory: "")
// CHECK:STDOUT: !17 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !16, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !18 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !19 = !{!18, !18, !18}
// CHECK:STDOUT: !20 = !DISubroutineType(types: !19)
// CHECK:STDOUT: !21 = distinct !DISubprogram(name: "Same", linkageName: "_CSame.Main", scope: null, file: !16, line: 18, type: !20, spFlags: DISPFlagDefinition, unit: !17, retainedNodes: !32)
// CHECK:STDOUT: !22 = !DILocalVariable(arg: 1, scope: !21, type: !18)
// CHECK:STDOUT: !23 = !DILocalVariable(arg: 2, scope: !21, type: !18)
// CHECK:STDOUT: !30 = !DILocation(line: 19, column: 10, scope: !21)
// CHECK:STDOUT: !31 = !DILocation(line: 19, column: 3, scope: !21)
// CHECK:STDOUT: !32 = !{!22, !23}
// CHECK:STDOUT: !33 = distinct !DISubprogram(name: "Different", linkageName: "_CDifferent.Main", scope: null, file: !16, line: 22, type: !20, spFlags: DISPFlagDefinition, unit: !17, retainedNodes: !44)
// CHECK:STDOUT: !34 = !DILocalVariable(arg: 1, scope: !33, type: !18)
// CHECK:STDOUT: !35 = !DILocalVariable(arg: 2, scope: !33, type: !18)
// CHECK:STDOUT: !42 = !DILocation(line: 23, column: 10, scope: !33)
// CHECK:STDOUT: !43 = !DILocation(line: 23, column: 3, scope: !33)
// CHECK:STDOUT: !44 = !{!34, !35}
// CHECK:STDOUT:
