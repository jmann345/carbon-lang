// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/class/field_default_beside_call.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/class/field_default_beside_call.carbon

// A literal leaves out fields with default values, and another field is not
// constant, so the class is initialized field by field. Each left-out field is
// initialized from its default.

class Point { var x: i32; var y: i32; }

fn Id(n: i32) -> i32 { return n; }

class Product {
  var id: i32;
  var at: Point = {.x = 3, .y = 4};
  var flag: bool = true;
}

fn Make(n: i32) -> Product {
  return {.id = Id(n)};
}

class G(N: i32) {
  var a: i32;
  var b: i32 = N;
}

fn MakeG(n: i32) -> G(5) {
  return {.a = Id(n)};
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'field_default_beside_call.carbon'
// CHECK:STDOUT: source_filename = "field_default_beside_call.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Point.val = internal constant { i32, i32 } { i32 3, i32 4 }
// CHECK:STDOUT: @Point.val.loc28_22.5 = internal constant { i32, i32 } { i32 3, i32 4 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CId.Main(i32 %n) #0 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 %n, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Main(ptr sret({ i32, { i32, i32 }, i1 }) %return, i32 %n) #0 !dbg !50 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Id.call = call i32 @_CId.Main(i32 %n), !dbg !56
// CHECK:STDOUT:   %.loc28_22.2.id = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !57
// CHECK:STDOUT:   store i32 %Id.call, ptr %.loc28_22.2.id, align 4, !dbg !57
// CHECK:STDOUT:   %.loc28_22.4.at = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !57
// CHECK:STDOUT:   %.loc28_22.6.flag = getelementptr inbounds nuw i8, ptr %return, i64 12, !dbg !57
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc28_22.4.at, ptr align 4 @Point.val.loc28_22.5, i64 8, i1 false), !dbg !57
// CHECK:STDOUT:   store i8 1, ptr %.loc28_22.6.flag, align 1, !dbg !57
// CHECK:STDOUT:   ret void, !dbg !58
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeG.Main(ptr sret({ i32, i32 }) %return, i32 %n) #0 !dbg !60 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Id.call = call i32 @_CId.Main(i32 %n), !dbg !66
// CHECK:STDOUT:   %.loc37_21.2.a = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !67
// CHECK:STDOUT:   store i32 %Id.call, ptr %.loc37_21.2.a, align 4, !dbg !67
// CHECK:STDOUT:   %.loc37_21.4.b = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !67
// CHECK:STDOUT:   store i32 5, ptr %.loc37_21.4.b, align 4, !dbg !67
// CHECK:STDOUT:   ret void, !dbg !68
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!36}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !35 = !DIFile(filename: "field_default_beside_call.carbon", directory: "")
// CHECK:STDOUT: !36 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !35, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !37 = !{!6, !6}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !39 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !40 = !{!39, !6}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "Id", linkageName: "_CId.Main", scope: null, file: !35, line: 19, type: !38, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !49)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 1, scope: !42, type: !6)
// CHECK:STDOUT: !48 = !DILocation(line: 19, column: 24, scope: !42)
// CHECK:STDOUT: !49 = !{!43}
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main", scope: null, file: !35, line: 27, type: !41, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !59)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 1, scope: !50, type: !6)
// CHECK:STDOUT: !56 = !DILocation(line: 28, column: 17, scope: !50)
// CHECK:STDOUT: !57 = !DILocation(line: 28, column: 10, scope: !50)
// CHECK:STDOUT: !58 = !DILocation(line: 28, column: 3, scope: !50)
// CHECK:STDOUT: !59 = !{!51}
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "MakeG", linkageName: "_CMakeG.Main", scope: null, file: !35, line: 36, type: !41, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !69)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !6)
// CHECK:STDOUT: !66 = !DILocation(line: 37, column: 16, scope: !60)
// CHECK:STDOUT: !67 = !DILocation(line: 37, column: 10, scope: !60)
// CHECK:STDOUT: !68 = !DILocation(line: 37, column: 3, scope: !60)
// CHECK:STDOUT: !69 = !{!61}
// CHECK:STDOUT:
