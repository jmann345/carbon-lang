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

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_self_temporary.carbon'
// CHECK:STDOUT: source_filename = "var_self_temporary.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGet.C.Main(ptr %self) #0 !dbg !18 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_40.1.id = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !24
// CHECK:STDOUT:   %.loc20_40.2 = load i32, ptr %.loc20_40.1.id, align 4, !dbg !24
// CHECK:STDOUT:   ret i32 %.loc20_40.2, !dbg !25
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.C.Main:Copy.Core"(ptr sret({ i32 }), ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.C.Main:DestroyImpl.Core"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake.Main(ptr sret({ i32 }))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CFromTemporary.Main() #0 !dbg !27 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %self.var = alloca { i32 }, align 4, !dbg !30
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %self.var), !dbg !30
// CHECK:STDOUT:   call void @_CMake.Main(ptr %self.var), !dbg !31
// CHECK:STDOUT:   %C.Get.call = call i32 @_CGet.C.Main(ptr %self.var), !dbg !31
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %self.var), !dbg !30
// CHECK:STDOUT:   ret i32 %C.Get.call, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CFromVariable.Main() #0 !dbg !33 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %c.var = alloca { i32 }, align 4, !dbg !36
// CHECK:STDOUT:   %self.var = alloca { i32 }, align 4, !dbg !40
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %c.var), !dbg !36
// CHECK:STDOUT:   call void @_CMake.Main(ptr %c.var), !dbg !37
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %self.var), !dbg !40
// CHECK:STDOUT:   call void @"_COp.C.Main:Copy.Core"(ptr %self.var, ptr %c.var), !dbg !39
// CHECK:STDOUT:   %C.Get.call = call i32 @_CGet.C.Main(ptr %self.var), !dbg !39
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %self.var), !dbg !40
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %c.var), !dbg !36
// CHECK:STDOUT:   ret i32 %C.Get.call, !dbg !41
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %t) #0 !dbg !43 {
// CHECK:STDOUT:   call void @"_COp.C.Main:DestroyImpl.Core"(ptr %t), !dbg !46
// CHECK:STDOUT:   ret void, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ac643b3a15d2eb86, { 2, 1, 0 }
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
// CHECK:STDOUT: !16 = !{!6}
// CHECK:STDOUT: !17 = !DISubroutineType(types: !16)
// CHECK:STDOUT: !18 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.C.Main", scope: null, file: !4, line: 20, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !26)
// CHECK:STDOUT: !19 = !DILocalVariable(arg: 1, scope: !18, type: !7)
// CHECK:STDOUT: !24 = !DILocation(line: 20, column: 36, scope: !18)
// CHECK:STDOUT: !25 = !DILocation(line: 20, column: 29, scope: !18)
// CHECK:STDOUT: !26 = !{!19}
// CHECK:STDOUT: !27 = distinct !DISubprogram(name: "FromTemporary", linkageName: "_CFromTemporary.Main", scope: null, file: !4, line: 27, type: !17, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !30 = !DILocation(line: 20, column: 10, scope: !27)
// CHECK:STDOUT: !31 = !DILocation(line: 28, column: 10, scope: !27)
// CHECK:STDOUT: !32 = !DILocation(line: 28, column: 3, scope: !27)
// CHECK:STDOUT: !33 = distinct !DISubprogram(name: "FromVariable", linkageName: "_CFromVariable.Main", scope: null, file: !4, line: 31, type: !17, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !36 = !DILocation(line: 32, column: 3, scope: !33)
// CHECK:STDOUT: !37 = !DILocation(line: 32, column: 14, scope: !33)
// CHECK:STDOUT: !39 = !DILocation(line: 33, column: 10, scope: !33)
// CHECK:STDOUT: !40 = !DILocation(line: 20, column: 10, scope: !33)
// CHECK:STDOUT: !41 = !DILocation(line: 33, column: 3, scope: !33)
// CHECK:STDOUT: !42 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !43 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ac643b3a15d2eb86", scope: null, file: !42, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !49)
// CHECK:STDOUT: !44 = !DILocalVariable(arg: 1, scope: !43, type: !7)
// CHECK:STDOUT: !46 = !DILocation(line: 33, column: 5, scope: !43)
// CHECK:STDOUT: !48 = !DILocation(line: 32, column: 1, scope: !43)
// CHECK:STDOUT: !49 = !{!44}
// CHECK:STDOUT:
