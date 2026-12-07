// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/match/tuple_pattern.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/match/tuple_pattern.carbon

// Tuple case patterns must lower to elementwise compares folded into one
// arm condition (the `and`-shape block_arg chain), with the arm's bindings
// re-extracted in the arm's body block. Both the design's nested mixed
// shape on a by-value parameter and a mixed pattern on a `var` (non-literal)
// scrutinee are covered.

fn Nested(p: (i32, (i32, i32))) -> i32 {
  match (p) {
    case (42, (x: i32, y: i32)) => { return x + y; }
    case (n: i32, (1, 2)) => { return n; }
    default => { return -1; }
  }
  return -2;
}

fn VarScrutinee() -> i32 {
  var t: (i32, i32) = (1, 2);
  match (t) {
    case (1, b: i32) => { return b; }
    default => { return -1; }
  }
  return -2;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'tuple_pattern.carbon'
// CHECK:STDOUT: source_filename = "tuple_pattern.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.380.loc29_3.1 = internal constant { i32, i32 } { i32 1, i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CNested.Main(ptr %p) #0 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.loc20_10.1.tuple.elem = getelementptr inbounds nuw { i32, ptr }, ptr %p, i32 0, i32 0, !dbg !19
// CHECK:STDOUT:   %tuple.elem0.loc20_10.1.tuple.elem.load = load i32, ptr %tuple.elem0.loc20_10.1.tuple.elem, align 4, !dbg !19
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call.loc21 = icmp eq i32 42, %tuple.elem0.loc20_10.1.tuple.elem.load, !dbg !20
// CHECK:STDOUT:   br i1 %T.as_type.as.EqWith.impl.Equal.call.loc21, label %match.case.then.loc21, label %match.case.else.loc21, !dbg !20
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc21:                            ; preds = %entry
// CHECK:STDOUT:   %tuple.elem1.loc20_10.1.tuple.elem = getelementptr inbounds nuw { i32, ptr }, ptr %p, i32 0, i32 1, !dbg !19
// CHECK:STDOUT:   %tuple.elem1.loc20_10.1.tuple.elem.load = load ptr, ptr %tuple.elem1.loc20_10.1.tuple.elem, align 8, !dbg !19
// CHECK:STDOUT:   %tuple.elem0.loc20_10.2.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.elem1.loc20_10.1.tuple.elem.load, i32 0, i32 0, !dbg !19
// CHECK:STDOUT:   %tuple.elem0.loc20_10.2.tuple.elem.load = load i32, ptr %tuple.elem0.loc20_10.2.tuple.elem, align 4, !dbg !19
// CHECK:STDOUT:   %tuple.elem1.loc20_10.2.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.elem1.loc20_10.1.tuple.elem.load, i32 0, i32 1, !dbg !19
// CHECK:STDOUT:   %tuple.elem1.loc20_10.2.tuple.elem.load = load i32, ptr %tuple.elem1.loc20_10.2.tuple.elem, align 4, !dbg !19
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %tuple.elem0.loc20_10.2.tuple.elem.load, %tuple.elem1.loc20_10.2.tuple.elem.load, !dbg !23
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !25
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc21:                            ; preds = %entry
// CHECK:STDOUT:   %tuple.elem1.loc20_10.3.tuple.elem = getelementptr inbounds nuw { i32, ptr }, ptr %p, i32 0, i32 1, !dbg !19
// CHECK:STDOUT:   %tuple.elem1.loc20_10.3.tuple.elem.load = load ptr, ptr %tuple.elem1.loc20_10.3.tuple.elem, align 8, !dbg !19
// CHECK:STDOUT:   %tuple.elem0.loc20_10.3.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.elem1.loc20_10.3.tuple.elem.load, i32 0, i32 0, !dbg !19
// CHECK:STDOUT:   %tuple.elem0.loc20_10.3.tuple.elem.load = load i32, ptr %tuple.elem0.loc20_10.3.tuple.elem, align 4, !dbg !19
// CHECK:STDOUT:   %tuple.elem1.loc20_10.4.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.elem1.loc20_10.3.tuple.elem.load, i32 0, i32 1, !dbg !19
// CHECK:STDOUT:   %tuple.elem1.loc20_10.4.tuple.elem.load = load i32, ptr %tuple.elem1.loc20_10.4.tuple.elem, align 4, !dbg !19
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call.loc22_27.1 = icmp eq i32 1, %tuple.elem0.loc20_10.3.tuple.elem.load, !dbg !26
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call.loc22_27.2 = icmp eq i32 2, %tuple.elem1.loc20_10.4.tuple.elem.load, !dbg !26
// CHECK:STDOUT:   br i1 %T.as_type.as.EqWith.impl.Equal.call.loc22_27.1, label %match.case.then.loc22_27.1, label %"match.<unexpected BranchWithArg>", !dbg !26
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc22_27.1:                       ; preds = %match.case.else.loc21
// CHECK:STDOUT:   br label %"match.<unexpected BranchWithArg>", !dbg !26
// CHECK:STDOUT:
// CHECK:STDOUT: "match.<unexpected BranchWithArg>":               ; preds = %match.case.then.loc22_27.1, %match.case.else.loc21
// CHECK:STDOUT:   %0 = phi i1 [ false, %match.case.else.loc21 ], [ %T.as_type.as.EqWith.impl.Equal.call.loc22_27.2, %match.case.then.loc22_27.1 ]
// CHECK:STDOUT:   br i1 %0, label %match.case.then.loc22_27.2, label %match.case.else.loc22, !dbg !26
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc22_27.2:                       ; preds = %"match.<unexpected BranchWithArg>"
// CHECK:STDOUT:   %tuple.elem0.loc20_10.4.tuple.elem = getelementptr inbounds nuw { i32, ptr }, ptr %p, i32 0, i32 0, !dbg !19
// CHECK:STDOUT:   %tuple.elem0.loc20_10.4.tuple.elem.load = load i32, ptr %tuple.elem0.loc20_10.4.tuple.elem, align 4, !dbg !19
// CHECK:STDOUT:   ret i32 %tuple.elem0.loc20_10.4.tuple.elem.load, !dbg !29
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc22:                            ; preds = %"match.<unexpected BranchWithArg>"
// CHECK:STDOUT:   ret i32 -1, !dbg !30
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CVarScrutinee.Main() #0 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.var = alloca { i32, i32 }, align 4, !dbg !35
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %t.var), !dbg !35
// CHECK:STDOUT:   %tuple.elem0.loc29.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 0, !dbg !36
// CHECK:STDOUT:   %tuple.elem1.loc29.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 1, !dbg !36
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %t.var, ptr align 4 @tuple.380.loc29_3.1, i64 8, i1 false), !dbg !35
// CHECK:STDOUT:   %tuple.elem0.loc30.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 0, !dbg !38
// CHECK:STDOUT:   %.loc30_10.1 = load i32, ptr %tuple.elem0.loc30.tuple.elem, align 4, !dbg !38
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call = icmp eq i32 1, %.loc30_10.1, !dbg !39
// CHECK:STDOUT:   br i1 %T.as_type.as.EqWith.impl.Equal.call, label %match.case.then, label %match.case.else, !dbg !39
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then:                                  ; preds = %entry
// CHECK:STDOUT:   %tuple.elem1.loc30.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 1, !dbg !38
// CHECK:STDOUT:   %.loc30_10.2 = load i32, ptr %tuple.elem1.loc30.tuple.elem, align 4, !dbg !38
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %t.var), !dbg !35
// CHECK:STDOUT:   ret i32 %.loc30_10.2, !dbg !42
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else:                                  ; preds = %entry
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %t.var), !dbg !35
// CHECK:STDOUT:   ret i32 -1, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !46
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !46
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !46
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !46
// CHECK:STDOUT:   ret void, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %t) #0 !dbg !51 {
// CHECK:STDOUT:   call void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %t), !dbg !55
// CHECK:STDOUT:   ret void, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !58 {
// CHECK:STDOUT:   ret void, !dbg !63
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ffbc82e0019b7bf2, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "tuple_pattern.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!6, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = distinct !DISubprogram(name: "Nested", linkageName: "_CNested.Main", scope: null, file: !4, line: 19, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !31)
// CHECK:STDOUT: !15 = !DILocalVariable(arg: 1, scope: !14, type: !7)
// CHECK:STDOUT: !19 = !DILocation(line: 20, column: 10, scope: !14)
// CHECK:STDOUT: !20 = !DILocation(line: 21, column: 5, scope: !14)
// CHECK:STDOUT: !23 = !DILocation(line: 21, column: 45, scope: !14)
// CHECK:STDOUT: !25 = !DILocation(line: 21, column: 38, scope: !14)
// CHECK:STDOUT: !26 = !DILocation(line: 22, column: 5, scope: !14)
// CHECK:STDOUT: !29 = !DILocation(line: 22, column: 32, scope: !14)
// CHECK:STDOUT: !30 = !DILocation(line: 23, column: 18, scope: !14)
// CHECK:STDOUT: !31 = !{!15}
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "VarScrutinee", linkageName: "_CVarScrutinee.Main", scope: null, file: !4, line: 28, type: !11, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !35 = !DILocation(line: 29, column: 3, scope: !32)
// CHECK:STDOUT: !36 = !DILocation(line: 29, column: 23, scope: !32)
// CHECK:STDOUT: !38 = !DILocation(line: 30, column: 10, scope: !32)
// CHECK:STDOUT: !39 = !DILocation(line: 31, column: 5, scope: !32)
// CHECK:STDOUT: !42 = !DILocation(line: 31, column: 27, scope: !32)
// CHECK:STDOUT: !43 = !DILocation(line: 32, column: 18, scope: !32)
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "Op", linkageName: "_COp.35f6012581c5aabb:core.SubobjectDestroy.Core", scope: null, file: !4, line: 29, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !49)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 1, scope: !44, type: !7)
// CHECK:STDOUT: !46 = !DILocation(line: 29, column: 3, scope: !44)
// CHECK:STDOUT: !47 = !{null, !6}
// CHECK:STDOUT: !48 = !DISubroutineType(types: !47)
// CHECK:STDOUT: !49 = !{!45}
// CHECK:STDOUT: !50 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !51 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ffbc82e0019b7bf2", scope: null, file: !50, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !57)
// CHECK:STDOUT: !52 = !DILocalVariable(arg: 1, scope: !51, type: !7)
// CHECK:STDOUT: !55 = !DILocation(line: 38, column: 5, scope: !51)
// CHECK:STDOUT: !56 = !DILocation(line: 36, column: 1, scope: !51)
// CHECK:STDOUT: !57 = !{!52}
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !50, line: 36, type: !48, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !64)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !6)
// CHECK:STDOUT: !63 = !DILocation(line: 36, column: 1, scope: !58)
// CHECK:STDOUT: !64 = !{!59}
// CHECK:STDOUT:
