// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/let/global_runtime_specifics.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/let/global_runtime_specifics.carbon

// The W-069 risk R-2 falsifier (specific coalescing vs promoted-let
// globals), in its nearest EXPRESSIBLE form [W69b deviation record, see the
// plan]: the literal R-2 shape — two specifics of ONE generic each reading a
// DIFFERENT imported runtime `let` — is structurally inexpressible, because
// a file-scope name reference in a generic body resolves statically to one
// binding, so every specific of a generic references the SAME `let` set
// (the only specific-dependent value channel in `GetValue` is the constant
// path, and a runtime `let` is NotConstant by definition). Pinned instead:
// (1) `G`'s two specifics reach DIFFERENT imported runtime lets through
// per-type impl readers — if `CoalesceEquivalentSpecifics` merged them, one
// `_CG` specific symbol would serve both call sites and one binding's value
// would leak to the other's reader: THAT coalesced output is the alarm;
// (2) `H`'s two specifics read the SAME imported runtime let directly —
// the direct promoted-global load inside specific-function lowering, the
// path whose `AddGlobalToCurrentFingerprint` call R-2 mandates; these two
// bodies are identical, so the coalescer may legitimately merge them, and
// this golden records what the tree does.

// --- def.carbon

library "[[@TEST_NAME]]";

fn SeedA() -> i32 { return 3; }

fn SeedB() -> i32 { return 4; }

let la: i32 = SeedA();

let lb: i32 = SeedB();

// --- use.carbon

library "[[@TEST_NAME]]";

import library "def";

interface Reader {
  fn Get() -> i32;
}

class UseA {}
impl UseA as Reader {
  fn Get() -> i32 { return la; }
}

class UseB {}
impl UseB as Reader {
  fn Get() -> i32 { return lb; }
}

// Two specifics of ONE generic whose witness calls reach different promoted
// lets: must NOT coalesce.
fn G(generic T: Reader) -> i32 { return T.Get(); }

fn CallA() -> i32 { return G(UseA); }

fn CallB() -> i32 { return G(UseB); }

// Two specifics of ONE generic reading the SAME promoted let directly: the
// promoted-global load lands in each specific's fingerprint.
// CHECK:STDERR:        ╭─┤ use.carbon:[[@LINE+6]]:14
// CHECK:STDERR: ->     │ fn H(generic T: type) -> i32 { return la; }
// CHECK:STDERR:        ·              ━━━┳━━━
// CHECK:STDERR:        ·                 ┗━━┫ warning: binding `T` unused [UnusedBinding]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn H(generic T: type) -> i32 { return la; }

fn CallHA() -> i32 { return H(bool); }

fn CallHB() -> i32 { return H(i32); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'def.carbon'
// CHECK:STDOUT: source_filename = "def.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cla.Main = global i32 0
// CHECK:STDOUT: @_Clb.Main = global i32 0
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSeedA.Main() #0 !dbg !9 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 3, !dbg !12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSeedB.Main() #0 !dbg !13 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 4, !dbg !16
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %SeedA.call = call i32 @_CSeedA.Main(), !dbg !20
// CHECK:STDOUT:   store i32 %SeedA.call, ptr @_Cla.Main, align 4, !dbg !21
// CHECK:STDOUT:   %SeedB.call = call i32 @_CSeedB.Main(), !dbg !22
// CHECK:STDOUT:   store i32 %SeedB.call, ptr @_Clb.Main, align 4, !dbg !23
// CHECK:STDOUT:   ret void, !dbg !24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "def.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = distinct !DISubprogram(name: "SeedA", linkageName: "_CSeedA.Main", scope: null, file: !4, line: 4, type: !8, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !12 = !DILocation(line: 4, column: 21, scope: !9)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "SeedB", linkageName: "_CSeedB.Main", scope: null, file: !4, line: 6, type: !8, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !16 = !DILocation(line: 6, column: 21, scope: !13)
// CHECK:STDOUT: !17 = !{null}
// CHECK:STDOUT: !18 = !DISubroutineType(types: !17)
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !4, type: !18, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !20 = !DILocation(line: 8, column: 15, scope: !19)
// CHECK:STDOUT: !21 = !DILocation(line: 8, column: 5, scope: !19)
// CHECK:STDOUT: !22 = !DILocation(line: 10, column: 15, scope: !19)
// CHECK:STDOUT: !23 = !DILocation(line: 10, column: 5, scope: !19)
// CHECK:STDOUT: !24 = !DILocation(line: 0, scope: !19)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use.carbon'
// CHECK:STDOUT: source_filename = "use.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cla.Main = external global i32
// CHECK:STDOUT: @_Clb.Main = external global i32
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CGet.UseA.Main:Reader.Main"() #0 !dbg !27 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %la.global_ref = load i32, ptr @_Cla.Main, align 4, !dbg !30
// CHECK:STDOUT:   ret i32 %la.global_ref, !dbg !31
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CGet.UseB.Main:Reader.Main"() #0 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %lb.global_ref = load i32, ptr @_Clb.Main, align 4, !dbg !35
// CHECK:STDOUT:   ret i32 %lb.global_ref, !dbg !36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallA.Main() #0 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.0e6afaf22d4a580b(), !dbg !40
// CHECK:STDOUT:   ret i32 %G.call, !dbg !41
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallB.Main() #0 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.97bc4b21e62cc30a(), !dbg !45
// CHECK:STDOUT:   ret i32 %G.call, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallHA.Main() #0 !dbg !47 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %H.call = call i32 @_CH.Main.a4c7fafe8a72cac4(), !dbg !50
// CHECK:STDOUT:   ret i32 %H.call, !dbg !51
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallHB.Main() #0 !dbg !52 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %H.call = call i32 @_CH.Main.a4c7fafe8a72cac4(), !dbg !55
// CHECK:STDOUT:   ret i32 %H.call, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSeedA.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSeedB.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.0e6afaf22d4a580b() #0 !dbg !57 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Reader.WithSelf.Get.call = call i32 @"_CGet.UseA.Main:Reader.Main"(), !dbg !60
// CHECK:STDOUT:   ret i32 %Reader.WithSelf.Get.call, !dbg !61
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.97bc4b21e62cc30a() #0 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Reader.WithSelf.Get.call = call i32 @"_CGet.UseB.Main:Reader.Main"(), !dbg !65
// CHECK:STDOUT:   ret i32 %Reader.WithSelf.Get.call, !dbg !66
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CH.Main.a4c7fafe8a72cac4() #0 !dbg !67 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %la.global_ref = load i32, ptr @_Cla.Main, align 4, !dbg !70
// CHECK:STDOUT:   ret i32 %la.global_ref, !dbg !71
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CH.Main.a4c7fafe8a72cac4, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!26}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !25 = !DIFile(filename: "use.carbon", directory: "")
// CHECK:STDOUT: !26 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !25, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !27 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.UseA.Main:Reader.Main", scope: null, file: !25, line: 12, type: !8, spFlags: DISPFlagDefinition, unit: !26)
// CHECK:STDOUT: !30 = !DILocation(line: 12, column: 28, scope: !27)
// CHECK:STDOUT: !31 = !DILocation(line: 12, column: 21, scope: !27)
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.UseB.Main:Reader.Main", scope: null, file: !25, line: 17, type: !8, spFlags: DISPFlagDefinition, unit: !26)
// CHECK:STDOUT: !35 = !DILocation(line: 17, column: 28, scope: !32)
// CHECK:STDOUT: !36 = !DILocation(line: 17, column: 21, scope: !32)
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "CallA", linkageName: "_CCallA.Main", scope: null, file: !25, line: 24, type: !8, spFlags: DISPFlagDefinition, unit: !26)
// CHECK:STDOUT: !40 = !DILocation(line: 24, column: 28, scope: !37)
// CHECK:STDOUT: !41 = !DILocation(line: 24, column: 21, scope: !37)
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "CallB", linkageName: "_CCallB.Main", scope: null, file: !25, line: 26, type: !8, spFlags: DISPFlagDefinition, unit: !26)
// CHECK:STDOUT: !45 = !DILocation(line: 26, column: 28, scope: !42)
// CHECK:STDOUT: !46 = !DILocation(line: 26, column: 21, scope: !42)
// CHECK:STDOUT: !47 = distinct !DISubprogram(name: "CallHA", linkageName: "_CCallHA.Main", scope: null, file: !25, line: 38, type: !8, spFlags: DISPFlagDefinition, unit: !26)
// CHECK:STDOUT: !50 = !DILocation(line: 38, column: 29, scope: !47)
// CHECK:STDOUT: !51 = !DILocation(line: 38, column: 22, scope: !47)
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "CallHB", linkageName: "_CCallHB.Main", scope: null, file: !25, line: 40, type: !8, spFlags: DISPFlagDefinition, unit: !26)
// CHECK:STDOUT: !55 = !DILocation(line: 40, column: 29, scope: !52)
// CHECK:STDOUT: !56 = !DILocation(line: 40, column: 22, scope: !52)
// CHECK:STDOUT: !57 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.0e6afaf22d4a580b", scope: null, file: !25, line: 22, type: !8, spFlags: DISPFlagDefinition, unit: !26)
// CHECK:STDOUT: !60 = !DILocation(line: 22, column: 41, scope: !57)
// CHECK:STDOUT: !61 = !DILocation(line: 22, column: 34, scope: !57)
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.97bc4b21e62cc30a", scope: null, file: !25, line: 22, type: !8, spFlags: DISPFlagDefinition, unit: !26)
// CHECK:STDOUT: !65 = !DILocation(line: 22, column: 41, scope: !62)
// CHECK:STDOUT: !66 = !DILocation(line: 22, column: 34, scope: !62)
// CHECK:STDOUT: !67 = distinct !DISubprogram(name: "H", linkageName: "_CH.Main.a4c7fafe8a72cac4", scope: null, file: !25, line: 36, type: !8, spFlags: DISPFlagDefinition, unit: !26)
// CHECK:STDOUT: !70 = !DILocation(line: 36, column: 39, scope: !67)
// CHECK:STDOUT: !71 = !DILocation(line: 36, column: 32, scope: !67)
// CHECK:STDOUT:
