// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/let/aligned_binding.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/let/aligned_binding.carbon

// The value representation determines which type the binding stores.
// An integer and a one-element tuple store the wide value directly.
// The pair stores a pointer, even though the integer it refers to needs
// stronger alignment.

// --- wide_values.carbon

library "[[@TEST_NAME]]";

alias Wide = Core.Int(257);

fn Seed() -> Wide { return 17; }

let fixed: Wide = 23;
let scalar: Wide = Seed();
let single: (Wide,) = (Seed(),);
let pair: (Wide, i32) = (Seed(), 11);

fn ReadFixed() -> Wide { return fixed; }
fn ReadScalar() -> Wide { return scalar; }
fn ReadSingle() -> Wide { return single.0; }
fn ReadPair() -> Wide { return pair.0; }

// --- import_wide.carbon

library "[[@TEST_NAME]]";

import library "wide_values";

fn ReadImported() -> Wide { return scalar; }
fn ReadImportedSingle() -> Wide { return single.0; }
fn ReadImportedPair() -> Wide { return pair.0; }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'wide_values.carbon'
// CHECK:STDOUT: source_filename = "wide_values.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cfixed.Main = constant i257 23, align 32
// CHECK:STDOUT: @_Cscalar.Main = global i257 0, align 32
// CHECK:STDOUT: @_Csingle.Main = global <{ i257, [16 x i8] }> zeroinitializer, align 32
// CHECK:STDOUT: @_Cpair.Main = constant ptr @global_init.tuple.loc11
// CHECK:STDOUT: @global_init.tuple.loc11 = internal global <{ <{ i257, [16 x i8] }>, i32, [28 x i8] }> zeroinitializer, align 32
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i257 @_CSeed.Main() #0 !dbg !10 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i257 17, !dbg !13
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i257 @_CReadFixed.Main() #0 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %fixed.global_ref = load i264, ptr @_Cfixed.Main, align 32, !dbg !17
// CHECK:STDOUT:   %fixed.global_ref1 = trunc i264 %fixed.global_ref to i257, !dbg !17
// CHECK:STDOUT:   ret i257 %fixed.global_ref1, !dbg !18
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i257 @_CReadScalar.Main() #0 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %scalar.global_ref = load i264, ptr @_Cscalar.Main, align 32, !dbg !22
// CHECK:STDOUT:   %scalar.global_ref1 = trunc i264 %scalar.global_ref to i257, !dbg !22
// CHECK:STDOUT:   ret i257 %scalar.global_ref1, !dbg !23
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i257 @_CReadSingle.Main() #0 !dbg !24 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %single.global_ref = load <{ i257, [16 x i8] }>, ptr @_Csingle.Main, align 32, !dbg !27
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = extractvalue <{ i257, [16 x i8] }> %single.global_ref, 0, !dbg !27
// CHECK:STDOUT:   ret i257 %tuple.elem0.tuple.elem, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i257 @_CReadPair.Main() #0 !dbg !29 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %pair.global_ref = load ptr, ptr @_Cpair.Main, align 8, !dbg !32
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %pair.global_ref, i64 0, !dbg !32
// CHECK:STDOUT:   %tuple.elem0.tuple.elem.load = load i264, ptr %tuple.elem0.tuple.elem, align 32, !dbg !32
// CHECK:STDOUT:   %tuple.elem0 = trunc i264 %tuple.elem0.tuple.elem.load to i257, !dbg !32
// CHECK:STDOUT:   ret i257 %tuple.elem0, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !36 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Seed.call.loc9 = call i257 @_CSeed.Main(), !dbg !37
// CHECK:STDOUT:   %scalar = zext i257 %Seed.call.loc9 to i264, !dbg !38
// CHECK:STDOUT:   store i264 %scalar, ptr @_Cscalar.Main, align 32, !dbg !38
// CHECK:STDOUT:   %Seed.call.loc10 = call i257 @_CSeed.Main(), !dbg !39
// CHECK:STDOUT:   %tuple.loc10 = insertvalue <{ i257, [16 x i8] }> poison, i257 %Seed.call.loc10, 0, !dbg !40
// CHECK:STDOUT:   store <{ i257, [16 x i8] }> %tuple.loc10, ptr @_Csingle.Main, align 32, !dbg !41
// CHECK:STDOUT:   %Seed.call.loc11 = call i257 @_CSeed.Main(), !dbg !42
// CHECK:STDOUT:   %tuple.loc11 = zext i257 %Seed.call.loc11 to i264, !dbg !43
// CHECK:STDOUT:   store i264 %tuple.loc11, ptr @global_init.tuple.loc11, align 32, !dbg !43
// CHECK:STDOUT:   store i32 11, ptr getelementptr inbounds nuw (i8, ptr @global_init.tuple.loc11, i64 64), align 4, !dbg !43
// CHECK:STDOUT:   ret void, !dbg !45
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @global_init.tuple.loc11, { 1, 2, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "wide_values.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 257, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !{!6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = distinct !DISubprogram(name: "Seed", linkageName: "_CSeed.Main", scope: null, file: !4, line: 6, type: !9, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !13 = !DILocation(line: 6, column: 21, scope: !10)
// CHECK:STDOUT: !14 = distinct !DISubprogram(name: "ReadFixed", linkageName: "_CReadFixed.Main", scope: null, file: !4, line: 13, type: !9, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !17 = !DILocation(line: 13, column: 33, scope: !14)
// CHECK:STDOUT: !18 = !DILocation(line: 13, column: 26, scope: !14)
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "ReadScalar", linkageName: "_CReadScalar.Main", scope: null, file: !4, line: 14, type: !9, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !22 = !DILocation(line: 14, column: 34, scope: !19)
// CHECK:STDOUT: !23 = !DILocation(line: 14, column: 27, scope: !19)
// CHECK:STDOUT: !24 = distinct !DISubprogram(name: "ReadSingle", linkageName: "_CReadSingle.Main", scope: null, file: !4, line: 15, type: !9, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !27 = !DILocation(line: 15, column: 34, scope: !24)
// CHECK:STDOUT: !28 = !DILocation(line: 15, column: 27, scope: !24)
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "ReadPair", linkageName: "_CReadPair.Main", scope: null, file: !4, line: 16, type: !9, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !32 = !DILocation(line: 16, column: 32, scope: !29)
// CHECK:STDOUT: !33 = !DILocation(line: 16, column: 25, scope: !29)
// CHECK:STDOUT: !34 = !{null}
// CHECK:STDOUT: !35 = !DISubroutineType(types: !34)
// CHECK:STDOUT: !36 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !4, type: !35, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !37 = !DILocation(line: 9, column: 20, scope: !36)
// CHECK:STDOUT: !38 = !DILocation(line: 9, column: 5, scope: !36)
// CHECK:STDOUT: !39 = !DILocation(line: 10, column: 24, scope: !36)
// CHECK:STDOUT: !40 = !DILocation(line: 10, column: 23, scope: !36)
// CHECK:STDOUT: !41 = !DILocation(line: 10, column: 5, scope: !36)
// CHECK:STDOUT: !42 = !DILocation(line: 11, column: 26, scope: !36)
// CHECK:STDOUT: !43 = !DILocation(line: 11, column: 25, scope: !36)
// CHECK:STDOUT: !45 = !DILocation(line: 0, scope: !36)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'import_wide.carbon'
// CHECK:STDOUT: source_filename = "import_wide.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cscalar.Main = external global i257, align 32
// CHECK:STDOUT: @_Csingle.Main = external global <{ i257, [16 x i8] }>, align 32
// CHECK:STDOUT: @_Cpair.Main = external global ptr
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i257 @_CReadImported.Main() #0 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %scalar.global_ref = load i264, ptr @_Cscalar.Main, align 32, !dbg !51
// CHECK:STDOUT:   %scalar.global_ref1 = trunc i264 %scalar.global_ref to i257, !dbg !51
// CHECK:STDOUT:   ret i257 %scalar.global_ref1, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i257 @_CReadImportedSingle.Main() #0 !dbg !53 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %single.global_ref = load <{ i257, [16 x i8] }>, ptr @_Csingle.Main, align 32, !dbg !56
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = extractvalue <{ i257, [16 x i8] }> %single.global_ref, 0, !dbg !56
// CHECK:STDOUT:   ret i257 %tuple.elem0.tuple.elem, !dbg !57
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i257 @_CReadImportedPair.Main() #0 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %pair.global_ref = load ptr, ptr @_Cpair.Main, align 8, !dbg !61
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %pair.global_ref, i64 0, !dbg !61
// CHECK:STDOUT:   %tuple.elem0.tuple.elem.load = load i264, ptr %tuple.elem0.tuple.elem, align 32, !dbg !61
// CHECK:STDOUT:   %tuple.elem0 = trunc i264 %tuple.elem0.tuple.elem.load to i257, !dbg !61
// CHECK:STDOUT:   ret i257 %tuple.elem0, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i257 @_CSeed.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare i257 @_CReadFixed.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare i257 @_CReadScalar.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare i257 @_CReadSingle.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare i257 @_CReadPair.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!47}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 257, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !{!6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !46 = !DIFile(filename: "import_wide.carbon", directory: "")
// CHECK:STDOUT: !47 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !46, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "ReadImported", linkageName: "_CReadImported.Main", scope: null, file: !46, line: 6, type: !9, spFlags: DISPFlagDefinition, unit: !47)
// CHECK:STDOUT: !51 = !DILocation(line: 6, column: 36, scope: !48)
// CHECK:STDOUT: !52 = !DILocation(line: 6, column: 29, scope: !48)
// CHECK:STDOUT: !53 = distinct !DISubprogram(name: "ReadImportedSingle", linkageName: "_CReadImportedSingle.Main", scope: null, file: !46, line: 7, type: !9, spFlags: DISPFlagDefinition, unit: !47)
// CHECK:STDOUT: !56 = !DILocation(line: 7, column: 42, scope: !53)
// CHECK:STDOUT: !57 = !DILocation(line: 7, column: 35, scope: !53)
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "ReadImportedPair", linkageName: "_CReadImportedPair.Main", scope: null, file: !46, line: 8, type: !9, spFlags: DISPFlagDefinition, unit: !47)
// CHECK:STDOUT: !61 = !DILocation(line: 8, column: 40, scope: !58)
// CHECK:STDOUT: !62 = !DILocation(line: 8, column: 33, scope: !58)
// CHECK:STDOUT:
