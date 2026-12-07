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
// CHECK:STDOUT:
// CHECK:STDOUT: @Pair.val.352 = internal constant <{ <{ i1, [3 x i8] }>, [8 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT: @Pair.val.895.anon = internal constant <{ <{ i1, [3 x i8] }>, [8 x i8] }> zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CClassify.Main(ptr %p) #0 !dbg !11 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_19.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [8 x i8] }>, ptr %p, i32 0, i32 0, !dbg !17
// CHECK:STDOUT:   %.loc7_19.4 = load i8, ptr %.loc7_19.3.discriminant, align 1, !dbg !17
// CHECK:STDOUT:   %.loc7_19.41 = trunc i8 %.loc7_19.4 to i1, !dbg !17
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc7_19.41, !dbg !17
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %match.case.then, label %match.case.else, !dbg !17
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 0, !dbg !18
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 1, !dbg !19
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !21 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_41.1.temp = alloca <{ <{ i1, [3 x i8] }>, [8 x i8] }>, align 4, !dbg !24
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc13_41.1.temp), !dbg !24
// CHECK:STDOUT:   call void @_CBoth.Pair.Main.55456748a8a2eb70(ptr %.loc13_41.1.temp, i32 1, i32 2), !dbg !24
// CHECK:STDOUT:   %Classify.call = call i32 @_CClassify.Main(ptr %.loc13_41.1.temp), !dbg !30
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7c86812d6ac77066(ptr %.loc13_41.1.temp), !dbg !24
// CHECK:STDOUT:   ret i32 %Classify.call, !dbg !31
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !34
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !34
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !34
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !34
// CHECK:STDOUT:   ret void, !dbg !34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.434f9320a1d136eb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !38 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !40
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6f3261b2da0343e6:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_41.1.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 1, !dbg !44
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3e2a669f02ba9e76(ptr %.loc13_41.1.payload), !dbg !44
// CHECK:STDOUT:   %.loc13_41.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 0, !dbg !44
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc13_41.4.discriminant), !dbg !44
// CHECK:STDOUT:   ret void, !dbg !44
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e6e2a9ece4853ef6:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBoth.Pair.Main.55456748a8a2eb70(ptr sret(<{ <{ i1, [3 x i8] }>, [8 x i8] }>) %return, i32 %_, i32 %_1) #0 !dbg !53 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !56
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !56
// CHECK:STDOUT:   %Both = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !56
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Pair.val.895.anon, i64 12, i1 false), !dbg !56
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %Both, i32 0, i32 0, !dbg !57
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !57
// CHECK:STDOUT:   %tuple.elem2 = getelementptr inbounds nuw { i32, i32 }, ptr %Both, i32 0, i32 1, !dbg !57
// CHECK:STDOUT:   store i32 %_1, ptr %tuple.elem2, align 4, !dbg !57
// CHECK:STDOUT:   ret void, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7c86812d6ac77066(ptr %t) #0 !dbg !60 {
// CHECK:STDOUT:   call void @"_COp.e6e2a9ece4853ef6:core.SubobjectDestroy.Core"(ptr %t), !dbg !64
// CHECK:STDOUT:   ret void, !dbg !65
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !67 {
// CHECK:STDOUT:   ret void, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3e2a669f02ba9e76(ptr %t) #0 !dbg !74 {
// CHECK:STDOUT:   call void @"_COp.434f9320a1d136eb:core.SubobjectDestroy.Core"(ptr %t), !dbg !78
// CHECK:STDOUT:   ret void, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.32da17a238977846(ptr %t) #0 !dbg !81 {
// CHECK:STDOUT:   ret void, !dbg !86
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1}
// CHECK:STDOUT: !llvm.module.flags = !{!88, !89}
// CHECK:STDOUT:
// CHECK:STDOUT: !0 = !DIFile(filename: "use_imported.carbon", directory: "")
// CHECK:STDOUT: !1 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !0, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !2 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !3 = !DIBasicType(name: "int", size: 1, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !4 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !5 = !{!2, !4}
// CHECK:STDOUT: !6 = !DISubroutineType(types: !5)
// CHECK:STDOUT: !7 = !{!2}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !{null, !4}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = distinct !DISubprogram(name: "Classify", linkageName: "_CClassify.Main", scope: null, file: !0, line: 5, type: !6, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !20)
// CHECK:STDOUT: !12 = !DILocalVariable(arg: 1, scope: !11, type: !4)
// CHECK:STDOUT: !17 = !DILocation(line: 7, column: 5, scope: !11)
// CHECK:STDOUT: !18 = !DILocation(line: 7, column: 24, scope: !11)
// CHECK:STDOUT: !19 = !DILocation(line: 8, column: 18, scope: !11)
// CHECK:STDOUT: !20 = !{!12}
// CHECK:STDOUT: !21 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !0, line: 12, type: !8, spFlags: DISPFlagDefinition, unit: !1)
// CHECK:STDOUT: !24 = !DILocation(line: 13, column: 22, scope: !21)
// CHECK:STDOUT: !25 = !{!4, !2, !2}
// CHECK:STDOUT: !26 = !DISubroutineType(types: !25)
// CHECK:STDOUT: !30 = !DILocation(line: 14, column: 10, scope: !21)
// CHECK:STDOUT: !31 = !DILocation(line: 14, column: 3, scope: !21)
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "Op", linkageName: "_COp.35f6012581c5aabb:core.SubobjectDestroy.Core", scope: null, file: !0, line: 13, type: !10, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !37)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 1, scope: !32, type: !4)
// CHECK:STDOUT: !34 = !DILocation(line: 13, column: 22, scope: !32)
// CHECK:STDOUT: !35 = !{null, !2}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = !{!33}
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "Op", linkageName: "_COp.434f9320a1d136eb:core.SubobjectDestroy.Core", scope: null, file: !0, line: 13, type: !10, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !41)
// CHECK:STDOUT: !39 = !DILocalVariable(arg: 1, scope: !38, type: !4)
// CHECK:STDOUT: !40 = !DILocation(line: 13, column: 22, scope: !38)
// CHECK:STDOUT: !41 = !{!39}
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6f3261b2da0343e6:core.SubobjectDestroy.Core", scope: null, file: !0, line: 13, type: !10, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !47)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 1, scope: !42, type: !4)
// CHECK:STDOUT: !44 = !DILocation(line: 13, column: 22, scope: !42)
// CHECK:STDOUT: !45 = !{null, !3}
// CHECK:STDOUT: !46 = !DISubroutineType(types: !45)
// CHECK:STDOUT: !47 = !{!43}
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e6e2a9ece4853ef6:core.SubobjectDestroy.Core", scope: null, file: !0, line: 13, type: !10, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !51)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 1, scope: !48, type: !4)
// CHECK:STDOUT: !50 = !DILocation(line: 13, column: 22, scope: !48)
// CHECK:STDOUT: !51 = !{!49}
// CHECK:STDOUT: !52 = !DIFile(filename: "plib.carbon", directory: "")
// CHECK:STDOUT: !53 = distinct !DISubprogram(name: "Both", linkageName: "_CBoth.Pair.Main.55456748a8a2eb70", scope: null, file: !52, line: 3, type: !26, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !58)
// CHECK:STDOUT: !54 = !DILocalVariable(arg: 1, scope: !53, type: !2)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 2, scope: !53, type: !2)
// CHECK:STDOUT: !56 = !DILocation(line: 3, column: 1, scope: !53)
// CHECK:STDOUT: !57 = !DILocation(line: 4, column: 19, scope: !53)
// CHECK:STDOUT: !58 = !{!54, !55}
// CHECK:STDOUT: !59 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7c86812d6ac77066", scope: null, file: !59, line: 36, type: !10, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !66)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !4)
// CHECK:STDOUT: !64 = !DILocation(line: 38, column: 5, scope: !60)
// CHECK:STDOUT: !65 = !DILocation(line: 36, column: 1, scope: !60)
// CHECK:STDOUT: !66 = !{!61}
// CHECK:STDOUT: !67 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !59, line: 36, type: !36, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !73)
// CHECK:STDOUT: !68 = !DILocalVariable(arg: 1, scope: !67, type: !2)
// CHECK:STDOUT: !72 = !DILocation(line: 36, column: 1, scope: !67)
// CHECK:STDOUT: !73 = !{!68}
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3e2a669f02ba9e76", scope: null, file: !59, line: 36, type: !10, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !80)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !4)
// CHECK:STDOUT: !78 = !DILocation(line: 38, column: 5, scope: !74)
// CHECK:STDOUT: !79 = !DILocation(line: 36, column: 1, scope: !74)
// CHECK:STDOUT: !80 = !{!75}
// CHECK:STDOUT: !81 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.32da17a238977846", scope: null, file: !59, line: 36, type: !46, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !87)
// CHECK:STDOUT: !82 = !DILocalVariable(arg: 1, scope: !81, type: !3)
// CHECK:STDOUT: !86 = !DILocation(line: 36, column: 1, scope: !81)
// CHECK:STDOUT: !87 = !{!82}
// CHECK:STDOUT: !88 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !89 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT:
