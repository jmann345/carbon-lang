// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/class/generic_constant_object_import.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/class/generic_constant_object_import.carbon

// A generic of a library makes an object of a class of the library from a
// generic parameter, so the object is a constant in each specific. The file
// that uses the generic doesn't name the class, but completes its type, so the
// constant can be lowered there.

// --- lib.carbon

library "lib";

class Plain { var n: i32; }

fn GetFrom(generic N: i32) -> i32 {
  var p: Plain = {.n = N};
  return p.n;
}

class C(N: i32) {
  fn Get() -> i32 {
    var p: Plain = {.n = N};
    return p.n;
  }
}

// --- main.carbon

import library "lib";

fn Use() -> i32 {
  GetFrom(3);
  return C(5).Get();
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
// CHECK:STDOUT: @Plain.val.625.anon = internal constant { i32 } { i32 3 }
// CHECK:STDOUT: @Plain.val.061.anon = internal constant { i32 } { i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %GetFrom.call = call i32 @_CGetFrom.Main.e5213e63d0e37a17(), !dbg !44
// CHECK:STDOUT:   %C.Get.call = call i32 @_CGet.C.Main.e94d8a4357cacfc4(), !dbg !45
// CHECK:STDOUT:   ret i32 %C.Get.call, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGetFrom.Main.e5213e63d0e37a17() #0 !dbg !47 {
// CHECK:STDOUT:   %1 = alloca { i32 }, align 4, !dbg !50
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !50
// CHECK:STDOUT:   %n = getelementptr inbounds nuw i8, ptr %1, i64 0, !dbg !51
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %1, ptr align 4 @Plain.val.625.anon, i64 4, i1 false), !dbg !50
// CHECK:STDOUT:   %n1 = getelementptr inbounds nuw i8, ptr %1, i64 0, !dbg !53
// CHECK:STDOUT:   %2 = load i32, ptr %n1, align 4, !dbg !53
// CHECK:STDOUT:   ret i32 %2, !dbg !54
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.C.Main.e94d8a4357cacfc4() #0 !dbg !55 {
// CHECK:STDOUT:   %1 = alloca { i32 }, align 4, !dbg !58
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !58
// CHECK:STDOUT:   %n = getelementptr inbounds nuw i8, ptr %1, i64 0, !dbg !59
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %1, ptr align 4 @Plain.val.061.anon, i64 4, i1 false), !dbg !58
// CHECK:STDOUT:   %n1 = getelementptr inbounds nuw i8, ptr %1, i64 0, !dbg !61
// CHECK:STDOUT:   %2 = load i32, ptr %n1, align 4, !dbg !61
// CHECK:STDOUT:   ret i32 %2, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!38}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !35 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !37 = !DIFile(filename: "main.carbon", directory: "")
// CHECK:STDOUT: !38 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !37, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !39 = !{!6}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !37, line: 4, type: !40, spFlags: DISPFlagDefinition, unit: !38)
// CHECK:STDOUT: !44 = !DILocation(line: 5, column: 3, scope: !41)
// CHECK:STDOUT: !45 = !DILocation(line: 6, column: 10, scope: !41)
// CHECK:STDOUT: !46 = !DILocation(line: 6, column: 3, scope: !41)
// CHECK:STDOUT: !47 = distinct !DISubprogram(name: "GetFrom", linkageName: "_CGetFrom.Main.e5213e63d0e37a17", scope: null, file: !35, line: 6, type: !40, spFlags: DISPFlagDefinition, unit: !38)
// CHECK:STDOUT: !50 = !DILocation(line: 7, column: 3, scope: !47)
// CHECK:STDOUT: !51 = !DILocation(line: 7, column: 18, scope: !47)
// CHECK:STDOUT: !53 = !DILocation(line: 8, column: 10, scope: !47)
// CHECK:STDOUT: !54 = !DILocation(line: 8, column: 3, scope: !47)
// CHECK:STDOUT: !55 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.C.Main.e94d8a4357cacfc4", scope: null, file: !35, line: 12, type: !40, spFlags: DISPFlagDefinition, unit: !38)
// CHECK:STDOUT: !58 = !DILocation(line: 13, column: 5, scope: !55)
// CHECK:STDOUT: !59 = !DILocation(line: 13, column: 20, scope: !55)
// CHECK:STDOUT: !61 = !DILocation(line: 14, column: 12, scope: !55)
// CHECK:STDOUT: !62 = !DILocation(line: 14, column: 5, scope: !55)
// CHECK:STDOUT:
