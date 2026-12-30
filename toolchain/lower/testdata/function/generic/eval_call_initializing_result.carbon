// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/function/generic/eval_call_initializing_result.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/function/generic/eval_call_initializing_result.carbon

// A call to an `eval fn` whose result is initialized in a return slot, with an
// argument that depends on a generic parameter, is evaluated in each specific.
// Each specific returns its own constant.

eval fn Pair(n: i32) -> (i32, i32) { return (n, n + 1); }

interface HasNumber { let Number: i32; }

class Three { extend impl as HasNumber where .Number = 3 {} }
class Five { extend impl as HasNumber where .Number = 5 {} }

fn Second[T: HasNumber](unused x: T) -> i32 { return Pair(T.Number).1; }

fn Run() -> i32 {
  let three: Three = {};
  let five: Five = {};
  return Second(three) + Second(five);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'eval_call_initializing_result.carbon'
// CHECK:STDOUT: source_filename = "eval_call_initializing_result.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Three.val = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT: @Five.val = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT: @tuple.859 = internal constant { i32, i32 } { i32 3, i32 4 }
// CHECK:STDOUT: @tuple.da0 = internal constant { i32, i32 } { i32 5, i32 6 }
// CHECK:STDOUT: @Three.val.loc27_23.4 = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT: @Five.val.loc28_21.4 = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT: @tuple.859.Pair.call.loc24_67.1 = internal constant { i32, i32 } { i32 3, i32 4 }
// CHECK:STDOUT: @tuple.da0.Pair.call.loc24_67.1 = internal constant { i32, i32 } { i32 5, i32 6 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CPair.Main(ptr sret({ i32, i32 }) %return, i32 %n) #0 !dbg !12 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %n, 1, !dbg !18
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !19
// CHECK:STDOUT:   store i32 %n, ptr %tuple.elem0.tuple.elem, align 4, !dbg !19
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !19
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %tuple.elem1.tuple.elem, align 4, !dbg !19
// CHECK:STDOUT:   ret void, !dbg !20
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !22 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc27_23.2.temp = alloca <{ [1 x i8] }>, align 1, !dbg !25
// CHECK:STDOUT:   %.loc28_21.2.temp = alloca <{ [1 x i8] }>, align 1, !dbg !28
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc27_23.2.temp), !dbg !25
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %.loc27_23.2.temp, ptr align 1 @Three.val.loc27_23.4, i64 0, i1 false), !dbg !25
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc28_21.2.temp), !dbg !28
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %.loc28_21.2.temp, ptr align 1 @Five.val.loc28_21.4, i64 0, i1 false), !dbg !28
// CHECK:STDOUT:   %Second.call.loc29_22 = call i32 @_CSecond.Main.9c0aee1141d0751d(ptr @Three.val.loc27_23.4), !dbg !32
// CHECK:STDOUT:   %Second.call.loc29_37 = call i32 @_CSecond.Main.8f88dbe063c90e1d(ptr @Five.val.loc28_21.4), !dbg !36
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Second.call.loc29_22, %Second.call.loc29_37, !dbg !32
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CSecond.Main.9c0aee1141d0751d(ptr %x) #0 !dbg !38 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_67.1.temp = alloca { i32, i32 }, align 4, !dbg !43
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc24_67.1.temp), !dbg !43
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc24_67.1.temp, ptr align 4 @tuple.859.Pair.call.loc24_67.1, i64 8, i1 false), !dbg !43
// CHECK:STDOUT:   %tuple.elem1.loc24_68.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc24_67.1.temp, i64 4, !dbg !43
// CHECK:STDOUT:   %.loc24_68 = load i32, ptr %tuple.elem1.loc24_68.1.tuple.elem, align 4, !dbg !43
// CHECK:STDOUT:   ret i32 %.loc24_68, !dbg !44
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CSecond.Main.8f88dbe063c90e1d(ptr %x) #0 !dbg !46 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_67.1.temp = alloca { i32, i32 }, align 4, !dbg !51
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc24_67.1.temp), !dbg !51
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc24_67.1.temp, ptr align 4 @tuple.da0.Pair.call.loc24_67.1, i64 8, i1 false), !dbg !51
// CHECK:STDOUT:   %tuple.elem1.loc24_68.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc24_67.1.temp, i64 4, !dbg !51
// CHECK:STDOUT:   %.loc24_68 = load i32, ptr %tuple.elem1.loc24_68.1.tuple.elem, align 4, !dbg !51
// CHECK:STDOUT:   ret i32 %.loc24_68, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 0, 1, 3, 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "eval_call_initializing_result.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = distinct !DISubprogram(name: "Pair", linkageName: "_CPair.Main", scope: null, file: !4, line: 17, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !21)
// CHECK:STDOUT: !13 = !DILocalVariable(arg: 1, scope: !12, type: !6)
// CHECK:STDOUT: !18 = !DILocation(line: 17, column: 49, scope: !12)
// CHECK:STDOUT: !19 = !DILocation(line: 17, column: 45, scope: !12)
// CHECK:STDOUT: !20 = !DILocation(line: 17, column: 38, scope: !12)
// CHECK:STDOUT: !21 = !{!13}
// CHECK:STDOUT: !22 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !4, line: 26, type: !11, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !25 = !DILocation(line: 27, column: 22, scope: !22)
// CHECK:STDOUT: !28 = !DILocation(line: 28, column: 20, scope: !22)
// CHECK:STDOUT: !32 = !DILocation(line: 29, column: 10, scope: !22)
// CHECK:STDOUT: !33 = !{!6, !7}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !36 = !DILocation(line: 29, column: 26, scope: !22)
// CHECK:STDOUT: !37 = !DILocation(line: 29, column: 3, scope: !22)
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "Second", linkageName: "_CSecond.Main.9c0aee1141d0751d", scope: null, file: !4, line: 24, type: !34, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !45)
// CHECK:STDOUT: !39 = !DILocalVariable(arg: 1, scope: !38, type: !7)
// CHECK:STDOUT: !43 = !DILocation(line: 24, column: 54, scope: !38)
// CHECK:STDOUT: !44 = !DILocation(line: 24, column: 47, scope: !38)
// CHECK:STDOUT: !45 = !{!39}
// CHECK:STDOUT: !46 = distinct !DISubprogram(name: "Second", linkageName: "_CSecond.Main.8f88dbe063c90e1d", scope: null, file: !4, line: 24, type: !34, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !53)
// CHECK:STDOUT: !47 = !DILocalVariable(arg: 1, scope: !46, type: !7)
// CHECK:STDOUT: !51 = !DILocation(line: 24, column: 54, scope: !46)
// CHECK:STDOUT: !52 = !DILocation(line: 24, column: 47, scope: !46)
// CHECK:STDOUT: !53 = !{!47}
// CHECK:STDOUT:
