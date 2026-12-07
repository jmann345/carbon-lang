// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/match/var_alternative.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/match/var_alternative.carbon

// The var-alternative lane in a `case` (W-012 §1.1): one alloca per arm for
// the payload tuple, initialized by copy from the payload region in the
// arm's body block; writes through the binding hit the arm's own storage.

choice OptInt {
  Some(x: i32),
  None
}

fn RootVar(o: OptInt) -> i32 {
  match (o) {
    case var .Some(n: i32) => { n = n + 1; return n; }
    case .None => { return 0; }
  }
  return -1;
}

fn PayloadVar(o: OptInt) -> i32 {
  match (o) {
    case .Some(var n: i32) => { n = n + 2; return n; }
    case .None => { return 0; }
  }
  return -1;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_alternative.carbon'
// CHECK:STDOUT: source_filename = "var_alternative.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @OptInt.val = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CSome.OptInt.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !15 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_15.1.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !17
// CHECK:STDOUT:   %.loc17_15.4.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !17
// CHECK:STDOUT:   %.loc17_15.5.Some = getelementptr inbounds nuw [4 x i8], ptr %.loc17_15.4.payload, i32 0, i32 0, !dbg !17
// CHECK:STDOUT:   %.loc18_15.2.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !18
// CHECK:STDOUT:   store { i32 } %.loc18_15.2.tuple.init, ptr %.loc17_15.5.Some, align 4, !dbg !17
// CHECK:STDOUT:   store i8 0, ptr %.loc17_15.1.discriminant, align 1, !dbg !17
// CHECK:STDOUT:   ret void, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRootVar.Main(ptr %o) #0 !dbg !20 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.var = alloca { i32 }, align 4, !dbg !27
// CHECK:STDOUT:   %.loc24_28.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %o, i32 0, i32 0, !dbg !26
// CHECK:STDOUT:   %.loc24_28.4 = load i8, ptr %.loc24_28.3.discriminant, align 1, !dbg !26
// CHECK:STDOUT:   %.loc24_28.41 = trunc i8 %.loc24_28.4 to i1, !dbg !26
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc24 = icmp eq i1 false, %.loc24_28.41, !dbg !26
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc24, label %match.case.then.loc24, label %match.case.else.loc24, !dbg !26
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc24:                            ; preds = %entry
// CHECK:STDOUT:   %.loc24_28.7.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %o, i32 0, i32 1, !dbg !26
// CHECK:STDOUT:   %.loc24_28.8.Some = getelementptr inbounds nuw [4 x i8], ptr %.loc24_28.7.payload, i32 0, i32 0, !dbg !26
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.var), !dbg !27
// CHECK:STDOUT:   %tuple.elem0.loc24_28.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc24_28.8.Some, i32 0, i32 0, !dbg !26
// CHECK:STDOUT:   %.loc24_28.9 = load i32, ptr %tuple.elem0.loc24_28.tuple.elem, align 4, !dbg !26
// CHECK:STDOUT:   %.loc24_28.10.tuple.init = insertvalue { i32 } poison, i32 %.loc24_28.9, 0, !dbg !26
// CHECK:STDOUT:   store { i32 } %.loc24_28.10.tuple.init, ptr %.var, align 4, !dbg !27
// CHECK:STDOUT:   %tuple.elem0.loc24_10.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.var, i32 0, i32 0, !dbg !27
// CHECK:STDOUT:   %.loc24_37 = load i32, ptr %tuple.elem0.loc24_10.tuple.elem, align 4, !dbg !30
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc24_37, 1, !dbg !30
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %tuple.elem0.loc24_10.tuple.elem, align 4, !dbg !29
// CHECK:STDOUT:   %.loc24_51 = load i32, ptr %tuple.elem0.loc24_10.tuple.elem, align 4, !dbg !31
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4635d7e6af44e91a(ptr %.var), !dbg !27
// CHECK:STDOUT:   ret i32 %.loc24_51, !dbg !32
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc24:                            ; preds = %entry
// CHECK:STDOUT:   %.loc25_16.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %o, i32 0, i32 0, !dbg !33
// CHECK:STDOUT:   %.loc25_16.4 = load i8, ptr %.loc25_16.3.discriminant, align 1, !dbg !33
// CHECK:STDOUT:   %.loc25_16.42 = trunc i8 %.loc25_16.4 to i1, !dbg !33
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc25 = icmp eq i1 true, %.loc25_16.42, !dbg !33
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc25, label %match.case.then.loc25, label %match.done, !dbg !33
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc25:                            ; preds = %match.case.else.loc24
// CHECK:STDOUT:   ret i32 0, !dbg !34
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else.loc24
// CHECK:STDOUT:   ret i32 -1, !dbg !36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.294984b7f996c3ff:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !38 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !40
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !40
// CHECK:STDOUT:   ret void, !dbg !40
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CPayloadVar.Main(ptr %o) #0 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %n.var = alloca i32, align 4, !dbg !51
// CHECK:STDOUT:   %.loc32_28.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %o, i32 0, i32 0, !dbg !50
// CHECK:STDOUT:   %.loc32_28.4 = load i8, ptr %.loc32_28.3.discriminant, align 1, !dbg !50
// CHECK:STDOUT:   %.loc32_28.41 = trunc i8 %.loc32_28.4 to i1, !dbg !50
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc32 = icmp eq i1 false, %.loc32_28.41, !dbg !50
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc32, label %match.case.then.loc32, label %match.case.else.loc32, !dbg !50
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc32:                            ; preds = %entry
// CHECK:STDOUT:   %.loc32_28.7.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %o, i32 0, i32 1, !dbg !50
// CHECK:STDOUT:   %.loc32_28.8.Some = getelementptr inbounds nuw [4 x i8], ptr %.loc32_28.7.payload, i32 0, i32 0, !dbg !50
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc32_28.8.Some, i32 0, i32 0, !dbg !50
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %n.var), !dbg !51
// CHECK:STDOUT:   %.loc32_28.9 = load i32, ptr %tuple.elem0.tuple.elem, align 4, !dbg !50
// CHECK:STDOUT:   store i32 %.loc32_28.9, ptr %n.var, align 4, !dbg !51
// CHECK:STDOUT:   %.loc32_37 = load i32, ptr %n.var, align 4, !dbg !54
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc32_37, 2, !dbg !54
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %n.var, align 4, !dbg !53
// CHECK:STDOUT:   %.loc32_51 = load i32, ptr %n.var, align 4, !dbg !55
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %n.var), !dbg !51
// CHECK:STDOUT:   ret i32 %.loc32_51, !dbg !56
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc32:                            ; preds = %entry
// CHECK:STDOUT:   %.loc33_16.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %o, i32 0, i32 0, !dbg !57
// CHECK:STDOUT:   %.loc33_16.4 = load i8, ptr %.loc33_16.3.discriminant, align 1, !dbg !57
// CHECK:STDOUT:   %.loc33_16.42 = trunc i8 %.loc33_16.4 to i1, !dbg !57
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc33 = icmp eq i1 true, %.loc33_16.42, !dbg !57
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc33, label %match.case.then.loc33, label %match.done, !dbg !57
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc33:                            ; preds = %match.case.else.loc32
// CHECK:STDOUT:   ret i32 0, !dbg !58
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else.loc32
// CHECK:STDOUT:   ret i32 -1, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4635d7e6af44e91a(ptr %t) #0 !dbg !63 {
// CHECK:STDOUT:   call void @"_COp.294984b7f996c3ff:core.SubobjectDestroy.Core"(ptr %t), !dbg !67
// CHECK:STDOUT:   ret void, !dbg !68
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !70 {
// CHECK:STDOUT:   ret void, !dbg !75
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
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
// CHECK:STDOUT: !4 = !DIFile(filename: "var_alternative.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{!8, !6}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = !{!6, !8}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = !{null, !8}
// CHECK:STDOUT: !14 = !DISubroutineType(types: !13)
// CHECK:STDOUT: !15 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.OptInt.Main", scope: null, file: !4, line: 17, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !19)
// CHECK:STDOUT: !16 = !DILocalVariable(arg: 1, scope: !15, type: !6)
// CHECK:STDOUT: !17 = !DILocation(line: 17, column: 1, scope: !15)
// CHECK:STDOUT: !18 = !DILocation(line: 18, column: 15, scope: !15)
// CHECK:STDOUT: !19 = !{!16}
// CHECK:STDOUT: !20 = distinct !DISubprogram(name: "RootVar", linkageName: "_CRootVar.Main", scope: null, file: !4, line: 22, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !37)
// CHECK:STDOUT: !21 = !DILocalVariable(arg: 1, scope: !20, type: !8)
// CHECK:STDOUT: !26 = !DILocation(line: 24, column: 5, scope: !20)
// CHECK:STDOUT: !27 = !DILocation(line: 24, column: 10, scope: !20)
// CHECK:STDOUT: !29 = !DILocation(line: 24, column: 33, scope: !20)
// CHECK:STDOUT: !30 = !DILocation(line: 24, column: 37, scope: !20)
// CHECK:STDOUT: !31 = !DILocation(line: 24, column: 51, scope: !20)
// CHECK:STDOUT: !32 = !DILocation(line: 24, column: 44, scope: !20)
// CHECK:STDOUT: !33 = !DILocation(line: 25, column: 5, scope: !20)
// CHECK:STDOUT: !34 = !DILocation(line: 25, column: 21, scope: !20)
// CHECK:STDOUT: !36 = !DILocation(line: 27, column: 3, scope: !20)
// CHECK:STDOUT: !37 = !{!21}
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "Op", linkageName: "_COp.294984b7f996c3ff:core.SubobjectDestroy.Core", scope: null, file: !4, line: 24, type: !14, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !43)
// CHECK:STDOUT: !39 = !DILocalVariable(arg: 1, scope: !38, type: !8)
// CHECK:STDOUT: !40 = !DILocation(line: 24, column: 10, scope: !38)
// CHECK:STDOUT: !41 = !{null, !6}
// CHECK:STDOUT: !42 = !DISubroutineType(types: !41)
// CHECK:STDOUT: !43 = !{!39}
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "PayloadVar", linkageName: "_CPayloadVar.Main", scope: null, file: !4, line: 30, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !61)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 1, scope: !44, type: !8)
// CHECK:STDOUT: !50 = !DILocation(line: 32, column: 5, scope: !44)
// CHECK:STDOUT: !51 = !DILocation(line: 32, column: 16, scope: !44)
// CHECK:STDOUT: !53 = !DILocation(line: 32, column: 33, scope: !44)
// CHECK:STDOUT: !54 = !DILocation(line: 32, column: 37, scope: !44)
// CHECK:STDOUT: !55 = !DILocation(line: 32, column: 51, scope: !44)
// CHECK:STDOUT: !56 = !DILocation(line: 32, column: 44, scope: !44)
// CHECK:STDOUT: !57 = !DILocation(line: 33, column: 5, scope: !44)
// CHECK:STDOUT: !58 = !DILocation(line: 33, column: 21, scope: !44)
// CHECK:STDOUT: !60 = !DILocation(line: 35, column: 3, scope: !44)
// CHECK:STDOUT: !61 = !{!45}
// CHECK:STDOUT: !62 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !63 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4635d7e6af44e91a", scope: null, file: !62, line: 36, type: !14, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !69)
// CHECK:STDOUT: !64 = !DILocalVariable(arg: 1, scope: !63, type: !8)
// CHECK:STDOUT: !67 = !DILocation(line: 38, column: 5, scope: !63)
// CHECK:STDOUT: !68 = !DILocation(line: 36, column: 1, scope: !63)
// CHECK:STDOUT: !69 = !{!64}
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !62, line: 36, type: !42, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !76)
// CHECK:STDOUT: !71 = !DILocalVariable(arg: 1, scope: !70, type: !6)
// CHECK:STDOUT: !75 = !DILocation(line: 36, column: 1, scope: !70)
// CHECK:STDOUT: !76 = !{!71}
// CHECK:STDOUT:
