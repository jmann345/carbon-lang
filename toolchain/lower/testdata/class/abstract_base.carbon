// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/class/abstract_base.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/class/abstract_base.carbon

// An object of a class that extends an abstract class. Its destruction runs the
// abstract base's `DestroyImpl`, then destroys the base as `partial Shape`.

class Noisy {
  var n: i32;
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

abstract class Shape {
  var tag: Noisy;
  abstract fn Area(self) -> i32;
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

class Rect {
  extend base: Shape;
  var w: i32;
  override fn Area(self) -> i32 { return self.w; }
}

fn Area(s: Shape*) -> i32 { return s->Area(); }

fn Use() -> i32 {
  var r: Rect = {.base = {.tag = {.n = 1}}, .w = 6};
  return Area(&r);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'abstract_base.carbon'
// CHECK:STDOUT: source_filename = "abstract_base.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CShape.Main.$vtable" = unnamed_addr constant [1 x i32] [i32 trunc (i64 sub (i64 ptrtoint (ptr @"_C$abstract_function" to i64), i64 ptrtoint (ptr @"_CShape.Main.$vtable" to i64)) to i32)]
// CHECK:STDOUT: @"_CRect.Main.$vtable" = unnamed_addr constant [1 x i32] [i32 trunc (i64 sub (i64 ptrtoint (ptr @"_CArea:thunk:Shape.Main:Rect.Main" to i64), i64 ptrtoint (ptr @"_CRect.Main.$vtable" to i64)) to i32)]
// CHECK:STDOUT: @Rect.val.loc40_51.8 = internal constant { { ptr, { i32 } }, i32 } { { ptr, { i32 } } { ptr null, { i32 } { i32 1 } }, i32 6 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Noisy.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CArea.Shape.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Shape.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !22
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CArea.Rect.Main(ptr %self) #0 !dbg !24 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc34_46.1.w = getelementptr inbounds nuw i8, ptr %self, i64 16, !dbg !29
// CHECK:STDOUT:   %.loc34_46.2 = load i32, ptr %.loc34_46.1.w, align 4, !dbg !29
// CHECK:STDOUT:   ret i32 %.loc34_46.2, !dbg !30
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_CArea:thunk:Shape.Main:Rect.Main"(ptr %self) #1 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Rect.Area.call = call i32 @_CArea.Rect.Main(ptr %self), !dbg !35
// CHECK:STDOUT:   ret i32 %Rect.Area.call, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CArea.Main(ptr %s) #0 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Shape.Area.call.vtable = load ptr, ptr %s, align 8, !dbg !42
// CHECK:STDOUT:   %Shape.Area.call = call ptr @llvm.load.relative.i32(ptr %Shape.Area.call.vtable, i32 0), !dbg !42
// CHECK:STDOUT:   %Shape.Area.call1 = call i32 %Shape.Area.call(ptr %s), !dbg !42
// CHECK:STDOUT:   ret i32 %Shape.Area.call1, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !45 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %r.var = alloca { { ptr, { i32 } }, i32 }, align 8, !dbg !48
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %r.var), !dbg !48
// CHECK:STDOUT:   %.loc40_51.2.base = getelementptr inbounds nuw i8, ptr %r.var, i64 0, !dbg !49
// CHECK:STDOUT:   %.loc40_42.2.vptr = getelementptr inbounds nuw i8, ptr %.loc40_51.2.base, i64 0, !dbg !50
// CHECK:STDOUT:   %.loc40_42.4.tag = getelementptr inbounds nuw i8, ptr %.loc40_51.2.base, i64 8, !dbg !50
// CHECK:STDOUT:   %.loc40_41.3.n = getelementptr inbounds nuw i8, ptr %.loc40_42.4.tag, i64 0, !dbg !51
// CHECK:STDOUT:   %.loc40_51.6.w = getelementptr inbounds nuw i8, ptr %r.var, i64 16, !dbg !49
// CHECK:STDOUT:   %.loc40_51.9.base = getelementptr inbounds nuw i8, ptr %r.var, i64 0, !dbg !49
// CHECK:STDOUT:   %.loc40_51.10.vptr = getelementptr inbounds nuw i8, ptr %.loc40_51.9.base, i64 0, !dbg !49
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %r.var, ptr align 8 @Rect.val.loc40_51.8, i64 24, i1 false), !dbg !49
// CHECK:STDOUT:   store ptr @"_CRect.Main.$vtable", ptr %.loc40_51.10.vptr, align 8, !dbg !49
// CHECK:STDOUT:   %.loc41_15.2.base = getelementptr inbounds nuw i8, ptr %r.var, i64 0, !dbg !54
// CHECK:STDOUT:   %Area.call = call i32 @_CArea.Main(ptr %.loc41_15.2.base), !dbg !55
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6e9883d5bb36d9c0(ptr %r.var), !dbg !48
// CHECK:STDOUT:   ret i32 %Area.call, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.31caea5855c38022:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !57 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc40_3.1.tag = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !59
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.91206678e8a8c33f(ptr %.loc40_3.1.tag), !dbg !59
// CHECK:STDOUT:   %.loc40_3.4.vptr = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !59
// CHECK:STDOUT:   ret void, !dbg !59
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.53fb77aea74a7be6:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !61 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc40_3.1.tag = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !63
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.91206678e8a8c33f(ptr %.loc40_3.1.tag), !dbg !63
// CHECK:STDOUT:   ret void, !dbg !63
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.d16c0fe33a9edddb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !65 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc40_3.1.w = getelementptr inbounds nuw i8, ptr %self, i64 16, !dbg !67
// CHECK:STDOUT:   %.loc40_3.2.base = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !67
// CHECK:STDOUT:   call void @"_COp.Shape.Main:DestroyImpl.Core"(ptr %.loc40_3.2.base), !dbg !67
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.729b4e2253230cbb(ptr %.loc40_3.2.base), !dbg !67
// CHECK:STDOUT:   ret void, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noreturn nounwind
// CHECK:STDOUT: define internal void @"_C$abstract_function"() #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.trap()
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: cold noreturn nounwind memory(inaccessiblemem: write)
// CHECK:STDOUT: declare void @llvm.trap() #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: read)
// CHECK:STDOUT: declare ptr @llvm.load.relative.i32(ptr, i32) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #5
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #5
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.6e9883d5bb36d9c0(ptr %t) #0 !dbg !70 {
// CHECK:STDOUT:   call void @"_COp.d16c0fe33a9edddb:core.SubobjectDestroy.Core"(ptr %t), !dbg !74
// CHECK:STDOUT:   ret void, !dbg !75
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.91206678e8a8c33f(ptr %t) #0 !dbg !77 {
// CHECK:STDOUT:   call void @"_COp.Noisy.Main:DestroyImpl.Core"(ptr %t), !dbg !80
// CHECK:STDOUT:   ret void, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.729b4e2253230cbb(ptr %t) #0 !dbg !84 {
// CHECK:STDOUT:   call void @"_COp.53fb77aea74a7be6:core.SubobjectDestroy.Core"(ptr %t), !dbg !88
// CHECK:STDOUT:   ret void, !dbg !89
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.91206678e8a8c33f, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { noreturn nounwind }
// CHECK:STDOUT: attributes #3 = { cold noreturn nounwind memory(inaccessiblemem: write) }
// CHECK:STDOUT: attributes #4 = { nocallback nofree nosync nounwind willreturn memory(argmem: read) }
// CHECK:STDOUT: attributes #5 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "abstract_base.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{null, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6, !7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!6}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Noisy.Main:DestroyImpl.Core", scope: null, file: !4, line: 19, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !18)
// CHECK:STDOUT: !15 = !DILocalVariable(arg: 1, scope: !14, type: !7)
// CHECK:STDOUT: !17 = !DILocation(line: 19, column: 5, scope: !14)
// CHECK:STDOUT: !18 = !{!15}
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Shape.Main:DestroyImpl.Core", scope: null, file: !4, line: 27, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !23)
// CHECK:STDOUT: !20 = !DILocalVariable(arg: 1, scope: !19, type: !7)
// CHECK:STDOUT: !22 = !DILocation(line: 27, column: 5, scope: !19)
// CHECK:STDOUT: !23 = !{!20}
// CHECK:STDOUT: !24 = distinct !DISubprogram(name: "Area", linkageName: "_CArea.Rect.Main", scope: null, file: !4, line: 34, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !31)
// CHECK:STDOUT: !25 = !DILocalVariable(arg: 1, scope: !24, type: !7)
// CHECK:STDOUT: !29 = !DILocation(line: 34, column: 42, scope: !24)
// CHECK:STDOUT: !30 = !DILocation(line: 34, column: 35, scope: !24)
// CHECK:STDOUT: !31 = !{!25}
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "Area", linkageName: "_CArea:thunk:Shape.Main:Rect.Main", scope: null, file: !4, line: 34, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !36)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 1, scope: !32, type: !7)
// CHECK:STDOUT: !35 = !DILocation(line: 34, column: 3, scope: !32)
// CHECK:STDOUT: !36 = !{!33}
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "Area", linkageName: "_CArea.Main", scope: null, file: !4, line: 37, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !44)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 1, scope: !37, type: !7)
// CHECK:STDOUT: !42 = !DILocation(line: 37, column: 36, scope: !37)
// CHECK:STDOUT: !43 = !DILocation(line: 37, column: 29, scope: !37)
// CHECK:STDOUT: !44 = !{!38}
// CHECK:STDOUT: !45 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !4, line: 39, type: !13, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !48 = !DILocation(line: 40, column: 3, scope: !45)
// CHECK:STDOUT: !49 = !DILocation(line: 40, column: 17, scope: !45)
// CHECK:STDOUT: !50 = !DILocation(line: 40, column: 26, scope: !45)
// CHECK:STDOUT: !51 = !DILocation(line: 40, column: 34, scope: !45)
// CHECK:STDOUT: !54 = !DILocation(line: 41, column: 15, scope: !45)
// CHECK:STDOUT: !55 = !DILocation(line: 41, column: 10, scope: !45)
// CHECK:STDOUT: !56 = !DILocation(line: 41, column: 3, scope: !45)
// CHECK:STDOUT: !57 = distinct !DISubprogram(name: "Op", linkageName: "_COp.31caea5855c38022:core.SubobjectDestroy.Core", scope: null, file: !4, line: 40, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !60)
// CHECK:STDOUT: !58 = !DILocalVariable(arg: 1, scope: !57, type: !7)
// CHECK:STDOUT: !59 = !DILocation(line: 40, column: 3, scope: !57)
// CHECK:STDOUT: !60 = !{!58}
// CHECK:STDOUT: !61 = distinct !DISubprogram(name: "Op", linkageName: "_COp.53fb77aea74a7be6:core.SubobjectDestroy.Core", scope: null, file: !4, line: 40, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !64)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 1, scope: !61, type: !7)
// CHECK:STDOUT: !63 = !DILocation(line: 40, column: 3, scope: !61)
// CHECK:STDOUT: !64 = !{!62}
// CHECK:STDOUT: !65 = distinct !DISubprogram(name: "Op", linkageName: "_COp.d16c0fe33a9edddb:core.SubobjectDestroy.Core", scope: null, file: !4, line: 40, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !68)
// CHECK:STDOUT: !66 = !DILocalVariable(arg: 1, scope: !65, type: !7)
// CHECK:STDOUT: !67 = !DILocation(line: 40, column: 3, scope: !65)
// CHECK:STDOUT: !68 = !{!66}
// CHECK:STDOUT: !69 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.6e9883d5bb36d9c0", scope: null, file: !69, line: 32, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !76)
// CHECK:STDOUT: !71 = !DILocalVariable(arg: 1, scope: !70, type: !7)
// CHECK:STDOUT: !74 = !DILocation(line: 34, column: 5, scope: !70)
// CHECK:STDOUT: !75 = !DILocation(line: 32, column: 1, scope: !70)
// CHECK:STDOUT: !76 = !{!71}
// CHECK:STDOUT: !77 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.91206678e8a8c33f", scope: null, file: !69, line: 32, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !83)
// CHECK:STDOUT: !78 = !DILocalVariable(arg: 1, scope: !77, type: !7)
// CHECK:STDOUT: !80 = !DILocation(line: 33, column: 5, scope: !77)
// CHECK:STDOUT: !82 = !DILocation(line: 32, column: 1, scope: !77)
// CHECK:STDOUT: !83 = !{!78}
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.729b4e2253230cbb", scope: null, file: !69, line: 32, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !90)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 1, scope: !84, type: !7)
// CHECK:STDOUT: !88 = !DILocation(line: 34, column: 5, scope: !84)
// CHECK:STDOUT: !89 = !DILocation(line: 32, column: 1, scope: !84)
// CHECK:STDOUT: !90 = !{!85}
// CHECK:STDOUT:
