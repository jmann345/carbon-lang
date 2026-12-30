// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/choice/payload_layout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/choice/payload_layout.carbon

// The F-007k layout arbiter (fork/w5-choice/plan.md risk R-6): the payload
// region must lower as a single `[N x i8]` byte array whose size is the MAX
// over the payload tuples — 16 bytes here: (i64, i32) is 12 bytes rounded up
// to its 8-byte alignment; (i32) is 4 — with every payload tuple accessed at
// byte offset 0. Sequential (non-overlapping) layout would produce a visibly
// larger array and a nonzero offset for one of the constructors' stores. The
// `None` constant additionally pins the payload-covering constant of a
// payload-carrying choice: a struct constant whose payload element is poison
// (the `UninitializedValue` lowering).

choice Sized {
  Small(a: i32),
  Large(a: i64, b: i32),
  None
}

let global_none: Sized = Sized.None;

fn MakeSmall(n: i32) -> Sized {
  return Sized.Small(n);
}

fn MakeLarge(a: i64, b: i32) -> Sized {
  return Sized.Large(a, b);
}

fn Classify(s: Sized) -> i32 {
  match (s) {
    case .None => { return 0; }
    default => { return 1; }
  }
  return -1;
}

fn Use(n: i32) {
  // The payloads are trivially destructible: scope exit makes no destroy call.
  // CHECK:STDERR:        ╭─┤ payload_layout.carbon:[[@LINE+6]]:7
  // CHECK:STDERR: ->     │   var v: Sized = MakeSmall(n);
  // CHECK:STDERR:        ·       ━━━━┳━━━
  // CHECK:STDERR:        ·           ┗━━┫ warning: binding `v` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var v: Sized = MakeSmall(n);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'payload_layout.carbon'
// CHECK:STDOUT: source_filename = "payload_layout.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Sized.val = internal constant <{ <{ i2, [7 x i8] }>, [16 x i8] }> <{ <{ i2, [7 x i8] }> <{ i2 -2, [7 x i8] zeroinitializer }>, [16 x i8] zeroinitializer }>, align 8
// CHECK:STDOUT: @_Cglobal_none.Main = constant ptr @Sized.val.global_none
// CHECK:STDOUT: @Sized.val.global_none = internal constant <{ <{ i2, [7 x i8] }>, [16 x i8] }> <{ <{ i2, [7 x i8] }> <{ i2 -2, [7 x i8] zeroinitializer }>, [16 x i8] zeroinitializer }>, align 8
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CSmall.Sized.Main(ptr sret(<{ <{ i2, [7 x i8] }>, [16 x i8] }>) %return, i32 %_) #0 !dbg !18 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc23_14.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !20
// CHECK:STDOUT:   %.loc23_14.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !20
// CHECK:STDOUT:   %.loc23_14.5.Small = getelementptr inbounds nuw i8, ptr %.loc23_14.4.payload, i64 0, !dbg !20
// CHECK:STDOUT:   %.loc24_16.2.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !21
// CHECK:STDOUT:   store { i32 } %.loc24_16.2.tuple.init, ptr %.loc23_14.5.Small, align 4, !dbg !20
// CHECK:STDOUT:   store i8 0, ptr %.loc23_14.1.discriminant, align 1, !dbg !20
// CHECK:STDOUT:   ret void, !dbg !20
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CLarge.Sized.Main(ptr sret(<{ <{ i2, [7 x i8] }>, [16 x i8] }>) %return, i64 %_, i32 %_1) #0 !dbg !23 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc23_14.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !26
// CHECK:STDOUT:   %.loc23_14.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !26
// CHECK:STDOUT:   %.loc23_14.5.Large = getelementptr inbounds nuw i8, ptr %.loc23_14.4.payload, i64 0, !dbg !26
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc23_14.5.Large, i64 0, !dbg !27
// CHECK:STDOUT:   store i64 %_, ptr %tuple.elem0.tuple.elem, align 8, !dbg !27
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc23_14.5.Large, i64 8, !dbg !27
// CHECK:STDOUT:   store i32 %_1, ptr %tuple.elem1.tuple.elem, align 4, !dbg !27
// CHECK:STDOUT:   store i8 1, ptr %.loc23_14.1.discriminant, align 1, !dbg !26
// CHECK:STDOUT:   ret void, !dbg !26
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeSmall.Main(ptr sret(<{ <{ i2, [7 x i8] }>, [16 x i8] }>) %return, i32 %n) #0 !dbg !29 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSmall.Sized.Main(ptr %return, i32 %n), !dbg !35
// CHECK:STDOUT:   ret void, !dbg !36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeLarge.Main(ptr sret(<{ <{ i2, [7 x i8] }>, [16 x i8] }>) %return, i64 %a, i32 %b) #0 !dbg !38 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CLarge.Sized.Main(ptr %return, i64 %a, i32 %b), !dbg !47
// CHECK:STDOUT:   ret void, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CClassify.Main(ptr %s) #0 !dbg !50 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc41_16.3.discriminant = getelementptr inbounds nuw i8, ptr %s, i64 0, !dbg !56
// CHECK:STDOUT:   %.loc41_16.4 = load i8, ptr %.loc41_16.3.discriminant, align 1, !dbg !56
// CHECK:STDOUT:   %.loc41_16.41 = trunc i8 %.loc41_16.4 to i2, !dbg !56
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i2 -2, %.loc41_16.41, !dbg !56
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %match.case.then, label %match.case.else, !dbg !56
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 0, !dbg !57
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 1, !dbg !58
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(i32 %n) #0 !dbg !60 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.var = alloca <{ <{ i2, [7 x i8] }>, [16 x i8] }>, align 8, !dbg !63
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %v.var), !dbg !63
// CHECK:STDOUT:   call void @_CMakeSmall.Main(ptr %v.var, i32 %n), !dbg !65
// CHECK:STDOUT:   ret void, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !71 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "payload_layout.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!9, !6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!9, !7, !6}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{!6, !9}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = !{null, !6}
// CHECK:STDOUT: !17 = !DISubroutineType(types: !16)
// CHECK:STDOUT: !18 = distinct !DISubprogram(name: "Small", linkageName: "_CSmall.Sized.Main", scope: null, file: !4, line: 23, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !22)
// CHECK:STDOUT: !19 = !DILocalVariable(arg: 1, scope: !18, type: !6)
// CHECK:STDOUT: !20 = !DILocation(line: 23, column: 1, scope: !18)
// CHECK:STDOUT: !21 = !DILocation(line: 24, column: 16, scope: !18)
// CHECK:STDOUT: !22 = !{!19}
// CHECK:STDOUT: !23 = distinct !DISubprogram(name: "Large", linkageName: "_CLarge.Sized.Main", scope: null, file: !4, line: 23, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !28)
// CHECK:STDOUT: !24 = !DILocalVariable(arg: 1, scope: !23, type: !7)
// CHECK:STDOUT: !25 = !DILocalVariable(arg: 2, scope: !23, type: !6)
// CHECK:STDOUT: !26 = !DILocation(line: 23, column: 1, scope: !23)
// CHECK:STDOUT: !27 = !DILocation(line: 25, column: 24, scope: !23)
// CHECK:STDOUT: !28 = !{!24, !25}
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "MakeSmall", linkageName: "_CMakeSmall.Main", scope: null, file: !4, line: 31, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !37)
// CHECK:STDOUT: !30 = !DILocalVariable(arg: 1, scope: !29, type: !6)
// CHECK:STDOUT: !35 = !DILocation(line: 32, column: 10, scope: !29)
// CHECK:STDOUT: !36 = !DILocation(line: 32, column: 3, scope: !29)
// CHECK:STDOUT: !37 = !{!30}
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "MakeLarge", linkageName: "_CMakeLarge.Main", scope: null, file: !4, line: 35, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !49)
// CHECK:STDOUT: !39 = !DILocalVariable(arg: 1, scope: !38, type: !7)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 2, scope: !38, type: !6)
// CHECK:STDOUT: !47 = !DILocation(line: 36, column: 10, scope: !38)
// CHECK:STDOUT: !48 = !DILocation(line: 36, column: 3, scope: !38)
// CHECK:STDOUT: !49 = !{!39, !40}
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "Classify", linkageName: "_CClassify.Main", scope: null, file: !4, line: 39, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !59)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 1, scope: !50, type: !9)
// CHECK:STDOUT: !56 = !DILocation(line: 41, column: 5, scope: !50)
// CHECK:STDOUT: !57 = !DILocation(line: 41, column: 21, scope: !50)
// CHECK:STDOUT: !58 = !DILocation(line: 42, column: 18, scope: !50)
// CHECK:STDOUT: !59 = !{!51}
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !4, line: 47, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !68)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !6)
// CHECK:STDOUT: !63 = !DILocation(line: 55, column: 3, scope: !60)
// CHECK:STDOUT: !65 = !DILocation(line: 55, column: 18, scope: !60)
// CHECK:STDOUT: !67 = !DILocation(line: 47, column: 1, scope: !60)
// CHECK:STDOUT: !68 = !{!61}
// CHECK:STDOUT: !69 = !{null}
// CHECK:STDOUT: !70 = !DISubroutineType(types: !69)
// CHECK:STDOUT: !71 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !4, type: !70, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !72 = !DILocation(line: 0, scope: !71)
// CHECK:STDOUT:
