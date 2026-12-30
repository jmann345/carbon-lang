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
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @OptInt.val = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>, align 4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CSome.OptInt.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !13 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_15.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !15
// CHECK:STDOUT:   %.loc17_15.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !15
// CHECK:STDOUT:   %.loc17_15.5.Some = getelementptr inbounds nuw i8, ptr %.loc17_15.4.payload, i64 0, !dbg !15
// CHECK:STDOUT:   %.loc18_15.2.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !16
// CHECK:STDOUT:   store { i32 } %.loc18_15.2.tuple.init, ptr %.loc17_15.5.Some, align 4, !dbg !15
// CHECK:STDOUT:   store i8 0, ptr %.loc17_15.1.discriminant, align 1, !dbg !15
// CHECK:STDOUT:   ret void, !dbg !15
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRootVar.Main(ptr %o) #0 !dbg !18 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.var = alloca { i32 }, align 4, !dbg !25
// CHECK:STDOUT:   %.loc24_28.3.discriminant = getelementptr inbounds nuw i8, ptr %o, i64 0, !dbg !24
// CHECK:STDOUT:   %.loc24_28.4 = load i8, ptr %.loc24_28.3.discriminant, align 1, !dbg !24
// CHECK:STDOUT:   %.loc24_28.41 = trunc i8 %.loc24_28.4 to i1, !dbg !24
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc24 = icmp eq i1 false, %.loc24_28.41, !dbg !24
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc24, label %match.case.then.loc24, label %match.case.else.loc24, !dbg !24
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc24:                            ; preds = %entry
// CHECK:STDOUT:   %.loc24_28.7.payload = getelementptr inbounds nuw i8, ptr %o, i64 4, !dbg !24
// CHECK:STDOUT:   %.loc24_28.8.Some = getelementptr inbounds nuw i8, ptr %.loc24_28.7.payload, i64 0, !dbg !24
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.var), !dbg !25
// CHECK:STDOUT:   %tuple.elem0.loc24_28.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc24_28.8.Some, i64 0, !dbg !24
// CHECK:STDOUT:   %.loc24_28.9 = load i32, ptr %tuple.elem0.loc24_28.tuple.elem, align 4, !dbg !24
// CHECK:STDOUT:   %.loc24_28.10.tuple.init = insertvalue { i32 } poison, i32 %.loc24_28.9, 0, !dbg !24
// CHECK:STDOUT:   store { i32 } %.loc24_28.10.tuple.init, ptr %.var, align 4, !dbg !25
// CHECK:STDOUT:   %tuple.elem0.loc24_10.tuple.elem = getelementptr inbounds nuw i8, ptr %.var, i64 0, !dbg !25
// CHECK:STDOUT:   %.loc24_37 = load i32, ptr %tuple.elem0.loc24_10.tuple.elem, align 4, !dbg !28
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc24_37, 1, !dbg !28
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %tuple.elem0.loc24_10.tuple.elem, align 4, !dbg !27
// CHECK:STDOUT:   %.loc24_51 = load i32, ptr %tuple.elem0.loc24_10.tuple.elem, align 4, !dbg !29
// CHECK:STDOUT:   ret i32 %.loc24_51, !dbg !30
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc24:                            ; preds = %entry
// CHECK:STDOUT:   %.loc25_16.3.discriminant = getelementptr inbounds nuw i8, ptr %o, i64 0, !dbg !31
// CHECK:STDOUT:   %.loc25_16.4 = load i8, ptr %.loc25_16.3.discriminant, align 1, !dbg !31
// CHECK:STDOUT:   %.loc25_16.42 = trunc i8 %.loc25_16.4 to i1, !dbg !31
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc25 = icmp eq i1 true, %.loc25_16.42, !dbg !31
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc25, label %match.case.then.loc25, label %match.case.else.loc25, !dbg !31
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc25:                            ; preds = %match.case.else.loc25, %match.case.else.loc24
// CHECK:STDOUT:   ret i32 0, !dbg !32
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc25:                            ; preds = %match.case.else.loc24
// CHECK:STDOUT:   br label %match.case.then.loc25, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CPayloadVar.Main(ptr %o) #0 !dbg !35 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %n.var = alloca i32, align 4, !dbg !42
// CHECK:STDOUT:   %.loc32_28.3.discriminant = getelementptr inbounds nuw i8, ptr %o, i64 0, !dbg !41
// CHECK:STDOUT:   %.loc32_28.4 = load i8, ptr %.loc32_28.3.discriminant, align 1, !dbg !41
// CHECK:STDOUT:   %.loc32_28.41 = trunc i8 %.loc32_28.4 to i1, !dbg !41
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc32 = icmp eq i1 false, %.loc32_28.41, !dbg !41
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc32, label %match.case.then.loc32, label %match.case.else.loc32, !dbg !41
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc32:                            ; preds = %entry
// CHECK:STDOUT:   %.loc32_28.7.payload = getelementptr inbounds nuw i8, ptr %o, i64 4, !dbg !41
// CHECK:STDOUT:   %.loc32_28.8.Some = getelementptr inbounds nuw i8, ptr %.loc32_28.7.payload, i64 0, !dbg !41
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc32_28.8.Some, i64 0, !dbg !41
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %n.var), !dbg !42
// CHECK:STDOUT:   %.loc32_28.9 = load i32, ptr %tuple.elem0.tuple.elem, align 4, !dbg !41
// CHECK:STDOUT:   store i32 %.loc32_28.9, ptr %n.var, align 4, !dbg !42
// CHECK:STDOUT:   %.loc32_37 = load i32, ptr %n.var, align 4, !dbg !45
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc32_37, 2, !dbg !45
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %n.var, align 4, !dbg !44
// CHECK:STDOUT:   %.loc32_51 = load i32, ptr %n.var, align 4, !dbg !46
// CHECK:STDOUT:   ret i32 %.loc32_51, !dbg !47
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc32:                            ; preds = %entry
// CHECK:STDOUT:   %.loc33_16.3.discriminant = getelementptr inbounds nuw i8, ptr %o, i64 0, !dbg !48
// CHECK:STDOUT:   %.loc33_16.4 = load i8, ptr %.loc33_16.3.discriminant, align 1, !dbg !48
// CHECK:STDOUT:   %.loc33_16.42 = trunc i8 %.loc33_16.4 to i1, !dbg !48
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc33 = icmp eq i1 true, %.loc33_16.42, !dbg !48
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc33, label %match.case.then.loc33, label %match.case.else.loc33, !dbg !48
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc33:                            ; preds = %match.case.else.loc33, %match.case.else.loc32
// CHECK:STDOUT:   ret i32 0, !dbg !49
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc33:                            ; preds = %match.case.else.loc32
// CHECK:STDOUT:   br label %match.case.then.loc33, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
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
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.OptInt.Main", scope: null, file: !4, line: 17, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !17)
// CHECK:STDOUT: !14 = !DILocalVariable(arg: 1, scope: !13, type: !6)
// CHECK:STDOUT: !15 = !DILocation(line: 17, column: 1, scope: !13)
// CHECK:STDOUT: !16 = !DILocation(line: 18, column: 15, scope: !13)
// CHECK:STDOUT: !17 = !{!14}
// CHECK:STDOUT: !18 = distinct !DISubprogram(name: "RootVar", linkageName: "_CRootVar.Main", scope: null, file: !4, line: 22, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !34)
// CHECK:STDOUT: !19 = !DILocalVariable(arg: 1, scope: !18, type: !8)
// CHECK:STDOUT: !24 = !DILocation(line: 24, column: 5, scope: !18)
// CHECK:STDOUT: !25 = !DILocation(line: 24, column: 10, scope: !18)
// CHECK:STDOUT: !27 = !DILocation(line: 24, column: 33, scope: !18)
// CHECK:STDOUT: !28 = !DILocation(line: 24, column: 37, scope: !18)
// CHECK:STDOUT: !29 = !DILocation(line: 24, column: 51, scope: !18)
// CHECK:STDOUT: !30 = !DILocation(line: 24, column: 44, scope: !18)
// CHECK:STDOUT: !31 = !DILocation(line: 25, column: 5, scope: !18)
// CHECK:STDOUT: !32 = !DILocation(line: 25, column: 21, scope: !18)
// CHECK:STDOUT: !33 = !DILocation(line: 23, column: 3, scope: !18)
// CHECK:STDOUT: !34 = !{!19}
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "PayloadVar", linkageName: "_CPayloadVar.Main", scope: null, file: !4, line: 30, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !51)
// CHECK:STDOUT: !36 = !DILocalVariable(arg: 1, scope: !35, type: !8)
// CHECK:STDOUT: !41 = !DILocation(line: 32, column: 5, scope: !35)
// CHECK:STDOUT: !42 = !DILocation(line: 32, column: 16, scope: !35)
// CHECK:STDOUT: !44 = !DILocation(line: 32, column: 33, scope: !35)
// CHECK:STDOUT: !45 = !DILocation(line: 32, column: 37, scope: !35)
// CHECK:STDOUT: !46 = !DILocation(line: 32, column: 51, scope: !35)
// CHECK:STDOUT: !47 = !DILocation(line: 32, column: 44, scope: !35)
// CHECK:STDOUT: !48 = !DILocation(line: 33, column: 5, scope: !35)
// CHECK:STDOUT: !49 = !DILocation(line: 33, column: 21, scope: !35)
// CHECK:STDOUT: !50 = !DILocation(line: 31, column: 3, scope: !35)
// CHECK:STDOUT: !51 = !{!36}
// CHECK:STDOUT:
