// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --output=%t --output-last-input-only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/choice/generic_payload_imported.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/choice/generic_payload_imported.carbon

// Risk R-4's falsifier as an artifact: the generic choice — and its
// dependent-layout sentinel — is declared in another library, and the
// specific is formed in THIS file, so the layout recompute must fire in the
// importing file: the payload region must lower as the recomputed `[8 x i8]`
// ((i32, i32), align 4). A stale import shows as a wrong region size here.

// --- plib.carbon
library "plib";

choice Pair(T: type) {
  Both(x: T, y: T),
  Neither
}

// --- use_imported.carbon
library "[[@TEST_NAME]]";

import library "plib";

fn Classify(p: Pair(i32)) -> i32 {
  match (p) {
    case .Neither => { return 0; }
    default => { return 1; }
  }
}

fn Run() -> i32 {
  let b: Pair(i32) = Pair(i32).Both(1, 2);
  return Classify(b);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use_imported.carbon'
// CHECK:STDOUT: source_filename = "use_imported.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Pair.val.352 = internal constant <{ <{ i1, [3 x i8] }>, [8 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT: @Pair.val.895.anon = internal constant <{ <{ i1, [3 x i8] }>, [8 x i8] }> zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CClassify.Main(ptr %p) #0 !dbg !9 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_19.3.discriminant = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !15
// CHECK:STDOUT:   %.loc7_19.4 = load i8, ptr %.loc7_19.3.discriminant, align 1, !dbg !15
// CHECK:STDOUT:   %.loc7_19.41 = trunc i8 %.loc7_19.4 to i1, !dbg !15
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc7_19.41, !dbg !15
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %match.case.then, label %match.case.else, !dbg !15
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 0, !dbg !16
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 1, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_41.1.temp = alloca <{ <{ i1, [3 x i8] }>, [8 x i8] }>, align 4, !dbg !22
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc13_41.1.temp), !dbg !22
// CHECK:STDOUT:   call void @_CBoth.Pair.Main.55456748a8a2eb70(ptr %.loc13_41.1.temp, i32 1, i32 2), !dbg !22
// CHECK:STDOUT:   %Classify.call = call i32 @_CClassify.Main(ptr %.loc13_41.1.temp), !dbg !28
// CHECK:STDOUT:   ret i32 %Classify.call, !dbg !29
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBoth.Pair.Main.55456748a8a2eb70(ptr sret(<{ <{ i1, [3 x i8] }>, [8 x i8] }>) %return, i32 %_, i32 %_1) #0 !dbg !31 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !34
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !34
// CHECK:STDOUT:   %Both = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !34
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Pair.val.895.anon, i64 12, i1 false), !dbg !34
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Both, i64 0, !dbg !35
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !35
// CHECK:STDOUT:   %tuple.elem2 = getelementptr inbounds nuw i8, ptr %Both, i64 4, !dbg !35
// CHECK:STDOUT:   store i32 %_1, ptr %tuple.elem2, align 4, !dbg !35
// CHECK:STDOUT:   ret void, !dbg !34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1}
// CHECK:STDOUT: !llvm.module.flags = !{!37, !38}
// CHECK:STDOUT:
// CHECK:STDOUT: !0 = !DIFile(filename: "use_imported.carbon", directory: "")
// CHECK:STDOUT: !1 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !0, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !2 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !4 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !5 = !{!2, !4}
// CHECK:STDOUT: !6 = !DISubroutineType(types: !5)
// CHECK:STDOUT: !7 = !{!2}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = distinct !DISubprogram(name: "Classify", linkageName: "_CClassify.Main", scope: null, file: !0, line: 5, type: !6, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !18)
// CHECK:STDOUT: !10 = !DILocalVariable(arg: 1, scope: !9, type: !4)
// CHECK:STDOUT: !15 = !DILocation(line: 7, column: 5, scope: !9)
// CHECK:STDOUT: !16 = !DILocation(line: 7, column: 24, scope: !9)
// CHECK:STDOUT: !17 = !DILocation(line: 8, column: 18, scope: !9)
// CHECK:STDOUT: !18 = !{!10}
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !0, line: 12, type: !8, spFlags: DISPFlagDefinition, unit: !1)
// CHECK:STDOUT: !22 = !DILocation(line: 13, column: 22, scope: !19)
// CHECK:STDOUT: !23 = !{!4, !2, !2}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !28 = !DILocation(line: 14, column: 10, scope: !19)
// CHECK:STDOUT: !29 = !DILocation(line: 14, column: 3, scope: !19)
// CHECK:STDOUT: !30 = !DIFile(filename: "plib.carbon", directory: "")
// CHECK:STDOUT: !31 = distinct !DISubprogram(name: "Both", linkageName: "_CBoth.Pair.Main.55456748a8a2eb70", scope: null, file: !30, line: 3, type: !24, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !36)
// CHECK:STDOUT: !32 = !DILocalVariable(arg: 1, scope: !31, type: !2)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 2, scope: !31, type: !2)
// CHECK:STDOUT: !34 = !DILocation(line: 3, column: 1, scope: !31)
// CHECK:STDOUT: !35 = !DILocation(line: 4, column: 19, scope: !31)
// CHECK:STDOUT: !36 = !{!32, !33}
// CHECK:STDOUT: !37 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !38 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT:
