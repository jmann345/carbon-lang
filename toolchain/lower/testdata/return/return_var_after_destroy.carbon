// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/return/return_var_after_destroy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/return/return_var_after_destroy.carbon

class Bump {
  var p: i32*;
  impl as Core.DestroyImpl { fn Op(ref self) { *self.p = 2; } }
}

// `v` is passed by copy, and it is read after `b` is destroyed, so the caller
// gets what the destructor of `b` stores.
fn Get() -> i32 {
  returned var v: i32 = 1;
  var unused b: Bump = {.p = &v};
  return var;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_var_after_destroy.carbon'
// CHECK:STDOUT: source_filename = "return_var_after_destroy.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Bump.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !12 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_53.1.p = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !15
// CHECK:STDOUT:   %.loc15_53.2 = load ptr, ptr %.loc15_53.1.p, align 8, !dbg !15
// CHECK:STDOUT:   store i32 2, ptr %.loc15_53.2, align 4, !dbg !16
// CHECK:STDOUT:   ret void, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGet.Main() #0 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.var = alloca i32, align 4, !dbg !22
// CHECK:STDOUT:   %b.var = alloca { ptr }, align 8, !dbg !25
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %v.var), !dbg !22
// CHECK:STDOUT:   store i32 1, ptr %v.var, align 4, !dbg !22
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !25
// CHECK:STDOUT:   %.loc22_32.2.p = getelementptr inbounds nuw i8, ptr %b.var, i64 0, !dbg !28
// CHECK:STDOUT:   store ptr %v.var, ptr %.loc22_32.2.p, align 8, !dbg !28
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.94c59819f4fdbc0c(ptr %b.var), !dbg !25
// CHECK:STDOUT:   %.loc21_17 = load i32, ptr %v.var, align 4, !dbg !23
// CHECK:STDOUT:   ret i32 %.loc21_17, !dbg !30
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.94c59819f4fdbc0c(ptr %t) #0 !dbg !32 {
// CHECK:STDOUT:   call void @"_COp.Bump.Main:DestroyImpl.Core"(ptr %t), !dbg !35
// CHECK:STDOUT:   ret void, !dbg !37
// CHECK:STDOUT: }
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
// CHECK:STDOUT: !4 = !DIFile(filename: "return_var_after_destroy.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{null, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Bump.Main:DestroyImpl.Core", scope: null, file: !4, line: 15, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !18)
// CHECK:STDOUT: !13 = !DILocalVariable(arg: 1, scope: !12, type: !7)
// CHECK:STDOUT: !15 = !DILocation(line: 15, column: 49, scope: !12)
// CHECK:STDOUT: !16 = !DILocation(line: 15, column: 48, scope: !12)
// CHECK:STDOUT: !17 = !DILocation(line: 15, column: 30, scope: !12)
// CHECK:STDOUT: !18 = !{!13}
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Main", scope: null, file: !4, line: 20, type: !11, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !22 = !DILocation(line: 21, column: 12, scope: !19)
// CHECK:STDOUT: !23 = !DILocation(line: 21, column: 16, scope: !19)
// CHECK:STDOUT: !25 = !DILocation(line: 22, column: 3, scope: !19)
// CHECK:STDOUT: !28 = !DILocation(line: 22, column: 24, scope: !19)
// CHECK:STDOUT: !30 = !DILocation(line: 23, column: 3, scope: !19)
// CHECK:STDOUT: !31 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.94c59819f4fdbc0c", scope: null, file: !31, line: 32, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !38)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 1, scope: !32, type: !7)
// CHECK:STDOUT: !35 = !DILocation(line: 33, column: 5, scope: !32)
// CHECK:STDOUT: !37 = !DILocation(line: 32, column: 1, scope: !32)
// CHECK:STDOUT: !38 = !{!33}
// CHECK:STDOUT:
