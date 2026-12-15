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
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr sret({ i32, i32, i32, i32 }) %return, ptr %t) #0 !dbg !10 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.e97d0ca1040339b6:Copy.Core.e4bc74f2f1dd17f4"(ptr %return, ptr %t), !dbg !15
// CHECK:STDOUT:   ret void, !dbg !16
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.e97d0ca1040339b6:Copy.Core.e4bc74f2f1dd17f4"(ptr sret({ i32, i32, i32, i32 }) %return, ptr %self) #0 !dbg !19 {
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds { i32, i32, i32, i32 }, ptr %self, i32 0, i32 0, !dbg !29
// CHECK:STDOUT:   %pack.elem.load = load i32, ptr %pack.elem, align 4, !dbg !29
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32, i32, i32, i32 }, ptr %return, i32 0, i32 0, !dbg !29
// CHECK:STDOUT:   store i32 %pack.elem.load, ptr %tuple.elem, align 4, !dbg !29
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds { i32, i32, i32, i32 }, ptr %self, i32 0, i32 1, !dbg !29
// CHECK:STDOUT:   %pack.elem.load2 = load i32, ptr %pack.elem1, align 4, !dbg !29
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw { i32, i32, i32, i32 }, ptr %return, i32 0, i32 1, !dbg !29
// CHECK:STDOUT:   store i32 %pack.elem.load2, ptr %tuple.elem3, align 4, !dbg !29
// CHECK:STDOUT:   %pack.elem4 = getelementptr inbounds { i32, i32, i32, i32 }, ptr %self, i32 0, i32 2, !dbg !29
// CHECK:STDOUT:   %pack.elem.load5 = load i32, ptr %pack.elem4, align 4, !dbg !29
// CHECK:STDOUT:   %tuple.elem6 = getelementptr inbounds nuw { i32, i32, i32, i32 }, ptr %return, i32 0, i32 2, !dbg !29
// CHECK:STDOUT:   store i32 %pack.elem.load5, ptr %tuple.elem6, align 4, !dbg !29
// CHECK:STDOUT:   %pack.elem7 = getelementptr inbounds { i32, i32, i32, i32 }, ptr %self, i32 0, i32 3, !dbg !29
// CHECK:STDOUT:   %pack.elem.load8 = load i32, ptr %pack.elem7, align 4, !dbg !29
// CHECK:STDOUT:   %tuple.elem9 = getelementptr inbounds nuw { i32, i32, i32, i32 }, ptr %return, i32 0, i32 3, !dbg !29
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
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e97d0ca1040339b6:Copy.Core.e4bc74f2f1dd17f4", scope: null, file: !18, line: 51, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !31)
// CHECK:STDOUT: !20 = !DILocalVariable(arg: 1, scope: !19, type: !7)
// CHECK:STDOUT: !29 = !DILocation(line: 53, column: 12, scope: !19)
// CHECK:STDOUT: !30 = !DILocation(line: 53, column: 5, scope: !19)
// CHECK:STDOUT: !31 = !{!20}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'eq.carbon'
// CHECK:STDOUT: source_filename = "eq.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CCall.Main(ptr %a, ptr %b) #0 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.call = call i1 @"_CEqual.4239cb399c0b0701:EqWith.5008e993efea257a.Core.f5c0839061e4fe32"(ptr %a, ptr %b), !dbg !44
// CHECK:STDOUT:   ret i1 %tuple.type.as.EqWith.impl.Equal.call, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CEqual.4239cb399c0b0701:EqWith.5008e993efea257a.Core.f5c0839061e4fe32"(ptr %self, ptr %other) #0 !dbg !49 {
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds <{ <{ i32, [4 x i8] }>, i64 }>, ptr %self, i32 0, i32 0, !dbg !65
// CHECK:STDOUT:   %pack.elem.load = load i32, ptr %pack.elem, align 4, !dbg !65
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds <{ <{ i32, [4 x i8] }>, i64 }>, ptr %other, i32 0, i32 0, !dbg !66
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
// CHECK:STDOUT:   %pack.elem4 = getelementptr inbounds <{ <{ i32, [4 x i8] }>, i64 }>, ptr %self, i32 0, i32 1, !dbg !65
// CHECK:STDOUT:   %pack.elem.load5 = load i64, ptr %pack.elem4, align 8, !dbg !65
// CHECK:STDOUT:   %pack.elem6 = getelementptr inbounds <{ <{ i32, [4 x i8] }>, i64 }>, ptr %other, i32 0, i32 1, !dbg !66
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
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "Equal", linkageName: "_CEqual.4239cb399c0b0701:EqWith.5008e993efea257a.Core.f5c0839061e4fe32", scope: null, file: !48, line: 77, type: !36, spFlags: DISPFlagDefinition, unit: !33, retainedNodes: !71)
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
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CCall.Main(ptr %a, ptr %b) #0 !dbg !76 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_24.3.temp = alloca { i32, i32 }, align 4, !dbg !84
// CHECK:STDOUT:   %.loc13_34.3.temp = alloca { i32, i32 }, align 4, !dbg !88
// CHECK:STDOUT:   %tuple.loc13_24 = alloca { i32, i32 }, align 4, !dbg !84
// CHECK:STDOUT:   %tuple.loc13_34 = alloca { i32, i32 }, align 4, !dbg !88
// CHECK:STDOUT:   %tuple.elem0.loc13_22.tuple.elem = getelementptr inbounds nuw <{ <{ i32, [4 x i8] }>, i64 }>, ptr %a, i32 0, i32 0, !dbg !83
// CHECK:STDOUT:   %tuple.elem0.loc13_22.tuple.elem.load = load i32, ptr %tuple.elem0.loc13_22.tuple.elem, align 4, !dbg !83
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc13_24.3.temp), !dbg !84
// CHECK:STDOUT:   call void @_CDup.Main.2fad9574e050607e(ptr %.loc13_24.3.temp, i32 %tuple.elem0.loc13_22.tuple.elem.load), !dbg !84
// CHECK:STDOUT:   %tuple.elem0.loc13_32.tuple.elem = getelementptr inbounds nuw <{ <{ i32, [4 x i8] }>, i64 }>, ptr %b, i32 0, i32 0, !dbg !87
// CHECK:STDOUT:   %tuple.elem0.loc13_32.tuple.elem.load = load i32, ptr %tuple.elem0.loc13_32.tuple.elem, align 4, !dbg !87
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc13_34.3.temp), !dbg !88
// CHECK:STDOUT:   call void @_CDup.Main.2fad9574e050607e(ptr %.loc13_34.3.temp, i32 %tuple.elem0.loc13_32.tuple.elem.load), !dbg !88
// CHECK:STDOUT:   %tuple.elem0.loc13_24.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc13_24.3.temp, i32 0, i32 0, !dbg !84
// CHECK:STDOUT:   %.loc13_24.5 = load i32, ptr %tuple.elem0.loc13_24.tuple.elem, align 4, !dbg !84
// CHECK:STDOUT:   %tuple.elem1.loc13_24.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc13_24.3.temp, i32 0, i32 1, !dbg !84
// CHECK:STDOUT:   %.loc13_24.6 = load i32, ptr %tuple.elem1.loc13_24.tuple.elem, align 4, !dbg !84
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.loc13_24), !dbg !84
// CHECK:STDOUT:   %tuple.loc13_241 = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.loc13_24, i32 0, i32 0, !dbg !84
// CHECK:STDOUT:   store i32 %.loc13_24.5, ptr %tuple.loc13_241, align 4, !dbg !84
// CHECK:STDOUT:   %tuple.loc13_242 = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.loc13_24, i32 0, i32 1, !dbg !84
// CHECK:STDOUT:   store i32 %.loc13_24.6, ptr %tuple.loc13_242, align 4, !dbg !84
// CHECK:STDOUT:   %tuple.elem0.loc13_34.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc13_34.3.temp, i32 0, i32 0, !dbg !88
// CHECK:STDOUT:   %.loc13_34.5 = load i32, ptr %tuple.elem0.loc13_34.tuple.elem, align 4, !dbg !88
// CHECK:STDOUT:   %tuple.elem1.loc13_34.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc13_34.3.temp, i32 0, i32 1, !dbg !88
// CHECK:STDOUT:   %.loc13_34.6 = load i32, ptr %tuple.elem1.loc13_34.tuple.elem, align 4, !dbg !88
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.loc13_34), !dbg !88
// CHECK:STDOUT:   %tuple.loc13_343 = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.loc13_34, i32 0, i32 0, !dbg !88
// CHECK:STDOUT:   store i32 %.loc13_34.5, ptr %tuple.loc13_343, align 4, !dbg !88
// CHECK:STDOUT:   %tuple.loc13_344 = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.loc13_34, i32 0, i32 1, !dbg !88
// CHECK:STDOUT:   store i32 %.loc13_34.6, ptr %tuple.loc13_344, align 4, !dbg !88
// CHECK:STDOUT:   %Before.call.loc13_35 = call i1 @_CBefore.Main.3e28d9564361e03f(ptr %tuple.loc13_24, ptr %tuple.loc13_34), !dbg !89
// CHECK:STDOUT:   br i1 %Before.call.loc13_35, label %and.rhs, label %and.result, !dbg !89
// CHECK:STDOUT:
// CHECK:STDOUT: and.rhs:                                          ; preds = %entry
// CHECK:STDOUT:   %Before.call.loc13_52 = call i1 @_CBefore.Main.460a56c6c9e95238(ptr %a, ptr %b), !dbg !92
// CHECK:STDOUT:   br label %and.result, !dbg !89
// CHECK:STDOUT:
// CHECK:STDOUT: and.result:                                       ; preds = %and.rhs, %entry
// CHECK:STDOUT:   %0 = phi i1 [ false, %entry ], [ %Before.call.loc13_52, %and.rhs ]
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %.loc13_34.3.temp), !dbg !88
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %.loc13_24.3.temp), !dbg !84
// CHECK:STDOUT:   ret i1 %0, !dbg !93
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !95 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !97
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !97
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !97
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !97
// CHECK:STDOUT:   ret void, !dbg !97
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDup.Main.2fad9574e050607e(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !101 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.loc4 = alloca { i32, i32 }, align 4, !dbg !108
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.loc4), !dbg !108
// CHECK:STDOUT:   %tuple.loc41 = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.loc4, i32 0, i32 0, !dbg !108
// CHECK:STDOUT:   store i32 %x, ptr %tuple.loc41, align 4, !dbg !108
// CHECK:STDOUT:   %tuple.loc42 = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.loc4, i32 0, i32 1, !dbg !108
// CHECK:STDOUT:   store i32 %x, ptr %tuple.loc42, align 4, !dbg !108
// CHECK:STDOUT:   call void @"_COp.e97d0ca1040339b6:Copy.Core.ad66b24a2988143c"(ptr %return, ptr %tuple.loc4), !dbg !111
// CHECK:STDOUT:   ret void, !dbg !112
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CBefore.Main.3e28d9564361e03f(ptr %a, ptr %b) #0 !dbg !114 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.call = call i1 @"_CLess.4239cb399c0b0701:OrderedWith.5008e993efea257a.Core.dadf92647db2df8b"(ptr %a, ptr %b), !dbg !121
// CHECK:STDOUT:   ret i1 %OrderedWith.WithSelf.Less.call, !dbg !123
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CBefore.Main.460a56c6c9e95238(ptr %a, ptr %b) #0 !dbg !125 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.call = call i1 @"_CLess.4239cb399c0b0701:OrderedWith.5008e993efea257a.Core.b9b39a5af0925e9c"(ptr %a, ptr %b), !dbg !132
// CHECK:STDOUT:   ret i1 %OrderedWith.WithSelf.Less.call, !dbg !134
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %t) #0 !dbg !137 {
// CHECK:STDOUT:   call void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %t), !dbg !141
// CHECK:STDOUT:   ret void, !dbg !142
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !144 {
// CHECK:STDOUT:   ret void, !dbg !149
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.e97d0ca1040339b6:Copy.Core.ad66b24a2988143c"(ptr sret({ i32, i32 }) %return, ptr %self) #0 !dbg !151 {
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !161
// CHECK:STDOUT:   %pack.elem.load = load i32, ptr %pack.elem, align 4, !dbg !161
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !161
// CHECK:STDOUT:   store i32 %pack.elem.load, ptr %tuple.elem, align 4, !dbg !161
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !161
// CHECK:STDOUT:   %pack.elem.load2 = load i32, ptr %pack.elem1, align 4, !dbg !161
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !161
// CHECK:STDOUT:   store i32 %pack.elem.load2, ptr %tuple.elem3, align 4, !dbg !161
// CHECK:STDOUT:   ret void, !dbg !162
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CLess.4239cb399c0b0701:OrderedWith.5008e993efea257a.Core.dadf92647db2df8b"(ptr %self, ptr %other) #0 !dbg !164 {
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !180
// CHECK:STDOUT:   %pack.elem.load = load i32, ptr %pack.elem, align 4, !dbg !180
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds { i32, i32 }, ptr %other, i32 0, i32 0, !dbg !181
// CHECK:STDOUT:   %pack.elem.load2 = load i32, ptr %pack.elem1, align 4, !dbg !181
// CHECK:STDOUT:   %1 = icmp slt i32 %pack.elem.load, %pack.elem.load2, !dbg !180
// CHECK:STDOUT:   br i1 %1, label %2, label %3, !dbg !182
// CHECK:STDOUT:
// CHECK:STDOUT: 2:                                                ; preds = %0
// CHECK:STDOUT:   ret i1 true, !dbg !183
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %pack.elem3 = getelementptr inbounds { i32, i32 }, ptr %other, i32 0, i32 0, !dbg !184
// CHECK:STDOUT:   %pack.elem.load4 = load i32, ptr %pack.elem3, align 4, !dbg !184
// CHECK:STDOUT:   %pack.elem5 = getelementptr inbounds { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !185
// CHECK:STDOUT:   %pack.elem.load6 = load i32, ptr %pack.elem5, align 4, !dbg !185
// CHECK:STDOUT:   %4 = icmp slt i32 %pack.elem.load4, %pack.elem.load6, !dbg !184
// CHECK:STDOUT:   br i1 %4, label %5, label %6, !dbg !186
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %3
// CHECK:STDOUT:   ret i1 false, !dbg !187
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %3
// CHECK:STDOUT:   br label %pack.next, !dbg !179
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next:                                        ; preds = %6
// CHECK:STDOUT:   %pack.elem8 = getelementptr inbounds { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !180
// CHECK:STDOUT:   %pack.elem.load9 = load i32, ptr %pack.elem8, align 4, !dbg !180
// CHECK:STDOUT:   %pack.elem10 = getelementptr inbounds { i32, i32 }, ptr %other, i32 0, i32 1, !dbg !181
// CHECK:STDOUT:   %pack.elem.load11 = load i32, ptr %pack.elem10, align 4, !dbg !181
// CHECK:STDOUT:   %7 = icmp slt i32 %pack.elem.load9, %pack.elem.load11, !dbg !180
// CHECK:STDOUT:   br i1 %7, label %8, label %9, !dbg !182
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %pack.next
// CHECK:STDOUT:   ret i1 true, !dbg !183
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %pack.next
// CHECK:STDOUT:   %pack.elem12 = getelementptr inbounds { i32, i32 }, ptr %other, i32 0, i32 1, !dbg !184
// CHECK:STDOUT:   %pack.elem.load13 = load i32, ptr %pack.elem12, align 4, !dbg !184
// CHECK:STDOUT:   %pack.elem14 = getelementptr inbounds { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !185
// CHECK:STDOUT:   %pack.elem.load15 = load i32, ptr %pack.elem14, align 4, !dbg !185
// CHECK:STDOUT:   %10 = icmp slt i32 %pack.elem.load13, %pack.elem.load15, !dbg !184
// CHECK:STDOUT:   br i1 %10, label %11, label %12, !dbg !186
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %9
// CHECK:STDOUT:   ret i1 false, !dbg !187
// CHECK:STDOUT:
// CHECK:STDOUT: 12:                                               ; preds = %9
// CHECK:STDOUT:   br label %pack.next7, !dbg !179
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next7:                                       ; preds = %12
// CHECK:STDOUT:   ret i1 false, !dbg !189
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CLess.4239cb399c0b0701:OrderedWith.5008e993efea257a.Core.b9b39a5af0925e9c"(ptr %self, ptr %other) #0 !dbg !191 {
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds <{ <{ i32, [4 x i8] }>, i64 }>, ptr %self, i32 0, i32 0, !dbg !207
// CHECK:STDOUT:   %pack.elem.load = load i32, ptr %pack.elem, align 4, !dbg !207
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds <{ <{ i32, [4 x i8] }>, i64 }>, ptr %other, i32 0, i32 0, !dbg !208
// CHECK:STDOUT:   %pack.elem.load2 = load i32, ptr %pack.elem1, align 4, !dbg !208
// CHECK:STDOUT:   %1 = icmp slt i32 %pack.elem.load, %pack.elem.load2, !dbg !207
// CHECK:STDOUT:   br i1 %1, label %2, label %3, !dbg !209
// CHECK:STDOUT:
// CHECK:STDOUT: 2:                                                ; preds = %0
// CHECK:STDOUT:   ret i1 true, !dbg !210
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %pack.elem3 = getelementptr inbounds <{ <{ i32, [4 x i8] }>, i64 }>, ptr %other, i32 0, i32 0, !dbg !211
// CHECK:STDOUT:   %pack.elem.load4 = load i32, ptr %pack.elem3, align 4, !dbg !211
// CHECK:STDOUT:   %pack.elem5 = getelementptr inbounds <{ <{ i32, [4 x i8] }>, i64 }>, ptr %self, i32 0, i32 0, !dbg !212
// CHECK:STDOUT:   %pack.elem.load6 = load i32, ptr %pack.elem5, align 4, !dbg !212
// CHECK:STDOUT:   %4 = icmp slt i32 %pack.elem.load4, %pack.elem.load6, !dbg !211
// CHECK:STDOUT:   br i1 %4, label %5, label %6, !dbg !213
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %3
// CHECK:STDOUT:   ret i1 false, !dbg !214
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %3
// CHECK:STDOUT:   br label %pack.next, !dbg !206
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next:                                        ; preds = %6
// CHECK:STDOUT:   %pack.elem8 = getelementptr inbounds <{ <{ i32, [4 x i8] }>, i64 }>, ptr %self, i32 0, i32 1, !dbg !207
// CHECK:STDOUT:   %pack.elem.load9 = load i64, ptr %pack.elem8, align 8, !dbg !207
// CHECK:STDOUT:   %pack.elem10 = getelementptr inbounds <{ <{ i32, [4 x i8] }>, i64 }>, ptr %other, i32 0, i32 1, !dbg !208
// CHECK:STDOUT:   %pack.elem.load11 = load i64, ptr %pack.elem10, align 8, !dbg !208
// CHECK:STDOUT:   %7 = icmp slt i64 %pack.elem.load9, %pack.elem.load11, !dbg !207
// CHECK:STDOUT:   br i1 %7, label %8, label %9, !dbg !209
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %pack.next
// CHECK:STDOUT:   ret i1 true, !dbg !210
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %pack.next
// CHECK:STDOUT:   %pack.elem12 = getelementptr inbounds <{ <{ i32, [4 x i8] }>, i64 }>, ptr %other, i32 0, i32 1, !dbg !211
// CHECK:STDOUT:   %pack.elem.load13 = load i64, ptr %pack.elem12, align 8, !dbg !211
// CHECK:STDOUT:   %pack.elem14 = getelementptr inbounds <{ <{ i32, [4 x i8] }>, i64 }>, ptr %self, i32 0, i32 1, !dbg !212
// CHECK:STDOUT:   %pack.elem.load15 = load i64, ptr %pack.elem14, align 8, !dbg !212
// CHECK:STDOUT:   %10 = icmp slt i64 %pack.elem.load13, %pack.elem.load15, !dbg !211
// CHECK:STDOUT:   br i1 %10, label %11, label %12, !dbg !213
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %9
// CHECK:STDOUT:   ret i1 false, !dbg !214
// CHECK:STDOUT:
// CHECK:STDOUT: 12:                                               ; preds = %9
// CHECK:STDOUT:   br label %pack.next7, !dbg !206
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next7:                                       ; preds = %12
// CHECK:STDOUT:   ret i1 false, !dbg !216
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 4, 3, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @_CDup.Main.2fad9574e050607e, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ffbc82e0019b7bf2, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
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
// CHECK:STDOUT: !74 = !{null, !7}
// CHECK:STDOUT: !75 = !DISubroutineType(types: !74)
// CHECK:STDOUT: !76 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !72, line: 12, type: !36, spFlags: DISPFlagDefinition, unit: !73, retainedNodes: !94)
// CHECK:STDOUT: !77 = !DILocalVariable(arg: 1, scope: !76, type: !7)
// CHECK:STDOUT: !78 = !DILocalVariable(arg: 2, scope: !76, type: !7)
// CHECK:STDOUT: !83 = !DILocation(line: 13, column: 21, scope: !76)
// CHECK:STDOUT: !84 = !DILocation(line: 13, column: 17, scope: !76)
// CHECK:STDOUT: !85 = !{!7, !6}
// CHECK:STDOUT: !86 = !DISubroutineType(types: !85)
// CHECK:STDOUT: !87 = !DILocation(line: 13, column: 31, scope: !76)
// CHECK:STDOUT: !88 = !DILocation(line: 13, column: 27, scope: !76)
// CHECK:STDOUT: !89 = !DILocation(line: 13, column: 10, scope: !76)
// CHECK:STDOUT: !92 = !DILocation(line: 13, column: 41, scope: !76)
// CHECK:STDOUT: !93 = !DILocation(line: 13, column: 3, scope: !76)
// CHECK:STDOUT: !94 = !{!77, !78}
// CHECK:STDOUT: !95 = distinct !DISubprogram(name: "Op", linkageName: "_COp.35f6012581c5aabb:core.SubobjectDestroy.Core", scope: null, file: !72, line: 13, type: !75, spFlags: DISPFlagDefinition, unit: !73, retainedNodes: !100)
// CHECK:STDOUT: !96 = !DILocalVariable(arg: 1, scope: !95, type: !7)
// CHECK:STDOUT: !97 = !DILocation(line: 13, column: 27, scope: !95)
// CHECK:STDOUT: !98 = !{null, !6}
// CHECK:STDOUT: !99 = !DISubroutineType(types: !98)
// CHECK:STDOUT: !100 = !{!96}
// CHECK:STDOUT: !101 = distinct !DISubprogram(name: "Dup", linkageName: "_CDup.Main.2fad9574e050607e", scope: null, file: !72, line: 3, type: !86, spFlags: DISPFlagDefinition, unit: !73, retainedNodes: !113)
// CHECK:STDOUT: !102 = !DILocalVariable(arg: 1, scope: !101, type: !6)
// CHECK:STDOUT: !108 = !DILocation(line: 4, column: 19, scope: !101)
// CHECK:STDOUT: !111 = !DILocation(line: 5, column: 10, scope: !101)
// CHECK:STDOUT: !112 = !DILocation(line: 5, column: 3, scope: !101)
// CHECK:STDOUT: !113 = !{!102}
// CHECK:STDOUT: !114 = distinct !DISubprogram(name: "Before", linkageName: "_CBefore.Main.3e28d9564361e03f", scope: null, file: !72, line: 8, type: !36, spFlags: DISPFlagDefinition, unit: !73, retainedNodes: !124)
// CHECK:STDOUT: !115 = !DILocalVariable(arg: 1, scope: !114, type: !7)
// CHECK:STDOUT: !116 = !DILocalVariable(arg: 2, scope: !114, type: !7)
// CHECK:STDOUT: !121 = !DILocation(line: 9, column: 10, scope: !114)
// CHECK:STDOUT: !123 = !DILocation(line: 9, column: 3, scope: !114)
// CHECK:STDOUT: !124 = !{!115, !116}
// CHECK:STDOUT: !125 = distinct !DISubprogram(name: "Before", linkageName: "_CBefore.Main.460a56c6c9e95238", scope: null, file: !72, line: 8, type: !36, spFlags: DISPFlagDefinition, unit: !73, retainedNodes: !135)
// CHECK:STDOUT: !126 = !DILocalVariable(arg: 1, scope: !125, type: !7)
// CHECK:STDOUT: !127 = !DILocalVariable(arg: 2, scope: !125, type: !7)
// CHECK:STDOUT: !132 = !DILocation(line: 9, column: 10, scope: !125)
// CHECK:STDOUT: !134 = !DILocation(line: 9, column: 3, scope: !125)
// CHECK:STDOUT: !135 = !{!126, !127}
// CHECK:STDOUT: !136 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !137 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ffbc82e0019b7bf2", scope: null, file: !136, line: 36, type: !75, spFlags: DISPFlagDefinition, unit: !73, retainedNodes: !143)
// CHECK:STDOUT: !138 = !DILocalVariable(arg: 1, scope: !137, type: !7)
// CHECK:STDOUT: !141 = !DILocation(line: 38, column: 5, scope: !137)
// CHECK:STDOUT: !142 = !DILocation(line: 36, column: 1, scope: !137)
// CHECK:STDOUT: !143 = !{!138}
// CHECK:STDOUT: !144 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !136, line: 36, type: !99, spFlags: DISPFlagDefinition, unit: !73, retainedNodes: !150)
// CHECK:STDOUT: !145 = !DILocalVariable(arg: 1, scope: !144, type: !6)
// CHECK:STDOUT: !149 = !DILocation(line: 36, column: 1, scope: !144)
// CHECK:STDOUT: !150 = !{!145}
// CHECK:STDOUT: !151 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e97d0ca1040339b6:Copy.Core.ad66b24a2988143c", scope: null, file: !18, line: 51, type: !9, spFlags: DISPFlagDefinition, unit: !73, retainedNodes: !163)
// CHECK:STDOUT: !152 = !DILocalVariable(arg: 1, scope: !151, type: !7)
// CHECK:STDOUT: !161 = !DILocation(line: 53, column: 12, scope: !151)
// CHECK:STDOUT: !162 = !DILocation(line: 53, column: 5, scope: !151)
// CHECK:STDOUT: !163 = !{!152}
// CHECK:STDOUT: !164 = distinct !DISubprogram(name: "Less", linkageName: "_CLess.4239cb399c0b0701:OrderedWith.5008e993efea257a.Core.dadf92647db2df8b", scope: null, file: !48, line: 96, type: !36, spFlags: DISPFlagDefinition, unit: !73, retainedNodes: !190)
// CHECK:STDOUT: !165 = !DILocalVariable(arg: 1, scope: !164, type: !7)
// CHECK:STDOUT: !166 = !DILocalVariable(arg: 2, scope: !164, type: !7)
// CHECK:STDOUT: !179 = !DILocation(line: 99, column: 5, scope: !164)
// CHECK:STDOUT: !180 = !DILocation(line: 99, column: 13, scope: !164)
// CHECK:STDOUT: !181 = !DILocation(line: 99, column: 22, scope: !164)
// CHECK:STDOUT: !182 = !DILocation(line: 99, column: 12, scope: !164)
// CHECK:STDOUT: !183 = !DILocation(line: 100, column: 7, scope: !164)
// CHECK:STDOUT: !184 = !DILocation(line: 101, column: 16, scope: !164)
// CHECK:STDOUT: !185 = !DILocation(line: 101, column: 25, scope: !164)
// CHECK:STDOUT: !186 = !DILocation(line: 101, column: 15, scope: !164)
// CHECK:STDOUT: !187 = !DILocation(line: 102, column: 7, scope: !164)
// CHECK:STDOUT: !189 = !DILocation(line: 104, column: 5, scope: !164)
// CHECK:STDOUT: !190 = !{!165, !166}
// CHECK:STDOUT: !191 = distinct !DISubprogram(name: "Less", linkageName: "_CLess.4239cb399c0b0701:OrderedWith.5008e993efea257a.Core.b9b39a5af0925e9c", scope: null, file: !48, line: 96, type: !36, spFlags: DISPFlagDefinition, unit: !73, retainedNodes: !217)
// CHECK:STDOUT: !192 = !DILocalVariable(arg: 1, scope: !191, type: !7)
// CHECK:STDOUT: !193 = !DILocalVariable(arg: 2, scope: !191, type: !7)
// CHECK:STDOUT: !206 = !DILocation(line: 99, column: 5, scope: !191)
// CHECK:STDOUT: !207 = !DILocation(line: 99, column: 13, scope: !191)
// CHECK:STDOUT: !208 = !DILocation(line: 99, column: 22, scope: !191)
// CHECK:STDOUT: !209 = !DILocation(line: 99, column: 12, scope: !191)
// CHECK:STDOUT: !210 = !DILocation(line: 100, column: 7, scope: !191)
// CHECK:STDOUT: !211 = !DILocation(line: 101, column: 16, scope: !191)
// CHECK:STDOUT: !212 = !DILocation(line: 101, column: 25, scope: !191)
// CHECK:STDOUT: !213 = !DILocation(line: 101, column: 15, scope: !191)
// CHECK:STDOUT: !214 = !DILocation(line: 102, column: 7, scope: !191)
// CHECK:STDOUT: !216 = !DILocation(line: 104, column: 5, scope: !191)
// CHECK:STDOUT: !217 = !{!192, !193}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'copy_class_element.carbon'
// CHECK:STDOUT: source_filename = "copy_class_element.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CSink.Main(i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.C.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !220 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_16.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !225
// CHECK:STDOUT:   %.loc9_16.2 = load i32, ptr %.loc9_16.1.n, align 4, !dbg !225
// CHECK:STDOUT:   call void @_CSink.Main(i32 %.loc9_16.2), !dbg !226
// CHECK:STDOUT:   %.loc10_24.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !227
// CHECK:STDOUT:   %.loc10_24.2 = load i32, ptr %.loc10_24.1.n, align 4, !dbg !227
// CHECK:STDOUT:   %.loc10_26.2.n = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !228
// CHECK:STDOUT:   store i32 %.loc10_24.2, ptr %.loc10_26.2.n, align 4, !dbg !228
// CHECK:STDOUT:   ret void, !dbg !229
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr sret({ { i32 }, i32 }) %return, ptr %t) #0 !dbg !231 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.e97d0ca1040339b6:Copy.Core.ee9a340897fb340a"(ptr %return, ptr %t), !dbg !236
// CHECK:STDOUT:   ret void, !dbg !237
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.e97d0ca1040339b6:Copy.Core.ee9a340897fb340a"(ptr sret({ { i32 }, i32 }) %return, ptr %self) #0 !dbg !239 {
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds <{ ptr, i32 }>, ptr %self, i32 0, i32 0, !dbg !249
// CHECK:STDOUT:   %pack.elem.load = load ptr, ptr %pack.elem, align 8, !dbg !249
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { { i32 }, i32 }, ptr %return, i32 0, i32 0, !dbg !249
// CHECK:STDOUT:   call void @"_COp.C.Main:Copy.Core"(ptr %tuple.elem, ptr %pack.elem.load), !dbg !249
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds <{ ptr, i32 }>, ptr %self, i32 0, i32 1, !dbg !249
// CHECK:STDOUT:   %pack.elem.load2 = load i32, ptr %pack.elem1, align 4, !dbg !249
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw { { i32 }, i32 }, ptr %return, i32 0, i32 1, !dbg !249
// CHECK:STDOUT:   store i32 %pack.elem.load2, ptr %tuple.elem3, align 4, !dbg !249
// CHECK:STDOUT:   ret void, !dbg !250
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!219}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !18 = !DIFile(filename: "{{.*}}/prelude/copy.carbon", directory: "")
// CHECK:STDOUT: !218 = !DIFile(filename: "copy_class_element.carbon", directory: "")
// CHECK:STDOUT: !219 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !218, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !220 = distinct !DISubprogram(name: "Op", linkageName: "_COp.C.Main:Copy.Core", scope: null, file: !218, line: 8, type: !9, spFlags: DISPFlagDefinition, unit: !219, retainedNodes: !230)
// CHECK:STDOUT: !221 = !DILocalVariable(arg: 1, scope: !220, type: !7)
// CHECK:STDOUT: !225 = !DILocation(line: 9, column: 12, scope: !220)
// CHECK:STDOUT: !226 = !DILocation(line: 9, column: 7, scope: !220)
// CHECK:STDOUT: !227 = !DILocation(line: 10, column: 20, scope: !220)
// CHECK:STDOUT: !228 = !DILocation(line: 10, column: 14, scope: !220)
// CHECK:STDOUT: !229 = !DILocation(line: 10, column: 7, scope: !220)
// CHECK:STDOUT: !230 = !{!221}
// CHECK:STDOUT: !231 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !218, line: 15, type: !9, spFlags: DISPFlagDefinition, unit: !219, retainedNodes: !238)
// CHECK:STDOUT: !232 = !DILocalVariable(arg: 1, scope: !231, type: !7)
// CHECK:STDOUT: !236 = !DILocation(line: 16, column: 10, scope: !231)
// CHECK:STDOUT: !237 = !DILocation(line: 16, column: 3, scope: !231)
// CHECK:STDOUT: !238 = !{!232}
// CHECK:STDOUT: !239 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e97d0ca1040339b6:Copy.Core.ee9a340897fb340a", scope: null, file: !18, line: 51, type: !9, spFlags: DISPFlagDefinition, unit: !219, retainedNodes: !251)
// CHECK:STDOUT: !240 = !DILocalVariable(arg: 1, scope: !239, type: !7)
// CHECK:STDOUT: !249 = !DILocation(line: 53, column: 12, scope: !239)
// CHECK:STDOUT: !250 = !DILocation(line: 53, column: 5, scope: !239)
// CHECK:STDOUT: !251 = !{!240}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'eq_wider_facet.carbon'
// CHECK:STDOUT: source_filename = "eq_wider_facet.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CCall.Main(ptr %a, ptr %b) #0 !dbg !254 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Same.call = call i1 @_CSame.Main.9b9ae271a2250323(ptr %a, ptr %b), !dbg !263
// CHECK:STDOUT:   ret i1 %Same.call, !dbg !264
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CSame.Main.9b9ae271a2250323(ptr %a, ptr %b) #0 !dbg !266 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.call = call i1 @"_CEqual.4239cb399c0b0701:EqWith.5008e993efea257a.Core.13b2bc54fa247ef0"(ptr %a, ptr %b), !dbg !273
// CHECK:STDOUT:   ret i1 %EqWith.WithSelf.Equal.call, !dbg !275
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CEqual.4239cb399c0b0701:EqWith.5008e993efea257a.Core.13b2bc54fa247ef0"(ptr %self, ptr %other) #0 !dbg !277 {
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds <{ i32, i1 }>, ptr %self, i32 0, i32 0, !dbg !293
// CHECK:STDOUT:   %pack.elem.load = load i32, ptr %pack.elem, align 4, !dbg !293
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds <{ i32, i1 }>, ptr %other, i32 0, i32 0, !dbg !294
// CHECK:STDOUT:   %pack.elem.load2 = load i32, ptr %pack.elem1, align 4, !dbg !294
// CHECK:STDOUT:   %1 = icmp eq i32 %pack.elem.load, %pack.elem.load2, !dbg !293
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !295
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !296
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   ret i1 false, !dbg !297
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   br label %pack.next, !dbg !292
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next:                                        ; preds = %4
// CHECK:STDOUT:   %pack.elem4 = getelementptr inbounds <{ i32, i1 }>, ptr %self, i32 0, i32 1, !dbg !293
// CHECK:STDOUT:   %pack.elem.load5 = load i8, ptr %pack.elem4, align 1, !dbg !293
// CHECK:STDOUT:   %5 = trunc i8 %pack.elem.load5 to i1, !dbg !293
// CHECK:STDOUT:   %pack.elem6 = getelementptr inbounds <{ i32, i1 }>, ptr %other, i32 0, i32 1, !dbg !294
// CHECK:STDOUT:   %pack.elem.load7 = load i8, ptr %pack.elem6, align 1, !dbg !294
// CHECK:STDOUT:   %6 = trunc i8 %pack.elem.load7 to i1, !dbg !294
// CHECK:STDOUT:   %7 = icmp eq i1 %5, %6, !dbg !293
// CHECK:STDOUT:   %8 = xor i1 %7, true, !dbg !295
// CHECK:STDOUT:   br i1 %8, label %9, label %10, !dbg !296
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %pack.next
// CHECK:STDOUT:   ret i1 false, !dbg !297
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %pack.next
// CHECK:STDOUT:   br label %pack.next3, !dbg !292
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next3:                                       ; preds = %10
// CHECK:STDOUT:   ret i1 true, !dbg !298
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!253}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !35 = !{!7, !7, !7}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !48 = !DIFile(filename: "{{.*}}/prelude/operators/comparison.carbon", directory: "")
// CHECK:STDOUT: !252 = !DIFile(filename: "eq_wider_facet.carbon", directory: "")
// CHECK:STDOUT: !253 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !252, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !254 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !252, line: 8, type: !36, spFlags: DISPFlagDefinition, unit: !253, retainedNodes: !265)
// CHECK:STDOUT: !255 = !DILocalVariable(arg: 1, scope: !254, type: !7)
// CHECK:STDOUT: !256 = !DILocalVariable(arg: 2, scope: !254, type: !7)
// CHECK:STDOUT: !263 = !DILocation(line: 9, column: 10, scope: !254)
// CHECK:STDOUT: !264 = !DILocation(line: 9, column: 3, scope: !254)
// CHECK:STDOUT: !265 = !{!255, !256}
// CHECK:STDOUT: !266 = distinct !DISubprogram(name: "Same", linkageName: "_CSame.Main.9b9ae271a2250323", scope: null, file: !252, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !253, retainedNodes: !276)
// CHECK:STDOUT: !267 = !DILocalVariable(arg: 1, scope: !266, type: !7)
// CHECK:STDOUT: !268 = !DILocalVariable(arg: 2, scope: !266, type: !7)
// CHECK:STDOUT: !273 = !DILocation(line: 5, column: 10, scope: !266)
// CHECK:STDOUT: !275 = !DILocation(line: 5, column: 3, scope: !266)
// CHECK:STDOUT: !276 = !{!267, !268}
// CHECK:STDOUT: !277 = distinct !DISubprogram(name: "Equal", linkageName: "_CEqual.4239cb399c0b0701:EqWith.5008e993efea257a.Core.13b2bc54fa247ef0", scope: null, file: !48, line: 77, type: !36, spFlags: DISPFlagDefinition, unit: !253, retainedNodes: !299)
// CHECK:STDOUT: !278 = !DILocalVariable(arg: 1, scope: !277, type: !7)
// CHECK:STDOUT: !279 = !DILocalVariable(arg: 2, scope: !277, type: !7)
// CHECK:STDOUT: !292 = !DILocation(line: 80, column: 5, scope: !277)
// CHECK:STDOUT: !293 = !DILocation(line: 80, column: 18, scope: !277)
// CHECK:STDOUT: !294 = !DILocation(line: 80, column: 28, scope: !277)
// CHECK:STDOUT: !295 = !DILocation(line: 80, column: 13, scope: !277)
// CHECK:STDOUT: !296 = !DILocation(line: 80, column: 12, scope: !277)
// CHECK:STDOUT: !297 = !DILocation(line: 81, column: 7, scope: !277)
// CHECK:STDOUT: !298 = !DILocation(line: 83, column: 5, scope: !277)
// CHECK:STDOUT: !299 = !{!278, !279}
// CHECK:STDOUT:
