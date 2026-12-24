// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/let/global_runtime_symbols.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/let/global_runtime_symbols.carbon

// Symbol-identity falsifier for promoted file-scope runtime `let` bindings
// (W-069 risk R-1, the F8c `.N`-rename lesson): one defining file whose
// global is reached repeatedly (definition pass plus two same-file uses), two
// importing files, and a private-to-library binding taking the fingerprint
// suffix. Any `.N`-suffixed `_C...` symbol in the regenerated golden means a
// get-before-create miss silently split the initializing store from the
// loads — the same failure mode as the `_Ctotal.Main.2` incident this file
// is named after.

// --- def.carbon

library "[[@TEST_NAME]]";

fn Seed() -> i32 { return 7; }

let total: i32 = Seed();

// Two same-file readers: both loads and the ctor store must name one
// `_Ctotal.Main` global.
fn First() -> i32 { return total; }

fn Second() -> i32 { return total; }

// --- import_one.carbon

library "[[@TEST_NAME]]";

import library "def";

fn ImportedOnceA() -> i32 { return total; }

fn ImportedOnceB() -> i32 { return total; }

// --- import_two.carbon

library "[[@TEST_NAME]]";

import library "def";

fn ImportedTwice() -> i32 { return total; }

// --- private.carbon

library "[[@TEST_NAME]]";

fn PrivateSeed() -> i32 { return 9; }

// Private to this library: the mangled name takes the fingerprint suffix,
// exactly as `Mangler::MangleGlobalVariable` fingerprints private `var`s.
private let hidden: i32 = PrivateSeed();

fn UseHidden() -> i32 { return hidden; }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'def.carbon'
// CHECK:STDOUT: source_filename = "def.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Ctotal.Main = global i32 0
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSeed.Main() #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 7, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CFirst.Main() #0 !dbg !29 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.global_ref = load i32, ptr @_Ctotal.Main, align 4, !dbg !32
// CHECK:STDOUT:   ret i32 %total.global_ref, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSecond.Main() #0 !dbg !34 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.global_ref = load i32, ptr @_Ctotal.Main, align 4, !dbg !37
// CHECK:STDOUT:   ret i32 %total.global_ref, !dbg !38
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Seed.call = call i32 @_CSeed.Main(), !dbg !42
// CHECK:STDOUT:   store i32 %Seed.call, ptr @_Ctotal.Main, align 4, !dbg !43
// CHECK:STDOUT:   ret void, !dbg !44
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "def.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !{!22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "Seed", linkageName: "_CSeed.Main", scope: null, file: !20, line: 4, type: !24, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !28 = !DILocation(line: 4, column: 20, scope: !25)
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "First", linkageName: "_CFirst.Main", scope: null, file: !20, line: 10, type: !24, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !32 = !DILocation(line: 10, column: 28, scope: !29)
// CHECK:STDOUT: !33 = !DILocation(line: 10, column: 21, scope: !29)
// CHECK:STDOUT: !34 = distinct !DISubprogram(name: "Second", linkageName: "_CSecond.Main", scope: null, file: !20, line: 12, type: !24, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !37 = !DILocation(line: 12, column: 29, scope: !34)
// CHECK:STDOUT: !38 = !DILocation(line: 12, column: 22, scope: !34)
// CHECK:STDOUT: !39 = !{null}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !20, type: !40, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !42 = !DILocation(line: 6, column: 18, scope: !41)
// CHECK:STDOUT: !43 = !DILocation(line: 6, column: 5, scope: !41)
// CHECK:STDOUT: !44 = !DILocation(line: 0, scope: !41)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'import_one.carbon'
// CHECK:STDOUT: source_filename = "import_one.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Ctotal.Main = external global i32
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CImportedOnceA.Main() #0 !dbg !47 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.global_ref = load i32, ptr @_Ctotal.Main, align 4, !dbg !50
// CHECK:STDOUT:   ret i32 %total.global_ref, !dbg !51
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CImportedOnceB.Main() #0 !dbg !52 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.global_ref = load i32, ptr @_Ctotal.Main, align 4, !dbg !55
// CHECK:STDOUT:   ret i32 %total.global_ref, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSeed.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CFirst.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSecond.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!46}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !{!22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !45 = !DIFile(filename: "import_one.carbon", directory: "")
// CHECK:STDOUT: !46 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !45, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !47 = distinct !DISubprogram(name: "ImportedOnceA", linkageName: "_CImportedOnceA.Main", scope: null, file: !45, line: 6, type: !24, spFlags: DISPFlagDefinition, unit: !46)
// CHECK:STDOUT: !50 = !DILocation(line: 6, column: 36, scope: !47)
// CHECK:STDOUT: !51 = !DILocation(line: 6, column: 29, scope: !47)
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "ImportedOnceB", linkageName: "_CImportedOnceB.Main", scope: null, file: !45, line: 8, type: !24, spFlags: DISPFlagDefinition, unit: !46)
// CHECK:STDOUT: !55 = !DILocation(line: 8, column: 36, scope: !52)
// CHECK:STDOUT: !56 = !DILocation(line: 8, column: 29, scope: !52)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'import_two.carbon'
// CHECK:STDOUT: source_filename = "import_two.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Ctotal.Main = external global i32
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CImportedTwice.Main() #0 !dbg !59 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.global_ref = load i32, ptr @_Ctotal.Main, align 4, !dbg !62
// CHECK:STDOUT:   ret i32 %total.global_ref, !dbg !63
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSeed.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CFirst.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSecond.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!58}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !{!22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !57 = !DIFile(filename: "import_two.carbon", directory: "")
// CHECK:STDOUT: !58 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !57, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !59 = distinct !DISubprogram(name: "ImportedTwice", linkageName: "_CImportedTwice.Main", scope: null, file: !57, line: 6, type: !24, spFlags: DISPFlagDefinition, unit: !58)
// CHECK:STDOUT: !62 = !DILocation(line: 6, column: 36, scope: !59)
// CHECK:STDOUT: !63 = !DILocation(line: 6, column: 29, scope: !59)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'private.carbon'
// CHECK:STDOUT: source_filename = "private.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Chidden.Main.2aed4add8ec7a817 = global i32 0
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CPrivateSeed.Main() #0 !dbg !66 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 9, !dbg !69
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseHidden.Main() #0 !dbg !70 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %hidden.global_ref = load i32, ptr @_Chidden.Main.2aed4add8ec7a817, align 4, !dbg !73
// CHECK:STDOUT:   ret i32 %hidden.global_ref, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !75 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %PrivateSeed.call = call i32 @_CPrivateSeed.Main(), !dbg !76
// CHECK:STDOUT:   store i32 %PrivateSeed.call, ptr @_Chidden.Main.2aed4add8ec7a817, align 4, !dbg !77
// CHECK:STDOUT:   ret void, !dbg !78
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!65}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !{!22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !39 = !{null}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !64 = !DIFile(filename: "private.carbon", directory: "")
// CHECK:STDOUT: !65 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !64, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !66 = distinct !DISubprogram(name: "PrivateSeed", linkageName: "_CPrivateSeed.Main", scope: null, file: !64, line: 4, type: !24, spFlags: DISPFlagDefinition, unit: !65)
// CHECK:STDOUT: !69 = !DILocation(line: 4, column: 27, scope: !66)
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "UseHidden", linkageName: "_CUseHidden.Main", scope: null, file: !64, line: 10, type: !24, spFlags: DISPFlagDefinition, unit: !65)
// CHECK:STDOUT: !73 = !DILocation(line: 10, column: 32, scope: !70)
// CHECK:STDOUT: !74 = !DILocation(line: 10, column: 25, scope: !70)
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !64, type: !40, spFlags: DISPFlagDefinition, unit: !65)
// CHECK:STDOUT: !76 = !DILocation(line: 8, column: 27, scope: !75)
// CHECK:STDOUT: !77 = !DILocation(line: 8, column: 13, scope: !75)
// CHECK:STDOUT: !78 = !DILocation(line: 0, scope: !75)
// CHECK:STDOUT:
