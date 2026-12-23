// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/tuple/from_global_elements.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/tuple/from_global_elements.carbon

var pair: (i32, i32);

fn TakeTuple(t: (i32, i32));
fn TakeStruct(s: {.a: i32, .b: (i32, i32)});

// The elements of the literals are references that are constants, but the values
// there are read when the function runs.
fn Run() {
  TakeTuple((pair.1, pair.0));
  TakeStruct({.a = pair.0, .b = (pair.1, 1)});
}

class C {
  var x: i32;
  var y: i32;
}

// The same for the elements of a temporary object that is a constant.
fn FromTemporary() {
  TakeTuple((({.x = 1, .y = 2} as C).y, 3));
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'from_global_elements.carbon'
// CHECK:STDOUT: source_filename = "from_global_elements.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cpair.Main = global { i32, i32 } zeroinitializer
// CHECK:STDOUT: @C.val = internal constant { i32, i32 } { i32 1, i32 2 }
// CHECK:STDOUT: @C.val.loc32_32.1 = internal constant { i32, i32 } { i32 1, i32 2 }
// CHECK:STDOUT: @tuple.05e.loc32_42.4 = internal constant { i32, i32 } { i32 2, i32 3 }
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CTakeTuple.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CTakeStruct.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.loc21 = alloca { i32, i32 }, align 4, !dbg !33
// CHECK:STDOUT:   %tuple.loc22 = alloca { i32, i32 }, align 4, !dbg !37
// CHECK:STDOUT:   %struct = alloca { i32, ptr }, align 8, !dbg !38
// CHECK:STDOUT:   %.loc21_18 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_Cpair.Main, i64 4), align 4, !dbg !31
// CHECK:STDOUT:   %.loc21_26 = load i32, ptr @_Cpair.Main, align 4, !dbg !32
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.loc21), !dbg !33
// CHECK:STDOUT:   %tuple.loc211 = getelementptr inbounds nuw i8, ptr %tuple.loc21, i64 0, !dbg !33
// CHECK:STDOUT:   store i32 %.loc21_18, ptr %tuple.loc211, align 4, !dbg !33
// CHECK:STDOUT:   %tuple.loc212 = getelementptr inbounds nuw i8, ptr %tuple.loc21, i64 4, !dbg !33
// CHECK:STDOUT:   store i32 %.loc21_26, ptr %tuple.loc212, align 4, !dbg !33
// CHECK:STDOUT:   call void @_CTakeTuple.Main(ptr %tuple.loc21), !dbg !34
// CHECK:STDOUT:   %.loc22_24 = load i32, ptr @_Cpair.Main, align 4, !dbg !35
// CHECK:STDOUT:   %.loc22_38 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_Cpair.Main, i64 4), align 4, !dbg !36
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.loc22), !dbg !37
// CHECK:STDOUT:   %tuple.loc223 = getelementptr inbounds nuw i8, ptr %tuple.loc22, i64 0, !dbg !37
// CHECK:STDOUT:   store i32 %.loc22_38, ptr %tuple.loc223, align 4, !dbg !37
// CHECK:STDOUT:   %tuple.loc224 = getelementptr inbounds nuw i8, ptr %tuple.loc22, i64 4, !dbg !37
// CHECK:STDOUT:   store i32 1, ptr %tuple.loc224, align 4, !dbg !37
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %struct), !dbg !38
// CHECK:STDOUT:   %struct5 = getelementptr inbounds nuw i8, ptr %struct, i64 0, !dbg !38
// CHECK:STDOUT:   store i32 %.loc22_24, ptr %struct5, align 4, !dbg !38
// CHECK:STDOUT:   %struct6 = getelementptr inbounds nuw i8, ptr %struct, i64 8, !dbg !38
// CHECK:STDOUT:   store ptr %tuple.loc22, ptr %struct6, align 8, !dbg !38
// CHECK:STDOUT:   call void @_CTakeStruct.Main(ptr %struct), !dbg !39
// CHECK:STDOUT:   ret i32 0, !dbg !40
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CFromTemporary.Main() #0 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc32_30.3.temp = alloca { i32, i32 }, align 4, !dbg !42
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc32_30.3.temp), !dbg !42
// CHECK:STDOUT:   %.loc32_30.4.x = getelementptr inbounds nuw i8, ptr %.loc32_30.3.temp, i64 0, !dbg !42
// CHECK:STDOUT:   %.loc32_30.7.y = getelementptr inbounds nuw i8, ptr %.loc32_30.3.temp, i64 4, !dbg !42
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc32_30.3.temp, ptr align 4 @C.val.loc32_32.1, i64 8, i1 false), !dbg !42
// CHECK:STDOUT:   %.loc32_37.1.y = getelementptr inbounds nuw i8, ptr %.loc32_30.3.temp, i64 4, !dbg !43
// CHECK:STDOUT:   call void @_CTakeTuple.Main(ptr @tuple.05e.loc32_42.4), !dbg !45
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
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !47 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "from_global_elements.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !26 = !{!22}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !{null}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !20, line: 20, type: !27, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !31 = !DILocation(line: 21, column: 14, scope: !30)
// CHECK:STDOUT: !32 = !DILocation(line: 21, column: 22, scope: !30)
// CHECK:STDOUT: !33 = !DILocation(line: 21, column: 13, scope: !30)
// CHECK:STDOUT: !34 = !DILocation(line: 21, column: 3, scope: !30)
// CHECK:STDOUT: !35 = !DILocation(line: 22, column: 20, scope: !30)
// CHECK:STDOUT: !36 = !DILocation(line: 22, column: 34, scope: !30)
// CHECK:STDOUT: !37 = !DILocation(line: 22, column: 33, scope: !30)
// CHECK:STDOUT: !38 = !DILocation(line: 22, column: 14, scope: !30)
// CHECK:STDOUT: !39 = !DILocation(line: 22, column: 3, scope: !30)
// CHECK:STDOUT: !40 = !DILocation(line: 20, column: 1, scope: !30)
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "FromTemporary", linkageName: "_CFromTemporary.Main", scope: null, file: !20, line: 31, type: !29, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !42 = !DILocation(line: 32, column: 15, scope: !41)
// CHECK:STDOUT: !43 = !DILocation(line: 32, column: 14, scope: !41)
// CHECK:STDOUT: !45 = !DILocation(line: 32, column: 3, scope: !41)
// CHECK:STDOUT: !46 = !DILocation(line: 31, column: 1, scope: !41)
// CHECK:STDOUT: !47 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !20, type: !29, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !49 = !DILocation(line: 0, scope: !47)
// CHECK:STDOUT:
