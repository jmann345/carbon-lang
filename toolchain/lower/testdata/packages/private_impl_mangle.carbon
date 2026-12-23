// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/none.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/packages/private_impl_mangle.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/packages/private_impl_mangle.carbon

// The name of an `impl` consists of its type and its interface, and both can be
// private to a library that isn't the one of the `impl`.

// --- a.carbon

library "[[@TEST_NAME]]";

private class C {}
alias C_a = C;

private interface J {
  fn G();
}
impl () as J {
  fn G() {}
}

// --- b.carbon

library "[[@TEST_NAME]]";

private class C {}
alias C_b = C;

private interface J {
  fn G();
}
impl () as J {
  fn G() {}
}

// --- use.carbon

library "[[@TEST_NAME]]";

import library "a";
import library "b";

interface I {
  fn G();
}
impl C_a as I {
  fn G() {}
}
impl C_b as I {
  fn G() {}
}

fn Generic(generic T: I) {
  T.(I.G)();
}

// The arguments of the two specifics differ in the library of `C`, too.
fn Use() {
  Generic(C_a);
  Generic(C_b);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'a.carbon'
// CHECK:STDOUT: source_filename = "a.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CG.61ea2aba74ab3bf1:J.33da7927934b68b5.Main"() #0 !dbg !8 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !9
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "a.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !{null}
// CHECK:STDOUT: !7 = !DISubroutineType(types: !6)
// CHECK:STDOUT: !8 = distinct !DISubprogram(name: "G", linkageName: "_CG.61ea2aba74ab3bf1:J.33da7927934b68b5.Main", scope: null, file: !4, line: 11, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !9 = !DILocation(line: 11, column: 3, scope: !8)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'b.carbon'
// CHECK:STDOUT: source_filename = "b.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CG.61ea2aba74ab3bf1:J.6e0c305288c92fb8.Main"() #0 !dbg !12 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !13
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!11}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !{null}
// CHECK:STDOUT: !7 = !DISubroutineType(types: !6)
// CHECK:STDOUT: !10 = !DIFile(filename: "b.carbon", directory: "")
// CHECK:STDOUT: !11 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !10, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !12 = distinct !DISubprogram(name: "G", linkageName: "_CG.61ea2aba74ab3bf1:J.6e0c305288c92fb8.Main", scope: null, file: !10, line: 11, type: !7, spFlags: DISPFlagDefinition, unit: !11)
// CHECK:STDOUT: !13 = !DILocation(line: 11, column: 3, scope: !12)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use.carbon'
// CHECK:STDOUT: source_filename = "use.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CG.C.0b5270af047cc1d2.Main:I.Main"() #0 !dbg !16 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CG.C.8207e57d9f1f33eb.Main:I.Main"() #0 !dbg !18 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !19
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main() #0 !dbg !20 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CGeneric.Main.16a0f0d64511b179(), !dbg !21
// CHECK:STDOUT:   call void @_CGeneric.Main.7e080e566a77bea1(), !dbg !22
// CHECK:STDOUT:   ret void, !dbg !23
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CGeneric.Main.16a0f0d64511b179() #0 !dbg !24 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_CG.C.0b5270af047cc1d2.Main:I.Main"(), !dbg !25
// CHECK:STDOUT:   ret void, !dbg !26
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CGeneric.Main.7e080e566a77bea1() #0 !dbg !27 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_CG.C.8207e57d9f1f33eb.Main:I.Main"(), !dbg !28
// CHECK:STDOUT:   ret void, !dbg !29
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!15}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !{null}
// CHECK:STDOUT: !7 = !DISubroutineType(types: !6)
// CHECK:STDOUT: !14 = !DIFile(filename: "use.carbon", directory: "")
// CHECK:STDOUT: !15 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !14, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !16 = distinct !DISubprogram(name: "G", linkageName: "_CG.C.0b5270af047cc1d2.Main:I.Main", scope: null, file: !14, line: 11, type: !7, spFlags: DISPFlagDefinition, unit: !15)
// CHECK:STDOUT: !17 = !DILocation(line: 11, column: 3, scope: !16)
// CHECK:STDOUT: !18 = distinct !DISubprogram(name: "G", linkageName: "_CG.C.8207e57d9f1f33eb.Main:I.Main", scope: null, file: !14, line: 14, type: !7, spFlags: DISPFlagDefinition, unit: !15)
// CHECK:STDOUT: !19 = !DILocation(line: 14, column: 3, scope: !18)
// CHECK:STDOUT: !20 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !14, line: 22, type: !7, spFlags: DISPFlagDefinition, unit: !15)
// CHECK:STDOUT: !21 = !DILocation(line: 23, column: 3, scope: !20)
// CHECK:STDOUT: !22 = !DILocation(line: 24, column: 3, scope: !20)
// CHECK:STDOUT: !23 = !DILocation(line: 22, column: 1, scope: !20)
// CHECK:STDOUT: !24 = distinct !DISubprogram(name: "Generic", linkageName: "_CGeneric.Main.16a0f0d64511b179", scope: null, file: !14, line: 17, type: !7, spFlags: DISPFlagDefinition, unit: !15)
// CHECK:STDOUT: !25 = !DILocation(line: 18, column: 3, scope: !24)
// CHECK:STDOUT: !26 = !DILocation(line: 17, column: 1, scope: !24)
// CHECK:STDOUT: !27 = distinct !DISubprogram(name: "Generic", linkageName: "_CGeneric.Main.7e080e566a77bea1", scope: null, file: !14, line: 17, type: !7, spFlags: DISPFlagDefinition, unit: !15)
// CHECK:STDOUT: !28 = !DILocation(line: 18, column: 3, scope: !27)
// CHECK:STDOUT: !29 = !DILocation(line: 17, column: 1, scope: !27)
// CHECK:STDOUT:
