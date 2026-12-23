// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/class/tail_padding.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/class/tail_padding.carbon

// --- fields.carbon
library "[[@TEST_NAME]]";

base class Padded {
  var a: i64;
  var b: i32;
}

class Outer {
  var padded: Padded;
  var next: i32;
}

class Derived {
  extend base: Padded;
  var next: i32;
}

// The member after the padding is at offset 16.
fn NextOfOuter(p: Outer*) -> i32 { return p->next; }
fn NextOfDerived(p: Derived*) -> i32 { return p->next; }

// A copy writes all 16 bytes: nothing else can be in the tail padding.
fn Assign(p: Padded*) { *p = {.a = 1, .b = 2}; }

// --- constant.carbon
library "[[@TEST_NAME]]";

class Padded {
  var a: i64;
  var b: i32;
}

// The elements of a constant have the same padding as those of the array.
fn MakeArray(p: array(Padded, 2)*) {
  *p = ({.a = 1, .b = 2}, {.a = 3, .b = 4});
}

// --- one_field.carbon
library "[[@TEST_NAME]]";

// The value of a struct with one field is an LLVM struct, which has the tail
// padding as one more element if LLVM aligns the field to less than Carbon.
fn MakeStruct(n: Core.Int(264)) -> {.a: Core.Int(264)} { return {.a = n}; }
fn Get(s: {.a: Core.Int(264)}) -> Core.Int(264) { return s.a; }
fn MakeConstant() -> {.a: Core.Int(264)} { return {.a = 5}; }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'fields.carbon'
// CHECK:STDOUT: source_filename = "fields.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Padded.val.loc23_28.2 = internal constant { i64, i32 } { i64 1, i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CNextOfOuter.Main(ptr %p) #0 !dbg !13 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_44.2.next = getelementptr inbounds nuw i8, ptr %p, i64 16, !dbg !18
// CHECK:STDOUT:   %.loc19_44.3 = load i32, ptr %.loc19_44.2.next, align 4, !dbg !18
// CHECK:STDOUT:   ret i32 %.loc19_44.3, !dbg !19
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CNextOfDerived.Main(ptr %p) #0 !dbg !21 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_48.2.next = getelementptr inbounds nuw i8, ptr %p, i64 16, !dbg !26
// CHECK:STDOUT:   %.loc20_48.3 = load i32, ptr %.loc20_48.2.next, align 4, !dbg !26
// CHECK:STDOUT:   ret i32 %.loc20_48.3, !dbg !27
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CAssign.Main(ptr %p) #0 !dbg !29 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc23_28.1.assign.temp = alloca { i64, i32 }, align 8, !dbg !33
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc23_28.1.assign.temp), !dbg !33
// CHECK:STDOUT:   %.loc23_45.3.a = getelementptr inbounds nuw i8, ptr %.loc23_28.1.assign.temp, i64 0, !dbg !34
// CHECK:STDOUT:   %.loc23_45.6.b = getelementptr inbounds nuw i8, ptr %.loc23_28.1.assign.temp, i64 8, !dbg !34
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %.loc23_28.1.assign.temp, ptr align 8 @Padded.val.loc23_28.2, i64 16, i1 false), !dbg !33
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %p, ptr align 8 %.loc23_28.1.assign.temp, i64 16, i1 false), !dbg !33
// CHECK:STDOUT:   ret void, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "fields.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{!7, !8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = !{null, !8}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "NextOfOuter", linkageName: "_CNextOfOuter.Main", scope: null, file: !4, line: 19, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !20)
// CHECK:STDOUT: !14 = !DILocalVariable(arg: 1, scope: !13, type: !8)
// CHECK:STDOUT: !18 = !DILocation(line: 19, column: 43, scope: !13)
// CHECK:STDOUT: !19 = !DILocation(line: 19, column: 36, scope: !13)
// CHECK:STDOUT: !20 = !{!14}
// CHECK:STDOUT: !21 = distinct !DISubprogram(name: "NextOfDerived", linkageName: "_CNextOfDerived.Main", scope: null, file: !4, line: 20, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !28)
// CHECK:STDOUT: !22 = !DILocalVariable(arg: 1, scope: !21, type: !8)
// CHECK:STDOUT: !26 = !DILocation(line: 20, column: 47, scope: !21)
// CHECK:STDOUT: !27 = !DILocation(line: 20, column: 40, scope: !21)
// CHECK:STDOUT: !28 = !{!22}
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "Assign", linkageName: "_CAssign.Main", scope: null, file: !4, line: 23, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !36)
// CHECK:STDOUT: !30 = !DILocalVariable(arg: 1, scope: !29, type: !8)
// CHECK:STDOUT: !33 = !DILocation(line: 23, column: 25, scope: !29)
// CHECK:STDOUT: !34 = !DILocation(line: 23, column: 30, scope: !29)
// CHECK:STDOUT: !35 = !DILocation(line: 23, column: 1, scope: !29)
// CHECK:STDOUT: !36 = !{!30}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'constant.carbon'
// CHECK:STDOUT: source_filename = "constant.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @array.loc10_6.2 = internal constant [2 x { i64, i32 }] [{ i64, i32 } { i64 1, i32 2 }, { i64, i32 } { i64 3, i32 4 }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeArray.Main(ptr %p) #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_6.1.assign.temp = alloca [2 x { i64, i32 }], align 8, !dbg !43
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc10_6.1.assign.temp), !dbg !43
// CHECK:STDOUT:   %.loc10_43.2.array.index = getelementptr inbounds i8, ptr %.loc10_6.1.assign.temp, i64 0, !dbg !44
// CHECK:STDOUT:   %.loc10_24.3.a = getelementptr inbounds nuw i8, ptr %.loc10_43.2.array.index, i64 0, !dbg !45
// CHECK:STDOUT:   %.loc10_24.6.b = getelementptr inbounds nuw i8, ptr %.loc10_43.2.array.index, i64 8, !dbg !45
// CHECK:STDOUT:   %.loc10_43.4.array.index = getelementptr inbounds i8, ptr %.loc10_6.1.assign.temp, i64 16, !dbg !44
// CHECK:STDOUT:   %.loc10_42.3.a = getelementptr inbounds nuw i8, ptr %.loc10_43.4.array.index, i64 0, !dbg !46
// CHECK:STDOUT:   %.loc10_42.6.b = getelementptr inbounds nuw i8, ptr %.loc10_43.4.array.index, i64 8, !dbg !46
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %.loc10_6.1.assign.temp, ptr align 8 @array.loc10_6.2, i64 32, i1 false), !dbg !43
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %p, ptr align 8 %.loc10_6.1.assign.temp, i64 32, i1 false), !dbg !43
// CHECK:STDOUT:   ret void, !dbg !47
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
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
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !11 = !{null, !8}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !37 = !DIFile(filename: "constant.carbon", directory: "")
// CHECK:STDOUT: !38 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !37, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "MakeArray", linkageName: "_CMakeArray.Main", scope: null, file: !37, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !38, retainedNodes: !48)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !8)
// CHECK:STDOUT: !43 = !DILocation(line: 10, column: 3, scope: !39)
// CHECK:STDOUT: !44 = !DILocation(line: 10, column: 8, scope: !39)
// CHECK:STDOUT: !45 = !DILocation(line: 10, column: 9, scope: !39)
// CHECK:STDOUT: !46 = !DILocation(line: 10, column: 27, scope: !39)
// CHECK:STDOUT: !47 = !DILocation(line: 9, column: 1, scope: !39)
// CHECK:STDOUT: !48 = !{!40}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'one_field.carbon'
// CHECK:STDOUT: source_filename = "one_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define <{ i264, [16 x i8] }> @_CMakeStruct.Main(i264 %n) #0 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_72.2.struct.init = insertvalue <{ i264, [16 x i8] }> poison, i264 %n, 0, !dbg !64
// CHECK:STDOUT:   ret <{ i264, [16 x i8] }> %.loc5_72.2.struct.init, !dbg !65
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i264 @_CGet.Main(<{ i264, [16 x i8] }> %s) #0 !dbg !67 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_59.a = extractvalue <{ i264, [16 x i8] }> %s, 0, !dbg !72
// CHECK:STDOUT:   ret i264 %.loc6_59.a, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define <{ i264, [16 x i8] }> @_CMakeConstant.Main() #0 !dbg !75 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret <{ i264, [16 x i8] }> <{ i264 5, [16 x i8] zeroinitializer }>, !dbg !78
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!50}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !49 = !DIFile(filename: "one_field.carbon", directory: "")
// CHECK:STDOUT: !50 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !49, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !51 = !DIBasicType(name: "int", size: 264, encoding: DW_ATE_signed)
// CHECK:STDOUT: !52 = !{!8, !51}
// CHECK:STDOUT: !53 = !DISubroutineType(types: !52)
// CHECK:STDOUT: !54 = !{!51, !8}
// CHECK:STDOUT: !55 = !DISubroutineType(types: !54)
// CHECK:STDOUT: !56 = !{!8}
// CHECK:STDOUT: !57 = !DISubroutineType(types: !56)
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "MakeStruct", linkageName: "_CMakeStruct.Main", scope: null, file: !49, line: 5, type: !53, spFlags: DISPFlagDefinition, unit: !50, retainedNodes: !66)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !51)
// CHECK:STDOUT: !64 = !DILocation(line: 5, column: 65, scope: !58)
// CHECK:STDOUT: !65 = !DILocation(line: 5, column: 58, scope: !58)
// CHECK:STDOUT: !66 = !{!59}
// CHECK:STDOUT: !67 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Main", scope: null, file: !49, line: 6, type: !55, spFlags: DISPFlagDefinition, unit: !50, retainedNodes: !74)
// CHECK:STDOUT: !68 = !DILocalVariable(arg: 1, scope: !67, type: !8)
// CHECK:STDOUT: !72 = !DILocation(line: 6, column: 58, scope: !67)
// CHECK:STDOUT: !73 = !DILocation(line: 6, column: 51, scope: !67)
// CHECK:STDOUT: !74 = !{!68}
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "MakeConstant", linkageName: "_CMakeConstant.Main", scope: null, file: !49, line: 7, type: !57, spFlags: DISPFlagDefinition, unit: !50)
// CHECK:STDOUT: !78 = !DILocation(line: 7, column: 44, scope: !75)
// CHECK:STDOUT:
