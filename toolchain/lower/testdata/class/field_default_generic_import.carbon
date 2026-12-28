// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/class/field_default_generic_import.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/class/field_default_generic_import.carbon

// Literals that leave out fields of generic classes from another library. A
// default that depends on a parameter of the class has that parameter's value
// in each specific, also when the class is formed in a checked generic.

// --- lib.carbon

library "lib";

class Box(N: i32) {
  var a: i32;
  var b: i32 = N;
}

class Pair(T: type, N: i32) {
  var p: T*;
  var n: i32 = N;
  var flag: bool = true;
}

class Tpl(template N: i32) {
  var a: i32;
  var b: i32 = N;
}

// --- main.carbon

import library "lib";

fn Id(n: i32) -> i32 { return n; }

fn MakeConstant() -> Box(9) {
  return {.a = 2};
}

fn MakeRuntime(n: i32) -> Box(10) {
  return {.a = Id(n)};
}

fn MakePair(p: bool*) -> Pair(bool, 4) {
  return {.p = p};
}

fn MakeTemplate(n: i32) -> Tpl(7) {
  return {.a = Id(n)};
}

// The class is formed with a symbolic argument in a checked generic of this
// file, so the default is evaluated in each specific of `MakeGeneric`.
fn MakeGeneric(generic M: i32) -> Box(M) {
  return {.a = 2};
}

fn UseGeneric() -> Box(5) {
  return MakeGeneric(5);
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
// CHECK:STDOUT: @Box.val.e50.loc7_18 = internal constant { i32, i32 } { i32 2, i32 9 }
// CHECK:STDOUT: @Box.val.b88.loc25_18 = internal constant { i32, i32 } { i32 2, i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CId.Main(i32 %n) #0 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 %n, !dbg !54
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeConstant.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !56 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_17.3.a = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !59
// CHECK:STDOUT:   %.loc7_17.5.b = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !59
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Box.val.e50.loc7_18, i64 8, i1 false), !dbg !60
// CHECK:STDOUT:   ret void, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeRuntime.Main(ptr sret({ i32, i32 }) %return, i32 %n) #0 !dbg !61 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Id.call = call i32 @_CId.Main(i32 %n), !dbg !67
// CHECK:STDOUT:   %.loc11_21.2.a = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !68
// CHECK:STDOUT:   store i32 %Id.call, ptr %.loc11_21.2.a, align 4, !dbg !68
// CHECK:STDOUT:   %.loc11_21.4.b = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !68
// CHECK:STDOUT:   store i32 10, ptr %.loc11_21.4.b, align 4, !dbg !68
// CHECK:STDOUT:   ret void, !dbg !69
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakePair.Main(ptr sret({ ptr, i32, i1 }) %return, ptr %p) #0 !dbg !71 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_17.2.p = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !77
// CHECK:STDOUT:   store ptr %p, ptr %.loc15_17.2.p, align 8, !dbg !77
// CHECK:STDOUT:   %.loc15_17.4.n = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !77
// CHECK:STDOUT:   %.loc15_17.6.flag = getelementptr inbounds nuw i8, ptr %return, i64 12, !dbg !77
// CHECK:STDOUT:   store i32 4, ptr %.loc15_17.4.n, align 4, !dbg !77
// CHECK:STDOUT:   store i8 1, ptr %.loc15_17.6.flag, align 1, !dbg !77
// CHECK:STDOUT:   ret void, !dbg !78
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeTemplate.Main(ptr sret({ i32, i32 }) %return, i32 %n) #0 !dbg !80 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Id.call = call i32 @_CId.Main(i32 %n), !dbg !86
// CHECK:STDOUT:   %.loc19_21.2.a = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !87
// CHECK:STDOUT:   store i32 %Id.call, ptr %.loc19_21.2.a, align 4, !dbg !87
// CHECK:STDOUT:   %.loc19_21.4.b = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !87
// CHECK:STDOUT:   store i32 7, ptr %.loc19_21.4.b, align 4, !dbg !87
// CHECK:STDOUT:   ret void, !dbg !88
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUseGeneric.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !90 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMakeGeneric.Main.e94d8a4357cacfc4(ptr %return), !dbg !93
// CHECK:STDOUT:   ret void, !dbg !94
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMakeGeneric.Main.e94d8a4357cacfc4(ptr sret({ i32, i32 }) %return) #0 !dbg !95 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc25_17.3.a = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !98
// CHECK:STDOUT:   %.loc25_17.5.b = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !98
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Box.val.b88.loc25_18, i64 8, i1 false), !dbg !99
// CHECK:STDOUT:   ret void, !dbg !99
// CHECK:STDOUT: }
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
// CHECK:STDOUT: !37 = !DIFile(filename: "main.carbon", directory: "")
// CHECK:STDOUT: !38 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !37, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !39 = !{!6, !6}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !41 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !42 = !{!41}
// CHECK:STDOUT: !43 = !DISubroutineType(types: !42)
// CHECK:STDOUT: !44 = !{!41, !6}
// CHECK:STDOUT: !45 = !DISubroutineType(types: !44)
// CHECK:STDOUT: !46 = !{!41, !41}
// CHECK:STDOUT: !47 = !DISubroutineType(types: !46)
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "Id", linkageName: "_CId.Main", scope: null, file: !37, line: 4, type: !40, spFlags: DISPFlagDefinition, unit: !38, retainedNodes: !55)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 1, scope: !48, type: !6)
// CHECK:STDOUT: !54 = !DILocation(line: 4, column: 24, scope: !48)
// CHECK:STDOUT: !55 = !{!49}
// CHECK:STDOUT: !56 = distinct !DISubprogram(name: "MakeConstant", linkageName: "_CMakeConstant.Main", scope: null, file: !37, line: 6, type: !43, spFlags: DISPFlagDefinition, unit: !38)
// CHECK:STDOUT: !59 = !DILocation(line: 7, column: 10, scope: !56)
// CHECK:STDOUT: !60 = !DILocation(line: 7, column: 3, scope: !56)
// CHECK:STDOUT: !61 = distinct !DISubprogram(name: "MakeRuntime", linkageName: "_CMakeRuntime.Main", scope: null, file: !37, line: 10, type: !45, spFlags: DISPFlagDefinition, unit: !38, retainedNodes: !70)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 1, scope: !61, type: !6)
// CHECK:STDOUT: !67 = !DILocation(line: 11, column: 16, scope: !61)
// CHECK:STDOUT: !68 = !DILocation(line: 11, column: 10, scope: !61)
// CHECK:STDOUT: !69 = !DILocation(line: 11, column: 3, scope: !61)
// CHECK:STDOUT: !70 = !{!62}
// CHECK:STDOUT: !71 = distinct !DISubprogram(name: "MakePair", linkageName: "_CMakePair.Main", scope: null, file: !37, line: 14, type: !47, spFlags: DISPFlagDefinition, unit: !38, retainedNodes: !79)
// CHECK:STDOUT: !72 = !DILocalVariable(arg: 1, scope: !71, type: !41)
// CHECK:STDOUT: !77 = !DILocation(line: 15, column: 10, scope: !71)
// CHECK:STDOUT: !78 = !DILocation(line: 15, column: 3, scope: !71)
// CHECK:STDOUT: !79 = !{!72}
// CHECK:STDOUT: !80 = distinct !DISubprogram(name: "MakeTemplate", linkageName: "_CMakeTemplate.Main", scope: null, file: !37, line: 18, type: !45, spFlags: DISPFlagDefinition, unit: !38, retainedNodes: !89)
// CHECK:STDOUT: !81 = !DILocalVariable(arg: 1, scope: !80, type: !6)
// CHECK:STDOUT: !86 = !DILocation(line: 19, column: 16, scope: !80)
// CHECK:STDOUT: !87 = !DILocation(line: 19, column: 10, scope: !80)
// CHECK:STDOUT: !88 = !DILocation(line: 19, column: 3, scope: !80)
// CHECK:STDOUT: !89 = !{!81}
// CHECK:STDOUT: !90 = distinct !DISubprogram(name: "UseGeneric", linkageName: "_CUseGeneric.Main", scope: null, file: !37, line: 28, type: !43, spFlags: DISPFlagDefinition, unit: !38)
// CHECK:STDOUT: !93 = !DILocation(line: 29, column: 10, scope: !90)
// CHECK:STDOUT: !94 = !DILocation(line: 29, column: 3, scope: !90)
// CHECK:STDOUT: !95 = distinct !DISubprogram(name: "MakeGeneric", linkageName: "_CMakeGeneric.Main.e94d8a4357cacfc4", scope: null, file: !37, line: 24, type: !43, spFlags: DISPFlagDefinition, unit: !38)
// CHECK:STDOUT: !98 = !DILocation(line: 25, column: 10, scope: !95)
// CHECK:STDOUT: !99 = !DILocation(line: 25, column: 3, scope: !95)
// CHECK:STDOUT:
