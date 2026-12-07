// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/match/var_binding.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/match/var_binding.carbon

// `var` case bindings must lower to one alloca per arm, initialized by
// copy from the scrutinee in the arm's body block — storage is NOT aliased
// across arms (docs/design/pattern_matching.md, "Pattern match control
// flow") — and writes through the binding must hit the arm's own storage,
// never the scrutinee. `ref` bindings are the opposite pin: no alloca, no
// copy, writes hit the scrutinee's storage.

fn TwoVarArms(x: i32) -> i32 {
  match (x) {
    case var a: i32 if (a > 9) => { a = a + 1; return a; }
    case var b: i32 => { b = b + 2; return b; }
  }
  return -2;
}

fn VarTuple(p: (i32, i32)) -> i32 {
  match (p) {
    case var (a: i32, b: i32) => { a = a + b; return a; }
  }
  return -2;
}

fn RefAlias() -> i32 {
  var x: i32 = 5;
  match (x) {
    case ref a: i32 => { a = 7; }
  }
  return x;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_binding.carbon'
// CHECK:STDOUT: source_filename = "var_binding.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CTwoVarArms.Main(i32 %x) #0 !dbg !16 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.var = alloca i32, align 4, !dbg !23
// CHECK:STDOUT:   %b.var = alloca i32, align 4, !dbg !33
// CHECK:STDOUT:   br i1 true, label %.loc22_21.1, label %.loc22_21.2, !dbg !22
// CHECK:STDOUT:
// CHECK:STDOUT: .loc22_21.1:                                      ; preds = %entry
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %a.var), !dbg !23
// CHECK:STDOUT:   store i32 %x, ptr %a.var, align 4, !dbg !23
// CHECK:STDOUT:   %.loc22_25 = load i32, ptr %a.var, align 4, !dbg !25
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.call = icmp sgt i32 %.loc22_25, 9, !dbg !25
// CHECK:STDOUT:   br i1 %Int.as.OrderedWith.impl.Greater.call, label %.loc22_30.1, label %.loc22_30.2, !dbg !22
// CHECK:STDOUT:
// CHECK:STDOUT: .loc22_30.2:                                      ; preds = %.loc22_21.1
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %a.var), !dbg !23
// CHECK:STDOUT:   br label %.loc22_21.2, !dbg !22
// CHECK:STDOUT:
// CHECK:STDOUT: .loc22_30.1:                                      ; preds = %.loc22_21.1
// CHECK:STDOUT:   %.loc22_41 = load i32, ptr %a.var, align 4, !dbg !29
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc22 = add i32 %.loc22_41, 1, !dbg !29
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call.loc22, ptr %a.var, align 4, !dbg !28
// CHECK:STDOUT:   %.loc22_55 = load i32, ptr %a.var, align 4, !dbg !30
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %a.var), !dbg !23
// CHECK:STDOUT:   ret i32 %.loc22_55, !dbg !31
// CHECK:STDOUT:
// CHECK:STDOUT: .loc22_21.2:                                      ; preds = %.loc22_30.2, %entry
// CHECK:STDOUT:   br i1 true, label %match.case.then, label %match.done, !dbg !32
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then:                                  ; preds = %.loc22_21.2
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !33
// CHECK:STDOUT:   store i32 %x, ptr %b.var, align 4, !dbg !33
// CHECK:STDOUT:   %.loc23_30 = load i32, ptr %b.var, align 4, !dbg !36
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc23 = add i32 %.loc23_30, 2, !dbg !36
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call.loc23, ptr %b.var, align 4, !dbg !35
// CHECK:STDOUT:   %.loc23_44 = load i32, ptr %b.var, align 4, !dbg !37
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %b.var), !dbg !33
// CHECK:STDOUT:   ret i32 %.loc23_44, !dbg !38
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %.loc22_21.2
// CHECK:STDOUT:   ret i32 -2, !dbg !40
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CVarTuple.Main(ptr %p) #0 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.var = alloca { i32, i32 }, align 4, !dbg !49
// CHECK:STDOUT:   br i1 true, label %match.case.then, label %match.done, !dbg !48
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then:                                  ; preds = %entry
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.var), !dbg !49
// CHECK:STDOUT:   %tuple.elem0.loc29_10.1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %p, i32 0, i32 0, !dbg !47
// CHECK:STDOUT:   %tuple.elem0.loc29_10.1.tuple.elem.load = load i32, ptr %tuple.elem0.loc29_10.1.tuple.elem, align 4, !dbg !47
// CHECK:STDOUT:   %tuple.elem0.loc29_10.2.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.var, i32 0, i32 0, !dbg !47
// CHECK:STDOUT:   store i32 %tuple.elem0.loc29_10.1.tuple.elem.load, ptr %tuple.elem0.loc29_10.2.tuple.elem, align 4, !dbg !47
// CHECK:STDOUT:   %tuple.elem1.loc29_10.1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %p, i32 0, i32 1, !dbg !47
// CHECK:STDOUT:   %tuple.elem1.loc29_10.1.tuple.elem.load = load i32, ptr %tuple.elem1.loc29_10.1.tuple.elem, align 4, !dbg !47
// CHECK:STDOUT:   %tuple.elem1.loc29_10.2.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.var, i32 0, i32 1, !dbg !47
// CHECK:STDOUT:   store i32 %tuple.elem1.loc29_10.1.tuple.elem.load, ptr %tuple.elem1.loc29_10.2.tuple.elem, align 4, !dbg !47
// CHECK:STDOUT:   %tuple.elem0.loc30.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.var, i32 0, i32 0, !dbg !49
// CHECK:STDOUT:   %tuple.elem1.loc30.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.var, i32 0, i32 1, !dbg !49
// CHECK:STDOUT:   %.loc30_40 = load i32, ptr %tuple.elem0.loc30.tuple.elem, align 4, !dbg !53
// CHECK:STDOUT:   %.loc30_44 = load i32, ptr %tuple.elem1.loc30.tuple.elem, align 4, !dbg !54
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc30_40, %.loc30_44, !dbg !53
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %tuple.elem0.loc30.tuple.elem, align 4, !dbg !52
// CHECK:STDOUT:   %.loc30_54 = load i32, ptr %tuple.elem0.loc30.tuple.elem, align 4, !dbg !55
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %.var), !dbg !49
// CHECK:STDOUT:   ret i32 %.loc30_54, !dbg !56
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %entry
// CHECK:STDOUT:   ret i32 -2, !dbg !58
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !60 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !62
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !62
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !62
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !62
// CHECK:STDOUT:   ret void, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRefAlias.Main() #0 !dbg !64 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.var = alloca i32, align 4, !dbg !67
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %x.var), !dbg !67
// CHECK:STDOUT:   store i32 5, ptr %x.var, align 4, !dbg !67
// CHECK:STDOUT:   br i1 true, label %match.case.then, label %match.case.else, !dbg !70
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then:                                  ; preds = %entry
// CHECK:STDOUT:   store i32 7, ptr %x.var, align 4, !dbg !72
// CHECK:STDOUT:   br label %match.done, !dbg !73
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else:                                  ; preds = %entry
// CHECK:STDOUT:   br label %match.done, !dbg !73
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else, %match.case.then
// CHECK:STDOUT:   %.loc40 = load i32, ptr %x.var, align 4, !dbg !74
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %x.var), !dbg !67
// CHECK:STDOUT:   ret i32 %.loc40, !dbg !75
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !77 {
// CHECK:STDOUT:   ret void, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %t) #0 !dbg !84 {
// CHECK:STDOUT:   call void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %t), !dbg !88
// CHECK:STDOUT:   ret void, !dbg !89
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "var_binding.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!6, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !9}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{!6}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = distinct !DISubprogram(name: "TwoVarArms", linkageName: "_CTwoVarArms.Main", scope: null, file: !4, line: 20, type: !8, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !41)
// CHECK:STDOUT: !17 = !DILocalVariable(arg: 1, scope: !16, type: !6)
// CHECK:STDOUT: !22 = !DILocation(line: 22, column: 21, scope: !16)
// CHECK:STDOUT: !23 = !DILocation(line: 22, column: 10, scope: !16)
// CHECK:STDOUT: !25 = !DILocation(line: 22, column: 25, scope: !16)
// CHECK:STDOUT: !26 = !{null, !6}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !DILocation(line: 22, column: 37, scope: !16)
// CHECK:STDOUT: !29 = !DILocation(line: 22, column: 41, scope: !16)
// CHECK:STDOUT: !30 = !DILocation(line: 22, column: 55, scope: !16)
// CHECK:STDOUT: !31 = !DILocation(line: 22, column: 48, scope: !16)
// CHECK:STDOUT: !32 = !DILocation(line: 23, column: 5, scope: !16)
// CHECK:STDOUT: !33 = !DILocation(line: 23, column: 10, scope: !16)
// CHECK:STDOUT: !35 = !DILocation(line: 23, column: 26, scope: !16)
// CHECK:STDOUT: !36 = !DILocation(line: 23, column: 30, scope: !16)
// CHECK:STDOUT: !37 = !DILocation(line: 23, column: 44, scope: !16)
// CHECK:STDOUT: !38 = !DILocation(line: 23, column: 37, scope: !16)
// CHECK:STDOUT: !40 = !DILocation(line: 25, column: 3, scope: !16)
// CHECK:STDOUT: !41 = !{!17}
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "VarTuple", linkageName: "_CVarTuple.Main", scope: null, file: !4, line: 28, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !59)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 1, scope: !42, type: !9)
// CHECK:STDOUT: !47 = !DILocation(line: 29, column: 10, scope: !42)
// CHECK:STDOUT: !48 = !DILocation(line: 30, column: 5, scope: !42)
// CHECK:STDOUT: !49 = !DILocation(line: 30, column: 10, scope: !42)
// CHECK:STDOUT: !52 = !DILocation(line: 30, column: 36, scope: !42)
// CHECK:STDOUT: !53 = !DILocation(line: 30, column: 40, scope: !42)
// CHECK:STDOUT: !54 = !DILocation(line: 30, column: 44, scope: !42)
// CHECK:STDOUT: !55 = !DILocation(line: 30, column: 54, scope: !42)
// CHECK:STDOUT: !56 = !DILocation(line: 30, column: 47, scope: !42)
// CHECK:STDOUT: !58 = !DILocation(line: 32, column: 3, scope: !42)
// CHECK:STDOUT: !59 = !{!43}
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "Op", linkageName: "_COp.35f6012581c5aabb:core.SubobjectDestroy.Core", scope: null, file: !4, line: 30, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !63)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !9)
// CHECK:STDOUT: !62 = !DILocation(line: 30, column: 10, scope: !60)
// CHECK:STDOUT: !63 = !{!61}
// CHECK:STDOUT: !64 = distinct !DISubprogram(name: "RefAlias", linkageName: "_CRefAlias.Main", scope: null, file: !4, line: 35, type: !15, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !67 = !DILocation(line: 36, column: 3, scope: !64)
// CHECK:STDOUT: !70 = !DILocation(line: 38, column: 5, scope: !64)
// CHECK:STDOUT: !72 = !DILocation(line: 38, column: 26, scope: !64)
// CHECK:STDOUT: !73 = !DILocation(line: 37, column: 3, scope: !64)
// CHECK:STDOUT: !74 = !DILocation(line: 40, column: 10, scope: !64)
// CHECK:STDOUT: !75 = !DILocation(line: 40, column: 3, scope: !64)
// CHECK:STDOUT: !76 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !77 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !76, line: 36, type: !27, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !83)
// CHECK:STDOUT: !78 = !DILocalVariable(arg: 1, scope: !77, type: !6)
// CHECK:STDOUT: !82 = !DILocation(line: 36, column: 1, scope: !77)
// CHECK:STDOUT: !83 = !{!78}
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ffbc82e0019b7bf2", scope: null, file: !76, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !90)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 1, scope: !84, type: !9)
// CHECK:STDOUT: !88 = !DILocation(line: 38, column: 5, scope: !84)
// CHECK:STDOUT: !89 = !DILocation(line: 36, column: 1, scope: !84)
// CHECK:STDOUT: !90 = !{!85}
// CHECK:STDOUT:
