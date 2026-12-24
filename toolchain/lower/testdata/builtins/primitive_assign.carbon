// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/builtins/primitive_assign.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/builtins/primitive_assign.carbon

// A call of the builtin is expanded in place: each `Test` function below is
// one `store` to `%a`, with no call. A `bool` is widened to `i8` for the store.

fn AssignInt(ref a: i32, b: i32) = "primitive_assign";
fn TestAssignInt(ref a: i32, b: i32) { AssignInt(ref a, b); }

fn AssignBool(ref a: bool, b: bool) = "primitive_assign";
fn TestAssignBool(ref a: bool, b: bool) { AssignBool(ref a, b); }

fn AssignPointer(ref a: i32*, b: i32*) = "primitive_assign";
fn TestAssignPointer(ref a: i32*, b: i32*) { AssignPointer(ref a, b); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'primitive_assign.carbon'
// CHECK:STDOUT: source_filename = "primitive_assign.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CTestAssignInt.Main(ptr %a, i32 %b) #0 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 %b, ptr %a, align 4, !dbg !50
// CHECK:STDOUT:   ret void, !dbg !51
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CTestAssignBool.Main(ptr %a, i1 %b) #0 !dbg !53 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %AssignBool.call = zext i1 %b to i8, !dbg !61
// CHECK:STDOUT:   store i8 %AssignBool.call, ptr %a, align 1, !dbg !61
// CHECK:STDOUT:   ret void, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CTestAssignPointer.Main(ptr %a, ptr %b) #0 !dbg !64 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store ptr %b, ptr %a, align 8, !dbg !72
// CHECK:STDOUT:   ret void, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!36}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !35 = !DIFile(filename: "primitive_assign.carbon", directory: "")
// CHECK:STDOUT: !36 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !35, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !37 = !{null, !6, !6}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !39 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !40 = !{null, !39, !39}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "TestAssignInt", linkageName: "_CTestAssignInt.Main", scope: null, file: !35, line: 17, type: !38, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !52)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 1, scope: !42, type: !6)
// CHECK:STDOUT: !44 = !DILocalVariable(arg: 2, scope: !42, type: !6)
// CHECK:STDOUT: !50 = !DILocation(line: 17, column: 40, scope: !42)
// CHECK:STDOUT: !51 = !DILocation(line: 17, column: 1, scope: !42)
// CHECK:STDOUT: !52 = !{!43, !44}
// CHECK:STDOUT: !53 = distinct !DISubprogram(name: "TestAssignBool", linkageName: "_CTestAssignBool.Main", scope: null, file: !35, line: 20, type: !41, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !63)
// CHECK:STDOUT: !54 = !DILocalVariable(arg: 1, scope: !53, type: !39)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 2, scope: !53, type: !39)
// CHECK:STDOUT: !61 = !DILocation(line: 20, column: 43, scope: !53)
// CHECK:STDOUT: !62 = !DILocation(line: 20, column: 1, scope: !53)
// CHECK:STDOUT: !63 = !{!54, !55}
// CHECK:STDOUT: !64 = distinct !DISubprogram(name: "TestAssignPointer", linkageName: "_CTestAssignPointer.Main", scope: null, file: !35, line: 23, type: !41, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !74)
// CHECK:STDOUT: !65 = !DILocalVariable(arg: 1, scope: !64, type: !39)
// CHECK:STDOUT: !66 = !DILocalVariable(arg: 2, scope: !64, type: !39)
// CHECK:STDOUT: !72 = !DILocation(line: 23, column: 46, scope: !64)
// CHECK:STDOUT: !73 = !DILocation(line: 23, column: 1, scope: !64)
// CHECK:STDOUT: !74 = !{!65, !66}
// CHECK:STDOUT:
