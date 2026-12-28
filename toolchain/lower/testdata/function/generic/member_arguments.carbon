// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/none.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/function/generic/member_arguments.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/function/generic/member_arguments.carbon

// Members of two classes that have the same name are different generic
// arguments, so each call here needs a specific of its own.

class A {
  class Inner {
    fn G() {}
  }
  fn F() {}
}

class B {
  class Inner {
    fn G() {}
  }
  fn F() {}
}

fn CallG(template T: type) { T.G(); }
fn Call[template T: type](f: T) { f(); }

fn Run() {
  CallG(A.Inner);
  CallG(B.Inner);
  Call(A.F);
  Call(B.F);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'member_arguments.carbon'
// CHECK:STDOUT: source_filename = "member_arguments.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CG.Inner.A.Main() #0 !dbg !11 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CF.A.Main() #0 !dbg !13 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !14
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CG.Inner.B.Main() #0 !dbg !15 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !16
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CF.B.Main() #0 !dbg !17 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !18
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CCallG.Main.c3a34e245a6c8586(), !dbg !20
// CHECK:STDOUT:   call void @_CCallG.Main.f7774e1662e946cc(), !dbg !21
// CHECK:STDOUT:   call void @_CCall.Main.a539427f4633286e(), !dbg !22
// CHECK:STDOUT:   call void @_CCall.Main.5502269ff90c4ffe(), !dbg !23
// CHECK:STDOUT:   ret i32 0, !dbg !24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCallG.Main.c3a34e245a6c8586() #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CG.Inner.A.Main(), !dbg !26
// CHECK:STDOUT:   ret void, !dbg !27
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCallG.Main.f7774e1662e946cc() #0 !dbg !28 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CG.Inner.B.Main(), !dbg !29
// CHECK:STDOUT:   ret void, !dbg !30
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCall.Main.a539427f4633286e() #0 !dbg !31 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.A.Main(), !dbg !33
// CHECK:STDOUT:   ret void, !dbg !34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCall.Main.5502269ff90c4ffe() #0 !dbg !35 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.B.Main(), !dbg !37
// CHECK:STDOUT:   ret void, !dbg !38
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "member_arguments.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !{null}
// CHECK:STDOUT: !7 = !DISubroutineType(types: !6)
// CHECK:STDOUT: !8 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !{!8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = distinct !DISubprogram(name: "G", linkageName: "_CG.Inner.A.Main", scope: null, file: !4, line: 18, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !12 = !DILocation(line: 18, column: 5, scope: !11)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "F", linkageName: "_CF.A.Main", scope: null, file: !4, line: 20, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !14 = !DILocation(line: 20, column: 3, scope: !13)
// CHECK:STDOUT: !15 = distinct !DISubprogram(name: "G", linkageName: "_CG.Inner.B.Main", scope: null, file: !4, line: 25, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !16 = !DILocation(line: 25, column: 5, scope: !15)
// CHECK:STDOUT: !17 = distinct !DISubprogram(name: "F", linkageName: "_CF.B.Main", scope: null, file: !4, line: 27, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !18 = !DILocation(line: 27, column: 3, scope: !17)
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !4, line: 33, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !20 = !DILocation(line: 34, column: 3, scope: !19)
// CHECK:STDOUT: !21 = !DILocation(line: 35, column: 3, scope: !19)
// CHECK:STDOUT: !22 = !DILocation(line: 36, column: 3, scope: !19)
// CHECK:STDOUT: !23 = !DILocation(line: 37, column: 3, scope: !19)
// CHECK:STDOUT: !24 = !DILocation(line: 33, column: 1, scope: !19)
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "CallG", linkageName: "_CCallG.Main.c3a34e245a6c8586", scope: null, file: !4, line: 30, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !26 = !DILocation(line: 30, column: 30, scope: !25)
// CHECK:STDOUT: !27 = !DILocation(line: 30, column: 1, scope: !25)
// CHECK:STDOUT: !28 = distinct !DISubprogram(name: "CallG", linkageName: "_CCallG.Main.f7774e1662e946cc", scope: null, file: !4, line: 30, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !29 = !DILocation(line: 30, column: 30, scope: !28)
// CHECK:STDOUT: !30 = !DILocation(line: 30, column: 1, scope: !28)
// CHECK:STDOUT: !31 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main.a539427f4633286e", scope: null, file: !4, line: 31, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !33 = !DILocation(line: 31, column: 35, scope: !31)
// CHECK:STDOUT: !34 = !DILocation(line: 31, column: 1, scope: !31)
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main.5502269ff90c4ffe", scope: null, file: !4, line: 31, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !37 = !DILocation(line: 31, column: 35, scope: !35)
// CHECK:STDOUT: !38 = !DILocation(line: 31, column: 1, scope: !35)
// CHECK:STDOUT:
