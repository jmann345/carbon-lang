// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/impl/nested_interface_arg.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/impl/nested_interface_arg.carbon

// --- lib.carbon

library "[[@TEST_NAME]]";

// Interfaces and named constraints of the same name in different classes give
// impls of the same interface different names.
class Left { interface I {} constraint N {} }
class Right { interface I {} constraint N {} }

class Wrap(T: type) {}
interface HasId { fn Id() -> i32; }

impl Wrap(Left.I) as HasId { fn Id() -> i32 { return 1; } }
impl Wrap(Right.I) as HasId { fn Id() -> i32 { return 2; } }
impl Wrap(Left.N) as HasId { fn Id() -> i32 { return 3; } }
impl Wrap(Right.N) as HasId { fn Id() -> i32 { return 4; } }

// --- use.carbon

library "[[@TEST_NAME]]";

import library "lib";

// The importing file names the same functions as the defining file.
fn UseLeft() -> i32 { return Wrap(Left.I).(HasId.Id)(); }
fn UseRight() -> i32 { return Wrap(Right.I).(HasId.Id)(); }
fn UseConstraint() -> i32 { return Wrap(Left.N).(HasId.Id)(); }

// --- generic_class.carbon

library "[[@TEST_NAME]]";

class A(T: type) { interface I {} }
class B(T: type) { interface I {} }

class Wrap(T: type) {}
interface HasId { fn Id() -> i32; }

impl Wrap(A(i32).I) as HasId { fn Id() -> i32 { return 5; } }
impl Wrap(B(i32).I) as HasId { fn Id() -> i32 { return 6; } }

// --- function_in_class.carbon

library "[[@TEST_NAME]]";

// Functions of the same name in different classes give a template two
// specializations.
class Left { fn F() -> i32 { return 1; } }
class Right { fn F() -> i32 { return 2; } }

fn Call[template T: type](f: T) -> i32 { return f(); }

fn Use() -> i32 {
  Call(Left.F);
  return Call(Right.F);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'lib.carbon'
// CHECK:STDOUT: source_filename = "lib.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CId.Wrap.51af6fd5cf774f2f.Main:HasId.Main"() #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CId.Wrap.bbcd945804eb615c.Main:HasId.Main"() #0 !dbg !29 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CId.Wrap.8ae73d3ec0e8ded0.Main:HasId.Main"() #0 !dbg !33 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 3, !dbg !36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CId.Wrap.512263d9ee184a8c.Main:HasId.Main"() #0 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 4, !dbg !40
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !{!22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "Id", linkageName: "_CId.Wrap.51af6fd5cf774f2f.Main:HasId.Main", scope: null, file: !20, line: 12, type: !24, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !28 = !DILocation(line: 12, column: 47, scope: !25)
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "Id", linkageName: "_CId.Wrap.bbcd945804eb615c.Main:HasId.Main", scope: null, file: !20, line: 13, type: !24, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !32 = !DILocation(line: 13, column: 48, scope: !29)
// CHECK:STDOUT: !33 = distinct !DISubprogram(name: "Id", linkageName: "_CId.Wrap.8ae73d3ec0e8ded0.Main:HasId.Main", scope: null, file: !20, line: 14, type: !24, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !36 = !DILocation(line: 14, column: 47, scope: !33)
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "Id", linkageName: "_CId.Wrap.512263d9ee184a8c.Main:HasId.Main", scope: null, file: !20, line: 15, type: !24, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !40 = !DILocation(line: 15, column: 48, scope: !37)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use.carbon'
// CHECK:STDOUT: source_filename = "use.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseLeft.Main() #0 !dbg !43 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Wrap.as.HasId.impl.Id.call = call i32 @"_CId.Wrap.51af6fd5cf774f2f.Main:HasId.Main"(), !dbg !46
// CHECK:STDOUT:   ret i32 %Wrap.as.HasId.impl.Id.call, !dbg !47
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @"_CId.Wrap.51af6fd5cf774f2f.Main:HasId.Main"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseRight.Main() #0 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Wrap.as.HasId.impl.Id.call = call i32 @"_CId.Wrap.bbcd945804eb615c.Main:HasId.Main"(), !dbg !51
// CHECK:STDOUT:   ret i32 %Wrap.as.HasId.impl.Id.call, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @"_CId.Wrap.bbcd945804eb615c.Main:HasId.Main"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseConstraint.Main() #0 !dbg !53 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Wrap.as.HasId.impl.Id.call = call i32 @"_CId.Wrap.8ae73d3ec0e8ded0.Main:HasId.Main"(), !dbg !56
// CHECK:STDOUT:   ret i32 %Wrap.as.HasId.impl.Id.call, !dbg !57
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @"_CId.Wrap.8ae73d3ec0e8ded0.Main:HasId.Main"()
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!42}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !{!22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !41 = !DIFile(filename: "use.carbon", directory: "")
// CHECK:STDOUT: !42 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !41, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !43 = distinct !DISubprogram(name: "UseLeft", linkageName: "_CUseLeft.Main", scope: null, file: !41, line: 7, type: !24, spFlags: DISPFlagDefinition, unit: !42)
// CHECK:STDOUT: !46 = !DILocation(line: 7, column: 30, scope: !43)
// CHECK:STDOUT: !47 = !DILocation(line: 7, column: 23, scope: !43)
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "UseRight", linkageName: "_CUseRight.Main", scope: null, file: !41, line: 8, type: !24, spFlags: DISPFlagDefinition, unit: !42)
// CHECK:STDOUT: !51 = !DILocation(line: 8, column: 31, scope: !48)
// CHECK:STDOUT: !52 = !DILocation(line: 8, column: 24, scope: !48)
// CHECK:STDOUT: !53 = distinct !DISubprogram(name: "UseConstraint", linkageName: "_CUseConstraint.Main", scope: null, file: !41, line: 9, type: !24, spFlags: DISPFlagDefinition, unit: !42)
// CHECK:STDOUT: !56 = !DILocation(line: 9, column: 36, scope: !53)
// CHECK:STDOUT: !57 = !DILocation(line: 9, column: 29, scope: !53)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic_class.carbon'
// CHECK:STDOUT: source_filename = "generic_class.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CId.Wrap.815d1fc9bc9a8362.Main:HasId.Main"() #0 !dbg !60 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 5, !dbg !63
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CId.Wrap.8a4a5059b17dccd1.Main:HasId.Main"() #0 !dbg !64 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 6, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!59}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !{!22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !58 = !DIFile(filename: "generic_class.carbon", directory: "")
// CHECK:STDOUT: !59 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !58, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "Id", linkageName: "_CId.Wrap.815d1fc9bc9a8362.Main:HasId.Main", scope: null, file: !58, line: 10, type: !24, spFlags: DISPFlagDefinition, unit: !59)
// CHECK:STDOUT: !63 = !DILocation(line: 10, column: 49, scope: !60)
// CHECK:STDOUT: !64 = distinct !DISubprogram(name: "Id", linkageName: "_CId.Wrap.8a4a5059b17dccd1.Main:HasId.Main", scope: null, file: !58, line: 11, type: !24, spFlags: DISPFlagDefinition, unit: !59)
// CHECK:STDOUT: !67 = !DILocation(line: 11, column: 49, scope: !64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'function_in_class.carbon'
// CHECK:STDOUT: source_filename = "function_in_class.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CF.Left.Main() #0 !dbg !70 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CF.Right.Main() #0 !dbg !74 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !77
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !78 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Call.call.loc12 = call i32 @_CCall.Main.f06c966148a0780c(), !dbg !81
// CHECK:STDOUT:   %Call.call.loc13 = call i32 @_CCall.Main.65e945cbebe9637d(), !dbg !82
// CHECK:STDOUT:   ret i32 %Call.call.loc13, !dbg !83
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CCall.Main.f06c966148a0780c() #0 !dbg !84 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Left.F.call = call i32 @_CF.Left.Main(), !dbg !88
// CHECK:STDOUT:   ret i32 %Left.F.call, !dbg !89
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CCall.Main.65e945cbebe9637d() #0 !dbg !90 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Right.F.call = call i32 @_CF.Right.Main(), !dbg !94
// CHECK:STDOUT:   ret i32 %Right.F.call, !dbg !95
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!69}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !{!22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !68 = !DIFile(filename: "function_in_class.carbon", directory: "")
// CHECK:STDOUT: !69 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !68, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "F", linkageName: "_CF.Left.Main", scope: null, file: !68, line: 6, type: !24, spFlags: DISPFlagDefinition, unit: !69)
// CHECK:STDOUT: !73 = !DILocation(line: 6, column: 30, scope: !70)
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "F", linkageName: "_CF.Right.Main", scope: null, file: !68, line: 7, type: !24, spFlags: DISPFlagDefinition, unit: !69)
// CHECK:STDOUT: !77 = !DILocation(line: 7, column: 31, scope: !74)
// CHECK:STDOUT: !78 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !68, line: 11, type: !24, spFlags: DISPFlagDefinition, unit: !69)
// CHECK:STDOUT: !81 = !DILocation(line: 12, column: 3, scope: !78)
// CHECK:STDOUT: !82 = !DILocation(line: 13, column: 10, scope: !78)
// CHECK:STDOUT: !83 = !DILocation(line: 13, column: 3, scope: !78)
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main.f06c966148a0780c", scope: null, file: !68, line: 9, type: !24, spFlags: DISPFlagDefinition, unit: !69)
// CHECK:STDOUT: !88 = !DILocation(line: 9, column: 49, scope: !84)
// CHECK:STDOUT: !89 = !DILocation(line: 9, column: 42, scope: !84)
// CHECK:STDOUT: !90 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main.65e945cbebe9637d", scope: null, file: !68, line: 9, type: !24, spFlags: DISPFlagDefinition, unit: !69)
// CHECK:STDOUT: !94 = !DILocation(line: 9, column: 49, scope: !90)
// CHECK:STDOUT: !95 = !DILocation(line: 9, column: 42, scope: !90)
// CHECK:STDOUT:
