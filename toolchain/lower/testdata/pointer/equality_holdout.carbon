// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/pointer/equality_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/pointer/equality_holdout.carbon

// --- generic.carbon

library "[[@TEST_NAME]]";

fn Same[T: type](p: T*, q: T*) -> bool { return p == q; }

// --- owner.carbon

library "[[@TEST_NAME]]";

class C {
  var v: i32;
}

impl C* as Core.EqWith(C*) {
  fn Equal(self, other: C*) -> bool { return self->v == other->v; }
  fn NotEqual(self, other: C*) -> bool { return self->v != other->v; }
}

class D {
  var v: i32;
}

// --- use.carbon

library "[[@TEST_NAME]]";

import library "generic";
import library "owner";

fn GenericC(p: C*, q: C*) -> bool { return Same(p, q); }
fn GenericD(p: D*, q: D*) -> bool { return Same(p, q); }
fn GenericI32(p: i32*, q: i32*) -> bool { return Same(p, q); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic.carbon'
// CHECK:STDOUT: source_filename = "generic.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "generic.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'owner.carbon'
// CHECK:STDOUT: source_filename = "owner.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @"_CEqual.6b633cf020343e69:EqWith.476714daeda86b05.Core"(ptr %self, ptr %other) #0 !dbg !12 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_50.2.v = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !19
// CHECK:STDOUT:   %.loc9_62.2.v = getelementptr inbounds nuw i8, ptr %other, i64 0, !dbg !20
// CHECK:STDOUT:   %.loc9_50.3 = load i32, ptr %.loc9_50.2.v, align 4, !dbg !19
// CHECK:STDOUT:   %.loc9_62.3 = load i32, ptr %.loc9_62.2.v, align 4, !dbg !20
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call = icmp eq i32 %.loc9_50.3, %.loc9_62.3, !dbg !19
// CHECK:STDOUT:   ret i1 %Int.as.EqWith.impl.Equal.call, !dbg !21
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @"_CNotEqual.6b633cf020343e69:EqWith.476714daeda86b05.Core"(ptr %self, ptr %other) #0 !dbg !23 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_53.2.v = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !30
// CHECK:STDOUT:   %.loc10_65.2.v = getelementptr inbounds nuw i8, ptr %other, i64 0, !dbg !31
// CHECK:STDOUT:   %.loc10_53.3 = load i32, ptr %.loc10_53.2.v, align 4, !dbg !30
// CHECK:STDOUT:   %.loc10_65.3 = load i32, ptr %.loc10_65.2.v, align 4, !dbg !31
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.call = icmp ne i32 %.loc10_53.3, %.loc10_65.3, !dbg !30
// CHECK:STDOUT:   ret i1 %Int.as.EqWith.impl.NotEqual.call, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!7}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIFile(filename: "owner.carbon", directory: "")
// CHECK:STDOUT: !7 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !6, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!9, !9, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = distinct !DISubprogram(name: "Equal", linkageName: "_CEqual.6b633cf020343e69:EqWith.476714daeda86b05.Core", scope: null, file: !6, line: 9, type: !11, spFlags: DISPFlagDefinition, unit: !7, retainedNodes: !22)
// CHECK:STDOUT: !13 = !DILocalVariable(arg: 1, scope: !12, type: !9)
// CHECK:STDOUT: !14 = !DILocalVariable(arg: 2, scope: !12, type: !9)
// CHECK:STDOUT: !19 = !DILocation(line: 9, column: 46, scope: !12)
// CHECK:STDOUT: !20 = !DILocation(line: 9, column: 57, scope: !12)
// CHECK:STDOUT: !21 = !DILocation(line: 9, column: 39, scope: !12)
// CHECK:STDOUT: !22 = !{!13, !14}
// CHECK:STDOUT: !23 = distinct !DISubprogram(name: "NotEqual", linkageName: "_CNotEqual.6b633cf020343e69:EqWith.476714daeda86b05.Core", scope: null, file: !6, line: 10, type: !11, spFlags: DISPFlagDefinition, unit: !7, retainedNodes: !33)
// CHECK:STDOUT: !24 = !DILocalVariable(arg: 1, scope: !23, type: !9)
// CHECK:STDOUT: !25 = !DILocalVariable(arg: 2, scope: !23, type: !9)
// CHECK:STDOUT: !30 = !DILocation(line: 10, column: 49, scope: !23)
// CHECK:STDOUT: !31 = !DILocation(line: 10, column: 60, scope: !23)
// CHECK:STDOUT: !32 = !DILocation(line: 10, column: 42, scope: !23)
// CHECK:STDOUT: !33 = !{!24, !25}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use.carbon'
// CHECK:STDOUT: source_filename = "use.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CGenericC.Main(ptr %p, ptr %q) #0 !dbg !36 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Same.call = call i1 @_CSame.Main.9522ff908e97e267(ptr %p, ptr %q), !dbg !45
// CHECK:STDOUT:   ret i1 %Same.call, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CGenericD.Main(ptr %p, ptr %q) #0 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Same.call = call i1 @_CSame.Main.931317eeae6ffe17(ptr %p, ptr %q), !dbg !57
// CHECK:STDOUT:   ret i1 %Same.call, !dbg !58
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CGenericI32.Main(ptr %p, ptr %q) #0 !dbg !60 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Same.call = call i1 @_CSame.Main.931317eeae6ffe17(ptr %p, ptr %q), !dbg !69
// CHECK:STDOUT:   ret i1 %Same.call, !dbg !70
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i1 @"_CEqual.6b633cf020343e69:EqWith.476714daeda86b05.Core"(ptr, ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CSame.Main.9522ff908e97e267(ptr %p, ptr %q) #0 !dbg !72 {
// CHECK:STDOUT:   %1 = call i1 @"_CEqual.6b633cf020343e69:EqWith.476714daeda86b05.Core"(ptr %p, ptr %q), !dbg !79
// CHECK:STDOUT:   ret i1 %1, !dbg !81
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CSame.Main.931317eeae6ffe17(ptr %p, ptr %q) #0 !dbg !83 {
// CHECK:STDOUT:   %1 = icmp eq ptr %p, %q, !dbg !90
// CHECK:STDOUT:   ret i1 %1, !dbg !92
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSame.Main.931317eeae6ffe17, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!35}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "generic.carbon", directory: "")
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!9, !9, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !34 = !DIFile(filename: "use.carbon", directory: "")
// CHECK:STDOUT: !35 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !34, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !36 = distinct !DISubprogram(name: "GenericC", linkageName: "_CGenericC.Main", scope: null, file: !34, line: 7, type: !11, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !47)
// CHECK:STDOUT: !37 = !DILocalVariable(arg: 1, scope: !36, type: !9)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 2, scope: !36, type: !9)
// CHECK:STDOUT: !45 = !DILocation(line: 7, column: 44, scope: !36)
// CHECK:STDOUT: !46 = !DILocation(line: 7, column: 37, scope: !36)
// CHECK:STDOUT: !47 = !{!37, !38}
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "GenericD", linkageName: "_CGenericD.Main", scope: null, file: !34, line: 8, type: !11, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !59)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 1, scope: !48, type: !9)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 2, scope: !48, type: !9)
// CHECK:STDOUT: !57 = !DILocation(line: 8, column: 44, scope: !48)
// CHECK:STDOUT: !58 = !DILocation(line: 8, column: 37, scope: !48)
// CHECK:STDOUT: !59 = !{!49, !50}
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "GenericI32", linkageName: "_CGenericI32.Main", scope: null, file: !34, line: 9, type: !11, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !71)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !9)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 2, scope: !60, type: !9)
// CHECK:STDOUT: !69 = !DILocation(line: 9, column: 50, scope: !60)
// CHECK:STDOUT: !70 = !DILocation(line: 9, column: 43, scope: !60)
// CHECK:STDOUT: !71 = !{!61, !62}
// CHECK:STDOUT: !72 = distinct !DISubprogram(name: "Same", linkageName: "_CSame.Main.9522ff908e97e267", scope: null, file: !4, line: 4, type: !11, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !82)
// CHECK:STDOUT: !73 = !DILocalVariable(arg: 1, scope: !72, type: !9)
// CHECK:STDOUT: !74 = !DILocalVariable(arg: 2, scope: !72, type: !9)
// CHECK:STDOUT: !79 = !DILocation(line: 4, column: 49, scope: !72)
// CHECK:STDOUT: !81 = !DILocation(line: 4, column: 42, scope: !72)
// CHECK:STDOUT: !82 = !{!73, !74}
// CHECK:STDOUT: !83 = distinct !DISubprogram(name: "Same", linkageName: "_CSame.Main.931317eeae6ffe17", scope: null, file: !4, line: 4, type: !11, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !93)
// CHECK:STDOUT: !84 = !DILocalVariable(arg: 1, scope: !83, type: !9)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 2, scope: !83, type: !9)
// CHECK:STDOUT: !90 = !DILocation(line: 4, column: 49, scope: !83)
// CHECK:STDOUT: !92 = !DILocation(line: 4, column: 42, scope: !83)
// CHECK:STDOUT: !93 = !{!84, !85}
// CHECK:STDOUT:
