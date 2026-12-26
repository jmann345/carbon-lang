// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/class/var_self_temporary.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/class/var_self_temporary.carbon

// In `x.F()`, `self` is "initialized by `x`"
// (docs/design/expressions/member_access.md). For a method that takes
// `var self`, a temporary object becomes its `self` without a copy, while a
// variable is copied.

class C {
  var id: i32;
  fn Get(var self) -> i32 { return self.id; }
  impl as Core.Copy { fn Op(self) -> Self; }
  impl as Core.DestroyImpl { fn Op(ref self); }
}

fn Make() -> C;

fn FromTemporary() -> i32 {
  return Make().Get();
}

fn FromVariable() -> i32 {
  var c: C = Make();
  return c.Get();
}

// Named but not called: the temporary is destroyed.
fn NotCalled() {
  Make().Get;
}

// A parenthesized callee and a compound member access are not copied either.
fn Parenthesized() -> i32 {
  return (Make().Get)();
}

fn Compound() -> i32 {
  return Make().(C.Get)();
}

// A compound member access that is not called: the temporary is destroyed.
fn CompoundNotCalled() {
  Make().(C.Get);
}

// In a template, not called: the dependent temporary is destroyed.
fn MakeT(template T: type) -> T { return {.id = 1}; }

fn TemplateNotCalled(template T: Core.Destroy) {
  MakeT(T).Get;
}

fn UseTemplate() {
  TemplateNotCalled(C);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_self_temporary.carbon'
// CHECK:STDOUT: source_filename = "var_self_temporary.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val.loc56_51.1 = internal constant { i32 } { i32 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGet.C.Main(ptr %self) #0 !dbg !20 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_40.1.id = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !26
// CHECK:STDOUT:   %.loc20_40.2 = load i32, ptr %.loc20_40.1.id, align 4, !dbg !26
// CHECK:STDOUT:   ret i32 %.loc20_40.2, !dbg !27
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.C.Main:Copy.Core"(ptr sret({ i32 }), ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.C.Main:DestroyImpl.Core"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake.Main(ptr sret({ i32 }))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CFromTemporary.Main() #0 !dbg !29 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %self.var = alloca { i32 }, align 4, !dbg !32
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %self.var), !dbg !32
// CHECK:STDOUT:   call void @_CMake.Main(ptr %self.var), !dbg !33
// CHECK:STDOUT:   %C.Get.call = call i32 @_CGet.C.Main(ptr %self.var), !dbg !33
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %self.var), !dbg !32
// CHECK:STDOUT:   ret i32 %C.Get.call, !dbg !34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CFromVariable.Main() #0 !dbg !35 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %c.var = alloca { i32 }, align 4, !dbg !38
// CHECK:STDOUT:   %self.var = alloca { i32 }, align 4, !dbg !42
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %c.var), !dbg !38
// CHECK:STDOUT:   call void @_CMake.Main(ptr %c.var), !dbg !39
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %self.var), !dbg !42
// CHECK:STDOUT:   call void @"_COp.C.Main:Copy.Core"(ptr %self.var, ptr %c.var), !dbg !41
// CHECK:STDOUT:   %C.Get.call = call i32 @_CGet.C.Main(ptr %self.var), !dbg !41
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %self.var), !dbg !42
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %c.var), !dbg !38
// CHECK:STDOUT:   ret i32 %C.Get.call, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CNotCalled.Main() #0 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc38_8.1.temp = alloca { i32 }, align 4, !dbg !45
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc38_8.1.temp), !dbg !45
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.loc38_8.1.temp), !dbg !45
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %.loc38_8.1.temp), !dbg !45
// CHECK:STDOUT:   ret void, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CParenthesized.Main() #0 !dbg !47 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %self.var = alloca { i32 }, align 4, !dbg !50
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %self.var), !dbg !50
// CHECK:STDOUT:   call void @_CMake.Main(ptr %self.var), !dbg !51
// CHECK:STDOUT:   %C.Get.call = call i32 @_CGet.C.Main(ptr %self.var), !dbg !52
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %self.var), !dbg !50
// CHECK:STDOUT:   ret i32 %C.Get.call, !dbg !53
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCompound.Main() #0 !dbg !54 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %self.var = alloca { i32 }, align 4, !dbg !57
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %self.var), !dbg !57
// CHECK:STDOUT:   call void @_CMake.Main(ptr %self.var), !dbg !58
// CHECK:STDOUT:   %C.Get.call = call i32 @_CGet.C.Main(ptr %self.var), !dbg !58
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %self.var), !dbg !57
// CHECK:STDOUT:   ret i32 %C.Get.call, !dbg !59
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCompoundNotCalled.Main() #0 !dbg !60 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc52_8.1.temp = alloca { i32 }, align 4, !dbg !61
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc52_8.1.temp), !dbg !61
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.loc52_8.1.temp), !dbg !61
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %.loc52_8.1.temp), !dbg !61
// CHECK:STDOUT:   ret void, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUseTemplate.Main() #0 !dbg !63 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CTemplateNotCalled.Main.ac643b3a15d2eb86(), !dbg !64
// CHECK:STDOUT:   ret void, !dbg !65
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %t) #0 !dbg !67 {
// CHECK:STDOUT:   call void @"_COp.C.Main:DestroyImpl.Core"(ptr %t), !dbg !70
// CHECK:STDOUT:   ret void, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CTemplateNotCalled.Main.ac643b3a15d2eb86() #0 !dbg !74 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.29d.temp = alloca { i32 }, align 4, !dbg !75
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.29d.temp), !dbg !75
// CHECK:STDOUT:   call void @_CMakeT.Main.9522ff908e97e267(ptr %.29d.temp), !dbg !75
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %.29d.temp), !dbg !75
// CHECK:STDOUT:   ret void, !dbg !76
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMakeT.Main.9522ff908e97e267(ptr sret({ i32 }) %return) #0 !dbg !77 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.e07.id = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !80
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @C.val.loc56_51.1, i64 4, i1 false), !dbg !81
// CHECK:STDOUT:   ret void, !dbg !81
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 7, 6, 5, 4, 3, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ac643b3a15d2eb86, { 0, 7, 6, 5, 4, 3, 2, 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "var_self_temporary.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!6, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !12 = !{null, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{!7}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = !{!6}
// CHECK:STDOUT: !17 = !DISubroutineType(types: !16)
// CHECK:STDOUT: !18 = !{null}
// CHECK:STDOUT: !19 = !DISubroutineType(types: !18)
// CHECK:STDOUT: !20 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.C.Main", scope: null, file: !4, line: 20, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !28)
// CHECK:STDOUT: !21 = !DILocalVariable(arg: 1, scope: !20, type: !7)
// CHECK:STDOUT: !26 = !DILocation(line: 20, column: 36, scope: !20)
// CHECK:STDOUT: !27 = !DILocation(line: 20, column: 29, scope: !20)
// CHECK:STDOUT: !28 = !{!21}
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "FromTemporary", linkageName: "_CFromTemporary.Main", scope: null, file: !4, line: 27, type: !17, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !32 = !DILocation(line: 20, column: 10, scope: !29)
// CHECK:STDOUT: !33 = !DILocation(line: 28, column: 10, scope: !29)
// CHECK:STDOUT: !34 = !DILocation(line: 28, column: 3, scope: !29)
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "FromVariable", linkageName: "_CFromVariable.Main", scope: null, file: !4, line: 31, type: !17, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !38 = !DILocation(line: 32, column: 3, scope: !35)
// CHECK:STDOUT: !39 = !DILocation(line: 32, column: 14, scope: !35)
// CHECK:STDOUT: !41 = !DILocation(line: 33, column: 10, scope: !35)
// CHECK:STDOUT: !42 = !DILocation(line: 20, column: 10, scope: !35)
// CHECK:STDOUT: !43 = !DILocation(line: 33, column: 3, scope: !35)
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "NotCalled", linkageName: "_CNotCalled.Main", scope: null, file: !4, line: 37, type: !19, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !45 = !DILocation(line: 38, column: 3, scope: !44)
// CHECK:STDOUT: !46 = !DILocation(line: 37, column: 1, scope: !44)
// CHECK:STDOUT: !47 = distinct !DISubprogram(name: "Parenthesized", linkageName: "_CParenthesized.Main", scope: null, file: !4, line: 42, type: !17, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !50 = !DILocation(line: 20, column: 10, scope: !47)
// CHECK:STDOUT: !51 = !DILocation(line: 43, column: 11, scope: !47)
// CHECK:STDOUT: !52 = !DILocation(line: 43, column: 10, scope: !47)
// CHECK:STDOUT: !53 = !DILocation(line: 43, column: 3, scope: !47)
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "Compound", linkageName: "_CCompound.Main", scope: null, file: !4, line: 46, type: !17, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !57 = !DILocation(line: 20, column: 10, scope: !54)
// CHECK:STDOUT: !58 = !DILocation(line: 47, column: 10, scope: !54)
// CHECK:STDOUT: !59 = !DILocation(line: 47, column: 3, scope: !54)
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "CompoundNotCalled", linkageName: "_CCompoundNotCalled.Main", scope: null, file: !4, line: 51, type: !19, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !61 = !DILocation(line: 52, column: 3, scope: !60)
// CHECK:STDOUT: !62 = !DILocation(line: 51, column: 1, scope: !60)
// CHECK:STDOUT: !63 = distinct !DISubprogram(name: "UseTemplate", linkageName: "_CUseTemplate.Main", scope: null, file: !4, line: 62, type: !19, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !64 = !DILocation(line: 63, column: 3, scope: !63)
// CHECK:STDOUT: !65 = !DILocation(line: 62, column: 1, scope: !63)
// CHECK:STDOUT: !66 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !67 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ac643b3a15d2eb86", scope: null, file: !66, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !73)
// CHECK:STDOUT: !68 = !DILocalVariable(arg: 1, scope: !67, type: !7)
// CHECK:STDOUT: !70 = !DILocation(line: 33, column: 5, scope: !67)
// CHECK:STDOUT: !72 = !DILocation(line: 32, column: 1, scope: !67)
// CHECK:STDOUT: !73 = !{!68}
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "TemplateNotCalled", linkageName: "_CTemplateNotCalled.Main.ac643b3a15d2eb86", scope: null, file: !4, line: 58, type: !19, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !75 = !DILocation(line: 59, column: 3, scope: !74)
// CHECK:STDOUT: !76 = !DILocation(line: 58, column: 1, scope: !74)
// CHECK:STDOUT: !77 = distinct !DISubprogram(name: "MakeT", linkageName: "_CMakeT.Main.9522ff908e97e267", scope: null, file: !4, line: 56, type: !15, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !80 = !DILocation(line: 56, column: 42, scope: !77)
// CHECK:STDOUT: !81 = !DILocation(line: 56, column: 35, scope: !77)
// CHECK:STDOUT:
