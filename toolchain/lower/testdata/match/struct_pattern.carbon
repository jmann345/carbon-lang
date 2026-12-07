// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/match/struct_pattern.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/match/struct_pattern.carbon

// Struct case patterns lower with ZERO lower-side code (W-077): the check
// layer desugars an arm to `struct_access` field reads (already lowered),
// `icmp` compares folded into one arm condition, and the landed dispatch
// CFG, with the arm's bindings re-extracted in the arm's body block. A
// subset+`_` arm reads only the fields it names; the trailing all-binding
// arm discharges exhaustiveness, so `Dispatch` needs no `default`.

fn Dispatch(p: {.tag: i32, .value: i32}) -> i32 {
  match (p) {
    case {.tag = 1, _} => { return 100; }
    case {.tag = 2, .value = v: i32} => { return v; }
    case {tag: i32, value: i32} => { return tag + value; }
  }
  return -2;
}

fn VarScrutinee() -> i32 {
  var s: {.a: i32, .b: i32} = {.a = 1, .b = 2};
  match (s) {
    case {.a = 1, b: i32} => { return b; }
    default => { return -1; }
  }
  return -2;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'struct_pattern.carbon'
// CHECK:STDOUT: source_filename = "struct_pattern.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @struct.940.loc30_3.1 = internal constant { i32, i32 } { i32 1, i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CDispatch.Main(ptr %p) #0 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_10.1.tag = getelementptr inbounds nuw { i32, i32 }, ptr %p, i32 0, i32 0, !dbg !19
// CHECK:STDOUT:   %.loc21_10.1.tag.load = load i32, ptr %.loc21_10.1.tag, align 4, !dbg !19
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call.loc22 = icmp eq i32 1, %.loc21_10.1.tag.load, !dbg !20
// CHECK:STDOUT:   br i1 %T.as_type.as.EqWith.impl.Equal.call.loc22, label %match.case.then.loc22, label %match.case.else.loc22, !dbg !20
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc22:                            ; preds = %entry
// CHECK:STDOUT:   ret i32 100, !dbg !21
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc22:                            ; preds = %entry
// CHECK:STDOUT:   %.loc21_10.2.tag = getelementptr inbounds nuw { i32, i32 }, ptr %p, i32 0, i32 0, !dbg !19
// CHECK:STDOUT:   %.loc21_10.2.tag.load = load i32, ptr %.loc21_10.2.tag, align 4, !dbg !19
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call.loc23 = icmp eq i32 2, %.loc21_10.2.tag.load, !dbg !22
// CHECK:STDOUT:   br i1 %T.as_type.as.EqWith.impl.Equal.call.loc23, label %match.case.then.loc23, label %match.case.else.loc23, !dbg !22
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc23:                            ; preds = %match.case.else.loc22
// CHECK:STDOUT:   %.loc21_10.3.value = getelementptr inbounds nuw { i32, i32 }, ptr %p, i32 0, i32 1, !dbg !19
// CHECK:STDOUT:   %.loc21_10.3.value.load = load i32, ptr %.loc21_10.3.value, align 4, !dbg !19
// CHECK:STDOUT:   ret i32 %.loc21_10.3.value.load, !dbg !25
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc23:                            ; preds = %match.case.else.loc22
// CHECK:STDOUT:   br i1 true, label %match.case.then.loc24, label %match.done, !dbg !26
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc24:                            ; preds = %match.case.else.loc23
// CHECK:STDOUT:   %.loc21_10.4.tag = getelementptr inbounds nuw { i32, i32 }, ptr %p, i32 0, i32 0, !dbg !19
// CHECK:STDOUT:   %.loc21_10.4.tag.load = load i32, ptr %.loc21_10.4.tag, align 4, !dbg !19
// CHECK:STDOUT:   %.loc21_10.5.value = getelementptr inbounds nuw { i32, i32 }, ptr %p, i32 0, i32 1, !dbg !19
// CHECK:STDOUT:   %.loc21_10.5.value.load = load i32, ptr %.loc21_10.5.value, align 4, !dbg !19
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc21_10.4.tag.load, %.loc21_10.5.value.load, !dbg !29
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !31
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else.loc23
// CHECK:STDOUT:   ret i32 -2, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CVarScrutinee.Main() #0 !dbg !35 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %s.var = alloca { i32, i32 }, align 4, !dbg !38
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %s.var), !dbg !38
// CHECK:STDOUT:   %.loc30_46.3.a = getelementptr inbounds nuw { i32, i32 }, ptr %s.var, i32 0, i32 0, !dbg !39
// CHECK:STDOUT:   %.loc30_46.6.b = getelementptr inbounds nuw { i32, i32 }, ptr %s.var, i32 0, i32 1, !dbg !39
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %s.var, ptr align 4 @struct.940.loc30_3.1, i64 8, i1 false), !dbg !38
// CHECK:STDOUT:   %.loc31_10.1.a = getelementptr inbounds nuw { i32, i32 }, ptr %s.var, i32 0, i32 0, !dbg !41
// CHECK:STDOUT:   %.loc31_10.2 = load i32, ptr %.loc31_10.1.a, align 4, !dbg !41
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call = icmp eq i32 1, %.loc31_10.2, !dbg !42
// CHECK:STDOUT:   br i1 %T.as_type.as.EqWith.impl.Equal.call, label %match.case.then, label %match.case.else, !dbg !42
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then:                                  ; preds = %entry
// CHECK:STDOUT:   %.loc31_10.3.b = getelementptr inbounds nuw { i32, i32 }, ptr %s.var, i32 0, i32 1, !dbg !41
// CHECK:STDOUT:   %.loc31_10.4 = load i32, ptr %.loc31_10.3.b, align 4, !dbg !41
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ad01ed096e1f14e2(ptr %s.var), !dbg !38
// CHECK:STDOUT:   ret i32 %.loc31_10.4, !dbg !45
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else:                                  ; preds = %entry
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ad01ed096e1f14e2(ptr %s.var), !dbg !38
// CHECK:STDOUT:   ret i32 -1, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.2508ed710019eba8:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !47 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc30_3.1.b = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !49
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc30_3.1.b), !dbg !49
// CHECK:STDOUT:   %.loc30_3.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !49
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc30_3.4.a), !dbg !49
// CHECK:STDOUT:   ret void, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ad01ed096e1f14e2(ptr %t) #0 !dbg !54 {
// CHECK:STDOUT:   call void @"_COp.2508ed710019eba8:core.SubobjectDestroy.Core"(ptr %t), !dbg !58
// CHECK:STDOUT:   ret void, !dbg !59
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !61 {
// CHECK:STDOUT:   ret void, !dbg !66
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ad01ed096e1f14e2, { 1, 0 }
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
// CHECK:STDOUT: !4 = !DIFile(filename: "struct_pattern.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!6, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = distinct !DISubprogram(name: "Dispatch", linkageName: "_CDispatch.Main", scope: null, file: !4, line: 20, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !34)
// CHECK:STDOUT: !15 = !DILocalVariable(arg: 1, scope: !14, type: !7)
// CHECK:STDOUT: !19 = !DILocation(line: 21, column: 10, scope: !14)
// CHECK:STDOUT: !20 = !DILocation(line: 22, column: 5, scope: !14)
// CHECK:STDOUT: !21 = !DILocation(line: 22, column: 29, scope: !14)
// CHECK:STDOUT: !22 = !DILocation(line: 23, column: 5, scope: !14)
// CHECK:STDOUT: !25 = !DILocation(line: 23, column: 43, scope: !14)
// CHECK:STDOUT: !26 = !DILocation(line: 24, column: 5, scope: !14)
// CHECK:STDOUT: !29 = !DILocation(line: 24, column: 45, scope: !14)
// CHECK:STDOUT: !31 = !DILocation(line: 24, column: 38, scope: !14)
// CHECK:STDOUT: !33 = !DILocation(line: 26, column: 3, scope: !14)
// CHECK:STDOUT: !34 = !{!15}
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "VarScrutinee", linkageName: "_CVarScrutinee.Main", scope: null, file: !4, line: 29, type: !11, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !38 = !DILocation(line: 30, column: 3, scope: !35)
// CHECK:STDOUT: !39 = !DILocation(line: 30, column: 31, scope: !35)
// CHECK:STDOUT: !41 = !DILocation(line: 31, column: 10, scope: !35)
// CHECK:STDOUT: !42 = !DILocation(line: 32, column: 5, scope: !35)
// CHECK:STDOUT: !45 = !DILocation(line: 32, column: 32, scope: !35)
// CHECK:STDOUT: !46 = !DILocation(line: 33, column: 18, scope: !35)
// CHECK:STDOUT: !47 = distinct !DISubprogram(name: "Op", linkageName: "_COp.2508ed710019eba8:core.SubobjectDestroy.Core", scope: null, file: !4, line: 30, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !52)
// CHECK:STDOUT: !48 = !DILocalVariable(arg: 1, scope: !47, type: !7)
// CHECK:STDOUT: !49 = !DILocation(line: 30, column: 3, scope: !47)
// CHECK:STDOUT: !50 = !{null, !6}
// CHECK:STDOUT: !51 = !DISubroutineType(types: !50)
// CHECK:STDOUT: !52 = !{!48}
// CHECK:STDOUT: !53 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ad01ed096e1f14e2", scope: null, file: !53, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !60)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 1, scope: !54, type: !7)
// CHECK:STDOUT: !58 = !DILocation(line: 38, column: 5, scope: !54)
// CHECK:STDOUT: !59 = !DILocation(line: 36, column: 1, scope: !54)
// CHECK:STDOUT: !60 = !{!55}
// CHECK:STDOUT: !61 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !53, line: 36, type: !51, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !67)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 1, scope: !61, type: !6)
// CHECK:STDOUT: !66 = !DILocation(line: 36, column: 1, scope: !61)
// CHECK:STDOUT: !67 = !{!62}
// CHECK:STDOUT:
