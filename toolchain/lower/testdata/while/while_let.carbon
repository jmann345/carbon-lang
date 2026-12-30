// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/while/while_let.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/while/while_let.carbon

// while-let lowers with zero lowering changes (W-012): the loop header
// re-evaluates the initializer and branches on the discriminant compare
// into `while.body`/`while.done`; the payload is read in the body.

choice OptInt {
  Some(x: i32),
  None
}
fn Next(n: i32) -> OptInt {
  if (n > 0) {
    return OptInt.Some(n - 1);
  }
  return OptInt.None;
}

fn F(start: i32) -> i32 {
  var cur: i32 = start;
  while (let .Some(x: i32) = Next(cur)) {
    cur = x;
  }
  return cur;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'while_let.carbon'
// CHECK:STDOUT: source_filename = "while_let.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @OptInt.val = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>, align 4
// CHECK:STDOUT: @OptInt.val.Copy.WithSelf.Op.call = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>, align 4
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
// CHECK:STDOUT: define void @_CNext.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %n) #0 !dbg !18 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.call = icmp sgt i32 %n, 0, !dbg !23
// CHECK:STDOUT:   br i1 %Int.as.OrderedWith.impl.Greater.call, label %if.then, label %if.else, !dbg !24
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call = sub i32 %n, 1, !dbg !25
// CHECK:STDOUT:   call void @_CSome.OptInt.Main(ptr %return, i32 %Int.as.SubWith.impl.Op.call), !dbg !26
// CHECK:STDOUT:   ret void, !dbg !27
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 4 @OptInt.val.Copy.WithSelf.Op.call, i64 8, i1 false), !dbg !28
// CHECK:STDOUT:   ret void, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CF.Main(i32 %start) #0 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %cur.var = alloca i32, align 4, !dbg !35
// CHECK:STDOUT:   %.loc30_38.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !40
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %cur.var), !dbg !35
// CHECK:STDOUT:   store i32 %start, ptr %cur.var, align 4, !dbg !35
// CHECK:STDOUT:   br label %while.cond, !dbg !38
// CHECK:STDOUT:
// CHECK:STDOUT: while.cond:                                       ; preds = %while.body, %entry
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc30_38.1.temp), !dbg !40
// CHECK:STDOUT:   %.loc30_35 = load i32, ptr %cur.var, align 4, !dbg !39
// CHECK:STDOUT:   call void @_CNext.Main(ptr %.loc30_38.1.temp, i32 %.loc30_35), !dbg !40
// CHECK:STDOUT:   %.loc30_39.3.discriminant = getelementptr inbounds nuw i8, ptr %.loc30_38.1.temp, i64 0, !dbg !38
// CHECK:STDOUT:   %.loc30_39.4 = load i8, ptr %.loc30_39.3.discriminant, align 1, !dbg !38
// CHECK:STDOUT:   %.loc30_39.41 = trunc i8 %.loc30_39.4 to i1, !dbg !38
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 false, %.loc30_39.41, !dbg !38
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %while.body, label %while.done, !dbg !38
// CHECK:STDOUT:
// CHECK:STDOUT: while.body:                                       ; preds = %while.cond
// CHECK:STDOUT:   %.loc30_39.7.payload = getelementptr inbounds nuw i8, ptr %.loc30_38.1.temp, i64 4, !dbg !38
// CHECK:STDOUT:   %.loc30_39.8.Some = getelementptr inbounds nuw i8, ptr %.loc30_39.7.payload, i64 0, !dbg !38
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc30_39.8.Some, i64 0, !dbg !38
// CHECK:STDOUT:   %.loc30_39.9 = load i32, ptr %tuple.elem0.tuple.elem, align 4, !dbg !38
// CHECK:STDOUT:   store i32 %.loc30_39.9, ptr %cur.var, align 4, !dbg !42
// CHECK:STDOUT:   br label %while.cond, !dbg !44
// CHECK:STDOUT:
// CHECK:STDOUT: while.done:                                       ; preds = %while.cond
// CHECK:STDOUT:   %.loc33 = load i32, ptr %cur.var, align 4, !dbg !45
// CHECK:STDOUT:   ret i32 %.loc33, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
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
// CHECK:STDOUT: !4 = !DIFile(filename: "while_let.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{!8, !6}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = !{!6, !6}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.OptInt.Main", scope: null, file: !4, line: 17, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !17)
// CHECK:STDOUT: !14 = !DILocalVariable(arg: 1, scope: !13, type: !6)
// CHECK:STDOUT: !15 = !DILocation(line: 17, column: 1, scope: !13)
// CHECK:STDOUT: !16 = !DILocation(line: 18, column: 15, scope: !13)
// CHECK:STDOUT: !17 = !{!14}
// CHECK:STDOUT: !18 = distinct !DISubprogram(name: "Next", linkageName: "_CNext.Main", scope: null, file: !4, line: 21, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !29)
// CHECK:STDOUT: !19 = !DILocalVariable(arg: 1, scope: !18, type: !6)
// CHECK:STDOUT: !23 = !DILocation(line: 22, column: 7, scope: !18)
// CHECK:STDOUT: !24 = !DILocation(line: 22, column: 6, scope: !18)
// CHECK:STDOUT: !25 = !DILocation(line: 23, column: 24, scope: !18)
// CHECK:STDOUT: !26 = !DILocation(line: 23, column: 12, scope: !18)
// CHECK:STDOUT: !27 = !DILocation(line: 23, column: 5, scope: !18)
// CHECK:STDOUT: !28 = !DILocation(line: 25, column: 3, scope: !18)
// CHECK:STDOUT: !29 = !{!19}
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !4, line: 28, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !47)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 1, scope: !30, type: !6)
// CHECK:STDOUT: !35 = !DILocation(line: 29, column: 3, scope: !30)
// CHECK:STDOUT: !38 = !DILocation(line: 30, column: 9, scope: !30)
// CHECK:STDOUT: !39 = !DILocation(line: 30, column: 35, scope: !30)
// CHECK:STDOUT: !40 = !DILocation(line: 30, column: 30, scope: !30)
// CHECK:STDOUT: !42 = !DILocation(line: 31, column: 5, scope: !30)
// CHECK:STDOUT: !44 = !DILocation(line: 30, column: 3, scope: !30)
// CHECK:STDOUT: !45 = !DILocation(line: 33, column: 10, scope: !30)
// CHECK:STDOUT: !46 = !DILocation(line: 33, column: 3, scope: !30)
// CHECK:STDOUT: !47 = !{!31}
// CHECK:STDOUT:
