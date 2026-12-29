// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/operators/assign_reads_lhs.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/operators/assign_reads_lhs.carbon

// --- in_place.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
  var m: i32;
}

fn Swapped(p: C*) -> C;

// The type of `u` is initialized by copy, so it needs no temporary.
fn Assign(ref c: C, ref t: (i32, i32), ref u: (i32,)) {
  c = Swapped(&c);
  t = (t.1, t.0);
  u = (t.0,);
}

// --- nontrivial_move.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Pinned {
  Pinned(const Pinned&);
  ~Pinned();
};
struct Plain {
  char n;
};
struct Padded {
  Padded();
  int n;
  char c;
};
''';

class HasPinned {
  var c: Cpp.Pinned;
  impl as Core.Copy { fn Op(self) -> Self; }
}

class HasPlain {
  var c: Cpp.Plain;
  impl as Core.Copy { fn Op(self) -> Self; }
}

fn Assign[T: Core.Copy](ref a: T, b: T) {
  a = b;
}

// Copying the bytes of a `Pinned` does not move it, so the specific for
// `HasPinned` has no temporary.
fn Call(ref a: HasPinned, b: HasPinned, ref c: HasPlain, d: HasPlain) {
  Assign(ref a, b);
  Assign(ref c, d);
}

// The left operand can be the base class subobject of an object that has a
// member in the last three bytes of `Padded`, so these are not written.
fn CallPadded(ref a: Cpp.Padded, b: Cpp.Padded) {
  Assign(ref a, b);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'in_place.carbon'
// CHECK:STDOUT: source_filename = "in_place.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CSwapped.Main(ptr sret({ i32, i32 }), ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CAssign.Main(ptr %c, ptr %t, ptr %u) #0 !dbg !12 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13.assign.temp = alloca { i32, i32 }, align 4, !dbg !19
// CHECK:STDOUT:   %.loc14_5.1.assign.temp = alloca { i32, i32 }, align 4, !dbg !23
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc13.assign.temp), !dbg !19
// CHECK:STDOUT:   call void @_CSwapped.Main(ptr %.loc13.assign.temp, ptr %c), !dbg !22
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %c, ptr align 4 %.loc13.assign.temp, i64 8, i1 false), !dbg !19
// CHECK:STDOUT:   %tuple.elem1.loc14_9.tuple.elem = getelementptr inbounds nuw i8, ptr %t, i64 4, !dbg !24
// CHECK:STDOUT:   %tuple.elem0.loc14_14.tuple.elem = getelementptr inbounds nuw i8, ptr %t, i64 0, !dbg !25
// CHECK:STDOUT:   %.loc14_9 = load i32, ptr %tuple.elem1.loc14_9.tuple.elem, align 4, !dbg !24
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc14_5.1.assign.temp), !dbg !23
// CHECK:STDOUT:   %tuple.elem0.loc14_16.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc14_5.1.assign.temp, i64 0, !dbg !26
// CHECK:STDOUT:   store i32 %.loc14_9, ptr %tuple.elem0.loc14_16.tuple.elem, align 4, !dbg !26
// CHECK:STDOUT:   %.loc14_14 = load i32, ptr %tuple.elem0.loc14_14.tuple.elem, align 4, !dbg !25
// CHECK:STDOUT:   %tuple.elem1.loc14_16.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc14_5.1.assign.temp, i64 4, !dbg !26
// CHECK:STDOUT:   store i32 %.loc14_14, ptr %tuple.elem1.loc14_16.tuple.elem, align 4, !dbg !26
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %t, ptr align 4 %.loc14_5.1.assign.temp, i64 8, i1 false), !dbg !23
// CHECK:STDOUT:   %tuple.elem0.loc15.tuple.elem = getelementptr inbounds nuw i8, ptr %t, i64 0, !dbg !28
// CHECK:STDOUT:   %.loc15_9 = load i32, ptr %tuple.elem0.loc15.tuple.elem, align 4, !dbg !28
// CHECK:STDOUT:   %.loc15_12.2.tuple.init = insertvalue { i32 } poison, i32 %.loc15_9, 0, !dbg !29
// CHECK:STDOUT:   store { i32 } %.loc15_12.2.tuple.init, ptr %u, align 4, !dbg !27
// CHECK:STDOUT:   ret void, !dbg !30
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "in_place.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{null, !7, !7, !7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = distinct !DISubprogram(name: "Assign", linkageName: "_CAssign.Main", scope: null, file: !4, line: 12, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !31)
// CHECK:STDOUT: !13 = !DILocalVariable(arg: 1, scope: !12, type: !7)
// CHECK:STDOUT: !14 = !DILocalVariable(arg: 2, scope: !12, type: !7)
// CHECK:STDOUT: !15 = !DILocalVariable(arg: 3, scope: !12, type: !7)
// CHECK:STDOUT: !19 = !DILocation(line: 13, column: 3, scope: !12)
// CHECK:STDOUT: !22 = !DILocation(line: 13, column: 7, scope: !12)
// CHECK:STDOUT: !23 = !DILocation(line: 14, column: 3, scope: !12)
// CHECK:STDOUT: !24 = !DILocation(line: 14, column: 8, scope: !12)
// CHECK:STDOUT: !25 = !DILocation(line: 14, column: 13, scope: !12)
// CHECK:STDOUT: !26 = !DILocation(line: 14, column: 7, scope: !12)
// CHECK:STDOUT: !27 = !DILocation(line: 15, column: 3, scope: !12)
// CHECK:STDOUT: !28 = !DILocation(line: 15, column: 8, scope: !12)
// CHECK:STDOUT: !29 = !DILocation(line: 15, column: 7, scope: !12)
// CHECK:STDOUT: !30 = !DILocation(line: 12, column: 1, scope: !12)
// CHECK:STDOUT: !31 = !{!13, !14, !15}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'nontrivial_move.carbon'
// CHECK:STDOUT: source_filename = "nontrivial_move.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.HasPinned.Main:Copy.Core"(ptr sret({ [1 x i8] }), ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.HasPlain.Main:Copy.Core"(ptr sret({ [1 x i8] }), ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %a, ptr %b, ptr %c, ptr %d) #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CAssign.Main.e48b0572e1e4e925(ptr %a, ptr %b), !dbg !51
// CHECK:STDOUT:   call void @_CAssign.Main.205b550e69a6f32c(ptr %c, ptr %d), !dbg !55
// CHECK:STDOUT:   ret void, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallPadded.Main(ptr %a, ptr %b) #0 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CAssign.Main.cd3c1d1b510850bb(ptr %a, ptr %b), !dbg !66
// CHECK:STDOUT:   ret void, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6PaddedC1ERKS_.carbon_thunk._(ptr noundef %0, ptr noundef %return) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !105
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !105
// CHECK:STDOUT:   %1 = load ptr, ptr %return.addr, align 8, !tbaa !105
// CHECK:STDOUT:   %2 = load ptr, ptr %.addr, align 8, !tbaa !105
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %1, ptr align 4 %2, i64 8, i1 false), !tbaa.struct !110
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:Copy.afa6bde6ed7383ba.Core:Padded.Cpp"(ptr sret([8 x i8]) %return, ptr %self) #2 !dbg !69 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 1 %self, i64 5, i1 false), !dbg !72
// CHECK:STDOUT:   ret void, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAssign.Main.e48b0572e1e4e925(ptr %a, ptr %b) #0 !dbg !74 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.HasPinned.Main:Copy.Core"(ptr %a, ptr %b), !dbg !80
// CHECK:STDOUT:   ret void, !dbg !81
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAssign.Main.205b550e69a6f32c(ptr %a, ptr %b) #0 !dbg !83 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc30_5.assign.temp = alloca { [1 x i8] }, align 1, !dbg !88
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc30_5.assign.temp), !dbg !88
// CHECK:STDOUT:   call void @"_COp.HasPlain.Main:Copy.Core"(ptr %.loc30_5.assign.temp, ptr %b), !dbg !89
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %a, ptr align 1 %.loc30_5.assign.temp, i64 1, i1 false), !dbg !88
// CHECK:STDOUT:   ret void, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAssign.Main.cd3c1d1b510850bb(ptr %a, ptr %b) #0 !dbg !92 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc30_5.assign.temp = alloca [8 x i8], align 4, !dbg !97
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc30_5.assign.temp), !dbg !97
// CHECK:STDOUT:   call void @"_COp:thunk:Copy.afa6bde6ed7383ba.Core:Padded.Cpp"(ptr %.loc30_5.assign.temp, ptr %b), !dbg !98
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %a, ptr align 4 %.loc30_5.assign.temp, i64 5, i1 false), !dbg !97
// CHECK:STDOUT:   ret void, !dbg !99
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 0, 3, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!33}
// CHECK:STDOUT: !llvm.module.flags = !{!111, !112, !113, !114, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!116}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !32 = !DIFile(filename: "nontrivial_move.carbon", directory: "")
// CHECK:STDOUT: !33 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !32, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !35 = !{null, !7, !7, !7, !7}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = !{null, !7, !7}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !32, line: 35, type: !36, spFlags: DISPFlagDefinition, unit: !33, retainedNodes: !57)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !7)
// CHECK:STDOUT: !41 = !DILocalVariable(arg: 2, scope: !39, type: !7)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 3, scope: !39, type: !7)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 4, scope: !39, type: !7)
// CHECK:STDOUT: !51 = !DILocation(line: 36, column: 3, scope: !39)
// CHECK:STDOUT: !55 = !DILocation(line: 37, column: 3, scope: !39)
// CHECK:STDOUT: !56 = !DILocation(line: 35, column: 1, scope: !39)
// CHECK:STDOUT: !57 = !{!40, !41, !42, !43}
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "CallPadded", linkageName: "_CCallPadded.Main", scope: null, file: !32, line: 42, type: !38, spFlags: DISPFlagDefinition, unit: !33, retainedNodes: !68)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !7)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 2, scope: !58, type: !7)
// CHECK:STDOUT: !66 = !DILocation(line: 43, column: 3, scope: !58)
// CHECK:STDOUT: !67 = !DILocation(line: 42, column: 1, scope: !58)
// CHECK:STDOUT: !68 = !{!59, !60}
// CHECK:STDOUT: !69 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:Copy.afa6bde6ed7383ba.Core:Padded.Cpp", scope: null, file: !32, line: 12, type: !9, spFlags: DISPFlagDefinition, unit: !33, retainedNodes: !73)
// CHECK:STDOUT: !70 = !DILocalVariable(arg: 1, scope: !69, type: !7)
// CHECK:STDOUT: !72 = !DILocation(line: 12, column: 8, scope: !69)
// CHECK:STDOUT: !73 = !{!70}
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "Assign", linkageName: "_CAssign.Main.e48b0572e1e4e925", scope: null, file: !32, line: 29, type: !38, spFlags: DISPFlagDefinition, unit: !33, retainedNodes: !82)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !7)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 2, scope: !74, type: !7)
// CHECK:STDOUT: !80 = !DILocation(line: 30, column: 7, scope: !74)
// CHECK:STDOUT: !81 = !DILocation(line: 29, column: 1, scope: !74)
// CHECK:STDOUT: !82 = !{!75, !76}
// CHECK:STDOUT: !83 = distinct !DISubprogram(name: "Assign", linkageName: "_CAssign.Main.205b550e69a6f32c", scope: null, file: !32, line: 29, type: !38, spFlags: DISPFlagDefinition, unit: !33, retainedNodes: !91)
// CHECK:STDOUT: !84 = !DILocalVariable(arg: 1, scope: !83, type: !7)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 2, scope: !83, type: !7)
// CHECK:STDOUT: !88 = !DILocation(line: 30, column: 3, scope: !83)
// CHECK:STDOUT: !89 = !DILocation(line: 30, column: 7, scope: !83)
// CHECK:STDOUT: !90 = !DILocation(line: 29, column: 1, scope: !83)
// CHECK:STDOUT: !91 = !{!84, !85}
// CHECK:STDOUT: !92 = distinct !DISubprogram(name: "Assign", linkageName: "_CAssign.Main.cd3c1d1b510850bb", scope: null, file: !32, line: 29, type: !38, spFlags: DISPFlagDefinition, unit: !33, retainedNodes: !100)
// CHECK:STDOUT: !93 = !DILocalVariable(arg: 1, scope: !92, type: !7)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 2, scope: !92, type: !7)
// CHECK:STDOUT: !97 = !DILocation(line: 30, column: 3, scope: !92)
// CHECK:STDOUT: !98 = !DILocation(line: 30, column: 7, scope: !92)
// CHECK:STDOUT: !99 = !DILocation(line: 29, column: 1, scope: !92)
// CHECK:STDOUT: !100 = !{!93, !94}
// CHECK:STDOUT: !101 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !102 = !{!"omnipotent char", !101, i64 0}
// CHECK:STDOUT: !103 = !{!"any pointer", !102, i64 0}
// CHECK:STDOUT: !104 = !{!"p1 _ZTS6Padded", !103, i64 0}
// CHECK:STDOUT: !105 = !{!104, !104, i64 0}
// CHECK:STDOUT: !106 = !{!"int", !102, i64 0}
// CHECK:STDOUT: !108 = !{!106, !106, i64 0}
// CHECK:STDOUT: !109 = !{!102, !102, i64 0}
// CHECK:STDOUT: !110 = !{i64 0, i64 4, !108, i64 4, i64 1, !109}
// CHECK:STDOUT: !111 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !112 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !113 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !114 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !115 = !{!"__libc_errno", !106, i64 0}
// CHECK:STDOUT: !116 = !{!115, !106, i64 0}
// CHECK:STDOUT:
