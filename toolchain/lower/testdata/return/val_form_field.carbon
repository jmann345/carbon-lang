// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/return/val_form_field.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/return/val_form_field.carbon

// A function with `-> val` returns a pointer to the object for a class whose
// value is a pointer. A field of the result is read through that pointer.

class C {
  var a: i32;
  var b: i64;
}

base class B { var x: i32; }
class D {
  extend base: B;
  var y: i32;
}

fn F(p: C*) -> val C { return *p; }
fn G(p: D*) -> val D { return *p; }

fn FieldB(p: C*) -> i64 { return F(p).b; }
fn BaseField(p: D*) -> i32 { return G(p).x; }
fn Deduced(p: C*) -> val auto { return *p; }
fn DeducedField(p: C*) -> i32 { return Deduced(p).a; }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'val_form_field.carbon'
// CHECK:STDOUT: source_filename = "val_form_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CF.Main(ptr %p) #0 !dbg !31 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret ptr %p, !dbg !38
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CG.Main(ptr %p) #0 !dbg !40 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret ptr %p, !dbg !47
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CFieldB.Main(ptr %p) #0 !dbg !49 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %F.call = call ptr @_CF.Main(ptr %p), !dbg !55
// CHECK:STDOUT:   %.loc30_38.1.b = getelementptr inbounds nuw i8, ptr %F.call, i64 8, !dbg !55
// CHECK:STDOUT:   %.loc30_38.2 = load i64, ptr %.loc30_38.1.b, align 8, !dbg !55
// CHECK:STDOUT:   ret i64 %.loc30_38.2, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CBaseField.Main(ptr %p) #0 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call ptr @_CG.Main(ptr %p), !dbg !64
// CHECK:STDOUT:   %.loc31_41.1.base = getelementptr inbounds nuw i8, ptr %G.call, i64 0, !dbg !64
// CHECK:STDOUT:   %.loc31_41.3.x = getelementptr inbounds nuw i8, ptr %.loc31_41.1.base, i64 0, !dbg !64
// CHECK:STDOUT:   %.loc31_41.4 = load i32, ptr %.loc31_41.3.x, align 4, !dbg !64
// CHECK:STDOUT:   ret i32 %.loc31_41.4, !dbg !65
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CDeduced.Main(ptr %p) #0 !dbg !67 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret ptr %p, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CDeducedField.Main(ptr %p) #0 !dbg !74 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Deduced.call = call ptr @_CDeduced.Main(ptr %p), !dbg !80
// CHECK:STDOUT:   %.loc33_50.1.a = getelementptr inbounds nuw i8, ptr %Deduced.call, i64 0, !dbg !80
// CHECK:STDOUT:   %.loc33_50.2 = load i32, ptr %.loc33_50.1.a, align 4, !dbg !80
// CHECK:STDOUT:   ret i32 %.loc33_50.2, !dbg !81
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "val_form_field.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !24 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !25 = !{!24, !24}
// CHECK:STDOUT: !26 = !DISubroutineType(types: !25)
// CHECK:STDOUT: !27 = !{!23, !24}
// CHECK:STDOUT: !28 = !DISubroutineType(types: !27)
// CHECK:STDOUT: !29 = !{!22, !24}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !31 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !20, line: 27, type: !26, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !39)
// CHECK:STDOUT: !32 = !DILocalVariable(arg: 1, scope: !31, type: !24)
// CHECK:STDOUT: !38 = !DILocation(line: 27, column: 24, scope: !31)
// CHECK:STDOUT: !39 = !{!32}
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main", scope: null, file: !20, line: 28, type: !26, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !48)
// CHECK:STDOUT: !41 = !DILocalVariable(arg: 1, scope: !40, type: !24)
// CHECK:STDOUT: !47 = !DILocation(line: 28, column: 24, scope: !40)
// CHECK:STDOUT: !48 = !{!41}
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "FieldB", linkageName: "_CFieldB.Main", scope: null, file: !20, line: 30, type: !28, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !57)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 1, scope: !49, type: !24)
// CHECK:STDOUT: !55 = !DILocation(line: 30, column: 34, scope: !49)
// CHECK:STDOUT: !56 = !DILocation(line: 30, column: 27, scope: !49)
// CHECK:STDOUT: !57 = !{!50}
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "BaseField", linkageName: "_CBaseField.Main", scope: null, file: !20, line: 31, type: !30, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !66)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !24)
// CHECK:STDOUT: !64 = !DILocation(line: 31, column: 37, scope: !58)
// CHECK:STDOUT: !65 = !DILocation(line: 31, column: 30, scope: !58)
// CHECK:STDOUT: !66 = !{!59}
// CHECK:STDOUT: !67 = distinct !DISubprogram(name: "Deduced", linkageName: "_CDeduced.Main", scope: null, file: !20, line: 32, type: !26, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !73)
// CHECK:STDOUT: !68 = !DILocalVariable(arg: 1, scope: !67, type: !24)
// CHECK:STDOUT: !72 = !DILocation(line: 32, column: 33, scope: !67)
// CHECK:STDOUT: !73 = !{!68}
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "DeducedField", linkageName: "_CDeducedField.Main", scope: null, file: !20, line: 33, type: !30, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !82)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !24)
// CHECK:STDOUT: !80 = !DILocation(line: 33, column: 40, scope: !74)
// CHECK:STDOUT: !81 = !DILocation(line: 33, column: 33, scope: !74)
// CHECK:STDOUT: !82 = !{!75}
// CHECK:STDOUT:
