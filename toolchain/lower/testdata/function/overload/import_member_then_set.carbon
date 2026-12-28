// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/function/overload/import_member_then_set.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/function/overload/import_member_then_set.carbon

// An importing file reaches a member of an imported `overload fn` set both
// through the body of an imported generic and through the set's name, in
// either order. Each member keeps its `:overload<N>` symbol whichever is
// imported first.

// --- lib.carbon

library "[[@TEST_NAME]]";

overload fn P(unused x: i32) -> i32 { return 1; }
overload fn P(unused b: bool) -> i32 { return 2; }

fn Gen[T: Core.ImplicitAs(i32)](x: T) -> i32 { return P(x); }

// --- member_first.carbon

library "[[@TEST_NAME]]";

import library "lib";

fn UseGen() -> i32 { return Gen(7 as i16); }
fn UseSet() -> i32 { return P(true); }

// --- set_first.carbon

library "[[@TEST_NAME]]";

import library "lib";

fn UseSet() -> i32 { return P(true); }
fn UseGen() -> i32 { return Gen(7 as i16); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'lib.carbon'
// CHECK:STDOUT: source_filename = "lib.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CP:overload0.Main"(i32 %x) #0 !dbg !12 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CP:overload1.Main"(i1 %b) #0 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!6, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = distinct !DISubprogram(name: "P", linkageName: "_CP:overload0.Main", scope: null, file: !4, line: 4, type: !8, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !18)
// CHECK:STDOUT: !13 = !DILocalVariable(arg: 1, scope: !12, type: !6)
// CHECK:STDOUT: !17 = !DILocation(line: 4, column: 39, scope: !12)
// CHECK:STDOUT: !18 = !{!13}
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "P", linkageName: "_CP:overload1.Main", scope: null, file: !4, line: 5, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !25)
// CHECK:STDOUT: !20 = !DILocalVariable(arg: 1, scope: !19, type: !9)
// CHECK:STDOUT: !24 = !DILocation(line: 5, column: 40, scope: !19)
// CHECK:STDOUT: !25 = !{!20}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'member_first.carbon'
// CHECK:STDOUT: source_filename = "member_first.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseGen.Main() #0 !dbg !31 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Gen.call = call i32 @_CGen.Main.69a9db76bbaccf69(i16 7), !dbg !34
// CHECK:STDOUT:   ret i32 %Gen.call, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseSet.Main() #0 !dbg !38 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %P.call = call i32 @"_CP:overload1.Main"(i1 true), !dbg !41
// CHECK:STDOUT:   ret i32 %P.call, !dbg !42
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @"_CP:overload1.Main"(i1)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @"_CP:overload0.Main"(i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGen.Main.69a9db76bbaccf69(i16 %x) #0 !dbg !43 {
// CHECK:STDOUT:   %1 = call i32 @"_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.05b90fbb6dc7940d"(i16 %x), !dbg !48
// CHECK:STDOUT:   %2 = call i32 @"_CP:overload0.Main"(i32 %1), !dbg !49
// CHECK:STDOUT:   ret i32 %2, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.05b90fbb6dc7940d"(i16 %self) #0 !dbg !53 {
// CHECK:STDOUT:   %1 = call i16 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.cc6a1d911f1c2d3f"(i16 %self), !dbg !58
// CHECK:STDOUT:   %2 = sext i16 %1 to i32, !dbg !61
// CHECK:STDOUT:   ret i32 %2, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i16 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.cc6a1d911f1c2d3f"(i16 %self) #0 !dbg !64 {
// CHECK:STDOUT:   ret i16 %self, !dbg !70
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!27}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !26 = !DIFile(filename: "member_first.carbon", directory: "")
// CHECK:STDOUT: !27 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !26, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !28 = !DIBasicType(name: "int", size: 16, encoding: DW_ATE_signed)
// CHECK:STDOUT: !29 = !{!6}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !31 = distinct !DISubprogram(name: "UseGen", linkageName: "_CUseGen.Main", scope: null, file: !26, line: 6, type: !30, spFlags: DISPFlagDefinition, unit: !27)
// CHECK:STDOUT: !34 = !DILocation(line: 6, column: 29, scope: !31)
// CHECK:STDOUT: !35 = !{!6, !28}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = !DILocation(line: 6, column: 22, scope: !31)
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "UseSet", linkageName: "_CUseSet.Main", scope: null, file: !26, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !27)
// CHECK:STDOUT: !41 = !DILocation(line: 7, column: 29, scope: !38)
// CHECK:STDOUT: !42 = !DILocation(line: 7, column: 22, scope: !38)
// CHECK:STDOUT: !43 = distinct !DISubprogram(name: "Gen", linkageName: "_CGen.Main.69a9db76bbaccf69", scope: null, file: !4, line: 7, type: !36, spFlags: DISPFlagDefinition, unit: !27, retainedNodes: !51)
// CHECK:STDOUT: !44 = !DILocalVariable(arg: 1, scope: !43, type: !28)
// CHECK:STDOUT: !48 = !DILocation(line: 7, column: 57, scope: !43)
// CHECK:STDOUT: !49 = !DILocation(line: 7, column: 55, scope: !43)
// CHECK:STDOUT: !50 = !DILocation(line: 7, column: 48, scope: !43)
// CHECK:STDOUT: !51 = !{!44}
// CHECK:STDOUT: !52 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !53 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.05b90fbb6dc7940d", scope: null, file: !52, line: 64, type: !36, spFlags: DISPFlagDefinition, unit: !27, retainedNodes: !63)
// CHECK:STDOUT: !54 = !DILocalVariable(arg: 1, scope: !53, type: !28)
// CHECK:STDOUT: !58 = !DILocation(line: 66, column: 17, scope: !53)
// CHECK:STDOUT: !59 = !{!28, !28}
// CHECK:STDOUT: !60 = !DISubroutineType(types: !59)
// CHECK:STDOUT: !61 = !DILocation(line: 66, column: 12, scope: !53)
// CHECK:STDOUT: !62 = !DILocation(line: 66, column: 5, scope: !53)
// CHECK:STDOUT: !63 = !{!54}
// CHECK:STDOUT: !64 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.cc6a1d911f1c2d3f", scope: null, file: !52, line: 59, type: !60, spFlags: DISPFlagDefinition, unit: !27, retainedNodes: !71)
// CHECK:STDOUT: !65 = !DILocalVariable(arg: 1, scope: !64, type: !28)
// CHECK:STDOUT: !70 = !DILocation(line: 59, column: 28, scope: !64)
// CHECK:STDOUT: !71 = !{!65}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'set_first.carbon'
// CHECK:STDOUT: source_filename = "set_first.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseSet.Main() #0 !dbg !74 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %P.call = call i32 @"_CP:overload1.Main"(i1 true), !dbg !77
// CHECK:STDOUT:   ret i32 %P.call, !dbg !78
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @"_CP:overload1.Main"(i1)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @"_CP:overload0.Main"(i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseGen.Main() #0 !dbg !79 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Gen.call = call i32 @_CGen.Main.69a9db76bbaccf69(i16 7), !dbg !82
// CHECK:STDOUT:   ret i32 %Gen.call, !dbg !83
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGen.Main.69a9db76bbaccf69(i16 %x) #0 !dbg !84 {
// CHECK:STDOUT:   %1 = call i32 @"_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.05b90fbb6dc7940d"(i16 %x), !dbg !89
// CHECK:STDOUT:   %2 = call i32 @"_CP:overload0.Main"(i32 %1), !dbg !90
// CHECK:STDOUT:   ret i32 %2, !dbg !91
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.05b90fbb6dc7940d"(i16 %self) #0 !dbg !93 {
// CHECK:STDOUT:   %1 = call i16 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.cc6a1d911f1c2d3f"(i16 %self), !dbg !98
// CHECK:STDOUT:   %2 = sext i16 %1 to i32, !dbg !99
// CHECK:STDOUT:   ret i32 %2, !dbg !100
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i16 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.cc6a1d911f1c2d3f"(i16 %self) #0 !dbg !102 {
// CHECK:STDOUT:   ret i16 %self, !dbg !108
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!73}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !28 = !DIBasicType(name: "int", size: 16, encoding: DW_ATE_signed)
// CHECK:STDOUT: !29 = !{!6}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !35 = !{!6, !28}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !52 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !59 = !{!28, !28}
// CHECK:STDOUT: !60 = !DISubroutineType(types: !59)
// CHECK:STDOUT: !72 = !DIFile(filename: "set_first.carbon", directory: "")
// CHECK:STDOUT: !73 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !72, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "UseSet", linkageName: "_CUseSet.Main", scope: null, file: !72, line: 6, type: !30, spFlags: DISPFlagDefinition, unit: !73)
// CHECK:STDOUT: !77 = !DILocation(line: 6, column: 29, scope: !74)
// CHECK:STDOUT: !78 = !DILocation(line: 6, column: 22, scope: !74)
// CHECK:STDOUT: !79 = distinct !DISubprogram(name: "UseGen", linkageName: "_CUseGen.Main", scope: null, file: !72, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !73)
// CHECK:STDOUT: !82 = !DILocation(line: 7, column: 29, scope: !79)
// CHECK:STDOUT: !83 = !DILocation(line: 7, column: 22, scope: !79)
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "Gen", linkageName: "_CGen.Main.69a9db76bbaccf69", scope: null, file: !4, line: 7, type: !36, spFlags: DISPFlagDefinition, unit: !73, retainedNodes: !92)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 1, scope: !84, type: !28)
// CHECK:STDOUT: !89 = !DILocation(line: 7, column: 57, scope: !84)
// CHECK:STDOUT: !90 = !DILocation(line: 7, column: 55, scope: !84)
// CHECK:STDOUT: !91 = !DILocation(line: 7, column: 48, scope: !84)
// CHECK:STDOUT: !92 = !{!85}
// CHECK:STDOUT: !93 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.05b90fbb6dc7940d", scope: null, file: !52, line: 64, type: !36, spFlags: DISPFlagDefinition, unit: !73, retainedNodes: !101)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 1, scope: !93, type: !28)
// CHECK:STDOUT: !98 = !DILocation(line: 66, column: 17, scope: !93)
// CHECK:STDOUT: !99 = !DILocation(line: 66, column: 12, scope: !93)
// CHECK:STDOUT: !100 = !DILocation(line: 66, column: 5, scope: !93)
// CHECK:STDOUT: !101 = !{!94}
// CHECK:STDOUT: !102 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.cc6a1d911f1c2d3f", scope: null, file: !52, line: 59, type: !60, spFlags: DISPFlagDefinition, unit: !73, retainedNodes: !109)
// CHECK:STDOUT: !103 = !DILocalVariable(arg: 1, scope: !102, type: !28)
// CHECK:STDOUT: !108 = !DILocation(line: 59, column: 28, scope: !102)
// CHECK:STDOUT: !109 = !{!103}
// CHECK:STDOUT:
