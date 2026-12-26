// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/const/from_literal.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/const/from_literal.carbon

// A literal converted to `const T` is converted to `T` where the literal is
// still a constant, and then `const` is added, so no conversion that only the
// compiler can evaluate is left for run time.

fn Var() -> i32 {
  var a: const i32 = 10;
  return a;
}

fn Let() -> i64 {
  let b: const i64 = 20;
  return b;
}

fn Param(_: const i32) -> const u8 { return 255; }

fn CallParam() -> i32 {
  Param(4);
  return 0;
}

fn ExplicitAs() -> i32 {
  return 9 as const i32;
}

fn Bool() -> bool {
  var c: const bool = true;
  return c;
}

fn InGeneric[T: type](_: T) -> i32 {
  var k: const i32 = 5;
  return k;
}

fn CallGeneric() -> i32 {
  return InGeneric(true);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'from_literal.carbon'
// CHECK:STDOUT: source_filename = "from_literal.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CVar.Main() #0 !dbg !18 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.var = alloca i32, align 4, !dbg !21
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %a.var), !dbg !21
// CHECK:STDOUT:   store i32 10, ptr %a.var, align 4, !dbg !21
// CHECK:STDOUT:   %.loc19_11.3 = load i32, ptr %a.var, align 4, !dbg !24
// CHECK:STDOUT:   ret i32 %.loc19_11.3, !dbg !24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CLet.Main() #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 20, !dbg !31
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i8 @_CParam.Main(i32 %_) #0 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i8 -1, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallParam.Main() #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Param.call = call i8 @_CParam.Main(i32 4), !dbg !42
// CHECK:STDOUT:   ret i32 0, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CExplicitAs.Main() #0 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 9, !dbg !47
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CBool.Main() #0 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %c.var = alloca i1, align 1, !dbg !51
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %c.var), !dbg !51
// CHECK:STDOUT:   %const.as.Copy.impl.Op.call = call i1 @"_COp.52b08fd2ad6c3e09:Copy.Core.fe21bc844604a478"(i1 true), !dbg !51
// CHECK:STDOUT:   %0 = zext i1 %const.as.Copy.impl.Op.call to i8, !dbg !51
// CHECK:STDOUT:   store i8 %0, ptr %c.var, align 1, !dbg !51
// CHECK:STDOUT:   %.loc40_11.3 = load i8, ptr %c.var, align 1, !dbg !56
// CHECK:STDOUT:   %.loc40_11.31 = trunc i8 %.loc40_11.3 to i1, !dbg !56
// CHECK:STDOUT:   ret i1 %.loc40_11.31, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallGeneric.Main() #0 !dbg !57 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %InGeneric.call = call i32 @_CInGeneric.Main.a4c7fafe8a72cac4(i1 true), !dbg !60
// CHECK:STDOUT:   ret i32 %InGeneric.call, !dbg !63
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_COp.52b08fd2ad6c3e09:Copy.Core.fe21bc844604a478"(i1 %self) #0 !dbg !65 {
// CHECK:STDOUT:   ret i1 %self, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CInGeneric.Main.a4c7fafe8a72cac4(i1 %_) #0 !dbg !74 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %k.var = alloca i32, align 4, !dbg !79
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %k.var), !dbg !79
// CHECK:STDOUT:   store i32 5, ptr %k.var, align 4, !dbg !79
// CHECK:STDOUT:   %.loc45_11.3 = load i32, ptr %k.var, align 4, !dbg !82
// CHECK:STDOUT:   ret i32 %.loc45_11.3, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 2, 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "from_literal.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !{!6}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = !{!7}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !14 = !{!13, !6}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = !{!13}
// CHECK:STDOUT: !17 = !DISubroutineType(types: !16)
// CHECK:STDOUT: !18 = distinct !DISubprogram(name: "Var", linkageName: "_CVar.Main", scope: null, file: !4, line: 17, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !21 = !DILocation(line: 18, column: 3, scope: !18)
// CHECK:STDOUT: !24 = !DILocation(line: 19, column: 3, scope: !18)
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "Let", linkageName: "_CLet.Main", scope: null, file: !4, line: 22, type: !12, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !31 = !DILocation(line: 24, column: 3, scope: !25)
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "Param", linkageName: "_CParam.Main", scope: null, file: !4, line: 27, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !38)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 1, scope: !32, type: !6)
// CHECK:STDOUT: !37 = !DILocation(line: 27, column: 38, scope: !32)
// CHECK:STDOUT: !38 = !{!33}
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "CallParam", linkageName: "_CCallParam.Main", scope: null, file: !4, line: 29, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !42 = !DILocation(line: 30, column: 3, scope: !39)
// CHECK:STDOUT: !43 = !DILocation(line: 31, column: 3, scope: !39)
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "ExplicitAs", linkageName: "_CExplicitAs.Main", scope: null, file: !4, line: 34, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !47 = !DILocation(line: 35, column: 3, scope: !44)
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "Bool", linkageName: "_CBool.Main", scope: null, file: !4, line: 38, type: !17, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !51 = !DILocation(line: 39, column: 3, scope: !48)
// CHECK:STDOUT: !52 = !{!13, !13}
// CHECK:STDOUT: !53 = !DISubroutineType(types: !52)
// CHECK:STDOUT: !56 = !DILocation(line: 40, column: 3, scope: !48)
// CHECK:STDOUT: !57 = distinct !DISubprogram(name: "CallGeneric", linkageName: "_CCallGeneric.Main", scope: null, file: !4, line: 48, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !60 = !DILocation(line: 49, column: 10, scope: !57)
// CHECK:STDOUT: !61 = !{!6, !13}
// CHECK:STDOUT: !62 = !DISubroutineType(types: !61)
// CHECK:STDOUT: !63 = !DILocation(line: 49, column: 3, scope: !57)
// CHECK:STDOUT: !64 = !DIFile(filename: "{{.*}}/prelude/copy.carbon", directory: "")
// CHECK:STDOUT: !65 = distinct !DISubprogram(name: "Op", linkageName: "_COp.52b08fd2ad6c3e09:Copy.Core.fe21bc844604a478", scope: null, file: !64, line: 23, type: !53, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !73)
// CHECK:STDOUT: !66 = !DILocalVariable(arg: 1, scope: !65, type: !13)
// CHECK:STDOUT: !72 = !DILocation(line: 23, column: 25, scope: !65)
// CHECK:STDOUT: !73 = !{!66}
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "InGeneric", linkageName: "_CInGeneric.Main.a4c7fafe8a72cac4", scope: null, file: !4, line: 43, type: !62, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !83)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !13)
// CHECK:STDOUT: !79 = !DILocation(line: 44, column: 3, scope: !74)
// CHECK:STDOUT: !82 = !DILocation(line: 45, column: 3, scope: !74)
// CHECK:STDOUT: !83 = !{!75}
// CHECK:STDOUT:
