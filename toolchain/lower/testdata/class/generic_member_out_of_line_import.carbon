// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/class/generic_member_out_of_line_import.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/class/generic_member_out_of_line_import.carbon

// A function of a generic class with three parameters, defined outside of the
// class in a library and called from another file. The repeated class
// parameters are not lowered there either.

// --- lib.carbon

library "lib";

class Many(A: type, B: type, N: i32) {
  var a: A*;
  var b: B*;
  fn Pick(a: A*, b: B*) -> (A*, B*, i32);
  fn Get(self) -> (A*, B*, i32);
}

fn Many(A: type, B: type, N: i32).Pick(a: A*, b: B*) -> (A*, B*, i32) {
  return (a, b, N);
}
fn Many(A: type, B: type, N: i32).Get(self) -> (A*, B*, i32) {
  return (self.a, self.b, N);
}

// --- main.carbon

import library "lib";

fn Use(p: bool*, q: i32*) -> (i32*, bool*, i32) {
  var m: Many(bool, i32, 8) = {.a = p, .b = q};
  m.Get();
  return Many(i32, bool, 7).Pick(q, p);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'lib.carbon'
// CHECK:STDOUT: source_filename = "lib.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!36}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !35 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !36 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !35, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'main.carbon'
// CHECK:STDOUT: source_filename = "main.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ ptr, ptr, i32 }) %return, ptr %p, ptr %q) #0 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %m.var = alloca { ptr, ptr }, align 8, !dbg !49
// CHECK:STDOUT:   %.loc6_9.1.temp = alloca { ptr, ptr, i32 }, align 8, !dbg !54
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %m.var), !dbg !49
// CHECK:STDOUT:   %.loc5_46.2.a = getelementptr inbounds nuw i8, ptr %m.var, i64 0, !dbg !52
// CHECK:STDOUT:   store ptr %p, ptr %.loc5_46.2.a, align 8, !dbg !52
// CHECK:STDOUT:   %.loc5_46.4.b = getelementptr inbounds nuw i8, ptr %m.var, i64 8, !dbg !52
// CHECK:STDOUT:   store ptr %q, ptr %.loc5_46.4.b, align 8, !dbg !52
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc6_9.1.temp), !dbg !54
// CHECK:STDOUT:   call void @_CGet.Many.Main.439d34106ebca78d(ptr %.loc6_9.1.temp, ptr %m.var), !dbg !54
// CHECK:STDOUT:   call void @_CPick.Many.Main.80ba0544fceb5606(ptr %return, ptr %q, ptr %p), !dbg !59
// CHECK:STDOUT:   ret void, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CGet.Many.Main.439d34106ebca78d(ptr sret({ ptr, ptr, i32 }) %return, ptr %self) #0 !dbg !62 {
// CHECK:STDOUT:   %a = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !67
// CHECK:STDOUT:   %1 = load ptr, ptr %a, align 8, !dbg !67
// CHECK:STDOUT:   %b = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !68
// CHECK:STDOUT:   %2 = load ptr, ptr %b, align 8, !dbg !68
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !69
// CHECK:STDOUT:   store ptr %1, ptr %tuple.elem, align 8, !dbg !69
// CHECK:STDOUT:   %tuple.elem1 = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !69
// CHECK:STDOUT:   store ptr %2, ptr %tuple.elem1, align 8, !dbg !69
// CHECK:STDOUT:   %tuple.elem2 = getelementptr inbounds nuw i8, ptr %return, i64 16, !dbg !69
// CHECK:STDOUT:   store i32 8, ptr %tuple.elem2, align 4, !dbg !69
// CHECK:STDOUT:   ret void, !dbg !70
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CPick.Many.Main.80ba0544fceb5606(ptr sret({ ptr, ptr, i32 }) %return, ptr %a, ptr %b) #0 !dbg !72 {
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !81
// CHECK:STDOUT:   store ptr %a, ptr %tuple.elem, align 8, !dbg !81
// CHECK:STDOUT:   %tuple.elem1 = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !81
// CHECK:STDOUT:   store ptr %b, ptr %tuple.elem1, align 8, !dbg !81
// CHECK:STDOUT:   %tuple.elem2 = getelementptr inbounds nuw i8, ptr %return, i64 16, !dbg !81
// CHECK:STDOUT:   store i32 7, ptr %tuple.elem2, align 4, !dbg !81
// CHECK:STDOUT:   ret void, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!38}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !35 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !37 = !DIFile(filename: "main.carbon", directory: "")
// CHECK:STDOUT: !38 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !37, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !39 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !40 = !{!39, !39, !39}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !37, line: 4, type: !41, spFlags: DISPFlagDefinition, unit: !38, retainedNodes: !61)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 1, scope: !42, type: !39)
// CHECK:STDOUT: !44 = !DILocalVariable(arg: 2, scope: !42, type: !39)
// CHECK:STDOUT: !49 = !DILocation(line: 5, column: 3, scope: !42)
// CHECK:STDOUT: !52 = !DILocation(line: 5, column: 31, scope: !42)
// CHECK:STDOUT: !54 = !DILocation(line: 6, column: 3, scope: !42)
// CHECK:STDOUT: !55 = !{!39, !39}
// CHECK:STDOUT: !56 = !DISubroutineType(types: !55)
// CHECK:STDOUT: !59 = !DILocation(line: 7, column: 10, scope: !42)
// CHECK:STDOUT: !60 = !DILocation(line: 7, column: 3, scope: !42)
// CHECK:STDOUT: !61 = !{!43, !44}
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Many.Main.439d34106ebca78d", scope: null, file: !35, line: 8, type: !56, spFlags: DISPFlagDefinition, unit: !38, retainedNodes: !71)
// CHECK:STDOUT: !63 = !DILocalVariable(arg: 1, scope: !62, type: !39)
// CHECK:STDOUT: !67 = !DILocation(line: 15, column: 11, scope: !62)
// CHECK:STDOUT: !68 = !DILocation(line: 15, column: 19, scope: !62)
// CHECK:STDOUT: !69 = !DILocation(line: 15, column: 10, scope: !62)
// CHECK:STDOUT: !70 = !DILocation(line: 15, column: 3, scope: !62)
// CHECK:STDOUT: !71 = !{!63}
// CHECK:STDOUT: !72 = distinct !DISubprogram(name: "Pick", linkageName: "_CPick.Many.Main.80ba0544fceb5606", scope: null, file: !35, line: 7, type: !41, spFlags: DISPFlagDefinition, unit: !38, retainedNodes: !83)
// CHECK:STDOUT: !73 = !DILocalVariable(arg: 1, scope: !72, type: !39)
// CHECK:STDOUT: !74 = !DILocalVariable(arg: 2, scope: !72, type: !39)
// CHECK:STDOUT: !81 = !DILocation(line: 12, column: 10, scope: !72)
// CHECK:STDOUT: !82 = !DILocation(line: 12, column: 3, scope: !72)
// CHECK:STDOUT: !83 = !{!73, !74}
// CHECK:STDOUT:
