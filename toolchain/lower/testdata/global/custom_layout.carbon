// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/global/custom_layout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/global/custom_layout.carbon

// An element of a global variable is a constant address. In a type with a
// custom layout, which lowers to an array of bytes, that address is the byte
// offset of the element, not its index: the fields of an imported C++ class are
// where Clang put them, and the fields of a union and the payloads of a
// choice's alternatives all start at offset 0.

// --- cpp_class.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''
struct Point {
  int x;
  int y;
};
Point MakePoint() noexcept;
''';

class Labeled {
  extend base: Cpp.Point;
  var label: i32;
}

var point: Cpp.Point;
var labeled: Labeled = {.base = Cpp.MakePoint(), .label = 0};
var pair: (i32, Cpp.Point) = (0, Cpp.MakePoint());

fn WriteField() { point.y = 1; }
fn WriteBaseField() { labeled.y = 2; }
fn WriteDerivedField() { labeled.label = 3; }
fn WriteTupleElementField() { pair.1.y = 4; }

// --- union.carbon

library "[[@TEST_NAME]]";

union Word {
  var whole: i64;
  var low: i32;
  var bytes: array(i8, 8);
}

var word: Word;

fn WriteLow() { word.low = 1; }
fn ReadByte() -> i8 { return word.bytes[0]; }

// --- choice.carbon

library "[[@TEST_NAME]]";

choice Shape {
  Circle(radius: i32),
  Box(width: i32, height: i32)
}

var shape: Shape = Shape.Box(3, 4);

fn Height() -> i32 {
  match (shape) {
    case .Circle(radius: i32) => { return radius; }
    case .Box(unused width: i32, height: i32) => { return height; }
  }
  return 0;
}

// --- aligned.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''
struct alignas(64) Block { int tag; };
''';

// A byte array of the right size still needs the alignment of Block.
var block: Cpp.Block;

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'cpp_class.carbon'
// CHECK:STDOUT: source_filename = "cpp_class.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cpoint.Main = global [8 x i8] zeroinitializer, align 4
// CHECK:STDOUT: @_Clabeled.Main = global { [8 x i8], i32 } zeroinitializer
// CHECK:STDOUT: @_Cpair.Main = global { i32, [8 x i8] } zeroinitializer
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN5PointC1Ev.carbon_thunk.(ptr noundef %return) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !48
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !48
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:Default.c4df7f28e2a4fc48.Core:Point.Cpp"(ptr sret([8 x i8]) %return) #1 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_ZN5PointC1Ev.carbon_thunk.(ptr %return), !dbg !16
// CHECK:STDOUT:   ret void, !dbg !16
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z9MakePointv.carbon_thunk.(ptr noundef %return) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !48
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !48
// CHECK:STDOUT:   %call = call i64 @_Z9MakePointv() #2
// CHECK:STDOUT:   store i64 %call, ptr %0, align 4
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CWriteField.Main() #2 !dbg !17 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 1, ptr getelementptr inbounds nuw (i8, ptr @_Cpoint.Main, i64 4), align 4, !dbg !18
// CHECK:STDOUT:   ret void, !dbg !19
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CWriteBaseField.Main() #2 !dbg !20 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 2, ptr getelementptr inbounds nuw (i8, ptr @_Clabeled.Main, i64 4), align 4, !dbg !21
// CHECK:STDOUT:   ret void, !dbg !22
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CWriteDerivedField.Main() #2 !dbg !23 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 3, ptr getelementptr inbounds nuw (i8, ptr @_Clabeled.Main, i64 8), align 4, !dbg !24
// CHECK:STDOUT:   ret void, !dbg !25
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CWriteTupleElementField.Main() #2 !dbg !26 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 4, ptr getelementptr inbounds nuw (i8, ptr getelementptr inbounds nuw (i8, ptr @_Cpair.Main, i64 4), i64 4), align 4, !dbg !27
// CHECK:STDOUT:   ret void, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #2 !dbg !29 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.b71acf8f520c2a8b:DefaultOrUnformed.Core.4254c21038de9c93"(ptr @_Cpoint.Main), !dbg !30
// CHECK:STDOUT:   call void @_Z9MakePointv.carbon_thunk.(ptr @_Clabeled.Main), !dbg !31
// CHECK:STDOUT:   store i32 0, ptr getelementptr inbounds nuw (i8, ptr @_Clabeled.Main, i64 8), align 4, !dbg !32
// CHECK:STDOUT:   call void @_Z9MakePointv.carbon_thunk.(ptr getelementptr inbounds nuw (i8, ptr @_Cpair.Main, i64 4)), !dbg !34
// CHECK:STDOUT:   store i32 0, ptr @_Cpair.Main, align 4, !dbg !35
// CHECK:STDOUT:   ret void, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.b71acf8f520c2a8b:DefaultOrUnformed.Core.4254c21038de9c93"(ptr sret([8 x i8]) %return) #2 !dbg !39 {
// CHECK:STDOUT:   call void @"_COp:thunk:Default.c4df7f28e2a4fc48.Core:Point.Cpp"(ptr %return), !dbg !42
// CHECK:STDOUT:   ret void, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare i64 @_Z9MakePointv() #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_Clabeled.Main, { 0, 2, 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!51, !52, !53, !54, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!56}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "cpp_class.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:Default.c4df7f28e2a4fc48.Core:Point.Cpp", scope: null, file: !4, line: 5, type: !11, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !16 = !DILocation(line: 5, column: 8, scope: !14)
// CHECK:STDOUT: !17 = distinct !DISubprogram(name: "WriteField", linkageName: "_CWriteField.Main", scope: null, file: !4, line: 21, type: !13, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !18 = !DILocation(line: 21, column: 19, scope: !17)
// CHECK:STDOUT: !19 = !DILocation(line: 21, column: 1, scope: !17)
// CHECK:STDOUT: !20 = distinct !DISubprogram(name: "WriteBaseField", linkageName: "_CWriteBaseField.Main", scope: null, file: !4, line: 22, type: !13, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !21 = !DILocation(line: 22, column: 23, scope: !20)
// CHECK:STDOUT: !22 = !DILocation(line: 22, column: 1, scope: !20)
// CHECK:STDOUT: !23 = distinct !DISubprogram(name: "WriteDerivedField", linkageName: "_CWriteDerivedField.Main", scope: null, file: !4, line: 23, type: !13, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !24 = !DILocation(line: 23, column: 26, scope: !23)
// CHECK:STDOUT: !25 = !DILocation(line: 23, column: 1, scope: !23)
// CHECK:STDOUT: !26 = distinct !DISubprogram(name: "WriteTupleElementField", linkageName: "_CWriteTupleElementField.Main", scope: null, file: !4, line: 24, type: !13, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !27 = !DILocation(line: 24, column: 31, scope: !26)
// CHECK:STDOUT: !28 = !DILocation(line: 24, column: 1, scope: !26)
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !4, type: !13, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !30 = !DILocation(line: 17, column: 1, scope: !29)
// CHECK:STDOUT: !31 = !DILocation(line: 18, column: 33, scope: !29)
// CHECK:STDOUT: !32 = !DILocation(line: 18, column: 24, scope: !29)
// CHECK:STDOUT: !34 = !DILocation(line: 19, column: 34, scope: !29)
// CHECK:STDOUT: !35 = !DILocation(line: 19, column: 30, scope: !29)
// CHECK:STDOUT: !37 = !DILocation(line: 0, scope: !29)
// CHECK:STDOUT: !38 = !DIFile(filename: "{{.*}}/prelude/default.carbon", directory: "")
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "Op", linkageName: "_COp.b71acf8f520c2a8b:DefaultOrUnformed.Core.4254c21038de9c93", scope: null, file: !38, line: 45, type: !11, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !42 = !DILocation(line: 46, column: 12, scope: !39)
// CHECK:STDOUT: !43 = !DILocation(line: 46, column: 5, scope: !39)
// CHECK:STDOUT: !44 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !45 = !{!"omnipotent char", !44, i64 0}
// CHECK:STDOUT: !46 = !{!"any pointer", !45, i64 0}
// CHECK:STDOUT: !47 = !{!"p1 _ZTS5Point", !46, i64 0}
// CHECK:STDOUT: !48 = !{!47, !47, i64 0}
// CHECK:STDOUT: !49 = !{!"int", !45, i64 0}
// CHECK:STDOUT: !51 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !52 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !53 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !54 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !55 = !{!"__libc_errno", !49, i64 0}
// CHECK:STDOUT: !56 = !{!55, !49, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'union.carbon'
// CHECK:STDOUT: source_filename = "union.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cword.Main = global [8 x i8] zeroinitializer, align 8
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CWriteLow.Main() #0 !dbg !63 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 1, ptr @_Cword.Main, align 4, !dbg !64
// CHECK:STDOUT:   ret void, !dbg !65
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i8 @_CReadByte.Main() #0 !dbg !66 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_42.2 = load i8, ptr @_Cword.Main, align 1, !dbg !69
// CHECK:STDOUT:   ret i8 %.loc13_42.2, !dbg !70
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !71 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!58}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !12 = !{null}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !57 = !DIFile(filename: "union.carbon", directory: "")
// CHECK:STDOUT: !58 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !57, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !60 = !DIBasicType(name: "int", size: 8, encoding: DW_ATE_signed)
// CHECK:STDOUT: !61 = !{!60}
// CHECK:STDOUT: !62 = !DISubroutineType(types: !61)
// CHECK:STDOUT: !63 = distinct !DISubprogram(name: "WriteLow", linkageName: "_CWriteLow.Main", scope: null, file: !57, line: 12, type: !13, spFlags: DISPFlagDefinition, unit: !58)
// CHECK:STDOUT: !64 = !DILocation(line: 12, column: 17, scope: !63)
// CHECK:STDOUT: !65 = !DILocation(line: 12, column: 1, scope: !63)
// CHECK:STDOUT: !66 = distinct !DISubprogram(name: "ReadByte", linkageName: "_CReadByte.Main", scope: null, file: !57, line: 13, type: !62, spFlags: DISPFlagDefinition, unit: !58)
// CHECK:STDOUT: !69 = !DILocation(line: 13, column: 30, scope: !66)
// CHECK:STDOUT: !70 = !DILocation(line: 13, column: 23, scope: !66)
// CHECK:STDOUT: !71 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !57, type: !13, spFlags: DISPFlagDefinition, unit: !58)
// CHECK:STDOUT: !73 = !DILocation(line: 0, scope: !71)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'choice.carbon'
// CHECK:STDOUT: source_filename = "choice.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cshape.Main = global <{ <{ i1, [3 x i8] }>, [8 x i8] }> zeroinitializer, align 4
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCircle.Shape.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [8 x i8] }>) %return, i32 %_) #0 !dbg !83 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc4_14.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !85
// CHECK:STDOUT:   %.loc4_14.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !85
// CHECK:STDOUT:   %.loc4_14.5.Circle = getelementptr inbounds nuw i8, ptr %.loc4_14.4.payload, i64 0, !dbg !85
// CHECK:STDOUT:   %.loc5_22.2.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !86
// CHECK:STDOUT:   store { i32 } %.loc5_22.2.tuple.init, ptr %.loc4_14.5.Circle, align 4, !dbg !85
// CHECK:STDOUT:   store i8 0, ptr %.loc4_14.1.discriminant, align 1, !dbg !85
// CHECK:STDOUT:   ret void, !dbg !85
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CBox.Shape.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [8 x i8] }>) %return, i32 %_, i32 %_1) #0 !dbg !88 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc4_14.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !91
// CHECK:STDOUT:   %.loc4_14.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !91
// CHECK:STDOUT:   %.loc4_14.5.Box = getelementptr inbounds nuw i8, ptr %.loc4_14.4.payload, i64 0, !dbg !91
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc4_14.5.Box, i64 0, !dbg !91
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !91
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc4_14.5.Box, i64 4, !dbg !91
// CHECK:STDOUT:   store i32 %_1, ptr %tuple.elem1.tuple.elem, align 4, !dbg !91
// CHECK:STDOUT:   store i8 1, ptr %.loc4_14.1.discriminant, align 1, !dbg !91
// CHECK:STDOUT:   ret void, !dbg !91
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CHeight.Main() #0 !dbg !93 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_31.4 = load i8, ptr @_Cshape.Main, align 1, !dbg !96
// CHECK:STDOUT:   %.loc13_31.41 = trunc i8 %.loc13_31.4 to i1, !dbg !96
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc13 = icmp eq i1 false, %.loc13_31.41, !dbg !96
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc13, label %match.case.then.loc13, label %match.case.else.loc13, !dbg !96
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc13:                            ; preds = %entry
// CHECK:STDOUT:   %.loc13_31.9 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_Cshape.Main, i64 4), align 4, !dbg !96
// CHECK:STDOUT:   ret i32 %.loc13_31.9, !dbg !99
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc13:                            ; preds = %entry
// CHECK:STDOUT:   %.loc14_47.4 = load i8, ptr @_Cshape.Main, align 1, !dbg !100
// CHECK:STDOUT:   %.loc14_47.42 = trunc i8 %.loc14_47.4 to i1, !dbg !100
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc14 = icmp eq i1 true, %.loc14_47.42, !dbg !100
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc14, label %match.case.then.loc14, label %match.case.else.loc14, !dbg !100
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc14:                            ; preds = %match.case.else.loc14, %match.case.else.loc13
// CHECK:STDOUT:   %.loc14_47.9 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_Cshape.Main, i64 4), align 4, !dbg !100
// CHECK:STDOUT:   %.loc14_47.10 = load i32, ptr getelementptr inbounds nuw (i8, ptr getelementptr inbounds nuw (i8, ptr @_Cshape.Main, i64 4), i64 4), align 4, !dbg !100
// CHECK:STDOUT:   ret i32 %.loc14_47.10, !dbg !104
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc14:                            ; preds = %match.case.else.loc13
// CHECK:STDOUT:   br label %match.case.then.loc14, !dbg !105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !106 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CBox.Shape.Main(ptr @_Cshape.Main, i32 3, i32 4), !dbg !107
// CHECK:STDOUT:   ret void, !dbg !109
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_Cshape.Main, { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr getelementptr inbounds nuw (i8, ptr @_Cshape.Main, i64 4), { 2, 0, 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!75}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !12 = !{null}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !74 = !DIFile(filename: "choice.carbon", directory: "")
// CHECK:STDOUT: !75 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !74, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !77 = !{!7, !6}
// CHECK:STDOUT: !78 = !DISubroutineType(types: !77)
// CHECK:STDOUT: !79 = !{!7, !6, !6}
// CHECK:STDOUT: !80 = !DISubroutineType(types: !79)
// CHECK:STDOUT: !81 = !{!6}
// CHECK:STDOUT: !82 = !DISubroutineType(types: !81)
// CHECK:STDOUT: !83 = distinct !DISubprogram(name: "Circle", linkageName: "_CCircle.Shape.Main", scope: null, file: !74, line: 4, type: !78, spFlags: DISPFlagDefinition, unit: !75, retainedNodes: !87)
// CHECK:STDOUT: !84 = !DILocalVariable(arg: 1, scope: !83, type: !6)
// CHECK:STDOUT: !85 = !DILocation(line: 4, column: 1, scope: !83)
// CHECK:STDOUT: !86 = !DILocation(line: 5, column: 22, scope: !83)
// CHECK:STDOUT: !87 = !{!84}
// CHECK:STDOUT: !88 = distinct !DISubprogram(name: "Box", linkageName: "_CBox.Shape.Main", scope: null, file: !74, line: 4, type: !80, spFlags: DISPFlagDefinition, unit: !75, retainedNodes: !92)
// CHECK:STDOUT: !89 = !DILocalVariable(arg: 1, scope: !88, type: !6)
// CHECK:STDOUT: !90 = !DILocalVariable(arg: 2, scope: !88, type: !6)
// CHECK:STDOUT: !91 = !DILocation(line: 4, column: 1, scope: !88)
// CHECK:STDOUT: !92 = !{!89, !90}
// CHECK:STDOUT: !93 = distinct !DISubprogram(name: "Height", linkageName: "_CHeight.Main", scope: null, file: !74, line: 11, type: !82, spFlags: DISPFlagDefinition, unit: !75)
// CHECK:STDOUT: !96 = !DILocation(line: 13, column: 5, scope: !93)
// CHECK:STDOUT: !99 = !DILocation(line: 13, column: 36, scope: !93)
// CHECK:STDOUT: !100 = !DILocation(line: 14, column: 5, scope: !93)
// CHECK:STDOUT: !104 = !DILocation(line: 14, column: 52, scope: !93)
// CHECK:STDOUT: !105 = !DILocation(line: 12, column: 3, scope: !93)
// CHECK:STDOUT: !106 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !74, type: !13, spFlags: DISPFlagDefinition, unit: !75)
// CHECK:STDOUT: !107 = !DILocation(line: 9, column: 20, scope: !106)
// CHECK:STDOUT: !109 = !DILocation(line: 0, scope: !106)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'aligned.carbon'
// CHECK:STDOUT: source_filename = "aligned.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cblock.Main = global [64 x i8] zeroinitializer, align 64
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN5BlockC1Ev.carbon_thunk.(ptr noundef %return) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !124
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !124
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:Default.3a712a362ec0656d.Core:Block.Cpp"(ptr sret([64 x i8]) %return) #1 !dbg !112 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_ZN5BlockC1Ev.carbon_thunk.(ptr %return), !dbg !114
// CHECK:STDOUT:   ret void, !dbg !114
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #2 !dbg !115 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.b71acf8f520c2a8b:DefaultOrUnformed.Core.8116fc0deb5bf25a"(ptr @_Cblock.Main), !dbg !116
// CHECK:STDOUT:   ret void, !dbg !117
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.b71acf8f520c2a8b:DefaultOrUnformed.Core.8116fc0deb5bf25a"(ptr sret([64 x i8]) %return) #2 !dbg !118 {
// CHECK:STDOUT:   call void @"_COp:thunk:Default.3a712a362ec0656d.Core:Block.Cpp"(ptr %return), !dbg !121
// CHECK:STDOUT:   ret void, !dbg !122
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!111}
// CHECK:STDOUT: !llvm.module.flags = !{!51, !52, !53, !54, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!56}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !38 = !DIFile(filename: "{{.*}}/prelude/default.carbon", directory: "")
// CHECK:STDOUT: !44 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !45 = !{!"omnipotent char", !44, i64 0}
// CHECK:STDOUT: !46 = !{!"any pointer", !45, i64 0}
// CHECK:STDOUT: !49 = !{!"int", !45, i64 0}
// CHECK:STDOUT: !51 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !52 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !53 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !54 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !55 = !{!"__libc_errno", !49, i64 0}
// CHECK:STDOUT: !56 = !{!55, !49, i64 0}
// CHECK:STDOUT: !110 = !DIFile(filename: "aligned.carbon", directory: "")
// CHECK:STDOUT: !111 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !110, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !112 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:Default.3a712a362ec0656d.Core:Block.Cpp", scope: null, file: !110, line: 5, type: !11, spFlags: DISPFlagDefinition, unit: !111)
// CHECK:STDOUT: !114 = !DILocation(line: 5, column: 20, scope: !112)
// CHECK:STDOUT: !115 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !110, type: !13, spFlags: DISPFlagDefinition, unit: !111)
// CHECK:STDOUT: !116 = !DILocation(line: 9, column: 1, scope: !115)
// CHECK:STDOUT: !117 = !DILocation(line: 0, scope: !115)
// CHECK:STDOUT: !118 = distinct !DISubprogram(name: "Op", linkageName: "_COp.b71acf8f520c2a8b:DefaultOrUnformed.Core.8116fc0deb5bf25a", scope: null, file: !38, line: 45, type: !11, spFlags: DISPFlagDefinition, unit: !111)
// CHECK:STDOUT: !121 = !DILocation(line: 46, column: 12, scope: !118)
// CHECK:STDOUT: !122 = !DILocation(line: 46, column: 5, scope: !118)
// CHECK:STDOUT: !123 = !{!"p1 _ZTS5Block", !46, i64 0}
// CHECK:STDOUT: !124 = !{!123, !123, i64 0}
// CHECK:STDOUT:
