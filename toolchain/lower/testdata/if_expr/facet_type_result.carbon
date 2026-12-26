// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/if_expr/facet_type_result.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/if_expr/facet_type_result.carbon

// The value of an `if` expression with a facet type formed with `&` is passed
// to the resumption block as a `type` value.

interface I {}
interface K {}
interface J(X: type) {}

impl i32 as I {}
impl i32 as K {}
impl i32 as J(bool) {}

fn Combined[T: I & K](p: T*) -> T* {
  var q: (if true then T else T)* = p;
  return q;
}

fn Symbolic[X: type, U: J(X) & I](unused x: X*, p: U*) -> U* {
  var q: (if true then U else U)* = p;
  return q;
}

fn Use(p: i32*, b: bool*) -> i32* {
  return Symbolic(b, Combined(p));
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'facet_type_result.carbon'
// CHECK:STDOUT: source_filename = "facet_type_result.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %type.0 = type {}
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CUse.Main(ptr %p, ptr %b) #0 !dbg !9 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Combined.call = call ptr @_CCombined.Main.097c4b666c5e26e9(ptr %p), !dbg !18
// CHECK:STDOUT:   %Symbolic.call = call ptr @_CSymbolic.Main.e63c08992509112b(ptr %b, ptr %Combined.call), !dbg !21
// CHECK:STDOUT:   ret ptr %Symbolic.call, !dbg !22
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CCombined.Main.097c4b666c5e26e9(ptr %p) #0 !dbg !24 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %q.var = alloca ptr, align 8, !dbg !29
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %q.var), !dbg !29
// CHECK:STDOUT:   store ptr %p, ptr %q.var, align 8, !dbg !29
// CHECK:STDOUT:   br label %.loc25_14, !dbg !31
// CHECK:STDOUT:
// CHECK:STDOUT: .loc25_14:                                        ; preds = %entry
// CHECK:STDOUT:   br i1 true, label %if.expr.then, label %if.expr.else, !dbg !32
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.then:                                     ; preds = %.loc25_14
// CHECK:STDOUT:   br label %if.expr.result, !dbg !32
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.else:                                     ; preds = %.loc25_14
// CHECK:STDOUT:   br label %if.expr.result, !dbg !32
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.result:                                   ; preds = %if.expr.else, %if.expr.then
// CHECK:STDOUT:   %0 = phi %type.0 [ zeroinitializer, %if.expr.then ], [ zeroinitializer, %if.expr.else ]
// CHECK:STDOUT:   br label %.loc25_8, !dbg !31
// CHECK:STDOUT:
// CHECK:STDOUT: .loc25_8:                                         ; preds = %if.expr.result
// CHECK:STDOUT:   %.loc26 = load ptr, ptr %q.var, align 8, !dbg !34
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f423b9f01c8c6e27(ptr %q.var), !dbg !29
// CHECK:STDOUT:   ret ptr %.loc26, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CSymbolic.Main.e63c08992509112b(ptr %x, ptr %p) #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %q.var = alloca ptr, align 8, !dbg !46
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %q.var), !dbg !46
// CHECK:STDOUT:   store ptr %p, ptr %q.var, align 8, !dbg !46
// CHECK:STDOUT:   br label %.loc30_14, !dbg !48
// CHECK:STDOUT:
// CHECK:STDOUT: .loc30_14:                                        ; preds = %entry
// CHECK:STDOUT:   br i1 true, label %if.expr.then, label %if.expr.else, !dbg !49
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.then:                                     ; preds = %.loc30_14
// CHECK:STDOUT:   br label %if.expr.result, !dbg !49
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.else:                                     ; preds = %.loc30_14
// CHECK:STDOUT:   br label %if.expr.result, !dbg !49
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.result:                                   ; preds = %if.expr.else, %if.expr.then
// CHECK:STDOUT:   %0 = phi %type.0 [ zeroinitializer, %if.expr.then ], [ zeroinitializer, %if.expr.else ]
// CHECK:STDOUT:   br label %.loc30_8, !dbg !48
// CHECK:STDOUT:
// CHECK:STDOUT: .loc30_8:                                         ; preds = %if.expr.result
// CHECK:STDOUT:   %.loc31 = load ptr, ptr %q.var, align 8, !dbg !51
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f423b9f01c8c6e27(ptr %q.var), !dbg !46
// CHECK:STDOUT:   ret ptr %.loc31, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f423b9f01c8c6e27(ptr %t) #0 !dbg !55 {
// CHECK:STDOUT:   ret void, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f423b9f01c8c6e27, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "facet_type_result.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !7 = !{!6, !6, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !4, line: 34, type: !8, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !23)
// CHECK:STDOUT: !10 = !DILocalVariable(arg: 1, scope: !9, type: !6)
// CHECK:STDOUT: !11 = !DILocalVariable(arg: 2, scope: !9, type: !6)
// CHECK:STDOUT: !18 = !DILocation(line: 35, column: 22, scope: !9)
// CHECK:STDOUT: !19 = !{!6, !6}
// CHECK:STDOUT: !20 = !DISubroutineType(types: !19)
// CHECK:STDOUT: !21 = !DILocation(line: 35, column: 10, scope: !9)
// CHECK:STDOUT: !22 = !DILocation(line: 35, column: 3, scope: !9)
// CHECK:STDOUT: !23 = !{!10, !11}
// CHECK:STDOUT: !24 = distinct !DISubprogram(name: "Combined", linkageName: "_CCombined.Main.097c4b666c5e26e9", scope: null, file: !4, line: 24, type: !20, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !38)
// CHECK:STDOUT: !25 = !DILocalVariable(arg: 1, scope: !24, type: !6)
// CHECK:STDOUT: !29 = !DILocation(line: 25, column: 3, scope: !24)
// CHECK:STDOUT: !31 = !DILocation(line: 0, scope: !24)
// CHECK:STDOUT: !32 = !DILocation(line: 25, column: 11, scope: !24)
// CHECK:STDOUT: !34 = !DILocation(line: 26, column: 10, scope: !24)
// CHECK:STDOUT: !35 = !{null, !6}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = !DILocation(line: 26, column: 3, scope: !24)
// CHECK:STDOUT: !38 = !{!25}
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "Symbolic", linkageName: "_CSymbolic.Main.e63c08992509112b", scope: null, file: !4, line: 29, type: !8, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !53)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !6)
// CHECK:STDOUT: !41 = !DILocalVariable(arg: 2, scope: !39, type: !6)
// CHECK:STDOUT: !46 = !DILocation(line: 30, column: 3, scope: !39)
// CHECK:STDOUT: !48 = !DILocation(line: 0, scope: !39)
// CHECK:STDOUT: !49 = !DILocation(line: 30, column: 11, scope: !39)
// CHECK:STDOUT: !51 = !DILocation(line: 31, column: 10, scope: !39)
// CHECK:STDOUT: !52 = !DILocation(line: 31, column: 3, scope: !39)
// CHECK:STDOUT: !53 = !{!40, !41}
// CHECK:STDOUT: !54 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !55 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f423b9f01c8c6e27", scope: null, file: !54, line: 32, type: !36, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !61)
// CHECK:STDOUT: !56 = !DILocalVariable(arg: 1, scope: !55, type: !6)
// CHECK:STDOUT: !60 = !DILocation(line: 32, column: 1, scope: !55)
// CHECK:STDOUT: !61 = !{!56}
// CHECK:STDOUT:
