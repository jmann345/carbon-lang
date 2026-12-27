// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/function/generic/import_call_incomplete_signature.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/function/generic/import_call_incomplete_signature.carbon

// A generic function of a library calls a function whose parameter and result
// types this file never completes. Naming the function here first declares it
// with an inexact signature. When this file lowers the generic's specific, the
// call passes the generic's own file as a fallback, where the types are
// complete, and the inexact declaration is replaced by the exact one.

// --- lib.carbon

library "[[@TEST_NAME]]";

class Param { var n: i32; }
class Result { var a: i32; var b: i32; var c: i32; }

class Maker {
  fn Make(p: Param) -> Result;
}

fn Maker.Make(p: Param) -> Result { return {.a = p.n, .b = 0, .c = 0}; }

fn CallMake[T: type](unused x: T) -> i32 {
  let p: Param = {.n = 5};
  var r: Result = Maker.Make(p);
  return r.a;
}

// --- use.carbon

library "[[@TEST_NAME]]";

import library "lib";

fn Take[T: type](unused t: T) {}

fn Run() -> i32 {
  // Naming the function lowers a declaration of it in this file, before the
  // specific of `CallMake` calls it.
  Take(Maker.Make);
  return CallMake(1 as i32);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'lib.carbon'
// CHECK:STDOUT: source_filename = "lib.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Param.val = internal constant { i32 } { i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Maker.Main(ptr sret({ i32, i32, i32 }) %return, ptr %p) #0 !dbg !10 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_51.1.n = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !15
// CHECK:STDOUT:   %.loc11_51.2 = load i32, ptr %.loc11_51.1.n, align 4, !dbg !15
// CHECK:STDOUT:   %.loc11_69.2.a = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !16
// CHECK:STDOUT:   store i32 %.loc11_51.2, ptr %.loc11_69.2.a, align 4, !dbg !16
// CHECK:STDOUT:   %.loc11_69.5.b = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !16
// CHECK:STDOUT:   %.loc11_69.8.c = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !16
// CHECK:STDOUT:   store i32 0, ptr %.loc11_69.5.b, align 4, !dbg !16
// CHECK:STDOUT:   store i32 0, ptr %.loc11_69.8.c, align 4, !dbg !16
// CHECK:STDOUT:   ret void, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Maker.Main", scope: null, file: !4, line: 11, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !18)
// CHECK:STDOUT: !11 = !DILocalVariable(arg: 1, scope: !10, type: !7)
// CHECK:STDOUT: !15 = !DILocation(line: 11, column: 50, scope: !10)
// CHECK:STDOUT: !16 = !DILocation(line: 11, column: 44, scope: !10)
// CHECK:STDOUT: !17 = !DILocation(line: 11, column: 37, scope: !10)
// CHECK:STDOUT: !18 = !{!11}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use.carbon'
// CHECK:STDOUT: source_filename = "use.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @const = internal constant { i32 } { i32 5 }
// CHECK:STDOUT: @const.anon = internal constant { i32 } { i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CTake.Main.d371a96090df5675(), !dbg !28
// CHECK:STDOUT:   %CallMake.call = call i32 @_CCallMake.Main.55456748a8a2eb70(i32 1), !dbg !29
// CHECK:STDOUT:   ret i32 %CallMake.call, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CTake.Main.d371a96090df5675() #0 !dbg !33 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CCallMake.Main.55456748a8a2eb70(i32 %x) #0 !dbg !36 {
// CHECK:STDOUT:   %temp = alloca { i32 }, align 4, !dbg !41
// CHECK:STDOUT:   %1 = alloca { i32, i32, i32 }, align 4, !dbg !44
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !41
// CHECK:STDOUT:   %n = getelementptr inbounds nuw i8, ptr %temp, i64 0, !dbg !41
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %temp, ptr align 4 @const.anon, i64 4, i1 false), !dbg !41
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !44
// CHECK:STDOUT:   call void @_CMake.Maker.Main(ptr %1, ptr @const.anon), !dbg !46
// CHECK:STDOUT:   %a = getelementptr inbounds nuw i8, ptr %1, i64 0, !dbg !48
// CHECK:STDOUT:   %2 = load i32, ptr %a, align 4, !dbg !48
// CHECK:STDOUT:   ret i32 %2, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake.Maker.Main(ptr sret({ i32, i32, i32 }), ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!20}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !19 = !DIFile(filename: "use.carbon", directory: "")
// CHECK:STDOUT: !20 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !19, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !21 = !{!6}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !23 = !{null}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !19, line: 8, type: !22, spFlags: DISPFlagDefinition, unit: !20)
// CHECK:STDOUT: !28 = !DILocation(line: 11, column: 3, scope: !25)
// CHECK:STDOUT: !29 = !DILocation(line: 12, column: 10, scope: !25)
// CHECK:STDOUT: !30 = !{!6, !6}
// CHECK:STDOUT: !31 = !DISubroutineType(types: !30)
// CHECK:STDOUT: !32 = !DILocation(line: 12, column: 3, scope: !25)
// CHECK:STDOUT: !33 = distinct !DISubprogram(name: "Take", linkageName: "_CTake.Main.d371a96090df5675", scope: null, file: !19, line: 6, type: !24, spFlags: DISPFlagDefinition, unit: !20)
// CHECK:STDOUT: !35 = !DILocation(line: 6, column: 1, scope: !33)
// CHECK:STDOUT: !36 = distinct !DISubprogram(name: "CallMake", linkageName: "_CCallMake.Main.55456748a8a2eb70", scope: null, file: !4, line: 13, type: !31, spFlags: DISPFlagDefinition, unit: !20, retainedNodes: !50)
// CHECK:STDOUT: !37 = !DILocalVariable(arg: 1, scope: !36, type: !6)
// CHECK:STDOUT: !41 = !DILocation(line: 14, column: 18, scope: !36)
// CHECK:STDOUT: !44 = !DILocation(line: 15, column: 3, scope: !36)
// CHECK:STDOUT: !46 = !DILocation(line: 15, column: 19, scope: !36)
// CHECK:STDOUT: !48 = !DILocation(line: 16, column: 10, scope: !36)
// CHECK:STDOUT: !49 = !DILocation(line: 16, column: 3, scope: !36)
// CHECK:STDOUT: !50 = !{!37}
// CHECK:STDOUT:
