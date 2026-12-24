// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/array.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/array/mixed_constant_init.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/array/mixed_constant_init.carbon

// Fork (SL-2 round 4): an array initialized from a tuple literal that mixes a
// runtime element with constant ones. The `array_init` is not a constant (its
// first element is a call), so the `var`'s `Assign` copies nothing, and the
// constant elements' `in_place_init`s are skipped by `LowerInst` as constants:
// `HandleInst(ArrayInit)` now finishes them, as `EmitAggregateInitializer`
// does for struct, tuple and class inits. Predicted: a `call @_CF.Main` whose
// result is stored to `a[0]`, then `store i32 2` and `store i32 3` to the
// `array.index` of elements 1 and 2, then the load of `a[1]`. Before the fix,
// the two constant stores were absent and `a[1]` read uninitialized stack
// (the hosted conformance run 37378790657's `cpp_span_roundtrip_diff`
// mismatch). An all-constant initializer is unchanged: array_in_place.carbon
// and the all-runtime `(F(), F())` shape are unaffected.

fn F() -> i32;

fn G() -> i32 {
  var a: array(i32, 3) = (F(), 2, 3);
  return a[1];
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'mixed_constant_init.carbon'
// CHECK:STDOUT: source_filename = "mixed_constant_init.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CF.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CG.Main() #0 !dbg !27 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.var = alloca [3 x i32], align 4, !dbg !30
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %a.var), !dbg !30
// CHECK:STDOUT:   %F.call = call i32 @_CF.Main(), !dbg !31
// CHECK:STDOUT:   %.loc29_36.2.array.index = getelementptr inbounds i8, ptr %a.var, i64 0, !dbg !32
// CHECK:STDOUT:   store i32 %F.call, ptr %.loc29_36.2.array.index, align 4, !dbg !32
// CHECK:STDOUT:   %.loc29_36.5.array.index = getelementptr inbounds i8, ptr %a.var, i64 4, !dbg !32
// CHECK:STDOUT:   %.loc29_36.8.array.index = getelementptr inbounds i8, ptr %a.var, i64 8, !dbg !32
// CHECK:STDOUT:   store i32 2, ptr %.loc29_36.5.array.index, align 4, !dbg !32
// CHECK:STDOUT:   store i32 3, ptr %.loc29_36.8.array.index, align 4, !dbg !32
// CHECK:STDOUT:   %.loc30_13.1.array.index = getelementptr inbounds i8, ptr %a.var, i64 4, !dbg !34
// CHECK:STDOUT:   %.loc30_13.2 = load i32, ptr %.loc30_13.1.array.index, align 4, !dbg !34
// CHECK:STDOUT:   ret i32 %.loc30_13.2, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!24}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIFile(filename: "mixed_constant_init.carbon", directory: "")
// CHECK:STDOUT: !24 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !23, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !25 = !{!6}
// CHECK:STDOUT: !26 = !DISubroutineType(types: !25)
// CHECK:STDOUT: !27 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main", scope: null, file: !23, line: 28, type: !26, spFlags: DISPFlagDefinition, unit: !24)
// CHECK:STDOUT: !30 = !DILocation(line: 29, column: 3, scope: !27)
// CHECK:STDOUT: !31 = !DILocation(line: 29, column: 27, scope: !27)
// CHECK:STDOUT: !32 = !DILocation(line: 29, column: 26, scope: !27)
// CHECK:STDOUT: !34 = !DILocation(line: 30, column: 10, scope: !27)
// CHECK:STDOUT: !35 = !DILocation(line: 30, column: 3, scope: !27)
// CHECK:STDOUT:
