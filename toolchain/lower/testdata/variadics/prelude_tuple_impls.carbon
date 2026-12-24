// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/variadics/prelude_tuple_impls.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/variadics/prelude_tuple_impls.carbon

// --- copy_op.carbon
library "[[@TEST_NAME]]";

fn Call(t: (i32, i32, i32, i32)) -> (i32, i32, i32, i32) {
  return t.(Core.Copy.Op)();
}

// --- eq.carbon
library "[[@TEST_NAME]]";

fn Call(a: (i32, i64), b: (i32, i64)) -> bool {
  return a == b;
}

// --- generic_elements.carbon
library "[[@TEST_NAME]]";

fn Dup[T: Core.Copy](x: T) -> (T, T) {
  let p: (T, T) = (x, x);
  return p.(Core.Copy.Op)();
}

fn Before[T: Core.Ordered, U: Core.Ordered](a: (T, U), b: (T, U)) -> bool {
  return a < b;
}

fn Call(a: (i32, i64), b: (i32, i64)) -> bool {
  return Before(Dup(a.0), Dup(b.0)) and Before(a, b);
}

// --- copy_class_element.carbon
library "[[@TEST_NAME]]";

fn Sink(n: i32);

class C {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Sink(self.n);
      return {.n = self.n};
    }
  }
}

fn Call(t: (C, i32)) -> (C, i32) {
  return t.(Core.Copy.Op)();
}

// --- eq_wider_facet.carbon
library "[[@TEST_NAME]]";

fn Same[... each T: Core.Eq & Core.Copy](a: (... each T), b: (... each T))
    -> bool {
  return a == b;
}

fn Call(a: (i32, bool), b: (i32, bool)) -> bool {
  return Same(a, b);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'copy_op.carbon'
// CHECK:STDOUT: source_filename = "copy_op.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr sret({ i32, i32, i32, i32 }) %return, ptr %t) #0 !dbg !10 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.e95eea6de6dc681a:Copy.Core.bb670238a86ebda7"(ptr %return, ptr %t), !dbg !15
// CHECK:STDOUT:   ret void, !dbg !16
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.e95eea6de6dc681a:Copy.Core.bb670238a86ebda7"(ptr sret({ i32, i32, i32, i32 }) %return, ptr %self) #0 !dbg !19 {
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds i8, ptr %self, i64 0, !dbg !29
// CHECK:STDOUT:   %pack.elem.load = load i32, ptr %pack.elem, align 4, !dbg !29
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !29
// CHECK:STDOUT:   store i32 %pack.elem.load, ptr %tuple.elem, align 4, !dbg !29
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds i8, ptr %self, i64 4, !dbg !29
// CHECK:STDOUT:   %pack.elem.load2 = load i32, ptr %pack.elem1, align 4, !dbg !29
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !29
// CHECK:STDOUT:   store i32 %pack.elem.load2, ptr %tuple.elem3, align 4, !dbg !29
// CHECK:STDOUT:   %pack.elem4 = getelementptr inbounds i8, ptr %self, i64 8, !dbg !29
// CHECK:STDOUT:   %pack.elem.load5 = load i32, ptr %pack.elem4, align 4, !dbg !29
// CHECK:STDOUT:   %tuple.elem6 = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !29
// CHECK:STDOUT:   store i32 %pack.elem.load5, ptr %tuple.elem6, align 4, !dbg !29
// CHECK:STDOUT:   %pack.elem7 = getelementptr inbounds i8, ptr %self, i64 12, !dbg !29
// CHECK:STDOUT:   %pack.elem.load8 = load i32, ptr %pack.elem7, align 4, !dbg !29
// CHECK:STDOUT:   %tuple.elem9 = getelementptr inbounds nuw i8, ptr %return, i64 12, !dbg !29
// CHECK:STDOUT:   store i32 %pack.elem.load8, ptr %tuple.elem9, align 4, !dbg !29
// CHECK:STDOUT:   ret void, !dbg !30
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "copy_op.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !4, line: 3, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !17)
// CHECK:STDOUT: !11 = !DILocalVariable(arg: 1, scope: !10, type: !7)
// CHECK:STDOUT: !15 = !DILocation(line: 4, column: 10, scope: !10)
// CHECK:STDOUT: !16 = !DILocation(line: 4, column: 3, scope: !10)
// CHECK:STDOUT: !17 = !{!11}
// CHECK:STDOUT: !18 = !DIFile(filename: "{{.*}}/prelude/copy.carbon", directory: "")
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e95eea6de6dc681a:Copy.Core.bb670238a86ebda7", scope: null, file: !18, line: 51, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !31)
// CHECK:STDOUT: !20 = !DILocalVariable(arg: 1, scope: !19, type: !7)
// CHECK:STDOUT: !29 = !DILocation(line: 53, column: 12, scope: !19)
// CHECK:STDOUT: !30 = !DILocation(line: 53, column: 5, scope: !19)
// CHECK:STDOUT: !31 = !{!20}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'eq.carbon'
// CHECK:STDOUT: source_filename = "eq.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CCall.Main(ptr %a, ptr %b) #0 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.call = call i1 @"_CEqual.af8a1027b83188e7:EqWith.cca879c835229430.Core.488cd3d4e3927561"(ptr %a, ptr %b), !dbg !44
// CHECK:STDOUT:   ret i1 %tuple.type.as.EqWith.impl.Equal.call, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CEqual.af8a1027b83188e7:EqWith.cca879c835229430.Core.488cd3d4e3927561"(ptr %self, ptr %other) #0 !dbg !49 {
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds i8, ptr %self, i64 0, !dbg !65
// CHECK:STDOUT:   %pack.elem.load = load i32, ptr %pack.elem, align 4, !dbg !65
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds i8, ptr %other, i64 0, !dbg !66
// CHECK:STDOUT:   %pack.elem.load2 = load i32, ptr %pack.elem1, align 4, !dbg !66
// CHECK:STDOUT:   %1 = icmp eq i32 %pack.elem.load, %pack.elem.load2, !dbg !65
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !67
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !68
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   ret i1 false, !dbg !69
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   br label %pack.next, !dbg !64
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next:                                        ; preds = %4
// CHECK:STDOUT:   %pack.elem4 = getelementptr inbounds i8, ptr %self, i64 8, !dbg !65
// CHECK:STDOUT:   %pack.elem.load5 = load i64, ptr %pack.elem4, align 8, !dbg !65
// CHECK:STDOUT:   %pack.elem6 = getelementptr inbounds i8, ptr %other, i64 8, !dbg !66
// CHECK:STDOUT:   %pack.elem.load7 = load i64, ptr %pack.elem6, align 8, !dbg !66
// CHECK:STDOUT:   %5 = icmp eq i64 %pack.elem.load5, %pack.elem.load7, !dbg !65
// CHECK:STDOUT:   %6 = xor i1 %5, true, !dbg !67
// CHECK:STDOUT:   br i1 %6, label %7, label %8, !dbg !68
// CHECK:STDOUT:
// CHECK:STDOUT: 7:                                                ; preds = %pack.next
// CHECK:STDOUT:   ret i1 false, !dbg !69
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %pack.next
// CHECK:STDOUT:   br label %pack.next3, !dbg !64
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next3:                                       ; preds = %8
// CHECK:STDOUT:   ret i1 true, !dbg !70
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!33}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !32 = !DIFile(filename: "eq.carbon", directory: "")
// CHECK:STDOUT: !33 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !32, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !35 = !{!7, !7, !7}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !32, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !33, retainedNodes: !47)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 1, scope: !37, type: !7)
// CHECK:STDOUT: !39 = !DILocalVariable(arg: 2, scope: !37, type: !7)
// CHECK:STDOUT: !44 = !DILocation(line: 4, column: 10, scope: !37)
// CHECK:STDOUT: !46 = !DILocation(line: 4, column: 3, scope: !37)
// CHECK:STDOUT: !47 = !{!38, !39}
// CHECK:STDOUT: !48 = !DIFile(filename: "{{.*}}/prelude/operators/comparison.carbon", directory: "")
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "Equal", linkageName: "_CEqual.af8a1027b83188e7:EqWith.cca879c835229430.Core.488cd3d4e3927561", scope: null, file: !48, line: 77, type: !36, spFlags: DISPFlagDefinition, unit: !33, retainedNodes: !71)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 1, scope: !49, type: !7)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 2, scope: !49, type: !7)
// CHECK:STDOUT: !64 = !DILocation(line: 80, column: 5, scope: !49)
// CHECK:STDOUT: !65 = !DILocation(line: 80, column: 18, scope: !49)
// CHECK:STDOUT: !66 = !DILocation(line: 80, column: 28, scope: !49)
// CHECK:STDOUT: !67 = !DILocation(line: 80, column: 13, scope: !49)
// CHECK:STDOUT: !68 = !DILocation(line: 80, column: 12, scope: !49)
// CHECK:STDOUT: !69 = !DILocation(line: 81, column: 7, scope: !49)
// CHECK:STDOUT: !70 = !DILocation(line: 83, column: 5, scope: !49)
// CHECK:STDOUT: !71 = !{!50, !51}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic_elements.carbon'
// CHECK:STDOUT: source_filename = "generic_elements.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CCall.Main(ptr %a, ptr %b) #0 !dbg !74 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_24.3.temp = alloca { i32, i32 }, align 4, !dbg !82
// CHECK:STDOUT:   %.loc13_34.3.temp = alloca { i32, i32 }, align 4, !dbg !86
// CHECK:STDOUT:   %tuple.loc13_24 = alloca { i32, i32 }, align 4, !dbg !82
// CHECK:STDOUT:   %tuple.loc13_34 = alloca { i32, i32 }, align 4, !dbg !86
// CHECK:STDOUT:   %tuple.elem0.loc13_22.tuple.elem = getelementptr inbounds nuw i8, ptr %a, i64 0, !dbg !81
// CHECK:STDOUT:   %tuple.elem0.loc13_22.tuple.elem.load = load i32, ptr %tuple.elem0.loc13_22.tuple.elem, align 4, !dbg !81
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc13_24.3.temp), !dbg !82
// CHECK:STDOUT:   call void @_CDup.Main.c1e78edb0fdb70ce(ptr %.loc13_24.3.temp, i32 %tuple.elem0.loc13_22.tuple.elem.load), !dbg !82
// CHECK:STDOUT:   %tuple.elem0.loc13_32.tuple.elem = getelementptr inbounds nuw i8, ptr %b, i64 0, !dbg !85
// CHECK:STDOUT:   %tuple.elem0.loc13_32.tuple.elem.load = load i32, ptr %tuple.elem0.loc13_32.tuple.elem, align 4, !dbg !85
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc13_34.3.temp), !dbg !86
// CHECK:STDOUT:   call void @_CDup.Main.c1e78edb0fdb70ce(ptr %.loc13_34.3.temp, i32 %tuple.elem0.loc13_32.tuple.elem.load), !dbg !86
// CHECK:STDOUT:   %tuple.elem0.loc13_24.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc13_24.3.temp, i64 0, !dbg !82
// CHECK:STDOUT:   %.loc13_24.5 = load i32, ptr %tuple.elem0.loc13_24.tuple.elem, align 4, !dbg !82
// CHECK:STDOUT:   %tuple.elem1.loc13_24.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc13_24.3.temp, i64 4, !dbg !82
// CHECK:STDOUT:   %.loc13_24.6 = load i32, ptr %tuple.elem1.loc13_24.tuple.elem, align 4, !dbg !82
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.loc13_24), !dbg !82
// CHECK:STDOUT:   %tuple.loc13_241 = getelementptr inbounds nuw i8, ptr %tuple.loc13_24, i64 0, !dbg !82
// CHECK:STDOUT:   store i32 %.loc13_24.5, ptr %tuple.loc13_241, align 4, !dbg !82
// CHECK:STDOUT:   %tuple.loc13_242 = getelementptr inbounds nuw i8, ptr %tuple.loc13_24, i64 4, !dbg !82
// CHECK:STDOUT:   store i32 %.loc13_24.6, ptr %tuple.loc13_242, align 4, !dbg !82
// CHECK:STDOUT:   %tuple.elem0.loc13_34.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc13_34.3.temp, i64 0, !dbg !86
// CHECK:STDOUT:   %.loc13_34.5 = load i32, ptr %tuple.elem0.loc13_34.tuple.elem, align 4, !dbg !86
// CHECK:STDOUT:   %tuple.elem1.loc13_34.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc13_34.3.temp, i64 4, !dbg !86
// CHECK:STDOUT:   %.loc13_34.6 = load i32, ptr %tuple.elem1.loc13_34.tuple.elem, align 4, !dbg !86
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.loc13_34), !dbg !86
// CHECK:STDOUT:   %tuple.loc13_343 = getelementptr inbounds nuw i8, ptr %tuple.loc13_34, i64 0, !dbg !86
// CHECK:STDOUT:   store i32 %.loc13_34.5, ptr %tuple.loc13_343, align 4, !dbg !86
// CHECK:STDOUT:   %tuple.loc13_344 = getelementptr inbounds nuw i8, ptr %tuple.loc13_34, i64 4, !dbg !86
// CHECK:STDOUT:   store i32 %.loc13_34.6, ptr %tuple.loc13_344, align 4, !dbg !86
// CHECK:STDOUT:   %Before.call.loc13_35 = call i1 @_CBefore.Main.562805f2a7bd0d20(ptr %tuple.loc13_24, ptr %tuple.loc13_34), !dbg !87
// CHECK:STDOUT:   br i1 %Before.call.loc13_35, label %and.rhs, label %and.result, !dbg !87
// CHECK:STDOUT:
// CHECK:STDOUT: and.rhs:                                          ; preds = %entry
// CHECK:STDOUT:   %Before.call.loc13_52 = call i1 @_CBefore.Main.27863a150671435a(ptr %a, ptr %b), !dbg !90
// CHECK:STDOUT:   br label %and.result, !dbg !87
// CHECK:STDOUT:
// CHECK:STDOUT: and.result:                                       ; preds = %and.rhs, %entry
// CHECK:STDOUT:   %0 = phi i1 [ false, %entry ], [ %Before.call.loc13_52, %and.rhs ]
// CHECK:STDOUT:   ret i1 %0, !dbg !91
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDup.Main.c1e78edb0fdb70ce(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !93 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.loc4 = alloca { i32, i32 }, align 4, !dbg !100
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.loc4), !dbg !100
// CHECK:STDOUT:   %tuple.loc41 = getelementptr inbounds nuw i8, ptr %tuple.loc4, i64 0, !dbg !100
// CHECK:STDOUT:   store i32 %x, ptr %tuple.loc41, align 4, !dbg !100
// CHECK:STDOUT:   %tuple.loc42 = getelementptr inbounds nuw i8, ptr %tuple.loc4, i64 4, !dbg !100
// CHECK:STDOUT:   store i32 %x, ptr %tuple.loc42, align 4, !dbg !100
// CHECK:STDOUT:   call void @"_COp.e95eea6de6dc681a:Copy.Core.45084ebd44270936"(ptr %return, ptr %tuple.loc4), !dbg !103
// CHECK:STDOUT:   ret void, !dbg !104
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CBefore.Main.562805f2a7bd0d20(ptr %a, ptr %b) #0 !dbg !106 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.call = call i1 @"_CLess.84c4e1f94e47d9a2:OrderedWith.0a6185004372e9b5.Core.fba5a59ce16ee0bc"(ptr %a, ptr %b), !dbg !113
// CHECK:STDOUT:   ret i1 %OrderedWith.WithSelf.Less.call, !dbg !115
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CBefore.Main.27863a150671435a(ptr %a, ptr %b) #0 !dbg !117 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.call = call i1 @"_CLess.84c4e1f94e47d9a2:OrderedWith.0a6185004372e9b5.Core.9ef61ffa2d9bde3e"(ptr %a, ptr %b), !dbg !124
// CHECK:STDOUT:   ret i1 %OrderedWith.WithSelf.Less.call, !dbg !126
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.e95eea6de6dc681a:Copy.Core.45084ebd44270936"(ptr sret({ i32, i32 }) %return, ptr %self) #0 !dbg !128 {
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds i8, ptr %self, i64 0, !dbg !138
// CHECK:STDOUT:   %pack.elem.load = load i32, ptr %pack.elem, align 4, !dbg !138
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !138
// CHECK:STDOUT:   store i32 %pack.elem.load, ptr %tuple.elem, align 4, !dbg !138
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds i8, ptr %self, i64 4, !dbg !138
// CHECK:STDOUT:   %pack.elem.load2 = load i32, ptr %pack.elem1, align 4, !dbg !138
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !138
// CHECK:STDOUT:   store i32 %pack.elem.load2, ptr %tuple.elem3, align 4, !dbg !138
// CHECK:STDOUT:   ret void, !dbg !139
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CLess.84c4e1f94e47d9a2:OrderedWith.0a6185004372e9b5.Core.fba5a59ce16ee0bc"(ptr %self, ptr %other) #0 !dbg !141 {
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds i8, ptr %self, i64 0, !dbg !157
// CHECK:STDOUT:   %pack.elem.load = load i32, ptr %pack.elem, align 4, !dbg !157
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds i8, ptr %other, i64 0, !dbg !158
// CHECK:STDOUT:   %pack.elem.load2 = load i32, ptr %pack.elem1, align 4, !dbg !158
// CHECK:STDOUT:   %1 = icmp slt i32 %pack.elem.load, %pack.elem.load2, !dbg !157
// CHECK:STDOUT:   br i1 %1, label %2, label %3, !dbg !159
// CHECK:STDOUT:
// CHECK:STDOUT: 2:                                                ; preds = %0
// CHECK:STDOUT:   ret i1 true, !dbg !160
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %pack.elem3 = getelementptr inbounds i8, ptr %other, i64 0, !dbg !161
// CHECK:STDOUT:   %pack.elem.load4 = load i32, ptr %pack.elem3, align 4, !dbg !161
// CHECK:STDOUT:   %pack.elem5 = getelementptr inbounds i8, ptr %self, i64 0, !dbg !162
// CHECK:STDOUT:   %pack.elem.load6 = load i32, ptr %pack.elem5, align 4, !dbg !162
// CHECK:STDOUT:   %4 = icmp slt i32 %pack.elem.load4, %pack.elem.load6, !dbg !161
// CHECK:STDOUT:   br i1 %4, label %5, label %6, !dbg !163
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %3
// CHECK:STDOUT:   ret i1 false, !dbg !164
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %3
// CHECK:STDOUT:   br label %pack.next, !dbg !156
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next:                                        ; preds = %6
// CHECK:STDOUT:   %pack.elem8 = getelementptr inbounds i8, ptr %self, i64 4, !dbg !157
// CHECK:STDOUT:   %pack.elem.load9 = load i32, ptr %pack.elem8, align 4, !dbg !157
// CHECK:STDOUT:   %pack.elem10 = getelementptr inbounds i8, ptr %other, i64 4, !dbg !158
// CHECK:STDOUT:   %pack.elem.load11 = load i32, ptr %pack.elem10, align 4, !dbg !158
// CHECK:STDOUT:   %7 = icmp slt i32 %pack.elem.load9, %pack.elem.load11, !dbg !157
// CHECK:STDOUT:   br i1 %7, label %8, label %9, !dbg !159
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %pack.next
// CHECK:STDOUT:   ret i1 true, !dbg !160
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %pack.next
// CHECK:STDOUT:   %pack.elem12 = getelementptr inbounds i8, ptr %other, i64 4, !dbg !161
// CHECK:STDOUT:   %pack.elem.load13 = load i32, ptr %pack.elem12, align 4, !dbg !161
// CHECK:STDOUT:   %pack.elem14 = getelementptr inbounds i8, ptr %self, i64 4, !dbg !162
// CHECK:STDOUT:   %pack.elem.load15 = load i32, ptr %pack.elem14, align 4, !dbg !162
// CHECK:STDOUT:   %10 = icmp slt i32 %pack.elem.load13, %pack.elem.load15, !dbg !161
// CHECK:STDOUT:   br i1 %10, label %11, label %12, !dbg !163
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %9
// CHECK:STDOUT:   ret i1 false, !dbg !164
// CHECK:STDOUT:
// CHECK:STDOUT: 12:                                               ; preds = %9
// CHECK:STDOUT:   br label %pack.next7, !dbg !156
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next7:                                       ; preds = %12
// CHECK:STDOUT:   ret i1 false, !dbg !166
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CLess.84c4e1f94e47d9a2:OrderedWith.0a6185004372e9b5.Core.9ef61ffa2d9bde3e"(ptr %self, ptr %other) #0 !dbg !168 {
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds i8, ptr %self, i64 0, !dbg !184
// CHECK:STDOUT:   %pack.elem.load = load i32, ptr %pack.elem, align 4, !dbg !184
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds i8, ptr %other, i64 0, !dbg !185
// CHECK:STDOUT:   %pack.elem.load2 = load i32, ptr %pack.elem1, align 4, !dbg !185
// CHECK:STDOUT:   %1 = icmp slt i32 %pack.elem.load, %pack.elem.load2, !dbg !184
// CHECK:STDOUT:   br i1 %1, label %2, label %3, !dbg !186
// CHECK:STDOUT:
// CHECK:STDOUT: 2:                                                ; preds = %0
// CHECK:STDOUT:   ret i1 true, !dbg !187
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %pack.elem3 = getelementptr inbounds i8, ptr %other, i64 0, !dbg !188
// CHECK:STDOUT:   %pack.elem.load4 = load i32, ptr %pack.elem3, align 4, !dbg !188
// CHECK:STDOUT:   %pack.elem5 = getelementptr inbounds i8, ptr %self, i64 0, !dbg !189
// CHECK:STDOUT:   %pack.elem.load6 = load i32, ptr %pack.elem5, align 4, !dbg !189
// CHECK:STDOUT:   %4 = icmp slt i32 %pack.elem.load4, %pack.elem.load6, !dbg !188
// CHECK:STDOUT:   br i1 %4, label %5, label %6, !dbg !190
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %3
// CHECK:STDOUT:   ret i1 false, !dbg !191
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %3
// CHECK:STDOUT:   br label %pack.next, !dbg !183
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next:                                        ; preds = %6
// CHECK:STDOUT:   %pack.elem8 = getelementptr inbounds i8, ptr %self, i64 8, !dbg !184
// CHECK:STDOUT:   %pack.elem.load9 = load i64, ptr %pack.elem8, align 8, !dbg !184
// CHECK:STDOUT:   %pack.elem10 = getelementptr inbounds i8, ptr %other, i64 8, !dbg !185
// CHECK:STDOUT:   %pack.elem.load11 = load i64, ptr %pack.elem10, align 8, !dbg !185
// CHECK:STDOUT:   %7 = icmp slt i64 %pack.elem.load9, %pack.elem.load11, !dbg !184
// CHECK:STDOUT:   br i1 %7, label %8, label %9, !dbg !186
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %pack.next
// CHECK:STDOUT:   ret i1 true, !dbg !187
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %pack.next
// CHECK:STDOUT:   %pack.elem12 = getelementptr inbounds i8, ptr %other, i64 8, !dbg !188
// CHECK:STDOUT:   %pack.elem.load13 = load i64, ptr %pack.elem12, align 8, !dbg !188
// CHECK:STDOUT:   %pack.elem14 = getelementptr inbounds i8, ptr %self, i64 8, !dbg !189
// CHECK:STDOUT:   %pack.elem.load15 = load i64, ptr %pack.elem14, align 8, !dbg !189
// CHECK:STDOUT:   %10 = icmp slt i64 %pack.elem.load13, %pack.elem.load15, !dbg !188
// CHECK:STDOUT:   br i1 %10, label %11, label %12, !dbg !190
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %9
// CHECK:STDOUT:   ret i1 false, !dbg !191
// CHECK:STDOUT:
// CHECK:STDOUT: 12:                                               ; preds = %9
// CHECK:STDOUT:   br label %pack.next7, !dbg !183
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next7:                                       ; preds = %12
// CHECK:STDOUT:   ret i1 false, !dbg !193
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 4, 3, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @_CDup.Main.c1e78edb0fdb70ce, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!73}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !18 = !DIFile(filename: "{{.*}}/prelude/copy.carbon", directory: "")
// CHECK:STDOUT: !35 = !{!7, !7, !7}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !48 = !DIFile(filename: "{{.*}}/prelude/operators/comparison.carbon", directory: "")
// CHECK:STDOUT: !72 = !DIFile(filename: "generic_elements.carbon", directory: "")
// CHECK:STDOUT: !73 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !72, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !72, line: 12, type: !36, spFlags: DISPFlagDefinition, unit: !73, retainedNodes: !92)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !7)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 2, scope: !74, type: !7)
// CHECK:STDOUT: !81 = !DILocation(line: 13, column: 21, scope: !74)
// CHECK:STDOUT: !82 = !DILocation(line: 13, column: 17, scope: !74)
// CHECK:STDOUT: !83 = !{!7, !6}
// CHECK:STDOUT: !84 = !DISubroutineType(types: !83)
// CHECK:STDOUT: !85 = !DILocation(line: 13, column: 31, scope: !74)
// CHECK:STDOUT: !86 = !DILocation(line: 13, column: 27, scope: !74)
// CHECK:STDOUT: !87 = !DILocation(line: 13, column: 10, scope: !74)
// CHECK:STDOUT: !90 = !DILocation(line: 13, column: 41, scope: !74)
// CHECK:STDOUT: !91 = !DILocation(line: 13, column: 3, scope: !74)
// CHECK:STDOUT: !92 = !{!75, !76}
// CHECK:STDOUT: !93 = distinct !DISubprogram(name: "Dup", linkageName: "_CDup.Main.c1e78edb0fdb70ce", scope: null, file: !72, line: 3, type: !84, spFlags: DISPFlagDefinition, unit: !73, retainedNodes: !105)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 1, scope: !93, type: !6)
// CHECK:STDOUT: !100 = !DILocation(line: 4, column: 19, scope: !93)
// CHECK:STDOUT: !103 = !DILocation(line: 5, column: 10, scope: !93)
// CHECK:STDOUT: !104 = !DILocation(line: 5, column: 3, scope: !93)
// CHECK:STDOUT: !105 = !{!94}
// CHECK:STDOUT: !106 = distinct !DISubprogram(name: "Before", linkageName: "_CBefore.Main.562805f2a7bd0d20", scope: null, file: !72, line: 8, type: !36, spFlags: DISPFlagDefinition, unit: !73, retainedNodes: !116)
// CHECK:STDOUT: !107 = !DILocalVariable(arg: 1, scope: !106, type: !7)
// CHECK:STDOUT: !108 = !DILocalVariable(arg: 2, scope: !106, type: !7)
// CHECK:STDOUT: !113 = !DILocation(line: 9, column: 10, scope: !106)
// CHECK:STDOUT: !115 = !DILocation(line: 9, column: 3, scope: !106)
// CHECK:STDOUT: !116 = !{!107, !108}
// CHECK:STDOUT: !117 = distinct !DISubprogram(name: "Before", linkageName: "_CBefore.Main.27863a150671435a", scope: null, file: !72, line: 8, type: !36, spFlags: DISPFlagDefinition, unit: !73, retainedNodes: !127)
// CHECK:STDOUT: !118 = !DILocalVariable(arg: 1, scope: !117, type: !7)
// CHECK:STDOUT: !119 = !DILocalVariable(arg: 2, scope: !117, type: !7)
// CHECK:STDOUT: !124 = !DILocation(line: 9, column: 10, scope: !117)
// CHECK:STDOUT: !126 = !DILocation(line: 9, column: 3, scope: !117)
// CHECK:STDOUT: !127 = !{!118, !119}
// CHECK:STDOUT: !128 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e95eea6de6dc681a:Copy.Core.45084ebd44270936", scope: null, file: !18, line: 51, type: !9, spFlags: DISPFlagDefinition, unit: !73, retainedNodes: !140)
// CHECK:STDOUT: !129 = !DILocalVariable(arg: 1, scope: !128, type: !7)
// CHECK:STDOUT: !138 = !DILocation(line: 53, column: 12, scope: !128)
// CHECK:STDOUT: !139 = !DILocation(line: 53, column: 5, scope: !128)
// CHECK:STDOUT: !140 = !{!129}
// CHECK:STDOUT: !141 = distinct !DISubprogram(name: "Less", linkageName: "_CLess.84c4e1f94e47d9a2:OrderedWith.0a6185004372e9b5.Core.fba5a59ce16ee0bc", scope: null, file: !48, line: 96, type: !36, spFlags: DISPFlagDefinition, unit: !73, retainedNodes: !167)
// CHECK:STDOUT: !142 = !DILocalVariable(arg: 1, scope: !141, type: !7)
// CHECK:STDOUT: !143 = !DILocalVariable(arg: 2, scope: !141, type: !7)
// CHECK:STDOUT: !156 = !DILocation(line: 99, column: 5, scope: !141)
// CHECK:STDOUT: !157 = !DILocation(line: 99, column: 13, scope: !141)
// CHECK:STDOUT: !158 = !DILocation(line: 99, column: 22, scope: !141)
// CHECK:STDOUT: !159 = !DILocation(line: 99, column: 12, scope: !141)
// CHECK:STDOUT: !160 = !DILocation(line: 100, column: 7, scope: !141)
// CHECK:STDOUT: !161 = !DILocation(line: 101, column: 16, scope: !141)
// CHECK:STDOUT: !162 = !DILocation(line: 101, column: 25, scope: !141)
// CHECK:STDOUT: !163 = !DILocation(line: 101, column: 15, scope: !141)
// CHECK:STDOUT: !164 = !DILocation(line: 102, column: 7, scope: !141)
// CHECK:STDOUT: !166 = !DILocation(line: 104, column: 5, scope: !141)
// CHECK:STDOUT: !167 = !{!142, !143}
// CHECK:STDOUT: !168 = distinct !DISubprogram(name: "Less", linkageName: "_CLess.84c4e1f94e47d9a2:OrderedWith.0a6185004372e9b5.Core.9ef61ffa2d9bde3e", scope: null, file: !48, line: 96, type: !36, spFlags: DISPFlagDefinition, unit: !73, retainedNodes: !194)
// CHECK:STDOUT: !169 = !DILocalVariable(arg: 1, scope: !168, type: !7)
// CHECK:STDOUT: !170 = !DILocalVariable(arg: 2, scope: !168, type: !7)
// CHECK:STDOUT: !183 = !DILocation(line: 99, column: 5, scope: !168)
// CHECK:STDOUT: !184 = !DILocation(line: 99, column: 13, scope: !168)
// CHECK:STDOUT: !185 = !DILocation(line: 99, column: 22, scope: !168)
// CHECK:STDOUT: !186 = !DILocation(line: 99, column: 12, scope: !168)
// CHECK:STDOUT: !187 = !DILocation(line: 100, column: 7, scope: !168)
// CHECK:STDOUT: !188 = !DILocation(line: 101, column: 16, scope: !168)
// CHECK:STDOUT: !189 = !DILocation(line: 101, column: 25, scope: !168)
// CHECK:STDOUT: !190 = !DILocation(line: 101, column: 15, scope: !168)
// CHECK:STDOUT: !191 = !DILocation(line: 102, column: 7, scope: !168)
// CHECK:STDOUT: !193 = !DILocation(line: 104, column: 5, scope: !168)
// CHECK:STDOUT: !194 = !{!169, !170}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'copy_class_element.carbon'
// CHECK:STDOUT: source_filename = "copy_class_element.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CSink.Main(i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.C.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !199 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_16.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !204
// CHECK:STDOUT:   %.loc9_16.2 = load i32, ptr %.loc9_16.1.n, align 4, !dbg !204
// CHECK:STDOUT:   call void @_CSink.Main(i32 %.loc9_16.2), !dbg !205
// CHECK:STDOUT:   %.loc10_24.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !206
// CHECK:STDOUT:   %.loc10_24.2 = load i32, ptr %.loc10_24.1.n, align 4, !dbg !206
// CHECK:STDOUT:   %.loc10_26.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !207
// CHECK:STDOUT:   store i32 %.loc10_24.2, ptr %.loc10_26.2.n, align 4, !dbg !207
// CHECK:STDOUT:   ret void, !dbg !208
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr sret({ { i32 }, i32 }) %return, ptr %t) #0 !dbg !210 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.e95eea6de6dc681a:Copy.Core.6bb2693f177927b1"(ptr %return, ptr %t), !dbg !215
// CHECK:STDOUT:   ret void, !dbg !216
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.e95eea6de6dc681a:Copy.Core.6bb2693f177927b1"(ptr sret({ { i32 }, i32 }) %return, ptr %self) #0 !dbg !218 {
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds i8, ptr %self, i64 0, !dbg !228
// CHECK:STDOUT:   %pack.elem.load = load ptr, ptr %pack.elem, align 8, !dbg !228
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !228
// CHECK:STDOUT:   call void @"_COp.C.Main:Copy.Core"(ptr %tuple.elem, ptr %pack.elem.load), !dbg !228
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds i8, ptr %self, i64 8, !dbg !228
// CHECK:STDOUT:   %pack.elem.load2 = load i32, ptr %pack.elem1, align 4, !dbg !228
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !228
// CHECK:STDOUT:   store i32 %pack.elem.load2, ptr %tuple.elem3, align 4, !dbg !228
// CHECK:STDOUT:   ret void, !dbg !229
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!196}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !18 = !DIFile(filename: "{{.*}}/prelude/copy.carbon", directory: "")
// CHECK:STDOUT: !195 = !DIFile(filename: "copy_class_element.carbon", directory: "")
// CHECK:STDOUT: !196 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !195, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !199 = distinct !DISubprogram(name: "Op", linkageName: "_COp.C.Main:Copy.Core", scope: null, file: !195, line: 8, type: !9, spFlags: DISPFlagDefinition, unit: !196, retainedNodes: !209)
// CHECK:STDOUT: !200 = !DILocalVariable(arg: 1, scope: !199, type: !7)
// CHECK:STDOUT: !204 = !DILocation(line: 9, column: 12, scope: !199)
// CHECK:STDOUT: !205 = !DILocation(line: 9, column: 7, scope: !199)
// CHECK:STDOUT: !206 = !DILocation(line: 10, column: 20, scope: !199)
// CHECK:STDOUT: !207 = !DILocation(line: 10, column: 14, scope: !199)
// CHECK:STDOUT: !208 = !DILocation(line: 10, column: 7, scope: !199)
// CHECK:STDOUT: !209 = !{!200}
// CHECK:STDOUT: !210 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !195, line: 15, type: !9, spFlags: DISPFlagDefinition, unit: !196, retainedNodes: !217)
// CHECK:STDOUT: !211 = !DILocalVariable(arg: 1, scope: !210, type: !7)
// CHECK:STDOUT: !215 = !DILocation(line: 16, column: 10, scope: !210)
// CHECK:STDOUT: !216 = !DILocation(line: 16, column: 3, scope: !210)
// CHECK:STDOUT: !217 = !{!211}
// CHECK:STDOUT: !218 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e95eea6de6dc681a:Copy.Core.6bb2693f177927b1", scope: null, file: !18, line: 51, type: !9, spFlags: DISPFlagDefinition, unit: !196, retainedNodes: !230)
// CHECK:STDOUT: !219 = !DILocalVariable(arg: 1, scope: !218, type: !7)
// CHECK:STDOUT: !228 = !DILocation(line: 53, column: 12, scope: !218)
// CHECK:STDOUT: !229 = !DILocation(line: 53, column: 5, scope: !218)
// CHECK:STDOUT: !230 = !{!219}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'eq_wider_facet.carbon'
// CHECK:STDOUT: source_filename = "eq_wider_facet.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CCall.Main(ptr %a, ptr %b) #0 !dbg !233 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Same.call = call i1 @_CSame.Main.23213ac9ec3e1105(ptr %a, ptr %b), !dbg !242
// CHECK:STDOUT:   ret i1 %Same.call, !dbg !243
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CSame.Main.23213ac9ec3e1105(ptr %a, ptr %b) #0 !dbg !245 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.call = call i1 @"_CEqual.af8a1027b83188e7:EqWith.cca879c835229430.Core.ff92ace1a5c4cc85"(ptr %a, ptr %b), !dbg !252
// CHECK:STDOUT:   ret i1 %EqWith.WithSelf.Equal.call, !dbg !254
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CEqual.af8a1027b83188e7:EqWith.cca879c835229430.Core.ff92ace1a5c4cc85"(ptr %self, ptr %other) #0 !dbg !256 {
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds i8, ptr %self, i64 0, !dbg !272
// CHECK:STDOUT:   %pack.elem.load = load i32, ptr %pack.elem, align 4, !dbg !272
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds i8, ptr %other, i64 0, !dbg !273
// CHECK:STDOUT:   %pack.elem.load2 = load i32, ptr %pack.elem1, align 4, !dbg !273
// CHECK:STDOUT:   %1 = icmp eq i32 %pack.elem.load, %pack.elem.load2, !dbg !272
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !274
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !275
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   ret i1 false, !dbg !276
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   br label %pack.next, !dbg !271
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next:                                        ; preds = %4
// CHECK:STDOUT:   %pack.elem4 = getelementptr inbounds i8, ptr %self, i64 4, !dbg !272
// CHECK:STDOUT:   %pack.elem.load5 = load i8, ptr %pack.elem4, align 1, !dbg !272
// CHECK:STDOUT:   %5 = trunc i8 %pack.elem.load5 to i1, !dbg !272
// CHECK:STDOUT:   %pack.elem6 = getelementptr inbounds i8, ptr %other, i64 4, !dbg !273
// CHECK:STDOUT:   %pack.elem.load7 = load i8, ptr %pack.elem6, align 1, !dbg !273
// CHECK:STDOUT:   %6 = trunc i8 %pack.elem.load7 to i1, !dbg !273
// CHECK:STDOUT:   %7 = icmp eq i1 %5, %6, !dbg !272
// CHECK:STDOUT:   %8 = xor i1 %7, true, !dbg !274
// CHECK:STDOUT:   br i1 %8, label %9, label %10, !dbg !275
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %pack.next
// CHECK:STDOUT:   ret i1 false, !dbg !276
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %pack.next
// CHECK:STDOUT:   br label %pack.next3, !dbg !271
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next3:                                       ; preds = %10
// CHECK:STDOUT:   ret i1 true, !dbg !277
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!232}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !35 = !{!7, !7, !7}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !48 = !DIFile(filename: "{{.*}}/prelude/operators/comparison.carbon", directory: "")
// CHECK:STDOUT: !231 = !DIFile(filename: "eq_wider_facet.carbon", directory: "")
// CHECK:STDOUT: !232 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !231, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !233 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !231, line: 8, type: !36, spFlags: DISPFlagDefinition, unit: !232, retainedNodes: !244)
// CHECK:STDOUT: !234 = !DILocalVariable(arg: 1, scope: !233, type: !7)
// CHECK:STDOUT: !235 = !DILocalVariable(arg: 2, scope: !233, type: !7)
// CHECK:STDOUT: !242 = !DILocation(line: 9, column: 10, scope: !233)
// CHECK:STDOUT: !243 = !DILocation(line: 9, column: 3, scope: !233)
// CHECK:STDOUT: !244 = !{!234, !235}
// CHECK:STDOUT: !245 = distinct !DISubprogram(name: "Same", linkageName: "_CSame.Main.23213ac9ec3e1105", scope: null, file: !231, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !232, retainedNodes: !255)
// CHECK:STDOUT: !246 = !DILocalVariable(arg: 1, scope: !245, type: !7)
// CHECK:STDOUT: !247 = !DILocalVariable(arg: 2, scope: !245, type: !7)
// CHECK:STDOUT: !252 = !DILocation(line: 5, column: 10, scope: !245)
// CHECK:STDOUT: !254 = !DILocation(line: 5, column: 3, scope: !245)
// CHECK:STDOUT: !255 = !{!246, !247}
// CHECK:STDOUT: !256 = distinct !DISubprogram(name: "Equal", linkageName: "_CEqual.af8a1027b83188e7:EqWith.cca879c835229430.Core.ff92ace1a5c4cc85", scope: null, file: !48, line: 77, type: !36, spFlags: DISPFlagDefinition, unit: !232, retainedNodes: !278)
// CHECK:STDOUT: !257 = !DILocalVariable(arg: 1, scope: !256, type: !7)
// CHECK:STDOUT: !258 = !DILocalVariable(arg: 2, scope: !256, type: !7)
// CHECK:STDOUT: !271 = !DILocation(line: 80, column: 5, scope: !256)
// CHECK:STDOUT: !272 = !DILocation(line: 80, column: 18, scope: !256)
// CHECK:STDOUT: !273 = !DILocation(line: 80, column: 28, scope: !256)
// CHECK:STDOUT: !274 = !DILocation(line: 80, column: 13, scope: !256)
// CHECK:STDOUT: !275 = !DILocation(line: 80, column: 12, scope: !256)
// CHECK:STDOUT: !276 = !DILocation(line: 81, column: 7, scope: !256)
// CHECK:STDOUT: !277 = !DILocation(line: 83, column: 5, scope: !256)
// CHECK:STDOUT: !278 = !{!257, !258}
// CHECK:STDOUT:
