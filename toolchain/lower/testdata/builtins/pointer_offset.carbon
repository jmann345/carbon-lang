// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/builtins/pointer_offset.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/builtins/pointer_offset.carbon

// Fork (SL-1, fork/slices/plan.md §4.A): `pointer.offset` lowers to
// `getelementptr inbounds <elem>, ptr %p, i64 %n`. The size of `<elem>` is the
// stride of an array, which includes the tail padding of a class.

fn Offset[T: type](p: T*, n: i64) -> T* = "pointer.offset";

fn F(p: i32*, n: i64) -> i32* {
  return Offset(p, n);
}

class Padded {
  var a: i64;
  var b: i32;
}

fn G(p: Padded*, n: i64) -> Padded* {
  return Offset(p, n);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'pointer_offset.carbon'
// CHECK:STDOUT: source_filename = "pointer_offset.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CF.Main(ptr %p, i64 %n) #0 !dbg !27 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Offset.call.ptr.offset = getelementptr inbounds [4 x i8], ptr %p, i64 %n, !dbg !36
// CHECK:STDOUT:   ret ptr %Offset.call.ptr.offset, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CG.Main(ptr %p, i64 %n) #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Offset.call.ptr.offset = getelementptr inbounds [16 x i8], ptr %p, i64 %n, !dbg !48
// CHECK:STDOUT:   ret ptr %Offset.call.ptr.offset, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "pointer_offset.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !24 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !25 = !{!24, !24, !22}
// CHECK:STDOUT: !26 = !DISubroutineType(types: !25)
// CHECK:STDOUT: !27 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !20, line: 19, type: !26, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !38)
// CHECK:STDOUT: !28 = !DILocalVariable(arg: 1, scope: !27, type: !24)
// CHECK:STDOUT: !29 = !DILocalVariable(arg: 2, scope: !27, type: !22)
// CHECK:STDOUT: !36 = !DILocation(line: 20, column: 10, scope: !27)
// CHECK:STDOUT: !37 = !DILocation(line: 20, column: 3, scope: !27)
// CHECK:STDOUT: !38 = !{!28, !29}
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main", scope: null, file: !20, line: 28, type: !26, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !50)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !24)
// CHECK:STDOUT: !41 = !DILocalVariable(arg: 2, scope: !39, type: !22)
// CHECK:STDOUT: !48 = !DILocation(line: 29, column: 10, scope: !39)
// CHECK:STDOUT: !49 = !DILocation(line: 29, column: 3, scope: !39)
// CHECK:STDOUT: !50 = !{!40, !41}
// CHECK:STDOUT:
